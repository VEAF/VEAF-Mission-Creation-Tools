# 06 — A true flight level on the contact cards

Status: ✅ done — shipped, not checked in game; closed 2026-12-30 (David: production is the test), what to look for is in [untested-in-production](../../../docs/agents/untested-in-production.md)
Type: feature
Repositories: VMCT, `VEAF/DCSServerBot`, `VEAF/website-2026`

The cards show a flight level (website #318) taken from the altitude above the sea, which is what DCS gives.
A flight level is what an altimeter set to 1013.25 hPa reads: the two part when the day is not standard, by about 300 feet for 10 hPa, and with the temperature as well.
David, 2026-12-16, on that warning: « faut faire le calcul ».

## What

1. **The mission computes it**, where the aircraft flies: `atmosphere.getTemperatureAndPressure(point)` gives the static pressure there, so pressure and temperature of the day both count. Pressure altitude in the standard atmosphere, in the troposphere: `44330.8 * (1 - (P / 101325) ^ 0.190263)` metres with P in pascals; above 11,000 m the formula of the isothermal layer.
2. Every aircraft of the live feed and of the save that carries `altitude` gets `pressure_altitude` (metres). Detected enemies included, in the views that already show their altitude and nowhere else. A failed or absurd reading leaves the field out and costs nothing to the rest of the record.
3. **The bot** lets the field through wherever it lets `altitude` through for an aircraft.
4. **The website** builds the flight level from `pressure_altitude`. A mission that does not send it keeps today's value, and the documentation says so. Everything else keeps the altitude above the sea: in metres, the setting of the units, the BRAA.

## Done when

Lua tests: standard day (both equal within 10 m), QNH 1003 and 1023, a hot and a cold day at 10,000 m, above 11,000 m, a missing or failing `atmosphere`. Bot and website tests.
In game, left to David, 10 minutes: level flight, altimeter on 1013 (29.92), the card shows the same flight level within 1.
