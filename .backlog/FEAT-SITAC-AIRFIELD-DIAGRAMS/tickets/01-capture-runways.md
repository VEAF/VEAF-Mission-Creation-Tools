# 01 — The map capture dumps the runways

Status: ⏸ paused — ten theatres captured 2026-12-14; MarianasWWII, Iraq, Kola and Nevada left, at the next DCS session

## What

1. The map capture kit also reads, for each airbase, `Airbase:getRunways()`: name, course, length, width, position. Write them in `veaf_build/dcs_data/airbase_dumps/<Theatre>.json` beside the airbase, or in a `runways/` dump as `parking/` is.
2. Measure first, on one map, what `getRunways` returns: field names, units (course in radians or degrees, true or magnetic), whether the position is the runway centre. Write it in the ticket.
3. Check whether DCS exposes a taxiway network to scripts. Write the answer; do not build anything on it here.
4. Re-capture the theatres VEAF flies first (Syria, Caucasus, Persian Gulf, Marianas, Sinai, Germany CW, Normandy, The Channel, Falklands); the others when someone has the map.

## Done when

- The dumps carry the runways for the VEAF theatres, and a test checks the shape of the file.
- One runway checked by hand against the F10 map: its ends fall on the runway thresholds.

## Progress (2026-12-14)

Done in VMCT `feature/FEAT-SITAC-AIRFIELD-DIAGRAMS`:

- `RUNWAY_CAPTURE_LUA` (`veaf_libs/dcs_bridge_capture.py`) dumps every element of `Airbase:getRunways()` with every key the runtime returns, the element's `index`, and the perimeter `Disposition.getRunwayPerimetr` computes for it (in a `pcall`: undocumented). Checked against mocks on DCS's own `luae.exe`.
- Written as `veaf_build/dcs_data/airbase_dumps/runways/<Theatre>.json` by `veaf-tools dcs capture-map --runways` (the kit) and by the guided `veaf-build update-dcs-data --airfield-freqs --capture`, which now treats a map as done only when it has both its frequencies and its runways.
- The ILS: same source as the TACAN, the install's `Beacons.lua` (localizer: frequency, callsign, position, `direction`; glideslope: position). Folded into `airfield_freq_dumps/`; `--airfield-freqs --dcs-path` without `--capture` reads TACAN and ILS again with no DCS running. Done for the eight captured maps: Caucasus 10 airfields with an ILS, Falklands 6, GermanyCW 32, Marianas 3, Normandy 0, Persian Gulf 10, Sinai 25, Syria 26. The ATIS tables are unchanged.

### What `getRunways` returns (step 2)

**Measured on 2026-12-14: see « What `getRunways` returns (step 2, measured) » below.** Before the capture, no offline source existed: the terrain configuration is `terrain.cfg.lua.pak.crypt`, encrypted. What is known before the capture:

- `veafAirbases.lua` reads `Name` (the runway number as a string), `course` in radians with the heading being `-course` (`math.deg(-dcsRunway.course)`), and it works in game for the ATIS's runway in service.
- The shipped API schema (`dcs-world-api.lua`) declares `course`, `name`, `position` (Vec3), `width`, `length`, and notes that at a field with several runways element k carries its own position and course but the length, width and name of runway ceil(k / 2). The capture keeps the index and the perimeter to check that note.
- Whether `position` is the runway's centre is to confirm on the first capture: the generator assumes it, and the ILS gives a check (the localizer must fall on a runway's axis, past its end).

### Taxiways (step 3)

**DCS exposes no taxiway network to scripts.** Measured 2026-12-14: the shipped API schema (`dcs-world-api.lua`) has no function or field mentioning a taxiway, and neither do DCS's own `Scripts/` and `MissionEditor/modules/` Lua sources. The install keeps them in `Mods/terrains/<Map>/AirfieldsTaxiways/<Airfield>.rn4` / `.rn5`, a binary road network (`landscape4::lRoadNetwork`); reading it would be a reverse-engineering ticket of its own. Nothing built on it here.

### Left for David (step 4 and the hand check)

