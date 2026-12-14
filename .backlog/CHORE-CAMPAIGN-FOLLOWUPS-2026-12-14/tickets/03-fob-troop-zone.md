# 03 — A CTLD FOB not registered as a troop zone

Status: ⬜ ready

Noted during an earlier campaign session: troops could not be boarded at a FOB built with CTLD.
The code read on 2026-12-14 says it should work: `CTLDFOBManager` registers a troop zone when a FOB is deployed (`src/scripts/community/CTLD.lua`, around line 20368), behind the setting `troopPickupAtFOB`, `true` by default (line 4688).

1. Reproduce on the local server: build a FOB with CTLD, land a helicopter in it, open the CTLD troop menu. Deadline: t+15 min of game time.
2. If troops can be boarded, close as 🚫 with the measurement.
3. If not, find why (a VEAF override of the setting, the radius, the zone left inactive, `OnTroopZoneUpdated` not refreshing the menu) and fix it with a Lua test.
