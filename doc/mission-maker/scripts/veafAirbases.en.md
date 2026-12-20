# veafAirbases — Airbase Data and ATC

**Module ID:** `AIRBASES` | **File:** `veafAirbases.lua`

---

## Purpose

Provides airbase data (name, category, runways and their headings) and their ATC frequencies.
`getAtcFrequencies` returns the tower frequencies and TACAN DCS gives an airfield; `getMissionChannel` returns the channel the mission's radio plan (`presets.yaml`) assigns it.
This module does not configure DCS's ATC: it reads what DCS and the mission's radio plan say about it.
Feeds data to `veafNamedPoints` and the "WEATHER AND ATC" F10 radio menu of [veafWeather](veafWeather.en.md).

---

## Enable

```lua
veafAirbases.initialize()
```

---

## Usage

Airbase data (runways and headings) is read automatically from the DCS environment during `veafAirbases.initialize()`.
The lookup functions call `initialize()` themselves on first use, and so do `veafWeather`, `veafNamedPoints` and `veafTransportMission`: the explicit call only matters for a script that uses none of them.
You can then query an airbase for its runway in service based on wind:

```lua
veafAirbases.initialize()

local airbase = veafAirbases.getAirbaseByName("Senaki-Kolkhi")
if airbase then
  -- runway in service for a given true wind direction (degrees)
  local runway = airbase:getRunwayInServiceString(270)
  veaf.outTextForUnit(unitName, airbase:toString(), 20)
end
```

You can also get the nearest airbase to a unit with `veafAirbases.getNearestAirbase(dcsUnit)`.

---

## Notes

- Every airbase DCS returns is registered at initialization: airfields, FARPs and carrier ships; only airfields have runways and ATC frequencies
- A runway DCS lists but that is closed is never announced (today: Minakh, in Syria)
- The runway in service is computed from the wind direction (`getRunwayInService` / `getRunwayInServiceString`)
- Get an airbase by name (`getAirbaseByName`) or the nearest to a unit (`getNearestAirbase`)

---

## See Also

- [veafNamedPoints](veafNamedPoints.en.md) — uses airbase data for named points
- [veafCarrierOperations](veafCarrierOperations.en.md) — carrier-specific ATC
- [Lua API Reference](../../LUA_API_REFERENCE.en.md) — full `veafAirbases` API
