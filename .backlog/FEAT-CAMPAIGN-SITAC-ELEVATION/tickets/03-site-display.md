# 03 — The website shows a height with every coordinate

Status: ✅ done (merged and deployed; in-game check in the PRD)

Repository: `VEAF/website-2026`, campaign map.

## What

1. The coordinates panel (click on a unit, a zone, a pilot, a support aircraft) adds a line: « Altitude » for an aircraft, « Élévation du terrain » for the rest, in feet and metres.
2. A markpoint, when placed, asks the bot route of ticket 02 and stores the answer with it: elevation, DCS's MGRS and lat/lon. The panel shows them. Without an answer: « altitude indisponible », and the site's own coordinates, marked as such.
3. The markpoints panel shows each markpoint's elevation.
4. A click on any point uses the same call: ticket 04.

## Done when

- Frontend tests on the panel and the markpoint flow (answer, no answer).
- Checked on veaf.org: a markpoint on an airfield shows the airfield's elevation.
