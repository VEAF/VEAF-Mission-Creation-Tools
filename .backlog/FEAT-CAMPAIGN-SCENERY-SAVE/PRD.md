# FEAT-CAMPAIGN-SCENERY-SAVE — the destroyed scenery is written when something falls, not every minute

Status: ✅ done — shipped, not checked in game; closed 2026-12-30 (David: production is the test), what to look for is in [untested-in-production](../../docs/agents/untested-in-production.md)

Origin: David, 2026-12-06, from the measure of the campaign state: `scenery_destroyed` is **768 096 of 852 994 bytes (90 %)** and is rewritten whole every 60 s of mission time although it changes only when a building or a pole falls.
"Not rewriting all the time for nothing is a very good idea. The same principle, two files in turn, and react to a destruction event if there is one." Noted for later, not for now.

## What was measured (2026-12-06)

- 11 203 records `{id, x, z}`, about 68 bytes each, coordinates with 17 digits (`127123.48486328125`).
- `veafCampaign.destroyedScenery()` builds the list at each save (the campaign's `data.scenery_destroyed`, then `veafMissionDb.destroyedScenery`); the reload puts it back in `data.scenery_destroyed`, and the mission re-destroys each object.
- It is **persistence data**: nothing in it is there for the map or for syntax.

## Decisions (David, 2026-12-06)

1. A **file of its own** for the destroyed scenery, written **on a destruction event** (a record added), not on the minute.
2. The **same principle as FEAT-CAMPAIGN-SAVE-INCREMENTAL**: two slots in turn, a keyword that ends the file, the reload takes the newest complete one. Written in batches too if a burst of destructions makes one write long.
3. `persistent.state` then carries no scenery: it falls from 853 KB to about 85 KB (the figure of that day; with the units block of FEAT-CAMPAIGN-SITAC-UNITS the real save went from 972 KB to 204 KB).

## To read before building (not decided)

- The event that adds a record: `veafMissionDb.destroyedScenery[id] = { ... }` (`veafMissionDb.lua`, line 631) and the scenery death events (see the memory note "Événements de mort du décor DCS": `event.pos` is nil, `getName` is the numeric id).
- Whether the reload matches an object by id alone or by position too, before any rounding of `x`/`z` (rounding to 1 m would cut the file by a third, at the risk of re-destroying the wrong object).
- Migration: a state that still holds `scenery_destroyed` is read once, then the new file takes over.
- Who else reads the key: the bot plugin and `foothold-sitac` (grep first).

## Scope

[01 — The destroyed scenery in a file of its own](tickets/01-scenery-file.md): the questions above are answered there, from the code.

## Order

After FEAT-CAMPAIGN-SAVE-INCREMENTAL.
