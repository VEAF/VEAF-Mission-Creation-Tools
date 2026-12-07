# FIX-SUPPORT-ASK-THREAD-MESSAGE — `/ask` blames the wrong permission when it cannot open a thread

Status: ✅ done (2026-12-07): the message names both permissions a thread on a message needs

Found on 2026-12-07: `/ask` in `#support` opened no thread, and the bot's public message said it was "probably" missing *Create Public Threads*, which sent David looking at the wrong permission.

## Measured (2026-12-07, bot log on `docker2`)

- The log says `ask.thread_failed` with `Forbidden: 403 Missing Access (50001)`.
- In `#support`, the bot's role had *View Channel*, *Send Messages*, *Create Public Threads* and *Send Messages in Threads*, but not *Read Message History*, which `@everyone` denies there.
- The bot opens the thread on its own message announcing the question, and Discord requires reading that message back to do so: without *Read Message History* it answers 403 *Missing Access*. David grants it by hand.

## Scope

One ticket: [01 — name both permissions](tickets/01-name-both-permissions.md). The Discord permissions themselves are David's to set; this lot only changes what the bot says and the setup documentation.
