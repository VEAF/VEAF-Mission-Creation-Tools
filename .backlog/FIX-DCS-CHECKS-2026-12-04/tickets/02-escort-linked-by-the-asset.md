# 02 — The escort linked to a tanker asset under its own name is moved with it

Status: 🧑 waiting-human — R59 item 1 in `DCS-SESSION-TODO.md`
Type: fix

## Measured (R56, 2026-12-04)

`dcs.log`, 17:08:59 UTC: `teleportEscort: Arco 1 escort not found for move tanker escort command`. The OT's asset declares `linked: Arco 1 - Escort`; `veafMove` only knew the `<name> escort` convention.

## Done

`veafMove.escortGroupName`: the convention when such a group is in the mission, otherwise the group of the asset's `linked` that carries an Escort task. `teleportEscort`, `respawnEscort` and `reestablishEscortTask` go through it, so a respawned asset also gets its linked escort's task repaired. `veafAssets.respawn` no longer puts that escort back twice (once as a linked group, once as the escort).
Tests: `TestVeafMoveEscortNamedByTheAsset` in `test_veafMove_escort.lua`, `test_a_linked_escort_is_respawned_once` in `test_veafAssets.lua`.
