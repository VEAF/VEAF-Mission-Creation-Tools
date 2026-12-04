# 04 — `-cargoships` stays out of the IADS; Skynet's refusal says why

Status: ✅ done — Flight check: `-cargoships` at sea shows « est apparu » and no IADS message
Type: fix

## Measured (2026-12-04)

`-cargoships` spawned its five ships (`dcs.log` 17:43:42, FIX-DEMO-MISSION-FINDINGS 05 checked), then the player read « Impossible d'ajouter le groupe à l'IADS nommé « red iads », réseau introuvable ou groupe non pris en charge » (David's screenshot). The alias asked for `skynet true` on cargo ships with no radar; the network existed.

## Done

- `-cargoships` no longer passes `skynet true`. `-escortedcargoships` and `-combatships` keep it: their warships carry radars.
- A group Skynet refuses says which cause it was: `spawn.iads_network_not_found` (no such network for the group's side) or `spawn.iads_group_not_supported` (nothing Skynet can handle), and one `info` line in the log names the group.
Tests: `test_cargoships_stay_out_of_the_iads` (`test_veafShortcuts.lua`), `test_a_group_skynet_cannot_take_says_so` and `test_a_missing_network_says_so` (`test_veafAwacsEscort.lua`).
