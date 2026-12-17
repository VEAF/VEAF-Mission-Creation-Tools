# 01 — Measure, then draw only what changed

Status: 🧑 waiting-human
Type: perf
Repository: `VEAF/website-2026`

1. A repeatable bench: a fake feed of the PRD's two sizes, and a script that records the scripting, layout and paint time of a live update, of a pan, of a zoom and of a filter change; the DOM node count; the memory after 10 minutes. Keep it in the repository if it is small.
2. Find where the time goes, with the browser's profiler. Look at the whole page, not only the map: panels, lists, Vue re-renders, deep watchers, the radio.
3. Fix in the order of what it gains. Likely candidates: update the markers in place by key and leave the unchanged ones alone; redraw only the layer concerned; draw nothing for a hidden layer or outside the view; canvas for what is many and simple (circles, trails, lines); group the layout reads before the writes; one draw per frame however many messages came; shallow reactivity for the feed's data.
4. Tests that pin the gain without a clock: an update that changes one unit touches one marker; an identical update touches none.
5. The before/after table in this ticket.

## Done when

The targets are met or explained, the existing tests pass, and the map was compared on screen before and after in the four profiles.

## Outcome

VEAF/website-2026#324, merged and deployed on 2026-12-17 (d481a3ed4).
What is left: David says whether the map still lags on his screen.

Milliseconds of browser work, production builds, fake local server, game master's view, radar and real time on:

| | Campaign, before | Campaign, after | 1,000 units, before | 1,000 units, after |
|---|---|---|---|---|
| Live update, median | 108.6 | 15.2 | 165.1 | 19.9 |
| Live update, worst of 20 | 149.2 | 19.7 | 249.9 | 23.6 |
| Tasks over 50 ms during these 20 updates | 23 | 0 | 24 | 0 |
| Radar filter | 122.3 | 13.5 | 225.6 | 19.2 |
| Work per frame of a pan, median | 10.5 | 6.6 | 19.9 | 9.6 |
| Longest task of a zoom | 99 | 62 | 194 | 98 |
| Memory after 10 min (MB) | not measured | not measured | 16 | 12 |

- **Where the time went**: every symbol of the map built again each second; one page layout per aircraft in the radar layer; Vue watching the inside of every unit received.
- **What blocks the zoom target**: Leaflet moves every symbol at once, then the browser paints everything. Going further needs another rendering engine, which decision 4 excludes.
- **Not measured**: the images per second (the test tab was not on screen). `bench.run()` in a visible window gives them; the bench is in `frontend/bench`.
- **Not compared element by element**: a server's map with 1,000 units. The campaign's map is identical in the four profiles. Touch screens and a real DCS server were not tried.
