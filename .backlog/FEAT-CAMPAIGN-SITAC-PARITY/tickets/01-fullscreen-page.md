# 01 — The full-screen page: layout, panels, toolbar, and the embedded view made compact

Status: 🧑 waiting-human — done in VEAF/website-2026#252, waiting for the merge
Type: feature
Repository: `VEAF/website-2026`

## Read

The PRD of the lot. Today: `frontend/src/views/CampaignMapView.vue` (embedded view and its text lists), `frontend/src/components/campaign/CampaignMap.vue`, the existing full-screen tab.

## To do

- **Mockup first.** Before wiring anything, show David a prototype of the full-screen page (a screenshot of the running page with sample data, `frontend/src/utils/fixtures/northern-syria-full.json`): the map over the whole window, a toolbar for the tools (ruler, markpoints, settings, freshness, language, and later the real-time switch), side panels that open and close (objectives, missions, players and ranking, ejected pilots). Same look as the rest of the website (its components and theme), readable on a 1080p screen and usable on a tablet.
- Then build the layout, with the panels empty or fed by what exists today; tickets 02 to 04 fill them.
- The embedded view keeps the map and the resource header line, loses its text lists, and gets a clear button to the full-screen page.
- Tests (Vitest) of the layout: panels open and close, the button reaches the page, a pilot does not get a game master's panel.
- Docs (the campaign page of the site, README) and CHANGELOG.

## Done when

David has approved the mockup, and the page runs with its layout.
