# 01 — Two stocks per side: air and ground

Status: ✅ done (merged and deployed; in-game check in the PRD)

Repository: VMCT, `veafCampaignLogistics.lua`, `veafCampaignOps.lua`, `veafCampaign.lua` (save and settings).

## What

1. `veafCampaignLogistics.stocks[side]` becomes `{ air = …, ground = … }`; `stock(side, pool)`, `canPay(side, cost, mode, pool)`, `pay(…, pool)` and `credit(…, pool)` take the pool, `ground` when nil so the existing callers keep working until each one is sorted.
2. Every caller is sorted by PRD decision 1: `paidSortie` and every flight or helicopter the AI sends pay `air`; supply, reinforcement, rebuild, assaults pay `ground`; a person's spawn (`"debt"`) pays the pool of what was spawned.
3. `resources.reserve` applies to each pool; `resources.start` gives each side its starting ground stock, and `air.start` (new, recommendation: the price of 2 CAP) its starting air stock.
4. The save keeps both; a save with a single number is split on load by `resources.air_share` (0.4), with one `dcs.log` line per side.
5. The session's books (`veafCampaignEconomy.book`, `ECONOMY SUMMARY`) and `CAMPAIGN STATUS` write both stocks.
6. The `sitac` block: `sides[side].resources` stays the ground stock, `sides[side].air` is added.

## Done when

- Lua tests: each caller pays the right pool; one pool never pays for the other; the reserve per pool; the split of an old save; the `sitac` keys.
- `poetry run test-lua`, `stylua --check` pass.
