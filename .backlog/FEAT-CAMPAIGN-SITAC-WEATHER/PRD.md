# FEAT-CAMPAIGN-SITAC-WEATHER — the SITAC shows the mission weather, and each airfield's weather in its zone

Status: 🧑 waiting-human — VMCT #1471, VEAF/website-2026#273, VEAF/DCSServerBot#10, merged 2026-12-12; waits for the bot update, the site deployment, the campaign mission rebuild, then David's check against `/atis` in game

Origin: David, 2026-12-10: « ça serait cool d'avoir la météo aussi ».

## What exists

- The website already receives each server's weather from the bot, for its servers page: `WeatherInfoOut` in `backend/app/schemas/dcs.py` (temperature, wind speed and direction, pressure, visibility, cloud base and density, precipitation, fog, dust). The SITAC does not use it.
- The bot's status message gives the wind at three levels (ground, 6 600 ft, 26 000 ft); the website schema keeps one wind only.
- VMCT computes the weather at a point for its ATIS (`veafWeather.lua`: QNH, QFE, temperature, dew point, wind with `veafWeather.getWind`).

## Decisions (David, 2026-12-10: options a + b)

- **a. A mission weather panel on the SITAC**, from what the website already receives from the bot: temperature, QNH, clouds (base, density), visibility, precipitation, fog and dust when on, and the wind at the levels the bot gives. If the bot's answer carries the three wind levels, the website schema takes them; else ground wind only, and say so in the PR.
- **b. Each airfield's weather in its zone's popup**: QNH, QFE, wind and temperature, computed by VMCT with the ATIS functions, at the airfield's reference point, and written in the `sitac` block with each write (every 60 s). Only airfield zones (those with an airbase): a FARP or a town zone gets none.
- Turned down for now: the weather at a markpoint (c) and a wind-arrow layer (d). The wind functions exist only in the mission environment, and the bot's config restricts running code there (`allow_dostring_in`).
- Visible to every level, visitor included: the weather is no secret.

Two repositories: this repository (the airfield weather in the block), the website (the panel and the popup). The bot passes the block as it is; check that its `public` view whitelist lets the new key through, and add it if not.

## Scope

| # | Ticket |
|---|---|
| 01 | [The `sitac` block carries each airfield's weather](tickets/01-airfield-weather.md) |
| 02 | [The website shows the mission weather and the airfield weather](tickets/02-site-weather.md) |
| 03 | [The runway in service and the clouds in an airfield's popup](tickets/03-runway-and-clouds.md) (David, 2026-12-12) |
| 04 | [The mission's clouds in the weather panel, and a popup that does not blink](tickets/04-mission-clouds-and-steady-popup.md) (David, 2026-12-12) |
| 05 | [One weather source, and a cloud base inside the preset's range](tickets/05-one-source-and-cloud-base.md) (David, 2026-12-12) |

## Out of scope

- Weather at an arbitrary point, wind layer.
- A forecast: DCS weather does not change unless a script changes it.
