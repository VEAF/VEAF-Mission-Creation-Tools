# 01 — The section `combat-zone-vs-qra` keeps a margin under the compact cap

Status: ✅ done
Type: fix (budget)
Files: `src/python/veaf-tools/veaf_mission_mcp/data/authoring-guide.md`, `src/python/veaf-tools/veaf_mission_mcp/` (the compact cap and the section reading), `test/python/veaf_mission_mcp/test_context_budget.py`

Measure first: the characters of every guide section read alone in the compact profile, not only the default answer and `combat-zone-vs-qra`, and the margin of each under the 8 000-character cap.
Then give `combat-zone-vs-qra` at least 300 characters of margin: shorten wording that repeats another section with no information lost, or split the section in two so each part reads under the cap. Do the same for any other section found under 300.
Test: every section, read alone in compact, is at least 300 characters under the cap, so a sentence added later fails the test before the cap cuts the answer. The standard profile keeps the whole guide.

## Done, 2026-12-12

Measured in compact, section read alone (characters, margin under 8 000): `combat-zone-vs-qra` 7 785 / 215, `checklist` 13 975 / over the cap (cut), every other section under 5 100 / above 2 900.
Fix: two sentences of `combat-zone-vs-qra` that repeated others removed (7 601 / 399); `checklist` split in three at its own headings, text unchanged. Test: `test_every_guide_section_read_alone_keeps_a_margin_under_the_cap`.
