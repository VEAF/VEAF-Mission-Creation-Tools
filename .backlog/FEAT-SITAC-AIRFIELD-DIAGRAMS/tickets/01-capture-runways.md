# 01 — The map capture dumps the runways

Status: 🧑 waiting-human — code shipped (VMCT #1498); waiting for David's capture of the runways in DCS, one map at a time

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

**Not measured yet: it needs DCS running, which this session does not drive.** No offline source exists: the terrain configuration is `terrain.cfg.lua.pak.crypt`, encrypted. What is known before the capture:

- `veafAirbases.lua` reads `Name` (the runway number as a string), `course` in radians with the heading being `-course` (`math.deg(-dcsRunway.course)`), and it works in game for the ATIS's runway in service.
- The shipped API schema (`dcs-world-api.lua`) declares `course`, `name`, `position` (Vec3), `width`, `length`, and notes that at a field with several runways element k carries its own position and course but the length, width and name of runway ceil(k / 2). The capture keeps the index and the perimeter to check that note.
- Whether `position` is the runway's centre is to confirm on the first capture: the generator assumes it, and the ILS gives a check (the localizer must fall on a runway's axis, past its end).

### Taxiways (step 3)

**DCS exposes no taxiway network to scripts.** Measured 2026-12-14: the shipped API schema (`dcs-world-api.lua`) has no function or field mentioning a taxiway, and neither do DCS's own `Scripts/` and `MissionEditor/modules/` Lua sources. The install keeps them in `Mods/terrains/<Map>/AirfieldsTaxiways/<Airfield>.rn4` / `.rn5`, a binary road network (`landscape4::lRoadNetwork`); reading it would be a reverse-engineering ticket of its own. Nothing built on it here.

### Left for David (step 4 and the hand check)

One guided capture on DAVID-BUREAU, every installed map in a row: the command writes one empty mission per map, David loads it and takes the spectator slot, the command sees it and moves to the next. Then one runway checked on the F10 map.
