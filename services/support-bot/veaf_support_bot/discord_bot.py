"""The only module that imports ``discord``: the gateway, the ``/ask`` command, and the wiring.

Everything else in the service is written against the narrow :class:`~veaf_support_bot.ask.Exchange`
protocol, so the exchange's *order* — defer, announce, thread, post, edit — is testable without a
Discord connection. What lives here is the part only the real library can do, kept as thin as it can
be: turn an ``Interaction`` into that protocol, and turn a gateway connection into readiness.

## Readiness

The service is ready when the gateway is connected, and not before. Ticket 01 made readiness mean
"the health endpoint answers", which was true while the service did nothing; it would now mean a bot
that answers nobody reporting itself as fit to serve. ``on_ready``/``on_resumed`` mark it ready,
``on_disconnect`` marks it not, and a dry run never becomes ready at all — that is the point of a
dry run.

## Command registration

The commands are synced to the one configured guild, never globally. Guild commands appear
immediately, global ones take up to an hour to propagate, and the lot's decision is a bot that
serves the VEAF Discord rather than one invitable anywhere.
"""

from __future__ import annotations

from collections.abc import Awaitable, Callable
from logging import Logger
from typing import Any, cast

import discord
from discord import app_commands

from veaf_support_bot.ask import AskContext, AskHandler
from veaf_support_bot.attachments import Incoming
from veaf_support_bot.bugreport import BugForm
from veaf_support_bot.config import SupportBotConfig
from veaf_support_bot.draft import (
    CANCEL,
    DIFFERENT,
    DRAFT_EXPIRY_SECONDS,
    EDIT,
    EXPIRED,
    FILE,
    MATCH_EXPIRY_SECONDS,
    SAME,
    UNANSWERED,
)
from veaf_support_bot.followup import ThreadConversation, escalation_kind, strip_mentions
from veaf_support_bot.health import ServiceState
from veaf_support_bot.intake import (
    DOCTOR_MAX_CHARS,
    PARAGRAPH_MAX_CHARS,
    SUMMARY_MAX_CHARS,
    BugIntake,
    BugSubmission,
    ThreadHandle,
    escalation_form,
)
from veaf_support_bot.logging_setup import get_logger
from veaf_support_bot.service import InFlightTasks
from veaf_support_bot.suggest import SuggestIntake, SuggestSubmission
from veaf_support_bot.suggestion import COMPONENTS, UNKNOWN_COMPONENT, SuggestionForm, escalated_suggestion
from veaf_support_bot.suggestion import PARAGRAPH_MAX_CHARS as SUGGESTION_PARAGRAPH_MAX_CHARS
from veaf_support_bot.suggestion import SUMMARY_MAX_CHARS as SUGGESTION_SUMMARY_MAX_CHARS
from veaf_support_bot.texts import DEFAULT_LANGUAGE, normalize_language, text


def _intents() -> discord.Intents:
    """Build the gateway intents this service connects with.

    Nothing privileged, which is the whole point. ``guild_messages`` is what delivers the *event*
    for a message posted in the guild; the message's **text** is a separate, privileged intent
    (``message_content``) this service does not ask for — and Discord fills `content` anyway in two
    documented cases, one of which is a message that **mentions the app**.

    So a follow-up works and nothing else is readable: the bot receives an empty `content` for every
    message that does not name it. *It cannot read what is not addressed to it* is a property of the
    connection rather than a rule this code has to keep, which is why the feature was built this way.

    Returns:
        The intents.
    """
    intents = discord.Intents.none()
    intents.guild_messages = True
    return intents


#: Gateway intents. Slash-command options, and the text of a message that mentions the bot — see
#: :func:`_intents` for why that second one needs no privilege.
INTENTS = _intents()

#: Longest question the slash command accepts, mirrored from the handler's own bound.
QUESTION_MAX_LENGTH = 1000

#: No message this bot sends ever pings anybody.
#:
#: Every message it writes carries text it did not author: the asker's own question, echoed into the
#: channel, and the model's answer. Either can contain ``@everyone``, a role mention, or a user
#: mention — deliberately or because the documentation quotes one. Discord resolves mentions in bot
#: messages by permission, so this does not merely rely on the bot never being granted *Mention
#: Everyone*: it removes the question entirely, at the call site, for every message.
NO_MENTIONS = discord.AllowedMentions.none()

#: How long the escalation button stays on an answer. It sits on a public message that nobody is
#: waiting on, so it is measured in "while the thread is still being read" rather than in the
#: interaction budget the draft's buttons live inside.
ESCALATION_EXPIRY_SECONDS = 3600

#: Longest thread name Discord accepts.
THREAD_NAME_CEILING = 100

#: Channel kinds a public follow-up thread can hang off. A thread, a forum post and a direct
#: message cannot, and the report is then filed without a follow-up rather than not filed. Named
#: rather than inlined so a test can stand in front of the one branch that matters here.
THREADABLE: tuple[type, ...] = (discord.TextChannel,)

#: Channel kinds a follow-up post can be opened in. Named for the same reason as
#: :data:`THREADABLE`: it is the one branch that separates "the configured id is the forum this
#: deployment meant" from "it is a text channel, a category, or something in another guild".
FORUMABLE: tuple[type, ...] = (discord.ForumChannel,)

#: Prefix added to a followed thread's name once its issue is closed, so the state is visible
#: in the channel list without opening anything.
CLOSED_MARK = "✅ "


#: Which catalogue key each registered string is translated from.
#:
#: The command picker is the first thing any mission maker sees of this bot, before typing anything,
#: and it is the one surface a per-interaction fix cannot reach: descriptions and choice names are
#: registered **once**, before any interaction exists. Discord solves that with a translation table
#: it stores itself and serves per client language, which is what `VeafTranslator` fills.
#:
#: Keyed by the English source string rather than by a command path: that is what
#: `app_commands.locale_str` carries into `translate`, and building it from the same catalogue the
#: rest of the service reads is what keeps `tests/test_texts.py` covering these too.
_REGISTERED_STRINGS: dict[str, str] = {
    "Ask a question about the VEAF Mission Creation Tools documentation": "command.ask.description",
    "What do you want to know?": "command.ask.question",
    "Report a bug — a short form, and the files you have": "command.bug.description",
    "Your veaf-tools.log or dcs.log, if you have one": "command.bug.log",
    "The .miz the problem happens on": "command.bug.mission",
    "Anything else: a mission.yaml, a configuration file": "command.bug.extra",
    "Suggest an improvement — checked against what already exists": "command.suggest.description",
    "Which part of the toolchain this is about": "command.suggest.component",
}

#: Discord locales that mean "French". A client set to Canadian French gets the French table rather
#: than the English default, which is the whole point of translating this surface at all.
_FRENCH_LOCALES = frozenset({"fr", "fr-FR", "fr-CA"})


class VeafTranslator(app_commands.Translator):
    """Serves Discord the French half of the registered surface.

    What it deliberately does **not** translate is a component's *value*: those are the options of
    `.github/ISSUE_TEMPLATE/feature_request.yml`, word for word, and a translated value is a
    component nobody can filter on. Discord separates a choice's displayed name from its value, so a
    French label over an English value is exactly what this produces.
    """

    async def translate(
        self,
        string: app_commands.locale_str,
        locale: discord.Locale,
        context: app_commands.TranslationContext,
    ) -> str | None:
        """Return the French rendering of one registered string.

        Args:
            string: The source string, as declared at registration.
            locale: The client's language.
            context: What is being translated — unused: the source string is unique enough, and
                keying on it is what lets one table cover descriptions and option names alike.

        Returns:
            The translation, or ``None`` to leave Discord with the declared English. ``None`` is
            also the honest answer for a string nobody added a key for: a missing translation shows
            the original rather than a placeholder.
        """
        if str(locale) not in _FRENCH_LOCALES:
            return None
        key = _REGISTERED_STRINGS.get(str(string))
        return text(key, "fr") if key else None


def _locale_of(interaction: discord.Interaction) -> str:
    """Return the language a form opened from this interaction should be shown in.

    Args:
        interaction: The invoking interaction.

    Returns:
        ``"fr"`` or ``"en"``. Discord reports the client's own locale, which is what makes the
        *shown* half of ticket 01 possible at all: a modal is built when the command is typed, so
        unlike a command description it has an interaction to read.
    """
    return normalize_language(str(interaction.locale) if interaction.locale else None)


