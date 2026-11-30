# Ready lots

[Back to the backlog](README.md)

Lots written up and ready to take.

### [FEAT-CLEAR-GROUND-COVERAGE](FEAT-CLEAR-GROUND-COVERAGE/PRD.md) · ⬜

Widen the shipped clear-ground catalogues to the places missions are built — round airfields, towns, road axes — under a weight ceiling per theatre. Needs a survey flown in DCS, so David's time; split from FIX-DEMO-VIDEO-FINDINGS (2026-10-23).

### [ENRICH-DEFAULT-PRESETS](ENRICH-DEFAULT-PRESETS/PRD.md) · ⬜

Broaden the shipped default radio presets, after phase 1 of the radio preset projection.

### [FEAT-LIVE-GAME-MASTER](FEAT-LIVE-GAME-MASTER/PRD.md) · ⬜

Claude acting in a running mission while the squadron flies — spawn, destroy, move convoys, radio messages — through the bridge, with an operator token and never raw Lua. Written up 2026-10-08 and decided by David: free by default, nothing shown when Claude plays red, text and SRS voice when it warns blue players; seven tickets, one of them in the bridge's repository.

### [POC-DCS-DYNAMIC-WEATHER](POC-DCS-DYNAMIC-WEATHER/PRD.md) · ⬜

Measure DCS's dynamic weather on our server before using it in persistent campaigns: does it change during a mission, do clients see the same, what a restart gives. A test mission flown by two clients on Privé 2; answers go to the DCS traps and the campaign page. Until then, persistent campaigns take the bot's real weather (David, 2026-11-17).

### [FEAT-MCP-EDIT-PROMPTS](FEAT-MCP-EDIT-PROMPTS/PRD.md) · ⬜

Phase 2 of the MCP prompts: prompts to edit an existing mission, one per kind of change (QRA, combat zone, JTAC, ground group, tanker...). Kept for later by David (2026-11-29); the list of families is in the lot.

### [FIX-MCP-LIST-CATALOG-COMPACT-CAP](FIX-MCP-LIST-CATALOG-COMPACT-CAP/PRD.md) · ⬜

In the compact profile `list_catalog` answers 7 921 characters with the response cut (77 actions, 8 228 raw, cap 8 000), already true on develop. Its own lot with two more tickets from the review of PR #1357: the guide recipe still keeps real values (Israel, Merkava), and the compact guide has only 100 characters of margin. Not implemented before David's go (2026-11-27).

### [FEAT-CAMPAIGN-SUPPLY-CONVOYS](FEAT-CAMPAIGN-SUPPLY-CONVOYS/PRD.md) · ⬜

Rex's remarks of 2026-11-29 on the Campagne server: a repair is a timer then a spawn in place, so a whole garrison comes back in minutes and on its wrecks. Three tickets: no respawn on wrecks, the factory shown as the lever of a cluster (a cut-off zone is never repaired), and supply convoys that drive in waves and can be stopped (David's go, 2026-11-30).

### [FIX-CAMPAIGN-BOMBER-CARPET](FIX-CAMPAIGN-BOMBER-CARPET/PRD.md) · ⬜

A bought bomber raid on Aleppo (B-1B, 24 Mk-84 released over 4.7 km of track) killed nothing, against the 100 m carpet that was set. Measure where the bombs fell, then make the raid hit the garrison, with guided weapons if needed (Rex, 2026-11-29).

### [FEAT-CAMPAIGN-AIR-THREAT](FEAT-CAMPAIGN-AIR-THREAT/PRD.md) · ⬜

Rex finds the red air threat harmless: the CAP does not come to the players and there are too few fighters. Find why and retune, then add light sweeps (Su-25 / L-39 with R-60M) that hunt A-10s and helicopters (2026-11-29).
