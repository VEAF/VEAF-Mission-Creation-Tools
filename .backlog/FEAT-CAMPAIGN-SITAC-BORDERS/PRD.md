# FEAT-CAMPAIGN-SITAC-BORDERS — the SITAC shows the territory borders like the F10 map

Status: ✅ done — merged in #1403

Origin: David, 2026-12-05: "avoir les frontières comme on l'a sur la vue F10". The web map `foothold-sitac` reads the `sitac` block of the campaign's `persistent.state` (FEAT-CAMPAIGN-SITAC-STATE, shipped 6.39.0), which carries zones and connections but neither the territory nor the front line.

On the F10 map, `veafCampaign.drawTerritory()` tints each zone's Voronoi cell by owner and draws the front between cells of different owners (`frontSegments()`).

## Decisions

- The block gains `front` and `territory`, computed from the **same geometry** as the F10 map (`veafCampaign.territoryGeometry()`, which `frontSegments()` now reads): no second computation, one cache keyed by the owners.
- Points are `[lat, lon]` pairs (`coord.LOtoLL`), Leaflet's order.
- Public-safe: owners and geometry only, never a garrison.
- This repository only. The reader and the drawing live in `VEAF/foothold-sitac`, a separate follow-up.

## Scope

| # | Ticket |
|---|---|
| 01 | [The `sitac` block carries the front and the cells](tickets/01-front-and-cells.md) |

## Out of scope

- Drawing the borders in `foothold-sitac` (FastAPI + Leaflet).
