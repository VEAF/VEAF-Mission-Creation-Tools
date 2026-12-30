# FEAT-CAMPAIGN-SITAC-ACCESS — the SITAC and the radio give, server by server, what the mission gives in DCS

Status: ✅ done — shipped, not checked in game; closed 2026-12-30 (David: production is the test), what to look for is in [untested-in-production](../../docs/agents/untested-in-production.md)

Origin: David, 2026-12-14: « pour les permissions / rôles, on a oublié un aspect : ça dépend du serveur ».
The aim is that people can do on the website (SITAC, radio) what they can do in the mission in DCS, no more and no less.

## The rule (David, 2026-12-14)

- **On a private server** (Oronte, the Campagne server), only VEAF members and cadets can join.
  The base level, « pilote », is therefore cadets and members: it sees what the F10 map shows in DCS and does what a pilot does there (the shop).
  The same goes for the radio.
- **On a public server**, the base level is open to everyone.
  The same goes for the radio.
- **The actions are split as in the mission**, not kept for the game master:
  - a pilot does every shop action open to him;
  - an advanced pilot does more, as the in-game levels allow;
  - a game master does everything.

## What exists (read on 2026-12-14)

- **In DCS**, a pilot's level comes from `veaf-pilots.txt`, read by the VEAF hook at mission start.
  Since 2026-12-05 the file is written by the bot's `veafpilots` plugin (fork, `plugins/veafpilots`) from the Discord roles of pilots with a verified Discord ↔ UCID link: `config/plugins/veafpilots.yaml` (`DEFAULT.roles`) gives DCS Super Admin 99, DCS Admin 50, Membre VEAF 10; Cadet VEAF gives no level; exceptions in the same file win (VEAF-Servers `docs/ORGANISATION.md`, « Les niveaux de pouvoir en jeu »).
  `veafSecurity` levels: 1 `KNOWN_PILOT`, 10 `SENIOR_PILOT`, 90 `ADMIN`; an unknown pilot is -1.
  The shop's purchases are open: no level is checked (FIX-CAMPAIGN-ASSAULT-ORDER-OPEN, `veafCampaign.lua`).
- **On the website** (`backend/app/services/campaign_view.py`), fixed roles decide everything, whatever the server:
  - `view_for`: game master `full`; advanced pilot (`ROLE_CAMPAIGN_ADVANCED`) or controller `advanced`; anyone else `public`.
  - `live_view_for`: game master `full`, controller `advanced`, nobody else.
  - `action_role`: game master, controller, advanced pilot; the bot (`plugins/campaign/actions.py`, `ROLE_LEVELS`) maps them to 90, 1, 1.
- **The mission** (`veafCampaignEconomy.websiteAction`) refuses any website action below level 1, open shop items included.
- **Real time costs one bot read per viewer**: each browser asks the website every second, and the website asks the bot each time (`services/dcsbot.py`, `get_campaign_live`, no cache). The mission writes its live table once, whatever the number of viewers.
- **The radio** is gated by two roles set by hand, `ROLE_RADIO` (speak) and `ROLE_RADIO_LISTEN` (listen), whatever the server.

## Decisions (David, 2026-12-14, answers to the recommendations)

1. **A campaign is private when its DCS server has a password.** No setting: to make a server private, one sets a password and that is it. The bot already knows whether a server has one; it says so with the campaign.
2. **Who has the base level, « pilote »**: on a private campaign, cadets and members (their website status); on a public campaign, every logged-in account.
   An anonymous visitor keeps the `public` view and acts on nothing; the page tells him that to take part in the campaign he must sign up (with the link).
3. **The level above the base comes from the Discord roles, by the same table as in game** (`veafpilots.yaml`, `DEFAULT.roles` and its exceptions): one source for DCS and the website, nothing to keep twice.
   The website knows the user's Discord id (Discord login, role sync); the bot computes the level from it.
   The website's game master role still acts at the admin's level (90).
   The `ROLE_CAMPAIGN_ADVANCED` role stops deciding anything: the Discord roles do. The controller role stays, for its scope tools (radar, BRAA, contact card).
4. **The base pilot has real time**, as the F10 map is real time in game.
   It must not cost one bot read per viewer: the website asks the bot once per campaign and view and serves every browser from that answer. The cost is « someone is watching », not « how many are watching ».
5. **The radio follows the same rule**: on a private server cadets and members listen and speak, on a public server every logged-in account. The roles set by hand stay, on top, for guests.
6. The lots shipped before (FEAT-CAMPAIGN-SITAC-ELEVATION, FEAT-CAMPAIGN-SITAC-CONTROLLER part C) are merged first: they do not touch how roles are computed.

## Scope

| # | Ticket | Repository |
|---|---|---|
| 01 | [The bot says whether a campaign is private, and computes a Discord id's level](tickets/01-bot-private-and-level.md) | `VEAF/DCSServerBot` |
| 02 | [The mission takes an open website action at the base level](tickets/02-mission-open-actions.md) | VMCT (this one) |
| 03 | [The website gives the view, real time and actions by server](tickets/03-site-access-by-server.md) | `VEAF/website-2026` |
| 04 | [Real time: one bot read per campaign and view, whatever the viewers](tickets/04-site-live-fan-out.md) | `VEAF/website-2026` |
| 05 | [The radio follows the server's rule](tickets/05-radio-by-server.md) | `VEAF/website-2026`, `VEAF/VEAF-SRS-Gateway` if needed |
| 06 | [Documentation and the in-game check](tickets/06-docs-check.md) | VMCT, `VEAF/website-2026` |

Order: 01 and 02 first (the data and the mission's gate), then 03 and 04, then 05, then 06. One PR per repository.

## Out of scope

- Changing the in-game levels or `veafpilots.yaml`: the website reads them, it does not decide them.
- A public campaign: none exists today (Oronte is private). The rule is built and tested for both, and checked live on Oronte only.

## In-game check (Oronte, private), after the deploy

Shipped 2026-12-14: bot VEAF/DCSServerBot#25, website VEAF/website-2026#296, VMCT #1499. What waits for a human is this check, each step with its game-time deadline; past a deadline, stop and look for the cause in the code.

1. t+2 min: a cadet account sees the `advanced` view in real time and buys a shop item from the map; the purchase is announced in game with their name.
2. t+4 min: the same cadet is refused a `SENIOR_PILOT` marker command from the map (`_pause` or `-drawSquare`), with the reason `level`.
3. t+6 min: a member (Membre VEAF, level 10) runs that command from the map.
4. t+8 min: a logged-in account that is neither cadet nor member sees the `public` view and the « Rejoignez la VEAF » banner, and acts on nothing.
5. Ten browsers on real time: the bot's log shows one live read a second, not ten.
