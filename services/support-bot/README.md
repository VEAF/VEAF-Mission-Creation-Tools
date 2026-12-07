# VEAF support bot — service

The long-running process behind the documentation assistant on the VEAF Discord.

It answers `/ask` on the VEAF Discord, in a public thread, from the documentation and nothing else; it turns `/bug` into a filled bug report and `/suggest` into a feature request — after checking whether the thing already exists.

---

## What it is, and what it is not

| | |
|---|---|
| **Shape** | A long-running service. Not a CLI, not a serverless Worker — the third shape in this repository. |
| **Home** | `services/support-bot/`, its own Python project with its own `pyproject.toml`. |
| **Release** | Deployed **independently** of the tools. Its version (`0.1.0`) is deliberately *not* the `veaf-tools` version, and it is **not** part of the lockstep between `pyproject.toml` and the two agent manifests. Nobody waits for a release to restart the bot. |
| **Dependencies** | One at run time: `discord.py` (which brings `aiohttp`). Everything else is standard library — plus, for `/bug` only, the modules read out of the checkout (see below). |

### What it does **not** do

Stated plainly, because a user who expects one of these will read its absence as a bug:

- **`/ask` does not read the sources.** Its corpus is `doc/`, 1.8 MB of documentation, and nothing
  else. A question whose answer only exists in a `.lua` or a `.py` file has no answer there.
- **`/bug` files nothing without a click.** It collects, extracts, prepares and *shows* the issue;
  only pressing *File the issue* publishes it. A draft nobody answers expires.
- **No model prepares a bug report.** The whole preparation is deterministic by design — the free
  Gemini tier is 20 requests a day, and a report must not depend on one. The single model call is
  the **hypothesis**, which runs *after* the issue exists, is gated on a role and an allowance, and
  whose absence costs a paragraph rather than a report.
- **The relay is one-way.** GitHub → Discord only: a maintainer's comment reaches the reporter's
  thread, and nothing written in that thread reaches GitHub.
- **`/ask` answers from the documentation, so a documentation gap is a wrong or missing answer.**
  The fix is to write the page. There is nothing to retrain, and no way to correct the bot other
  than correcting `doc/`. That is the point: `/ask` failing is a documentation ticket.

---

## How `/bug` works, and why it needs a checkout

`/bug` opens a **form** — five fields and up to three attachments — and turns it into a filled bug
report **without calling any model at all**. Every part of that report is a parse, a lookup or a
search:

| From | Extracted |
|---|---|
| the `doctor` block the reporter pasted | the tool version, the DCS version, the OS — or *"not stated"*, never a guess |
| a stack trace, in the form or in the attached log | the `file:line` it names, mapped onto the checkout |
| that location | the lines around it, and the callers of the function it sits in |
| an attached `dcs.log` | a bounded excerpt through `veaf_logs`, with what `rules.json` recognises, in the catalogue's own wording |
| an attached `.miz` | the mission's *shape* — theatre, date, weather, group counts, zone count — never its briefing or its group names |

Before anything is opened, the report is compared against **four places** — the open issues, the
recently closed ones, `.backlog/` and `ROADMAP.md` — by text matching, with no model involved. Three
of the four outcomes open nothing at all: *already reported* comments on the existing issue,
*already fixed* answers with the version that carries the fix, and *a lot is on it* names the lot. A
match is always **proposed with its evidence** — the reference, the score and the words the two
texts share — and the reporter can say his is different, after which the report is filed as usual. A
wrong "this is a duplicate" silences a real bug and the reporter will not insist, so the sweep
informs the decision and never takes it. A proposal nobody answers counts as *refused*, and the
report carries on: the sweep never gets the benefit of a silence.

### Nothing is filed before the reporter clicks

What he is then shown is **the issue itself** — the exact title and body that would be created, not
a summary of them — with three buttons:

| Button | What it does |
|---|---|
| **File the issue** | the only path that reaches GitHub |
| **Edit** | reopens the form with his answers still in it, and re-runs the whole pass |
| **Cancel** | nothing is filed, and nothing is kept |

He typed three fields; twenty lines get published, under a machine account that does not carry his
name. The log excerpt, the extracted code and the environment are material he never wrote, so the
click is where he can see the difference and say *not that*.

The **comment** added to an existing issue goes through the same click. Recognising an issue as
his is not the same act as agreeing to publish twenty lines under it, and a comment on a public
tracker carries exactly what an issue carries.

A draft nobody answers **expires** after eight minutes and says so — an abandoned draft must never
turn into an issue later. Both waits, the prior-art proposal and the draft, fit inside the fifteen
minutes Discord keeps an interaction alive, because the last thing the exchange does is write the
outcome onto that same message. And every way this step can fail — a silence, a refusal, Discord
refusing to show the draft at all — leaves the tracker untouched: the irreversible direction is the
one that needs a click.

The preview is bounded to what a Discord message holds, and what it had to leave out is **stated**,
with the count of lines and characters that go into the issue anyway. A fenced block the cut ran
through is closed, so the rest of the message still renders.

An unsatisfying `/ask` answer carries a **Report a bug** button that opens the same form, pre-filled
with the thread. What was expected and the steps stay empty on purpose: the
exchange is the observation, the report is still his to make.

Later, a mention with the single word `bug` or `suggest` in a thread the bot opened does the same thing without a time limit (FEAT-SUPPORT-ASK-ESCALATE).
A message cannot open a form, so the bot answers with a button and the click opens `/bug` or `/suggest` pre-filled; from there the draft and the confirmation are the ordinary ones.
The form is filled from the thread record (`ask-threads.json`), which holds only the questions addressed to the bot and its own answers: the rest of the thread is not read, whatever the portal's `MESSAGE_CONTENT` toggle says.
The most recent turns are kept when they do not all fit in the field, because a thread drifts.
Asking for an escalation spends no question of the quota, and on a deployment with no checkout the word is answered as an ordinary follow-up.

**Everything published is redacted at the transport.** Not by each caller: the GitHub client
redacts *every outgoing body*, however deeply nested, on its way to the network, and refuses to send
anything at all if redaction cannot run. That floor exists because the alternative was measured —
four leaks of personal data reached review across three pull requests of this lot, and every one of
them took a path whose caller believed somebody else had redacted. `tests/test_publishing_paths.py`
asserts it on the bytes handed to the transport, and walks the package to fail on any module that
reaches a network without going through one of the two clients.

On top of that floor, callers still redact what they **quote** — through the same
`veaf_libs.redaction` the `doctor` command uses — the quoted body of a text file, the member names of an attached archive, the file
name the reporter's own machine gave it, the bytes of an attachment carried whole into the issue,
and every field of the form. Each of those **fails closed**: what the helper cannot reach is
described rather than published. What that helper recognises is
personal data by *context* and by *known shape*: a home directory, an address, an IP, a credential.
It deliberately has no rule for a bare account name, so a reporter who types his own name into
*"what happened"*, or uploads `mission by Someone.miz`, publishes it — in a report he is filing
himself, about himself. A `.miz` is not redacted but **summarised**: its published fields are chosen
one by one, which is the stronger guarantee.

And **everything read is data**: no line a reporter or a log wrote ever selects a code path.
`tests/test_intake_hostile.py` holds both halves in place — it assembles the same report twice, once
with instruction-shaped text spliced into every field, and requires identical decisions; and it
carries personal data through every publishing path and requires none of it out the other end.

### The automatic hypothesis — the only model call in `/bug`

Everything above costs nothing and works when nothing else does. This adds **one** model call per
report, **after** the issue is filed, posted as a clearly labelled comment. Three gates, all cheap,
all checked before the call:

| Gate | Value | Why |
|---|---|---|
| A Discord role | `SUPPORT_BOT_ENRICH_ROLE_ID` | read off the interaction: costs no API call, cannot be forged |
| The day's allowance | `SUPPORT_BOT_ENRICH_PER_DAY`, default **15** | the free Gemini tier was measured at **20 requests a day for the whole Google project**, shared with `/ask` and the log analysis |
| One call per report | enforced by the runtime | not requested of the model, which cannot be trusted to count |

