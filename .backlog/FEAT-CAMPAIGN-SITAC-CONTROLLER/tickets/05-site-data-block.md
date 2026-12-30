# 02 — The data block, configurable globally and per contact

Status: ✅ done — shipped, not checked in game; closed 2026-12-30 (David: production is the test), what to look for is in [untested-in-production](../../../docs/agents/untested-in-production.md)

In `VEAF/website-2026`, while Radar is on, each aircraft of the live table has a data block beside its icon, a few short lines as on a controller's scope.
1. Fields: name (callsign, or the player's name), aircraft type, altitude, ground speed, heading (three digits, degrees). Units from the settings panel (feet or metres, knots or km/h).
2. Global choice, in the settings panel: a checkbox per field; default all on but the type.
3. Per contact, in its popup: « global », « masqué », or its own checkboxes. Kept in the browser by unit name; « global » removes the override.
4. Two levels, as LotATC: a short block at rest (by default the name and the altitude) and the full one on hover; both sets of fields are chosen globally and per contact.
5. The block follows its aircraft at each live tick, beside the icon, never over it; the user drags it aside (it keeps its offset) or hides it from the contact's menu. When two blocks overlap, the second moves further out along a leader line.
6. Fields fed by later tickets show when present: fuel and weapons (ticket 13), transponder codes and the callsign of the contact card ([FEAT-CAMPAIGN-SITAC-CONTROLLER](../../FEAT-CAMPAIGN-SITAC-CONTROLLER/PRD.md)).

Done when: changing a global checkbox changes every block that follows the global choice and none with its own; a contact set to « masqué » loses its block and keeps its icon, vector and trail; the site's tests cover the field choice (global, override, hidden) and the unit conversions.
