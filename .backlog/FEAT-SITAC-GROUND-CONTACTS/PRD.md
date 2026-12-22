# FEAT-SITAC-GROUND-CONTACTS — ground targets seen by pilots, and remembered

Status: ⬜ ready

David, 2026-12-22, after a flight on Privé 2 (Syria Open Training), on 22 targets the SITAC held as undetected: « faut pas me dire qu'elles ne sont pas détectées avec autant de bleus (dont 2 hélicos TBA) sur zone ».

Planned for the week of 2026-12-28, after [FIX-SITAC-LIVE-ZONE-STATICS](../FIX-SITAC-LIVE-ZONE-STATICS/PRD.md): same script, same rebuild of the missions.

## What is known, read on 2026-12-22

- `detected` means « seen by the radar of an AI unit »: `veafLive.radarScan` asks `getDetectedTargets(RADAR, DLINK)` of the groups that hold a working radar flown by the AI. A human pilot does not count, DCS gives no access to what his radar sees; visual and optical detection are left out on purpose.
- The recording of that flight, in the area of the zone (local time): 22 targets out of 22 detected from 21:21:44, an AI MQ-9 nearby; at 21:24:10 the MQ-9 was no longer in the area and none was detected. None was again, with an AH-64D, an SA342M, two F-16 and an L-39 of the players around them until the last target died, about 22:10.
- The game master's view holds every unit throughout: only `detected` is at fault. A side's view, the pilots' and the controllers', loses the targets.
- A campaign reads the same `veafLive.radarScan` (`veafCampaign.radarDetectedNames`), with its own intelligence on top (`isDetected`), and its economy uses it.

## Decisions

| # | Question | Decision |
|---|---|---|
| D1 | Which contacts | Ground units, ships and the zone statics of FIX-SITAC-LIVE-ZONE-STATICS. Enemy aircraft keep the present rule, the AI's radars only |
| D2 | A nearby player | Counts: a target is seen when a friendly player's aircraft is close enough with no terrain between them. To start with, 8 km for a helicopter and 5 km for an aeroplane: estimates by the control session, no source, to settle in flight |
| D3 | The AI's eyes | Visual and optical detection by the AI count too: drones, JTAC, ground troops |
| D4 | Memory | A target seen stays on the side's map at its **last known position**, with the time. It leaves when destroyed, or after 15 minutes if nobody sees it again (estimate, to settle in flight) |
| D5 | Look | A contact fades as it ages: more and more transparent until it leaves (David, 2026-12-22, « si pas trop couteux ») |
| D6 | Campaigns | Unchanged: the new rule lives outside `radarScan`, and a campaign's intelligence and economy keep theirs. Extending it to them is another lot |

D1 to D4 and D6 were proposed by the control session on 2026-12-22; D5 is David's addition to them.

## Known approximation

A pilot is held to have seen a target close to him, even if he was looking elsewhere.

## Tickets

- [01](tickets/01-seen-and-remembered.md) — the mission: targets seen by the players and the AI, and remembered
- [02](tickets/02-bot-last-known-position.md) — the bot: each side gets its own last known position
- The website's part, the fading symbol, is [VEAF/website-2026#362](https://github.com/VEAF/website-2026/issues/362).
