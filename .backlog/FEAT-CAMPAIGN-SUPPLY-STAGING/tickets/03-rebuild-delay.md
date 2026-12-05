# 03 — A destroyed factory building takes at least 30 minutes to be rebuilt

Status: ⬜ ready
Type: feature

## Read

The PRD of the lot, decision 6.
Code: `VeafCampaignZone:onStructureLost`, `repairStructure` (called by `veafCampaign.deliver` after the garrison is whole), the depot's `entry.depot_down_seconds` and `followDepot` (the pattern to copy: a saved counter), `veafCampaignOps.supplyTarget` (picks the most damaged zone with `zone:isDamaged()`, which includes factory buildings), the save (`writeState`).

## To do (tests first)

- A **per-building counter** that starts when the building is destroyed, is saved with the zone, and advances only while the mission runs (the campaign clock). Setting `factory.rebuild_seconds`, default **1800**, in every place the defaults live.
- `repairStructure` rebuilds a building only when its counter has reached the setting, one building per delivery. A helicopter that lands before that supplies the garrison and nothing else.
- `supplyTarget` ignores a zone whose only damage is buildings still inside their delay: no 15-point helicopter for nothing.
- **Capture**: the counters restart at the capture, so a captor does not rebuild at once a factory it took in ruins.
- A zone taken before the end of the delay is, naturally, not rebuilt.
- Docs FR + EN, CHANGELOG, defaults lockstep.

## Done when

A building destroyed stays destroyed 30 minutes of mission time, a helicopter notwithstanding, and survives a restart of the mission; with tests.

## Flight check (with players, does not block)

Destroy two buildings of a factory; a supply helicopter lands within 10 minutes and the garrison comes back, the buildings do not; after 30 minutes the next one rebuilds one.
