# 01 — Measure the need, then check the missions

Status: 🔄 in-progress
Repository: VMCT (build tools; a known limitation).

1. Measure first, it is a belief, not a fact yet: on the local server, one E-3A with « EPLRS(on) » and one without, an F-16C and an F/A-18C each. Does each jet's datalink show the AWACS's surveillance tracks with and without EPLRS? Deadline: t+15 min of game time. Write the four results here with the DCS version.
2. If EPLRS is needed: add a `kind: dcs` entry to `known-limitations.yaml` with the measurement, and make `veaf-tools mission build` (or its check step) warn on any AWACS group whose first waypoint has no EPLRS action, naming the group. Decide with David whether the tool should also add it by itself.
3. If it is not needed: close as 🚫 with the measurement.

Done when: the measurement is written, and, if needed, the warning exists with its test.

## Sources (2026-12-15)

- ED beta tester Grimes, 2019-03-02, on the ED forum thread [AWACS not contributing to datalink](https://forum.dcs.world/topic/199692-fixed-internally-awacs-not-contributing-to-datalink/): datalink for AI is tied to the « EPLRS » task; old missions with an AWACS must add it. The same thread shows a mission with EPLRS on that still failed, because of two tankers on TACAN 1Y and 2Y (a DCS bug at the time): EPLRS is necessary, not always sufficient.
- DCS 2.9.33.31054 Mission Editor code, `MissionEditor/modules/me_action_db.lua` (`autoActions.plane.Default`): the editor adds `EPLRS` on the first waypoint of **every new plane group** whose type declares EPLRS, an AWACS included. `me_mission.lua` `addEPLRS()` adds it to every group of a mission older than version 4 on load. So a hand-placed AWACS has EPLRS unless the mission maker deletes the action, or the group was written by a tool that does not add it.
- F-16C Early Access Guide (DCS 2.9, TNDL chapter): Air Surveillance tracks come from C2 platforms (E-3A, E-2D) on the Mission channel; HSD control page 2, `A SURV` toggles them. F/A-18C Early Access Guide: SA page, `SENSR` sub-level, `SURV` boxed shows AWACS tracks; the AWACS itself shows as a PPLI circle with a dot.
- Neither manual mentions EPLRS. No ED statement newer than 2019 was found; the forum refuses automated fetches, so only that thread was read in full.

Reading: the belief matches ED's own statement, but it is seven years old. The in-game measurement stays to be done.

## Measurement protocol

Test mission `D:\dev\_VEAF\tmp\eplrs-awacs-test\EPLRS-TEST-AWACS.miz` (copied to `Saved Games\DCS\Missions`), generator `make_eplrs_test.py` beside it.
Caucasus, base mission saved by the DCS 2.9 Mission Editor.
Two E-3A placed in the mission, both late-activated, same race-track 30 km south-east of Kutaisi: « AWACS SANS EPLRS » (Overlord, actions SetUnlimitedFuel, AWACS, Orbit) and « AWACS AVEC EPLRS » (Magic, same plus EPLRS on).
One red An-26B orbiting 70 km east-north-east of the players, behind them and out of their radar.
Client « TEST F-16C » and « TEST FA-18C », airborne, heading west; a game master slot.
F10 > Other > TEST EPLRS activates one AWACS and removes the other, and logs `EPLRS-TEST` in dcs.log.
Only one AWACS is ever active: the F-16 HSD does not say which AWACS a track came from.

## Measurement (2026-12-15, DCS 2.9.33.31054, David on his local server)

Mission `EPLRS-TEST-AWACS-v2.miz` (v1's F10 menu was broken), timings from dcs.log (`EPLRS-TEST` lines, slot changes):

| AWACS active | F-16C (HSD) | F/A-18C (SA page) |
|---|---|---|
| Overlord, **without** EPLRS (t=16 s to 177 s) | no contact (t=16 to 131 s) | no contact (t=139 to 177 s) |
| Magic, **with** EPLRS (from t=177 s) | contacts (from t=213 s) | contacts within 3 s (t=177 to 211 s) |

Conclusion: in DCS 2.9.33 an AWACS placed in the Mission Editor sends no surveillance track over Link 16 without the « EPLRS » action. EPLRS is needed.

## Delivered

- `mission_builder/awacs_eplrs.py`: `find_awacs_without_eplrs` names every plane or helicopter group tasked `AWACS` (or carrying the AWACS task on its route) whose first waypoint has no enabled « EPLRS » action set on. `mission build` warns (`report_awacs_without_eplrs`), `mission validate` too (`_check_awacs_without_eplrs`).
- Known limitation `awacs-without-eplrs-sends-no-datalink-track`; message explained in `doc/mission-maker/build-messages/routes-and-tables.md` (FR + EN).
- Checked on real sources (2026-12-15): flags « AWACS SANS EPLRS » and not « AWACS AVEC EPLRS » in the test mission; on D:\dev\_VEAF, no Open Training v6 and not the demo; `AWACS_RED` in Foothold Caucasus and Kola, `Red EWR Awacs` in Foothold Kola, and the blue « AWACS Magic » of the Syria dynamic campaign (`tmp/dynamic-syria`), written through the MCP `add_air_group` + `edit_route`, which add no EPLRS.

Decided by David (2026-12-15, « oui, ajoute-le »): the tools add it themselves. The MCP `add_air_group` (`turn_awacs_datalink_on`) and `insert_air_group_into_content` (composites, carrier group) put « EPLRS » on first at an AWACS flight's first point, naming its group id. The build does not patch an existing mission: it warns.
