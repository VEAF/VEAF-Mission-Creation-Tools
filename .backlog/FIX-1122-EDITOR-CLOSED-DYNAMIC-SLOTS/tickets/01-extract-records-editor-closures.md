# 01 — extract records the bases closed or reopened in the editor

Status: ✅ done
Type: fix

## To do

- First, failing tests: on a built mission, a base of a declared side at `false` lands in `<side>.exclude_airports`; nothing is written for a mission never built, an undeclared side, a neutral base, a base an `airports:` list leaves out, a base already excluded; a base excluded and found `true` leaves the list; comments survive; an unchanged file is not rewritten.
- `record_editor_closures(mission, config_path)` in the warehouses worker, called by `extract` before it writes the source.

## Done when

tripack's mission, extracted then built with the default `warehouses.yaml`, keeps `HMed12` and `HMed22` without dynamic slots; with tests.

## Done

- `warehouses_injector_worker.py`: `record_editor_closures` and `EditorClosures`; a `.miz` is a build output when one of its `trig.actions` carries `VEAF_BUILD_VERSION`. Bases are written by their airfield name, by id on a theatre whose table lacks them; the file is rewritten through `mission_yaml_editor`, comments kept, only on a change. Each side's closures and reopenings are logged (`warehouses.editor_closed` / `warehouses.editor_reopened`, FR and EN).
- `mission_extractor_worker.py`: calls it on the mission it reads, with `src/warehouses.yaml` of the mission folder, unless `mission.yaml` turns the `warehouses` step off in the base config and every profile (`pipeline_step_enabled_anywhere`, as the build decides for its default files). Found by the review: tripack's workaround (`warehouses: false`, slots set by hand) would otherwise have recorded every base he left closed, and kept them closed the day the step came back on.
- Tests: `test_editor_closures.py` (14) and `TestMissionExtractorRecordsEditorClosures` (3) in `test_mission_extractor_worker.py`.
- Measured on tripack's mission (2026-12-03): before, the build turned `HMed12` and `HMed22` back to `true`; after `record_editor_closures`, 24 blue bases and 1 red are listed under `exclude_airports` and the build leaves every one of the 25 closed.
- Docs: `doc/mission-maker/concepts/dynamic-slots.md` / `.en.md` (closing a base in the editor; what a side with no list opens), `doc/PIPELINE_REFERENCE.md` / `.en.md` (`extract` writes `exclude_airports` too).
