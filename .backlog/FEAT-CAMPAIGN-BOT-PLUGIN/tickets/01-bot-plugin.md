# 01 — The `campaign` plugin: reader, cache, two routes

Status: ✅ done (VEAF/DCSServerBot#4, merged)
Type: feature
Repository: `VEAF/VEAF-DCSServerBot`, branch from `veaf-3.0.5` (production), a PR into it.

## What

A new optional plugin `plugins/campaign/` that finds persistent-campaign state files on the node's instances and serves them through the existing REST API, as described in the [PRD](../PRD.md) (routes, JSON shape, views, error table).
Done means: `GET /serverapi/campaign/list` and `GET /serverapi/campaign/sitac` answer on a bot with the plugin enabled, with the website's key, for the real `Northern Syria` state of `foothold2_server`.

## Layout

```text
plugins/campaign/
  __init__.py        # __version__ import, as the other plugins
  version.py         # __version__ = "1.0"
  commands.py        # class Campaign(Plugin); mounts the router; async def setup(bot)
  reader.py          # pure: no discord, no bot object. find_campaigns(), read_state(), lua_to_json(), public_view()
  schemas/campaign_schema.yaml
  README.md          # config, routes, JSON shape, the auth level to set in restapi.yaml
  tests/test_reader.py, tests/test_routes.py
```

`reader.py` takes plain paths and returns plain dicts, so it is testable without a bot and portable.
`commands.py` is the thin adapter (rule: the logic lives in the brick, the adapter maps arguments).

## Details

1. **Mount.** Copy the pattern of `RestAPI.init_webservice` / `register_routes`: wait for `ServiceRegistry.get(WebService)` to run, build `APIRouter(prefix=<restapi prefix>)`, add the two routes with `Depends(verifier.legacy_dependency(path="campaign/list"))` and `("campaign/sitac")`, mount with `include_router_counted(app, router)`; `cog_unload` calls `exclude_router`.
   The verifier is `ApiVerifier(ApiAuthPolicy.from_plugin_config(<the RestAPI plugin's locals>))`: the same key as every other route.
   `setup(bot)` raises `PluginRequiredError('restapi')` when `restapi` is not loaded.
2. **Discovery.** For each `bot.node.instances` item, `Path(instance.missions_dir) / "Saves"`; each sub-folder holding `persistent.state` (or `.tmp`) with the marker `["sitac"]=` is a campaign.
   `key = f"{instance_name}@{folder}"`; reject any name containing a path separator, drive or `..` (port `is_plain_server_name`).
   `server_name` = `instance.server.name` when a server is attached, else the instance name.
   `config/plugins/campaign.yaml` (all optional): `instances` allow-list, `folders_exclude` regex, `stale_seconds` (600).
3. **Reading.** Port from `foothold-sitac` `veaf_campaign.py`: `_EVAL_DATA`, the `.tmp` fallback, `has_sitac_block` (cached by mtime).
   New: `lua_to_json` (lists for 1..n tables, objects otherwise, empty table → `[]` except under `playerStats`, `sides`, `bullseye`, `capture`), then drop malformed entries (zone without `name`/`lat`/`lon`, a segment that is not two points, a cell under 3 points) rather than failing.
   Run in `asyncio.to_thread`, one `asyncio.Lock` per path, cache `{path: (mtime_ns, size, block)}`; keep only the `sitac` block.
4. **Views.** `public_view(block)` as defined in the PRD; the route default is `public`; `view=full` returns the block whole; any other value is a 422.
5. **Envelope and errors.** `updated_at`, `age_seconds`, `stale`, `server_status` as in the PRD; the error table of the PRD, each with its `reason`.
   `server_status` comes from `instance.server.status.name` (`Status` enum) or `"Unknown"`.
6. **Schema** `campaign_schema.yaml` for the optional config (the fork validates plugin configs against `schemas/`).

## Measure first

Time `lupa` on a copy of the real 842 KB state (ask David for the copy, or take the one `foothold-sitac` keeps in `tests/fixtures`, which is small): if the full parse takes more than about 100 ms, slice the `["sitac"]=` literal out of the text (balanced braces) and parse only that.
Write the number in the plugin README either way.

## Tests

- `reader`: the `foothold-sitac` fixtures `tests/fixtures/test_veaf_campaign/Missions/Saves/*/persistent.state` (copy them); list/read; `.tmp` fallback when the state is missing or cut short; no `sitac` block; hostile names (`..`, `/`, `C:`); `public_view` drops every key outside its list (a test that walks the result, so a new field in the block does not leak by default); `lua_to_json` list/object/empty cases.
- `routes`: with the FastAPI test client and a faked verifier: 200 / 403 / 404 / 503, `Retry-After`, `stale` for a stopped server and for an old file.
- Quality: the fork's own gate (ruff/pytest as the other plugins' tests).

## Docs

`plugins/campaign/README.md`; a line in the fork's plugin list; the production `restapi.yaml` levels (ticket 02).

## Not in this ticket

Foothold saves (ticket 04); the Caddy lines and the production config (ticket 02); the website (ticket 03).
