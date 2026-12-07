# 02 — The escort linked to a tanker asset under its own name is moved with it

Status: ✅ done — seen in game 2026-12-07
Type: fix

## Measured (R56, 2026-12-04)

`dcs.log`, 17:08:59 UTC: `teleportEscort: Arco 1 escort not found for move tanker escort command`. The OT's asset declares `linked: Arco 1 - Escort`; `veafMove` only knew the `<name> escort` convention.

## Done

`veafMove.escortGroupName`: the convention when such a group is in the mission, otherwise the group of the asset's `linked` that carries an Escort task. `teleportEscort`, `respawnEscort` and `reestablishEscortTask` go through it, so a respawned asset also gets its linked escort's task repaired. `veafAssets.respawn` no longer puts that escort back twice (once as a linked group, once as the escort).
Tests: `TestVeafMoveEscortNamedByTheAsset` in `test_veafMove_escort.lua`, `test_a_linked_escort_is_respawned_once` in `test_veafAssets.lua`.

## Seen in game, 2026-12-07

Same run as ticket 01 (Persian Gulf Open Training, Arco 1 moved at 16:13:42 UTC). Escort `Arco 1 - Escort` distance to Arco 1: 1.2 NM at 16 s, 0.8 / 0.5 / 0.4 NM at 81 / 95 / 110 s, 0.1 NM at 159 s. No `escort not found` nor `carries no Escort task` line in `dcs.log`.
