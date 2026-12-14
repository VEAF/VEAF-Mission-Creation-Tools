# 04 — Transport troop zones that do not follow a change of side

Status: ⬜ ready

Noted during an earlier campaign session: when an airfield changes hands, its troop pickup zone kept serving the old side.
The code read on 2026-12-14 says it should follow: `serveLogisticZone` in `veafTransportMission.lua` (around line 885) unregisters the logistic zone on a change of hands, then `registerTroopZone` (around line 866) unregisters and registers the troop zone under the new coalition (FIX-CAMPAIGN-MISSION-1-FINDINGS ticket 05, VMCT #1111).

1. Reproduce: capture an airfield on the local server, then land a blue helicopter there and open the CTLD troop menu; check that a red one no longer can. Deadline: t+20 min of game time.
2. If it follows the change, close as 🚫 with the measurement.
3. If not, find which path skips `registerTroopZone` (a deactivation without a re-registration, a field that comes back to its first owner) and fix it with a Lua test.
