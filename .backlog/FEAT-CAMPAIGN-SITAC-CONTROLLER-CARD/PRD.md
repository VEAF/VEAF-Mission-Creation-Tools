# FEAT-CAMPAIGN-SITAC-CONTROLLER-CARD — the controller's contact card: IFF, IDENT, callsign, mission, zones

Status: ⬜ ready

Origin: David, 2026-12-12, reframing [VEAF/website-2026#269](https://github.com/VEAF/website-2026/issues/269) (« renommer un pilote par son callsign ») as a tool of the controller role of [FEAT-CAMPAIGN-SITAC-CONTROLLER-ROLE](../FEAT-CAMPAIGN-SITAC-CONTROLLER-ROLE/PRD.md).

## The need

A pilot shows on the map under his DCS name (« Ninja 1-1 | Zip »).
In flight he is called by his callsign (« Archer 1 » when he leads an A-10 flight).
A GCI, on first contact, asks the pilot for a transponder code (IFF) and a press of « IDENT ».
The IDENT lights up the matching icon on the map, so the GCI knows which contact is which.
He then clicks the icon and fills in the contact card:

- the **callsign**: a nested list (the flight, then the element number), or free text;
- the **mission** (SEAD, CAP, BARCAP, CAS…), optional: a list or free text, and the **zone** the flight works in;
- the **parameters**: the distance at which to report contacts, the coordinate format; some set by default from the aircraft type (A-10 in MGRS, F-16 in DMS with decimals);
- **notes**, as he runs the mission.

## Decisions (David, 2026-12-12, with the recommendations)

1. **One lot**, which takes in #269 and ticket 11 of [FEAT-CAMPAIGN-SITAC-RADAR-VECTORS](../FEAT-CAMPAIGN-SITAC-RADAR-VECTORS/PRD.md) (the transponder from SRS).
   It starts after FEAT-CAMPAIGN-SITAC-CONTROLLER-ROLE: it needs the role and real time, since an IDENT lasts a few seconds and the 60 s refresh would miss it.
2. **The code and the IDENT come from SRS.**
   The SRS client has a transponder (modes 1 to 4 and an IDENT state), set in its overlay or read from the cockpit for some modules.
   This is from memory and **checked first** (ticket 01): that the SRS server sends this state to the other clients, so that the VEAF SRS gateway can read it.
   The gateway does not read it today (its code searched on 2026-12-12).
   As far as known, the DCS mission API gives no player IFF: checked in the same ticket.
3. **The SRS contact is tied to the icon** by the DCS unit the SRS client reports, if it reports one (checked in ticket 01); else by the player name.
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

## Scope

| # | Ticket | Repository |
|---|---|---|
| 01 | [Check what SRS publishes: IFF, IDENT, DCS unit](tickets/01-check-srs-iff.md) | `VEAF/VEAF-SRS-Gateway` (a spike) |
| 02 | [The mission sends each player's slot callsign and spawn time](tickets/02-mission-callsign-spawn.md) | VMCT (this one) |
| 03 | [The gateway and the bot serve the transponder and the IDENT](tickets/03-gateway-bot-transponder.md) | `VEAF/VEAF-SRS-Gateway`, `VEAF/DCSServerBot` |
| 04 | [The icon lights up on IDENT](tickets/04-site-ident.md) | `VEAF/website-2026` |
| 05 | [The contact card, its lifetime and the respawn question](tickets/05-site-contact-card.md) | `VEAF/website-2026` |
| 06 | [The VEAF flights list in the website's admin](tickets/06-site-flights-list.md) | `VEAF/website-2026` |
| 07 | [The « Zones » layer](tickets/07-site-zones.md) | `VEAF/website-2026` |

Order: 01 first; if SRS does not publish the IFF, tickets 03 and 04 stop and the card works without the IDENT (the controller clicks the icon he identified by voice).
02, 06 and 07 do not depend on 01.
05 needs 02, and 06 for its callsign list, and 07 for its zone list.

## Out of scope

- Writing the callsign into DCS or SRS.
- Importing the zones drawn in the Mission Editor: a later VMCT ticket if David asks.
- An alert raised by the website when a contact enters the report distance: the circle is a visual aid.
