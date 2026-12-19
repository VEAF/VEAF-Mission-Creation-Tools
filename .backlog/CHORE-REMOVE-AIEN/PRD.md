# CHORE-REMOVE-AIEN — AIEN leaves VMCT

Status: ✅ done

David had two ways out of the state found by CHORE-BUMP-AIEN-1-5 (AIEN on in ten missions, started in none): start it for real, or remove it.
He chose to remove it (2026-12-17).

## Why

Read in the code of AIEN 1.5.0.0201 and of the VEAF modules, except where a measure is named.

- **Loaded and not started, it only does harm.** Its hit handler stops every vehicle group that is hit (`groupStopMoving`). The call that makes it move again is in `executeReactions`, which almost never runs without the cycle. A convoy that is hit may therefore stay where it is (not measured).
- **Started, it fights the VEAF modules.**
  - A group spawned in game has no route in `env.mission`: after a reaction, AIEN sends it back to where it was hit, not to its destination. `veafGroundAI` drives the same convoys.
  - The artillery of `veafGroundAI` gets fire orders from both.
  - At birth, AIEN removes the dispersal that `_cas` and the campaign's garrisons set.
  - A combat zone's groups flee up to 2 km away from it.
- **It brings little against aircraft**: attack, dispersal, support and cover behind the terrain are ruled out when the shooter flies.
- **It costs maintenance.** The test of 2026-12-17 in DCS counted 29 reactions tried and 8 that worked, 6 of them smoke. Its 1.5 cycle needed two more fixes (VEAF/VEAF-Mission-Creation-Tools#1527).

## What is lost

- In a mission that starts AIEN: the artillery that fires on its own, and the reactions of the groups that are hit.
- In the others: the stop of a group that is hit, and the occasional counter-battery fire.

If players miss one of them, it goes into `veafGroundAI`.

## Out of scope

- Foothold ships its own AIEN as a custom script: nothing changes in game. Its ten missions keep an `aien: false` line, which now gives a warning at the build until it is deleted.
- The log viewer keeps its AIEN rule: Foothold and older logs still write these lines.

Tickets: [01](tickets/01-remove-aien.md).
