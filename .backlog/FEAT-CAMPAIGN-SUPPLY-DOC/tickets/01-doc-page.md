# 01 — The documentation page, fr and en

Status: 🔄 in-progress

Write `doc/mission-maker/CAMPAIGN_SUPPLY.md` and `CAMPAIGN_SUPPLY.en.md`, add them to `mkdocs.yml` (`nav` and `nav_translations`), link them from the network section of `PERSISTENT_CAMPAIGN(.en).md`, refresh `services/support-bot/veaf_support_bot/doc_pages_data.py`.

Done when: the page states each default read in the code (`under_fire_seconds` 300, `damaged_factory_seconds` 300, `staging_seconds` 120, `threat_radius` 5000, `convoy_units` 6, `hop_seconds` 600, `depot_rebuild_seconds` 2700, `factory.rebuild_seconds` 1800), and separates what is measured from what is to check in game (static trucks' heat in a pod, `removeJunk` on a ground wreck).
