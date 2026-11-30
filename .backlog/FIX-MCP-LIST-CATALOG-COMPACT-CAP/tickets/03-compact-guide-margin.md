# 03 — The compact guide keeps a margin under its cap

Status: ⬜ ready
Type: fix (budget)
Files: `src/python/veaf-tools/veaf_mission_mcp/data/authoring-guide.md`, `src/python/veaf-tools/veaf_mission_mcp/` (the compact cap), `test/python/veaf_mission_mcp/test_context_budget.py`

The compact default guide is 7 848 characters for a cap of 8 000, after FIX-MCP-REPLAY-FINDINGS raised the test margin from 7 600 to 7 900. One more sentence breaks the cap, and a response over the cap is cut.
Measure the sections of the compact default guide (characters each) and what the cap cuts when exceeded. Then either make room (shorten wording that repeats between sections, with no information lost) or move a section out of the default answer into one the model reads on demand. Do this together with ticket 01 of this lot, since both change the compact answers' size.
Test: a margin of at least 300 characters under the cap, so the test fails before the cap is hit; the chain budget (reference chain under 50 000) still holds. The standard profile keeps the full guide.

## Measured (2026-11-30, `develop` at df1298e5)

Compact default answer of `describe_authoring_guide`: 7 848 characters (compact JSON), for a cap of 8 000.

| part | characters |
|---|---|
| `start_here` (routing) | 715 |
| `guide`: preamble | 416 |
| `guide`: section `recipe` | 4 706 |
| `guide`: section `report-back` | 225 |
| `sections` (index of the 16 others) | 1 237 |
| `read_more` | 150 |

Over the cap, `capped` replaces the answer by `{truncated, head}`: the start of the JSON, so the end of the recipe (validate, build, inspect) and the whole index go first.

The preamble repeats `start_here` in the compact answer: "derive the concrete details, do not ask" is `start_here`'s "choose a sensible value and say so rather than ask". Chosen: the compact default answer leaves the preamble out (it stays in `section="all"` and in the standard profile).

Aside, not in this ticket: the section `combat-zone-vs-qra` read alone is 7 672 characters, 328 under the cap.

After: 7 436 characters (564 under the cap; the recipe grew 4 characters with ticket 02). The test keeps 300 characters of margin. Reference chain 45 291 → 43 484 characters, `more` chain 20 210 → 19 908.
