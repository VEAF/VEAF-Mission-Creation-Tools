# Ready lots

[Back to the backlog](README.md)

Lots written up and ready to take.

### [FEAT-CAMPAIGN-GAME-MASTER-TASKS](FEAT-CAMPAIGN-GAME-MASTER-TASKS/PRD.md) · ⬜

The game master posts tasks on the campaign board with a `_task` marker command: the existing kinds on the zone he names, a new `defend` kind, and free tasks on a group or a point with his own text, closed by the mission when it can judge, else by him. Five tickets, VMCT first, then the SITAC. Decided by David (2026-12-11, options a + b).

### [FEAT-CAMPAIGN-SITAC-ZONE-WAYPOINT](FEAT-CAMPAIGN-SITAC-ZONE-WAYPOINT/PRD.md) · ⬜

The zone's map label on the SITAC reads « WP2 - Minakh »: the waypoint number of the pilots' flight plan, already in the `sitac` block, before the name. Website only, one ticket. Asked by David (2026-12-11).

### [FEAT-CAMPAIGN-SITAC-CONTROLLER-ROLE](FEAT-CAMPAIGN-SITAC-CONTROLLER-ROLE/PRD.md) · ⬜

A website role « Contrôleur » (GCI and air traffic control): the advanced pilot's picture (his side and the enemy aircraft its radars detect) in real time, with the Radar layer, filtered by the bot so an undetected enemy never reaches him. Three tickets over VMCT, the bot plugin and the website; after SITAC-REALTIME and SITAC-ENEMY-AIRCRAFT. Decided by David (2026-12-11).

### [FEAT-CAMPAIGN-SITAC-RADAR-VECTORS](FEAT-CAMPAIGN-SITAC-RADAR-VECTORS/PRD.md) · ⬜

A controller's scope on the real-time SITAC, LotATC's interface without its radar simulation: heading, speed vector, trail, configurable data blocks, BRAA and bullseye, filters, track list, threat circles, fuel and weapons, SRS transponder; ground units show heading and speed in their popup. Ten tickets, website first, then VMCT and the bot for the new data; the transponder (ticket 11) moved to FEAT-CAMPAIGN-SITAC-CONTROLLER-CARD on 2026-12-12. Decided by David (2026-12-11).

### [FEAT-CAMPAIGN-SITAC-CONTROLLER-CARD](FEAT-CAMPAIGN-SITAC-CONTROLLER-CARD/PRD.md) · ⬜

The controller's contact card on the SITAC: the GCI asks a pilot for an IFF code and an IDENT, the icon lights up, and he fills in its card: callsign (a VEAF flights list managed in the website's admin, pre-filled from the DCS slot), mission, zone (a new « Zones » layer the controller draws, kept per campaign), report distance with a circle, coordinate format by aircraft type, private notes. Nothing is deleted at a respawn without the controller's answer. Takes in VEAF/website-2026#269 and ticket 11 of FEAT-CAMPAIGN-SITAC-RADAR-VECTORS; seven tickets over the SRS gateway, VMCT, the bot and the website, after FEAT-CAMPAIGN-SITAC-CONTROLLER-ROLE. Decided by David (2026-12-12).

### [FIX-CAMPAIGN-CONVOY-INTEL-REMINDER](FIX-CAMPAIGN-CONVOY-INTEL-REMINDER/PRD.md) · ⬜

An enemy column is reported once, at its departure: pilots who join later, or missed 20 s of text, never hear of it (Jisr al-Shughur, 2026-12-11). A reminder of the reported columns still on the road when a pilot takes a slot, and one alert to the side when an assault column comes within 15 km of its target. Decided by David (2026-12-11, options a + b).

### [FEAT-CAMPAIGN-SITAC-WEAPONS](FEAT-CAMPAIGN-SITAC-WEAPONS/PRD.md) · ⬜

Missiles, bombs and rocket salvos (one icon per salvo) on the game master's real-time SITAC, and their impacts kept on a hideable layer for the running mission. Three tickets over VMCT, the bot plugin and the website; starts once FEAT-CAMPAIGN-SITAC-REALTIME is checked in game. Decided by David (2026-12-10, options a + b).

### [FIX-CAMPAIGN-BOUGHT-FLIGHT-STUCK](FIX-CAMPAIGN-BOUGHT-FLIGHT-STUCK/PRD.md) · ⬜

A bought `bomber_alone` sat on Hatay's ground for good: DCS found no taxi path for the B-1B, and the take-off timeout skips the players' flights, so 600 credits were lost. Take away and refund a bought flight stuck on the ground, and start the bomber from a field it can taxi on, measured, else in the air. Decided by David (2026-12-10, options a + b).

### [FEAT-SITAC-AIRFIELD-DIAGRAMS](FEAT-SITAC-AIRFIELD-DIAGRAMS/PRD.md) · ⬜

