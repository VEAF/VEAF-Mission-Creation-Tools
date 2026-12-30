# 07 — The « Zones » layer

Status: ✅ done — shipped, not checked in game; closed 2026-12-30 (David: production is the test), what to look for is in [untested-in-production](../../../docs/agents/untested-in-production.md)
Type: feature
Repository: `VEAF/website-2026`, campaign map and backend.

## What

1. A « Zones » layer on the campaign map, which can be hidden.
2. A controller or the game master draws a zone: a circle or a polygon, with a name (« CAP Nord »); he can move, rename and delete it.
3. A zone belongs to the campaign and is stored by the backend: it stays from one mission to the next.
4. Advanced pilots and up see the zones; visitors do not.
5. The contact card (ticket 19) offers the campaign's zones in its « Zone » field.

## Out of scope

Importing the zones drawn in the Mission Editor.

## Done when

Backend tests on the storage and the rights; frontend tests on drawing, editing and the layer's visibility per role; checked on veaf.org.
