# 05 — Garrison and SAM tables per campaign

Status: ✅ done — shipped, not checked in game; closed 2026-12-30 (David: production is the test), what to look for is in [untested-in-production](../../../docs/agents/untested-in-production.md)

**Mandatory** (decision of 2026-12-06: players stay blue, Israel is red): the only way to give red Western or Israeli equipment. May land before ticket 04, it does not depend on the registry.

- A block in `campaign.yaml` (name to choose, for example `garrison_types`): per coalition, era and level, lists of types; plus aliases of long- and medium-range batteries. Read and validated like `dynamic.air` (`dynamic_settings.py`): an unknown type is an error.
- Written into the mission configuration; a small Lua piece replaces the tables of `veafCasMission.lua` (`ARMOR_TYPES`, `INFANTRY_TYPES`, `INFANTRY_IFV_TYPES`, `LONG_RANGE_…`, `MEDIUM_RANGE_AIR_DEFENSE_GROUPS`) at load.
- **Short-range** air defence: to study — the `veaf-units.yaml` groups of levels 4 and 5, escorts, the era replacements `AIR_DEFENSE_TYPES_DRAWN_BY_ERA`. The least known part; read it first and size from it.
- Inventory to do: Israeli or Western units present in DCS by category (armour, vehicles, SAMs, ships) and their price in the economy.
- Where red equipment has no DCS counterpart (Iron Dome, David's Sling, Arrow), the substitute (Patriot, Hawk, NASAMS) is stated in the briefing.

Done when: a campaign can declare red garrisons and SAMs of Western or Israeli types, `campaign validate` refuses an unknown type, a built mission draws those types in game-ready tables, and the short-range case is either handled or written in `known-limitations.yaml`; tests cover validation, the written configuration and the Lua replacement.

Implemented 2026-12-06. Decisions: the block is `garrison_types` (top level of `campaign.yaml`, per side: `armor` and `infantry_ifv` per level, `infantry`, `long_range_sam`, `medium_range_sam`, `air_defense_like`), checked by `campaign_manager/garrison_types.py` (a unit must be a VEAF unit alias or a DCS type, a battery a group alias of veaf-units.yaml), written into the mission's campaign data, applied by `veafCasMission.applyTypeTables` at `veafCampaign.initialize`, for the campaign's era only. **Short-range air defence**: written into the code per side, so only `air_defense_like` (borrow the other side's lines) is offered: written in `known-limitations.yaml`. **Not done**: the inventory of Israeli or Western units present in DCS by category and their price in the economy; the briefing note about substitutes (Iron Dome, David's Sling, Arrow) is the campaign author's to write (documented).

Flight check: on a campaign with `red: {air_defense_like: blue, armor: {5: [Merkava_Mk4]}, long_range_sam: [patriot]}`, check the red zones spawn Merkavas, Avenger/Roland/Gepard and a Patriot battery.
