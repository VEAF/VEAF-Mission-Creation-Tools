# 04 — the build freezes the aircraft catalogue when the folder lacks it

Status: ⬜ ready

`complete_src_folder_with_defaults` (`mission_builder_worker.py:1416-1449`) copies the whole shipped `spawnables.yaml` (294 KB) and `dynamic-slot-templates.yaml` into a mission folder that lacks them. That frozen copy no longer follows the tools' updates: exactly what `prepare` avoids by writing an empty skeleton (`prepare.py:14-34`, `empty_catalogue_yaml`).

Done when the build writes the same empty skeleton as `prepare`; PIPELINE_REFERENCE (FR and EN) updated where it describes the absent file.
