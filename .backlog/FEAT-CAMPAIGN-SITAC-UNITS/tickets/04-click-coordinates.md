# 04 — Coordinates of a unit or a zone on click, DMS and MGRS

Status: ✅ done (VEAF/website-2026#237, merged 2026-12-06)
Type: feature
Repository: `VEAF/website-2026` (the map page of ticket 03); needs the `mgrs` key of ticket 01

## Read

The PRD of the lot, decision 4, first step. The coordinates of a unit or a zone are **DCS's own**: `lat` and `lon` are written by VMCT from `coord.LOtoLL`, and `mgrs` from `coord.LLtoMGRS` (ticket 01). Nothing is measured and nothing is converted by a library: this is why this step has no DCS to wait for.

## To do

- Clicking a **unit** or a **zone** opens a small panel with its name or type, and its coordinates in two forms, each copied in one click:
  - **degrees, minutes, seconds with decimals**, cut from `lat` and `lon` (for example `N 36°11'23.45" E 037°09'46.12"`; two decimals on the seconds, hemisphere letter, three-digit longitude degrees as DCS prints them);
  - **MGRS**, the `mgrs` string as written.
- The coordinates of a unit follow its visibility (ticket 03): the visitor level has no unit to click, only zones.
- Tests: the cut into degrees, minutes and seconds on a few points (rounding at 59.995 seconds, negative values, the hemisphere), the display of the written MGRS, the copy.
- Redeploying the site is David's; say it in the PR.

## Done when

A click on a unit or a zone gives DMS and the written MGRS; the DMS agrees with the `lat` and `lon` to the displayed precision; with tests.

## Flight check (David, does not block)

Click a zone, type its MGRS in an aircraft or read it on the F10 map: it is the zone's centre.
