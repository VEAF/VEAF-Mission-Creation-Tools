# 01 — `list_catalog` fits the compact cap

Status: ⬜ ready
Type: fix
Files: `src/python/veaf-tools/veaf_mission_mcp/` (`list_catalog` and the compact cap in `run_action`), `test/python/veaf_mission_mcp/test_context_budget.py` (or the file that holds the budget tests)

Measure first, in both profiles: the length of the `list_catalog` answer, whether `run_action` cuts it, and what the cut loses (which actions fall off the end).
Then make the compact answer fit under the cap without losing an action: shorter summaries in the compact profile (the catalogue summaries are already 60 characters in compact, check that rule still applies here), or a two-step answer (names first, a summary on demand), whichever the measure supports. The standard profile keeps its full answer.
Test: in compact, the `list_catalog` answer is under the cap and lists every action; a test fails when the action count grows past the cap, so the next added action cannot silently cut the list again.

## Measured (2026-11-30, `develop` at df1298e5)

Through the MCP server in process, as `test_context_budget.py` calls it (`server.mcp.call_tool`):

| profile | actions | answer sent | `structuredContent` copy | cut |
|---|---|---|---|---|
| standard | 77 | 14 588 | none | no (no cap) |
| compact | 77 | 7 921 | none | **no**: 79 characters under the 8 000 cap |

The two starting figures reconciled:
- **8 228** is `json.dumps(list, ensure_ascii=False)` with Python's default separators (`", "` and `": "`), four characters per action more than what the server sends (`to_text`, compact separators). The server sends 7 921, and 7 921 is the whole answer, not a cut one: the list was never cut on `develop` (same 7 921 at 955ede72, before PR #1357's fix).
- **8 751 / 15 500** (text plus structured copy) is not reproduced: since `structured_output=False` (8b5fea92) the server sends no structured copy. `json.dumps` with default separators and ASCII escapes gives 8 583 / 15 070, the nearest.

So nothing is lost today, but the next action (an entry is about 103 characters) cuts the list, silently, from its end.

Why the 60-character rule no longer suffices: 67 of the 77 compact summaries are at the limit already; the size now grows with the action count, about 103 characters an action, of which 25 are the JSON frame `{"name":"","summary":""},`.

Chosen: in the compact profile the listing is one object `{name: summary}`. The frame drops to 6 characters an action, 7 921 → 6 458 characters, with every name and every summary kept (no summary shortened, no second call). The standard profile keeps its list of `{name, summary}`.

After: 6 458 characters in compact (77 actions, none cut), 14 588 in standard (unchanged). Test `test_the_compact_catalogue_lists_every_action_under_the_ceiling_with_a_margin` fails 300 characters before the cap.
