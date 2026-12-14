# Ready lots

[Back to the backlog](README.md)

Lots written up and ready to take.

### [FEAT-SITAC-LIVE-ANY-MISSION](FEAT-SITAC-LIVE-ANY-MISSION/PRD.md) · ⬜

The SITAC's real time (radar, contact cards, transponder, BRAA, radio, actions) on any VEAF server running a VMCT mission, not only the campaign: the live feed moves out of `veafCampaign` into a module every mission loads, the bot serves it per server, the website gets a live map per server. Real time only, no `sitac` block (David, 2026-12-14). Starts by measuring the feed's cost on a full Open Training mission.

### [FEAT-SITAC-BRAA-ON-SHEET](FEAT-SITAC-BRAA-ON-SHEET/PRD.md) · ⬜

A contact's sheet on the SITAC lists the BRAA lines that touch it, each with a delete button, as the Radar panel's BRAA tab does. Asked by David (2026-12-14).

### [FEAT-SITAC-NATO-NAMES](FEAT-SITAC-NATO-NAMES/PRD.md) · ⬜

A table from DCS air defence types to their NATO names (« SA-11 Gadfly »), shown on the SITAC before the DCS type. Asked by David (2026-12-14).

### [FEAT-AWACS-EPLRS-IN-EDITOR](FEAT-AWACS-EPLRS-IN-EDITOR/PRD.md) · ⬜

An AWACS placed by hand in the Mission Editor may lack « EPLRS(on) », which David believes the F-16 and F/A-18 datalinks need. Measure it in game first; if confirmed, a known limitation and a warning from `mission build`. Spawned AWACS already have it. Asked by David (2026-12-14).

### [FEAT-SITAC-ATC-OWN-SIDE](FEAT-SITAC-ATC-OWN-SIDE/PRD.md) · ⬜

The controller's view of the SITAC shows only the selected side's airfields and their control zones (CTR, TMA…), not the enemy's. R, P and D areas stay visible to everyone (David, 2026-12-14). Asked by David (2026-12-14).

### [FEAT-WEB-RADIO-PTT-PER-RADIO](FEAT-WEB-RADIO-PTT-PER-RADIO/PRD.md) · ⬜

One push-to-talk key per radio in the website's live radio, set independently, instead of a single key on the selected radio. Asked by David (2026-12-14).

### [CHORE-CAMPAIGN-FOLLOWUPS-2026-12-14](CHORE-CAMPAIGN-FOLLOWUPS-2026-12-14/PRD.md) · ⬜

Four loose ends the control session found on 2026-12-14, noted by David's request: the runway data DCS mixes up, read by two mission scripts; `ROLE_CAMPAIGN_MAP` still offered (and preselected) in the website's admin lists; a CTLD FOB not registered as a troop zone; `veafTransportMission` troop zones that do not follow a change of side.

### [FEAT-CAMPAIGN-SITAC-WEAPONS](FEAT-CAMPAIGN-SITAC-WEAPONS/PRD.md) · ⬜

Missiles, bombs and rocket salvos (one icon per salvo) on the game master's real-time SITAC, and their impacts kept on a hideable layer for the running mission. Three tickets over VMCT, the bot plugin and the website; starts once FEAT-CAMPAIGN-SITAC-REALTIME is checked in game. Decided by David (2026-12-10, options a + b).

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
