# 03 — Between missions: the Python economy carries both stocks

Status: ⬜ ready

Repository: VMCT, `src/python/veaf-tools/campaign_manager/` (`national_economy.py`, `next_mission.py`, `dynamic_settings.py`, `models.py`, `briefing_deck.py`).

## What

1. The state file's stocks are read and written as two pools; a state file with one number is split by `resources.air_share`, as the mission does (ticket 01).
2. The national economy between missions computes both: ground as today, air from the airfield zones each side holds.
3. The new settings (`air.start`, `air.per_base_per_hour`, `air.stock_max`, `air.concentrate_horizon_minutes`, `resources.air_share`) are declared with their defaults, the same as the Lua ones, and in `src/defaults/mission-folder/mission.yaml` if the campaign settings appear there (CLAUDE.md §9.7).
4. The briefing deck shows both stocks per side.

## Done when

- pytest for the split, the computation and the deck; ruff, mypy; the coverage gate bumped if tests were added (CLAUDE.md §3).
