# 04 — Transport troop zones that do not follow a change of side

Status: ✅ done — the zone followed already; the stale menu is fixed with ticket 03 (VEAF/CTLD 2.2.2)

Noted during an earlier campaign session: when an airfield changes hands, its troop pickup zone kept serving the old side.
The code read on 2026-12-14 says it should follow: `serveLogisticZone` in `veafTransportMission.lua` (around line 885) unregisters the logistic zone on a change of hands, then `registerTroopZone` (around line 866) unregisters and registers the troop zone under the new coalition (FIX-CAMPAIGN-MISSION-1-FINDINGS ticket 05, VMCT #1111).

1. Reproduce: capture an airfield on the local server, then land a blue helicopter there and open the CTLD troop menu; check that a red one no longer can. Deadline: t+20 min of game time.
2. If it follows the change, close as 🚫 with the measurement.
3. If not, find which path skips `registerTroopZone` (a deactivation without a re-registration, a field that comes back to its first owner) and fix it with a Lua test.

## Measured (2026-12-15)

Does not reproduce as a zone defect.
The calls `veafTransportMission` makes (covered by `test_veafTransportMission.lua`) were played on the real `CTLDZoneManager` of the vendored `CTLD.lua` 2.2.1, under the Lua mocks, a point 100 m inside the zone:

| step | blue can board | red can board |
|---|---|---|
| 1 red holds (unregister, register red) | no | yes |
| 2 contested (`setTroopZoneActive` false) | no | no |
| 3 blue captures (unregister, register blue) | yes | no |
| 4 released | no | no |
| 5 blue back, same side (`setTroopZoneActive` true) | yes | no |
| 6 red recaptures, the first owner (unregister, register red) | no | yes |

What does lag is the menu of a helicopter already on the ground at the field: none of these calls publishes `OnTroopZoneUpdated`, so the old side keeps its « Load from » entry (loading is refused: « This pickup zone is not available to your coalition ») and the new side does not get it until it takes off and lands.
That is ticket 03's CTLD defect; its fix covers this case.

## Fixed (CTLD 2.2.2)

With VEAF/CTLD#375, the six changes of hands of the table above publish 8 `OnTroopZoneUpdated` events (0 before), so a grounded helicopter's troop menu follows the zone.
