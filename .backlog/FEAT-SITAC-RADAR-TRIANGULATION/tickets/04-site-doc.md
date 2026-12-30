# 04 — The site and the documentation

Status: ⏸ paused — with the lot (David, 2026-12-30)
Type: feature
Needs: 03

`VEAF/website-2026`, a layer of its own in the map's list, « Émissions radar »:

- the ellipse, in the colour of the enemy's side, with the type at its centre; a direction alone is a line from the aircraft that heard it;
- it fades with the age of its last reading, and a click gives the type, the size in NM, the number of aircraft that heard it, and that age;
- it draws only what changed, as the rest of the map does (PERF-SITAC-MAP-RENDERING).

VMCT: the controller's and the pilots' pages of the map, in French and in English: what an ellipse means, how to make it smaller, why the aircraft being tracked gives the best bearing.

To check on the site: with several ellipses on the map, reload the page; they come back as they were, the same size and the same age.

Done when: tests cover an ellipse, a direction, an old fix, and a mission without any; `docs-check` passes; the demo mission has its step.
