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

### [FIX-MCP-GUIDE-SECTION-MARGIN](FIX-MCP-GUIDE-SECTION-MARGIN/PRD.md) · ⬜

The compact guide section `combat-zone-vs-qra`, read alone, is 7 785 characters for a cap of 8 000: 215 characters of margin, one sentence from a silent cut. Found by the list_catalog lot, left out of it, noted at David's word (2026-11-30).

### [CHORE-BUMP-SKYNET-AND-CTLD](CHORE-BUMP-SKYNET-AND-CTLD/PRD.md) · ⬜

The vendored Skynet is still 3.5.0 while upstream is at 3.7.0, and CTLD is 2.1.0 against 2.1.1 — both open in the drift watch issue #1256 since 2026-11-30. Not a mechanical bump: 3.6.0 changes how the network wakes and how HARM defence behaves, so it owes an in-game check. Third ticket is the answer owed to Flogas, who released both versions, asked David about the VMCT integration on 2026-11-08 and has had no reply (noted 2026-12-03).

### [CHORE-SDB-MOD-REQUEST](CHORE-SDB-MOD-REQUEST/PRD.md) · ⬜

Rex asked twice (2026-11-22, 2026-12-02) for the Modern F-15E mod so the F-15E can carry GBU-39 SDBs on the campaign server. Measured 2026-12-03 in DCS 2.9.32.30490: one mod unit in a mission — a static object included — kills the join button for every client without the mod, and the SDBs only work in multiplayer with that object planted. Recommendation is no; the two tickets (record the DCS trap, answer Rex) hold either way.
