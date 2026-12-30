# FEAT-CAMPAIGN-SITAC-ELEVATION — an altitude with every coordinate of the SITAC, and DCS's own answer for a markpoint

Status: ✅ done — shipped, not checked in game; closed 2026-12-30 (David: production is the test), what to look for is in [untested-in-production](../../docs/agents/untested-in-production.md)

Status before it closed: shipped 2026-12-14 (VMCT #1496, bot #23, site #293); waiting for David's in-game check below

Origin: David, 2026-12-10: « ça serait bien d'avoir l'altitude des repères », then « ajouter l'élévation partout où on a des coordonnées (pilotes : altitude ; unités sol : terrain) ».

## What exists

- A markpoint (« Poser un repère ») is a free point placed in the browser. The website has no terrain data: it cannot give the ground elevation under it.
- The `sitac` block gives `altitude` (m, `point.y`) for the players, the ejected pilots and the support aircraft (`placed`), and the site shows it in their tooltip, not in the coordinates panel.
- Ground units (`sitacUnitOf`) and zones carry lat, lon and MGRS, no elevation.
- The bot's own Lua already reads the terrain in the hook environment (`Terrain.GetHeight`, `plugins/mission/lua/commands.lua`, `mission.lua`).

## Decisions (David, 2026-12-10)

1. **The source is DCS**, never a public elevation model: SRTM is the real relief, and DCS's terrain differs from it by metres to tens of metres, too much for a target coordinate.
2. **Every coordinate the SITAC gives carries a height:**
   - an aircraft (player, support, enemy aircraft of [FEAT-CAMPAIGN-SITAC-ENEMY-AIRCRAFT](../FEAT-CAMPAIGN-SITAC-ENEMY-AIRCRAFT/PRD.md)): its **altitude** (above sea level);
   - a ground unit, a wreck of [FEAT-CAMPAIGN-SITAC-LOSSES](../FEAT-CAMPAIGN-SITAC-LOSSES/PRD.md), a zone, an ejected pilot on the ground: the **terrain elevation** at its place;
   - a markpoint: the terrain elevation, asked to DCS.
3. **A markpoint asks the bot.** A bot route takes a latitude and a longitude and answers, from the DCS server running the campaign, the terrain elevation **and DCS's own MGRS and lat/lon** for that point. The website then no longer converts a free point itself.
   Ticket 06 of [FEAT-CAMPAIGN-SITAC-UNITS](../FEAT-CAMPAIGN-SITAC-UNITS/PRD.md) (coordinates of any point on click) moved here as ticket 04 (David, 2026-12-12): it uses this route instead of a conversion of its own, and the measure of DCS's conversion is dropped.
4. When the campaign's server is not running (or runs another map), the markpoint shows « altitude indisponible », and its coordinates fall back to the site's own conversion.
5. Shown in feet and metres, in the coordinates panel and the tooltips, as the site shows the other heights.

Three repositories: this repository (the block), the bot plugin (the route), the website (the display).

## Scope

| # | Ticket |
|---|---|
| 01 | [The `sitac` block carries the terrain elevation of ground places](tickets/01-elevation-in-block.md) |
| 02 | [A bot route answers DCS's elevation and coordinates of a point](tickets/02-bot-terrain-route.md) |
| 03 | [The website shows a height with every coordinate](tickets/03-site-display.md) |
| 04 | [Coordinates of any point on click, from DCS](tickets/04-click-any-point.md) |

## Out of scope

- A height profile along the ruler.
- Height above ground of an aircraft (AGL): a later option if asked.

## In-game check

On the Northern Syria campaign, with a mission built from VMCT #1496, the bot #23 and the site #293 deployed:

1. Open an airfield's panel on the site. « Élévation du terrain » equals the F10 map value to the metre. Deadline: t+2 min of game time.
2. Click a ground unit. Its panel gives its elevation. Deadline: t+3 min.
3. As an advanced pilot, drop a markpoint on an airfield. The « Repères » panel gives its MGRS and elevation within 5 s.
4. Click an empty point. Within 5 s the panel gives DCS's MGRS; check it in an aircraft or on the F10 map. Deadline: t+10 min.
