# FEAT-CAMPAIGN-SITAC-RADAR-VECTORS — a radar picture of the aircraft in real time, for a GCI or an air traffic controller

Status: ⬜ ready

Origin: David, 2026-12-11: « on pourrait avoir optionnellement une trace (comme un radar, une icône et une ligne qui indique la direction et la vitesse) pour les appareils en l'air ? », then « c'est pour le mode temps réel, pour un utilisateur qui ferait GCI ou contrôleur aérien ».

## What exists

- The live feed of [FEAT-CAMPAIGN-SITAC-REALTIME](../FEAT-CAMPAIGN-SITAC-REALTIME/PRD.md) sends every second each player's aircraft with position, altitude, heading (degrees true) and speed (m/s).
- [FEAT-CAMPAIGN-SITAC-ENEMY-AIRCRAFT](../FEAT-CAMPAIGN-SITAC-ENEMY-AIRCRAFT/PRD.md) adds the enemy AI aircraft to that feed, at the same rate, with the same fields.
- So the data is there: this lot is drawing only, on the website.

## Decisions (David, 2026-12-11)

- **Real time only.** The picture exists while the « Temps réel » switch is on; the 60 s state file view stays as it is. No change in VMCT or the bot.
- **A « Radar » switch** in the map toolbar, shown only while real time is on, off by default. Off, the aircraft look as today.
- **Radar on**, for every aircraft of the live feed:
  - its icon pointed along its heading;
  - a speed vector: a line ahead of it to where it will be in 1 min at its speed and heading (a selector: 30 s, 1 min, 2 min);
  - a trail: its last positions as fading dots, kept by the site from the feed (the last 60 s);
  - a short data block beside it, as on a controller's scope: callsign or type, altitude in hundreds of feet, ground speed in knots.

## Scope

| # | Ticket | Repository |
|---|---|---|
| 01 | [The « Radar » switch: heading, speed vector, trail, data block](tickets/01-site-radar-layer.md) | `VEAF/website-2026` |

Starts after FEAT-CAMPAIGN-SITAC-REALTIME is checked in game. Works for the players' aircraft at once, and for the enemy AI aircraft once FEAT-CAMPAIGN-SITAC-ENEMY-AIRCRAFT is delivered.

## Out of scope

- Who may use real time: the game master, and the controller role (GCI and air traffic control) of [FEAT-CAMPAIGN-SITAC-CONTROLLER-ROLE](../FEAT-CAMPAIGN-SITAC-CONTROLLER-ROLE/PRD.md) (decided by David, 2026-12-11).
- The friendly AI aircraft (tankers, AWACS, friendly CAP) in the live feed.
- Bearing and range tools (BRAA from the bullseye or from an aircraft).
