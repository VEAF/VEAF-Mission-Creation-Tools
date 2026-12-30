# 02 — A CAP chases a leaving target far out of its zone

Status: ✅ done — shipped, not checked in game; closed 2026-12-30 (David: production is the test), what to look for is in [untested-in-production](../../../docs/agents/untested-in-production.md)
Type: fix

## Measured, 2026-12-07

R42 item 2, demo test mission built from `develop` (6.42.0+10414c93), near Tbilisi, away from the carriers and the red aircraft of the demo.
A blue `_spawn cap, name f15-fox3, side blue, hdg 90` two-ship; an unarmed red MiG-29S added by script 100 km east, flying at it, turned back east when 61.9 km from the CAP.

| Mission time (s) | CAP leader from its zone centre | CAP to target | Target from the zone centre |
|---|---|---|---|
| 1148 (just after the turn) | 48.8 km | 56.7 km | 105 km |
| 1183 | 59.3 km | 39.2 km | 98 km |
| 1218 | 68.8 km | 34.1 km | 102 km |
| 1250 | 79.4 km | 35.6 km | 114 km |

dcs.log for that target: only `new detection of targetName=RED TARGET2-1, priority=24674`; no `goes for target`, no `is leaving, not chasing it`.
The watchdog weighs only the targets inside the zone and gave no order; the chase is DCS's own engagement, which nothing breaks off.
The watchdog's leaving rule itself is seen to work: `targetName=veafSpawn-f14a-fox3 #0003-1 is leaving, not chasing it` (15:37:41).

## To do

1. Read what task the spawned CAP carries that lets DCS engage beyond the zone (the template's `EngageTargets` / CAP task, its `maxDist`) — the PRD of FEAT-CAP-WATCHDOG says what the watchdog was meant to own.
2. Make a CAP come back to its zone when its target leaves it: bound DCS's engagement, or have the watchdog break off (`resumePatrol`) a pursuit it did not order once the target is out of the zone and cold.
3. Then FEAT-CAP-WATCHDOG ticket 03 can tune `CAP_COLD_CUTOFF` in game.

## Done when

The run above ends with the blue CAP back inside its zone, with a test of the break-off on the mocks.

## Done, 2026-12-13

Cause, read in the code and in the templates: the `veafSpawn-` CAP templates are Mission Editor flights tasked `CAP`, so their first waypoint carries the `EngageTargets` (Air, priority 0, no `maxDist`) the editor adds by itself (`test/veaf-tools/mission-builder/src/spawnableAircrafts`, `veafSpawn-f15-fox1`). `veafAircraftSpawn.firstWaypointOptions` copied that `ComboTask` whole as the "options" of the role, so every `-cap`, `zone_defense` and `-escort` spawned with an unbounded air engagement of its own, besides the watchdog. Once the watchdog lifted `PROHIBIT_AA` for a target, DCS's engagement had no distance bound and nothing took it back; `resumePatrol` even put it back on the first waypoint.
The table of the ticket is also misread on one point: with one target, the watchdog does order — an `EngageUnit` on the group, logged at trace level only; `goes for target` is logged only when targets are spread over several aircraft.

Fix: `firstWaypointOptions` leaves the engagement tasks (`EngageTargets`, `EngageTargetsInZone`) out and renumbers the rest, so the watchdog is the only one to engage, as `raceTrackRoute`'s comment already says it is meant to be. Test: `test_first_waypoint_options_leave_the_engagement_tasks_out` (`test_veafAircraftSpawn.lua`).
No break-off rule was added: with nothing but the watchdog's `EngageUnit`, a leaving target is dropped (`is leaving, not chasing it`) or expires after 20 s, and either rebuilds the patrol (`resumePatrol`), as the mocks already test.

Risk found by the review of #1484: `cap-engages-only-through-an-engage-task-before-its-orbit` (known limitations, measured 2026-10-03) saw editor CAP flights with no `EngageTargets` hold fire for four minutes. Those flights had no scripted attack task; a VEAF CAP gets the watchdog's `EngageUnit`, which was never measured alone, since the template's `EngageTargets` always rode along until now.

To check in game, both halves of R42 item 2:

1. An **armed** red target flying at the CAP inside its zone: the CAP **fires** (a missile in `dcs.log` or on the F10 map) within 2 min of `new detection`.
2. The run of the table above: the CAP leader back under its zone's radius within 2 min of the target turning cold, and `is leaving, not chasing it` or `resumes its patrol` in `dcs.log`.

If item 1 fails, the fallback is to turn the template's `EngageTargets` into an `EngageTargetsInZone` on the CAP's own zone, rather than dropping it. Then FEAT-CAP-WATCHDOG ticket 03 can tune `CAP_COLD_CUTOFF`.
