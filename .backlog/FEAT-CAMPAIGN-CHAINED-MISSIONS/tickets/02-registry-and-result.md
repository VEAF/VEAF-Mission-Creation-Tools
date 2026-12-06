# 02 — Campaign registry and mission result file

Status: ⬜ ready

First half of the chaining: what a finished mission leaves behind, and where the campaign keeps its history.

- A **campaign registry**, outside DCS, in the campaign folder: zones held, factories and depots destroyed, current sector, national capacity (ticket 04). It must stay **outside the server state**: an admin reset or a victory must not erase the history of the campaign.
- At the end of a mission the Lua writes a small **result file** (objectives met, zones held, factories destroyed). Decide: read that file (recommended) or read `persistent.state` in Python (a full Lua table, 200 KB to 1 MB); the result file is simpler to test.
- To read first: `veafCampaignPersistent.lua` (where to write the result), the save writer of the incremental save (two slots, completion keyword) so the result file follows the same "whole or absent" rule.

Done when: ending a mission leaves a result file that a Python reader parses into the registry, a reset or a victory leaves the registry intact, and a truncated result file is refused rather than half-read; tests cover both sides.
