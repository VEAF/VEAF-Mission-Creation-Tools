# 03 — The website draws the airfield diagrams

Status: 🔄 in-progress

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
