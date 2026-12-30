# FEAT-SITAC-GROUND-CONTACTS — one rule for the ground targets pilots detect, remembered and fading

Status: ✅ done

David, 2026-12-22, after a flight on Privé 2 (Syria Open Training), on 22 targets the SITAC held as undetected: « faut pas me dire qu'elles ne sont pas détectées avec autant de bleus (dont 2 hélicos TBA) sur zone ».
Then, on a rule made for the Open Trainings alone: « et pourquoi on ne prend pas les règles des campagnes pour les OT ? ».

Planned for the week of 2026-12-28, after [FIX-SITAC-LIVE-ZONE-STATICS](../FIX-SITAC-LIVE-ZONE-STATICS/PRD.md): same script, same rebuild of the missions.

## What is known, read on 2026-12-22

- Outside a campaign, `detected` means « seen by the radar of an AI unit » (`veafLive.radarScan`): a player nearby, a drone without a radar or a JTAC does not count, and nothing is remembered.
- The recording of that flight, in the area of the zone (local time): 22 targets out of 22 detected from 21:21:44, an AI MQ-9 nearby; at 21:24:10 the MQ-9 was no longer in the area and none was detected. None was again, with an AH-64D, an SA342M, two F-16 and an L-39 of the players around them until the last target died, about 22:10.
- A campaign already has the players' part (`veafCampaignEconomy.checkOverflights`, `reveal`, `detectConvoy`): a player in an enemy zone's circle below `intel.overflight_altitude` (1500 m above the ground), or a JTAC, detects the whole zone for `intel.seconds` (3600); a player within `intel.convoy_range` (3000 m) of a convoy's vehicle, below the same height, detects the whole convoy for `intel.convoy_seconds` (600).
- During that time a campaign shows the **true** position of the units, and they leave all at once at the end.

## Decisions (David, 2026-12-22, unless said otherwise)

| # | Question | Decision |
|---|---|---|
| D1 | The rule | The campaigns' rule, on the Open Trainings too: one piece of code, called by both. An active combat zone is treated as a campaign's zone, any other group as a convoy, detected whole |
| D2 | High aircraft | An aircraft with a targeting pod detects above 1500 m too, its height taken into account, on the Open Trainings **and in the campaigns** |
| D3 | Terrain | Not tested: a target behind a ridge may be detected. No heavy computation on the DCS server |
| D4 | A target no longer seen | Shown at its **last known position**, on the Open Trainings **and in the campaigns**, so that one sees whether a vehicle is still detected or not |
| D5 | Look | The symbol fades with the time left, until it leaves |
| D6 | AI radars, enemy aircraft | Unchanged: a radar detects a ground unit as long as it sees it, and enemy aircraft have no other rule |
| D7 | The game master | Always sees every unit at its true position, not faded |
| D8 | The range of a pod (David, 2026-12-30) | Within twice the aircraft's height above the ground, 15 km at most, after 60 s in range. An estimate, to tune once it is used |

A campaign keeps the rest of its intelligence: the « informed » level, the spy teams, the intel bought in the shop.

## The pod is not measured (David, 2026-12-30)

DCS may not say whether a player's aircraft carries a pod: `Unit:getAmmo` lists weapons only according to a forum thread, and nothing found confirms what `getSensors` or `hasSensors` answer for one. Where the pod points is not known to the scripts, as far as we know.
David accepted the rule D8 and flies no check for now: the mission takes the pod to be there on a list of aircraft types (`veafLive.POD_AIRCRAFT`).

## Tickets

- [01](tickets/01-measure-the-pod.md) — measure what DCS says of a player's pod
- [02](tickets/02-one-detection-rule.md) — the mission: one rule, and the last known positions
- [03](tickets/03-bot-last-known-position.md) — the bot: a side gets the last known position, never the true one
- The website's part, the fading symbol, is [VEAF/website-2026#362](https://github.com/VEAF/website-2026/issues/362).

## What was built (2026-12-30)

- `veafLive.watch` and `veafLive.sees` are the one rule: a low pass, a pod, a JTAC. The campaign's beat and the live feed's ground pass both call them.
- A JTAC is one CTLD follows, and detects within CTLD's own range (`JTAC_maxDistance`, 10 km). In a campaign, it used to be the drone bought for a zone, for that zone, once.
- A zone or a group seen again gets its whole time back. A campaign's zone used to run out its hour, then be detected anew.
- `veafLive.contactOn` keeps where a side last saw a unit. The mission sends it beside the true place (`contacts`), and the bot shows a side the one it may see (VEAF/DCSServerBot#45).
- Outside a campaign, the detection runs while the feed does, as everything the mission does for the map: a pass made while nobody watches and nothing records is not known.
- **Cost**, on the mocks with Lua 5.1, 460 ground units and 10 players with a pod in range of many: a detection pass adds 3.5 ms every 10 s to the ground passes, spread over ten batches, about 1 ms on the longest. The time DCS itself takes to answer is not in it.

## Closed without an in-game check

What to look at when production answers is in `docs/agents/untested-in-production.md`.

The demo mission has no step for it yet: `VEAF/VEAF-Demo-Mission-v6` was out of reach of the session. The step to add: open the server's live map as a blue pilot, fly low over an active combat zone that is not a training one, check that its targets show, leave, and check that a vehicle that drives stays where it was last seen.
