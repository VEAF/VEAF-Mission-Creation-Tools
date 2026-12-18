# 01 — The mission

Status: ⬜ ready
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
