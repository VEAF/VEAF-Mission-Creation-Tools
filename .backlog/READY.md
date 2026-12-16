# Ready lots

[Back to the backlog](README.md)

Lots written up and ready to take.

### [FEAT-SITAC-CONTROLLER-PROFILE](FEAT-SITAC-CONTROLLER-PROFILE/PRD.md) · ⬜

The map gets a « Contrôleur » profile between Pilote and Maître de jeu: the same data as a pilot, with the controlling tools, its own layers, and real time and radar on at opening. Nothing is taken from the pilots. Decided by David (2026-12-16).

### [FEAT-CAMPAIGN-CONVOY-OVERFLIGHT](FEAT-CAMPAIGN-CONVOY-OVERFLIGHT/PRD.md) · ⬜

A player who passes within 3 km of an enemy convoy, under 1,500 m above the ground, detects it for ten minutes: its vehicles show at their real position on the website map. Today a low pass detects the zones only. The in-game tasks menu lists the enemy convoys too. Decided by David (2026-12-16).

### [FEAT-SITAC-PILOT-SIDE-BY-SLOT](FEAT-SITAC-PILOT-SIDE-BY-SLOT/PRD.md) · ⬜

On a server's live map, a pilot in a red slot gets the red side's map instead of blue's: the bot gives his side by UCID, the website imposes it. Option B, decided by David (2026-12-16).

### [FIX-CONVERT-V5-CHANNEL](FIX-CONVERT-V5-CHANNEL/PRD.md) · ⬜

`convert-v5` run on The Channel Open Training (2026-12-15) silently dropped the QRA and a combat mission, kept dead code, enabled modules v5 never loaded, gave warbirds radio presets their radios cannot tune, and four smaller defects. Each fixed by hand in the Channel repository, which is the reference. Asked by David (2026-12-15).

### [CHORE-BUMP-AIEN-1-5](CHORE-BUMP-AIEN-1-5/PRD.md) · ⬜

Issue #1442: bump AIEN from 1.4.0191 to 1.5.0.0201 (on in seven Open Training missions), and drop the `hercules` entry of `vendored.yaml`, which watches a `Hercules_Cargo.lua` VMCT no longer ships. Decided by David (2026-12-15).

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
