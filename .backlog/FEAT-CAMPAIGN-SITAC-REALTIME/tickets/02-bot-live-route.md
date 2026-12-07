# 02 — The bot plugin opens the lease, keeps the last table, serves it to the game master

Status: ⬜ ready (after ticket 01)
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
