# Ready lots

[Back to the backlog](README.md)

Lots written up and ready to take.

### [FIX-CONVERT-V5-CHANNEL](FIX-CONVERT-V5-CHANNEL/PRD.md) · ⬜

`convert-v5` run on The Channel Open Training (2026-12-15) silently dropped the QRA and a combat mission, kept dead code, enabled modules v5 never loaded, gave warbirds radio presets their radios cannot tune, and four smaller defects. Each fixed by hand in the Channel repository, which is the reference. Asked by David (2026-12-15).

### [CHORE-BUMP-AIEN-1-5](CHORE-BUMP-AIEN-1-5/PRD.md) · ⬜

Issue #1442: bump AIEN from 1.4.0191 to 1.5.0.0201 (on in seven Open Training missions), and drop the `hercules` entry of `vendored.yaml`, which watches a `Hercules_Cargo.lua` VMCT no longer ships. Decided by David (2026-12-15).

### [FIX-DOC-REVIEW-CODE-DEFECTS](FIX-DOC-REVIEW-CODE-DEFECTS/PRD.md) · ⬜

Twelve code defects the 6.43.0 doc review found, where the doc now describes the code: `_move` speed in m/s, a QRA that never takes off without `enemy_coalitions`, `/weather fog` from the chat unchecked, the build freezing the aircraft catalogue, the updater installing `-rc1` blindly, and seven more. Asked by David (2026-12-08).

### [FEAT-SITAC-LIVE-ANY-MISSION](FEAT-SITAC-LIVE-ANY-MISSION/PRD.md) · ⬜

The SITAC's real time (radar, contact cards, transponder, BRAA, radio, actions) on any VEAF server running a VMCT mission, not only the campaign: the live feed moves out of `veafCampaign` into a module every mission loads, the bot serves it per server, the website gets a live map per server. Real time only, no `sitac` block (David, 2026-12-14). Starts by measuring the feed's cost on a full Open Training mission.

### [CHORE-CAMPAIGN-FOLLOWUPS-2026-12-14](CHORE-CAMPAIGN-FOLLOWUPS-2026-12-14/PRD.md) · ⬜

Four loose ends the control session found on 2026-12-14, noted by David's request: the runway data DCS mixes up, read by two mission scripts; `ROLE_CAMPAIGN_MAP` still offered (and preselected) in the website's admin lists; a CTLD FOB not registered as a troop zone; `veafTransportMission` troop zones that do not follow a change of side.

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
