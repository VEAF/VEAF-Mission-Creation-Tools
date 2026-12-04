# 03 — An AWACS spawned by `-awacs` gets a callsign

Status: 🧑 waiting-human — R59 item 2 in `DCS-SESSION-TODO.md`
Type: fix

## Measured (R41, 2026-12-04)

The `-awacs` A-50 answered `getCallsign()` with `-1` and `dcs.log` logged `Error in wMessage::buildSpeech(), event = wMsgFlightOnStation` the second it appeared. Its escort landed at Gudauta; the same escort spawned for the editor's E-3A `Overlord 1` joined it within 2 min.
The unit was submitted with no callsign: the trap `aircraft-spawned-without-callsign-is-mute` (2026-11-22), on the one path FIX-CAMPAIGN-SIXTH-SERVER-FLIGHT 05 did not cover.

## Done

`veafAircraftSpawn.freeAwacsCallsign`: a western AWACS gets the first free `Overlord`…`Darkstar` callsign (`{ [1] = family, [2] = flight, [3] = 1, name = "Magic11" }`), a country with numeric callsigns (the same list as `aircraft_identity.py`) the first free number from 101; free means no airplane flying answers to it. `veafSpawn.spawnAwacs` submits it.
Tests: four in `TestAwacsSpawn` (`test_veafAwacsEscort.lua`).

## Not proven

That the missing callsign is why the escort would not join. The two runs also differed by side (a red A-50 against the blue E-3A). R59 item 2 tells the two apart.
