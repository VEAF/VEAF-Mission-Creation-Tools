# 02 — The mission sends each player's slot callsign and spawn time

Status: ⬜ ready
Type: feature
Repository: VMCT (this one), the campaign's `sitac` block and live table.

## What

1. Each player entry of the `sitac` block and of the live table carries:
   - `callsign`: the callsign of his DCS slot, from `Unit.getCallsign` (for example « Enfield11 »), as DCS gives it; absent when DCS gives none;
   - `spawnedAt`: the mission time of his birth in that aircraft (the `S_EVENT_BIRTH` of a player unit, or the time his unit was first seen).
2. A respawn in the same slot gives a new `spawnedAt`, even if the unit id is the same.
3. Check in the campaign mission, through the bridge, what `Unit.getCallsign` returns for a client slot and for a dynamic slot; write it in this ticket.

## Done when

Lua tests on the player entry (callsign present or absent, a respawn changes `spawnedAt`); the measure of `getCallsign` is written here.
