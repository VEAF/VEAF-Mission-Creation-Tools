# FEAT-CAMPAIGN-SITAC-REALTIME — a "Real-time" switch for the game master on the website map

Status: ✅ done — VMCT #1446, VEAF/DCSServerBot#7, VEAF/website-2026#258; checked in game by David (2026-12-12)

Origin: David, 2026-12-07: now that the map has a data gateway, the game master should be able to ask for a faster refresh.
A "Real-time" button, for the game master role only, refreshes the players' aircraft every second and the ground units every 2 to 3 seconds.

## Why a faster page refresh is not enough

The gateway is the DCSServerBot plugin (FEAT-CAMPAIGN-BOT-PLUGIN, FEAT-CAMPAIGN-SITAC-UNITS).
It reads the campaign state file, which DCS rewrites every `save_seconds` (60 s of mission time).
A page that asks the bot every second reads the same file sixty times: positions stay up to a minute old.
Real time needs a direct channel from the running mission to the bot, used only while a game master asks for it.

## Decisions

- **Game master only.** The switch shows only in the `full` view; a pilot or a visitor never sees it, and the bot refuses the live route to any other role.
- **Rates.** Players' aircraft every **1 s**; ground units every **3 s**, sent in batches so one tick never walks every unit (David asked for 2 to 3 s).
- **On demand, with a lease.** The mission sends nothing until a game master switches Real-time on. The site renews the request while the page is open and the switch is on (every 30 s, lease 60 s); when the lease runs out, the mission stops by itself. A page left open on a hidden tab, or closed without switching off, costs the server nothing after a minute.
- **Zones and the rest of the campaign stay on the state file**, refreshed every 60 s as today, **plus a push at each capture**, so a zone that changes hands shows at once. My recommendation, against the 10 s David first suggested: a zone changes only at a capture or a delivery, so a timed 10 s write would cost a write every 10 s for nothing new most of the time.
- **No measure first** (David, 2026-12-07). The batch size and the rates are settings with these defaults; usage will tell if they need to move.
- The live table carries only positions (and heading, altitude, speed for aircraft): the site merges it over the last state-file view, it does not replace it.

## Scope (three repositories)

| # | Ticket | Repository |
|---|---|---|
| 01 | [The mission sends live positions to the bot while a lease is open](tickets/01-mission-live-feed.md) | VMCT (this one) |
| 02 | [The bot plugin opens the lease, keeps the last table, serves it to the game master](tickets/02-bot-live-route.md) | `VEAF/DCSServerBot` |
| 03 | [The "Real-time" switch on the game master's map](tickets/03-site-realtime-switch.md) | `VEAF/website-2026` |

Order: 01, then 02, then 03; each one's contract is the previous one's output.

## Out of scope

- Any write or action from the site on the mission (FEAT-LIVE-GAME-MASTER).
- Real time for the advanced pilot or the visitor.
- Red aircraft for the advanced level (FEAT-CAMPAIGN-SITAC-UNITS keeps them out).
