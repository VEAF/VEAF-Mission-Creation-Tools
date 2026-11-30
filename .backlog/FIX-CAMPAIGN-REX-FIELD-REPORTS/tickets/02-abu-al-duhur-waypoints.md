# 02 — Waypoints missing at Abu al-Duhur

Status: ✅ done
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

## Found (2026-11-30)

The defect is ours, and it is the same for both aircraft: a slot at Abu al-Duhur spawns the **red** dynamic-slot template, which carries no flight plan and no presets.

Measured on the built `Campagne_Oronte.miz` of 2026-11-30 (`warehouses.airports`, each `linkDynTempl` read against the template groups):

| Airfield at build | A-10C II link | F-15E link | route points of the template |
|---|---|---|---|
| blue (id 11, 15, 16) | `A-10C II  Template` | `F-15E S4+ Template` | 20 |
| neutral (id 26, Minakh) | the blue ones | the blue ones | 20 |
| **red (id 1, 14, 21, 27, 31)** | **`A-10C II  Template Red`** | **`F-15E S4+ Template Red`** | **1** |

The cause: `campaign next` lists every airfield zone under `blue.airports`, so a captured airfield has its slots (FIX-CAMPAIGN-THIRD-SERVER-FLIGHT 01). The build then applied the sides one after the other, and the mission's `red:` block has no `airports:` list: it stocked every airfield red held at build, the listed ones included, and re-linked each type to its own template. The shipped catalogue holds a red template for every type, so the enemy-side limitation recorded on 2026-11-19 as "not seen, red has no template" was wrong. Neutral airfields are not swept by the red default, which is why Menagh/Minakh worked and Abu al-Duhur, the first red airfield captured, did not.

The waypoints and the presets are injected into the template groups by coalition (`waypoints_injector`, `presets_injector`: the `blue_planes` plan matches a blue template). A red template matches no plan, so nothing is injected: the A-10C shows only DCS's own base (Aleppo is waypoint 77 of that base, as David read), the F-15E only its bullseye B. The radios are the same case: no presets.

David's reading holds: waypoint 77 was DCS's own. The defect is that none of ours reached the aircraft.

## Fixed

`apply_warehouses` no longer lets a side declared with no `airports:` list sweep up an airfield another side's list names: the listed airfield keeps the listing side's templates, whatever the order of the sides. The enemy side still stocks its own other airfields. Tests: `TestAirfieldListedByAnotherSide` (`test_warehouses_injector.py`). The `known-limitations.yaml` entry `campaign-enemy-side-restocks-listed-airfields` is rewritten with the measurement and marked fixed in 6.42.0.
The mission folders already built keep the wrong links until `campaign next` and the build run again with this version: the Oronte mission needs a rebuild and a redeploy.

## Done when

A captured airfield's aircraft have the same waypoints and radios as one blue from the start; with tests.

## Flight check

On the Campagne server: a slot at a captured airfield has its WP and its radios.
