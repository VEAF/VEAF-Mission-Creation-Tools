# 02 — The bot plugin opens the lease, keeps the last table, serves it to the game master

Status: 🧑 waiting-human (VEAF/DCSServerBot#7 open, reviewed; its merge waits for David's go)
Type: feature
Repository: `VEAF/DCSServerBot` (the campaign plugin of FEAT-CAMPAIGN-BOT-PLUGIN)

## Read

The PRD of the lot; ticket 01 for the live table's format and the command that opens the lease.

## To do (tests first)

- A route to open or renew the lease for a server's campaign; the bot passes it on to the mission. Game master role only, with the same key and the same Caddy path as the other campaign routes.
- Keep the last live table per server in memory (no file), with the time it arrived.
- A route that returns it, game master only; empty when no lease is open or the table is older than the lease.
- On the capture push of ticket 01, rebuild the campaign view from the state at once instead of waiting for the next state-file read.
- Tests of the plugin: role refused, lease passed on, stale table not served.
- README of the plugin.

## Done when

The tests pass and the routes are written in the plugin's README for ticket 03.

## Done (2026-12-07)

[VEAF/DCSServerBot#7](https://github.com/VEAF/DCSServerBot/pull/7), branch `feature/campaign-live-feed` into `veaf-3.0.5`; the plugin's README section "The live feed" has the routes for ticket 03.

- `POST /campaign/live/lease?key=…&seconds=60` (1 to 300): `{key, lease_seconds}`; 409 `server_not_running`, 503 `lease_not_sent`. The bot sends `campaignRealtimeLease`; `plugins/campaign/lua/commands.lua` runs `veafCampaign.realtimeLease(seconds)` in the mission.
- `GET /campaign/live?key=…`: `{key, lease_seconds_left, players, players_age_seconds, units, units_age_seconds, units_pass, refresh: {seq, age_seconds, captures}}`. Empty lists with no lease, or for a table older than the lease. Units are the last complete pass. When `refresh.seq` moves, the site reads `/campaign/sitac` again.
- Both routes: the restapi key, refused (403) on a route left at level `none`. Deployment: the `VEAF-Servers` Caddyfile must let both paths through, and `restapi.yaml` give them a level.
