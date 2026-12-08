# 01 — The documentation set, fr and en

Status: ✅ done — merged in #1416

Write the six pages of `doc/mission-maker/persistent-campaign/` (`overview`, `setup`, `how-it-works`, `supply`, `pilot-guide`, `admin`, each `.md` and `.en.md`), the two localised SVGs in `doc/assets/img/mission-maker/`, the `nav` section and its translations in `mkdocs.yml`, the pointer at the top of `PERSISTENT_CAMPAIGN(.en).md`, and refresh `services/support-bot/veaf_support_bot/doc_pages_data.py`.

Done when: `docs-check` is green, `mkdocs build` renders every page with its diagrams, and the resupply page states each default read in the code (`under_fire_seconds` 300, `damaged_factory_seconds` 300, `staging_seconds` 120, `threat_radius` 5000, `convoy_units` 6, `hop_seconds` 600, `depot_rebuild_seconds` 2700, `factory.rebuild_seconds` 1800) and separates what is measured from what is to check in game (static trucks' heat in a pod, `removeJunk` on a ground wreck).
