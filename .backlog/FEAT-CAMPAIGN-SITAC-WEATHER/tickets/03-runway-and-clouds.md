# 03 — The runway in service and the clouds in an airfield's popup

Status: ✅ done — VMCT #1472, VEAF/DCSServerBot#11, VEAF/website-2026#278, checked by David 2026-12-12
Type: feature
Repositories: VMCT (this one), `VEAF/DCSServerBot` (campaign plugin), `VEAF/website-2026`

Origin: David, 2026-12-12, testing ticket 02 on Abu al-Duhur: « on n'a pas la piste en service, c'est dommage », then « ni les nuages d'ailleurs ».

## Why from the ATIS

The VMCT ATIS already gives both: the runway in service from `veafAirbase:getRunwayInService` (`veafAirbases.lua`, the runway end with the most headwind), the clouds from the DCS cloud preset (`_dcsPresetDensity` in `veafWeather.lua`: FEW, SCT, BKN, OVC) and the cloud base.
The bot's `clouds_base` and `clouds_density` are no substitute: with a preset the density is 0, so the coverage is lost.
The popup must say what `/atis` says in game, word for word: **reuse the ATIS functions as they are**, never a second computation.

## What

1. **VMCT**: `veafWeather.sitacWeather` (or `sitacAirfieldWeather` in `veafCampaign.lua`) adds to an airfield's weather:
   - `runway`: the runway in service as the ATIS announces it (its number string), from the same wind the ATIS uses; absent when the ATIS gives none;
   - `clouds`: the coverage and the base as the ATIS gives them (base in feet, and the reference the ATIS uses, MSL or AGL, written in the code comment); absent with no clouds.
   Check what the ATIS says with **calm wind** (Abu al-Duhur on 2026-12-12) and make the popup say the same.
   Lua tests (TDD): the values equal the ATIS functions' output on the same mocked weather, calm wind included.
2. **Bot**: add the new keys to `PUBLIC_WEATHER_KEYS` (`plugins/campaign/reader.py`, VEAF/DCSServerBot#10) with a test, PR against `veaf-3.0.5`. The bot restart is David's call.
3. **Website**: two lines in the zone popup, « Piste en service : 27 » and « Nuages : BKN 3000 ft » (wording as the ATIS reads; feet whatever the unit setting, as aviation does, unless the popup's other heights follow the setting), absent when the key is absent. Frontend tests.

## Done when

Three PRs, linked to each other; checked in game with ticket 01: the popup's runway and clouds equal `/atis` for the same airfield.
