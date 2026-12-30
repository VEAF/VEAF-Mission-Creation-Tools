# 02 — The mission sends each player's slot callsign and spawn time

Status: ✅ done — shipped, not checked in game; closed 2026-12-30 (David: production is the test), what to look for is in [untested-in-production](../../../docs/agents/untested-in-production.md)
Type: feature
Repository: VMCT (this one), the campaign's `sitac` block and live table.

## What

1. Each player entry of the `sitac` block and of the live table carries:
   - `callsign`: the callsign of his DCS slot, from `Unit.getCallsign` (for example « Enfield11 »), as DCS gives it; absent when DCS gives none;
   - `spawnedAt`: the mission time of his birth in that aircraft (the `S_EVENT_BIRTH` of a player unit, or the time his unit was first seen).
2. A respawn in the same slot gives a new `spawnedAt`, even if the unit id is the same.
3. Check in the campaign mission, through the bridge, what `Unit.getCallsign` returns for a client slot and for a dynamic slot; write it in this ticket.

## Delivered (2026-12-14)

- `callsign` and `spawnedAt` in each player entry of the `sitac` block and of the live table (`veafCampaign.sitacPlayers`, `veafCampaign.livePlayers`); `spawnedAt` in whole seconds, from `S_EVENT_BIRTH` or `S_EVENT_PLAYER_ENTER_UNIT` (the two events of one spawn, within 10 s, give one time), else the time the unit was first read.
- The live entry also carries `objectId`, the unit's runtime object id (`id_`), which ticket 15 found SRS reports as `unitId`: the bot's key to tie a transponder to its aircraft (ticket 17).
- **Not measured yet**: what `Unit.getCallsign` returns for a client slot and for a dynamic slot of the campaign mission. No DCS with a player in it could be run from the implementing session; it is part of the in-game check.

## Done when

Lua tests on the player entry (callsign present or absent, a respawn changes `spawnedAt`); the measure of `getCallsign` is written here.
