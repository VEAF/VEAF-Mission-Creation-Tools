# 03 — Information panels: ranking, objectives, missions, ejected pilots, sortable tables

Status: 🧑 waiting-human — done in VEAF/website-2026#252, waiting for the merge
Type: feature
Repository: `VEAF/website-2026`

## Read

The PRD, points 2, 6, 8, 9, 10. Data: the `sitac` block as the bot serves it (`playerStats`, `zones`, `missions`, `ejectedPilots`); VMCT writes it in `veafCampaign.lua` (`sitacTable`) and `veafCampaignEconomy.lua` (`sitacTasks`, `sitacStats`). The old SITAC's templates are the reference: `partials/players.html`, `player.html`, `success.html`, `partials/zones.html`, `partials/missions.html`, `partials/ejected.html`.

## To do (tests first)

- **Ranking and stats**: a panel ranking the players from `playerStats`, sortable by column, and a player's sheet. The success board if `playerStats` carries what it needs; otherwise say what is missing in this ticket, do not invent it.
- **Objectives**: the zones by side, with their capture progress, sortable.
- **Missions**: drawn on the map at their `zone`, with kind and reward; a panel listing them; a click on one centres the map on it.
- **Ejected pilots**: a panel listing them; a sheet with the coordinates; the colour says credits saved or lost (`lostCredits`).
- **Table view**: the campaign as tables (zones, players, missions), sortable.
- Each panel shows only what the user's view carries.
- Names in `useCampaignMessages.ts` (fr and en). Docs and CHANGELOG.

## Done when

The tests pass and the panels show the fixture data and a live campaign's.
