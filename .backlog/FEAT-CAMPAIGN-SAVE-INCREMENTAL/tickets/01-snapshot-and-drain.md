# 01 — Snapshot, drain by batches, keyword, two slots, reload

Status: ✅ done (VMCT #1412; the in-game measure and the flight check are not run, David 2026-12-07: usage will tell)
Type: feature
Repository: VMCT (this one)

## Read

The PRD of the lot. Code: `veafCampaign.writeState` (the temporary, then `os.rename`, or the double write without `os`), `veafCampaign.stateTable`, `veafCampaign.sitacTable` and its helpers (`sitacUnits`, `sitacPlayers`, …), `veafCampaign.serialize`, `readSaveFile` and `veafCampaign.readSave` (the `.tmp` fallback of #1146), `veafCampaign.stateFileName`, the beat (`nextStateWrite`, `writeInterval`), `endCampaign`, `onMissionEnd`, and the `campaign apply` command (Python) if it reads the save.

## To do (tests first, Lua: `poetry run test-lua`)

- **Snapshot tick.** A function copies into memory the raw data the file needs, at one instant, and returns a stack of work items (a zone, a unit batch, a block). No `coord` call, no serialization, no disk. For a garrison unit of an awake zone it reads the unit's place in the world (`Unit.getByName(veafCampaign.unitName(group, i))`), falling back on the record when the unit is not found; a sleeping zone keeps the record.
- **Drain.** Each beat while a stack is open: serialize and write up to `save.batch_units` items (campaign setting, defaults in every place they live), to the **older** of two slots; the last batch writes the keyword line and closes the file. The keyword repeats the `seq` of the header.
- **No new snapshot while a drain is open.** `nextStateWrite` moves only when a drain starts.
- **Two slots.** Names: the existing `persistent.state` and a second one (say `persistent.state.b`, replacing `.tmp`). The older is the one with the lower `seq`, or the one with no keyword.
- **Reload** (`readSave`): reads both, keeps the **complete** ones (keyword present, whole table), takes the highest `seq`; a legacy file without `seq` is taken only if neither slot is complete; logs once which slot it used and why (as the `.tmp` fallback does now).
- **Synchronous path** for `endCampaign` and `onMissionEnd` (and anything else that needs the state before the process leaves): same serializer, one go, older slot, keyword last. A test per caller.
- **Error handling.** A write error on a batch closes the slot as invalid (no keyword), logs once, and the next beat starts a new snapshot. It never stops the beat.
- **Sanitized install** (no `io`/`lfs`): unchanged, says so once.
- Docs FR + EN (the persistent-campaign page: the two files, the keyword, what to copy when backing up a campaign), CHANGELOG, a line in `known-limitations.yaml` if the unit's place falls back on the record.

## Measure (David's DCS through the bridge, `POST /api/exec`)

Time the snapshot tick and one batch of 50 units on the Campagne mission, and write the numbers here. They set the default `save.batch_units`. Nothing here needs `os`.

## Done when

A running campaign writes its state over several ticks with no tick longer than a few milliseconds, the older slot is the one written, a file without its keyword is never reloaded while a complete one exists, and a kill during a drain leaves a reloadable campaign; with tests for the snapshot, a drain, a drain cut in two places (header written, keyword missing), the reload choice, and both synchronous callers.

## Delivered (2026-12-06, branch `feature/campaign-save-incremental`)

Nothing was run in DCS: the code is tested with mocks only.

- **Snapshot** (`veafCampaign.saveSnapshot`): head, zones (deep-copied, warehouse and missiles read), convoys, sides, the modules' parts, the destroyed scenery list, and the sitac units as raw records (`sitacUnitRecords`: `x`/`z`, type, group, zone, detected, a convoy's raw axis). No `coord` call, no serialization, no disk (a test spies on all three). `stateTable()` is now `stateFromSnapshot(saveSnapshot())`.
- **Unit place**: a garrison unit of an awake zone (`zone.awake ~= false`) is read with `Unit.getByName(veafCampaign.unitName(group, i))`, falling back on its record; a sleeping zone keeps the record. Known limitation `campaign-sitac-unit-place-falls-back-on-record`.
- **Work list** (`saveWork`): one item per zone (weighing its garrison's units), per scenery record, per sitac unit, plus the header, the convoys/sides/parts block, the rest of the sitac block (built by `sitacTable(true)` when written, so its `updated` is the time of that batch) and the closing line. The file is `return {["seq"]=N,...}` then `-- VEAF-STATE-COMPLETE N`.
- **`supply` block** (FEAT-CAMPAIGN-SITAC-UNITS 05, merged from `develop` on 2026-12-06): built by the drain, in the batch that writes the rest of `sitac`, **not** in the snapshot tick. `veafCampaignLogistics.sitacSupply` converts its routes with `coord` (`latLonPair`, `convoyAxis`) and its `eta` and `phase` read the clock: taking it in the snapshot would break the tick's no-`coord` rule, and copying it as raw data would mean rewriting it. Cost: its `eta` and `phase` are those of that batch, a few seconds after the snapshot, like `updated`. A test checks it is never called in the snapshot tick and lands in the file.
- **Drain** (`startSave`, from the beat): a batch of up to `save_batch_units` weight every `SAVE_DRAIN_SECONDS` (0.05 s, a constant), on its own scheduler task, **not** on the 10 s beat: at 50 items a beat the Campagne server's ~12 000 records would take 40 minutes. Each batch opens the slot (`w` the first time, `a` after), writes, closes. The beat starts no new snapshot while a drain is open; `nextStateWrite` moves only when one starts.
- **Slots**: `persistent.state` and `persistent.state.b` (the `.tmp` is no longer written for a persistent campaign). The older is the lowest rank: a complete slot ranks its `seq`, a legacy file 0, absent/unreadable/cut -1; a tie writes `persistent.state`. So a legacy file is kept until the first drain completes into `.b`. Ranks and the highest `seq` seen (even cut) come from the reload and are kept in memory: a drain reads nothing from disk.
- **Reload** (`readSave`): the complete slot with the highest `seq`; else a legacy `persistent.state`; else its legacy `.tmp` (#1146), **whatever `persistent.state` holds**, and then the first save goes to `.b`, never over `persistent.state` (fix of the review of #1412, finding at 75: an upgrade where only the `.tmp` was whole, then a first drain killed, used to leave a cut `persistent.state` with a `seq` that hid the `.tmp`, and the campaign restarted from its declared state); a cut slot is never read. Logs which file and what the others hold.
- **Synchronous path**: `writeState()` of a persistent campaign writes the same work list in one go into the older slot, keyword last; an open drain is given up and its slot is the one written. `endCampaign` and `onMissionEnd` use it (one test each, and one for `endCampaign` during a drain).
- **Errors**: any failure of a batch (open, write, close, or an error raised while rendering) closes the drain, leaves the slot without keyword, logs once until a save succeeds, and sets `nextStateWrite` to now so the next beat starts a new snapshot. A sanitized install says so once and starts nothing, as before.
- **Setting**: `save_batch_units` (50) in `DYNAMIC_DEFAULTS`, the `dynamic:` schema of the tools and `src/defaults/campaign-folder-persistent/campaign.yaml` (the dynamic settings are not generated into `mission.yaml`). The ticket's `save.batch_units` became `save_batch_units`, next to `save_seconds`, the existing flat key.
- **Unchanged**: episodic campaigns (`mission-NN.state`, temporary then rename or double write) and the Python `campaign apply` that reads them.
- **`sitac.player_side`** (David, 2026-12-06, for the bot's PR 5 and website-2026 PR 237): `sitacTable` writes `player_side = veafCampaign.playerSide()` at the top level of the block (not in `sides`), so the drain and the one-go write both carry it.
- Tests: `test/lua/test_veafCampaignSaveSlots.lua` (34 tests).

Still to do: the measure above (snapshot tick and one batch of 50, through the bridge), which sets the default `save_batch_units`; and ticket 02 (the bot) before deploying.

## Flight check (David, does not block)

Kill DCS with `taskkill` during a save (the drain lasts a few seconds each minute) several times in a row: the server restarts on the previous complete slot, and `dcs.log` says which.
