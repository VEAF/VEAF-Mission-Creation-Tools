# 03 — The "Real-time" switch on the game master's map

Status: ⬜ ready (after ticket 02)
Type: feature
Repository: `VEAF/website-2026`

## Read

The PRD of the lot; ticket 02 for the routes. FEAT-CAMPAIGN-SITAC-UNITS ticket 07 for the game master's switches already in the layer control.

## To do (tests first)

- A "Real-time" switch (« Temps réel ») in the game master's map, off by default, shown only in the `full` view.
- Switched on: open the lease, renew it every 30 s, read the live route every second, and move the players' aircraft and the ground units to the positions it gives, over the last campaign view. The rest of the map keeps its normal refresh.
- Switched off, page hidden (`visibilitychange`) or page left: stop renewing and stop reading. Coming back to a visible page with the switch on starts again.
- A sign on the switch when the live table stops arriving (no data for 5 s).
- Names in `useCampaignMessages.ts` (fr and en). Docs (the campaign page of the site, README) and CHANGELOG.

## Done when

The tests pass, and David has seen the aircraft move every second on a running campaign.
