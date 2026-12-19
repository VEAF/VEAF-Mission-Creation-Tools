# 04 — The bot and the website show both stocks

Status: ✅ done (merged and deployed; in-game check in the PRD)

Repositories: `VEAF/DCSServerBot` (`plugins/campaign/reader.py`), `VEAF/website-2026` (campaign map, top bar).

## What

1. Bot: `air` joins `PUBLIC_SIDE_KEYS`, under the same filter as `resources` (the players' side in every view that shows it; the enemy's in `full` only).
2. Website: the top bar shows the air stock beside the ground stock for each side it shows (an aircraft icon, « Air » / « Sol » in the tooltip), the enemy's under the « Ressources ennemies » capability as today; the backend's `restrict_sitac` and `applyProfile` filter it the same way.
3. The game master's map marks the priority base of a side that concentrates (ticket 05: the block says which).

## Done when

- Plugin tests for the three views; Vitest and backend tests; `npm run build`.
