# 02 — Campaign registry and mission result file

Status: ✅ done — shipped, not checked in game; closed 2026-12-30 (David: production is the test), what to look for is in [untested-in-production](../../../docs/agents/untested-in-production.md)

First half of the chaining: what a finished mission leaves behind, and where the campaign keeps its history.

- A **campaign registry**, outside DCS, in the campaign folder: zones held, factories and depots destroyed, current sector, national capacity (ticket 04). It must stay **outside the server state**: an admin reset or a victory must not erase the history of the campaign.
- At the end of a mission the Lua writes a small **result file** (objectives met, zones held, factories destroyed). Decide: read that file (recommended) or read `persistent.state` in Python (a full Lua table, 200 KB to 1 MB); the result file is simpler to test.
- To read first: `veafCampaignPersistent.lua` (where to write the result), the save writer of the incremental save (two slots, completion keyword) so the result file follows the same "whole or absent" rule.

Done when: ending a mission leaves a result file that a Python reader parses into the registry, a reset or a victory leaves the registry intact, and a truncated result file is refused rather than half-read; tests cover both sides.

Implemented 2026-12-06. Decisions: the Lua writes `persistent.result` (a Lua literal ending with `-- VEAF-RESULT-COMPLETE`) in the save's folder at a **victory or a defeat** (never at a reset, which is no end of mission and must not cover an unrecorded result); `campaign_manager/registry.py` reads it (a file without its keyword is refused) and keeps `campaign-registry.yaml` in the campaign folder. A save now also carries the mission number: the save of mission N is not applied to mission N+1 of the same campaign.

Flight check: end a mission by its objectives on a real server and check `persistent.result` is whole in `Saved Games\DCS\Missions\Saves\<campaign>`.
