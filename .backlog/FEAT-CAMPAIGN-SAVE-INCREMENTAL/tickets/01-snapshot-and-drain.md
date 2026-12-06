# 01 — Snapshot, drain by batches, keyword, two slots, reload

Status: ⬜ ready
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

## Flight check (David, does not block)

Kill DCS with `taskkill` during a save (the drain lasts a few seconds each minute) several times in a row: the server restarts on the previous complete slot, and `dcs.log` says which.
