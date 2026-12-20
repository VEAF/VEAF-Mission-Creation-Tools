# FIX-DOC-REVIEW-6-44-LUA — the Lua defects the 6.44.0 doc review found

Status: 🧑 waiting-human

Found by the 6.44.0 doc review (VMCT#1539, reports `doc-review-6.44.0-batch-*.md`, 2026-12-20), mostly while reviewing the second half of `LUA_API_REFERENCE`. David chose to fix them on 2026-12-20 with the reco of each ticket.

Each fix comes with its luaunit test, failing before the fix (CLAUDE.md §4). One PR.

## Tickets

| # | Ticket | Status |
|---|---|---|
| 01 | [`side` wins over an alias's country](tickets/01-side-in-alias.md) | ✅ |
| 02 | [`Objective:copy()` keeps the victory message](tickets/02-objective-copy.md) | ✅ |
| 03 | [An objective setter before `setName`](tickets/03-objective-setter-order.md) | ✅ |
| 04 | [The carrier's remote `start`](tickets/04-carrier-start.md) | ✅ |
| 05 | [Spawns without `country` or `alt`](tickets/05-spawn-defaults.md) | ✅ |
| 06 | [`spawnIlluminationFlare` with one step](tickets/06-illumination-steps.md) | ✅ |
| 07 | [The CAS mission marker's `country`](tickets/07-cas-country.md) | ✅ |
| 08 | [`spawnFob` uses its options](tickets/08-spawn-fob-options.md) | ✅ |
| 09 | [`addDefaultObjectives` is empty](tickets/09-add-default-objectives.md) | ✅ |
| 10 | [Teleporting a piloted group](tickets/10-teleport-player-group.md) | 🧑 |
| 11 | [AirWaves: the first wave's delay](tickets/11-airwaves-first-wave-delay.md) | ✅ |