def escalation_opener(
    intake: BugIntake,
    turns: list[dict[str, str]],
    lang: str,
    logger: Logger,
    tasks: InFlightTasks | None,
) -> Callable[[discord.Interaction], Awaitable[None]]:
    """Build what a *Report a bug* button does when pressed.

    Shared by the two ways an answer reaches a reader — a slash command and a follow-up in the
    thread — so the escalated report is prepared identically whichever one he came through.

    Args:
        intake: What the escalated report is handed to, passed in rather than read back off an
            exchange so the closure cannot outlive the check that it exists.
        turns: The thread the report starts from, oldest first.
        lang: ``"fr"`` or ``"en"``.
        logger: Logger handed to the report's own modal.
        tasks: Registry a shutdown drains, handed to that modal.

    Returns:
        A coroutine function opening the report form, pre-filled with the thread.
    """

    async def open_form(click: discord.Interaction) -> None:
        """Open the report form on the asker's own click.

        Args:
            click: The click, which is the interaction the modal must answer.
        """
        prefill = escalation_form(
            turns,
            reporter=click.user.display_name,
            reporter_id=str(click.user.id),
            language=lang,
        )
        await click.response.send_modal(BugModal(intake, [], logger, prefill=prefill, tasks=tasks, lang=lang))

    return open_form


def suggestion_opener(
    suggest: SuggestIntake,
    turns: list[dict[str, str]],
    lang: str,
    logger: Logger,
    tasks: InFlightTasks | None,
) -> Callable[[discord.Interaction], Awaitable[None]]:
    """Build what a *Suggest an improvement* button does when pressed.

    The twin of :func:`escalation_opener`: same thread, same pre-filling, the ``/suggest`` form
    instead of the ``/bug`` one, and from there the same draft and the same confirmation as a
    suggestion typed from scratch.

    Args:
        suggest: What the escalated suggestion is handed to.
        turns: The thread the suggestion starts from, oldest first.
        lang: ``"fr"`` or ``"en"``.
        logger: Logger handed to the suggestion form.
        tasks: Registry a shutdown drains, handed to that form.

    Returns:
        A coroutine function opening the suggestion form, pre-filled with the thread.
    """

    async def open_form(click: discord.Interaction) -> None:
        """Open the suggestion form on the clicker's own click.

        Args:
            click: The click, which is the interaction the modal must answer.
        """
        prefill = escalated_suggestion(
            turns,
            asker=click.user.display_name,
            asker_id=str(click.user.id),
            language=lang,
        )
        await click.response.send_modal(
            SuggestModal(suggest, UNKNOWN_COMPONENT, logger, prefill=prefill, tasks=tasks, lang=lang)
        )

    return open_form


class InteractionExchange:
    """The :class:`~veaf_support_bot.ask.Exchange` protocol over a real Discord interaction."""

    def __init__(
        self,
        interaction: discord.Interaction,
        logger: Logger | None = None,
        *,
        intake: BugIntake | None = None,
        tasks: InFlightTasks | None = None,
    ) -> None:
        """Initialize the exchange.

        Args:
            interaction: The interaction the command was invoked with.
            logger: Logger to use; defaults to the service's ``discord`` logger.
            intake: What an escalation hands its form to. ``None`` — a deployment with no checkout,
                where ``/bug`` is not published either — leaves the offer out rather than showing a
                button that leads nowhere.
            tasks: Registry a shutdown drains, passed on to the escalated report's own modal.
        """
        self._interaction = interaction
        self._logger = logger or get_logger("discord")
        self._intake = intake
        self._tasks = tasks
        self._thread: discord.Thread | None = None
        self._message: discord.Message | None = None

    async def defer(self) -> None:
        """Acknowledge the interaction publicly, inside Discord's three-second budget."""
        await self._interaction.response.defer(thinking=True)

    async def announce(self, content: str) -> None:
        """Replace the deferred acknowledgement with the visible question message.

        Args:
            content: The question line.
        """
        await self._interaction.edit_original_response(content=content, allowed_mentions=NO_MENTIONS)

    async def open_thread(self, name: str) -> bool:
        """Open a public thread on the question message.

        Args:
            name: The thread name.

        Returns:
            ``True`` when the thread was created. ``False`` when Discord refused — a missing
            *Create Public Threads* or *Read Message History* permission (the latter answers 403
            *Missing Access*, code 50001), or a channel that cannot hold threads. The
            caller then answers in place rather than losing the answer.
        """
        try:
            anchor = await self._interaction.original_response()
            self._thread = await anchor.create_thread(name=name)
        except (discord.HTTPException, discord.ClientException) as error:
            self._logger.warning(
                "could not open a thread for the question",
                extra={"event": "ask.thread_failed", "error": f"{type(error).__name__}: {error}"},
            )
            self._thread = None
            return False
        return True

    async def post(self, content: str) -> None:
        """Post the first message of the answer, in the thread when there is one.

        Args:
            content: The message content.
        """
        if self._thread is not None:
            self._message = await self._thread.send(content, allowed_mentions=NO_MENTIONS)
        else:
            self._message = await self._interaction.followup.send(content, wait=True, allowed_mentions=NO_MENTIONS)

    async def edit(self, content: str) -> None:
        """Replace the content of the message :meth:`post` created.

        A failed intermediate edit is swallowed on purpose: Discord rate-limits edits, and losing a
        progress update must not lose the answer. The final edit carries the same risk and the same
        handling — what would be worse is the exception escaping into the gateway's task, where it
        becomes an unhandled error and no message at all.

        Args:
            content: The new content.
        """
        if self._message is None:
            await self.post(content)
            return
        try:
            await self._message.edit(content=content, allowed_mentions=NO_MENTIONS)
        except discord.HTTPException as error:
            self._logger.warning(
                "could not edit the answer message",
                extra={"event": "ask.edit_failed", "error": f"{type(error).__name__}: {error}"},
            )

    async def offer_escalation(self, turns: list[dict[str, str]], lang: str) -> None:
        """Attach a *Report a bug* button to the answer, carrying the thread into the form.

        Never raises: the answer is already posted by the time this runs, and losing it to a failure
        while adding a button would trade the thing that worked for the thing that did not.

        Args:
            turns: The thread so far, oldest first.
            lang: ``"fr"`` or ``"en"``.
        """
        if self._intake is None or self._message is None:
            return
        view = _EscalationView(
            label=text("escalate.button", lang),
            open_form=self._escalation_opener(self._intake, turns, lang),
            logger=self._logger,
        )
        try:
            view.message = await self._message.edit(view=view, allowed_mentions=NO_MENTIONS)
        except discord.HTTPException as error:
            self._logger.warning(
                "could not offer the escalation button",
                extra={"event": "ask.escalation_failed", "error": type(error).__name__},
            )

    def _escalation_opener(
        self, intake: BugIntake, turns: list[dict[str, str]], lang: str
    ) -> Callable[[discord.Interaction], Awaitable[None]]:
        """Build what the escalation button does when pressed.

        Args:
            intake: What the escalated report is handed to, passed in rather than read back off
                the exchange so the closure cannot outlive the check that it exists.
            turns: The thread so far, oldest first.
            lang: ``"fr"`` or ``"en"``.

        Returns:
            A coroutine function opening the report form, pre-filled with the thread.
        """
        return escalation_opener(intake, turns, lang, self._logger, self._tasks)

    async def thread_id(self) -> str | None:
        """Return the thread the answer went into, when one was opened.

        Returns:
            The thread id as a string, or ``None`` when the answer was posted in the channel
            because no thread could be opened — nothing to continue there.
        """
        return None if self._thread is None else str(self._thread.id)


