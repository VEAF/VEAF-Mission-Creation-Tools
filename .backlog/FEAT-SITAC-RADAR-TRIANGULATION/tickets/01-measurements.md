# 01 — The measurements in DCS

Status: ⏸ paused — with the lot (David, 2026-12-30)
Type: measure

One test mission, flat ground and a ridge, with a search radar, an SA-10, an SA-6, an SA-8 and a ship; one AI aircraft and one player.
Each question has a time limit in mission time, written before the run.

**In the mission**

1. `getRadar()` for each radar: off, searching, tracking, firing; the object it gives while tracking. The same with a radar Skynet switches off, and one switched off by `enableEmission(false)`.
2. `getRadar()` when the aircraft tracked is a player's.
3. `getDetectedTargets(RWR)` for the AI aircraft and for the player's: what comes back, within what range, with what delay, behind the ridge or not.
4. The cost, on a full Open Training: one call of `getRadar()`, of `getDetectedTargets(RWR)` and of `land.isVisible`, each timed apart over 100 calls; the number of radars and of aircraft; how many pairs are left after the cheap tests (PRD, « Performance »). From these, the size of a slice that stays under 2 ms.

**In the cockpit**, on the same flight, in at least an F-16C, an F/A-18C, an F-15E or another module by a third party, and an FC3 aircraft

5. `LoGetTWSInfo()`: does the module fill it? `Azimuth` (its reference, its step), `Power` (its range, against the distance), `SignalType` when the radar goes from search to track, then fires.
6. Whether it still works on our servers with their export settings.

The readings of 1 to 3 and of 5 carry the same mission time, so that both sources are compared on the same moment.

**If no slice under 2 ms gives a useful fix in a few minutes, the lot stops here.**

Done when: the answers are in this ticket with their figures and their date, the surprising ones are in `known-limitations.yaml`, and tickets 02 and 05 are confirmed, changed or dropped.
