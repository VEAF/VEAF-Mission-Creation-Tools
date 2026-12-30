# FIX-CONVOY-SPLIT-LOSS — a convoy's truck killed as the convoy splits leaves its wreck

Status: ✅ done — shipped, not checked in game; closed 2026-12-30 (David: production is the test), what to look for is in [untested-in-production](../../docs/agents/untested-in-production.md)

Origin: measured in DCS on 2026-12-17 (R64 of `DCS-SESSION-TODO.md`), recorded as the known limitation `convoy-truck-killed-as-it-splits-leaves-no-wreck`; David on 2026-12-18: « il faut le corriger ».

## The defect

When a convoy meets the enemy, `veafGroundAI` (FEAT-CONVOY-UNDER-FIRE) respawns its unarmed vehicles as a new group, under new names (`ConvoyUnitHandler`, `self.unarmedGroupName = name`, `veafGroundAI.lua`).
The campaign knows a convoy's vehicles by name, for their losses: `veafCampaign.convoyUnits` fills `veafCampaign.convoyVehicleNames` each time it reads the convoy (`veafCampaign.lua`, « known by its name, for its loss »).
Between the split and that next read, the new names are unknown. A truck killed in that window is not matched to its convoy: no loss in `missionLosses`, so no wreck on the web map.
The count of the convoy's vehicles stays right: only the wreck is missing.

Measured: a KrAZ-6322 killed less than a second after the split, one loss missing out of six.

## Tickets

- [01 — Name the unarmed vehicles at the split](tickets/01-name-at-the-split.md)
