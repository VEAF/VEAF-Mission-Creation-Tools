# 02 — Map tools: ruler, cursor coordinates, markpoints, settings

Status: 🧑 waiting-human — done in VEAF/website-2026#252, waiting for the merge
Type: feature
Repository: `VEAF/website-2026`

## Read

The PRD, points 1, 3, 4, 5. The old SITAC's code is the reference for behaviour: `VEAF/foothold-sitac`, `static/js/map.js` (`toggleRulerMode`, `drawRulerLine`, markpoints), `static/js/coords.js` (distance, bearing, formats, parsing), `static/js/modals.js` (settings).

## To do (tests first)

- **Ruler**: click points on the map; each leg and the total show distance (km and nm), bearing, and flight time at the cruise speed of the settings.
- **Cursor coordinates**: a readout of the point under the cursor, in the format of the settings (DMS, DDM, decimal). MGRS stays on click (DCS's own string), as today.
- **Markpoints**: add a pin by click, name it, remove one, clear all; kept in `localStorage`, per campaign.
- **Settings panel**: coordinate format, cruise speed, distance unit; kept in `localStorage`.
- Unit tests of the computations (distance, bearing, formats) against the old SITAC's results on the same points.
- Names in `useCampaignMessages.ts` (fr and en).

## Done when

The tests pass and the tools work in the full-screen page.
