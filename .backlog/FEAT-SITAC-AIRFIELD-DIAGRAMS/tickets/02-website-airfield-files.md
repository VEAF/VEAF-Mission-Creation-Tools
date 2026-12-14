# 02 — One airfield file per theatre for the website

Status: 🧑 waiting-human — code shipped (VMCT #1498); the files are regenerated once ticket 01's capture is done

## What

1. A `veaf-build` command writes `airfields-<Theatre>.json`: for each airbase its name, id, lat/lon, elevation, runways (both ends as lat/lon, numbers, length, width), parking spots (lat/lon, type), frequencies, TACAN and ILS (frequency, course, runway).
2. Frequencies, TACAN and ILS come from where VMCT already reads them for the ATIS (FEAT-AIRFIELD-FREQS-IN-ATIS). Do not add a second source.
3. Positions converted to lat/lon with the same method the rest of VMCT uses, so the diagram falls on the SITAC's units.
4. Compact: rounded to the metre, no field the website does not draw.
5. Document how the website gets the files (copied into its repository by a script, regenerated when a capture changes).

## Done when

- The files exist for the VEAF theatres, a test checks their shape, and the command is in the developer doc.

## Progress (2026-12-14)

`veaf-build airfield-diagrams --output <folder>` (`veaf_build/dcs_data/airfield_diagrams.py`) writes `airfields-<Theatre>.json` for the 14 theatres VMCT has the airfields of (1 to 211 kB, Germany CW the largest). Sources, none read twice: `airdrome-positions.yaml` (name, place, elevation), `airfield-frequencies.yaml` (the ATIS's table: bands and TACAN), the frequency captures (ILS), the slimmed parking table (stands, runway spawn points `Term_Type` 16 left out), the runway captures. Positions through `veaf_libs.coordinates`; ILS courses are true (the terrain's grid north is 5.8° off true north at Batumi).

Until the runways are captured, the files carry no `runways` key, and an ILS centreline starts at the foot of its glideslope on the localizer axis. Documented in `doc/developer/airfield-diagrams.md`, with how the website gets the files (committed in `frontend/public/airfields/`, regenerated into the website's copy after a capture).
