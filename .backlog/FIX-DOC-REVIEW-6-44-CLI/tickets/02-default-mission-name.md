# 02 — A default mission name

Status: ⬜ ready
Type: fix
Repository: `VEAF/VEAF-Mission-Creation-Tools`

- The shipped `mission.yaml` (`src/defaults/mission-folder/mission.yaml`) and the folder `convert other` prepares have no `mission.name`: the build writes `mission.miz` and, outside a VEAF folder, overwrites the original mission (`build.py:52`). Give both a default name; the build never overwrites the source `.miz`.
