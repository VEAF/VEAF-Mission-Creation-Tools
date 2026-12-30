# 01 — The mission

Status: ✅ done — shipped, not checked in game; closed 2026-12-30 (David: production is the test), what to look for is in [untested-in-production](../../../docs/agents/untested-in-production.md)
Type: feature

`veafLive` sends a `campaignLiveWeather` message outside a campaign:

- `weather`: `veafWeather.sitacMissionWeather` at sea level;
- `airfields`: for each airfield of `veafLive.airfields()`, its `id` and `veafWeather.sitacWeather` at its point, with its `veafAirbase` for the runway in service.

It goes once, when a lease opens or is renewed by a bot that restarted (PRD, D3). It is never re-read during the mission: static weather does not change.
A mission with DCS's dynamic weather would show the weather of the lease's opening, and nothing follows its changes: add the entry to `known-limitations.yaml` (`kind: tool`) and regenerate `docs/agents/dcs-runtime-traps.md`. David, 2026-12-18: « le jour où on voudra essayer la météo dynamique et qu'on comprendra pas pourquoi ça ne s'affiche pas, on saura ».
`sitacAirfieldWeather` and `sitacMissionWeather` in `veafCampaign.lua` guard against a missing `veafWeather` and a failing call: keep the same guards, shared rather than copied.
An airfield that fails is logged and left out; the others still go.

Watch:

- **Cost.** A large theatre has many airfields, and an ATIS reading makes several DCS calls for each. Measure the whole message in DCS; above 2 ms, spread it over several ticks as the ground units are.
- **Size.** Measure the JSON on the theatre with the most airfields.

Done when: Lua tests cover the message with and without a campaign, with no `veafWeather`, with one failing airfield, the lease closed, and the message not sent again while the lease runs; the known limitation is written; the cost in DCS is written here.

## Done (2026-12-18)

- `veafLive.sitacMissionWeather()` and `veafLive.sitacAirfieldWeather(airbaseName)` hold the guards (no `veafWeather`, a failing call); the campaign's `sitac` block calls them too and keeps its own log lines.
- **How the mission knows a bot restarted** (not settled by the PRD): the bot says it. `veafLive.lease(seconds, weatherWanted)`: the bot passes `true` while it has no weather (its first lease after a mission load, and any lease after its own restart), `false` once it has it. A bot that passes nothing (an older hook, `lua/commands.lua` before HOOK_VERSION 2) gets the weather when a lease opens. Resending it at every renewal, as the airfields are, was turned down: the done criteria say "not sent again while the lease runs".
- The weather is read once per mission and kept (`veafLive.weatherMessage`): a bot that asks again gets the same table, nothing is read again. A reading the lease cut resumes at the next lease. `veafLive.reset()` forgets it.
- Spread over the ticks from the start, without waiting for the DCS measure: the mission's weather on the first tick, then `WEATHER_AIRFIELDS_PER_TICK = 5` airfields a tick, every 0.1 s while it runs. Seventy airfields take about 1.5 s.
- Message: `{ command = "campaignLiveWeather", time, weather, airfields = { { id, weather }, ... } }`.

**Cost, on the test mocks** (`measure/weather-measure.lua`, DCS's `luae.exe`, 2026-12-18): one airfield 0.14 ms of our Lua and 14 DCS calls (`atmosphere` and `land`); a tick of 5 airfields 0.7 ms plus 70 DCS calls; the message for 70 airfields about 15.5 KB of JSON. **The cost in DCS is not measured yet**: DCS-SESSION-TODO R68.
