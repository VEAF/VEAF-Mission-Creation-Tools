# 01 — The bot gives a connected player's side by UCID

Status: ✅ done — shipped, not checked in game; closed 2026-12-30 (David: production is the test), what to look for is in [untested-in-production](../../../docs/agents/untested-in-production.md)

1. First check what existing routes already give to the site's backend: a new route is justified only if none carries the side by UCID. A new route needs the reverse proxy's allowlist (`VEAF-Servers`, `users/veaf/caddy/Caddyfile`).
2. Give, for a server and a UCID, the side of the slot held now: red, blue, or none (not connected, spectator, no slot).
3. Tests: each of these cases, and a slot change.

## What was found

- No existing route gives the side by UCID: `/servers` and the live table name the players, `/getuser` gives a UCID and a server without the side.
- No new route either: `GET /campaign/live` takes `slots=true`, and adds `slots`, the side of each slot held by UCID. The Caddy allowlist does not change.
- It is asked for, never given by default: the website of before hands the bot's answer to the browser as it is, and the two deploy in either order.
- The bot already holds the slots (the `mission` plugin's hook keeps them up to date): the Lua hook does not change, DCS does not restart.
- DCS may give the side 0 to a crew member of a multicrew aircraft, and the hook's workaround does not seem to catch it on a slot change (read in the code, not seen in game): the bot then gives him his pilot's side.