On the VEAF Discord the role is **mission maker**, decided 2026-09-06. Not the broader *member*
role: the hypothesis names a file and a line of the repository, which is useful to somebody who will
go and look and noise to somebody who reported a crash and wants it fixed. The id itself lives in
the environment, never here.

**More than one role may open it**: `SUPPORT_BOT_ENRICH_ROLE_ID` takes a comma-separated list, and holding any one of them is enough — which role means "VEAF member" is the association's decision, and it may well answer with two.

**To switch it off entirely, leave `SUPPORT_BOT_ENRICH_ROLE_ID` empty.** That is the default, and
it is not a degraded mode: reports are filed complete, with no hypothesis section at all. Enriching
for everybody the moment the service is installed would spend an association resource on a decision
nobody made, and picking which role means "VEAF member" is not this service's call.

The allowance **fails closed**: counters that cannot be read mean no hypothesis, never an unlimited
one. That is the opposite of `/ask`'s degraded mode, and deliberately so — there, silence looks like
a broken bot; here it costs one paragraph on an issue that is already filed.

#### How to read a machine-filed issue

Everything in the **body** is measured: parsed from the `doctor` block, resolved from the stack
trace, quoted from a file, matched against `rules.json`, swept from the tracker and `.backlog/`.
Nothing in it is guessed.

The hypothesis is a **comment**, under its own `## ⚠️` heading, with the caveat directly beneath it:
produced by a model, in one call, from the body alone, verified by nobody. It names a file and a
line only when the body quotes them, and it is instructed to answer *"not enough to conclude"*
rather than to blame something it cannot support. **It is a guess.** A maintainer three months later
has to be able to tell in one glance which half he is reading, and closing a real bug on a machine's
confident wrong guess is the failure the whole labelling scheme exists to prevent.

When there is no hypothesis, the issue **says so and says why** — not a member, allowance spent,
model unavailable, empty answer, switched off. An issue silent on the subject would leave a reader
unable to tell a report nobody guessed at from a guess that was withheld.

The prompt itself lives in the Worker (`poc/doc-chatbot/worker/src/index.js`,
`bugHypothesisInstruction`), selected by `kind: "bug"` on the `/analyze` route — one place, rather
than assembled from fragments in whichever caller happens to ask. **The Worker is deployed by hand**
(`npx wrangler deploy`), so a change to that instruction only reaches production once somebody
deploys it.

### The answer comes back into a thread

Filing under a machine account means the reporter is subscribed to nothing: a maintainer asking
*"can you attach your `dcs.log`?"* on the issue would be talking to an empty room. So once he clicks
**File the issue**, the bot opens a **public thread** and the issue links back to it.

Where that thread lives is a deployment setting. With `SUPPORT_BOT_DISCORD_FORUM_CHANNEL_ID` set, it
is a **post in that forum channel** — a forum carries a title and an open/closed state of its own,
which is what a follow-up that lives for weeks wants, and it keeps the channel the commands are
typed in free of anchor messages. Unset, the bot posts a short public message in the channel the
command was used in and threads off it.

Either way, the private answer the reporter gets ends with the thread's **link**. That was pointless
while the thread hung three lines below in the same channel, and it is the only thing telling him
where his report went once it is a post somewhere else.

**Tags.** A forum can be set to require a tag on every post — the VEAF one is — and Discord refuses
an untagged post outright, with error code 40067. The bot applies one: `SUPPORT_BOT_FORUM_TAG_BUG`
(default `issue`) and `SUPPORT_BOT_FORUM_TAG_SUGGESTION` (default `suggestion`), matched
case-insensitively against the forum's own tags. They are **names** rather than ids because
Discord's interface has no *Copy Tag ID*; a name is the only thing you can read off the screen. A
name the forum does not carry is not a failure on its own — the post is attempted untagged, which
any forum that does not require one accepts — but the log then names the tags the forum *does* have
(`bug.forum_tag_missing`), which is how a typo is found without reading code.

The forum is also the fallback's own fallback: a forum id that is wrong, points at something that is
not a forum, or cannot be posted in (no *Create Posts*, or a required tag that matched nothing)
falls back to that anchored thread, with a warning in the log. **A misconfiguration there never
costs a report** — at worst it costs the room the answers come back into.

Every `SUPPORT_BOT_RELAY_POLL_SECONDS` (600 by default) the service asks GitHub what changed on the
issues it filed, and carries into the thread:

| What | Relayed |
|---|---|
| A comment a person wrote | yes, quoted, with who wrote it and a link |
| The issue closing | yes, once, and the thread is renamed `✅ …` and archived |
| The issue **reopening** | yes, once, the `✅` comes off and the thread is un-archived |
| Its own comments — including its hypothesis | **never**: that is the loop this must not have |
| Labels, milestones, edits | no; relaying everything turns a thread into noise |

**A closed issue is followed for another week.** The closure used to end the follow-up, which read
as the sensible way to keep the round from growing — until #946 was closed one evening, reopened the
next morning, and ten comments were written into a thread that had gone silent. `relay.closed`
invites the reporter to say so if his problem persists, and a maintainer answers that by reopening
the issue: the link is the only thing that can carry that back to him. So it is kept for seven days
after the closure and let go afterwards, which bounds the round just as well.

**Polling, not a webhook.** The App is installed with no webhook and no events, so the service needs
no inbound port, no public route and no signature check. Nobody is waiting in front of a bug report;
the trade is not close.

**One direction only.** Discord → GitHub is deliberately not built: it would open a write channel
onto a public repository from a room anyone can join. The consequence is real and worth saying out
loud to reporters: **to add something to his report, the reporter posts in the thread and a
maintainer carries it over by hand.**

The links live in `SUPPORT_BOT_RELAY_LINKS_FILE`. Losing that file does not lose a report — they are
all on GitHub — but it does orphan the threads: they stop being answered. The cursor in it is a
comment **id**, not a timestamp, so two comments in the same second cannot race.

A deleted thread drops its own link and nothing else. A rate limit, an outage or an unreachable
thread is retried next round: only a definitive *this thread no longer exists* ends a follow-up.

A deleted **issue** ends one too. GitHub answers `410 Gone` — *"This issue was deleted"* — and that
is the one status treated as final; the link is dropped once, with one `relay.issue_gone` line. A
`404` is deliberately *not*: it is that same deletion **and** an installation whose access dropped
for a minute, and unsubscribing every reporter at once over a transient fault is the worse failure.
Before this distinction existed, three deleted issues warned every ten minutes for a day, and those
warnings were the only thing in the log — so a relay that had stopped relaying anything at all read,
at a glance, like one that was working.

#### Putting a lost link back by hand

The links file is the only place the thread ↔ issue pairing lives, so an entry lost to a bug or a
bad edit needs replacing by hand. Nothing is unrecoverable: the **issue body carries the thread's
address**, which is what the filing writes into it.

The service rewrites the whole file at every link of every round and runs as uid 10001, so the edit
happens with the container stopped, and through a throwaway root container on the same volume —
never `docker cp`, which leaves the file owned by root and unwritable by the service.

```bash
docker inspect veaf-support-bot --format '{{range .Mounts}}{{.Name}} {{.Destination}}{{"\n"}}{{end}}'
docker compose stop
docker run --rm -v <state-volume>:/state -it alpine sh -c 'vi /state/relay-links.json && chown 10001:10001 /state/relay-links.json'
docker compose up -d
```

One entry looks like this. `channel_id` is the forum channel from the service's own configuration —
`post_to_thread` never reads it, it is kept so a cold cache can still resolve the thread after a
restart — and `thread_id` is the second number in the `discord.com/channels/<guild>/<thread>` link
in the issue body.

```json
{
  "issue": 946,
  "channel_id": 1545700692713537656,
  "thread_id": 1546930226301509713,
  "lang": "fr",
  "last_comment_id": 5590879617,
  "closed": true,
  "closed_since": 1788896964.0
}
```

Two fields decide what the reporter sees next, and both are easy to get wrong:

- `last_comment_id` is the last comment **already relayed**. Everything after it is delivered, five
  a round, so setting it to the newest comment resumes from now and setting it further back replays
  the backlog on purpose.
