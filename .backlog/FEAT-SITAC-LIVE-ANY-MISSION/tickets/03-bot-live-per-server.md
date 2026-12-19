# 03 — The bot serves the live feed per server

Status: ✅ done (2026-12-15)

Repository: `VEAF/DCSServerBot`, branch `veaf-3.0.5`, plugin `campaign` (`live.py`, `listener.py`, `commands.py`, the routes).

Today the live route and the lease are keyed by campaign (`server@campaign`).

1. Serve the same feed for a server running any VMCT mission, keyed by the server (and the mission run), with the same lease and the same fan-out (one read for many viewers, measured in FEAT-CAMPAIGN-SITAC-ACCESS).
2. List those servers for the website: theatre, mission name, private or public, whether the mission answers a lease.
3. A campaign server keeps its current key and behaviour.

**Done differently for item 2 (2026-12-15).** No list route was added: the website already reads the bot's `/serverapi/servers` (name, status, password, the mission's name and theatre), and the existing campaign routes take `server` in place of `key`. So the reverse proxy (`VEAF-Servers`' Caddyfile) needs no new path. Whether the mission answers a lease is the live table's `received`, which the website reads a few seconds into the lease.

Done when: the website can list a VMCT Open Training server and open its feed, and the campaign's routes are unchanged.
