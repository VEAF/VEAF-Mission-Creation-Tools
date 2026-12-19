# 06 — BRAA and the bullseye readout

Status: 🔄 in-progress

In `VEAF/website-2026`, while Radar is on:
1. A BRAA line drawn by a modified right-drag (Ctrl + right-drag, a long press then drag on touch) between two references: a contact, an airfield, the side's bullseye. It shows bearing (magnetic or true, a setting), range, the target's altitude, and the time to intercept when under one hour; it follows both ends at each tick, turns dashed when a contact leaves the feed and goes after a minute. A list of the open BRAA lines, each with delete.
2. The footer shows the cursor's bearing and range from the side's bullseye (« B 037/42 NM »), next to the coordinates the map already shows.

Done when: a BRAA between two moving contacts updates at each tick with the right bearing and range; the site's tests cover the bearing, range and intercept time computation, and the bullseye readout.
