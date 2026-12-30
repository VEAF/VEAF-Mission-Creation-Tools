# 01 — Name the unarmed vehicles at the split

Status: ✅ done — shipped, not checked in game; closed 2026-12-30 (David: production is the test), what to look for is in [untested-in-production](../../../docs/agents/untested-in-production.md)
Type: fix

The campaign learns the unarmed group's vehicle names the moment the group is created, not at its next read of the convoy.
Lead: `veafGroundAI` tells its listeners when it creates the unarmed group (a callback, which the campaign registers), and the campaign records each new vehicle in `convoyVehicleNames` with its convoy's record. `veafGroundAI` must not depend on `veafCampaign`.
Check the other way round too: the merge that brings the unarmed vehicles back into the convoy, under the convoy's names.

Done when: a Lua test kills an unarmed vehicle in the same frame as the split and finds its loss, at its position, under its convoy; the same after a merge; the known limitation gets `fixed_in` and `dcs-runtime-traps.md` is regenerated; R64's measurement run again shows six losses out of six.

## Done (2026-12-18)

`veafGroundAI.onConvoyRespawn(key, listener)` registers a listener; `veafGroundAI.tellConvoyRespawn` calls each one through `veaf.safeCall` after the split (`detachUnarmed`, once the unarmed group is the convoy's) and after the merge (`mergeIfClose`), which also gives the convoy's own vehicles new names.
`veafCampaign.initialize` registers `veafCampaign.onConvoyRespawned` under the campaign's id, which reads the convoy at once (`convoyUnits`) and so records every new name in `convoyVehicleNames` with the convoy's record.
`veafGroundAI` knows nothing of the campaign.

Tests: `test_veafCampaignLosses.lua` runs the real split and the real merge, then kills a vehicle whose object no longer says its group, in the same frame: one loss, of the right type, at its place, under its convoy. Without the merge call, the merge test fails. `test_veafGroundAI_convoy.lua` checks the listeners are told, and that a failing one stops neither the split nor the others.

Left: R67 of `DCS-SESSION-TODO.md`, the measurement of 2026-12-17 run again in DCS.
