# FEAT-CAMPAIGN-SITAC-CONTROLLER — the controller (GCI and air traffic control) on the SITAC: the role, the scope, the contact card

Status: 🔄 in-progress — part A shipped and deployed 2026-12-14 (ticket 01 in #1476, 02 VEAF/DCSServerBot#20, 03 VEAF/website-2026#290), its in-game check by David pending; part B (tickets 04 to 13) shipped and deployed 2026-12-14; part C (tickets 15 to 21) in progress since 2026-12-14, ticket 15 done: SRS publishes the transponder; tickets 16 to 21 in #1497, VEAF/VEAF-SRS-Gateway#9, VEAF/DCSServerBot#24 and VEAF/website-2026#294

Origin: David, 2026-12-13: « regroupe les fonctionnalités pour contrôler et GCI en un lot et celles pour game master en un autre lot ». This lot merges FEAT-CAMPAIGN-SITAC-CONTROLLER-ROLE, FEAT-CAMPAIGN-SITAC-RADAR-VECTORS, FEAT-CAMPAIGN-SITAC-CONTROLLER-CARD; their tickets are renumbered in that order, and each former PRD is a part below, unchanged but for the numbers.

## Part A — a controller role (GCI and air traffic control): the advanced pilot's picture, in real time {#part-a}

Formerly FEAT-CAMPAIGN-SITAC-CONTROLLER-ROLE.
Origin: David, 2026-12-11, after [FEAT-CAMPAIGN-SITAC-CONTROLLER](../FEAT-CAMPAIGN-SITAC-CONTROLLER/PRD.md): a player who works as GCI or air traffic controller needs the real-time picture without being game master. « Oui, un rôle GCI », then one role for both trades, named « Contrôleur ».

### Why the game master role does not fit

Real time is the game master's only ([FEAT-CAMPAIGN-SITAC-REALTIME](../FEAT-CAMPAIGN-SITAC-REALTIME/PRD.md)), and the game master sees **everything**: every enemy unit, every enemy aircraft, detected or not.
A controller's picture is his side and what its radars detect: the `advanced` view, which [FEAT-CAMPAIGN-SITAC-ENEMY-AIRCRAFT](../FEAT-CAMPAIGN-SITAC-ENEMY-AIRCRAFT/PRD.md) fills with the enemy aircraft an AWACS or an EWR of the players' side detects.

### Why one role for GCI and air traffic control

A role decides what a user may see. A GCI and an air traffic controller need the same data: their side in real time, and the detected enemy aircraft any advanced pilot already sees.
What differs is the tools: airfield diagrams, ILS and QNH for the controller ([FEAT-SITAC-AIRFIELD-DIAGRAMS](../FEAT-SITAC-AIRFIELD-DIAGRAMS/PRD.md), [FEAT-CAMPAIGN-SITAC-WEATHER](../FEAT-CAMPAIGN-SITAC-WEATHER/PRD.md)), radar vectors for the GCI. Those are layers each user switches on, not rights.

### Decisions (David, 2026-12-11, with the recommendations)

- **A website role `controller`**, shown « Contrôleur » (GCI and air traffic control), given in the website's admin like the game master's (roles are the website's own, `User.roles`). It sees the `advanced` view, plus the « Temps réel » switch and the « Radar » switch.
- **The live table is filtered as the `advanced` view is**: the players' side units and aircraft, and the enemy aircraft with `detected = true`. An undetected enemy aircraft never reaches a controller, live or not. The filter is the bot's, as for the other views: the website never receives what the role must not see.
- **Same lease as the game master's**: a controller's page opens and renews it; the mission does not care who asked.
- The game master keeps the `full` live table.

### Scope (three repositories, in order)

| # | Ticket | Repository |
|---|---|---|
| 01 | [The live table says which enemy aircraft are detected](tickets/01-live-detected.md) | VMCT (this one) |
| 02 | [The bot serves a filtered live table to the controller role](tickets/02-bot-controller-live.md) | `VEAF/DCSServerBot` |
| 03 | [The website's `controller` role: advanced view, real time and radar](tickets/03-site-controller-role.md) | `VEAF/website-2026` |

Starts after FEAT-CAMPAIGN-SITAC-REALTIME is checked in game and FEAT-CAMPAIGN-SITAC-ENEMY-AIRCRAFT is delivered (ticket 01 may fold into its ticket 02 if that lot is not started yet).

### Out of scope

- A controller for the AI side.
- Talking to the pilots from the website (SRS stays the channel).
- BRAA or bullseye tools.

## Part B — a controller's scope on the real-time SITAC, LotATC's interface without its radar simulation, and the same information on the ground units {#part-b}

Formerly FEAT-CAMPAIGN-SITAC-RADAR-VECTORS.
Origin: David, 2026-12-11: « on pourrait avoir optionnellement une trace (comme un radar, une icône et une ligne qui indique la direction et la vitesse) pour les appareils en l'air ? », then « c'est pour le mode temps réel, pour un utilisateur qui ferait GCI ou contrôleur aérien ».

### What exists

- The live feed of [FEAT-CAMPAIGN-SITAC-REALTIME](../FEAT-CAMPAIGN-SITAC-REALTIME/PRD.md) sends every second each player's aircraft with position, altitude, heading (degrees true) and speed (m/s).
- [FEAT-CAMPAIGN-SITAC-ENEMY-AIRCRAFT](../FEAT-CAMPAIGN-SITAC-ENEMY-AIRCRAFT/PRD.md) adds the enemy AI aircraft to that feed, at the same rate, with the same fields.
- So the data for the picture is there: the scope is drawing on the website; threat circles, fuel and weapons, and the transponder need data the mission or the bot does not send yet (tickets 12 to 14).
- LotATC 4 runs on the Campagne server already (`dcs.log`: « LotAtc 4 DCS by DArt »). Its client manual (pages read on 2026-12-11 are labelled 3.0) is the model for the interface: <https://www.lotatc.com/documentation/manual/lotatc_client/first-step/>.

### Decisions (David, 2026-12-11)

- **Aircraft: real time only.** The radar picture exists while the « Temps réel » switch is on; the 60 s view of the aircraft stays as it is.
- **A « Radar » switch** in the map toolbar, shown only while real time is on, off by default. Off, the aircraft look as today.
- **Radar on**, for every aircraft of the live feed:
  - its icon pointed along its heading;
  - a speed vector: a line ahead of it to where it will be in 1 min at its speed and heading (a selector: 30 s, 1 min, 2 min);
  - a trail: its last positions as fading dots, kept by the site from the feed (the last 60 s);
  - a data block beside it, as on a controller's scope (ticket 05).
- **The data block is configurable** (David, 2026-12-11: « un cartouche configurable, globalement et pour chaque contact à part, avec les infos classiques : nom, vitesse, cap, altitude »):
  - fields: name (callsign, or the player's name), aircraft type, altitude, ground speed, heading; all on by default but the type;
  - **globally**, in the map's settings panel: which fields show, for every contact;
  - **per contact**, from its popup: follow the global choice, hide the block, or its own fields; kept in the browser by unit name, so a contact keeps its choice while it flies;
  - units follow the settings panel's existing ones (feet or metres, knots or km/h); the heading in degrees, three digits.
- **Ground units: the same information in their detail popup, no data block** (David, 2026-12-11: « et sur les unités sol (sans cartouche) les mêmes infos dans la fenêtre de détail »):
  - name, type, ground speed, heading, and the terrain elevation of [FEAT-CAMPAIGN-SITAC-ELEVATION](../FEAT-CAMPAIGN-SITAC-ELEVATION/PRD.md) as their altitude;
  - in the 60 s view and in real time alike, so VMCT must send heading and speed for ground units (today it sends neither), and the bot must let them through the views that see the unit.

### LotATC as the model (David, 2026-12-11)

« Sans la partie compliquée (simu radar), c'est l'interface qui m'intéresse. » Then « oui ta reco » on the list below.

Taken, beyond tickets 04 and 05:
- **Scope finish** (in tickets 04 and 05): minute marks on the speed vector; trail length and interval set by the user; a short data block at rest and the full one on hover; a block dragged aside or hidden from its contact; blocks moved apart when they overlap.
- **BRAA and bullseye** (ticket 09): a line between two references (aircraft, airfield, bullseye) giving bearing, range, altitude and time to intercept, following both; the cursor's bearing and range from the side's bullseye in the footer (« B 037/42 NM »).
- **Filters** (ticket 10): altitude and speed bands, kind (aircraft, helicopter, ground, weapon); a filtered contact faded or hidden.
- **Track list and selection** (ticket 11): a sortable, searchable list of the contacts; a pinned contact sheet; follow a contact (the map keeps it centred); range rings around a contact.
- **Threat circles** (ticket 12): the reach of each air defence site, for the views that see the unit (an advanced pilot sees those of the enemy units he already sees, the game master all).
- **Fuel and weapons** (ticket 13): of the players' side aircraft, as data block fields, what LotATC calls datalink data: bingo fuel and Winchester seen at a glance.
- **Transponder and callsign** (ticket 14): moved to [FEAT-CAMPAIGN-SITAC-CONTROLLER](../FEAT-CAMPAIGN-SITAC-CONTROLLER/PRD.md) on 2026-12-12, with the IDENT and the callsign of the controller's contact card; the data block shows them when that lot delivers them.

Later, not in this lot: military symbols (APP-6) by classification; an airfield view with aircraft to scale and an approach window, with [FEAT-SITAC-AIRFIELD-DIAGRAMS](../FEAT-SITAC-AIRFIELD-DIAGRAMS/PRD.md).

Left out:
- **Radar coverage**: the real one is a line-of-sight computation over the terrain per radar and target altitude; a plain circle at nominal range would show as covered a low aircraft the relief hides.
- **Track numbers** for unidentified enemy contacts: we do not tell « detected » from « identified »; a detected aircraft comes with its type.

### Scope

| # | Ticket | Repository |
|---|---|---|
| 04 | [The « Radar » switch: heading, speed vector, trail](tickets/04-site-radar-layer.md) | `VEAF/website-2026` |
| 05 | [The data block, configurable globally and per contact](tickets/05-site-data-block.md) | `VEAF/website-2026` |
| 06 | [Ground units carry heading and speed](tickets/06-ground-heading-speed.md) | VMCT (this one) |
| 07 | [The bot lets heading and speed through for ground units](tickets/07-bot-ground-keys.md) | `VEAF/DCSServerBot` |
| 08 | [The ground unit popup: name, type, speed, heading, elevation](tickets/08-site-ground-popup.md) | `VEAF/website-2026` |
| 09 | [BRAA and the bullseye readout](tickets/09-site-braa-bullseye.md) | `VEAF/website-2026` |
| 10 | [Filters](tickets/10-site-filters.md) | `VEAF/website-2026` |
| 11 | [Track list and selection](tickets/11-site-track-list.md) | `VEAF/website-2026` |
| 12 | [Threat circles](tickets/12-threat-circles.md) | VMCT, `VEAF/DCSServerBot`, `VEAF/website-2026` |
| 13 | [Fuel and weapons of the players' side aircraft](tickets/13-fuel-weapons.md) | VMCT, `VEAF/DCSServerBot`, `VEAF/website-2026` |
| 14 | [Transponder from SRS, beside the typed callsign](tickets/14-transponder.md) — 🚫 replaced by tickets 15, 17 and 18 (part C) | — |

Order: the website-only tickets (01, 02, 06, 07, 08) first, in one website PR. Then the tickets that need data (03 to 05, 09, 10): one VMCT PR for what the mission sends (03, 09, 10), then the bot, then the website.

Starts after FEAT-CAMPAIGN-SITAC-REALTIME is checked in game. Works for the players' aircraft at once, and for the enemy AI aircraft once FEAT-CAMPAIGN-SITAC-ENEMY-AIRCRAFT is delivered.

### Out of scope

- Who may use real time: the game master, and the controller role (GCI and air traffic control) of [FEAT-CAMPAIGN-SITAC-CONTROLLER](../FEAT-CAMPAIGN-SITAC-CONTROLLER/PRD.md) (decided by David, 2026-12-11).
- The friendly AI aircraft (tankers, AWACS, friendly CAP) in the live feed.
- Radar coverage and track numbers (see above).

## Part C — the controller's contact card: IFF, IDENT, callsign, mission, zones {#part-c}

Formerly FEAT-CAMPAIGN-SITAC-CONTROLLER-CARD.
Origin: David, 2026-12-12, reframing [VEAF/website-2026#269](https://github.com/VEAF/website-2026/issues/269) (« renommer un pilote par son callsign ») as a tool of the controller role of [FEAT-CAMPAIGN-SITAC-CONTROLLER](../FEAT-CAMPAIGN-SITAC-CONTROLLER/PRD.md).

### The need

A pilot shows on the map under his DCS name (« Ninja 1-1 | Zip »).
In flight he is called by his callsign (« Archer 1 » when he leads an A-10 flight).
A GCI, on first contact, asks the pilot for a transponder code (IFF) and a press of « IDENT ».
The IDENT lights up the matching icon on the map, so the GCI knows which contact is which.
He then clicks the icon and fills in the contact card:

- the **callsign**: a nested list (the flight, then the element number), or free text;
- the **mission** (SEAD, CAP, BARCAP, CAS…), optional: a list or free text, and the **zone** the flight works in;
- the **parameters**: the distance at which to report contacts, the coordinate format; some set by default from the aircraft type (A-10 in MGRS, F-16 in DMS with decimals);
- **notes**, as he runs the mission.

### Decisions (David, 2026-12-12, with the recommendations)

1. **One lot**, which takes in #269 and ticket 14 (the transponder from SRS).
   It starts after FEAT-CAMPAIGN-SITAC-CONTROLLER: it needs the role and real time, since an IDENT lasts a few seconds and the 60 s refresh would miss it.
2. **The code and the IDENT come from SRS.**
   The SRS client has a transponder (modes 1 to 4 and an IDENT state), set in its overlay or read from the cockpit for some modules.
   This is from memory and **checked first** (ticket 15): that the SRS server sends this state to the other clients, so that the VEAF SRS gateway can read it.
   The gateway does not read it today (its code searched on 2026-12-12).
   As far as known, the DCS mission API gives no player IFF: checked in the same ticket.
3. **The SRS contact is tied to the icon** by the DCS unit the SRS client reports, if it reports one (checked in ticket 15); else by the player name.

**What ticket 15 found** (2026-12-14, SRS 2.4.1.0 source, details in [the ticket](tickets/15-check-srs-iff.md)): the server relays each client's `RadioInfo.iff` (`mode1`, `mode2`, `mode3`, `mode4`, `status` 0 off / 1 normal / 2 IDENT, `control`) to every client in each `RADIO_UPDATE` and `SYNC`, as soon as it changes; the client caps an IDENT at 40 s.
Each client reports `RadioInfo.unitId`, the aircraft's runtime object id (`LoGetPlayerPlaneId`), which the mission reads as the unit's `id_` (ticket 16 sends it as `objectId`; their equality is measured in game).
The DCS mission API gives no player IFF.
So tickets 17 and 18 go on.
4. **The callsign**: the card is pre-filled with the callsign of the DCS slot, which the mission can read (`Unit.getCallsign`); the controller corrects it.
   The list offers the VEAF standard flights (Archer…), defined in the missions and globally at VEAF: **a list of settings global to the website**, managed in its admin (David: « une liste de paramètres globale au site, c'est le mieux »).
   The flight, then the number; or free text.
5. **The mission**: a fixed list (SEAD, DEAD, CAP, BARCAP, TARCAP, CAS, Strike, Escort, Recon…) plus free text.
6. **The zones** (David: « on peut ajouter aussi une zone d'évolution ; ça serait bien de pouvoir gérer et définir ces zones »): a « Zones » layer on the map.
   - A controller or the game master draws a zone, a circle or a polygon, with a name (« CAP Nord »).
   - A zone belongs to the campaign and stays from one mission to the next: a CAP station is reused.
   - The card has a « Zone » field: the campaign's zones, or free text.
   - Advanced pilots and up see the zones; visitors do not.
7. **The parameters**: a table on the website gives the defaults by aircraft type; the controller changes them per contact.
   The report distance is a reminder in the card, **and a circle around the aircraft** the controller shows or hides per contact (David: « bonne idée »).
8. **Lifetime: nothing is deleted without the controller** (David: « on peut demander confirmation au GCI peut-être ? effacer les données ou les reporter ? »).
   - The mission sends each player's spawn time; a card belongs to the pair « player + spawn ».
   - The card is stored by the website's backend: a page refresh does not lose it.
   - When the pilot despawns, his card stays, greyed, tied to his name, until the mission restarts.
   - When he spawns again, the controller sees a question on the new contact: « Archer 1 a respawn : reprendre sa fiche ou repartir de zéro ? ».
   - For the shared fields (callsign, mission, zone, parameters), the first controller who answers decides for all.
   - For the notes, each controller decides for his own.
   - While nobody answers, the old card waits; it is not lost.
9. **Who sees what**:
   - the callsign: everyone who sees the aircraft on the map, so the whole map speaks like the radio;
   - the mission, the zone and the parameters: the controllers and the game master;
   - editing: the controllers and the game master;
   - the notes: the controller who writes them, and nobody else.

### Scope

| # | Ticket | Repository |
|---|---|---|
| 15 | [Check what SRS publishes: IFF, IDENT, DCS unit](tickets/15-check-srs-iff.md) | `VEAF/VEAF-SRS-Gateway` (a spike) |
| 16 | [The mission sends each player's slot callsign and spawn time](tickets/16-mission-callsign-spawn.md) | VMCT (this one) |
| 17 | [The gateway and the bot serve the transponder and the IDENT](tickets/17-gateway-bot-transponder.md) | `VEAF/VEAF-SRS-Gateway`, `VEAF/DCSServerBot` |
| 18 | [The icon lights up on IDENT](tickets/18-site-ident.md) | `VEAF/website-2026` |
| 19 | [The contact card, its lifetime and the respawn question](tickets/19-site-contact-card.md) | `VEAF/website-2026` |
| 20 | [The VEAF flights list in the website's admin](tickets/20-site-flights-list.md) | `VEAF/website-2026` |
| 21 | [The « Zones » layer](tickets/21-site-zones.md) | `VEAF/website-2026` |

Order: 01 first; if SRS does not publish the IFF, tickets 17 and 18 stop and the card works without the IDENT (the controller clicks the icon he identified by voice).
02, 06 and 07 do not depend on 01.
05 needs 02, and 06 for its callsign list, and 07 for its zone list.

### Out of scope

- Writing the callsign into DCS or SRS.
- Importing the zones drawn in the Mission Editor: a later VMCT ticket if David asks.
- An alert raised by the website when a contact enters the report distance: the circle is a visual aid.

