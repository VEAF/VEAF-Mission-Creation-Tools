# 05 — Clear the wreck with `world.removeJunk` before a unit is brought back

Status: ⬜ ready
Type: feature

## Read

The PRD of the lot, decision 8.
Code: `veafCampaign.moveAsideOfWreck` and `WRECK_CLEARANCE` (the 12 m spiral, ticket 01 of FEAT-CAMPAIGN-SUPPLY-CONVOYS), `VeafCampaignZone:reinforce`, `onUnitLost`; the existing use of `world.removeJunk` in `veafCombatZone.lua` (junk cleanup since #271).
David confirmed (2026-12-05) that the technique works on the Open Training tools, so no test mission is asked for; the old ticket left it as an open flight-check question.

## To do (tests first)

- When `reinforce` brings a dead unit back, call `world.removeJunk` on a **small sphere** (about 15 m) centred on the **place where the unit died**, before it is respawned. Never over the whole zone: that would also clear the wrecks of the destroyed factory buildings (the visible proof of a bombing) and the players' aircraft wrecks.
- Garrison vehicles wander and scatter, so the recorded `x, z` may not be the wreck's place. Record the real position of the death in `onUnitLost` and use it.
- Respawn the unit at its own recorded place, without drifting on the spiral; keep the spiral only if it is cheap to keep as a fallback when the clearing did nothing.
- Log how many wrecks were cleared (the function returns a count).
- Docs FR + EN if the behaviour is described, CHANGELOG, `known-limitations.yaml` if an entry on wrecks exists.

## Done when

A unit brought back stands where it stood before, and the wreck it left is gone; with tests on the volume, the position and the order (clear, then spawn).

## Flight check (with players, does not block)

Destroy a garrison vehicle, wait for the supply: the vehicle is back at its place and no wreck remains under it.
