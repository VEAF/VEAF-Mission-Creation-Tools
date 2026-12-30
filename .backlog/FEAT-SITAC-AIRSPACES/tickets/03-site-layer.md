# 03 — The « Espaces aériens » layer on the SITAC

Status: ✅ done — shipped, not checked in game; closed 2026-12-30 (David: production is the test), what to look for is in [untested-in-production](../../../docs/agents/untested-in-production.md)

Repository: `VEAF/website-2026`, the campaign map.

## What

- A « Espaces aériens » layer, off by default, visible to every level, visitor included.
- The theatre's file of ticket 01, served as a static file like the airfield diagrams (`frontend/public/airspaces/`).
- Each type has its style: CTR and TMA outlined (class colours if the data give the class), R/D/P hatched or tinted, readable on the map's background at every zoom.
- A click (or a hover) on a zone gives its name, type, class, floor and ceiling, frequencies, and its source.
- The attribution « Espaces aériens : openAIP (CC BY-NC 4.0) » shows with the layer, plus the source of the hand-drawn zones.
- A new toolbar control, if any, uses `.bar-label` for its label.

## Done when

- Vitest tests: the layer off by default, the style per type, the popup content, the attribution shown with the layer.
- Checked on veaf.org on Syria and Caucasus after the deploy.
