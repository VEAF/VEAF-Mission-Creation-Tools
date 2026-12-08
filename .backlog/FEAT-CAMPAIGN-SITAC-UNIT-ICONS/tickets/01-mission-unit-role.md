# 01 — The mission writes each unit's family

Status: ✅ done (#1453)
Type: feature
Repository: VMCT

## To do (tests first)

- `veafCampaign.unitRole(typeName)`: the family of the PRD's rule, read from `attributesOf`, cached per type (the live feed reads a batch every tick).
- `sitacUnitOf` adds `role`: the state file's `sitac.units` and the live feed's `campaignLiveUnits` both build their units through it.
- Docs: the `units` shape in `PERSISTENT_CAMPAIGN` (FR/EN). CHANGELOG.

## Done when

Every unit of `sitac.units` and of a live batch carries `role`; the tests cover one type of each family, the cache, and the unit shape.