class ThreadExchange:
    """The :class:`~veaf_support_bot.ask.Exchange` protocol over a follow-up posted in a thread.

    Same handler, same order of steps, same failure handling — only the Discord side differs, and it
    differs by being simpler: there is no interaction to acknowledge and no thread to open, because
    the reader is already standing in the one his question continues.
    """

    def __init__(
        self,
        channel: discord.abc.Messageable,
        thread_id: str,
        logger: Logger | None = None,
        *,
        intake: BugIntake | None = None,
        tasks: InFlightTasks | None = None,
    ) -> None:
        """Initialize the exchange.

        Args:
            channel: Where to write, which is the thread the mention was posted in.
            thread_id: That thread's id, passed rather than read off the channel: the client runs
                with a cold cache, so what arrives with a message may be a partial channel that
                answers nothing else.
            logger: Logger to use; defaults to the service's ``discord`` logger.
            intake: What an escalation hands its form to, as for a slash command.
            tasks: Registry a shutdown drains, passed on to the escalated report's own modal.
        """
        self._channel = channel
        self._thread_id = thread_id
        self._logger = logger or get_logger("discord")
        self._intake = intake
        self._tasks = tasks
        self._message: discord.Message | None = None

    async def defer(self) -> None:
        """Do nothing: a message is not an interaction, and Discord is not counting to three."""
        return None

    async def announce(self, content: str) -> None:
        """Say something in the thread before the answer — in practice, a quota refusal.

        Args:
            content: What to say.
        """
        await self._send(content)

    async def open_thread(self, name: str) -> bool:
        """Report that a thread exists, because the exchange is already inside one.

        Args:
            name: Ignored; nothing is created.

        Returns:
            Always ``True``.
        """
        return True

    async def post(self, content: str) -> None:
        """Post the message the answer will be streamed into.

        Args:
            content: The placeholder.
        """
        self._message = await self._send(content)

    async def edit(self, content: str) -> None:
        """Replace the content of the message :meth:`post` created.

        A failed intermediate edit is swallowed for the same reason as in a slash-command exchange:
        Discord rate-limits edits, and losing a progress update must not lose the answer.

        Args:
            content: The new content.
        """
        if self._message is None:
            await self.post(content)
            return
        try:
            await self._message.edit(content=content, allowed_mentions=NO_MENTIONS)
        except discord.HTTPException as error:
            self._logger.warning(
                "could not edit the follow-up answer",
                extra={"event": "followup.edit_failed", "error": f"{type(error).__name__}: {error}"},
            )

    async def offer_escalation(self, turns: list[dict[str, str]], lang: str) -> None:
        """Attach a *Report a bug* button to the answer, as a slash command would.

        A follow-up is where an unsatisfying answer most often ends up — the reader has already
        tried once — so this is the last place the offer should be missing.

        Args:
            turns: The thread so far, oldest first.
            lang: ``"fr"`` or ``"en"``.
        """
        if self._intake is None or self._message is None:
            return
        view = _EscalationView(
            label=text("escalate.button", lang),
            open_form=escalation_opener(self._intake, turns, lang, self._logger, self._tasks),
            logger=self._logger,
        )
        try:
            view.message = await self._message.edit(view=view, allowed_mentions=NO_MENTIONS)
        except discord.HTTPException as error:
            self._logger.warning(
                "could not offer the escalation button on a follow-up",
                extra={"event": "followup.escalation_failed", "error": type(error).__name__},
            )

    async def thread_id(self) -> str | None:
        """Return the thread the conversation lives in.

        Returns:
            The thread id, which is the same one the follow-up was recognised by.
        """
        return self._thread_id

    async def _send(self, content: str) -> discord.Message:
        """Write one message into the thread.

        Args:
            content: What to write.

        Returns:
            The message.
        """
        return await self._channel.send(content, allowed_mentions=NO_MENTIONS)


class SupportBotClient(discord.Client):
    """The gateway connection, and the readiness it publishes."""

    def __init__(
        self,
        config: SupportBotConfig,
        state: ServiceState,
        handler: AskHandler,
        tasks: InFlightTasks | None = None,
        intake: BugIntake | None = None,
        suggest: SuggestIntake | None = None,
        **kwargs: Any,
    ) -> None:
        """Initialize the client without connecting.

        Args:
            config: The resolved configuration.
            state: The state object readiness is published on.
            handler: The ``/ask`` handler.
            tasks: The registry a shutdown drains. An exchange that is not registered there is one
                ``docker stop`` can cut in half, leaving a placeholder that is never edited.
            intake: The ``/bug`` intake. ``None`` when the service has no checkout, in which case
                ``/bug`` is not published at all — a command that answers "I cannot do this" is
                worse than one that is not there.
            suggest: The ``/suggest`` flow. ``None`` when the service has no checkout, in which
                case it is not published either: everything it publishes goes through a redactor
                bound to a checkout, so without one it could prepare a request and never file it.
            **kwargs: Passed to :class:`discord.Client`.
        """
        super().__init__(intents=INTENTS, **kwargs)
        self._config = config
        self._state = state
        self._handler = handler
        self._tasks = tasks
        self._intake = intake
        self._suggest = suggest
        self._logger = get_logger("discord")
        self.tree = app_commands.CommandTree(self)
        register_commands(self.tree, handler, self._logger, tasks, intake)
        if intake is not None:
            register_bug_command(self.tree, intake, self._logger, tasks)
        if suggest is not None:
            register_suggest_command(self.tree, suggest, self._logger, tasks)

    @property
    def guild(self) -> discord.Object:
        """Return the one guild the commands are synced to.

        Returns:
            A reference to the configured guild.
        """
        return discord.Object(id=self._config.discord_guild_id)

    @property
    def followup_forum_id(self) -> int:
        """Return the forum channel a ``/bug`` or ``/suggest`` follow-up is opened in.

        Published on the client because that is what every exchange already has a reference to,
        and the id is a single deployment-wide setting rather than something a command carries.

        Returns:
            The configured channel id, or ``0`` when there is no forum and the follow-up hangs off
            a public anchor instead.
        """
        return self._config.discord_forum_channel_id

    @property
    def followup_forum_tags(self) -> dict[str, str]:
        """Return the forum tag each flow's post is opened under, by the flow's log prefix.

        Keyed by the prefix the exchange already knows itself as (``bug`` / ``suggest``), so the
        adapter picks its own tag without a second setting threaded down to it.

        Returns:
            A mapping of flow name to tag name, as the forum spells it.
        """
        return {"bug": self._config.forum_tag_bug, "suggest": self._config.forum_tag_suggestion}

    async def setup_hook(self) -> None:
        """Publish the command set to the configured guild, before the gateway goes live."""
        # Before the copy and the sync, because the translations are what gets *uploaded* with the
        # commands: a translator installed afterwards would sit there translating nothing until the
        # next restart.
        await self.tree.set_translator(VeafTranslator())
        self.tree.copy_global_to(guild=self.guild)
        synced = await self.tree.sync(guild=self.guild)
        self._logger.info(
            "commands synced",
            extra={
                "event": "discord.commands_synced",
                "guild": self._config.discord_guild_id,
                "commands": [command.name for command in synced],
            },
        )

    async def on_message(self, message: discord.Message) -> None:
        """Continue an ``/ask`` when the bot is mentioned in the thread it opened.

        Every other message is dropped, and mostly it was never readable in the first place: without
        the privileged content intent Discord delivers an empty ``content`` for anything that does
        not name the bot.

        Args:
            message: The message that arrived.
        """
        try:
            await self._maybe_followup(message)
        except Exception as error:
            # The gateway's own handler logs and moves on, which would leave the mention answered by
            # nothing at all. Logged here, where the event is named.
            self._logger.exception(
                "a mention could not be handled",
                extra={"event": "followup.crashed", "error": type(error).__name__},
            )

    async def _maybe_followup(self, message: discord.Message) -> None:
        """Decide whether a message is a follow-up, and run it when it is.

        Four conditions, each closing a way this becomes noise or a loop: the bot is mentioned, the
        thread is one it opened for an ``/ask``, the author is a human, and something was actually
        asked.

        Args:
            message: The message that arrived.
        """
        memory = self._handler.memory
        if memory is None or self.user is None:
            return
        # Ourselves first: every answer this service posts quotes the reader's question, mention
        # included, so a bot that answered its own messages would answer for ever.
        if message.author.bot or message.author.id == self.user.id:
            return
        if not any(mentioned.id == self.user.id for mentioned in message.mentions):
            return
        thread_id = str(message.channel.id)
        conversation = memory.conversation(thread_id)
        if conversation is None:
            forgotten = memory.forgotten_language(thread_id)
            if forgotten is not None:
                # The reader is following an invitation the bot itself wrote at the end of its
                # answer. Silence there reads as a breakage; a thread this service never opened —
                # somebody else's, or a `/bug` thread — says nothing at all.
                await message.channel.send(text("ask.followup.forgotten", forgotten), allowed_mentions=NO_MENTIONS)
            return
        question = strip_mentions(message.content, str(self.user.id))
        if not question:
            return
        kind = escalation_kind(question)
        if kind is not None and await self._offer_thread_escalation(message, kind, conversation):
            return
        context = AskContext(
            user_id=str(message.author.id),
            user_display=message.author.display_name,
            question=question,
            locale=conversation.lang,
            conversation=conversation,
        )
        exchange = ThreadExchange(message.channel, thread_id, self._logger, intake=self._intake, tasks=self._tasks)
        self._logger.info(
            "a follow-up was asked in a thread",
            extra={"event": "followup.received", "user": context.user_id, "discord_thread": thread_id},
        )
        if self._tasks is None:
            await self._handler.handle(exchange, context)
        else:
            # Tracked like a slash-command exchange, so a shutdown waits for the final edit instead
            # of leaving a placeholder in the thread for ever.
            await self._tasks.track(self._handler.handle(exchange, context), name=f"followup:{context.user_id}")

    async def _offer_thread_escalation(
        self, message: discord.Message, kind: str, conversation: ThreadConversation
    ) -> bool:
        """Answer a mention with ``bug`` or ``suggest`` by offering the pre-filled form.

        A message is not an interaction, and only an interaction can open a form: so the bot answers
        with a button, and the click opens it. From there it is the ordinary ``/bug`` or ``/suggest``
        flow, where the draft is shown and nothing is filed without the confirmation it asks for.

        Args:
            message: The mention.
            kind: ``"bug"`` or ``"suggest"``.
            conversation: The thread's record, which is what the form is filled from.

        Returns:
            ``True`` when the offer was made. ``False`` when that flow is not published on this
            deployment, so the mention is answered as the question it then is.
        """
        lang = conversation.lang
        turns = conversation.turns or [{"role": "user", "content": conversation.question}]
        if kind == "bug" and self._intake is not None:
            label = text("escalate.button", lang)
            open_form = escalation_opener(self._intake, turns, lang, self._logger, self._tasks)
            emoji = "🐞"
        elif kind == "suggest" and self._suggest is not None:
            label = text("escalate.button.suggest", lang)
            open_form = suggestion_opener(self._suggest, turns, lang, self._logger, self._tasks)
            emoji = "💡"
        else:
            return False
        view = _EscalationView(label=label, open_form=open_form, logger=self._logger, emoji=emoji)
        self._logger.info(
            "a thread escalation was offered",
            extra={
                "event": "followup.escalation_offered",
                "kind": kind,
                "user": str(message.author.id),
                "discord_thread": str(message.channel.id),
            },
        )
        try:
            view.message = await message.channel.send(
                text(f"escalate.ready.{kind}", lang), view=view, allowed_mentions=NO_MENTIONS
            )
        except discord.HTTPException as error:
            self._logger.warning(
                "could not offer the thread escalation",
                extra={"event": "followup.escalation_failed", "error": type(error).__name__},
            )
        return True

    async def on_ready(self) -> None:
        """Mark the service ready: the gateway is connected and commands can arrive."""
        self._state.mark_ready()
        self._logger.info(
            "connected to the gateway",
            extra={"event": "discord.ready", "user": str(self.user), "guilds": len(self.guilds)},
        )

    async def on_resumed(self) -> None:
        """Mark the service ready again after a resumed session."""
        self._state.mark_ready()
        self._logger.info("gateway session resumed", extra={"event": "discord.resumed"})

    async def on_disconnect(self) -> None:
        """Mark the service not ready: nothing can reach it while the gateway is down."""
        self._state.mark_not_ready("gateway-disconnected")
        self._logger.warning("disconnected from the gateway", extra={"event": "discord.disconnected"})


