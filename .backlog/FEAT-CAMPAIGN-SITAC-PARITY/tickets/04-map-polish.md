# 04 — Map polish: zoom labels, freshness, language

Status: ⬜ ready (after ticket 01)
Type: feature
Repository: `VEAF/website-2026`

## Read

The PRD, points 7, 11, 12. Old SITAC: `map.js` (`createLabelContent`, `updateLabels`, `updateFreshnessWidget`, `forceRefresh`), the language switch of its navbar.

## To do (tests first)

- **Zoom labels**: zones and players show an icon from afar and their name up close; players with their aircraft type.
- **Freshness**: in the toolbar, a countdown to the next refresh, the age of the data with a colour (fresh, ageing, stale), a click to refresh now. The banners of today (stopped, paused, error) stay.
- **Language**: a FR/EN selector on the campaign pages, using the English table that exists; the choice follows the site's own language setting if it has one.
- Names in `useCampaignMessages.ts`. Docs and CHANGELOG.

## Done when

The tests pass and David has seen the three on the full-screen page.
