# 01 — The destroyed scenery in a file of its own, written when something falls

Status: ✅ done — shipped, not checked in game; closed 2026-12-30 (David: production is the test), what to look for is in [untested-in-production](../../../docs/agents/untested-in-production.md)
Type: feature
Repository: VMCT (this one)

## Read

The PRD of the lot and `.backlog/FEAT-CAMPAIGN-SAVE-INCREMENTAL/PRD.md`. Code: `veafCampaign.lua` (`saveSnapshot`, `saveWork`, `startSave`, `nextSlot`, `slotStatus`, `writeSlotNow`, `readSave`, `loadSave`, `applySave`), `veafMissionDb.recordDestroyedScenery`.

## Answers read from the code (2026-12-06)

1. **The event.** `veafMissionDb.recordDestroyedScenery` (a `S_EVENT_DEAD` callback) adds `destroyedScenery[id]` and returns true. It gains a listener list (`addSceneryListener`); the campaign registers one that only raises a flag. The beat (10 s) starts a drain of the scenery file when the flag is up and no scenery drain is open, so a burst of 1 000 objects falling in a few seconds costs one drain, not 1 000 snapshots. Nothing is written on the minute.
2. **Id or position.** Nothing in this repository matches a destroyed object on reload, by id or by position: `veafCampaign.data.scenery_destroyed` is filled by `applySave` and read back by `destroyedScenery()` to be written again; the Python tools carry the list from state to state (`next_mission`, `turn_manager`) and only count it. The PRD's "the mission re-destroys each object" is not in the code. With no consumer to prove id-only matching, **`x` and `z` are kept exact** (the prudent answer). Rounding to 1 m would cut the file by a third; it can be decided the day something re-destroys objects.
3. **Migration.** A state that still holds `scenery_destroyed` is read once and merged by id with the scenery file. The state keeps carrying the key **until the scenery file is known to hold everything** (see `sceneryWhole` below) and the list is not empty, so a crash before the first scenery drain, or a disk that refuses the new file, loses nothing. A new state without the key and without a scenery file loads an empty list. A start from the declared state (reset, no state, other campaign, **unreadable state**) ignores a scenery file, starts from the declared scenery and rewrites the file with it if it exists.
4. **Who else reads the key.** Only this module and the Python campaign tools (`campaign_manager`, episodic `mission-NN.state`, unchanged: still carries the key). `foothold-sitac` and the bot plugin (`plugins/campaign/reader.py`, branch `veaf-3.0.5`) do not read it: the bot lists a campaign by `persistent.state` / `.tmp` carrying a `sitac` block and reads that block. The new files are **`persistent.scenery`** and **`persistent.scenery.b`**: not taken for a state file. No change to the bot.
5. **Synchronous end.** `endCampaign` and `onMissionEnd` call `writeState`, which after the state writes the scenery file in one go (an open scenery drain is given up) when the flag is up. A test per caller.

## To do (tests first, `poetry run test-lua`)

