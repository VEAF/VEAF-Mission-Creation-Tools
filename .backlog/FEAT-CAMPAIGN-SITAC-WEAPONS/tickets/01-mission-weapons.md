# 01 — The mission tracks weapons in flight and records impacts

Status: ✅ done — shipped, not checked in game; closed 2026-12-30 (David: production is the test), what to look for is in [untested-in-production](../../../docs/agents/untested-in-production.md)

A `S_EVENT_SHOT` handler keeps each missile, bomb and rocket in flight while the real-time lease is open; rockets of one shooter within the salvo window collapse into one tracked object with a count.
Each live tick adds a `weapons` list to the live table (position, altitude, heading, DCS type, category, shooter, side, salvo count); a weapon gone (`isExist()` false) leaves the list and becomes an impact at its last position.
Impacts are recorded whether the lease is open or not, enriched by `S_EVENT_HIT` when the weapon hit something, and written in the `sitac` block (`impacts`), capped and cleared at mission start.

Done when: unit tests cover the tracking, the salvo grouping, the drop at impact, the cap, and no tracking without a lease; the campaign SITAC doc lists the new fields.

## Implementation notes (2026-12-14)

- The ticket asks both "no tracking without a lease" and "impacts recorded whether the lease is open or not". An impact needs the weapon followed to its end, so the mission follows the weapons always and sends them only during a lease: the test is "no weapon sent without a lease". The cost outside a lease is one `isExist` and one `getPoint` per weapon in flight per second, at most `shots.max_in_flight` (100) of them.
- The settings are a new `dynamic.shots` block (`poll_seconds` 1, `salvo_seconds` 1, `max_in_flight` 100, `max_impacts` 300), checked by `dynamic_settings.py` like `realtime`.
- The weapons in flight go in the `campaignLivePlayers` message as its own `weapons` list (each player's `weapons` is his inventory, a different thing).
- The impact's place is the last one seen, or the weapon's place at its `S_EVENT_HIT`: a miss can end up to one poll (1 s) before the real end.
- No demo-mission step: the demo is no campaign, and the feature shows only through the bot and the website.