class DiscordGateway:
    """Adapts :class:`discord.Client` to the service's :class:`~veaf_support_bot.service.Gateway`.

    Only to hold the token: ``Client.start`` takes it as an argument, and the lifecycle must not
    have to carry a secret around to close a connection.
    """

    def __init__(self, client: discord.Client, token: str) -> None:
        """Initialize the adapter.

        Args:
            client: The Discord client.
            token: The bot token.
        """
        self.client = client
        self._token = token

    async def start(self) -> None:
        """Connect and serve until :meth:`close` is called."""
        await self.client.start(self._token)

    async def close(self) -> None:
        """Disconnect and release the connection."""
        await self.client.close()


def register_commands(
    tree: app_commands.CommandTree,
    handler: AskHandler,
    logger: Logger,
    tasks: InFlightTasks | None = None,
    intake: BugIntake | None = None,
) -> None:
    """Attach ``/ask`` to a command tree.

    Split out of the client so the registration itself is testable: a handler that works and a
    command nobody attached is exactly the shape of bug this repository has shipped green before.

    Args:
        tree: The command tree to attach to.
        handler: The handler the command delegates to.
        logger: Logger for failures that escape the handler.
        tasks: Registry a shutdown drains; the exchange is run as a tracked task when given.
        intake: What an unsatisfying answer escalates to. ``None`` leaves the offer out — the same
            deployment where ``/bug`` is not published at all.
    """

    @tree.command(name="ask", description="Ask a question about the VEAF Mission Creation Tools documentation")
    @app_commands.describe(question="What do you want to know?")
    async def ask(interaction: discord.Interaction, question: app_commands.Range[str, 1, QUESTION_MAX_LENGTH]) -> None:
        """Answer a documentation question in a public thread.

        Args:
            interaction: The invoking interaction.
            question: The question asked.
        """
        context = AskContext(
            user_id=str(interaction.user.id),
            user_display=interaction.user.display_name,
            question=question,
            locale=str(interaction.locale) if interaction.locale else None,
        )
        exchange = InteractionExchange(interaction, logger, intake=intake, tasks=tasks)
        try:
            if tasks is None:
                await handler.handle(exchange, context)
            else:
                # Awaited, not fired and forgotten: the interaction must stay alive for the whole
                # exchange. Tracking it is what makes a shutdown wait for the final edit instead of
                # leaving a "thinking" placeholder on the server forever.
                await tasks.track(handler.handle(exchange, context), name=f"ask:{context.user_id}")
        except Exception as error:
            # The gateway swallows a handler exception into a log nobody reads, and the user is left
            # with a "thinking" message that never resolves — the silent failure this service exists
            # to make impossible.
            logger.exception(
                "the /ask exchange failed",
                extra={"event": "ask.crashed", "user": context.user_id, "error": type(error).__name__},
            )
            raise


