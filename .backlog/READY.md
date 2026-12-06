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

### [FEAT-CAMPAIGN-SUPPLY-STAGING](FEAT-CAMPAIGN-SUPPLY-STAGING/PRD.md) · ⬜

Nothing reappears in a campaign zone unseen, and a damaged factory repairs slowly. After the Al-Safira garrison came back by a timer under the strafing aircraft (2026-12-05): a zone that supplies itself gets a static, hot convoy and a two-minute warning to the players instead of a timer; the delay starts after a quiet period of 300 s and grows by 5 min per destroyed factory building; a destroyed building stays down 30 minutes, helicopters included; one rule (under fire, enemy convoy, enemy on the ground) decides whether a zone can be supplied, for the network, helicopters, crates and troops; `world.removeJunk` clears the wreck before a unit is brought back; once its 30 minutes are over, a helicopter is sent to rebuild a factory building even when the garrison is whole (David, 2026-12-06). Asked by David 2026-12-05; one PR.

### [FEAT-CAMPAIGN-SITAC-UNITS](FEAT-CAMPAIGN-SITAC-UNITS/PRD.md) · ⬜

The website map gets levels: visitor (the SITAC as it is today, the bot's `public` view brought to that parity), advanced pilot (the places and routes of the players' side units plus the enemy units the campaign already considers detected: a revealed zone's garrison and the convoys, no aircraft), game master (every unit, detected or not; actions such as smoke come later). Resources and supply routes by level too: blue only for visitor and advanced pilot (the advanced one adds the blue supply deliveries with their phase), both sides for the game master. Clicking a unit or a zone gives DCS's own coordinates, in DMS or MGRS (the MGRS string written by VMCT from `coord.LLtoMGRS`); clicking any point comes later, after a measure of DCS's conversion on David's PC. Three repositories in order: a `units` block in the `sitac` block (VMCT), three views in the bot plugin, a role ladder, a unit layer and click coordinates on the website page. Decided by David 2026-12-05 after the plugin's `public` view proved poorer than the SITAC.

### [FEAT-CAMPAIGN-SAVE-INCREMENTAL](FEAT-CAMPAIGN-SAVE-INCREMENTAL/PRD.md) · ⬜

The campaign save is written a little at a time, never in one frame. No size ceiling: a snapshot of the raw data is taken in memory at one instant, then drained a batch per tick into the file, which ends with a keyword saying it is whole; two slots written in turn (the older first) replace today's double write, so a kill during a save leaves the other whole; the reload and the bot take the newest complete slot. Measured 2026-12-06: the state is 853 KB, 90 % of it the destroyed scenery. Designed by David 2026-12-06; two tickets in two repositories (VMCT, the bot plugin).

### [FEAT-CAMPAIGN-SCENERY-SAVE](FEAT-CAMPAIGN-SCENERY-SAVE/PRD.md) · ⬜

The destroyed scenery (11 203 objects, 768 KB, 90 % of the campaign state) is written to a file of its own only when something falls, not every minute, with the same two slots and keyword as FEAT-CAMPAIGN-SAVE-INCREMENTAL; the state falls to about 85 KB. Noted for later by David 2026-12-06; questions to read first are in the PRD.
