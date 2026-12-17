# 02 — The bot

Status: ⬜ ready
Type: feature

Plugin `campaign` of `VEAF/DCSServerBot`:

- `listener.py` and `live.py` take `campaignLiveWeather` and keep it with the feed, for as long as the lease runs;
- the live answer gets `weather` and `airfields_weather`, both `null` until the mission sends them;
- both leave in every view and for both sides (PRD, D2), through the key lists of the campaign's weather in `reader.py` (`PUBLIC_MISSION_WEATHER_KEYS`, `PUBLIC_WEATHER_KEYS`, `PUBLIC_CLOUDS_KEYS`): a key added later by the mission stays home;
- the plugin's `README.md` describes the message and the two fields.

No new route, so nothing to add to Caddy.

Done when: tests cover the two views and the two sides, an enemy airfield's weather kept while its side stays cut, an unknown key dropped, and a mission that sends no weather.
