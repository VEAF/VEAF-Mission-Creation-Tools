# FEAT-CAMPAIGN-BOT-PLUGIN — a DCSServerBot plugin serves the campaign map data to the VEAF website

Status: ✅ done — tickets 01 to 03 merged; ticket 04, the Foothold adapter, dropped by David (2026-12-12)

Origin: David, 2026-12-05.
The SITAC web map (`VEAF/foothold-sitac`) is a standalone service that runs on the DCS machine and reads `persistent.state`.
David wants the map inside the VEAF website (`VEAF/website-2026`, FastAPI + Vue, Discord login, role-gated pages) rather than next to it.
After weighing the options he chose a **DCSServerBot plugin as the data gateway**: one service fewer, and the same key and the same Caddy HTTPS path the website already uses to reach the bot.
The code is open source, so it can be ported (or offered to the DCSServerBot community) later.

Investigation made on 2026-12-05: bot fork `VEAF-DCSServerBot` (branch `veaf-3.0.5` = production, version 3.0.5.6), `foothold-sitac` `origin/main`, `website-2026`, and the production Caddyfile over ssh (no key printed).
Nothing was changed in those three repositories.

## Decisions (David, 2026-12-05)

- The plugin **replaces `foothold-sitac` as the data gateway**: the bot reads the state files and serves them through its existing REST API.
- `foothold-sitac` stays online, untouched, until the website page replaces it.
- The plugin is **generic**: nothing VEAF-specific in its core.
  It serves VEAF persistent campaigns (the `sitac` block of `persistent.state`) and, if cheap, Foothold saves, so the DCSServerBot community can use it.
- The JSON reuses the `sitac` block **as is** (same keys as the Lua literal VMCT writes), not Foothold's model.
- This repository holds the lot only.
  The tickets are done in three repositories by other sessions.

## What exists today (measured)

### The bot

- Production runs `veaf-3.0.5` (worktree `D:\dev\_VEAF\VEAF-DCSServerBot-wt-veaf-3.0.5`).
- A plugin is a folder `plugins/<name>/` with `__init__.py`, `commands.py` (class `<Name>(Plugin)` and `async def setup(bot)`), `version.py`, `schemas/<name>_schema.yaml` and an optional `README.md`.
  Its config is `config/plugins/<name>.yaml`.
  An optional plugin is switched on by listing it in `opt_plugins:` of `config/main.yaml` (`samples/main.yaml`).
- **The REST API is itself a plugin**, `plugins/restapi/commands.py` (class `RestAPI`), mounted on the `WebService` FastAPI app (default `127.0.0.1:9876`).
  Its prefix comes from `config/plugins/restapi.yaml` `DEFAULT.prefix`; production sets `/serverapi`, so a route `/servers` is served as `/serverapi/servers`.
  Routes are added with `add_secured_api_route(path, handler, ...)` inside `register_routes()`, then mounted with `include_router_counted(app, router)` and removed on unload with `exclude_router` (`services/webservice/registry.py`).
- **Auth**: header `X-API-Key` (`auth.api_key` of `restapi.yaml`) or a JWT.
  The level required is decided per request from the caller's network (`local` = loopback, `trusted` = private ranges, `remote` = anything else): `endpoints.<path>.security`, else `security.default`, else `jwt`.
  The logic is shared in `services/webservice/api_auth.py`: `ApiAuthPolicy.from_plugin_config(config)` and `ApiVerifier(policy).legacy_dependency(path=...)` (403 for a missing or insufficient credential, 404 for `disabled`).
  So another plugin can mount routes under the same key without touching `restapi`.
  `legacy_dependency` takes no floor: a route that must never be anonymous gets its level from `restapi.yaml`.
- `plugins/restapi/api_v1.py` is a second surface, `/api/v1`, built from `api.py` rows that plugins declare and run through `call_action`; its prefix is fixed.
  It is the wrong shape for a file reader and it is not the `/serverapi` the website calls, so it is left alone.
