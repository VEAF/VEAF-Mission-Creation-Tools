# 01 — The build no longer looks for files at the mission folder's root

Status: ⬜ ready
Type: fix
Repository: `VEAF/VEAF-Mission-Creation-Tools`

- `commands/build.py:566, 589, 636` still reads `waypoints.yaml`, `warehouses.yaml`, `versions.yaml` from the root as a second choice; the build has already copied the shipped file into `src/`, so the fallback never serves. Remove it, the doc says `src/`.
