# 03 — Between missions: the Python economy carries both stocks

Status: ✅ done (merged and deployed; in-game check in the PRD)

Repository: VMCT, `src/python/veaf-tools/campaign_manager/` (`national_economy.py`, `next_mission.py`, `dynamic_settings.py`, `models.py`, `briefing_deck.py`).

## What

1. The state file's stocks are read and written as two pools; a state file with one number is split by `resources.air_share`, as the mission does (ticket 01).
2. The national economy between missions computes both: ground as today, air from the airfield zones each side holds.
3. The new settings (`air.start`, `air.per_base_per_hour`, `air.stock_max`, `air.concentrate_horizon_minutes`, `resources.air_share`) are declared with their defaults, the same as the Lua ones, and in `src/defaults/mission-folder/mission.yaml` if the campaign settings appear there (CLAUDE.md §9.7).
4. The briefing deck shows both stocks per side.

## Done when

- pytest for the split, the computation and the deck; ruff, mypy; the coverage gate bumped if tests were added (CLAUDE.md §3).

## What was done (2026-12-14)

- **Item 1 has no Python object.** The Python state file (`campaign.state.yaml`) carries no stock: the stocks live in the runtime save, written and read by `veafCampaignLogistics.save` and `load`. The split of a save holding one number is done there, by `resources.air_share` (a percentage, 40 by default, like `auto_share`), with a log line saying what went where.
- **Item 2**: `national_economy` adds `airbases` (the airfield zones the enemy holds when the mission starts) and `air_per_hour` (`air.per_base_per_hour` each, per side). The runtime computes the air stock's start and ceiling and follows the bases as they change hands, so nothing more is carried between missions. `campaign next` prints a line for it, and the MCP action returns both numbers.
- **Item 3**: `dynamic_settings.py` accepts `air.start`, `air.per_base_per_hour`, `air.stock_max`, `air.concentrate_horizon_minutes` (a number or one per side) and `resources.air_share` (a percentage). `src/defaults/mission-folder/mission.yaml` holds no campaign settings: nothing to change there. `DEFAULT_AIR_PER_BASE_PER_HOUR` is kept in step with the Lua default by a test.
- **Item 4**: the deck's annex says the ground forces are paid by the factories, and what flies by the air stock, with the airbases each side holds.
