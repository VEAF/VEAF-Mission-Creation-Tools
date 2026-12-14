# 04 — Coordinates of any point on click, from DCS

Status: ✅ done (merged and deployed; in-game check in the PRD)

Repository: `VEAF/website-2026`, campaign map.

## Read

Ticket 06 of [FEAT-CAMPAIGN-SITAC-UNITS](../../FEAT-CAMPAIGN-SITAC-UNITS/tickets/06-click-any-point.md), moved here by David on 2026-12-12.
A click on a unit or a zone already gives DCS's own MGRS, written by the mission.
An empty point of the map has no such value; that ticket waited for a measure of DCS's conversion against the site's.
The route of ticket 02 answers DCS's MGRS and lat/lon for any point, so the measure is no longer needed.

## What

1. A click on an **empty point** of the map asks the route of ticket 02, with the same call as a markpoint (ticket 03).
2. The coordinates panel shows the point's DMS with decimals, its MGRS (the digits ticket 01 of FEAT-CAMPAIGN-SITAC-UNITS chose) and its terrain elevation, each copied in one click.
3. Without an answer (no server runs the campaign, or another map): the site's own conversion, marked as such, and « altitude indisponible », as decision 4 of the PRD says.
4. Same level gate as the route: advanced pilot and up. A visitor's click on an empty point does nothing.

## Done when

- Frontend tests on the click flow (answer, no answer, visitor).
- Flight check (David, does not block): click a point of the site, type the MGRS in an aircraft or on the F10 map; it is where the site said.
