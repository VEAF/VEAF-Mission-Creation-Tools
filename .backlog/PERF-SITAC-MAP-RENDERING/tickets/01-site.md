# 01 — Measure, then draw only what changed

Status: ⬜ ready
Type: perf
Repository: `VEAF/website-2026`

1. A repeatable bench: a fake feed of the PRD's two sizes, and a script that records the scripting, layout and paint time of a live update, of a pan, of a zoom and of a filter change; the DOM node count; the memory after 10 minutes. Keep it in the repository if it is small.
2. Find where the time goes, with the browser's profiler. Look at the whole page, not only the map: panels, lists, Vue re-renders, deep watchers, the radio.
3. Fix in the order of what it gains. Likely candidates: update the markers in place by key and leave the unchanged ones alone; redraw only the layer concerned; draw nothing for a hidden layer or outside the view; canvas for what is many and simple (circles, trails, lines); group the layout reads before the writes; one draw per frame however many messages came; shallow reactivity for the feed's data.
4. Tests that pin the gain without a clock: an update that changes one unit touches one marker; an identical update touches none.
5. The before/after table in this ticket.

## Done when

The targets are met or explained, the existing tests pass, and the map was compared on screen before and after in the four profiles.