- **Saved Games**: each `Instance` has `home` (default `%USERPROFILE%\Saved Games\<instance>`, overridable by `home:` in `nodes.yaml`) and `missions_dir` (default `<home>\Missions`).
  Saves are in `<missions_dir>\Saves`.
  `bot.node.instances` lists the instances of the **local node**; `instance.server` is the `Server` (name, `status`).
  `RestAPI.resolve_server_name()` already accepts either the DCS server name or the instance name.
- Reading files off the event loop: the bot uses `asyncio.to_thread(...)` (`core/data/impl/nodeimpl.py`) and `aiofiles`.
  `lupa==2.8` is already in `requirements.txt`, so the Lua reader needs no new dependency.
- The `pretense` extension already reads `Missions\Saves\pretense_*.json`.
  There is **no Foothold plugin** in the fork (no `plugins/foothold`, no `config/plugins/foothold.yaml`): Foothold is not known to the bot, so the Foothold side is a reader of its own inside the new plugin.

### The reader to port (`foothold-sitac`, `origin/main`)

| Piece | Verdict |
|---|---|
| `veaf_campaign.py` `_EVAL_DATA` (`load(code, name, "t", {})`: the state runs with an empty environment) | **Moves as is.** |
| `lua_to_dict` (`foothold.py`) | Moves as is, plus the JSON conversion below. |
| `has_sitac_block` (mtime-keyed marker check), `list_campaigns`, `split_campaign_key`, `temporary_path` (the `.tmp` fallback) | Move, re-expressed over the bot's instances instead of `dcs.saved_games` plus folder names. |
| `sitac_from_block` and the `Sitac` / `Zone` Pydantic models (`schemas.py`) | **Left behind.** They remap the block onto Foothold's field names (`side` 0/1/2, `lat_long`, a `veaf` sub-dict) for the Leaflet templates; the website wants the block itself. Light validation (types, malformed entries skipped) stays in the reader, not in a model. |
| `load_sitac`, `foothold.status`, `zonePersistance`, `load_farps` (FARP CSV) | **Foothold-only.** Optional ticket 04 (adapter to the same JSON shape). The FARP CSV and `dcs_coordinates.py` stay behind. |
| HTML routers, templates, `static/`, i18n | Left behind: the website draws the map. |

Real sizes (production, 2026-12-05, names and sizes only):
`foothold2_server\Missions\Saves\Northern Syria\persistent.state` is **842 KB**, rewritten every minute, with a whole `persistent.state.tmp` of the same size next to it.
`foothold1_server` and `foothold2_server` each carry a `foothold.status` (79 and 89 bytes).
Backup folders (`Northern Syria.before-reset-20261118`) sit next to the live one in `Saves`.

### The website and the Caddy

- `website-2026/backend/app/services/dcsbot.py` calls `API_DCSSERVERBOT_URL + /serverapi/...` with `X-API-Key: API_DCSSERVERBOT_KEY` (sent only over https or a private address), through a cache (`dcsbot_cache`).
  The `Server` model already has `dcsbot_name` and an admin field `sitac_url` that points to the standalone map today.
- Website auth is a Discord OAuth login with scope `identify email` only (`app/api/auth.py`).
  Roles are **the website's own** (`User.roles` string, `has_role`, `require_role`); `User.discord_id` is stored.
  `DISCORD_BOT_TOKEN` and `DISCORD_GUILD_ID` exist in `config.py` (voice page, `commands/discord.py`).
  A Discord-role gate therefore needs either a mapping Discord role → website role (synced at login or on a schedule through the guild member API with the bot token) or a manual mapping in the admin.
- Production Caddyfile: `C:\Users\veaf\caddy\Caddyfile`, versioned in `VEAF-Servers` as `users/veaf/caddy/Caddyfile`.
  `@site_get` allows only `remote_ip 116.202.81.5`, `method GET` and an explicit `path /serverapi/servers /serverapi/serverstats /serverapi/server_attendance /serverapi/stats/...` line; `@logs_get` is open to the Internet for logs only; everything else is `respond 404`.
