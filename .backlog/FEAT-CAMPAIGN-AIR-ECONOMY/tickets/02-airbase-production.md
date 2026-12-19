# 02 — The airbases make the air stock, with a ceiling

Status: ✅ done (merged and deployed; in-game check in the PRD)

Repository: VMCT, `veafCampaignLogistics.lua`.

## What

1. `productionPerHour(side, pool)`: `ground` is today's sum (background and factories); `air` is `air.per_base_per_hour` (120) for each airfield zone (`entry.airbase`) the side owns, by the share of its structures standing when the zone has any (`structuresStanding`, as a factory), whole otherwise.
2. `produce(seconds)` fills both pools; the air pool stops at `air.stock_max` (recommendation: the price of 3 CAP of the side's default fighter, computed when the setting is absent), production above the ceiling is lost and booked as such.
3. A captured airbase makes for its new owner from the capture on.
4. Every new setting has its per-side form through `sideSetting`, as `background_per_hour` has.

## Done when

- Lua tests: an airbase owned, captured, half destroyed; a factory makes no air; the ceiling; per-side settings.
