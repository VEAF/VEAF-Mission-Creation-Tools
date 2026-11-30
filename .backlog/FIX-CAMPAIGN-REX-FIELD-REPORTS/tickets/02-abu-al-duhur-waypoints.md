# 02 — Waypoints missing at Abu al-Duhur

Status: ⬜ ready
Type: investigation then fix

## Read

Rex, 2026-11-29: the waypoints (and perhaps the radios) of aircraft leaving Abu al-Duhur are not loaded or badly loaded; it is the first airfield captured that was not blue at the start.
Rex's details, 2026-11-30: with a dynamic A-10C slot and with a dynamic F-15E slot, the waypoints are wrong or missing; in the A-10C they are misplaced (Aleppo was waypoint 77); in the F-15E only waypoint B was there. The radios were not checked. It was long after the capture.
Abu al-Duhur went to coalition 2 on 2026-11-26 at 19:56 (`updateAirbaseLogisticsZones … reclassified A→B`), its zone woke at 19:58.

## David's reading (2026-11-30)

In the A-10C, the waypoints after about 50 (he is not 100% sure of the threshold) are DCS's own fixed base: one waypoint per airfield of the map.
So "Aleppo was waypoint 77" is probably that base, not ours; what matters is whether the campaign's own waypoints are in the low numbers.
The F-15E case (only waypoint B, which is the bullseye) is the clearer defect: none of the mission's waypoints reached it.

## To do

- First settle what is ours: in a dynamic A-10C slot of Abu al-Duhur, list the waypoints below the airfield base and check the campaign's objective waypoints are there; same in the F-15E.

- Reproduce: a slot of a captured airfield after the capture, against a slot of an airfield blue from the start; compare the route's waypoints and the radio presets of both groups (the bridge, or the saved mission).
- Read what loads the waypoints (FEAT-CAMPAIGN-OBJECTIVE-WAYPOINTS) and the Dynamic Slots of FIX-CAMPAIGN-THIRD-SERVER-FLIGHT (slots on every campaign airfield) for what differs when an airfield changes hands.
- Fix with a failing test first.

## Done when

A captured airfield's aircraft have the same waypoints and radios as one blue from the start; with tests.

## Flight check

On the Campagne server: a slot at a captured airfield has its WP and its radios.
