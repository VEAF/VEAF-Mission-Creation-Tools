# 03 — An AWACS spawned by `-awacs` gets a callsign

Status: ✅ done — the callsign seen in game 2026-12-07; the escort that still does not join is FIX-DCS-CHECKS-2026-12-07 ticket 01
Type: fix

## Measured (R41, 2026-12-04)

The `-awacs` A-50 answered `getCallsign()` with `-1` and `dcs.log` logged `Error in wMessage::buildSpeech(), event = wMsgFlightOnStation` the second it appeared. Its escort landed at Gudauta; the same escort spawned for the editor's E-3A `Overlord 1` joined it within 2 min.
The unit was submitted with no callsign: the trap `aircraft-spawned-without-callsign-is-mute` (2026-11-22), on the one path FIX-CAMPAIGN-SIXTH-SERVER-FLIGHT 05 did not cover.

## Done

`veafAircraftSpawn.freeAwacsCallsign`: a western AWACS gets the first free `Overlord`…`Darkstar` callsign (`{ [1] = family, [2] = flight, [3] = 1, name = "Magic11" }`), a country with numeric callsigns (the same list as `aircraft_identity.py`) the first free number from 101; free means no airplane flying answers to it. `veafSpawn.spawnAwacs` submits it.
Tests: four in `TestAwacsSpawn` (`test_veafAwacsEscort.lua`).

## Not proven

That the missing callsign is why the escort would not join. The two runs also differed by side (a red A-50 against the blue E-3A). R59 item 2 tells the two apart.

## Seen in game, 2026-12-07

R59 item 2 on the demo test mission built from `develop` (6.42.0+10414c93): `-awacs hdg 90, escort fox3, side blue` gives `Magic1-1`, `side red` gives `101`, and dcs.log has no `buildSpeech` error. The callsign holds.
The escort still does not join: alone, far from any red aircraft, it drifted 3.5 → 14.3 NM from its E-3A in 3 min, descending, then landed.
A blue C-130 spawned by `coalition.addGroup` is not escorted either, while `Texaco 1` (placed in the Mission Editor) is: DCS does not escort a group added by script, whatever its callsign or side. That defect is FIX-DCS-CHECKS-2026-12-07 ticket 01.
