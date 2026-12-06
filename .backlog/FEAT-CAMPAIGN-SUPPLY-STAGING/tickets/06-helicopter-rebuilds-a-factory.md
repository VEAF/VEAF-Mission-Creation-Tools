# 06 — A helicopter is sent to rebuild a factory building even when the garrison is whole

Status: ✅ done
Type: feature

## Read

The PRD of the lot, decision 9. David, 2026-12-06: when only the factory is destroyed, after a while the side sends a helicopter to rebuild it, **even if the garrison is intact**.
Today it cannot happen: `veafCampaignOps.supplyTarget` picks the zone with the lowest `strengthPercent()` under 100, and a zone whose only damage is a building has a whole garrison. `repairStructure` (called by `veafCampaign.deliver`) is only reached by a helicopter that was sent for something else.
Review of PR #1408 (2026-12-06) also found two places that still ask `zone:isDamaged()` where ticket 03 meant `isRepairable()`: `veafCampaignEconomy.lua` around line 942 (buying a "resupply" helicopter) and line 1459 (creating the "resupply" tasks). A player can pay for a helicopter that lands and does nothing, or a task is posted that cannot be done.

## To do (tests first)

- **One helper**, say `zone:needsHelicopter()` (or `isRepairable()` widened): true when the garrison is below 100 %, **or** a factory building is destroyed **and** its counter has reached `factory.rebuild_seconds`. Never true for a building still inside its delay.
- `supplyTarget` (AI), the player's purchase and the "resupply" task creation in `veafCampaignEconomy.lua` all call that helper; none keeps its own test.
- A zone with a whole garrison and a rebuildable building is a target: the helicopter lands, `deliver` goes through the rule of ticket 04 (`canBeSupplied`), the garrison needs nothing, `repairStructure` rebuilds **one building**, and the cost is the repair's own.
- The AI sends a next helicopter for the next building only once the previous one is rebuilt and its own delay has elapsed.
- The order of targets: neutral capture first (as now), then the most damaged garrison, then a factory with a rebuildable building.
- Docs FR + EN (the page of the persistent campaign: a factory rebuilds itself after 30 min, by helicopter), CHANGELOG, defaults lockstep if a setting is added.

## Done when

A factory with one building destroyed for more than 30 minutes and a whole garrison gets a supply helicopter that rebuilds one building; no helicopter is bought or tasked for a building still inside its delay; with tests for the three callers.

## Flight check (with players, does not block)

Destroy one building of a factory and leave the garrison whole; after 30 minutes of mission time a red helicopter takes off for the zone and the building comes back.

## Delivered (2026-12-06)

In PR #1408 (commit `b46628a8`). `isRepairable()` was already the right test; the bug was the later filter on `strengthPercent() < 100`. New helper `veafCampaign.repairTarget(side, skip)` (most damaged garrison first, then a factory with a rebuildable building; the neutral capture stays first); `supplyTarget`, the task creation and the purchase of a "resupply" helicopter go through it or `isRepairable()`. `collectDeliveries` (crates, troops) still tests `isDamaged()`: not one of the three callers, and `deliver` refuses a building still inside its delay anyway. Six tests; the flight check is not done.
