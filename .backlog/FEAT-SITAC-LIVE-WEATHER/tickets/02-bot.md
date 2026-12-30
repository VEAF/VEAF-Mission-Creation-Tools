# 02 — The bot

Status: ✅ done — shipped, not checked in game; closed 2026-12-30 (David: production is the test), what to look for is in [untested-in-production](../../../docs/agents/untested-in-production.md)
Type: feature

Plugin `campaign` of `VEAF/DCSServerBot`:

- `listener.py` and `live.py` take `campaignLiveWeather` and keep it with the feed, for as long as the lease runs;
- the live answer gets `weather` and `airfields_weather`, both `null` until the mission sends them;
- both leave in every view and for both sides (PRD, D2), through the key lists of the campaign's weather in `reader.py` (`PUBLIC_MISSION_WEATHER_KEYS`, `PUBLIC_WEATHER_KEYS`, `PUBLIC_CLOUDS_KEYS`): a key added later by the mission stays home;
- the plugin's `README.md` describes the message and the two fields.

No new route, so nothing to add to Caddy.

Done when: tests cover the two views and the two sides, an enemy airfield's weather kept while its side stays cut, an unknown key dropped, and a mission that sends no weather.

## Done (2026-12-18)

VEAF/DCSServerBot#34. The feed keeps the weather until the mission loads again, not only while the lease runs: the mission sends it once (D3), and the live answer serves it only while a lease runs.
The lease carries the flag the mission needs (ticket 01): `campaignRealtimeLease` gets `weather`, true while the feed has none, and `lua/commands.lua` runs `veafLive.lease(seconds, weather)`.
`HOOK_VERSION` stays 1: raising it would refuse the website's actions on every server whose DCS was not restarted, for a change to the lease alone. With the old hook, a bot restarted during a lease gets the weather at the next mission load only.
