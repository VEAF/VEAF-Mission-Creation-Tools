# FEAT-SITAC-LIVE-GAPS — what the map still misses: a convoy's wrecks, the bullseye and the weapons outside a campaign

Status: ✅ done — shipped, not checked in game; closed 2026-12-30 (David: production is the test), what to look for is in [untested-in-production](../../docs/agents/untested-in-production.md)

Asked by David on 2026-12-17: « les épaves + bullseye et armes hors campagne ».

1. **A detected convoy's wrecks.** A vehicle of an enemy convoy that a pilot's low pass detected (FEAT-CAMPAIGN-CONVOY-OVERFLIGHT) vanishes from the pilots' map when an AI destroys it: `veafCampaign.sitacLosses` only counts a convoy's loss as detected when a player destroyed it.
2. **The bullseye on a server's live map.** Only a campaign sends it, in its `sitac` block (`veafCampaign.sitacBullseye`).
3. **The weapons in flight outside a campaign.** `veafLive` sends an empty list when no campaign runs.

## Decisions

| # | Question | Decision |
|---|---|---|
| D1 | Which convoy wrecks a pilot sees | Those of a vehicle that was detected when it died, by a pass or by a radar. It is written down at the death: the wreck stays when the 10 minutes end (same rule as a garrison's: a wreck shows where the living unit would have shown) |
| D2 | Who sees which weapons outside a campaign | As in a campaign (David, 2026-12-16): the game master all of them, a pilot and a controller those of their side. On a server's map the side is the one the bot already uses for that reader |
| D3 | Whose bullseye | Each reader gets his side's; the game master gets both |
| D4 | Impacts outside a campaign | Not in this lot: they live in the `sitac` block, which a server's map does not have |
| D5 | Cost | Nothing is polled while nobody has the real time open. On a full Open Training the AI fires a lot: the number of followed weapons is capped, and the cost of a tick is measured |

## Tickets

| # | Ticket | Repository |
|---|---|---|
| 01 | [The mission](tickets/01-mission.md) | VMCT (this one) |
| 02 | [The bot](tickets/02-bot.md) | `VEAF/DCSServerBot` |
| 03 | [The site and the documentation](tickets/03-site-doc.md) | `VEAF/website-2026`, VMCT |

Starts after PERF-SITAC-MAP-RENDERING: both change how the site draws. The Open Trainings are rebuilt once it is merged.

Checked in DCS on 2026-12-17: R65 items 1, 2, 3 and 5 passed (ticket 01).
Deployed on 2026-12-17: the bot, the site, and the missions rebuilt from `380e24d42` (the Open Trainings and the Campagne).
Waiting for: item 4 of `DCS-SESSION-TODO.md` R65, what each reader sees on the website.
The three parts work in any order: a mission, a bot or a site that does not know the weapons or the bullseye leaves the map as it was.
