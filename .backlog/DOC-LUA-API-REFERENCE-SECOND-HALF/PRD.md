# DOC-LUA-API-REFERENCE-SECOND-HALF — finish the review of LUA_API_REFERENCE

Status: ⏸ paused — David, 2026-12-30: ticket 01 done; two sections (02) and two stale texts (03) are left, for few readers

Split from the 6.43.0 doc review (David, 2026-12-08: cut the Lua review, release, finish after).

## Where it stands

The 6.43.0 review checked `doc/LUA_API_REFERENCE.md` and `.en.md` against `src/scripts/veaf/`: 587 items, 444 matching, 135 contradicted, 6 not found.

- The `veaf.lua` section (up to `### veafEventHandler.lua`) is corrected in both languages.
- From `### veafEventHandler.lua` to the end: corrected in both languages by the 6.44.0 doc review (2026-12-20, ticket 01 done): all fifty items of corrections.md re-checked and applied, 159 signatures compared with the code, 84 examples re-read. Tickets 02 and 03 remain.

The worst defects left are examples that crash or do nothing: `veaf.logger` (does not exist) in eleven English examples, `registerCommandHandler` without `security` (refused by an `assert`), `veafAssets.info` and `GetInformationOnMission` documented with named keys while they take positional parameters (`veaf.safeUnpack`), carrier operation parameters shown as named, `setBaseLevel("info")`, `breakString` returning a table, spawn functions returning a group name and not a table. The per-module "version history" is invented.

[corrections.md](corrections.md) is the review's list (in French, as written during the review): part 1, nineteen French corrections to carry into English; part 2, thirty-one corrections not made yet, each with its `file:line` proof. Line numbers date from 2026-12-08; trust the quoted texts.

## Tickets

1. [01 — correct the second half](tickets/01-correct-the-second-half.md)
2. [02 — document veafSkynetIadsHelper and veafTransportMission](tickets/02-new-sections.md)
3. [03 — code defects found by the review](tickets/03-code-defects.md)