- `closed` and `closed_since` are what make a reopening land. On an issue that is open again,
  writing `closed: true` with the real closure moment has the next round announce the reopening,
  take the `✅` off the thread and un-archive it before the backlog arrives; writing `false` leaves
  a thread still named `✅` and still archived, quietly filling with messages. A `closed_since`
  older than the seven-day window would have the round forget the link on the spot — though a value
  that is absent, zero or ahead of the clock is treated as *now* rather than as expired, so the
  ambiguous case never loses a link.

Before replaying a backlog, check **who wrote it and whether the issue is still open**. #946's link
was the case this procedure was written for, and on 2026-10-03, when it could finally be run, it was
no longer worth running: the issue had been closed again for 24 days, and six of the twelve comments
missing from the thread were the reporter's own, written on GitHub where he had followed the whole
discussion. Replaying them would have echoed his own words into his thread three weeks late. A
repair pays when the reporter is still waiting on Discord; once the conversation has moved to
GitHub, leave the link lost.

A fourth field, `closed_marked`, records whether the **thread** wears the mark, which is not the
same statement as `closed`: Discord allows a thread two renames every ten minutes, so the rename
can be refused, and the flag survives the refusal to be retried on a later round. It needs no
writing by hand — omitted, it defaults to whatever `closed` says, which is the truth in every case
a repair produces.

### The checkout, and how it stays fresh

Turning a trace into `mission_builder/v5_converter.py:412` is only worth doing if the file on disk
is the file the reporter is running, so the service keeps its **own clone** and refreshes it on a
timer (`SUPPORT_BOT_CHECKOUT_*`). Three consequences, all deliberate:

- **The clone must be the service's.** A refresh runs `git fetch` then `git reset --hard`, so
  pointing it at a working copy somebody edits throws that person's work away.
- **A failed refresh is survivable.** The previous revision keeps working; the checkout is marked
  stale and says so.
- **Every location carries the revision it came from** — `at 4f2a1c9ab, refreshed 12 min ago` — so a
  reader can tell whether to trust it. That is what makes staleness harmless rather than misleading.
  A location the revision **contradicts** is not merely labelled, it is called out: a line past the
  end of the file, or a function name the trace claims and the file disagrees with, is reported as
  coming from another build. A published failure names the git command and its exit code and never
  what git printed, which is where the remote's address lives.
- **The refresh, the reduction and the assembly run off the event loop**, in a worker thread, and
  the refresh is serialised: none of that work awaits anything, and a `/bug` that held the loop
  would take `/ask` and the Discord heartbeat down with it.

With no `SUPPORT_BOT_CHECKOUT_PATH`, `/bug` is **not published at all**. A command in the picker
that answers "I cannot do this" is a promise the service does not keep.

### Where the service ends and `veaf-tools` begins

The service is a separate project and its image carries only `veaf_support_bot` and `discord.py`.
`/ask` handled that by generating a checked-in snapshot of the documentation index. `/bug` cannot:
it already needs the repository on disk to read source lines, so the checkout **is** the dependency.

`veaf_support_bot/toolkit.py` is the only door through it. It puts
`<checkout>/src/python/veaf-tools` on `sys.path`, checks that the module it got really came from
that root, and turns any failure into a stated missing section rather than a lost report. Vendoring
a copy instead would create a second source of truth about a tree the service is already reading
live.

---

## How `/ask` works

1. The interaction is **acknowledged within three seconds** — Discord's whole budget — before the
   quota is read or the Worker is called.
2. The acknowledgement becomes the visible **question message** in the channel.
3. A **public thread** is opened on it, and the answer is posted and edited there. Public on
   purpose: the answer serves the next person who asks the same thing, and anyone passing by can
   correct the bot. On a documentation assistant that is the only correction loop that catches a
   wrong answer — no technical guard notices that the documentation changed in 6.19.
4. The answer cites the pages it used, as links. The Worker cannot tell the service which passages
   it retrieved, so the **model** is asked to declare the titles it used and every declared title is
   checked against the real `doc/` tree. A title the corpus does not have is dropped. The bot can
   therefore show *fewer* sources than it used — never one that does not exist.
5. No page cited reads as "the documentation may not cover this", with a route to the support page.
6. The answer carries a **Report a bug** button for an hour, which opens `/bug`'s form pre-filled
   with the thread. An answer that did not help is where somebody gives up, and it is also where a
   real bug most often surfaces first.

If the bot cannot open a thread — a missing **Create Public Threads** or **Read Message History**
permission — it says so and answers in the channel anyway. Losing the answer would be worse.

**Nothing gets past step 1 without an answer.** Once the interaction is acknowledged, Discord shows
"the bot is thinking" until something edits the response, so every later step runs under one guard:
an upstream failure, a refusal from Discord itself, or a bug of ours all end as a sentence in the
thread. The whole exchange is also bounded — 60 seconds by default — because a deferred interaction
token dies after fifteen minutes, and an answer that arrives after that is an answer nobody sees.

---

## How `/suggest` works

`/suggest` takes an idea and either answers it from the documentation or files a feature request. It
adds no infrastructure: the form, the preview, the click, the GitHub App, the relay and the quotas
are `/bug`'s, and the sweep over issues, lots and roadmap is the same one.

1. A **modal** collects five fields — the summary, the problem, the wanted behaviour, alternatives,
   context — and the **component** rides on the command as a choice, bound to the options of
   `.github/ISSUE_TEMPLATE/feature_request.yml`. A modal can only hold text inputs, and a component
   typed by hand is one nobody can filter on.
2. The **documentation is asked** whether the thing already exists. One exchange with the Worker,
   the request itself as the retrieval query, an answer that either explains how to do it or says
   the documentation is silent.
3. If it answered, the answer and its pages are put to the asker: *is that what you meant?* A yes
   opens nothing. A no carries on, and what the documentation said goes into the issue.
4. The **deterministic sweep** then runs over the open issues, `.backlog/` and `ROADMAP.md` — already
   requested, already scheduled, already declined. Same code, same evidence, same refusable step.
5. The issue is rendered **as it will be filed**, and only a click files it, under `enhancement` and
   `filed-by-bot`.

### Why the documentation is asked and not searched

The obvious design is the one this lot started with: sweep `doc/` by text matching, like the
duplicate sweep, at no model cost. **Measured on the real tree, it does not work.** The words that
name a feature are everywhere in the documentation, because the pages cross-reference each other:

| word | pages containing it | pages with it in a heading |
|---|---|---|
| `csar` | 24 / 144 (17%) | 6 |
| `combat` | 69 / 144 (48%) | 20 |
| `zone` | 87 / 144 (60%) | 20 |

No threshold separates *the page describing CSAR* from *the twenty-four pages mentioning CSAR*.
Three scorings were written and measured before this was accepted — plain overlap scored 82% on
`add`, `radio` and `way`; rarity weighting matched a request for SMS alerts against the support page
at 57%. The duplicate sweep works because two reports of the same bug share identifiers a reporter
pasted; a suggestion written in ordinary language has none.

So the flow asks the question `/ask` already answers, from the same corpus, with the same sources and
on the same allowance. It costs **one model call per suggestion**, charged to the asker's own `/ask`
quota — and a spent quota does not refuse the suggestion, it only means the issue says the
documentation was not consulted.

Pressing *Edit* on the draft restarts the whole exchange, so it asks again and charges again. At the
default three questions a minute, somebody polishing his wording twice meets his own quota on the
third pass — the refusal is honest, and the suggestion still goes through with the documentation
recorded as not consulted, but it is worth knowing before it happens.

### The three outcomes of that question, and why they are three

*It exists* and *the documentation is silent* are findings. *The documentation could not be asked* —
the Worker was down, the allowance was spent — is a **missing step**, and an issue that folds it into
"nothing was found" tells its reader the documentation was checked when it was not.

The silent case is the useful one for the project: if the feature does exist, the request is a
documentation gap rather than a feature request, and the filed issue says so.

### It needs the checkout too, for a reason that is not obvious