Airfield diagrams on the SITAC, drawn in vector from DCS's own data at their exact place: runways, parking, frequencies, TACAN, ILS with its extended centreline. The capture kit dumps the runways, `veaf-build` writes one file per theatre, the website draws an « Aérodromes » layer. Real charts as images are left for later. Decided by David (2026-12-10, option a).

### [FEAT-CAMPAIGN-SITAC-WEATHER](FEAT-CAMPAIGN-SITAC-WEATHER/PRD.md) · ⬜

The SITAC shows the weather: a mission weather panel from what the website already receives from the bot, and each airfield's QNH, QFE, wind and temperature in its zone popup, computed by VMCT with the ATIS functions. Two tickets over VMCT and the website. Decided by David (2026-12-10, options a + b).

### [FEAT-CAMPAIGN-SITAC-ELEVATION](FEAT-CAMPAIGN-SITAC-ELEVATION/PRD.md) · ⬜

A height with every SITAC coordinate: altitude for aircraft, DCS terrain elevation for ground units, zones, wrecks and markpoints. A markpoint asks a new bot route for DCS's elevation, MGRS and lat/lon, and a click on any point of the map uses the same route (ticket 06 of FEAT-CAMPAIGN-SITAC-UNITS, moved here). Four tickets over VMCT, the bot plugin and the website. Asked by David (2026-12-10).

### [FEAT-CAMPAIGN-SITAC-LOSSES](FEAT-CAMPAIGN-SITAC-LOSSES/PRD.md) · ⬜

Keep the destroyed units on the SITAC, in grey, on a layer that can be hidden: garrison wrecks already kept by VMCT, convoy vehicles and aircraft recorded for the running mission. Enemy wrecks by detection (revealed zone or destroyed by a player). Three tickets over VMCT, the bot plugin and the website. Asked by David (2026-12-10).

### [FEAT-CAMPAIGN-SITAC-ENEMY-AIRCRAFT](FEAT-CAMPAIGN-SITAC-ENEMY-AIRCRAFT/PRD.md) · ⬜

The SITAC shows no enemy aircraft, not even to the game master. Send the enemy AI aircraft in the `units` list: all of them to the game master, the ones a players' side AWACS or EWR detects to the advanced pilot. Four tickets over VMCT, the bot plugin and the website. Decided by David (2026-12-10, options a + b).

### [FIX-CAMPAIGN-SITAC-SUPPORT-ORBIT](FIX-CAMPAIGN-SITAC-SUPPORT-ORBIT/PRD.md) · ⬜

The SITAC draws the tankers' and AWACS' Mission Editor orbit, cached once, while the SUPPORT module and the players' move markers send them elsewhere. Record the orbit `veafMove.moveTanker` gives and send that one. Reported by David (2026-12-10).

### [DOC-SCREENSHOTS-SITAC-RADIO](DOC-SCREENSHOTS-SITAC-RADIO/PRD.md) · ⬜

Add screenshots to the two pilot pages written for 6.43.0, the campaign map on veaf.org and the SRS radio in the browser, which are text only. Start from the screenshots David takes for the Discord announcement. Asked by David (2026-12-08).

### [DOC-LUA-API-REFERENCE-SECOND-HALF](DOC-LUA-API-REFERENCE-SECOND-HALF/PRD.md) · ⬜

Finish the review of LUA_API_REFERENCE from veafEventHandler to the end (50 listed corrections, examples that crash), write the Skynet and veafTransportMission sections, and fix five code defects the doc review found. Split from the 6.43.0 doc review by David (2026-12-08).

### [FIX-CAMPAIGN-BOMBER-OWN-BOMB](FIX-CAMPAIGN-BOMBER-OWN-BOMB/PRD.md) · ⬜

A campaign B-1B with GBU-38 was hit by its own bomb 6 s after its first releases, at 8 147 m, 28 km out (raid 5 of FIX-CAMPAIGN-RAID-EFFECTIVENESS, 2026-12-08). The cause is not known; split from that lot by David.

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

### [CHORE-CAMPAIGN-FOLLOWUPS-2026-12-07](CHORE-CAMPAIGN-FOLLOWUPS-2026-12-07/PRD.md) · ⬜

The loose ends of the evening of 2026-12-06: documentation links to `/latest/` after the release, the public campaign artifact, stale backlog statuses, in-game checks still owed, the Israel campaign questions. Two tickets.

### [FIX-DCS-CHECKS-2026-12-07](FIX-DCS-CHECKS-2026-12-07/PRD.md) · ⬜

What the in-game checks of 2026-12-07 found: an escort does not follow a group added by script (so the `-awacs` escort never joins), a CAP chases a leaving target far out of its zone with no watchdog order, a tanker moved by `veafMove` comes back in DCS's Tanker menu after 2.5 min instead of 1, an alias command drops `delayed` (`-cap fox3, delayed 30` spawns at once), a FARP laid around a landed helicopter is missing from its CTLD menu until it takes off, and an `Invisible FARP` resists explosions. Five tickets, all measured through the bridge.