class ModalExchange:
    """The :class:`~veaf_support_bot.exchange.ThreadExchange` protocol over a modal submission.

    Ephemeral throughout. The preparation is a private step: it says what the service read and what
    it could not, which concerns the reporter and nobody else. What becomes public is the issue, and
    it is opened only when the button below is pressed.

    The two questions — *is this your bug already reported?* and *does this go?* — are asked on the
    reporter's own message, one after the other, and both are bounded in time. Their timeouts add up
    to less than the fifteen minutes Discord keeps the interaction token alive, because the last
    thing this exchange does is write the answer onto that same message.
    """

    def __init__(
        self,
        interaction: discord.Interaction,
        reopen: Callable[[discord.Interaction], Awaitable[None]] | None = None,
        logger: Logger | None = None,
        event_prefix: str = "bug",
    ) -> None:
        """Initialize the exchange.

        Args:
            interaction: The modal submission interaction.
            reopen: What the *Edit* button does — opens the form again, on the button's own
                interaction. ``None`` leaves the button out, which is what an escalation with no
                form behind it needs.
            logger: Logger to use; defaults to the service's ``discord`` logger.
            event_prefix: What this exchange calls itself in the log. Two flows share this adapter,
                and an operator counting one command's failures must not be shown the other's —
                every failure here was reported as ``bug.*`` whichever command produced it.
        """
        self._interaction = interaction
        self._reopen = reopen
        self._logger = logger or get_logger("discord")
        self._event_prefix = event_prefix

    async def defer(self) -> None:
        """Acknowledge the submission privately, inside Discord's three-second budget."""
        await self._interaction.response.defer(thinking=True, ephemeral=True)

    async def post(self, content: str) -> None:
        """Replace the acknowledgement with what the service made of the report.

        The buttons are cleared with it: a message that still offers *File the issue* after the
        issue was filed is an invitation to file it twice.

        Args:
            content: The message content.
        """
        await self._interaction.edit_original_response(content=content, view=None, allowed_mentions=NO_MENTIONS)

    async def open_followup_thread(self, name: str) -> ThreadHandle:
        """Open the public thread the issue's news will come back into.

        Two ways, in order. When a forum channel is configured, the follow-up is a **post** in it:
        that is where a long-lived thread with a title and a state of its own belongs, and it keeps
        the channel the command was used in free of anchors. Otherwise — and whenever the forum
        cannot be reached — a thread cannot hang off an ephemeral response, so this posts a short
        public anchor in the channel and threads off it.

        Either way, what `/bug` makes public on its own is only this: the report itself is on the
        issue, and the preparation stays in the reporter's ephemeral message.

        Args:
            name: The thread name.

        Returns:
            Where it was opened, or an empty handle when Discord refused — most often a missing
            *Create Posts* / *Create Public Threads*, or a channel that cannot hold threads. The
            report is filed either way; what is lost is the follow-up.
        """
        forum = await self._open_forum_post(name)
        if forum.opened:
            return forum
        raw = self._interaction.channel
        if not isinstance(raw, THREADABLE):
            # A thread, a forum post, a DM: nothing to hang a public thread off. Reported rather
            # than raised, because it must not cost the report.
            self._logger.warning(
                "no follow-up thread: the command was not used in a text channel",
                extra={"event": f"{self._event_prefix}.thread_channel", "channel": type(raw).__name__},
            )
            return ThreadHandle()
        # THREADABLE is the runtime check — named so a test can stand in front of this one branch —
        # and this is the same statement for the type checker, which cannot read a tuple built at
        # module scope.
        channel = cast(discord.TextChannel, raw)
        try:
            anchor = await channel.send(name, allowed_mentions=NO_MENTIONS)
            thread = await anchor.create_thread(name=name[:THREAD_NAME_CEILING])
        except (discord.HTTPException, discord.ClientException) as error:
            self._logger.warning(
                "no follow-up thread could be opened",
                extra={"event": f"{self._event_prefix}.thread_failed", "error": f"{type(error).__name__}: {error}"},
            )
            return ThreadHandle()
        return ThreadHandle(channel_id=channel.id, thread_id=thread.id, url=thread.jump_url, handle=thread)

    async def _open_forum_post(self, name: str) -> ThreadHandle:
        """Open the follow-up as a post in the configured forum channel.

        Every way this can fail returns an empty handle and a warning rather than raising: the
        caller then falls back to the anchored thread, and none of it may cost the report. A forum
        that is misconfigured today must not be the reason a report has no follow-up.

        The forum is resolved through the API when the cache does not hold it, because the bot runs
        on :data:`INTENTS` — with no cache to fill, ``get_channel`` answers ``None`` for a channel
        that is perfectly reachable.

        Args:
            name: The post's title, which Discord also needs as its opening message.

        Returns:
            Where the post was opened, or an empty handle when no forum is configured or it could
            not be used.
        """
        client = self._interaction.client
        # Read off the client rather than threaded through four constructors: the id is one
        # deployment-wide setting, and this adapter already reaches the client to resolve a thread.
        forum_id = int(getattr(client, "followup_forum_id", 0) or 0)
        if forum_id <= 0:
            return ThreadHandle()
        channel = client.get_channel(forum_id)
        try:
            if channel is None:
                channel = await client.fetch_channel(forum_id)
        except (discord.HTTPException, discord.ClientException) as error:
            self._logger.warning(
                "the follow-up forum could not be reached",
                extra={"event": f"{self._event_prefix}.forum_unreachable", "error": f"{type(error).__name__}: {error}"},
            )
            return ThreadHandle()
        if not isinstance(channel, FORUMABLE):
            # An id pointing at a text channel, a category, or a channel in another guild. Said out
            # loud: the deployment believes it configured a forum, and silence would let it keep
            # believing that while every follow-up quietly went somewhere else.
            self._logger.warning(
                "the configured follow-up channel is not a forum",
                extra={"event": f"{self._event_prefix}.forum_kind", "channel": type(channel).__name__},
            )
            return ThreadHandle()
        # Same statement twice, as above: FORUMABLE is the runtime check a test stands in front of,
        # and this is what the type checker reads.
        forum = cast(discord.ForumChannel, channel)
        tags = self._tags_of(forum)
        try:
            created = await forum.create_thread(
                name=name[:THREAD_NAME_CEILING], content=name, allowed_mentions=NO_MENTIONS, applied_tags=tags
            )
        except (discord.HTTPException, discord.ClientException) as error:
            # Most often a missing *Create Posts*, or — when no tag was applied — a forum that
            # requires one on every post. Both end here, and both keep the anchored thread.
            self._logger.warning(
                "no follow-up post could be opened in the forum",
                extra={"event": f"{self._event_prefix}.forum_failed", "error": f"{type(error).__name__}: {error}"},
            )
            return ThreadHandle()
        thread = created.thread
        return ThreadHandle(channel_id=channel.id, thread_id=thread.id, url=thread.jump_url, handle=thread)

    def _tags_of(self, forum: discord.ForumChannel) -> list[discord.ForumTag]:
        """Return the forum tag this flow's post carries, when the forum has it.

        A forum can be set to require a tag on every post — the VEAF one is — and Discord refuses an
        untagged post there outright. The tag is looked up by **name**, case-insensitively, because
        that is the only form a deployment can write down: the interface has no *Copy Tag ID*.

        A name the forum does not carry is not treated as a failure. The post is attempted with no
        tag, which every forum that does not require one accepts; the refusal, if it comes, is the
        caller's fallback. What must not happen is a silent mismatch, so the warning names the tags
        the forum actually has — that line is what turns "the forum does not work" into "the tag is
        called *bugs*, not *bug*".

        Args:
            forum: The resolved forum channel.

        Returns:
            A single-tag list, or an empty one when nothing matched or nothing was configured.
        """
        wanted = str(getattr(self._interaction.client, "followup_forum_tags", {}).get(self._event_prefix, "")).strip()
        if not wanted:
            return []
        for tag in forum.available_tags:
            if tag.name.casefold() == wanted.casefold():
                return [tag]
        self._logger.warning(
            "the configured forum tag is not one this forum carries",
            extra={
                "event": f"{self._event_prefix}.forum_tag_missing",
                "wanted": wanted,
                "available": [tag.name for tag in forum.available_tags],
            },
        )
        return []

    async def post_in_thread(self, handle: ThreadHandle, content: str) -> None:
        """Post the opening message inside the follow-up thread.

        Args:
            handle: The thread that was opened.
            content: What to post.
        """
        thread = handle.handle if handle.handle is not None else self._interaction.client.get_channel(handle.thread_id)
        if not hasattr(thread, "send"):
            # Nothing to post through. Said out loud rather than skipped: the reporter would
            # otherwise be left with a public thread and no idea which issue it belongs to.
            self._logger.warning(
                "the follow-up thread could not be reached to announce the issue",
                extra={"event": f"{self._event_prefix}.thread_unreachable", "discord_thread": handle.thread_id},
            )
            return
        try:
            await thread.send(content, allowed_mentions=NO_MENTIONS)
        except discord.HTTPException as error:
            self._logger.warning(
                "the follow-up thread could not be opened with a message",
                extra={"event": f"{self._event_prefix}.thread_message_failed", "error": type(error).__name__},
            )

    async def decide(self, content: str, lang: str) -> str:
        """Show the draft with its buttons and wait for one to be pressed.

        Args:
            content: The draft, rendered and bounded.
            lang: ``"fr"`` or ``"en"``.

        Returns:
            One of :data:`~veaf_support_bot.draft.CHOICES`. A silence returns
            :data:`~veaf_support_bot.draft.EXPIRED` and a Discord failure returns
            :data:`~veaf_support_bot.draft.CANCEL` — both leave the tracker untouched, which is the
            only safe way for this step to fail.
        """
        view = _ChoiceView(default=EXPIRED, timeout=DRAFT_EXPIRY_SECONDS)
        view.add_item(_ChoiceButton(FILE, text("draft.button.file", lang), discord.ButtonStyle.success))
        if self._reopen is not None:
            view.add_item(_EditButton(text("draft.button.edit", lang), self._reopen))
        view.add_item(_ChoiceButton(CANCEL, text("draft.button.cancel", lang), discord.ButtonStyle.secondary))
        return await self._ask(content, view, on_failure=CANCEL, event="bug.draft_failed")

    async def confirm(self, content: str, lang: str) -> str:
        """Show a prior-art match with its evidence and wait for the reporter's answer.

        Args:
            content: The proposal, with its evidence.
            lang: ``"fr"`` or ``"en"``.

        Returns:
            :data:`~veaf_support_bot.draft.SAME` when he pressed *yes, that is it*;
            :data:`~veaf_support_bot.draft.DIFFERENT` when he said his is different; and
            :data:`~veaf_support_bot.draft.UNANSWERED` for a silence **and** for a Discord that
            refused to display the question. Both of the last two used to be reported as *he said
            his is different*, which put an opinion in the issue that nobody had expressed. What
            they share is that only the first may stop a report.
        """
        view = _ChoiceView(default=UNANSWERED, timeout=MATCH_EXPIRY_SECONDS)
        view.add_item(_ChoiceButton(SAME, text("match.button.same", lang), discord.ButtonStyle.primary))
        view.add_item(_ChoiceButton(DIFFERENT, text("match.button.different", lang), discord.ButtonStyle.secondary))
        return await self._ask(content, view, on_failure=UNANSWERED, event="bug.match_failed")

    async def _ask(self, content: str, view: _ChoiceView, *, on_failure: str, event: str) -> str:
        """Put one question on the reporter's message and wait for it to be answered.

        Args:
            content: What the question says.
            view: The buttons, and what a silence means.
            on_failure: The answer to return when Discord refuses to show the question at all.
            event: Log event for that refusal.

        Returns:
            The answer.
        """
        try:
            await self._interaction.edit_original_response(content=content, view=view, allowed_mentions=NO_MENTIONS)
        except discord.HTTPException as error:
            self._logger.warning(
                "the question could not be shown, so its safe answer is used",
                extra={"event": event, "error": type(error).__name__, "answer": on_failure},
            )
            return on_failure
        await view.wait()
        return view.choice


