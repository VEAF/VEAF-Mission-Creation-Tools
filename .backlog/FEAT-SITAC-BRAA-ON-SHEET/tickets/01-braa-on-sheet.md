# 01 — List and delete a contact's BRAA lines from its sheet

Status: ✅ done — shipped, not checked in game; closed 2026-12-30 (David: production is the test), what to look for is in [untested-in-production](../../../docs/agents/untested-in-production.md)
Repository: `VEAF/website-2026`, campaign map (`CampaignScopeLayer.vue`, the contact sheet; `ScopePanel.vue`, the BRAA tab).

1. A contact's sheet (the white panel opened by a click on an aircraft) lists the BRAA lines that start or end on it: the other end's name and the line's text (bearing, range, altitude), each with a delete button.
2. Deleting there removes the same line as the Radar panel's BRAA tab does: one list, two places to manage it (no second copy of the lines).
3. Nothing shows when the contact has no line.

Done when: a line drawn between two contacts shows on both sheets, deleting it from one sheet removes it from the map, the other sheet and the BRAA tab, and a test covers it.
