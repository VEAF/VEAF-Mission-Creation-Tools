# 03 — The campaign map page and role gating

Status: ✅ done (VEAF/website-2026#227, merged)
Type: feature
Repository: `VEAF/website-2026` (FastAPI backend, Vue frontend). Described here only; another team of sessions builds it.
Depends on: ticket 02 (routes reachable through Caddy).

## What

A page in the website that draws the campaign map (the SITAC) from the bot's `/serverapi/campaign/*` routes, with the member-only layers shown according to the visitor's role.
Done means: a logged-in member with the right role sees zones, front, territory, convoys, support aircraft and players; a visitor without the role sees only the public view; the standalone `foothold-sitac` is no longer linked from the site.

## Backend

1. `app/services/dcsbot.py`: two cached calls, next to `get_servers`, same `_client()` (key sent only over https):
   `GET {API_DCSSERVERBOT_URL}/serverapi/campaign/list` and `/serverapi/campaign/sitac?key=…&view=public|full`.
   Cache window about 30 s for `sitac` (the bot saves every minute), a bit more for `list`; invalidate on `force_refresh` like `get_servers`.
2. `app/api/dcsbot.py` (or a `campaign.py` router): `GET /dcsbot/campaigns` and `GET /dcsbot/campaigns/{key}`.
   The backend, not the browser, chooses the view: **`full` only for a user with the gating role, `public` for everyone else; never forward the visitor's `view` parameter**.
   Pass the bot's `stale`, `age_seconds`, `server_status` and `updated_at` through: the page shows "as of <date>" when `stale`.
   The bot's 404/503 map to 404/503 with its `reason`; the page shows a message, not a stack.
3. Link a campaign to a website `Server` through the existing `dcsbot_name`; the admin field `sitac_url` becomes optional (hidden once the page exists).

## Role gating (Discord)

The website's roles are its own (`User.roles`); Discord is login only (scope `identify email`, `discord_id` stored; `DISCORD_BOT_TOKEN` and `DISCORD_GUILD_ID` already configured).
Two ways, to decide with David (PRD decision 2); the recommendation is **A**:

- **A. A website role `ROLE_CAMPAIGN_MAP`, mapped from Discord roles in the admin** (a small table: Discord role id → website role), filled at login and refreshed by the existing Discord command/scheduler through the guild member API.
  The gate is `require_role("ROLE_CAMPAIGN_MAP")` on the full view.
- **B. The admin sets the role by hand per user.** No Discord call; simplest, and drifts when someone leaves the Discord.

Whichever way, the user must have a linked `discord_id` for A; a user without it gets the public view.

## Frontend

- A route `/campaign` (list of campaigns, then the map of one) in the existing `MapView.vue` family; Leaflet like the old SITAC (zones with owner colours and kind icons, `front` polylines, `territory` polygons faint by owner, `connections` dashed, convoys, support tracks from `route`/`orbit`, players, bullseye).
- The reference for what each field is drawn as is the table in `foothold-sitac/docs/veaf-campaign-format.md`.
- French and English strings (the site's i18n); a "stale" banner; a message when the server is stopped.
- Theatre tiles/CRS: the same as the old map (`theatre` field, `Syria` today).

## Tests

Backend: the view is `full` only with the role (a test per role/anonymous), the visitor's query string cannot widen it, bot errors map to the right status.
Frontend: renders with a `public` payload (no `players` key) without error.

## Not in this ticket

Removing `foothold-sitac` from the DCS machine (David, after this page is live); the bot plugin (01); Caddy (02).
