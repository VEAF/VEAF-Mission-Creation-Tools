# 04 — Map polish: zoom labels, freshness, language

Status: 🧑 waiting-human — done in VEAF/website-2026#252, waiting for the merge
Type: feature
Repository: `VEAF/website-2026`

## Read

The PRD, points 7, 11, 12. Old SITAC: `map.js` (`createLabelContent`, `updateLabels`, `updateFreshnessWidget`, `forceRefresh`), the language switch of its navbar.

## To do (tests first)

- **Zoom labels**: zones and players show an icon from afar and their name up close; players with their aircraft type.
- **Freshness**: in the toolbar, a countdown to the next refresh, the age of the data with a colour (fresh, ageing, stale), a click to refresh now. The banners of today (stopped, paused, error) stay.
- **Language**: a FR/EN selector on the campaign pages, using the English table that exists; the choice follows the site's own language setting if it has one.
- **The convoy's truck at the convoy's progress** (PRD point 13): today `CampaignMap.vue` draws it at two thirds of the line, always. When the view carries the convoy's vehicles (the `full` view, or a convoy tagged `detected`), place the truck on the line at the projection of the lead vehicle (the one nearest the target) onto the segment from origin to target, clamped to the segment. Otherwise keep today's place. Fix the comment that says the position is not saved.
  - First find how the site ties a `convoys` entry to its `units` entries (destination `zone`, `group`, side). If the data has no reliable link (two convoys to the same zone), say so here: VMCT then adds a convoy id to both, in this lot.
  - A test with the fixture: a convoy just leaving its origin gets its truck near the origin, not at two thirds.
- Names in `useCampaignMessages.ts`. Docs and CHANGELOG.

## Done when

The tests pass and David has seen the three on the full-screen page.
