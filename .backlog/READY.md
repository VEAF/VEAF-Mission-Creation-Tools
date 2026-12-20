# Ready lots

[Back to the backlog](README.md)

Lots written up and ready to take.

### [FIX-DOC-REVIEW-6-44-CLI](FIX-DOC-REVIEW-6-44-CLI/PRD.md) · ⬜

Messages, defaults and help of `veaf-tools` and `veaf-build` that the 6.44.0 doc review found wrong; the doc already describes what the code does. One mechanical PR.

### [FIX-DOC-REVIEW-6-44-LUA](FIX-DOC-REVIEW-6-44-LUA/PRD.md) · ⬜

`side` in an alias that fixes a country, and nine Lua bugs found while reviewing `LUA_API_REFERENCE` (lost victory message, carrier `start`, spawns without `country`, division by zero…). One fix and one test each.

### [FIX-MCP-PROMPT-NAMES](FIX-MCP-PROMPT-NAMES/PRD.md) · ⬜

The MCP prompts « Campagne persistante » and « Mission dynamique » are renamed « Campagne multi-missions » and « Campagne persistante », as the doc names them.

### [FIX-SITE-DOC-REVIEW-6-44](FIX-SITE-DOC-REVIEW-6-44/PRD.md) · ⬜

Radio hidden from listen-only members, no radio choice in the game master's timeshift, the recorder's auto-stop message, the Tacview retention written in the page, the live lease interval, the buffer named after the mission flying now. One PR on website-2026.

### [FEAT-CAMPAIGN-DIRECTED-OBJECTIVES](FEAT-CAMPAIGN-DIRECTED-OBJECTIVES/PRD.md) · ⬜

Red attacks a target the campaign chooses, under the rule that an automatic sortie never drains the stocks; then the objectives that need it: escort a humanitarian convoy, defend a refugee camp, military interdiction of a zone; plus `destroy_group` and « hold N minutes ». Six tickets, one PR, before the Israel campaign is written. Decided by David (2026-12-20).

### [FIX-COMBATZONE-BUILDING-COMPLETION](FIX-COMBATZONE-BUILDING-COMPLETION/PRD.md) · ⬜

A combat zone whose six buildings are destroyed according to DCS never announced its end, nor did its operation. First a measurement in DCS of what a destroyed building answers (R66 of `DCS-SESSION-TODO.md`, no pilot needed), then the fix. Reported by Paluche and David on Privé 1 (2026-12-17).

### [FEAT-SITAC-RADAR-TRIANGULATION](FEAT-SITAC-RADAR-TRIANGULATION/PRD.md) · ⬜

Locate the enemy radars from the RWRs that hear them: an ellipse on the live map, smaller with more aircraft, wider angles and time, and a better bearing for the aircraft being tracked. Measurements in DCS first (needs a pilot in a cockpit), then an RWR simulated by the mission, then the pilots' real RWR as an option. Asked by David (2026-12-17).

### [FIX-DOC-REVIEW-CODE-DEFECTS](FIX-DOC-REVIEW-CODE-DEFECTS/PRD.md) · ⬜

Twelve code defects the 6.43.0 doc review found, where the doc now describes the code: `_move` speed in m/s, a QRA that never takes off without `enemy_coalitions`, `/weather fog` from the chat unchecked, the build freezing the aircraft catalogue, the updater installing `-rc1` blindly, and seven more. Asked by David (2026-12-08).

### [DOC-SCREENSHOTS-SITAC-RADIO](DOC-SCREENSHOTS-SITAC-RADIO/PRD.md) · ⬜

Add screenshots to the two pilot pages written for 6.43.0, the campaign map on veaf.org and the SRS radio in the browser, which are text only. Start from the screenshots David takes for the Discord announcement. Asked by David (2026-12-08).

### [DOC-LUA-API-REFERENCE-SECOND-HALF](DOC-LUA-API-REFERENCE-SECOND-HALF/PRD.md) · ⬜

Finish the review of LUA_API_REFERENCE from veafEventHandler to the end (50 listed corrections, examples that crash), write the Skynet and veafTransportMission sections, and fix five code defects the doc review found. Split from the 6.43.0 doc review by David (2026-12-08).

### [FEAT-CLEAR-GROUND-COVERAGE](FEAT-CLEAR-GROUND-COVERAGE/PRD.md) · ⬜

Widen the shipped clear-ground catalogues to the places missions are built — round airfields, towns, road axes — under a weight ceiling per theatre. Needs a survey flown in DCS, so David's time; split from FIX-DEMO-VIDEO-FINDINGS (2026-10-23).

### [ENRICH-DEFAULT-PRESETS](ENRICH-DEFAULT-PRESETS/PRD.md) · ⬜

Broaden the shipped default radio presets, after phase 1 of the radio preset projection.

### [POC-DCS-DYNAMIC-WEATHER](POC-DCS-DYNAMIC-WEATHER/PRD.md) · ⬜

Measure DCS's dynamic weather on our server before using it in persistent campaigns: does it change during a mission, do clients see the same, what a restart gives. A test mission flown by two clients on Privé 2; answers go to the DCS traps and the campaign page. Until then, persistent campaigns take the bot's real weather (David, 2026-11-17).
