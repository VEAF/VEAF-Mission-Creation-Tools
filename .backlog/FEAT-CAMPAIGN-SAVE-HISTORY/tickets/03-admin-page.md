# 03 — Admin page

Status: ✅ done (merged and deployed; in-game check in the PRD)

## What

1. A page per campaign listing its copies by tier (date, mission time, summary), and the « before restore » copies apart.
2. The detail of a copy: its summary and the campaign map frozen on its `sitac` block (game master view), reusing `CampaignMap.vue`.
3. A restore button with a confirmation; for an admin, the « warn the players » option and its delay. Refused (and said why) for a game master while players are connected.
4. The restore log.
5. Roles: game master (existing campaign profile) and a campaign-admin role granted from a Discord role like the other site roles. Confirm this reading with David if the code suggests otherwise.
6. The backend reads the copies from the Storage Box through a read-only docker volume (ticket 04) and calls the bot for a restore.

## Done when

- Tests (backend and vitest), visual check in the built-in browser with fixture copies.