class _ChoiceButton(discord.ui.Button["_ChoiceView"]):
    """A button that records one answer and ends the wait.

    Args:
        choice: What clicking it means.
        label: What it says.
        style: How it looks.
    """

    def __init__(self, choice: str, label: str, style: discord.ButtonStyle) -> None:
        super().__init__(label=label, style=style)
        self.choice = choice

    async def callback(self, interaction: discord.Interaction) -> None:
        """Record the answer, acknowledge the click, and release the waiter.

        The acknowledgement is a deferred update rather than a message: what the reporter is told
        next is written by the intake onto the *original* response, and a second message here would
        say it twice.

        Args:
            interaction: The click.
        """
        view = self.view
        if view is not None:
            view.choose(self.choice)
        await interaction.response.defer()


class _ChoiceView(discord.ui.View):
    """One question, its buttons, and the answer nobody gave.

    The message these hang off is **ephemeral**, so only the reporter can see it and only he can
    click: there is no second person to guard against. What has to be guarded is time — a view whose
    timeout fires without a click leaves :attr:`choice` at whatever the caller decided a silence
    means, which is never "publish".

    Attributes:
        choice: The answer, or the default the caller built it with.
    """

    def __init__(self, *, default: str, timeout: float) -> None:
        """Initialize the view.

        Args:
            default: The answer a silence produces.
            timeout: Seconds before the silence is final.
        """
        super().__init__(timeout=timeout)
        self.choice = default

    def choose(self, choice: str) -> None:
        """Record an answer and stop waiting.

        Args:
            choice: The answer.
        """
        self.choice = choice
        self.stop()


class _EditButton(discord.ui.Button["_ChoiceView"]):
    """The button that reopens the form instead of answering with a message.

    Opening a modal has to be the *first* response to the interaction that opened it, so this button
    cannot defer first the way the others do.

    Args:
        label: What it says.
        reopen: What actually opens the form.
    """

    def __init__(self, label: str, reopen: Callable[[discord.Interaction], Awaitable[None]]) -> None:
        super().__init__(label=label, style=discord.ButtonStyle.primary)
        self._reopen = reopen

    async def callback(self, interaction: discord.Interaction) -> None:
        """Reopen the form, then end the wait.

        Args:
            interaction: The click.
        """
        await self._reopen(interaction)
        view = self.view
        if view is not None:
            view.choose(EDIT)


class _EscalationView(discord.ui.View):
    """The *Report a bug* button that hangs off an answer, until it stops being offered.

    Unlike the draft's buttons, this one sits on a **public** message that outlives the exchange, so
    it has to clean up after itself: when the view expires the button is removed rather than left
    to answer a click with *this interaction failed*.

    Attributes:
        message: The message the button is attached to, so the timeout can take it off.
    """

    def __init__(
        self,
        *,
        label: str,
        open_form: Callable[[discord.Interaction], Awaitable[None]],
        logger: Logger,
        emoji: str = "🐞",
    ) -> None:
        """Initialize the view.

        Args:
            label: What the button says.
            open_form: What pressing it does.
            logger: Logger for a failed clean-up.
            emoji: What the button shows beside its label.
        """
        super().__init__(timeout=ESCALATION_EXPIRY_SECONDS)
        self.message: discord.Message | None = None
        self._logger = logger
        self.add_item(_EscalateButton(label, open_form, emoji))

    async def on_timeout(self) -> None:
        """Take the button off the answer once it is no longer live."""
        if self.message is None:
            return
        try:
            await self.message.edit(view=None)
        except discord.HTTPException as error:
            self._logger.warning(
                "could not remove the escalation button",
                extra={"event": "ask.escalation_cleanup_failed", "error": type(error).__name__},
            )


class _EscalateButton(discord.ui.Button["_EscalationView"]):
    """The button that opens the report form on the asker's own click.

    Args:
        label: What it says.
        open_form: What pressing it does.
        emoji: What it shows beside its label.
    """

    def __init__(
        self, label: str, open_form: Callable[[discord.Interaction], Awaitable[None]], emoji: str = "🐞"
    ) -> None:
        super().__init__(label=label, style=discord.ButtonStyle.secondary, emoji=emoji)
        self._open_form = open_form

    async def callback(self, interaction: discord.Interaction) -> None:
        """Open the form.

        The button stays on the message: a second reader of the same thread may want it too, and
        the answer is public.

        Args:
            interaction: The click.
        """
        await self._open_form(interaction)


class BugModal(discord.ui.Modal):
    """The five fields ``.github/ISSUE_TEMPLATE/bug_report.yml`` needs, and nothing more.

    Version and component are **not** asked. They come from the ``doctor`` block, or the issue says
    they are missing — asking a reporter for a version is how a report ends up saying "latest".
    """

    def __init__(
        self,
        intake: BugIntake,
        attachments: list[Incoming],
        logger: Logger,
        *,
        prefill: BugForm | None = None,
        tasks: InFlightTasks | None = None,
        lang: str = DEFAULT_LANGUAGE,
    ) -> None:
        """Build the modal.

        Args:
            intake: What the submission is handed to.
            attachments: The files the command carried, already flattened.
            logger: Logger for a failure that escapes the handler.
            prefill: Answers to open the form with — what *Edit* gives back to the reporter, and
                what an escalation from ``/ask`` carries in. A reporter who has to retype four
                fields to fix a typo in one does not fix the typo.
            tasks: Registry a shutdown drains. The submission is its own interaction, living for
                fifteen minutes across two questions, so it is the one that has to be tracked.
            lang: The language the form is *shown* in. Read off the interaction that opens it, which
                is possible precisely because a modal is built when the command is typed — the
                command's own description is not, which is what the translator further down is for.
        """
        super().__init__(title=text("form.bug.title", lang), timeout=None)
        self._intake = intake
        self._attachments = attachments
        self._logger = logger
        self._tasks = tasks
        self.summary: discord.ui.TextInput[BugModal] = discord.ui.TextInput(
            label=text("form.bug.summary", lang),
            style=discord.TextStyle.short,
            max_length=SUMMARY_MAX_CHARS,
            required=True,
            default=prefill.summary if prefill else None,
        )
        self.happened: discord.ui.TextInput[BugModal] = discord.ui.TextInput(
            label=text("form.bug.happened", lang),
            style=discord.TextStyle.paragraph,
            max_length=PARAGRAPH_MAX_CHARS,
            required=True,
            default=prefill.happened if prefill else None,
        )
        self.expected: discord.ui.TextInput[BugModal] = discord.ui.TextInput(
            label=text("form.bug.expected", lang),
            style=discord.TextStyle.paragraph,
            max_length=PARAGRAPH_MAX_CHARS,
            required=True,
            default=prefill.expected if prefill else None,
        )
        self.steps: discord.ui.TextInput[BugModal] = discord.ui.TextInput(
            label=text("form.bug.steps", lang),
            style=discord.TextStyle.paragraph,
            max_length=PARAGRAPH_MAX_CHARS,
            required=True,
            default=prefill.steps if prefill else None,
        )
        self.doctor: discord.ui.TextInput[BugModal] = discord.ui.TextInput(
            label=text("form.bug.doctor", lang),
            style=discord.TextStyle.paragraph,
            max_length=DOCTOR_MAX_CHARS,
            required=False,
            default=prefill.doctor if prefill else None,
        )
        for item in (self.summary, self.happened, self.expected, self.steps, self.doctor):
            self.add_item(item)

    def submission(self, interaction: discord.Interaction) -> BugSubmission:
        """Turn the filled modal into what the intake consumes.

        Args:
            interaction: The submission interaction.

        Returns:
            The submission.
        """
        return BugSubmission(
            form=BugForm(
                summary=str(self.summary.value),
                happened=str(self.happened.value),
                expected=str(self.expected.value),
                steps=str(self.steps.value),
                doctor=str(self.doctor.value or ""),
                reporter=interaction.user.display_name,
                reporter_id=str(interaction.user.id),
                language=str(interaction.locale) if interaction.locale else "fr",
            ),
            attachments=self._attachments,
            roles=role_ids_of(interaction.user),
        )

    async def on_submit(self, interaction: discord.Interaction) -> None:
        """Run the deterministic pass, then ask the reporter what to do with what it produced.

        Args:
            interaction: The submission interaction.
        """
        submission = self.submission(interaction)

        async def reopen(click: discord.Interaction) -> None:
            """Give the form back, with his answers still in it.

            Args:
                click: The *Edit* click, which is the interaction the modal must answer.
            """
            await click.response.send_modal(
                BugModal(
                    self._intake,
                    self._attachments,
                    self._logger,
                    prefill=submission.form,
                    tasks=self._tasks,
                    lang=normalize_language(submission.form.language),
                )
            )

        exchange = ModalExchange(interaction, reopen, self._logger)
        running = self._intake.handle(exchange, submission)
        if self._tasks is None:
            await running
        else:
            # Awaited, not fired and forgotten: a shutdown must wait for the last message rather
            # than leave the reporter on a draft whose buttons answer nobody.
            await self._tasks.track(running, name=f"bug:{submission.form.reporter_id}")

    # discord.py's `Modal.on_error` takes `(interaction, error)`; the `BaseView` it inherits from
    # takes a third `Item` argument, and that is the signature mypy resolves. Matching the base would
    # give the modal a handler the library never calls, so the narrower — correct — one is kept.
    async def on_error(self, interaction: discord.Interaction, error: Exception) -> None:  # type: ignore[override]
        """Log a failure the intake did not catch.

        The intake already turns everything past its own acknowledgement into a sentence, so
        reaching here means the failure happened before it — most often Discord refusing the defer.

        Args:
            interaction: The submission interaction.
            error: What went wrong.
        """
        self._logger.exception(
            "the /bug modal failed",
            extra={"event": "bug.modal_failed", "error": type(error).__name__},
        )


