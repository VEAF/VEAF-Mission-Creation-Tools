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

### [FIX-CAMPAIGN-BOMBER-CARPET](FIX-CAMPAIGN-BOMBER-CARPET/PRD.md) · ⬜

A bought bomber raid on Aleppo (B-1B, 24 Mk-84 released over 4.7 km of track) killed nothing, against the 100 m carpet that was set. Measure where the bombs fell, then make the raid hit the garrison, with guided weapons if needed (Rex, 2026-11-29).

### [FEAT-CAMPAIGN-AIR-THREAT](FEAT-CAMPAIGN-AIR-THREAT/PRD.md) · ⬜

Rex finds the red air threat harmless: the CAP does not come to the players and there are too few fighters. Find why and retune, then add light sweeps (Su-25 / L-39 with R-60M) that hunt A-10s and helicopters (2026-11-29).

### [FIX-MCP-GUIDE-SECTION-MARGIN](FIX-MCP-GUIDE-SECTION-MARGIN/PRD.md) · ⬜

The compact guide section `combat-zone-vs-qra`, read alone, is 7 785 characters for a cap of 8 000: 215 characters of margin, one sentence from a silent cut. Found by the list_catalog lot, left out of it, noted at David's word (2026-11-30).

### [FIX-CAMPAIGN-REX-FIELD-REPORTS](FIX-CAMPAIGN-REX-FIELD-REPORTS/PRD.md) · ⬜

Two of Rex's reports of 2026-11-29, qualified and decided on 2026-11-30: a zone garrison's vehicles wander and disperse when attacked (with a static option), and the waypoints of the dynamic slots of Abu al-Duhur, starting from what is ours and what is DCS's own airfield base.
