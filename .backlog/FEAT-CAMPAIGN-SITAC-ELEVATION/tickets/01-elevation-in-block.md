# 01 — The `sitac` block carries the terrain elevation of ground places

Status: ✅ done (merged and deployed; in-game check in the PRD)

## What

1. `sitacUnitOf` adds `elevation` (m): `land.getHeight({ x = record.x, y = record.z })` at the unit's place.
2. Zones carry `elevation` at their centre, computed once per zone (a zone does not move).
3. An ejected pilot carries `elevation` at his place, besides his `altitude`.
4. The wrecks of FEAT-CAMPAIGN-SITAC-LOSSES carry `elevation` at the wreck's place, when that lot is done.
5. Aircraft keep `altitude` only.
6. The live feed (FEAT-CAMPAIGN-SITAC-REALTIME) carries `elevation` with the ground units it moves.

## Done when

- Lua tests with a mocked `land.getHeight`: present on units, zones and ejected pilots; absent from aircraft.
- Checked in DCS: the elevation of an airfield zone on veaf.org equals the airfield elevation the F10 map gives, to the metre.
