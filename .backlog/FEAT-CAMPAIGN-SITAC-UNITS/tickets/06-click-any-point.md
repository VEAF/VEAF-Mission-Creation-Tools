# 06 — Coordinates of any point on click, after a measure in DCS

Status: 🚫 wontfix — moved to [ticket 04 of FEAT-CAMPAIGN-SITAC-ELEVATION](../../FEAT-CAMPAIGN-SITAC-ELEVATION/tickets/04-click-any-point.md) (David, 2026-12-12): the bot route of that lot gives DCS's own MGRS, so the measure is dropped
Type: feature
Repository: `VEAF/website-2026`, with a measure in DCS

## Read

The PRD of the lot, decision 4, second step. Ticket 04 gives the coordinates of a unit or a zone from what DCS wrote. An **arbitrary point** has no such value: the site must convert latitude and longitude to MGRS itself, and DCS's own conversion may differ from a standard library's, by metres or more on a theatre. Nothing here says it does not, so it is **measured first**.

## To do

- **Measure (David's DCS through the bridge, `POST /api/exec`; a session without DCS cannot):** on the Syria mission, for 20 or more points spread over the map, read `coord.LOtoLL` and `coord.LLtoMGRS` from DCS; compute the same with the site's conversion; write the table of differences in this ticket, with the maximum in metres. If it is above 1 m, say which part DCS does differently and match it.
- Clicking an **empty point** of the map shows that point's coordinates in DMS with decimals and in MGRS (the digits ticket 01 chose), copied in one click; the point is converted by the measured method.
- Tests against a few of the measured points as fixtures.

## Done when

A click anywhere gives DMS and MGRS that, typed in DCS, land on the same point to the metre; the measured table is in this ticket; with tests.

## Flight check (David, does not block)

Click a point of the site, type the MGRS in an aircraft or on the F10 map: it is where the site said.
