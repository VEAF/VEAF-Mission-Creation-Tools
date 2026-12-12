# 04 — Foothold saves served in the same shape (optional, phase 2)

Status: 🚫 wontfix — dropped by David (2026-12-12): he no longer plays Foothold; Foothold maps stay on `foothold-sitac` while it runs
Type: feature
Repository: `VEAF/VEAF-DCSServerBot`, same plugin as ticket 01.
Depends on: ticket 01. Independent of 02 and 03. **David may drop it** (PRD decision 3): he no longer plays Foothold, this only serves the DCSServerBot community.

## What

`/campaign/list` also lists Foothold servers (`kind: "foothold"`) and `/campaign/sitac` serves them in the **same JSON shape** as a VEAF block, so one map can draw both.

## How (from `foothold-sitac`, `foothold.py`)

- Detection: `<Saves>\foothold.status` exists; its first line is the path of the mission persistence file (a Lua file).
- Reading: run it in the empty-environment sandbox and read the global `zonePersistance` (the original does `lua.execute` then `globals().zonePersistance`; the plugin must **not** execute it with the real globals: use a restricted `load` with an environment table and read the table back).
  Merge `zonesDetails` into `zones` (the new format keeps `flavorText` there).
- Mapping onto the block: `zones` → list of `{name, kind: "outpost", lat, lon, owner}` from `lat_long` and `side` (0 neutral, 1 red, 2 blue); `playerStats`, `players`, `ejectedPilots`, `missions` keep Foothold's names (the VEAF block already uses them).
  Foothold has no `front`, `territory`, `connections` of its own: they are absent, not invented.
- Left behind: the FARP CSV (`load_farps`) and `dcs_coordinates.py`; FARPs are not served unless the CSV carries lat/lon directly (then they are `zones` of kind `farp`).
- The public view applies the same way (`zones` reduced, no players).

## Tests

A Foothold fixture from `foothold-sitac` `tests/`, listing and reading, the sandbox refuses a state that calls `os.execute`, the shape of the output equals the VEAF one on the shared keys.

## Docs

README of the plugin: what is served for Foothold and what is not.
