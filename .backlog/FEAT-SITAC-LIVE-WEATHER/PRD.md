# FEAT-SITAC-LIVE-WEATHER — the weather on a server's live map

Status: ✅ done — shipped, not checked in game; closed 2026-12-30 (David: production is the test), what to look for is in [untested-in-production](../../docs/agents/untested-in-production.md)

Reported by David on 2026-12-17, on the live map of Privé 1 (a one-off mission, no campaign): « par contre j'ai pas la météo ».

The map shows the weather for a campaign only (FEAT-CAMPAIGN-SITAC-WEATHER): the « Météo » panel, and each airfield's weather in its popup.
Both come from the campaign's `sitac` block, which a server's live map does not have:

1. **The mission.** `veafWeather.sitacMissionWeather` and `veafWeather.sitacWeather` exist and every mission loads them, but only `veafCampaign.lua` calls them. `veafLive.lua` sends no weather.
2. **The bot.** The live feed has no weather table.
3. **The site.** `LIVE_ONLY_PANELS` (`campaignPanels.ts`) leaves the « Météo » panel out, and an airfield's popup reads its weather from the campaign's zone.

## Decisions

Proposed by the control session; each one holds unless David says otherwise.

| # | Question | Decision |
|---|---|---|
| D1 | Which figures | Those of the campaign's map, from the same two functions: the map and `/atis` never disagree. The bot's own server weather is not used: it ignores a DCS cloud preset |
| D2 | Who sees it | Everyone who sees the live map, for every airfield whatever its side, as on a campaign's map. The airfields' sides stay cut as they are today, so the weather travels apart from them |
| D3 | When it is sent | Once, when the lease opens or is renewed by a bot that restarted, with the airfields. Never re-read during the mission: our missions use DCS's static weather, which does not change (David, 2026-12-18). Not for DCS's dynamic weather, which this lot does not follow: written down as a known limitation (ticket 01) |
| D4 | A campaign's map | Unchanged: its weather stays in the `sitac` block |
| D5 | Older missions | The panel says « La mission ne donne pas encore sa météo. » and an airfield's popup shows no weather: no error |

## Tickets

| # | Ticket | Repository |
|---|---|---|
| 01 | [The mission](tickets/01-mission.md) | VMCT (this one) |
| 02 | [The bot](tickets/02-bot.md) | `VEAF/DCSServerBot` |
| 03 | [The site and the documentation](tickets/03-site-doc.md) | `VEAF/website-2026`, VMCT |

The three parts deploy in any order.
A mission shows its weather once it is rebuilt with these scripts: best merged before the 6.44.0 release, so that the release carries it.