- The reload command is `python -m veafservers caddy-reload` from `VEAF-Servers\tools` (it runs `tools/remote/caddy-reload.ps1`: validate, then reload).
- Production `restapi.yaml`: prefix `/serverapi`, an `auth` block and a `security.default` block exist (their values were not printed).

## The API

The prefix is the restapi one (`/serverapi` in production). Every route is a `GET`.

| Route | Answer |
|---|---|
| `/campaign/list` | The campaigns found on this node: `[{key, server_name, instance, campaign, theatre, kind, updated_at, server_status}]`. `key` is `{instance}@{folder}` (the foothold-sitac key, so URLs carry over); `kind` is `veaf` (a `sitac` block) or `foothold`; `updated_at` is the file mtime in ISO 8601 UTC; `server_status` is the bot's status for the instance's server (`Running`, `Paused`, `Shutdown`, ...). |
| `/campaign/sitac?key=…` (or `?server_name=…&campaign=…`, and `&view=public\|full`) | `{key, server_name, campaign, theatre, kind, view, updated_at, age_seconds, stale, server_status, sitac}` where `sitac` is the block **as is**: `zones`, `connections`, `convoys`, `front`, `territory`, `sides`, `players`, `playerStats`, `ejectedPilots`, `missions`, `support` (with `route` and `orbit`), `bullseye`, `updated`, `theatre`, `campaign`. |

JSON shape of a Lua table: a table whose keys are exactly 1..n is a list; any other table is an object (`playerStats`, `sides`, `bullseye`, `capture`, `garrison`, `structures`).
An **empty** table is `[]`, except under the keys that are always objects (`playerStats`, `sides`, `bullseye`, `capture`).
Numbers stay numbers; `nil` is absent.

### Public vs member

The block mixes map geometry and live intelligence: positions of players, tanker tracks, per-zone garrison counts, credits, the mission list.
The plugin offers **two views** of the same block, chosen by `view=` (default `public`):

- `public` (safe to forward to anyone): `theatre`, `campaign`, `updated`, `zones` reduced to `name`, `kind`, `lat`, `lon`, `owner`, `waypoint`, `capture.side`, `awake`; `connections`; `front`; `territory`; `bullseye`.
- `full`: the whole block. It adds garrison and structure counts, `capture.seconds`, `convoys`, `sides` (credits, resources), `players`, `playerStats`, `ejectedPilots`, `missions`, `support`.

The bot cannot know who the website's visitor is: it authenticates the **website** (key plus Caddy IP).
The website picks the view from the visitor's role and never asks `full` for an anonymous visitor.
The split lives in the plugin (one tested `public_view()` function), so a bug in the website cannot leak more than the view it asked for, and the open-source plugin documents the line.

## Auth and Caddy

- Auth reuses the restapi key: the plugin builds `ApiVerifier(ApiAuthPolicy.from_plugin_config(<restapi locals>))` and puts `legacy_dependency(path="campaign/list")` and `("campaign/sitac")` on its routes.
  Per-route levels are `endpoints.campaign/list.security` and `endpoints.campaign/sitac.security` in `restapi.yaml` (production: `remote: api_key`, like the `/stats` routes; the plugin README says so).
- Caddy, in `users/veaf/caddy/Caddyfile` of `VEAF-Servers`: append `/serverapi/campaign/list /serverapi/campaign/sitac` to the `path` line of `@site_get`.
  Deploy the file to the machine (`Sync-Server.ps1 -Apply`), then `python -m veafservers caddy-reload` from `D:\dev\_VEAF\VEAF-Servers\tools`.
  Nothing goes in `@logs_get` or `@site_post`: no route of the plugin is open to the Internet.

## How a state file is read and cached

- Files are found from `bot.node.instances`: `<instance.missions_dir>\Saves\<folder>\persistent.state`.
  A folder qualifies when the state file (or its `.tmp`) carries the `["sitac"]=` marker or, for Foothold (ticket 04), when `Saves\foothold.status` exists.
  Optional `config/plugins/campaign.yaml`: an `instances` allow-list, a `folders` deny regex (backup folders such as `*.before-reset-*` are otherwise listed), `stale_seconds`.