class ClientThreadPoster:
    """The :class:`~veaf_support_bot.relay.ThreadPoster` protocol over the gateway connection.

    The relay runs in a background task with no interaction of its own, so it reaches Discord
    through the client. A thread the cache does not hold is fetched once — the bot runs on
    ``Intents.none()``, so the cache is cold after every restart, and a relay that only worked on
    warm state would go quiet exactly when the service came back up.
    """

    def __init__(self, client: discord.Client, logger: Logger | None = None) -> None:
        """Initialize the poster.

        Args:
            client: The connected gateway client.
            logger: Logger to use.
        """
        self._client = client
        self._logger = logger or get_logger("relay")

    async def _thread(self, thread_id: int) -> discord.Thread | None:
        """Resolve one thread, from the cache or from the API.

        Args:
            thread_id: The thread.

        Returns:
            The thread, or ``None`` only when Discord says it does not exist.

        Raises:
            discord.HTTPException: Discord could not answer *this time* — a 5xx, a rate limit, a
                permission lost for a moment. The distinction matters more than it looks: the relay
                reads ``None`` as **the thread is gone for good** and drops the link, so folding a
                503 into it would stop following a report for ever, on every link, the first time
                Discord had a bad minute after a restart. Raising leaves the link alone and the
                round counts a failure.
        """
        cached = self._client.get_channel(thread_id)
        if isinstance(cached, discord.Thread):
            return cached
        try:
            fetched = await self._client.fetch_channel(thread_id)
        except discord.NotFound:
            self._logger.info(
                "a followed thread no longer exists",
                extra={"event": "relay.thread_gone", "discord_thread": thread_id},
            )
            return None
        except (discord.HTTPException, discord.ClientException) as error:
            self._logger.warning(
                "a followed thread could not be resolved this round",
                extra={"event": "relay.thread_unreachable", "discord_thread": thread_id, "error": type(error).__name__},
            )
            raise
        return fetched if isinstance(fetched, discord.Thread) else None

    async def post_to_thread(self, channel_id: int, thread_id: int, content: str) -> bool:
        """Post one message into a followed thread.

        Args:
            channel_id: The channel the thread belongs to, unused here and kept by the store so a
                restart can reach the thread without a warm cache.
            thread_id: The thread.
            content: What to post.

        Returns:
            ``True`` when it was posted; ``False`` when the thread is gone for good, which is the
            one answer that makes the relay stop following that report.
        """
        thread = await self._thread(thread_id)
        if thread is None:
            return False
        try:
            # An archived thread accepts a message and un-archives itself, so no special case is
            # needed for one — only for one that no longer exists.
            await thread.send(content, allowed_mentions=NO_MENTIONS)
        except discord.NotFound:
            return False
        except discord.HTTPException as error:
            self._logger.warning(
                "a relayed message was refused",
                extra={"event": "relay.refused", "discord_thread": thread_id, "error": type(error).__name__},
            )
            # Transient: raised so the relay counts a failure and tries again, rather than dropping
            # a link because Discord was rate-limiting.
            raise
        return True

    async def mark_closed(self, channel_id: int, thread_id: int) -> bool:
        """Tag the thread as settled once its issue is closed.

        Args:
            channel_id: The channel the thread belongs to.
            thread_id: The thread.

        Returns:
            Whether the tag was applied. Cosmetic: the closure is also said in words, so a refusal
            here never fails a round.
        """
        try:
            thread = await self._thread(thread_id)
        except (discord.HTTPException, discord.ClientException):
            # Cosmetic, and the closure is also said in words: a refusal here never fails a round.
            return False
        if thread is None:
            return False
        name = thread.name if thread.name.startswith(CLOSED_MARK) else f"{CLOSED_MARK}{thread.name}"
        try:
            await thread.edit(name=name[:THREAD_NAME_CEILING], archived=True)
        except (discord.HTTPException, discord.ClientException) as error:
            self._logger.info(
                "the thread could not be marked as closed",
                extra={"event": "relay.mark_failed", "discord_thread": thread_id, "error": type(error).__name__},
            )
            return False
        return True

    async def mark_reopened(self, channel_id: int, thread_id: int) -> bool:
        """Take the settled mark back off, once the issue is open again.

        Args:
            channel_id: The channel the thread belongs to.
            thread_id: The thread.

        Returns:
            Whether the mark was removed. Cosmetic like :meth:`mark_closed`, so a refusal never
            fails a round: the reopening is said in words as well.
        """
        try:
            thread = await self._thread(thread_id)
        except (discord.HTTPException, discord.ClientException):
            return False
        if thread is None:
            return False
        name = thread.name.removeprefix(CLOSED_MARK)
        if name == thread.name and not thread.archived:
            # Nothing to undo. Worth the check rather than an idempotent edit: Discord allows a
            # thread **two renames every ten minutes**, and spending one to write the name it
            # already has is how the rename that matters gets refused.
            return True
        try:
            await thread.edit(name=name or thread.name, archived=False)
        except (discord.HTTPException, discord.ClientException) as error:
            self._logger.info(
                "the thread could not be marked as reopened",
                extra={"event": "relay.unmark_failed", "discord_thread": thread_id, "error": type(error).__name__},
            )
            return False
        return True


def role_ids_of(user: object) -> tuple[str, ...]:
    """Return the role ids the interaction says its author holds.

    Read off the interaction rather than fetched: Discord sends the member object — role ids
    included — inside every guild interaction, so the check costs no API call and cannot be forged
    by the reporter.

    Which attribute carries them is not a detail. ``Member.roles`` resolves each id against the
    **guild cache** and silently drops what it cannot find, and this bot runs on
    ``Intents.none()`` — no guild intent, so that cache can be empty. Reading ``roles`` alone would
    therefore hand back an empty tuple on a perfectly ordinary member, and the enrichment gate would
    refuse every reporter forever while looking like it was working. ``Member._roles`` is the raw
    list from the payload, which is what the interaction actually stated; ``roles`` stays as the
    fallback for anything that exposes only the resolved form.

    Args:
        user: The interaction's author.

    Returns:
        The role ids as strings, matching the configured id's own type.
    """
    raw = getattr(user, "_roles", None)
    if raw is not None:
        return tuple(str(int(role_id)) for role_id in raw)
    return tuple(str(role.id) for role in getattr(user, "roles", ()) if getattr(role, "id", None) is not None)


def incoming_from(*attachments: discord.Attachment | None) -> list[Incoming]:
    """Flatten the command's optional attachment options into what the collector reads.

    Args:
        *attachments: The options, any of which may be ``None``.

    Returns:
        The attachments that were actually supplied, in option order.
    """
    return [
        Incoming(
            filename=item.filename,
            url=item.url,
            size=int(item.size or 0),
            content_type=str(item.content_type or ""),
        )
        for item in attachments
        if item is not None
    ]