One guided capture on DAVID-BUREAU, every installed map in a row: the command writes one empty mission per map, David loads it and takes the spectator slot, the command sees it and moves to the next. Then one runway checked on the F10 map.

## Capture (2026-12-14)

David ran `veaf-build update-dcs-data --airfield-freqs --capture` on DAVID-BUREAU: ten theatres, committed on `feature/airfield-runway-captures`.

| theatre | fields with runways | runway elements | runways drawn |
|---|---|---|---|
| Afghanistan | 26 | 27 | 27 |
| Caucasus | 21 | 21 | 21 |
| Falklands | 27 | 33 | 33 |
| GermanyCW | 139 | 152 | 152 |
| MarianaIslands | 7 | 9 | 9 |
| Normandy | 90 | 131 | 131 |
| PersianGulf | 30 | 37 | 36 |
| SinaiMap | 55 | 104 | 104 |
| Syria | 80 | 105 | 105 |
| TheChannel | 12 | 22 | 22 |

The fields without runways are heliports and FARPs (Syria's `HS..`, GermanyCW's `H FRG ..`, Afghanistan's three FOBs, Marianas' North West Field).

### What `getRunways` returns (step 2, measured)

- Keys: `Name`, `course`, `length`, `width`, `position` (flattened `position.x/y/z`). No perimeter: `Disposition.getRunwayPerimetr` gave nothing in the mission environment.
- `course` in radians, the true grid heading being `-course`; `position` is the runway's centre. Checked against the runway spawn points (parking `Term_Type` 16), which stand at both ends of every runway: at the 308 single-runway fields of nine theatres they are the captured `length` apart, to the metre, on either side of `position`. The ILS agree: on single-runway fields, every localizer falls 100 to 1 130 m past the far end (median 424 m).
- At a field with several runways, element k carries the name and length of runway ceil(k / 2), end by end, and sometimes a position off its runway's centre (Abu Dhabi). The generator names runway k from element 2k - 1 and measures it between its spawn points; known limitation `getrunways-mixup`.

Checked by hand against published runway tables (Wikipedia, 2026-12-14):

| field | DCS, as drawn | published |
|---|---|---|
| Ben Gurion (Syria) | 12/30 2 588 m, 03/21 2 696 m, 08/26 2 973 m | 12/30 3 112 m, 03/21 2 772 m, 08/26 4 062 m |
| Ben-Gurion (Sinai) | 03/21 2 571 m, 08/26 2 897 m, 12/30 2 878 m | same as above |
| Ramat David (Syria) | 15/33 2 320 m, 11/29 2 296 m, 09/27 2 269 m | 09/27 2 606 m, 11/29 2 431 m, 15/33 2 406 m |
| Ramat David (Sinai) | 15/33 2 251 m, 09/27 2 096 m, 11/29 2 231 m | same as above |
| Frankfurt (GermanyCW) | 07/25 4 126 m, 07/25 3 800 m | 07L/25R and 07R/25L 4 000 m each; 18 West (1984) is not on the DCS map |
| Cologne (GermanyCW) | 14/32 3 650 m, 07/25 2 318 m, 14/32 1 668 m | 14L/32R 3 815 m, 06/24 2 459 m, 14R/32L 1 863 m |

Numbers right on every runway once fixed. DCS's lengths are not the published ones, mostly shorter: from 27 % under (Ben Gurion's 08/26) to 3 % over (Frankfurt). The diagrams carry no L/C/R suffix: DCS does not give one.

### Left

- **MarianasWWII**: the guided capture set it aside (« no blank mission can be made »). The blank mission exists (`MarianaIslandsWWII`); the install folder `MarianasWWII` was missing from the folder-to-theatre aliases. Fixed on the same branch; one more capture run on DAVID-BUREAU gets its frequencies and runways.
- **Iraq, Kola, Nevada**: not installed on DAVID-BUREAU (`C:\jeux\DCS World\Mods\terrains`). Captured when someone with the map runs the same command.
- One runway checked on the F10 map, and the layer checked on veaf.org (ticket 03).

## Who has the maps (2026-12-30)

David asked Tripack who owns the four missing maps (MarianasWWII, Iraq, Kola, Nevada), and waits for the answer.
