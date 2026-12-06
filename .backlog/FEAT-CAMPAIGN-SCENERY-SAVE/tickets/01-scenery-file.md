# 01 — The destroyed scenery in a file of its own, written when something falls

Status: 🔄 in-progress
Type: feature
Repository: VMCT (this one)

## Read

The PRD of the lot and `.backlog/FEAT-CAMPAIGN-SAVE-INCREMENTAL/PRD.md`. Code: `veafCampaign.lua` (`saveSnapshot`, `saveWork`, `startSave`, `nextSlot`, `slotStatus`, `writeSlotNow`, `readSave`, `loadSave`, `applySave`), `veafMissionDb.recordDestroyedScenery`.

## Answers read from the code (2026-12-06)

1. **The event.** `veafMissionDb.recordDestroyedScenery` (a `S_EVENT_DEAD` callback) adds `destroyedScenery[id]` and returns true. It gains a listener list (`addSceneryListener`); the campaign registers one that only raises a flag. The beat (10 s) starts a drain of the scenery file when the flag is up and no scenery drain is open, so a burst of 1 000 objects falling in a few seconds costs one drain, not 1 000 snapshots. Nothing is written on the minute.
2. **Id or position.** Nothing in this repository matches a destroyed object on reload, by id or by position: `veafCampaign.data.scenery_destroyed` is filled by `applySave` and read back by `destroyedScenery()` to be written again; the Python tools carry the list from state to state (`next_mission`, `turn_manager`) and only count it. The PRD's "the mission re-destroys each object" is not in the code. With no consumer to prove id-only matching, **`x` and `z` are kept exact** (the prudent answer). Rounding to 1 m would cut the file by a third; it can be decided the day something re-destroys objects.
3. **Migration.** A state that still holds `scenery_destroyed` is read once and merged by id with the scenery file. The state keeps carrying the key **as long as no scenery slot is complete on disk** and the list is not empty, so a crash before the first scenery drain, or a disk that refuses the new file, loses nothing. The first complete scenery slot makes the state drop the key. A new state without the key and without a scenery file loads an empty list. A fresh start (reset, no state, other campaign) ignores a scenery file and rewrites it empty.
4. **Who else reads the key.** Only this module and the Python campaign tools (`campaign_manager`, episodic `mission-NN.state`, unchanged: still carries the key). `foothold-sitac` and the bot plugin (`plugins/campaign/reader.py`, branch `veaf-3.0.5`) do not read it: the bot lists a campaign by `persistent.state` / `.tmp` carrying a `sitac` block and reads that block. The new files are **`persistent.scenery`** and **`persistent.scenery.b`**: not taken for a state file. No change to the bot.
5. **Synchronous end.** `endCampaign` and `onMissionEnd` call `writeState`, which after the state writes the scenery file in one go (an open scenery drain is given up) when the flag is up. A test per caller.

## To do (tests first, `poetry run test-lua`)

- Listener in `veafMissionDb`; flag in the campaign; beat starts the drain.
- Two scenery slots with the keyword, written by batches; the reload takes the newest complete one (shared code with the state's slots).
- The state omits the key once a scenery slot is complete.
- Migration cases above; the synchronous callers.
- Docs FR + EN (`PERSISTENT_CAMPAIGN`), CHANGELOG.

## Done when

`persistent.state` carries no scenery once the scenery file is whole, the scenery file is written only after a destruction (or a migration/reset), a kill during its drain leaves the other slot whole, and a legacy state reloads its scenery.
