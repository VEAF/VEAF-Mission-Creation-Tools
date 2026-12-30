# Ready lots

[Back to the backlog](README.md)

Lots written up and ready to take.

### [FIX-SITAC-LIVE-ZONE-STATICS](FIX-SITAC-LIVE-ZONE-STATICS/PRD.md) · ⬜

The static targets of a combat zone never show on the live map, to anybody: outside a campaign it reads the DCS groups only. Send those of the active zones, and make a training zone's targets known to both sides. Planned for the week of 2026-12-28 with VEAF/website-2026#356. Reported by David on Privé 1 (2026-12-21).

### [FEAT-SITAC-GROUND-CONTACTS](FEAT-SITAC-GROUND-CONTACTS/PRD.md) · ⬜

On an Open Training's live map, a ground target counts as detected only while an AI radar sees it: 22 targets went undetected under two attack helicopters. Use the campaigns' low-pass rule there too, add the aircraft with a targeting pod, and show a target no longer seen at its last known position, fading, in both. Planned for the week of 2026-12-28, after FIX-SITAC-LIVE-ZONE-STATICS. Reported by David on Privé 2 (2026-12-22).

### [FIX-CAMPAIGN-NAMES-AND-BRIEFING-SECTIONS](FIX-CAMPAIGN-NAMES-AND-BRIEFING-SECTIONS/PRD.md) · ⬜

A zone's `display_name` shows in the dossier but never in the game, and a persistent campaign's dossier drops the `intent`, `objectives` and `concept` sections of `briefing.yaml` without a word. Found rebuilding « Le Rameau d'Olivier »; asked by David (2026-12-21).

### [FIX-CAMPAIGN-NEXT-BRIEFING-REFRESH](FIX-CAMPAIGN-NEXT-BRIEFING-REFRESH/PRD.md) · ⬜

`campaign next` on an existing mission folder never rewrites the DCS briefing, so a change to `briefing.yaml` or to the campaign name stays out of the mission; it will warn when the briefing is stale and offer `--refresh-briefing`. Found while renaming the Israel campaign; asked by David (2026-12-21).

### [FIX-COMBATZONE-BUILDING-COMPLETION](FIX-COMBATZONE-BUILDING-COMPLETION/PRD.md) · ⬜

A combat zone whose six buildings are destroyed according to DCS never announced its end, nor did its operation. First a measurement in DCS of what a destroyed building answers (R66 of `DCS-SESSION-TODO.md`, no pilot needed), then the fix. Reported by Paluche and David on Privé 1 (2026-12-17).

### [FEAT-SITAC-RADAR-TRIANGULATION](FEAT-SITAC-RADAR-TRIANGULATION/PRD.md) · ⬜

Locate the enemy radars from the RWRs that hear them: an ellipse on the live map, smaller with more aircraft, wider angles and time, and a better bearing for the aircraft being tracked. Measurements in DCS first (needs a pilot in a cockpit), then an RWR simulated by the mission, then the pilots' real RWR as an option. Asked by David (2026-12-17).

### [FIX-DOC-REVIEW-CODE-DEFECTS](FIX-DOC-REVIEW-CODE-DEFECTS/PRD.md) · ⬜

Thirteen code defects, most of them found by the 6.43.0 doc review, where the doc now describes the code: `_move` speed in m/s, a QRA that never takes off without `enemy_coalitions`, `/weather fog` from the chat unchecked, the build freezing the aircraft catalogue, the updater installing `-rc1` blindly, and seven more. Asked by David (2026-12-08).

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

### [FEAT-CAMPAIGN-REX-FEEDBACK-2026-12-12](FEAT-CAMPAIGN-REX-FEEDBACK-2026-12-12/PRD.md) · ⬜

Rex's feedback after flying Oronte mission 1: a bought capture helicopter dies at once and blocks the next one (defect), enemy fighters spawning over the players, a harder enemy (Tor M2, Pantsir, fighters), friendly assault convoys leaving on their own, events (JTAC, convoy calling for support), civilian traffic, a friendly CAP going up on its own, the time left on every campaign timer (capture, rebuild, assault). Eight tickets; 01 first, the others for David to choose. Ticket 01 implemented (2026-12-13, VMCT #1483), waiting for its local in-game check; ticket 02 (no take-off from a field a player flies over) done and 08 (the time left, in game and in the sitac block) done in VMCT, its bot and website part left; 03 (a Tor M2 or a Pantsir in every red garrison, MiG-29S with R-77, one CAP per fighter, `Excellent` pilots) implemented, in review, then 07 in David's order; 04 to 06 wait for his word.

Since 2026-12-30: 04 and 05 approved by David (2026-12-14), to build; 01, 02, 03, 07 and 08 shipped, not checked in game ([untested-in-production](../docs/agents/untested-in-production.md)); 06 dropped.