`/suggest` looks as though it could run without one — asking the documentation only needs the
Worker. But everything this service publishes goes through a redactor **bound to a checkout**, and
with no checkout there is nothing to redact against, so nothing can be filed. A published `/suggest`
would then answer every request with *no issue was opened: this bot has no GitHub identity
configured yet* — false where the App is correctly configured, and an operator would go and re-check
credentials that are already right. So it is not published without a checkout, exactly as `/bug` is
not.

### The closed issues are swept for a bug and not for a suggestion

The sweep is the bug flow's, minus one source. *This was fixed in 6.19, update and it should be
gone* is the outcome that unblocks a reporter on the spot; told to somebody asking for a feature
that does not exist yet, the same sentence sends him to install a version that has nothing to do
with his idea — and he will not argue with a bot.

### What it does not do

- **No design sketch.** A wrong sketch in a public issue steers the discussion into a wall, durably,
  and it is expensive to unwind. The issue states the problem, the request and the prior art.
- **No judgement on the idea.** The tracker records it; whether it is done is a maintainer's call,
  and the documentation says so out loud so that an issue open for a year disappoints nobody.
- **Nothing public before the click**, exactly as `/bug`: the thread is opened after it.

---

## Running it

Both ways run the same module, `python -m veaf_support_bot`, with the same environment. There is no
"container mode" in the code, which is what makes the direct run a real rehearsal of the deployment.

### Where it runs

**The VEAF Docker host** — decided and **deployed 2026-09-07**, as a Compose stack built on place
from a clone of `develop`. Ask a VEAF administrator for the machine and the path; this file names
neither, because the repository is public.