def register_bug_command(
    tree: app_commands.CommandTree,
    intake: BugIntake,
    logger: Logger,
    tasks: InFlightTasks | None = None,
) -> None:
    """Attach ``/bug`` to a command tree.

    Split out of the client for the same reason ``/ask``'s registration is: a handler that works and
    a command nobody attached is the shape of bug this repository has shipped green before.

    The attachments are **command options** rather than files dropped in a thread. Discord uploads
    them before the interaction exists, so no message intent is involved — see
    :mod:`veaf_support_bot.intake` for why that decision is not a convenience.

    Args:
        tree: The command tree to attach to.
        intake: The handler the command delegates to.
        logger: Logger for failures that escape the modal.
        tasks: Registry a shutdown drains. The command itself returns as soon as the modal is
            open and has nothing to track; what is tracked is the modal's **submission**, a separate
            interaction with its own fifteen-minute token that now spans two questions and a
            filing — so the modal is handed the registry rather than the command.
    """

    @tree.command(name="bug", description="Report a bug — a short form, and the files you have")
    @app_commands.describe(
        log="Your veaf-tools.log or dcs.log, if you have one",
        mission="The .miz the problem happens on",
        extra="Anything else: a mission.yaml, a configuration file",
    )
    async def bug(
        interaction: discord.Interaction,
        log: discord.Attachment | None = None,
        mission: discord.Attachment | None = None,
        extra: discord.Attachment | None = None,
    ) -> None:
        """Open the bug-report form.

        Sending the modal **is** the acknowledgement, so this never spends the three-second budget
        on anything else.

        Args:
            interaction: The invoking interaction.
            log: An optional log file.
            mission: An optional mission archive.
            extra: One more optional file.
        """
        modal = BugModal(intake, incoming_from(log, mission, extra), logger, tasks=tasks)
        await interaction.response.send_modal(modal)


class SuggestModal(discord.ui.Modal):
    """The five fields ``.github/ISSUE_TEMPLATE/feature_request.yml`` needs.

    The component is **not** among them: a modal can only hold text inputs, and a component typed
    by hand is a component nobody can filter on. It is a command option instead, bound to
    :data:`~veaf_support_bot.suggestion.COMPONENTS`, so Discord itself draws the template's own
    dropdown.
    """

    def __init__(
        self,
        intake: SuggestIntake,
        component: str,
        logger: Logger,
        *,
        prefill: SuggestionForm | None = None,
        tasks: InFlightTasks | None = None,
        lang: str = DEFAULT_LANGUAGE,
    ) -> None:
        """Build the modal.

        Args:
            intake: What the submission is handed to.
            component: The component picked on the command.
            logger: Logger for a failure that escapes the handler.
            prefill: Answers to open the form with — what *Edit* gives back. Somebody who has to
                retype four fields to fix a typo in one does not fix the typo.
            tasks: Registry a shutdown drains. The submission is its own interaction, living for
                fifteen minutes across two questions, so it is the one that has to be tracked.
        """
        super().__init__(title=text("form.suggest.title", lang), timeout=None)
        self._intake = intake
        self._component = component
        self._logger = logger
        self._tasks = tasks
        self.summary: discord.ui.TextInput[SuggestModal] = discord.ui.TextInput(
            label=text("form.suggest.summary", lang),
            style=discord.TextStyle.short,
            max_length=SUGGESTION_SUMMARY_MAX_CHARS,
            required=True,
            default=prefill.summary if prefill else None,
        )
        # First, and required, because it is the field people skip and the one that makes a request
        # decidable: a solution with no problem cannot be weighed, met another way, or declined for
        # a reason anybody can state.
        self.problem: discord.ui.TextInput[SuggestModal] = discord.ui.TextInput(
            label=text("form.suggest.problem", lang),
            placeholder=text("form.suggest.problem.placeholder", lang),
            style=discord.TextStyle.paragraph,
            max_length=SUGGESTION_PARAGRAPH_MAX_CHARS,
            required=True,
            default=prefill.problem if prefill else None,
        )
        self.solution: discord.ui.TextInput[SuggestModal] = discord.ui.TextInput(
            label=text("form.suggest.solution", lang),
            style=discord.TextStyle.paragraph,
            max_length=SUGGESTION_PARAGRAPH_MAX_CHARS,
            required=True,
            default=prefill.solution if prefill else None,
        )
        self.alternatives: discord.ui.TextInput[SuggestModal] = discord.ui.TextInput(
            label=text("form.suggest.alternatives", lang),
            style=discord.TextStyle.paragraph,
            max_length=SUGGESTION_PARAGRAPH_MAX_CHARS,
            required=False,
            default=prefill.alternatives if prefill else None,
        )
        self.context: discord.ui.TextInput[SuggestModal] = discord.ui.TextInput(
            label=text("form.suggest.context", lang),
            style=discord.TextStyle.paragraph,
            max_length=SUGGESTION_PARAGRAPH_MAX_CHARS,
            required=False,
            default=prefill.context if prefill else None,
        )
        for item in (self.summary, self.problem, self.solution, self.alternatives, self.context):
            self.add_item(item)

    def submission(self, interaction: discord.Interaction) -> SuggestSubmission:
        """Turn the filled modal into what the flow consumes.

        Args:
            interaction: The submission interaction.

        Returns:
            The submission.
        """
        return SuggestSubmission(
            form=SuggestionForm(
                summary=str(self.summary.value),
                problem=str(self.problem.value),
                solution=str(self.solution.value),
                alternatives=str(self.alternatives.value or ""),
                context=str(self.context.value or ""),
                component=self._component,
                asker=interaction.user.display_name,
                asker_id=str(interaction.user.id),
                language=str(interaction.locale) if interaction.locale else "fr",
            )
        )

    async def on_submit(self, interaction: discord.Interaction) -> None:
        """Ask the documentation, sweep what is planned, then ask what to do with the result.

        Args:
            interaction: The submission interaction.
        """
        submission = self.submission(interaction)

        async def reopen(click: discord.Interaction) -> None:
            """Give the form back, with the answers still in it.

            Args:
                click: The *Edit* click, which is the interaction the modal must answer.
            """
            await click.response.send_modal(
                SuggestModal(
                    self._intake,
                    self._component,
                    self._logger,
                    prefill=submission.form,
                    tasks=self._tasks,
                    lang=normalize_language(submission.form.language),
                )
            )

        exchange = ModalExchange(interaction, reopen, self._logger, event_prefix="suggest")
        running = self._intake.handle(exchange, submission)
        if self._tasks is None:
            await running
        else:
            # Awaited, not fired and forgotten: a shutdown must wait for the last message rather
            # than leave somebody on a draft whose buttons answer nobody.
            await self._tasks.track(running, name=f"suggest:{submission.form.asker_id}")

    # Same override as BugModal's, for the same reason: discord.py calls the two-argument form.
    async def on_error(self, interaction: discord.Interaction, error: Exception) -> None:  # type: ignore[override]
        """Log a failure the flow did not catch.

        Args:
            interaction: The submission interaction.
            error: What went wrong.
        """
        self._logger.exception(
            "the /suggest modal failed",
            extra={"event": "suggest.modal_failed", "error": type(error).__name__},
        )


def register_suggest_command(
    tree: app_commands.CommandTree,
    intake: SuggestIntake,
    logger: Logger,
    tasks: InFlightTasks | None = None,
) -> None:
    """Attach ``/suggest`` to a command tree.

    Split out of the client for the same reason ``/ask``'s and ``/bug``'s registrations are: a
    handler that works and a command nobody attached is the shape of bug this repository has
    shipped green before.

    Args:
        tree: The command tree to attach to.
        intake: The handler the command delegates to.
        logger: Logger for failures that escape the modal.
        tasks: Registry a shutdown drains. The command returns as soon as the modal is open; what
            is tracked is the modal's submission, a separate interaction with its own token.
    """

    @tree.command(name="suggest", description="Suggest an improvement — checked against what already exists")
    @app_commands.describe(component="Which part of the toolchain this is about")
    @app_commands.choices(component=[app_commands.Choice(name=name, value=name) for name in COMPONENTS])
    async def suggest(
        interaction: discord.Interaction,
        component: app_commands.Choice[str] | None = None,
    ) -> None:
        """Open the suggestion form.

        Sending the modal **is** the acknowledgement, so this never spends the three-second budget
        on anything else.

        Args:
            interaction: The invoking interaction.
            component: The part of the toolchain the idea is about.
        """
        picked = component.value if component else UNKNOWN_COMPONENT
        await interaction.response.send_modal(
            SuggestModal(intake, picked, logger, tasks=tasks, lang=_locale_of(interaction))
        )
