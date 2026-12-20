# 05 — `update-dcs-data` no longer advises manual fixes

Status: ⬜ ready
Type: fix
Repository: `VEAF/VEAF-Mission-Creation-Tools`

- `veaf-build update-dcs-data --radio` and `--all` warn to reapply corrections by hand (`veaf_build/cli.py:990-1007`): wrong since #680 and #734. Remove the advice.
