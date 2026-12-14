# 01 — The map capture dumps the runways

Status: 🔄 in-progress

## What

1. The map capture kit also reads, for each airbase, `Airbase:getRunways()`: name, course, length, width, position. Write them in `veaf_build/dcs_data/airbase_dumps/<Theatre>.json` beside the airbase, or in a `runways/` dump as `parking/` is.
2. Measure first, on one map, what `getRunways` returns: field names, units (course in radians or degrees, true or magnetic), whether the position is the runway centre. Write it in the ticket.
3. Check whether DCS exposes a taxiway network to scripts. Write the answer; do not build anything on it here.
4. Re-capture the theatres VEAF flies first (Syria, Caucasus, Persian Gulf, Marianas, Sinai, Germany CW, Normandy, The Channel, Falklands); the others when someone has the map.

## Done when

- The dumps carry the runways for the VEAF theatres, and a test checks the shape of the file.
- One runway checked by hand against the F10 map: its ends fall on the runway thresholds.
