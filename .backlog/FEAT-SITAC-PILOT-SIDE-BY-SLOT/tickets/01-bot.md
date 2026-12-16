# 01 — The bot gives a connected player's side by UCID

Status: ⬜ ready

1. First check what existing routes already give to the site's backend: a new route is justified only if none carries the side by UCID. A new route needs the reverse proxy's allowlist (`VEAF-Servers`, `users/veaf/caddy/Caddyfile`).
2. Give, for a server and a UCID, the side of the slot held now: red, blue, or none (not connected, spectator, no slot).
3. Tests: each of these cases, and a slot change.
