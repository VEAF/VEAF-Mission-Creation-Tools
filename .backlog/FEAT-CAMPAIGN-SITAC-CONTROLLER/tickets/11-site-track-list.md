# 08 — Track list and selection

Status: ✅ done — shipped, not checked in game; closed 2026-12-30 (David: production is the test), what to look for is in [untested-in-production](../../../docs/agents/untested-in-production.md)

In `VEAF/website-2026`:
1. A contacts list in the full-screen page's panels: the aircraft of the live table, sortable by column (name, type, altitude, speed, heading, range from bullseye), searchable; a click selects the contact on the map.
2. The selected contact's sheet can be pinned (stays open while others are selected).
3. « Suivre »: the map keeps the selected contact centred until the user pans.
4. Range rings around a selected contact (5, 10, 20 NM by default), toggled from its sheet.

Done when: sorting, search, follow and rings work on a live mission; the site's tests cover the sort and the follow state.
