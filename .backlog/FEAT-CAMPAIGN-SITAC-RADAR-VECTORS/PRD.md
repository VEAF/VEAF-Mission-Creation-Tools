# FEAT-CAMPAIGN-SITAC-RADAR-VECTORS — a controller's scope on the real-time SITAC, LotATC's interface without its radar simulation, and the same information on the ground units

Status: ⬜ ready

Origin: David, 2026-12-11: « on pourrait avoir optionnellement une trace (comme un radar, une icône et une ligne qui indique la direction et la vitesse) pour les appareils en l'air ? », then « c'est pour le mode temps réel, pour un utilisateur qui ferait GCI ou contrôleur aérien ».

## What exists

- The live feed of [FEAT-CAMPAIGN-SITAC-REALTIME](../FEAT-CAMPAIGN-SITAC-REALTIME/PRD.md) sends every second each player's aircraft with position, altitude, heading (degrees true) and speed (m/s).
- [FEAT-CAMPAIGN-SITAC-ENEMY-AIRCRAFT](../FEAT-CAMPAIGN-SITAC-ENEMY-AIRCRAFT/PRD.md) adds the enemy AI aircraft to that feed, at the same rate, with the same fields.
- So the data for the picture is there: the scope is drawing on the website; threat circles, fuel and weapons, and the transponder need data the mission or the bot does not send yet (tickets 09 to 11).
- LotATC 4 runs on the Campagne server already (`dcs.log`: « LotAtc 4 DCS by DArt »). Its client manual (pages read on 2026-12-11 are labelled 3.0) is the model for the interface: <https://www.lotatc.com/documentation/manual/lotatc_client/first-step/>.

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

## LotATC as the model (David, 2026-12-11)

« Sans la partie compliquée (simu radar), c'est l'interface qui m'intéresse. » Then « oui ta reco » on the list below.

Taken, beyond tickets 01 and 02:
- **Scope finish** (in tickets 01 and 02): minute marks on the speed vector; trail length and interval set by the user; a short data block at rest and the full one on hover; a block dragged aside or hidden from its contact; blocks moved apart when they overlap.
- **BRAA and bullseye** (ticket 06): a line between two references (aircraft, airfield, bullseye) giving bearing, range, altitude and time to intercept, following both; the cursor's bearing and range from the side's bullseye in the footer (« B 037/42 NM »).
- **Filters** (ticket 07): altitude and speed bands, kind (aircraft, helicopter, ground, weapon); a filtered contact faded or hidden.
- **Track list and selection** (ticket 08): a sortable, searchable list of the contacts; a pinned contact sheet; follow a contact (the map keeps it centred); range rings around a contact.
- **Threat circles** (ticket 09): the reach of each air defence site, for the views that see the unit (an advanced pilot sees those of the enemy units he already sees, the game master all).
- **Fuel and weapons** (ticket 10): of the players' side aircraft, as data block fields, what LotATC calls datalink data: bingo fuel and Winchester seen at a glance.
- **Transponder and callsign** (ticket 11): the IFF codes a pilot sets in SRS, shown in his data block beside the callsign typed on the website ([VEAF/website-2026#269](https://github.com/VEAF/website-2026/issues/269)), so the controller ties a voice to a track.

Later, not in this lot: military symbols (APP-6) by classification; an airfield view with aircraft to scale and an approach window, with [FEAT-SITAC-AIRFIELD-DIAGRAMS](../FEAT-SITAC-AIRFIELD-DIAGRAMS/PRD.md).

Left out:
- **Radar coverage**: the real one is a line-of-sight computation over the terrain per radar and target altitude; a plain circle at nominal range would show as covered a low aircraft the relief hides.
- **Track numbers** for unidentified enemy contacts: we do not tell « detected » from « identified »; a detected aircraft comes with its type.

## Scope

| # | Ticket | Repository |
|---|---|---|
| 01 | [The « Radar » switch: heading, speed vector, trail](tickets/01-site-radar-layer.md) | `VEAF/website-2026` |
| 02 | [The data block, configurable globally and per contact](tickets/02-site-data-block.md) | `VEAF/website-2026` |
| 03 | [Ground units carry heading and speed](tickets/03-ground-heading-speed.md) | VMCT (this one) |
| 04 | [The bot lets heading and speed through for ground units](tickets/04-bot-ground-keys.md) | `VEAF/DCSServerBot` |
| 05 | [The ground unit popup: name, type, speed, heading, elevation](tickets/05-site-ground-popup.md) | `VEAF/website-2026` |
| 06 | [BRAA and the bullseye readout](tickets/06-site-braa-bullseye.md) | `VEAF/website-2026` |
| 07 | [Filters](tickets/07-site-filters.md) | `VEAF/website-2026` |
| 08 | [Track list and selection](tickets/08-site-track-list.md) | `VEAF/website-2026` |
| 09 | [Threat circles](tickets/09-threat-circles.md) | VMCT, `VEAF/DCSServerBot`, `VEAF/website-2026` |
| 10 | [Fuel and weapons of the players' side aircraft](tickets/10-fuel-weapons.md) | VMCT, `VEAF/DCSServerBot`, `VEAF/website-2026` |
| 11 | [Transponder from SRS, beside the typed callsign](tickets/11-transponder.md) | `VEAF/DCSServerBot`, `VEAF/website-2026` |

Order: the website-only tickets (01, 02, 06, 07, 08) first, in one website PR. Then the tickets that need data (03 to 05, 09, 10, 11): one VMCT PR for what the mission sends (03, 09, 10), then the bot, then the website.
Ticket 11 starts by checking that the SRS server publishes the IFF codes and that the bot can read them; if not, it stops there and says so.

Starts after FEAT-CAMPAIGN-SITAC-REALTIME is checked in game. Works for the players' aircraft at once, and for the enemy AI aircraft once FEAT-CAMPAIGN-SITAC-ENEMY-AIRCRAFT is delivered.

## Out of scope

- Who may use real time: the game master, and the controller role (GCI and air traffic control) of [FEAT-CAMPAIGN-SITAC-CONTROLLER-ROLE](../FEAT-CAMPAIGN-SITAC-CONTROLLER-ROLE/PRD.md) (decided by David, 2026-12-11).
- The friendly AI aircraft (tankers, AWACS, friendly CAP) in the live feed.
- Radar coverage and track numbers (see above).
