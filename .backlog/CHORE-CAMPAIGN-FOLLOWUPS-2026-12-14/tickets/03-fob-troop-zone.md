# 03 — A CTLD FOB not registered as a troop zone

Status: ✅ done — fixed in VEAF/CTLD 2.2.2 (VEAF/CTLD#375), vendored

Noted during an earlier campaign session: troops could not be boarded at a FOB built with CTLD.
The code read on 2026-12-14 says it should work: `CTLDFOBManager` registers a troop zone when a FOB is deployed (`src/scripts/community/CTLD.lua`, around line 20368), behind the setting `troopPickupAtFOB`, `true` by default (line 4688).

1. Reproduce on the local server: build a FOB with CTLD, land a helicopter in it, open the CTLD troop menu. Deadline: t+15 min of game time.
2. If troops can be boarded, close as 🚫 with the measurement.
3. If not, find why (a VEAF override of the setting, the radius, the zone left inactive, `OnTroopZoneUpdated` not refreshing the menu) and fix it with a Lua test.

## Measured (2026-12-15)

Reproduced, not in game (no DCS running on the local machine), but on the vendored `CTLD.lua` 2.2.1 run under the Lua mocks of `test/lua/dcs_mocks.lua`:

| step | result |
|---|---|
| `registerFOBAsTroopZone("Deployed FOB #1", p, 150, blue)` | `true` |
| `getTroopZoneAtPoint` 50 m from the centre, blue | the zone |
| `OnTroopZoneUpdated` events published | **0** |

The zone is registered and boardable; what is missing is the menu.
CTLD builds a grounded player's « Embark / Extract Troops » entries from the zones that exist when the menu is built, and rebuilds it on `OnTroopZoneUpdated` (`CTLDPlayerManager`, the `refreshOnGroundPlayers` subscriber).
`registerFOBAsLogistic` publishes `OnLogisticZoneUpdated`; `registerFOBAsTroopZone` publishes nothing, and the `OnFOBDeployed` subscriber refreshes the equipment and JTAC sections only.
So the pilot who builds the FOB and stays landed in it gets no « Load from » entry until they take off and land again.

Not a VEAF override: `troopPickupAtFOB` and `fobTroopPickupRadius` are read nowhere in `src/scripts/veaf/`.
Still the case on `VEAF/CTLD` `develop` (f80e4096, 2026-12-14).

**Fix, in VEAF/CTLD** (`src/CTLD_zone.lua`): publish `OnTroopZoneUpdated` from `registerFOBAsTroopZone`, `unregisterTroopZone` and `setTroopZoneActive`, as `registerFOBAsLogistic` does for its own event — the last two also close ticket 04's stale menu.
Then vendor the release into VMCT.
Recorded meanwhile as known limitation `ctld-troop-menu-stale-on-zone-change`.

## Fixed (CTLD 2.2.2)

VEAF/CTLD#375 makes `registerFOBAsTroopZone`, `unregisterTroopZone` and `setTroopZoneActive` publish `OnTroopZoneUpdated`; CTLD 2.2.2 is vendored. Measured on the built `CTLD.lua` under the Lua mocks: a FOB registration publishes 1 event (0 before).
