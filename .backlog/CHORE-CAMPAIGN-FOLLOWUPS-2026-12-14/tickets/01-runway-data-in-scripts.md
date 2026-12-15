# 01 — Runway data DCS mixes up, read by two mission scripts

Status: ⬜ ready

On an airfield with several runways, `Airbase:getRunways()` gives each runway its own heading but the name and the length of another one (measured 2026-12-14 on 10 theatres, known limitation `getrunways-mixup`).
VMCT #1502 fixed the build-time generator: runway k takes the name of element 2k−1, its length is measured between its two runway spawn points (`Term_Type` 16), its centre is set between them.

Two runtime scripts still read the raw data:
1. `veafAirbases.lua` (around line 275) builds the runways the ATIS uses to announce the runway in use; it corrects the names by hand, field by field. Replace the hand corrections with the same rule as the generator, or with the runway data the build already produces.
2. `veafCampaignOps.runwayLength` (around line 492) takes the longest of the lengths. If DCS only swaps the lengths between runways, the maximum is still right and nothing is to do. Measure it first on Ben Gurion and Ramat David (Syria), whose lengths the generator corrected, and close this part as 🚫 if the maximum is right.

Done when: the ATIS announces the right runway on Ramat David and Ben Gurion with no hand correction left, a Lua test covers the rule, and the `runwayLength` measurement is written here.

## Done (2026-12-15)

Status: ✅ done (part 1 and part 2 both fixed)

**Part 1, the ATIS.** `veafAirbases.ownRunwayNames` applies the generator's rule: element 2k − 1 names runway k, else a parallel runway, else the course numbers it; a name more than 40° off both directions is ignored.
The hand table `_manualRunwayNumberCorrections` is gone; only Minakh's closed runway is kept, in `_closedRunways` (a closed runway is a fact no rule can derive).
Measured on the runway captures of the ten theatres (`veaf_build/dcs_data/airbase_dumps/runways/`), old code against new: 68 multi-runway fields differ.
The hand table was keyed on courses DCS no longer gives (Beirut's elements now come as 34 @ 349°, 16 @ 179°, 17 @ 215°), so it no longer fired, and every second runway got the first one's number.
66 of the 68 are fixed; Minakh stays right through `_closedRunways`; one changes for the worse: Khalkhalah (Syria) 07/25 becomes 08/26, as on the website's diagram (its element lies on 076° and is named after the other runway; the published number is magnetic).
Lua tests: Ramat David, Ben Gurion, Beirut, Tel Nof (parallel runway), Minakh, and the ATIS on Ramat David with a westerly wind announcing 27.

**Part 2, `runwayLength`.** The maximum is wrong, so this part was not closed as 🚫.
Ramat David: elements 2 320, 2 320, 2 296 m; runways 2 320, 2 296, 2 269 m — the maximum is right.
Ben Gurion: elements 2 588, 2 588, 2 696 m; runways 2 588, 2 696, 2 973 m — the maximum misses the 08/26.
Over the ten theatres, the maximum is short at 45 fields; 9 of them in Normandy (Creil 1 149 m for 2 244 m, Tangmere 1 280 m for 1 701 m…) fell under `min_runway_length` (1 500 m), so no campaign aeroplane left them.
`runwayLength` now measures each runway between the runway spawn points at its ends (`getParking`, `Term_Type` 16), as the generator does, and falls back on the element 2k − 1's length. Lua test on Ben Gurion's captured elements and spawn points: 2 973 m.

Not checked in game: the ATIS on the local server. The rule is tested on DCS's own captured data.
