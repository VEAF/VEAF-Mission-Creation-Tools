# FEAT-CAMPAIGN-SITAC-RADAR-VECTORS — a radar picture of the aircraft in real time, and the same information on the ground units

Status: ⬜ ready

Origin: David, 2026-12-11: « on pourrait avoir optionnellement une trace (comme un radar, une icône et une ligne qui indique la direction et la vitesse) pour les appareils en l'air ? », then « c'est pour le mode temps réel, pour un utilisateur qui ferait GCI ou contrôleur aérien ».

## What exists

- The live feed of [FEAT-CAMPAIGN-SITAC-REALTIME](../FEAT-CAMPAIGN-SITAC-REALTIME/PRD.md) sends every second each player's aircraft with position, altitude, heading (degrees true) and speed (m/s).
- [FEAT-CAMPAIGN-SITAC-ENEMY-AIRCRAFT](../FEAT-CAMPAIGN-SITAC-ENEMY-AIRCRAFT/PRD.md) adds the enemy AI aircraft to that feed, at the same rate, with the same fields.
- So the data is there: this lot is drawing only, on the website.

## Decisions (David, 2026-12-11)

- **Aircraft: real time only.** The radar picture exists while the « Temps réel » switch is on; the 60 s view of the aircraft stays as it is.
- **A « Radar » switch** in the map toolbar, shown only while real time is on, off by default. Off, the aircraft look as today.
- **Radar on**, for every aircraft of the live feed:
  - its icon pointed along its heading;
  - a speed vector: a line ahead of it to where it will be in 1 min at its speed and heading (a selector: 30 s, 1 min, 2 min);
  - a trail: its last positions as fading dots, kept by the site from the feed (the last 60 s);
  - a data block beside it, as on a controller's scope (ticket 02).
- **The data block is configurable** (David, 2026-12-11: « un cartouche configurable, globalement et pour chaque contact à part, avec les infos classiques : nom, vitesse, cap, altitude »):
  - fields: name (callsign, or the player's name), aircraft type, altitude, ground speed, heading; all on by default but the type;
  - **globally**, in the map's settings panel: which fields show, for every contact;
  - **per contact**, from its popup: follow the global choice, hide the block, or its own fields; kept in the browser by unit name, so a contact keeps its choice while it flies;
  - units follow the settings panel's existing ones (feet or metres, knots or km/h); the heading in degrees, three digits.
- **Ground units: the same information in their detail popup, no data block** (David, 2026-12-11: « et sur les unités sol (sans cartouche) les mêmes infos dans la fenêtre de détail »):
  - name, type, ground speed, heading, and the terrain elevation of [FEAT-CAMPAIGN-SITAC-ELEVATION](../FEAT-CAMPAIGN-SITAC-ELEVATION/PRD.md) as their altitude;
  - in the 60 s view and in real time alike, so VMCT must send heading and speed for ground units (today it sends neither), and the bot must let them through the views that see the unit.

## Scope

| # | Ticket | Repository |
|---|---|---|
| 01 | [The « Radar » switch: heading, speed vector, trail](tickets/01-site-radar-layer.md) | `VEAF/website-2026` |
| 02 | [The data block, configurable globally and per contact](tickets/02-site-data-block.md) | `VEAF/website-2026` |

| 03 | [Ground units carry heading and speed](tickets/03-ground-heading-speed.md) | VMCT (this one) |
| 04 | [The bot lets heading and speed through for ground units](tickets/04-bot-ground-keys.md) | `VEAF/DCSServerBot` |
| 05 | [The ground unit popup: name, type, speed, heading, elevation](tickets/05-site-ground-popup.md) | `VEAF/website-2026` |

Tickets 01 and 02 can go first, alone (website only). Tickets 03, 04, 05 in that order; 05 shares the website PR with 01 and 02 if they are not merged yet.

Starts after FEAT-CAMPAIGN-SITAC-REALTIME is checked in game. Works for the players' aircraft at once, and for the enemy AI aircraft once FEAT-CAMPAIGN-SITAC-ENEMY-AIRCRAFT is delivered.

## Out of scope

- Who may use real time: the game master, and the controller role (GCI and air traffic control) of [FEAT-CAMPAIGN-SITAC-CONTROLLER-ROLE](../FEAT-CAMPAIGN-SITAC-CONTROLLER-ROLE/PRD.md) (decided by David, 2026-12-11).
- The friendly AI aircraft (tankers, AWACS, friendly CAP) in the live feed.
- Bearing and range tools (BRAA from the bullseye or from an aircraft).
