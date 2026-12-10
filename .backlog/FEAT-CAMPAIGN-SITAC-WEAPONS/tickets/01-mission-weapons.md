# 01 — The mission tracks weapons in flight and records impacts

Status: ⬜ ready

A `S_EVENT_SHOT` handler keeps each missile, bomb and rocket in flight while the real-time lease is open; rockets of one shooter within the salvo window collapse into one tracked object with a count.
Each live tick adds a `weapons` list to the live table (position, altitude, heading, DCS type, category, shooter, side, salvo count); a weapon gone (`isExist()` false) leaves the list and becomes an impact at its last position.
Impacts are recorded whether the lease is open or not, enriched by `S_EVENT_HIT` when the weapon hit something, and written in the `sitac` block (`impacts`), capped and cleared at mission start.

Done when: unit tests cover the tracking, the salvo grouping, the drop at impact, the cap, and no tracking without a lease; the campaign SITAC doc lists the new fields.