One thing that shaped the procedure below and is easy to assume away: **the account that runs it is
in the `docker` group and has no root on that host.** Nothing here needs any — see
[the private key](#the-private-key-needs-no-root) for the one step that looks like it does.

#### Why not the game server

The first idea was a script started at boot on `dcs.veaf.org`, and it is worth saying why not,
because it is the obvious place and somebody will suggest it again:

- **the service has nothing to do on the game machine.** It does not read the DCS log, does not talk
  to the game, needs no local access — only outbound calls to Discord, GitHub and the Worker. Put it
  there and you add a process, a clone and a `git fetch` every fifteen minutes to the machine that
  has to hold sixty frames a second;
- **restarting.** Compose has `restart: unless-stopped` and this image declares its own
  `HEALTHCHECK`. A Windows scheduled task starts a process once and does not restart a dead one,
  which is the failure this service is shaped around — it dies silently, and the only symptom is
  that nobody gets an answer;
- **the token.** It does not sit in a file on the desktop of a server several people log into.

#### The procedure, end to end

Three files in a directory of its own. **No checkout of this repository** — the image is built by
CI and pulled from GHCR, decided 2026-09-07:

```bash
mkdir -p /srv/veaf-support-bot && cd /srv/veaf-support-bot
curl -O https://raw.githubusercontent.com/VEAF/VEAF-Mission-Creation-Tools/develop/services/support-bot/compose.yml
# put `.env` beside it — see the table below — and the GitHub App's key as `github-app.pem`
docker compose up -d
```

Updating is `docker compose pull && docker compose up -d`: everything that must survive lives on the
two volumes, so a new image costs a restart.

**The container still clones this repository on first start**, into its own volume, shallow and
single-branch. That clone is the product — `/bug` and `/suggest` read the sources to turn a stack
trace into a file and a line — and it is not what this arrangement removed. What went away is the
clone that used to *build* the image on the host: the tools, the documentation, the Lua and the
missions, on a machine running a Python service that needs none of them.

**Which image it follows** comes from `.env`, so changing channel never means editing `compose.yml`:

| `VEAF_BOT_IMAGE_TAG` | What it is |
|---|---|
| *(unset)* → `develop` | What CI publishes from `develop`. **The right value today** |
| `latest` | Published from `master`, so it exists the day a release does — not before |
| `sha-abc123def456` | Any build. This is what makes a rollback one line and two commands |

That name deliberately carries no `SUPPORT_BOT_` prefix: that one belongs to the service,
`.env.example` lists exactly what the Python reads, and `tests/test_packaging.py` fails on a
variable in one list and not the other. Compose reads `./.env` for interpolation on its own.

**What to paste**, and nothing else — everything not listed here has a default that works:

| Variable | Where it comes from |
|---|---|
| `SUPPORT_BOT_DISCORD_TOKEN` | Discord Developer Portal → the application → *Bot* → the token. Anyone holding it **is** the bot. |
| `SUPPORT_BOT_DISCORD_GUILD_ID` | Discord → right-click the server → *Copy Server ID* (Developer Mode on). |
| `SUPPORT_BOT_DISCORD_FORUM_CHANNEL_ID` | Optional. Discord → right-click the forum channel → *Copy Channel ID*. Where `/bug` and `/suggest` follow-ups are opened as posts; unset keeps them in the channel the command was used in. The tags default to `issue` and `suggestion`, which is what the VEAF forum calls them — a forum spelling them otherwise needs `SUPPORT_BOT_FORUM_TAG_BUG` / `_SUGGESTION`. |
| `SUPPORT_BOT_WORKER_SECRET` | The **same value** as `DISCORD_CLIENT_SECRET` on the deployed Worker, or it answers 403. |
| `SUPPORT_BOT_GITHUB_APP_ID` | The App's settings page. |
| `SUPPORT_BOT_GITHUB_INSTALLATION_ID` | The installation's URL on the repository: `…/installations/<this number>`. |

The App's private key does **not** go in `.env`: `compose.yml` mounts `github-app.pem` at
`/run/secrets/github_app_key` and points the service at it. That keeps the heaviest secret out of
`docker inspect` and out of the container's config on disk — the Discord token has no file form and
stays in the environment, which is worth knowing before pasting an `inspect` output anywhere.

##### The private key needs no root

The container runs as an unprivileged `uid 10001`, and Compose bind-mounts that `.pem` with the
host's own ownership. So the key must be **readable by that uid** — which a `scp` already leaves it
(`0644`), and which is why the deployment needed no `sudo` at all.

What no amount of care catches by itself: **nothing verifies at startup that the key can be read.**
An unreadable one gives a bot that starts, reports itself healthy, answers `/ask`, and fails on the
first report it tries to file. One command says which it is, and it runs as the service's own user:

```bash
docker compose exec support-bot head -1 /run/secrets/github_app_key
```

Restricting the key to that uid — worth doing where other accounts share the host — is a `chown` an
admin can run with `sudo`, or, without root, through the daemon itself:

```bash
docker run --rm -v "$PWD:/w" alpine sh -c "chown 10001:10001 /w/github-app.pem && chmod 400 /w/github-app.pem"
```

That is not a privilege bypass: reaching the Docker daemon is already root-equivalent on the machine,
which is inherent to being able to deploy anything there. The cost to know is that replacing the file
afterwards takes the same detour.

**Already decided, do not re-decide:**

| Setting | Value | Decided |
|---|---|---|
| `SUPPORT_BOT_ENRICH_ROLE_ID` | `566946889841377281` (*mission maker*) | 2026-09-06 |
| `SUPPORT_BOT_GITHUB_MACHINE_LABEL` | `filed-by-bot`, already created on the repository | 2026-09-05 |
| `SUPPORT_BOT_CHECKOUT_PATH` | `/app/checkout` — **fixed by the image, leave it alone in a container** | 2026-09-07 |

That last one is a trap worth naming: `.env.example` documents the variable for a host that runs the
service directly, and uncommenting it inside a container points the clone at a path the unprivileged
user cannot create. The clone then fails, the container starts, the health check says *healthy*, and
`/bug` and `/suggest` are silently absent.

**Built by CI, published to GHCR, pulled by the host** — decided 2026-09-07, replacing a first
arrangement that built on place from a clone. The package is **public**, because the image carries
only code that is already public: no `docker login` on the host, and no access token to place or
rotate there in order to protect what anyone can read on GitHub. The push uses the workflow's own
`GITHUB_TOKEN`, and the job refuses to publish an image carrying a `.env`, a key, or anything under
`/run/secrets` — inspecting the built image rather than the build context, since what has to be
proved is what came out.

A local build, from a checkout, is still one command:

```bash
docker build -t veaf-support-bot services/support-bot
```

#### What to check once it is up

```bash
docker compose logs -f --tail=50 support-bot   # the heartbeat line, once a minute
docker compose ps                              # healthy, not just running
docker compose exec support-bot python -m veaf_support_bot --healthcheck
```

**A first start can show `unhealthy` for a minute, and that is not a failure.** The entry point
clones the checkout before the service starts, so the health endpoint is not up yet while that runs.
Docker does not restart an unhealthy container outside Swarm — `restart: unless-stopped` acts on
exits, not on health — so nothing loops; it settles once the clone finishes and the Discord gateway
connects. If it is still `unhealthy` after a few minutes, read the log: the answer is in it.

The other side of that: a container **looping** at startup is a *configuration* problem, not a
crash. Compose cannot exclude an exit code, so exit 78 — which means precisely *restarting will not
help* — restarts for ever too. Scroll to the **first** message; it lists every problem at once.

And the thing that will bite first: **`/bug` and `/suggest` are only published when the checkout is
usable.** If they are missing from Discord's command picker while `/ask` works, the clone is the
place to look —

```bash
docker compose exec support-bot git -C /app/checkout log --oneline -1
```

The entry point clones it on first start, shallow and single-branch, from `VEAF_CLONE_URL` (default:
the public repository). That variable belongs to the **image**, not to the service, which is why it
carries no `SUPPORT_BOT_` prefix and is not in `.env.example`: that file lists what the Python
reads, and `tests/test_packaging.py` asserts the two lists match in both directions.

A clone that fails does **not** stop the service: a momentarily unreachable GitHub would otherwise
take `/ask` down with it, and `/ask` needs nothing from the repository. The log says so at
`WARNING`, and the two commands stay absent until the next start.

#### Filling `.env` without pasting secrets around

```powershell
cd services\support-bot
.\scripts\setup-local.ps1
```

It asks for what is missing and writes it in place. Three things it does deliberately:

- **the bot token is read masked**, so it does not end up in a terminal's scrollback or a shell
  history — and the shared Worker secret is *generated* rather than asked for, since the only two
  places it has to match are the two the script writes it to. Nobody needs to read it;
- **it offers to set that secret on the Worker** (`DISCORD_CLIENT_SECRET`), through stdin so the
  value never appears in a command line. That is an outbound change to a deployed service, so it
  asks first;
- **a stand-in from `.env.example` counts as missing.** `put-the-bot-token-here` is not a token, and
  reporting it as set would hand the service a value Discord refuses.

Re-running it is safe: what already has a real value is left alone unless `-Force` is given. What it
never does is show a value back — the closing summary lists setting *names*.

#### Rehearsing it without Docker

The image runs `python -m veaf_support_bot`, the same module a direct launch runs, so a direct run is
a real rehearsal rather than a second code path. On Windows, where Docker may not be installed:

```powershell
cd services\support-bot
.\scripts\run.ps1
```

That script reads the same `.env` the container would and puts it in **one process's** environment —
nothing is written to the machine's own environment, where every other program could read the bot
token. Exit code **78** means the configuration is wrong and restarting will not help; it prints
every problem at once.

### Configuration

Everything comes from the environment; nothing is read from a file in the repository, and no secret
is committed. Copy [`.env.example`](.env.example) — it documents every variable — to `.env` and fill
it in. That file is ignored by the repository's **root** `.gitignore`, which is where the rule has to
live: the root file ignores every nested `.gitignore`, so one placed here would look right and do
nothing.

Three variables are **required**: `SUPPORT_BOT_DISCORD_TOKEN`, `SUPPORT_BOT_DISCORD_GUILD_ID` and
`SUPPORT_BOT_WORKER_SECRET`. A missing or malformed one stops the process **at startup**, with a
message listing *every* problem at once and exit code **78** (`EX_CONFIG`) — a supervisor can tell
"this deployment is wrong, restarting will not help" from "it crashed, try again".

```text
CRITICAL veaf-support-bot.cli the support bot cannot start: 3 configuration problem(s)
  - SUPPORT_BOT_DISCORD_TOKEN is required but not set
  - SUPPORT_BOT_DISCORD_GUILD_ID is required but not set
  - SUPPORT_BOT_WORKER_SECRET is required but not set
```

#### Every variable

| Variable | Required | Default | What it is |
|---|---|---|---|
| `SUPPORT_BOT_DISCORD_TOKEN` | **yes** | — | The bot token. **Secret.** Anyone holding it *is* the bot. |
| `SUPPORT_BOT_DISCORD_GUILD_ID` | **yes** | — | The one guild served. Commands are published there and nowhere else. |
| `SUPPORT_BOT_DISCORD_FORUM_CHANNEL_ID` | no | *(unset)* | Forum channel `/bug` and `/suggest` follow-ups are opened in, as posts. Unset — or unusable — anchors them in the channel the command was used in instead. |
| `SUPPORT_BOT_FORUM_TAG_BUG` | no | `issue` | Tag a `/bug` post carries, by name, matched whatever its case. A forum may require one; a name it does not carry posts untagged and says which tags exist. |
| `SUPPORT_BOT_FORUM_TAG_SUGGESTION` | no | `suggestion` | The same, for a `/suggest` post. |
| `SUPPORT_BOT_WORKER_SECRET` | **yes** | — | **Secret.** Sent as `X-VEAF-Auth`; must equal the Worker's `DISCORD_CLIENT_SECRET`. |
| `SUPPORT_BOT_WORKER_ENDPOINT` | no | the production Worker `/chat` | Override to test against a preview deployment. |
| `SUPPORT_BOT_WORKER_CLIENT` | no | `discord` | Sent as `X-VEAF-Client`; the Worker quotas this mode apart from the CLI and the website. |
| `SUPPORT_BOT_QUOTA_STATE_FILE` | no | `state/quota.json` | Where the per-user counters live. Must be writable **and** must survive a restart. |
| `SUPPORT_BOT_QUOTA_USER_WINDOW_SECONDS` | no | `60` | Length of the per-user burst window. |
| `SUPPORT_BOT_QUOTA_USER_PER_WINDOW` | no | `3` | Questions one user may ask inside that window. |
| `SUPPORT_BOT_QUOTA_USER_PER_DAY` | no | `15` | Questions one user may ask in a UTC day. |
| `SUPPORT_BOT_QUOTA_GLOBAL_PER_DAY` | no | `200` | Questions the **whole bot** may ask in a UTC day. |
| `SUPPORT_BOT_HEALTH_HOST` | no | `127.0.0.1` (`0.0.0.0` in the image) | Interface the health endpoint binds. |
| `SUPPORT_BOT_HEALTH_PORT` | no | `8081` | Port it binds. `0` asks the OS for an ephemeral one, which `--healthcheck` then cannot probe. |
| `SUPPORT_BOT_LOG_LEVEL` | no | `INFO` | `CRITICAL`, `ERROR`, `WARNING`, `INFO` or `DEBUG`. |
| `SUPPORT_BOT_LOG_FORMAT` | no | `json` | `json` for a collector, `text` for a terminal. |
| `SUPPORT_BOT_HEARTBEAT_SECONDS` | no | `60` | Interval between heartbeat log lines. |
| `SUPPORT_BOT_SHUTDOWN_GRACE_SECONDS` | no | `10` | Bounds the **whole** shutdown sequence, not each step. |
| `SUPPORT_BOT_CHECKOUT_PATH` | no | *(unset)* | A clone of this repository, **owned by the service**. Unset means `/bug` is not published at all. |
| `SUPPORT_BOT_CHECKOUT_REMOTE` | no | `origin` | Remote that clone is refreshed from. |
| `SUPPORT_BOT_CHECKOUT_BRANCH` | no | `develop` | Branch it is reset onto. |
| `SUPPORT_BOT_CHECKOUT_REFRESH_SECONDS` | no | `900` | Shortest gap between two refreshes; `0` pins the revision. |
| `SUPPORT_BOT_ATTACHMENT_MAX_BYTES` | no | `26214400` (25 MB) | Largest single file one bug report may carry. |
| `SUPPORT_BOT_ATTACHMENT_TOTAL_BYTES` | no | `62914560` (60 MB) | Largest total across one bug report. |
| `SUPPORT_BOT_GITHUB_APP_ID` | no* | *(unset)* | The GitHub App's id. Unset means `/bug` prepares reports and files nothing. |
| `SUPPORT_BOT_GITHUB_INSTALLATION_ID` | no* | *(unset)* | The App's installation on the one repository it serves. |
| `SUPPORT_BOT_GITHUB_PRIVATE_KEY` | no* | *(unset)* | **Secret.** The App's key, PEM, inline with `\n` escapes. |
| `SUPPORT_BOT_GITHUB_PRIVATE_KEY_FILE` | no* | *(unset)* | **Secret.** The same key as a file. Exactly one of the two. |
| `SUPPORT_BOT_GITHUB_REPOSITORY` | no | `VEAF/VEAF-Mission-Creation-Tools` | Where issues are filed. |
| `SUPPORT_BOT_GITHUB_LEDGER_FILE` | no | `state/filed-issues.json` | What was already filed, so a retry never opens a second issue. Must survive a restart. |
| `SUPPORT_BOT_GITHUB_MACHINE_LABEL` | no | `filed-by-bot` | Label marking an issue as machine-filed. Must already exist in the repository. |
| `SUPPORT_BOT_ENRICH_ROLE_ID` | no | — | Discord role opening the automatic hypothesis, or **several separated by commas** — holding any one of them is enough. **Empty switches the hypothesis off**, which is the default. Every entry must be a numeric role id; one malformed entry is refused at startup. |
| `SUPPORT_BOT_ENRICH_PER_DAY` | no | `15` | Hypotheses the whole bot may produce in a UTC day, against a free tier measured at 20 requests a day for the whole Google project. |
| `SUPPORT_BOT_ENRICH_STATE_FILE` | no | `state/enrichment.json` | Where that allowance is counted. Its own file, so a busy day of questions cannot eat the day's hypotheses. **Must survive a restart.** |
| `SUPPORT_BOT_ENRICH_ENDPOINT` | no | Worker `/analyze` | Where the one call goes. `kind: "bug"` selects the hypothesis prompt on that route. |
| `SUPPORT_BOT_RELAY_LINKS_FILE` | no | `state/relay-links.json` | The thread ↔ issue links. **Must survive a restart**: losing it orphans every thread already opened — the issues stay, but they stop being answered. |
| `SUPPORT_BOT_ASK_THREADS_FILE` | no | `state/ask-threads.json` | What each `/ask` thread was about, so mentioning the bot in one continues it. **Must survive a restart**; losing it costs the follow-up, never the answer. |
| `SUPPORT_BOT_RELAY_POLL_SECONDS` | no | `600` | Gap between two rounds of asking GitHub what changed. Each round costs two API calls per followed issue. |
| `SUPPORT_BOT_DRY_RUN` | no | `false` | Start everything except the connection to Discord. |

\* **The four starred rows stand or fall together.** None of them is required, and with none of
them set `/bug` still collects, reads and shows a complete report — it simply says nothing was
opened. Set *any one* of the first three and the service **refuses to start** until the others are
set too: a half-configured App is a bot that takes bug reports for a week and quietly fails to file
every one of them, and that failure belongs at startup (exit `78`) rather than in the first report.

[`.env.example`](.env.example) carries the same list with the reasoning; `tests/test_packaging.py`
fails when the two drift apart, in either direction.

### Registering the Discord application

Once, at <https://discord.com/developers/applications>:

1. **New Application**, then **Bot** → **Reset Token**. That token is `SUPPORT_BOT_DISCORD_TOKEN`.
2. Leave every **Privileged Gateway Intent** off. The bot reads slash-command options and nothing
   else — not message content, not the member list — and `tests/test_discord_adapter.py` asserts it
   never asks for them.
3. **OAuth2 → URL Generator**: scopes `bot` and `applications.commands`; bot permissions **Send
   Messages**, **Create Public Threads**, **Send Messages in Threads** and **Read Message
   History**. Invite it to the VEAF guild with the generated URL.
   - Without *Create Public Threads* the bot still answers, in the channel, saying why.
   - Without *Read Message History* it cannot open a thread either: the thread is opened on the
     bot's own message announcing the question, and Discord requires being able to read that
     message back. It refuses with
     403 *Missing Access* (code 50001) — a channel where `@everyone` denies it needs the bot's role
     granted it explicitly. The bot answers in the channel, as above.
   - Without *Send Messages in Threads* it opens a thread it cannot write in. Grant all three.
   - A forum configured through `SUPPORT_BOT_DISCORD_FORUM_CHANNEL_ID` normally needs **nothing
     granted on the channel itself**: opening a post there is *Send Messages* — which a forum's
     permission screen labels *Create Posts* — and writing into it is *Send Messages in Threads*,
     both already granted above. Only a channel-level override denying either one has to be
     lifted; short of that, a public forum inherits what the bot already has. If a post is refused
     anyway, the log says so as `bug.forum_failed` with Discord's own message, and the follow-up
     falls back to an anchored thread in the channel the command was used in.
4. Right-click the server → **Copy Server ID** (Developer Mode must be on). That is
   `SUPPORT_BOT_DISCORD_GUILD_ID`. Commands are published to that guild only, so they appear
   immediately instead of taking up to an hour to propagate, and the bot stays un-invitable
   elsewhere.

### Registering the GitHub App

The bot files issues under **its own identity**, not under anybody's account. A personal access
token would be a long-lived credential on the host carrying every right its owner has, whose leak
nobody would notice; reusing an existing one would make the bot's writes indistinguishable from a
maintainer's and impossible to revoke separately.

Once, at <https://github.com/settings/apps/new> (or the organisation's *Settings → Developer
settings → GitHub Apps*):

