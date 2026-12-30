# 05 — The contact card, its lifetime and the respawn question

Status: ✅ done — shipped, not checked in game; closed 2026-12-30 (David: production is the test), what to look for is in [untested-in-production](../../../docs/agents/untested-in-production.md)
Type: feature
Repository: `VEAF/website-2026`, campaign map and backend.

Needs ticket 16 (callsign and spawn time), ticket 20 (the flights list) and ticket 21 (the zones list).
Replaces [VEAF/website-2026#269](https://github.com/VEAF/website-2026/issues/269).

## What

1. A click on a players' side aircraft, for a controller or the game master, opens its contact card:
   - **callsign**: pre-filled with the slot callsign of ticket 16; a nested list (the VEAF flight of ticket 20, then the number) or free text;
   - **mission**: SEAD, DEAD, CAP, BARCAP, TARCAP, CAS, Strike, Escort, Recon, or free text; optional;
   - **zone**: the campaign's zones of ticket 21, or free text; optional;
   - **parameters**: the report distance and the coordinate format, set by default from the aircraft type by a table in the website's code (A-10, AH-64 in MGRS; F-16, F/A-18 in DMS with decimals…), changed per contact;
   - **notes**: free text, private to the controller who writes them.
2. The report distance draws a circle around the aircraft, which the controller shows or hides per contact.
3. The card is stored by the backend, keyed by campaign, player name and `spawnedAt`: a page refresh does not lose it.
4. The callsign shows on the map instead of the DCS name, with the DCS name smaller and in the tooltip, for everyone who sees the aircraft; an ejected pilot keeps his pilot's callsign.
   The mission, the zone and the parameters are seen by the controllers and the game master only; the notes by their writer only.
5. **Lifetime, nothing deleted without a controller:**
   - when the pilot despawns, his card stays, greyed, tied to his name, until the mission restarts;
   - when he spawns again (a new `spawnedAt`), the controller sees on the new contact « <callsign> a respawn : reprendre sa fiche ou repartir de zéro ? »;
   - the shared fields follow the first controller who answers, for all; each controller answers for his own notes;
   - while nobody answers, the old card waits;
   - a mission restart clears every card of the campaign.

## Done when

Backend tests on the storage and the rights (a pilot cannot edit, a controller cannot read another's notes), frontend tests on the card, the circle, the respawn question; checked on veaf.org with two controllers.
