# 01 — The `sitac` block carries each airfield's weather

Status: 🧑 waiting-human — VMCT #1471, VEAF/website-2026#273, VEAF/DCSServerBot#10, merged 2026-12-12; David checks against `/atis` in game

## What

1. For each campaign zone that holds an airbase, compute at its reference point: QNH (hPa and inHg), QFE (hPa), temperature (°C), wind at the surface (direction it blows from, true, and speed in m/s). Reuse the functions of `veafWeather` that the ATIS uses, so the SITAC and the ATIS never disagree. Expose a small function if the needed one is local.
2. Write it as `weather` in that zone's entry of the `sitac` block.
3. Cost: one computation per airfield per write. Measure it on Syria (the campaign with the most airfields) and write the figure in the PR.
4. Check the bot plugin's `public` view: if it filters zone keys by a whitelist, add `weather` to it (bot repository, same PR series).

## Done when

- Lua tests with mocked `atmosphere` calls: an airfield zone carries `weather`, a FARP or town zone does not; the values match what the ATIS function gives for the same point.
- Checked in DCS: the QNH and wind of an airfield on veaf.org equal the `/atis` answer in game for the same airfield.
