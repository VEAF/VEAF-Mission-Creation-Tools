# 01 — The `_task` marker command: post, list, close

Status: ✅ done — shipped, not checked in game; closed 2026-12-30 (David: production is the test), what to look for is in [untested-in-production](../../../docs/agents/untested-in-production.md)

A VEAF marker command, game master security level, for the campaign's players' side:
- post a task of a kind (`attack`, `capture`, `resupply`, `air`, `intercept`, `defend`, `free`) on the zone nearest the marker or named in it, with an optional reward and, for `defend`, a duration;
- list the open tasks with a short id each;
- close a task by id: paid or cancelled.
The syntax follows the existing marker grammar (keyword, then comma-separated options, as `_spawn`); written in the command's help.
A game master task is marked as his (`by = "gm"`), is never withdrawn by `refreshTasks`, and does not count against `tasks.count`. It survives a mission restart like the board's other tasks; if the board is not saved today, saving it is part of this ticket.

Done when: unit tests cover post (default and set reward), list, close paid and cancelled, a pilot refused, and the board filling around a game master task.
