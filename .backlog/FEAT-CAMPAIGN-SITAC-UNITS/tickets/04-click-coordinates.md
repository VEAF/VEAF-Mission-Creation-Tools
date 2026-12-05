# 04 — Coordinates on click, DMS and MGRS, checked against DCS

Status: ⬜ ready
Type: feature
Repository: `VEAF/website-2026` (the map page of ticket 03), with one measure in DCS

## Read

The PRD of the lot, decision 4. The map is Leaflet over latitude and longitude that VMCT writes with `coord.LOtoLL` (`veafCampaign.sitacTable`); DCS has its own conversions (`coord.LOtoLL`, `coord.LLtoMGRS`).

## The risk

The coordinates must be **valid in DCS**: a pilot types them into the aircraft or reads them on the F10 map. A standard WGS84 to MGRS library may differ from DCS's own conversion, by metres or more, on a theatre; nothing here says it does not. So the conversion is **measured first**, not assumed.

## To do

- **Measure (David's DCS through the bridge, `POST /api/exec`; a session without DCS cannot):** on the Syria mission, for 20 or more points spread over the map, read `coord.LOtoLL` and `coord.LLtoMGRS` from DCS; compute the same with the site's conversion (latitude and longitude to degrees-minutes-seconds and to MGRS); write the table of differences in this ticket (the maximum, in metres). If the largest difference is above 1 m, say which part of the conversion DCS does differently and match it.
- Clicking a **unit** shows its coordinates; clicking an **empty point** shows that point's; both in **degrees, minutes, seconds with decimals** (for example `N 36°11'23.45" E 037°09'46.12"`) and in **MGRS** (grid zone, square, easting, northing, with the digits the measure says DCS prints), one click to copy each.
- A unit's coordinates follow its visibility (ticket 03): the visitor level has no unit to click, only map points.
- Tests: the conversion against the measured table (a few points as fixtures), the display formats, the copy.
- Redeploying the site is David's; say it in the PR.

## Done when

A click gives DMS and MGRS that, typed in DCS, land on the same point to the metre; the measured table is in this ticket; with tests.

## Flight check (David, does not block)

Click a point on the site, type the MGRS in an aircraft or on the F10 map: it is where the site said.
