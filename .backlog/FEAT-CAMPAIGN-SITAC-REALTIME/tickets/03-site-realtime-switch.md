# 03 — The "Real-time" switch on the game master's map

Status: 🧑 waiting-human (VEAF/website-2026#258; David to see the aircraft move every second once deployed)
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

## Built (2026-12-08)

[VEAF/website-2026#258](https://github.com/VEAF/website-2026/pull/258), branch `feature/campaign-realtime` into `main`.

- Backend: `POST /api/dcsbot/campaigns/<key>/live/lease` and `GET /api/dcsbot/campaigns/<key>/live` pass on to the bot's two routes, 403 to anyone but the game master; when `refresh.seq` moves, the cached SITAC of that campaign is dropped.
- Frontend: the "Temps réel" button sits in the toolbar slot of the campaign workspace (`full` view only); `useCampaignRealtime` opens the lease, renews it every 30 s and reads the live route every second while the tab is visible; the live players and units replace the saved ones before the profile filter; a final refusal (`server_not_running`) switches it off and drops the live positions; a banner says when nothing fresh arrived for 5 s.
- What is left is David's check on a running campaign, after the deployment: the site (`update.sh` on docker2), the bot with VEAF/DCSServerBot#7 (Caddyfile and `restapi.yaml` for the two `/serverapi/campaign/live*` paths), and the campaign mission rebuilt with the scripts of #1446.
