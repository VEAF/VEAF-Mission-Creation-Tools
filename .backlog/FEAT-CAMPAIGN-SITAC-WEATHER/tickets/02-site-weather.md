# 02 — The website shows the mission weather and the airfield weather

Status: 🧑 waiting-human — VMCT #1471, VEAF/website-2026#273, VEAF/DCSServerBot#10, merged 2026-12-12; David checks against `/atis` in game

Repository: `VEAF/website-2026`, campaign map.

## What

1. A « Météo » panel on the SITAC, closed by default, opened by a button like the other panels: the server's weather from `WeatherInfoOut` (temperature, QNH in hPa and inHg, clouds, visibility, precipitation, fog and dust when on, wind). Wind at three levels if the bot gives them (extend `WeatherInfoOut`), else the ground wind.
2. In an airfield zone's popup: QNH, QFE, wind (direction / speed in knots) and temperature, from the zone's `weather`.
3. Units follow the site's settings (the ones the ruler uses), with hPa and inHg both shown for pressures.

## Done when

- Frontend tests on the panel and the popup (with and without `weather`).
- Checked on veaf.org: the panel's QNH equals the bot's status message; an airfield's popup equals `/atis` in game.
