# 03 — Role ladder and unit layer on the website page

Status: ✅ done (VEAF/website-2026#237, merged 2026-12-06)
Type: feature
Repository: `VEAF/website-2026` (FastAPI, Vue 3, Discord OAuth, `page.discord_roles`, `PageAccessChecker`)

## Read

The PRD of the lot, and FEAT-CAMPAIGN-BOT-PLUGIN ticket 03 (the website page as merged, website PR #227: the map reads the bot through `dcsbot.py`, access by the site role `ROLE_CAMPAIGN_MAP`).

## To do

- Replace the single role by a **ladder**: `ROLE_CAMPAIGN_MAP` (visitor level) stays, add `ROLE_CAMPAIGN_ADVANCED`, and add `ROLE_CAMPAIGN_GAMEMASTER`, which asks the bot for the `full` view (all units, detected or not); no action and no button for it yet. The table that maps a Discord role to a site role already takes one line per Discord role: no schema change expected; confirm and say so.
- The server picks the view from the **highest** campaign role of the user (`public`, `advanced`) and asks the bot for it; the browser never chooses the view.
- The map draws the `units` layer for the advanced level: unit places by side and type, convoy routes. Layer control as the territory and front already have; the visitor level gets no such layer and no trace of it in the page's data.
- The page shows the **resources** the view carries (blue only for a visitor), and for the advanced level a **supply panel**: each blue route with its delay, each delivery with its phase and ETA; the game master gets both sides.
- Tests: a visitor never receives `units`; an advanced user does; a user with several roles gets the highest.
- Redeploying the site is David's (`./update.sh`, migration if one is added); say it in the PR.

## Done when

A visitor sees the map at the SITAC's parity; a user with the advanced role also sees the units and the routes; nobody else does; with tests.

## Flight check (David, does not block)

With a Discord account in the advanced role: the units layer shows; with an account without it: it does not.

## Review findings to apply (2026-12-06, review of site #237)

- `restrict_sitac` keeps `supply.blue` at the public level: it must **drop `supply`** there (the lot reserves the supply to the advanced level), and the supply layer is shown only when the view carries `supply`, not only the panel.
- The supply layer read `deliveries[].points` as a path and drew nothing against the real writer. It reads **`route`** (ticket 05) and the panel shows **`cost`** and **`eta`** (seconds).
- The fix of the role mapping (`discord_role_sync`: removing the `GAMEMASTER` line leaves the role to current holders) is **not** in this lot: it existed before; noted only.

## Full-screen map (David, 2026-12-06)

Today the map is a picture in a small rectangle of the page. Add a **button on the map** that opens the map **alone, filling a new tab** (`target="_blank"`): a route of its own (for example the same page with a `?fullscreen` flag, or `/campaign/<key>/map`) with no site header or footer, the map at 100 % of the window height and width, the same view level for the user (the server still picks it), the same layers and the same refresh, and the layer switches kept in the page. The new tab is a normal browser tab, so F11 works and a second screen can show it. Not the browser Fullscreen API: that one stays in the page and the request was for a window of its own. Tests: the button's target and URL, the route renders the map without the site frame, and it grants no view above the user's level.