- Listener in `veafMissionDb`; flag in the campaign; beat starts the drain.
- Two scenery slots with the keyword, written by batches; the reload takes the newest complete one (shared code with the state's slots).
- The state omits the key once the scenery file is known whole.
- Migration cases above; the synchronous callers.
- Docs FR + EN (`PERSISTENT_CAMPAIGN`), CHANGELOG.

## Done when

`persistent.state` carries no scenery once the scenery file is whole, the scenery file is written only after a destruction (or a migration/reset), a kill during its drain leaves the other slot whole, and a legacy state reloads its scenery.

## Delivered (2026-12-06, branch `claude/campaign-scenery-save-da3245`)

Nothing was run in DCS: the code is tested with mocks only (`test/lua/test_veafCampaignSceneryFile.lua`, 31 tests).

- **Channels.** The slot code of FEAT-CAMPAIGN-SAVE-INCREMENTAL (`slotStatus`, `rememberSlots`, `nextSlot`, `saveDone`, `saveFailed`, `writeBatch`, `drainTick`) takes a channel (state or scenery) instead of assuming the state: same ranks, `seq`, keyword and batches, kept on `veafCampaign` under their own keys (`sceneryRanks`, `scenerySeq`, `sceneryDrain`). The state's own behaviour is unchanged (its 34 tests pass untouched).
- **Event.** `veafMissionDb.addSceneryListener(name, fn)`, called by `recordDestroyedScenery` after it records; the campaign's listener raises `veafCampaign.sceneryDirty`. The beat starts `startSceneryDrain` when the flag is up and no scenery drain is open; the flag falls when the drain starts and is raised again by a destruction during it (the next beat drains again, into the other slot) or by a failed write.
- **Files.** `persistent.scenery` / `persistent.scenery.b`: `return {["seq"]=N,["scenery_destroyed"]={...}}` then `-- VEAF-STATE-COMPLETE N`. The reload (`loadScenery`, called by `loadSave`) takes the newest complete slot and merges by id what the state holds (a legacy state) and the data table declares.
- **State.** `saveWork` leaves the key out only when the scenery file is known to hold everything (`sceneryWhole`): the reload found a whole slot with all the records (none declared or in a legacy state that it lacks), or a write of this mission went through, and none has failed since, and no destruction waits for its drain and no drain is open (so the state carries the scenery again for the few seconds after a fall); nothing is carried when the list is empty. A whole slot of an earlier campaign (fresh, other, unreadable start) does not count (review of #1414, defects 1 and 2). Episodic campaigns (`stateTable`, `mission-NN.state`) keep it: the Python tools read it.
- **Synchronous end.** `writeState` of a persistent campaign writes the scenery **before** the state, so the state it then writes can leave the scenery out (`writeSceneryNow`, one go, an open drain given up), then the state; `endCampaign` and `onMissionEnd` go through it.
- **Measured** on `C:\Users\David\AppData\Local\Temp\camp3` (the Bouclier de l'Oronte save of 2026-12-06): `persistent.state` 972 206 bytes, of which the `scenery_destroyed` block 768 096 (11 204 records); without it **204 106 bytes (−79 %)**. The scenery file is ~768 KB, written only after a destruction. The state's 972 KB is larger than the PRD's 853 KB because FEAT-CAMPAIGN-SITAC-UNITS added its `units` block since; the "about 85 KB" of the PRD predates it.

### Not proven

- Nothing in this repository **uses** the reloaded scenery list to re-destroy objects: `applySave` puts it in `data.scenery_destroyed`, `destroyedScenery()` writes it back, and `veafMissionDb.destroyedScenery` (what `veaf.isSceneryDestroyed` and the combat zones read) is not refilled from it. The PRD's "the mission re-destroys each object" is not in the code. Not touched here (out of scope); to look at if a destroyed building is expected to stay down after a restart.
- The scenery drain's weight per tick (`save_batch_units` = 50 records, 0.05 s) is the state's setting, not measured in game: 11 000 records take about 11 s.
- A kill during a scenery drain leaves the other slot whole (tested on the in-memory file system, not in DCS).

### Corrections after the independent review (2026-12-06)

- A failed scenery write, or a stale file of another campaign counted as "on disk", let the state drop the key with nothing whole to take over: fixed (`sceneryWhole`), one test each, proved by mutation (failure ignored, stale file counted covered, fresh start reading the file: each turns red).
- An unreadable state now starts from the declared scenery too (it started from the file plus the declared one).
- No minimum interval between two scenery drains (David's choice): under continuous destruction a drain follows another, the file is whole about 20 s after a fall. Docs and CHANGELOG say so.
- Sizes: the real save went from 972 KB to 204 KB (the PRD's 853 KB to 85 KB predates the units block).

### Second review (2026-12-06)

- A start from the declared state (reset, no state, another campaign, unreadable state) now rewrites an existing scenery file **at once, in one go, at the reload** (`loadScenery` calls `writeSceneryNow`), so that a disk refusing the file a few seconds later cannot leave the other campaign's scenery to be read back. Test with the write refused after the start; proved by mutation.
- `sceneryWhole` is false while `sceneryDirty` or a scenery drain is open: the state carries the scenery for the seconds between a fall and the end of its drain. Test and mutation.
- A legacy state reloaded, saved before the first beat, still carries the key (test; the mutation making the reload think everything is covered turns three tests red).
- A failed scenery write logs as `cannot write the destroyed scenery to ...`, not as the campaign state.
- Left as is: no back-off on the retry after a permanent failure (one log line until a write goes through, one attempt per 10 s beat).
- Not closed: a disk that refuses the scenery file from the very first write, with a stale file of another campaign, and a crash before anything else is written, still reloads the stale file (an empty declared list leaves nothing for the state to carry).
