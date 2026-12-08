# 02 — Caddyfile lines, restapi.yaml levels, enable the plugin

Status: ✅ done (VEAF/VEAF-Servers#49, merged)
Type: chore
Repository: `VEAF/VEAF-Servers` (the backup of the production home, `users/veaf/...`).
Depends on: ticket 01 merged and deployed (to test the routes through Caddy).

## What

Open the two new routes to the website, and only to it.
Done means: from `www.veaf.org` (or `curl` with the website's key from the allowed IP), `https://dcs.veaf.org/serverapi/campaign/list` answers 200; from anywhere else it answers 404.

## Changes

1. `users/veaf/caddy/Caddyfile`, matcher `@site_get`: append to the `path` line (leave `remote_ip`, `method GET`, `handle` blocks untouched)

   ```text
   /serverapi/campaign/list /serverapi/campaign/sitac
   ```

   Do **not** add them to `@logs_get` (Internet-open) or `@site_post`.
2. `users/veaf/VEAF-DCSServerBot/config/plugins/restapi.yaml`: under `endpoints:` add `campaign/list` and `campaign/sitac` with `security.remote: api_key` (the website arrives as `remote` through Caddy, see the Caddyfile comment on `X-Forwarded-For`), `trusted: api_key`, `local: none` as the other site routes do.
   Never print or commit the key itself; only the levels.
3. `config/main.yaml` of the bot: add `campaign` to `opt_plugins`.
4. Optional `config/plugins/campaign.yaml`: `folders_exclude: '\.before-'` so the backup folders are not listed.
5. Deploy: `Sync-Server.ps1 -Apply` (Caddyfile and configs), then from `D:\dev\_VEAF\VEAF-Servers\tools`:

   ```powershell
   python -m veafservers caddy-reload
   ```

   The bot needs the plugin code (ticket 01 deployed) and a restart to load it: David's call (decision 6 of the PRD).

## Check

- `curl.exe -s -o NUL -w "%{http_code}" https://dcs.veaf.org/serverapi/campaign/list` from a machine that is not the website's: **404**.
- The same with the key header from the website's IP: 200 and a JSON list containing `foothold2_server@Northern Syria` (or the current campaign).
- A route not in the list, e.g. `/serverapi/campaign/other`: 404.

## Not in this ticket

The plugin code (01); the website (03).
