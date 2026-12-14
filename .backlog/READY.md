# Ready lots

[Back to the backlog](README.md)

Lots written up and ready to take.

### [FEAT-CAMPAIGN-SITAC-ACCESS](FEAT-CAMPAIGN-SITAC-ACCESS/PRD.md) · ⬜

The SITAC and the radio give, server by server, what the mission gives in DCS: a campaign is private when its DCS server has a password (cadets and members are its base pilots), public otherwise (every logged-in account); the base pilot sees the F10 picture in real time and buys from the shop, the level above comes from the Discord roles by the in-game table (`veafpilots`), the game master does everything; real time costs one bot read per campaign, not per viewer. Six tickets over the bot, VMCT and the website (David, 2026-12-14).

### [FEAT-CAMPAIGN-SITAC-WEAPONS](FEAT-CAMPAIGN-SITAC-WEAPONS/PRD.md) · ⬜

Missiles, bombs and rocket salvos (one icon per salvo) on the game master's real-time SITAC, and their impacts kept on a hideable layer for the running mission. Three tickets over VMCT, the bot plugin and the website; starts once FEAT-CAMPAIGN-SITAC-REALTIME is checked in game. Decided by David (2026-12-10, options a + b).

### [FEAT-SITAC-AIRFIELD-DIAGRAMS](FEAT-SITAC-AIRFIELD-DIAGRAMS/PRD.md) · ⬜

Airfield diagrams on the SITAC, drawn in vector from DCS's own data at their exact place: runways, parking, frequencies, TACAN, ILS with its extended centreline. The capture kit dumps the runways, `veaf-build` writes one file per theatre, the website draws an « Aérodromes » layer. Real charts as images are left for later. Decided by David (2026-12-10, option a).

### [FEAT-CAMPAIGN-SITAC-ELEVATION](FEAT-CAMPAIGN-SITAC-ELEVATION/PRD.md) · ⬜

A height with every SITAC coordinate: altitude for aircraft, DCS terrain elevation for ground units, zones, wrecks and markpoints. A markpoint asks a new bot route for DCS's elevation, MGRS and lat/lon, and a click on any point of the map uses the same route (ticket 06 of FEAT-CAMPAIGN-SITAC-UNITS, moved here). Four tickets over VMCT, the bot plugin and the website. Asked by David (2026-12-10).

### [DOC-SCREENSHOTS-SITAC-RADIO](DOC-SCREENSHOTS-SITAC-RADIO/PRD.md) · ⬜

Add screenshots to the two pilot pages written for 6.43.0, the campaign map on veaf.org and the SRS radio in the browser, which are text only. Start from the screenshots David takes for the Discord announcement. Asked by David (2026-12-08).

### [DOC-LUA-API-REFERENCE-SECOND-HALF](DOC-LUA-API-REFERENCE-SECOND-HALF/PRD.md) · ⬜

Finish the review of LUA_API_REFERENCE from veafEventHandler to the end (50 listed corrections, examples that crash), write the Skynet and veafTransportMission sections, and fix five code defects the doc review found. Split from the 6.43.0 doc review by David (2026-12-08).

### [FEAT-CLEAR-GROUND-COVERAGE](FEAT-CLEAR-GROUND-COVERAGE/PRD.md) · ⬜

Widen the shipped clear-ground catalogues to the places missions are built — round airfields, towns, road axes — under a weight ceiling per theatre. Needs a survey flown in DCS, so David's time; split from FIX-DEMO-VIDEO-FINDINGS (2026-10-23).

### [ENRICH-DEFAULT-PRESETS](ENRICH-DEFAULT-PRESETS/PRD.md) · ⬜

Broaden the shipped default radio presets, after phase 1 of the radio preset projection.

### [FEAT-LIVE-GAME-MASTER](FEAT-LIVE-GAME-MASTER/PRD.md) · ⬜

Claude acting in a running mission while the squadron flies — spawn, destroy, move convoys, radio messages — through the bridge, with an operator token and never raw Lua. Written up 2026-10-08 and decided by David: free by default, nothing shown when Claude plays red, text and SRS voice when it warns blue players; seven tickets, one of them in the bridge's repository.

### [POC-DCS-DYNAMIC-WEATHER](POC-DCS-DYNAMIC-WEATHER/PRD.md) · ⬜

Measure DCS's dynamic weather on our server before using it in persistent campaigns: does it change during a mission, do clients see the same, what a restart gives. A test mission flown by two clients on Privé 2; answers go to the DCS traps and the campaign page. Until then, persistent campaigns take the bot's real weather (David, 2026-11-17).
