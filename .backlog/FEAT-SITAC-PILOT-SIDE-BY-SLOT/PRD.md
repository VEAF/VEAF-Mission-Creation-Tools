# FEAT-SITAC-PILOT-SIDE-BY-SLOT — a pilot sees the live map of the side he flies for

Status: ✅ done — shipped, not checked in game; closed 2026-12-30 (David: production is the test), what to look for is in [untested-in-production](../../docs/agents/untested-in-production.md)

Status before it closed: merged 2026-12-16 (VEAF/DCSServerBot#29, VEAF/website-2026#314), waiting for David's check in game

On a server's live map (FEAT-SITAC-LIVE-ANY-MISSION), every pilot gets the blue side's map, whatever the side he flies for.
A pilot in a red slot therefore reads blue's units, detections, notes, fuel and weapons, and reads his own side's notes on the F10 map only.
Found while writing the map's documentation (PR #1515), studied with website PR #313.

## Decision (David, 2026-12-16: « B »)

**The map follows the slot.** A pilot in a red slot gets the red map and no longer the blue one; the site imposes the side, the pilot does not choose it.
This replaces, for pilots, decision A-a of [FEAT-SITAC-LIVE-FEEDBACK](../FEAT-SITAC-LIVE-FEEDBACK/PRD.md) (« everybody else stays on blue »). Controllers and game masters keep their choice of side.

- **Turned down, A**: leave it as it is. Red keeps reading blue's picture.
- **Turned down, C**: lock the first side taken until the mission ends. A pilot who really changes side keeps the wrong map, and a second account gets round it.

**Accepted limit**: changing slot is enough to read the other side's map.

## What the side is read from

- The live table gives each player's name and side, without his UCID. A name can be copied: it must not decide what someone may read.
- The bot knows the UCID and the side of each connected player, and follows slot changes.
- The site links accounts to DCS players by UCID.
- So the bot gives the side by UCID, and the site's backend decides. Nothing changes in the mission scripts.

## Rules

1. A pilot linked to a player in a red slot of that server: red. In a blue slot: blue.
2. An account with no linked DCS player, or whose player is not connected to that server, or holds no slot: blue, as today.
3. The backend applies the side, on the live read and on the notes. The page never decides alone.
4. A slot change is followed within a few seconds, without reloading the page. Nothing of the former side stays on the map.
5. A campaign's map does not change: it follows the players' side of the campaign.
6. The bot's answer carries no UCID to the browser.

## Tickets

| # | Ticket | Repository |
|---|---|---|
| 01 | [The bot gives a connected player's side by UCID](tickets/01-bot.md) | `VEAF/DCSServerBot`, branch `veaf-3.0.5`, plugin `campaign` |
| 02 | [The website imposes the slot's side](tickets/02-site.md) | `VEAF/website-2026` |
| 03 | [Documentation, deployment and the in-game check](tickets/03-doc-deploy-check.md) | VMCT, then the control session and David |