1. **Name** it something a reader will recognise on an issue — it is the author line every filed
   issue carries. **Homepage URL**: this repository.
2. **Uncheck "Active" under Webhook.** The bot never receives events; it only calls out.
3. **Repository permissions — grant exactly these, and nothing else:**

   | Permission | Level | What it is for |
   |---|---|---|
   | **Issues** | **Read and write** | create the issue, comment on an existing one, apply `bug` and `filed-by-bot`, and list issues for the prior-art sweep |
   | **Metadata** | **Read-only** | mandatory; GitHub selects it automatically and it cannot be removed |

   Leave **every other repository permission at *No access*** — Contents included: the sweep reads
   `.backlog/` and `ROADMAP.md` from the **local checkout**, never through the API, so the App never
   needs to read the code. Leave **every organisation permission** and **every account permission**
   at *No access*, and subscribe to **no events**.
4. **Where can this GitHub App be installed?** → *Only on this account*.
5. **Create GitHub App**, then **Generate a private key**. The `.pem` GitHub downloads is
   `SUPPORT_BOT_GITHUB_PRIVATE_KEY_FILE` (or, pasted with `\n` escapes,
   `SUPPORT_BOT_GITHUB_PRIVATE_KEY` — set one, never both). The **App ID** on that same page is
   `SUPPORT_BOT_GITHUB_APP_ID`.
6. **Install App** → pick **Only select repositories** → `VEAF/VEAF-Mission-Creation-Tools`. The
   number at the end of the resulting settings URL
   (`.../settings/installations/<number>`) is `SUPPORT_BOT_GITHUB_INSTALLATION_ID`.
7. Create the `filed-by-bot` label in the repository. **The bot does not create labels** — inventing
   taxonomy in a public tracker is a maintainer's decision — so without it the issue is filed with
   `bug` alone and says in the thread that the label could not be applied.

What sits on the host afterwards is a private key that **can do nothing on its own**: it signs a
nine-minute JWT, which mints an installation token that expires in an hour and is renewed on the
call that needs it. Revoking the installation ends all of it in one click.

#### What the issue looks like

- **In the reporter's language.** This departs from the repository's English-only rule for technical
  content and matches what the tracker actually contains — the regulars report in French. What the
  reporter typed, what his log said, what his mission is called are **never translated and never
  reworded**: they are quoted verbatim inside a fence they cannot escape.
