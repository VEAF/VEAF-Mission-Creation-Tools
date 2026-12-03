# FIX-1122-EDITOR-CLOSED-DYNAMIC-SLOTS — a base closed in the Mission Editor after a build stays closed

Status: ✅ done

Issue [#1122](https://github.com/VEAF/VEAF-Mission-Creation-Tools/issues/1122), reported by tripack on Discord. David chose option 1 (2026-12-03): fix it, the build must not silently overwrite what the mission maker set.

## Read (2026-12-03)

- tripack's `Hermon-Peace-V6_20261010b.miz` (Syria, attached to the issue) came out of a VEAF build: its start triggers carry `VEAF_BUILD_VERSION = "6.29.0+364b26f"`.
  In its `warehouses`, 101 blue and 84 red bases say `dynamicSpawn = true`; 24 blue bases and 1 red say `false`, `HMed12` (176) and `HMed22` (166) among them — the two the issue names.
- Applied with the default `src/warehouses.yaml` (`blue` and `red` declared with `defaults:` only), `apply_warehouses` turned both back to `true`: the side has no `airports:` list, so every one of its bases is a target, and `_apply_to_warehouse` writes `dynamicSpawn = True` unconditionally.
- `FIX-SCRATCH-MISSION-FINDINGS` ticket 15 (2026-09-24, David's option a) already ruled that `dynamicSpawn = false` in the table cannot be read as a choice: it is the editor's default, which 12 local missions carry on bases nobody meant to close. The record lives in `<side>.exclude_airports` of `warehouses.yaml`, written by `set_airbase_coalition(dynamic_spawn=false)`; the Mission Editor path had no writer.

## Decided

Keep ticket 15's rule and give the editor path its writer: `extract` reads the `.miz` it is handed, and on a mission the build produced (the build stamp in its start triggers), a base the build opened — side declared in `warehouses.yaml`, no `airports:` list or one that names it — which now says `false` was closed by hand.
It goes under `<side>.exclude_airports`; an excluded base found `true` again was reopened by hand and leaves the list. A mission never built, an undeclared side, a neutral base, a missing file, a folder whose `mission.yaml` turns the step off everywhere: nothing is written.

One lot, one ticket, branch `fix/1122-warehouses-keep-dynamic-slots`; the PR closes #1122.

| # | Ticket |
|---|---|
| 01 | [extract records the bases closed or reopened in the editor](tickets/01-extract-records-editor-closures.md) |

## Not in this lot

- The hot start the build switches on with the slots (tripack's fourth point) stays: `hot_start: false` under `defaults:` already turns it off, and the dynamic slots page now says so next to what a side with no `airports:` list opens.
