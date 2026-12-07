# 02 — A CAP chases a leaving target far out of its zone

Status: ⬜ ready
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
