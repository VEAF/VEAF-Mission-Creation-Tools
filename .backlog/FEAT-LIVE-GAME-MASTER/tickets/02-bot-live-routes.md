# 02 — Bot routes for any server

Status: ⏸ paused

Repository: `VEAF/DCSServerBot` (base `veaf-3.0.5`).

## What

Three routes keyed by the DCS server, not by a campaign, on the bot's REST API (`/serverapi/...`, behind Caddy on dcs.veaf.org like the campaign routes):

| Route | What it does |
|---|---|
| `POST /live/command` | a marker command at a point, for a coalition, handed to the mission's entry of ticket 01; answers the mission's answer |
| `GET /live/situation` | players and their slots, groups by coalition near a point, what the VEAF scripts know (combat zones, campaign zones); read from the mission, not from raw Lua sent by the caller |
| `POST /live/message` | a text to all, one coalition or one group, for a duration; with `voice`, the mission also speaks it (ticket 06) |

- **Each caller has its own key**, in the bot's config, with a fixed level (D6) and a name the journal prints. The website's key does not open these routes.
- No route takes Lua; texts are bounded (200 characters) as for the website.
- A server with no mission running answers « no mission », not an error.
- The Caddyfile of `VEAF-Servers` lets the new routes through, like the campaign ones.

## Done when

- Tests: a command sent and answered; a key unknown or too low refused before the mission; no mission; a text too long refused.
