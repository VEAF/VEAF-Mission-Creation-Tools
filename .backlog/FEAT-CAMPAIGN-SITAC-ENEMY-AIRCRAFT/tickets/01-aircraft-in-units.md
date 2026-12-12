# 01 — The `units` list carries the enemy AI aircraft

Status: 🧑 waiting-human — implemented in [#1476](https://github.com/VEAF/VEAF-Mission-Creation-Tools/pull/1476); the in-game check (`../in-game-check.py`, over the VEAF bridge) waits for DCS to run

## What

1. `sitacUnitRefs` adds the enemy side's groups of category airplane and helicopter that are alive and in the air, whatever spawned them (campaign CAP, raids, bombers, QRA, Mission Editor groups). A unit with a human pilot is left out.
2. Each one is a ref of `kind = "aircraft"`, with `detected = false` (ticket 02 sets it), read by `sitacUnitRecordOf` where it is now, and converted by `sitacUnitOf` with `altitude` (m), `heading` (degrees true) and `speed` (m/s) on top of the usual fields.
3. The live feed (FEAT-CAMPAIGN-SITAC-REALTIME) reads them at the players' aircraft rate, not the ground units' one.
4. The list has no holes (the bot reads a Lua table with holes as a dict).

## Done when

- Lua tests: an enemy AI flight in the air is listed; one on the ground, a dead one, a human one and a friendly one are not; the fields are present.
- Checked in DCS with the game master view on: a red CAP shows on veaf.org where the F10 map shows it.
