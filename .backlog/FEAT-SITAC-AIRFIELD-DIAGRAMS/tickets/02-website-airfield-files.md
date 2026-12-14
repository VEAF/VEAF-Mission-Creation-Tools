# 02 — One airfield file per theatre for the website

Status: 🔄 in-progress

## What

1. A `veaf-build` command writes `airfields-<Theatre>.json`: for each airbase its name, id, lat/lon, elevation, runways (both ends as lat/lon, numbers, length, width), parking spots (lat/lon, type), frequencies, TACAN and ILS (frequency, course, runway).
2. Frequencies, TACAN and ILS come from where VMCT already reads them for the ATIS (FEAT-AIRFIELD-FREQS-IN-ATIS). Do not add a second source.
3. Positions converted to lat/lon with the same method the rest of VMCT uses, so the diagram falls on the SITAC's units.
4. Compact: rounded to the metre, no field the website does not draw.
5. Document how the website gets the files (copied into its repository by a script, regenerated when a capture changes).

## Done when

- The files exist for the VEAF theatres, a test checks their shape, and the command is in the developer doc.
