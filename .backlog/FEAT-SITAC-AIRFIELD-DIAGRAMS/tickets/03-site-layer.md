# 03 — The website draws the airfield diagrams

Status: ✅ done — shipped, not checked in game; closed 2026-12-30 (David: production is the test), what to look for is in [untested-in-production](../../../docs/agents/untested-in-production.md)

Repository: `VEAF/website-2026`, campaign map.

## What

1. An « Aérodromes » layer in the layer control, off by default, that loads the file of the campaign's theatre.
2. Drawn from a zoom level where a runway is readable: runway outlines with their numbers at each end, parking spots as small dots, a label with the airfield's name.
3. For each ILS, the extended centreline from the threshold, with ticks at 2, 4, 6, 8 and 10 NM.
4. A click on the airfield opens its card: elevation, runways (numbers, length in feet and metres), frequencies, TACAN, ILS. It joins the zone's popup when the airfield is a campaign zone (weather of FEAT-CAMPAIGN-SITAC-WEATHER included).
5. The layer works on a map without a campaign too, if the site has a page that shows a theatre alone.

## Done when

- Frontend tests on the loader and the layer.
- Checked on veaf.org on Syria and Caucasus: runways on the base map's runways, ILS lines in the axis, card values equal to the F10 map and the ATIS.

## Progress (2026-12-14)

- Pull request: [VEAF/website-2026#295](https://github.com/VEAF/website-2026/pull/295), the data from [#1498](https://github.com/VEAF/VEAF-Mission-Creation-Tools/pull/1498).
- Items 1 to 4 done, with tests on the loader, the drawing and the map (vitest: 727 passed).
- Item 2: the layer draws from zoom 10 (labels, ILS), parking from zoom 13; runways and their numbers wait for the runway capture of ticket 01.
- Item 3: every one of the 186 ILS of the 14 files has its threshold (the glideslope's foot until the runways are captured).
- Item 5 does not apply: the site has no page that shows a theatre alone (`MapView.vue` is a placeholder), so the layer lives on the campaign map only.
- Left: the check on veaf.org on Syria and Caucasus, once the pull request is deployed and the runways captured.
