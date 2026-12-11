# 02 — The data block, configurable globally and per contact

Status: ⬜ ready

In `VEAF/website-2026`, while Radar is on, each aircraft of the live table has a data block beside its icon, a few short lines as on a controller's scope.
1. Fields: name (callsign, or the player's name), aircraft type, altitude, ground speed, heading (three digits, degrees). Units from the settings panel (feet or metres, knots or km/h).
2. Global choice, in the settings panel: a checkbox per field; default all on but the type.
3. Per contact, in its popup: « global », « masqué », or its own checkboxes. Kept in the browser by unit name; « global » removes the override.
4. The block follows its aircraft at each live tick and sits beside the icon, never over it. Moving blocks apart when two overlap is not required.

Done when: changing a global checkbox changes every block that follows the global choice and none with its own; a contact set to « masqué » loses its block and keeps its icon, vector and trail; the site's tests cover the field choice (global, override, hidden) and the unit conversions.
