# 11 — AirWaves: the first wave's delay

Status: ⬜ ready
Type: fix
Repository: `VEAF/VEAF-Mission-Creation-Tools`

- The first wave waits `delay_between_waves` on top of `delay_before_activation` (`veafAirWaves.lua:1513`), and with `number = 1` by default a list of groups spawns one at random. Waits for David: is the extra delay wanted (asked on 2026-12-20)? If not, the first wave waits `delay_before_activation` only.