- A request **stats** the file (cheap) and re-parses only when `(mtime_ns, size)` changed.
  Parsing runs in `asyncio.to_thread` (842 KB of Lua through lupa). The parse time has **not** been measured: ticket 01 measures it and, if it is above about 100 ms, slices out the `sitac` literal textually before parsing.
  One lock per path, so ten simultaneous requests parse once.
  The cache keeps only the converted `sitac` block, never the rest of the 842 KB.
- The Lua runs with an empty environment (`load(code, "persistent.state", "t", {})`): a data literal can call nothing.
- VMCT writes `persistent.state.tmp` whole, removes `persistent.state`, then renames the temporary (`veafCampaign.lua`, around l.4467-4500); on a server that sanitizes `os` it writes the temporary, then the real file in place.
  So there is a moment with no state file, and a half-written one is possible.

## Error cases

| Case | Answer |
|---|---|
| Unknown instance, folder or key | 404 `reason: "unknown_campaign"` |
| Folder exists, no `sitac` block (older VMCT build) | 404 `reason: "no_sitac_block"` |
| State file missing (between the remove and the rename) | Read the `.tmp` instead. If both are missing and a good parse is cached: 200 with `stale: true`. Else 503 `reason: "state_missing"` and `Retry-After: 5`. |
| State half-written or unparsable | Same fallback (the `.tmp` is whole when the state is cut short). Else the last good parse with `stale: true`. Else 503 `reason: "state_unreadable"`. |
| Server stopped (`server_status` neither Running nor Paused) | **200**, the last save, `stale: true`, `server_status` set. A stopped server is a normal state of a campaign: the map shows "as of <date>". |
| File older than `stale_seconds` (default 600) while the server runs | 200, `stale: true`, `age_seconds`. The in-game save interval is 1 minute. |
| Plugin disabled or `restapi` absent | Routes not mounted (404); `setup()` raises `PluginRequiredError('restapi')`. |
| Caller without the key | 403, from `ApiVerifier`. |

## Scope

| # | Repository | Ticket | Status |
|---|---|---|---|
| 01 | VEAF-DCSServerBot (`veaf-3.0.5`) | [The `campaign` plugin: reader, cache, two routes](tickets/01-bot-plugin.md) | ✅ |
| 02 | VEAF-Servers | [Caddyfile lines, restapi.yaml levels, enable the plugin](tickets/02-caddy-and-config.md) | ✅ |
| 03 | website-2026 | [The campaign map page and role gating](tickets/03-website-page.md) | ✅ |
| 04 | VEAF-DCSServerBot | [Foothold saves served in the same shape (optional, phase 2)](tickets/04-foothold-adapter.md) | 🚫 |

Order: 01, then 02 (needs 01 deployed to test), then 03 (needs 02).
04 is independent of 02 and 03 and can be dropped.
Restarting the production bot is David's call (a plugin load needs a bot restart).

## Out of scope

- Removing `foothold-sitac` (after the website page is live and David agrees).
- Any write route, any POST.
- Discord roles on the bot side: the role gate lives in the website.
- Multi-node (instances on a node other than the one running the plugin): one machine today, the list is the local node's.
- An upstream PR to the DCSServerBot project: later, once the plugin is stable (this is why VEAF names stay out of the core).

## Open decisions for David

Each one has a recommendation in the report of the session that wrote this lot.

1. Two views (`public` / `full`) in the plugin, or one `full` view with the website filtering.
2. Which Discord roles open the full map, and how the website learns them (sync at login with the bot token, or a manual mapping in the admin).
3. Foothold saves (ticket 04): now, later, or never. **Never** (David, 2026-12-12): he no longer plays Foothold; Foothold maps stay on `foothold-sitac` while it runs.
4. Name of the plugin and routes (`campaign`, `/campaign/...`) versus another neutral name.
5. Whether the public view is visible to visitors who are not logged in.
6. The production restart window for the bot (plugin load).
