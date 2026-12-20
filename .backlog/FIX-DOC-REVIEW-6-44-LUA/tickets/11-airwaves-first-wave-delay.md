# 11 — AirWaves: the first wave's delay

Status: ⬜ ready
Type: fix
Repository: `VEAF/VEAF-Mission-Creation-Tools`

- The first wave waits `delay_between_waves` on top of `delay_before_activation` (`veafAirWaves.lua:1513`), and with `number = 1` by default a list of groups spawns one at random. David, 2026-12-20: « non c'est une erreur ». The first wave waits `delay_before_activation` only; later waves keep `delay_between_waves`. Update the AirWaves doc page in the same change.
