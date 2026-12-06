# 05 — Garrison and SAM tables per campaign

Status: ⬜ ready

**Mandatory** (decision of 2026-12-06: players stay blue, Israel is red): the only way to give red Western or Israeli equipment. May land before ticket 04, it does not depend on the registry.

- A block in `campaign.yaml` (name to choose, for example `garrison_types`): per coalition, era and level, lists of types; plus aliases of long- and medium-range batteries. Read and validated like `dynamic.air` (`dynamic_settings.py`): an unknown type is an error.
- Written into the mission configuration; a small Lua piece replaces the tables of `veafCasMission.lua` (`ARMOR_TYPES`, `INFANTRY_TYPES`, `INFANTRY_IFV_TYPES`, `LONG_RANGE_…`, `MEDIUM_RANGE_AIR_DEFENSE_GROUPS`) at load.
- **Short-range** air defence: to study — the `veaf-units.yaml` groups of levels 4 and 5, escorts, the era replacements `AIR_DEFENSE_TYPES_DRAWN_BY_ERA`. The least known part; read it first and size from it.
- Inventory to do: Israeli or Western units present in DCS by category (armour, vehicles, SAMs, ships) and their price in the economy.
- Where red equipment has no DCS counterpart (Iron Dome, David's Sling, Arrow), the substitute (Patriot, Hawk, NASAMS) is stated in the briefing.

Done when: a campaign can declare red garrisons and SAMs of Western or Israeli types, `campaign validate` refuses an unknown type, a built mission draws those types in game-ready tables, and the short-range case is either handled or written in `known-limitations.yaml`; tests cover validation, the written configuration and the Lua replacement.
