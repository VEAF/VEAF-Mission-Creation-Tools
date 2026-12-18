# PERF-SITAC-MAP-RENDERING — a fluid map on veaf.org

Status: ✅ done — David saw it on his screen on 2026-12-17: « c'est bcp mieux »

David, 2026-12-17: « essaie d'optimiser au maximum l'UI web, ça rame un peu (le chargement des tuiles ça va, c'est je pense le moteur d'affichage) ».

## What the code shows (read on 2026-12-17, not measured)

- `CampaignMap.vue` `draw()` clears **every** layer group and builds every marker again (`drawLayers`). It runs at each new `sitac`, and at each change of the filters, the contact cards, the zones, the notes or the unit.
- Most symbols are `L.divIcon`: one DOM element each, created again at every draw.
- `CampaignScopeLayer.vue` `draw()` clears and rebuilds the marks, the rings and the report circle of every contact at each message of the live feed, and reads `offsetWidth`/`offsetHeight` of every data block in the same loop as it writes: the browser may lay the page out once per contact.
- Several watchers are `deep` on whole objects.

These are suspects. The measurement decides.

## Decisions

1. **Measure first**, on a production build, with data of a real evening's size: the campaign in the game master's view with real time and radar on, and an Open Training with about 1,000 ground units. The numbers before and after go in the ticket.
2. **Nothing changes to the eye** and nothing is lost: same symbols, same order, same clicks, same tooltips. An open popup, a drag or a drawing under way survives an update, as today or better.
3. Tiles are out of scope: David finds them fine.
4. No new rendering engine (WebGL, another map library) in this lot. If the measurement says Leaflet itself is the limit, say so with the numbers, and stop there.

## Targets

On a desktop, at the sizes above: no task over 50 ms at a live update, and a pan or a zoom that stays near 60 images per second. If a target is out of reach, the ticket says what blocks it.

Ticket: [01](tickets/01-site.md), in `VEAF/website-2026`.
