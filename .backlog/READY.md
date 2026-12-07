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

### [FEAT-CAMPAIGN-BOT-PLUGIN](FEAT-CAMPAIGN-BOT-PLUGIN/PRD.md) · ⬜

A DCSServerBot plugin serves the persistent-campaign map data (the `sitac` block of `persistent.state`, Foothold saves if cheap) through the bot's existing `/serverapi` REST API, so the VEAF website can draw the SITAC and gate it by Discord role itself (David, 2026-12-05). Replaces `foothold-sitac` as the data gateway once the website page lives. Four tickets in three repositories: the plugin in the bot fork, the Caddyfile lines in VEAF-Servers, the website page, an optional Foothold adapter.

### [FEAT-CAMPAIGN-SAVE-INCREMENTAL](FEAT-CAMPAIGN-SAVE-INCREMENTAL/PRD.md) · ⬜

The campaign save is written a little at a time, never in one frame. No size ceiling: a snapshot of the raw data is taken in memory at one instant, then drained a batch per tick into the file, which ends with a keyword saying it is whole; two slots written in turn (the older first) replace today's double write, so a kill during a save leaves the other whole; the reload and the bot take the newest complete slot. Measured 2026-12-06: the state is 853 KB, 90 % of it the destroyed scenery. Designed by David 2026-12-06; two tickets in two repositories (VMCT, the bot plugin).

### [CHORE-CAMPAIGN-FOLLOWUPS-2026-12-07](CHORE-CAMPAIGN-FOLLOWUPS-2026-12-07/PRD.md) · ⬜

The loose ends of the evening of 2026-12-06: documentation links to `/latest/` after the release, the public campaign artifact, stale backlog statuses, in-game checks still owed, the Israel campaign questions. Two tickets.

### [FIX-CAMPAIGN-SLOPE-AWARE-SITES](FIX-CAMPAIGN-SLOPE-AWARE-SITES/PRD.md) · ⬜

A SAM or artillery site is placed without looking at the slope, and the IRIS-T SLM on waypoint 9 of the Oronte campaign does not deploy on one (Rex, 2026-12-07). Measure what DCS tolerates per type, then check the slope at the candidate point and move the site to flat ground, never blocking a mission. Two tickets.

### [FIX-CAMPAIGN-GROUP-LOSES-RADAR](FIX-CAMPAIGN-GROUP-LOSES-RADAR/PRD.md) · ⬜

The IRIS-T SLM site of waypoint 9 (Jisr al-Shughur) is saved without its radar and command post, so Skynet refuses it and it cannot engage (Rex, 2026-12-07; the slope was suspected, not the cause). `recordPlaced` drops units on concrete or near a building without a log line. Log each unit dropped with its reason, place again a group that lost a part it cannot do without, and repair the saved site on the server. Three tickets.
