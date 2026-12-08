# 02 — Three views in the bot plugin, `public` at SITAC parity

Status: ✅ done (VEAF/DCSServerBot#5, merged)
Type: feature
Repository: `VEAF/DCSServerBot` (fork, branch `veaf-3.0.5`, plugin `campaign`)

## Read

The PRD of the lot, and FEAT-CAMPAIGN-BOT-PLUGIN (the plugin as merged, bot PR #4). The plugin serves `/serverapi/campaign/list` and `/serverapi/campaign/sitac` with a `view` of `public` or `full`, filtering the `sitac` block of `persistent.state`.

## To do

- **`public`** reaches the parity of the current SITAC: zones, connections, front, territory **and** convoys, sides (stock, credits), players, support. Compare field by field with what `foothold-sitac` serves for a campaign (its `veaf_campaign.py` adapter) and list the gaps closed.
- **`advanced`** (new): `public` plus the `units` key written by ticket 01 of this lot, **with the enemy units tagged `detected = false` removed** (and the tag itself dropped from what leaves).
- **Resources and supply** (ticket 05 of this lot): `public` keeps only the **blue** stock and credits (drop the red stock that `sides` carries today); `advanced` adds the **blue** `supply` (routes, deliveries and their phase); `full` carries both sides' stock and `supply`.
- **`full`** is the game master's level: the whole block, **every enemy unit included**, tagged. **No write route**, and nothing is built for actions (a smoke, later): only the level exists.
- The key of the REST API chooses nothing: the **website** sends the view it grants its user, and the bot refuses a view above what its key may ask for if the plugin already has such a notion; otherwise note that the website is trusted, as it is for the other bot routes.
- Tests for each view (what is present, what is absent: `units` absent from `public`, undetected enemy units absent from `advanced` and present in `full`), and the route list in the docs of the plugin.
- Redeploying the bot is David's; say in the PR what to restart.

## Done when

`public` returns what the SITAC shows, `advanced` adds the detected units, `full` every unit and the rest; with tests.

## Flight check (David, does not block)

With the bot restarted: the three views answer on `/serverapi/campaign/sitac`, and only `advanced` and `full` carry `units`.

## Review findings to apply (2026-12-06, review of bot #5)

- **Whitelists, not removals.** `units` and `supply.blue` pass at the advanced level by removing a key (`detected`) or in bulk; a key VMCT adds later would leave. Write the advanced view as a **whitelist** of keys per unit and per delivery, as the README says (David, "OK avec tes recommandations").
- `supply` leaves the **public** view altogether.
- A `units` list with holes in the Lua table becomes a dict in `lua_to_json` and the advanced view answers `[]`: say so in the PR; the writer (ticket 01) must write lists with no holes.
- The key `points` of a delivery is now `cost`, and a `route` path is added (ticket 05): the whitelist carries both.