- **In the shape of `.github/ISSUE_TEMPLATE/bug_report.yml`** — version, component, what happened,
  what was expected, steps, context. The form has been used by **0 of the last 60 issues**; the
  machine fills it every time. `tests/test_issue_body.py` reads the YAML and fails if a label moves.
- **Labelled `bug` and `filed-by-bot`**, so machine-filed issues are findable and countable.
- **Attributed** to the Discord author, with a link back to the thread.
- **No hypothesis.** The body says so in as many words: everything in it is read, parsed or quoted.

#### Filed once, whatever happens twice

| What happens twice | What stops a second issue |
|---|---|
| Two clicks arriving together | a lock per report key — the second waits and reads the first one's result |
| A retry after a timeout | the ledger, which already holds the issue number |
| A restart between the `POST` and the answer, or a ledger that is corrupt, missing or unwritable | a hidden marker inside the issue body; the recovery search runs for every report with no known number, so it needs nothing local to be intact |

The key is derived from the report itself — the reporter, his five fields, the names and sizes of
his attachments — so the same report always produces the same key and a restart can recompute it
from nothing else.

#### The one thing the API cannot do: attach a file

**GitHub has no REST endpoint that attaches a file to an issue.** The one the web interface uses is
a session endpoint, not part of the API, and no App can call it. The alternatives that *are* API
reachable — committing the file to the repository, or publishing it as a release asset — both need
`Contents: write` on a **public** repository and would publish a stranger's log there permanently.

So the service does the honest thing instead:

- a **text** attachment small enough is carried **whole, inside the issue**, as a comment. It lives
  as long as the issue does and is not a link to anything;
- everything else — a `.miz`, a `.zip`, an 11 MB `dcs.log` — is listed in a manifest with its name,
  its size and its SHA-256, and the issue **says plainly that the bytes were not published**. The
  bounded excerpt and the mission's shape are in the body either way.

A Discord attachment URL is **never** written into an issue: those expire within days, and an issue
whose evidence is a dead link is an issue with no evidence.

### The other half: the Worker Secret

This bot does not answer documentation questions itself: it calls the Worker that has served the
documentation chatbot since June. That Worker refuses its `discord` client mode unless the caller
presents a shared password in an `X-VEAF-Auth` header.

**It is a value you choose**, and it goes on both sides under two different names:

| Side | Name |
|---|---|
| The Worker (Cloudflare) | `DISCORD_CLIENT_SECRET` |
| This service (`.env`) | `SUPPORT_BOT_WORKER_SECRET` |

> **`DISCORD_CLIENT_SECRET` has nothing to do with Discord's own "Client Secret".** It is not the
> OAuth secret from the Discord developer portal, and nothing from that portal goes here. The name
> was chosen on the Worker side and it is misleading — it means *the password the Discord bot must
> present*. This tripped up the first person to set it up, which is why the warning is here.

Pick a value — `python -c "import secrets; print(secrets.token_urlsafe(32))"` gives a good one —
then set it on the Worker:

```powershell
cd poc\doc-chatbot\worker
npx wrangler secret put DISCORD_CLIENT_SECRET
```

and paste the same value into `SUPPORT_BOT_WORKER_SECRET`. Cloudflare never shows a Secret again
after it is set, so if the current value is lost, put a new one and update both sides; overwriting
it breaks nothing else, since this mode is the only thing that uses it.

Until that Secret exists on the Worker, the `discord` client mode is **refused outright** — it is
groundwork, not an open door. The bot then answers every question with "the documentation assistant
is refusing questions from this bot", which says plainly that retrying will not help. That is also
how you find out the two values do not match: ask it one question.

### The quotas, and where to change them

| Ceiling | Default | Why that number |
|---|---|---|
| Per user, per minute | 3 | A burst guard. Below the 5 the Worker grants this mode, so the user meets the bot's message — which names the reset time — rather than the Worker's bare refusal. |
| Per user, per UTC day | 15 | Same reasoning against the Worker's 40. |
| Whole bot, per UTC day | 200 | The **only** bound on total spend: the Worker counts per user and cannot see the bot's total. Every question costs one Gemini embedding call, on a free tier shared with the documentation website and `veaf-tools ask`; the documentation index alone uses about 900 of the 1000 daily embeddings on a day it is rebuilt. |

Change them with the `SUPPORT_BOT_QUOTA_*` variables above. Raise the global one deliberately: it is
what stops a bad day from taking the website's chatbot down with it.

A refused question **says so**, with the reason and when the ceiling lifts, rendered as a Discord
timestamp so every reader sees it in their own timezone. A bot that simply goes quiet is
indistinguishable from a bot that is broken.

The counters are kept in `SUPPORT_BOT_QUOTA_STATE_FILE` so a restart is not a way to get a fresh
allowance. **Mount a volume at `/app/state`** in a container, or the counters die with the container.
When the file cannot be read or written — a corrupt file, a volume that went away, a bind mount the
service cannot write to — it does not carry on with counters nobody keeps: it drops to **2 questions
per minute *and* a tenth of the daily ceiling, for the whole bot** (20 a day at the defaults, capped
by what one user gets in a healthy day, so 15), says so at `ERROR`, and shows `"degraded": true` in
`/status`. Stricter on every axis, never "unlimited".

The daily half of that matters as much as the minute: what puts the service here is a *local* fault
that lasts until somebody notices, not a passing outage. A window ceiling alone would be 2880
questions a day — fourteen times what the healthy path allows, and payable by one person.

### Directly

Examples use PowerShell, the default shell on Windows. On Linux, `export NAME=value` replaces
`$env:NAME = "value"`.

```powershell
cd services\support-bot
poetry install
$env:SUPPORT_BOT_DISCORD_TOKEN = "..."
$env:SUPPORT_BOT_DISCORD_GUILD_ID = "..."
$env:SUPPORT_BOT_WORKER_SECRET = "..."
poetry run python -m veaf_support_bot
```

`poetry run veaf-support-bot` is the same entry point under its installed name. For a readable
terminal run, add `$env:SUPPORT_BOT_LOG_FORMAT = "text"`.

Stop it with `Ctrl+C`: that runs the shutdown sequence below.

### In a container

```powershell
docker build -t veaf-support-bot services\support-bot
docker run -d --name support-bot -p 8081:8081 `
  --env-file services\support-bot\.env `
  -v support-bot-state:/app/state `
  veaf-support-bot
