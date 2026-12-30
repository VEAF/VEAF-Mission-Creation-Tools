# FEAT-SITAC-LIVE-ANY-MISSION — the SITAC's real time in every VMCT mission, not only the campaign

Status: ✅ done — shipped, not checked in game; closed 2026-12-30 (David: production is the test), what to look for is in [untested-in-production](../../docs/agents/untested-in-production.md)

David, 2026-12-14: « qu'est-ce qu'on doit faire pour avoir les fonctionnalités de la SITAC (contrôle, suivi, infos, actions) dans des missions VMCT "classiques" (hors campagne) ? », then « pour les missions VMCT classiques, seul le temps réel est intéressant ; on peut donc laisser de côté le bloc "sitac" du fichier de sauvegarde ».

## What and why

A controller, a game master or a pilot on the ground wants the live map on any VEAF server: the radar, the contact cards, the transponder, BRAA, the radio, the actions.
Today they exist only for a campaign, because the live feed lives in `veafCampaign.lua` and the bot keys it by campaign.

## Decisions

1. **Real time only** (David, 2026-12-14): no `sitac` block, no state file, no save history, no zones, front or economy outside a campaign.
2. **One feed for everybody**: the campaign uses the same module; no second copy of the feed.
3. **The lease stays the switch**: a mission nobody watches does no work for the map.
4. **Access** as in FEAT-CAMPAIGN-SITAC-ACCESS, per server.

## Tickets

| # | Ticket | Repository |
|---|---|---|
| 01 | [Measure the live feed's cost on a full server](tickets/01-measure-cost.md) | VMCT (measurement only, no code shipped) |
| 02 | [A live-feed module every VMCT mission loads](tickets/02-vmct-live-module.md) | VMCT |
| 03 | [The bot serves the live feed per server](tickets/03-bot-live-per-server.md) | `VEAF/DCSServerBot`, branch `veaf-3.0.5`, plugin `campaign` (`live.py`, `listener.py`, `commands.py`, the routes) |
| 04 | [A live map per server on the website](tickets/04-site-live-map.md) | `VEAF/website-2026` |
| 05 | [Website actions outside a campaign](tickets/05-actions-outside-campaign.md) | VMCT, the bot |
| 06 | [Docs and the in-game check](tickets/06-docs-and-check.md) | VMCT (`doc/`, FR and EN), the website's help if it has one |

Order: 01 first (it sizes the rest), then 02, 03, 04 and 05, then 06.
