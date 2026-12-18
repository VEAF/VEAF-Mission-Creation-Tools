# 01 — Name the unarmed vehicles at the split

Status: ⬜ ready
Type: fix

The campaign learns the unarmed group's vehicle names the moment the group is created, not at its next read of the convoy.
Lead: `veafGroundAI` tells its listeners when it creates the unarmed group (a callback, which the campaign registers), and the campaign records each new vehicle in `convoyVehicleNames` with its convoy's record. `veafGroundAI` must not depend on `veafCampaign`.
Check the other way round too: the merge that brings the unarmed vehicles back into the convoy, under the convoy's names.

Done when: a Lua test kills an unarmed vehicle in the same frame as the split and finds its loss, at its position, under its convoy; the same after a merge; the known limitation gets `fixed_in` and `dcs-runtime-traps.md` is regenerated; R64's measurement run again shows six losses out of six.