```

The volume is not optional in production: it is where the per-user quota counters live, and without
it `docker rm` hands everyone a fresh allowance. (In `cmd.exe` the line-continuation character is
`^`, not the backtick.)

The image binds the health endpoint on `0.0.0.0` (a container's loopback is unreachable from the
host), runs as an unprivileged user, and declares a Docker `HEALTHCHECK` that calls the service's
own `--healthcheck` probe. `docker stop` sends `SIGTERM` straight to the process — the entry point is
in exec form, with no shell in between — so the clean shutdown actually runs.

---

## Knowing whether it is alive

A self-hosted Discord bot dies silently: the process is up, the container says *running*, and the
only symptom is that nobody gets an answer. The VEAF has no supervision for this, so the service
makes itself checkable two ways.

### The HTTP endpoints

| Route | Meaning | Codes |
|---|---|---|
| `GET /healthz` | **Liveness** — the event loop still turns. Says nothing about readiness, on purpose: a transient un-readiness must not trigger a restart loop. | `200` |
| `GET /readyz` | **Readiness** — the Discord gateway is connected, so a question can actually be answered. What the container health check polls. | `200` / `503` |
| `GET /status` | The full picture, for a human: uptime, readiness, last heartbeat and its age, last error, and the day's quota spend. | `200` |

**Readiness means the gateway is connected**, and nothing weaker. A disconnection withdraws it, a
resumed session restores it, and a connection that ends for good takes the process down rather than
leaving a live container that will never answer again. A **dry run is therefore never ready** — it
answers nobody, and its container shows as *unhealthy*, which is exactly what should happen to one
left on in production.

```powershell
Invoke-RestMethod http://127.0.0.1:8081/status
```

```json
{
  "service": "veaf-support-bot", "version": "0.1.0",
  "ready": true, "not_ready_reason": null, "dry_run": false,
  "started_at": "2026-09-05T09:45:37.038+00:00", "uptime_seconds": 3.111,
  "ready_since": "2026-09-05T09:45:37.042+00:00",
  "last_heartbeat_at": "2026-09-05T09:45:40.072+00:00", "last_heartbeat_age_seconds": 0.077,
  "last_error": null,
  "details": {
    "day": "2026-09-05", "global_count": 12, "global_per_day": 200,
    "tracked_users": 4, "degraded": false, "degraded_reason": null,
    "degraded_count": 0, "degraded_per_day": 15
  }
}
```

`details` is the first thing to look at when the bot starts refusing: `global_count` against
`global_per_day` says whether the day's allowance is spent, and `degraded` says whether the counters
are being kept at all. When it is `true`, read `degraded_count` against `degraded_per_day` instead —
`global_count` stops moving while the counters are not kept, so it alone would show a bot answering
and a spend of zero. No Discord identity appears there — `/status` is an operator interface, not a
record of who asked what.

The endpoint binds `127.0.0.1` by default: it is an operator interface, not a public one. Point an
uptime monitor at `/readyz` through whatever already fronts the host.

### The heartbeat line

Every `SUPPORT_BOT_HEARTBEAT_SECONDS` (60 by default) the service logs
`"event": "service.heartbeat"`. That is what makes a log-based alert — *nothing from the bot for ten
minutes* — possible where nothing polls an endpoint.

### The logs

One JSON object per line on **stdout**, which is where a container supervisor collects them. Every
line carries an `event` key so alerts filter on a field rather than grep prose.

```json
{"ts": "2026-09-05T09:45:37.042+00:00", "level": "INFO", "logger": "veaf-support-bot.service",
 "message": "ready", "event": "service.ready", "health_port": 8081}
```

`SUPPORT_BOT_LOG_FORMAT=text` switches to a readable one-line format for a terminal.

The bot token never appears in a log line or in a traceback: the configuration object redacts it in
both `repr` and the startup line, and a configuration error never echoes the value it refused — only
its shape (`is not an integer (got 47 characters)`). Pasting the token into `SUPPORT_BOT_DISCORD_GUILD_ID`
is an easy first-deployment slip, and that message is printed at `CRITICAL` on stdout, where a log
collector picks it up.

---

## Shutting down

`SIGTERM` (a container restart) or `SIGINT` (`Ctrl+C`) starts a sequence, in this order:

1. readiness drops — a probe sees `503` immediately, before anything is torn down;
2. the heartbeat stops;
3. work already in flight gets `SUPPORT_BOT_SHUTDOWN_GRACE_SECONDS` (10 by default) to finish;
4. anything still running is cancelled, and the log line says how many;
5. the health endpoint closes, and a final `"event": "service.stopped"` line reports the reason,
   the uptime and the number of cancelled tasks.

Step 3 is the point of the whole sequence: an `/ask` exchange is a thread opened, a placeholder
posted and an answer edited in. Killed halfway, it leaves a visibly broken exchange on the server
forever. Every exchange is registered with the drain, and the gateway is closed **after** it — a
closed connection cannot edit a message, so closing first would guarantee the abandoned placeholder
the sequence exists to avoid.

`SUPPORT_BOT_SHUTDOWN_GRACE_SECONDS` bounds the **whole** sequence, not each step: step 5 gets what
step 3 left of it. That matters because `docker stop` kills at ten seconds whatever the service
intends — a shutdown that can add up to twice the configured grace is one whose final line is never
written, and a bot that dies silently is the exact failure this service is built to make visible. A
health connection still open when the budget runs out has its socket cut, and the abort is logged
(`"event": "health.connections_aborted"`) rather than done quietly — that last step can add up to one
more second, for the event loop to collect the aborted sockets, so the true ceiling is the grace plus
a second.

---

## Dry run

`SUPPORT_BOT_DRY_RUN=true` starts every moving part except the connection to the outside world, and
needs no credentials. It is how the container is smoke-tested in CI.

Left on by accident it would be an invisible outage, so it is not quiet: a warning at startup, a
warning on **every** heartbeat, `"dry_run": true` in `/status`, and — since it answers nobody —
`/readyz` returning `503` with `"not_ready_reason": "dry-run"`, which makes the container
*unhealthy*.

---

## Reading back what people answered

The service talks; `scripts/discord_read.py` is how a maintainer reads the rest of the thread. It is
**not** part of the service — stdlib only, no dependency on the package, nothing it does reaches the
running bot. It borrows the bot's token out of `.env` because there is no Discord connector for
Claude and the REST API is the only way in.

```powershell
cd services/support-bot
python scripts/discord_read.py threads              # every thread the bot opened, and who spoke last
python scripts/discord_read.py threads --archived   # including closed threads (~35 s: one call per channel)
python scripts/discord_read.py thread <id>          # one thread, oldest message first
python scripts/discord_read.py message <link>       # one message — a link, not an id
```

A thread id is enough for `thread`, since a thread is a channel. A single message needs the full
Discord **link**: the API has no endpoint that resolves a message id on its own, and the link carries
the channel.

Read-only by construction — no subcommand writes to Discord. Posting belongs to the service, or to a
deliberate act with its own confirmation.

Two skills drive it, for whoever works on this repository with an agent:
[`.claude/skills/discord-triage/`](../../.claude/skills/discord-triage/SKILL.md) sweeps the threads
and sorts out which ones still owe somebody an answer, and
[`.claude/skills/discord-thread/`](../../.claude/skills/discord-thread/SKILL.md) reads one thread or
message on demand.

> **Message content.** Discord only fills `content` for messages that mention the app, unless the
> privileged **Message Content** intent is enabled — it was, on 2026-09-22, and left on. The gateway
> connection still asks for `Intents.none() + guild_messages`, so the running service's behaviour is
> unchanged; what changed is that the token can now read a whole thread over REST.

---

## Working on it

```powershell
cd services\support-bot
poetry install
poetry run pytest
poetry run ruff check veaf_support_bot tests --fix
poetry run ruff format --check veaf_support_bot tests
poetry run mypy
```

Same tools and the same ruff settings as the rest of the repository; `mypy` is **stricter** here
(`disallow_untyped_defs`), because the package is new and starts clean. The repository-wide
commands in `CLAUDE.md` (`ruff check src/python/ test/python/ veaf_build/`, `mypy
src/python/veaf-tools/`, root `pytest`) do **not** cover this folder — the
[`Support Bot`](../../.github/workflows/support-bot-ci.yml) workflow does, and it also builds the
image and exercises the container.

### After changing a documentation page

The bot links the pages it cites from an index generated out of `doc/` and checked in. Renaming a
page, or changing its first heading, makes that index stale:

```powershell
poetry run python scripts
efresh_doc_pages.py
```

`tests/test_doc_pages.py` rebuilds the index from the real tree and fails when the checked-in copy
has drifted, so forgetting the command is a red test rather than a link that quietly 404s. The
workflow triggers on `doc/**` for that reason.

### The tests that matter most

`tests/test_wiring.py` asserts the **connections**, not the handlers: the command registered, the
callback reaching the handler with the asker and their locale, the exchange tracked so a shutdown
drains it, readiness published by the gateway, the counters built from the configuration and
enforced by the handler that actually runs. Four bugs have shipped green on this repository because
a suite called the handler and never the thing that branches to it.

Its last class cuts each of those wires and asserts the matching test turns red. A wiring test that
cannot fail is the same bug one level up.

### Why Python

The alternative was `discord.js` on Node, which is the better-trodden path for a Discord bot. Python
won on what this repository already has and what the lot needs next: a Worker client
([`worker_client.py`](../../src/python/veaf-tools/doc_chatbot/worker_client.py)) that already speaks
to the same chatbot backend, a logger and an i18n layer, the whole test and quality toolchain
configured, and — decisively — the `.miz` export machinery that lot 4 of the programme will need,
which exists only in Python. A second ecosystem would have bought a nicer Discord library and paid
for it in every other direction.
