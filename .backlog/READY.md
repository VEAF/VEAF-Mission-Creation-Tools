# Ready lots

[Back to the backlog](README.md)

Lots written up and ready to take.

### [FIX-FATCOW-FARP-NO-SERVICE](FIX-FATCOW-FARP-NO-SERVICE/PRD.md) · ⬜

The FARP a Fat Cow lays down gives no service while an enemy ground unit stands within 1.5 to 3 km: DCS makes it contested and the ground crew stops answering. Measured 2026-12-07 on the campaign mission through the bridge, with red CSAR ejected pilots (invisible, immortal) 158 m away; with `autoCapture(false)` the FARP stays blue and serves. The fix is in CTLD (ticket 02).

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

### [CHORE-CAMPAIGN-FOLLOWUPS-2026-12-07](CHORE-CAMPAIGN-FOLLOWUPS-2026-12-07/PRD.md) · ⬜

The loose ends of the evening of 2026-12-06: documentation links to `/latest/` after the release, the public campaign artifact, stale backlog statuses, in-game checks still owed, the Israel campaign questions. Two tickets.

### [FIX-CAMPAIGN-GROUP-LOSES-RADAR](FIX-CAMPAIGN-GROUP-LOSES-RADAR/PRD.md) · ⬜

The IRIS-T SLM site of waypoint 9 (Jisr al-Shughur) is saved without its radar and command post, so Skynet refuses it and it cannot engage (Rex, 2026-12-07; the slope was suspected, not the cause). `recordPlaced` drops units on concrete or near a building without a log line. Log each unit dropped with its reason, place again a group that lost a part it cannot do without, and repair the saved site on the server. Three tickets.

### [FIX-DCS-CHECKS-2026-12-07](FIX-DCS-CHECKS-2026-12-07/PRD.md) · ⬜

What the in-game checks of 2026-12-07 found: an escort does not follow a group added by script (so the `-awacs` escort never joins), a CAP chases a leaving target far out of its zone with no watchdog order, a tanker moved by `veafMove` comes back in DCS's Tanker menu after 2.5 min instead of 1, an alias command drops `delayed` (`-cap fox3, delayed 30` spawns at once), a FARP laid around a landed helicopter is missing from its CTLD menu until it takes off, and an `Invisible FARP` resists explosions. Five tickets, all measured through the bridge.

### [FEAT-CAMPAIGN-SITAC-REALTIME](FEAT-CAMPAIGN-SITAC-REALTIME/PRD.md) · ⬜

A "Real-time" switch for the game master on the website map: while it is on, the mission sends the players' aircraft every second and the ground units every 3 s to the bot, which serves them to the site; zones stay on the 60 s state file plus a push at each capture. On demand with a lease, so nothing runs when no game master looks. Three tickets: VMCT, the bot plugin, the website (David, 2026-12-07).

### [FEAT-CAMPAIGN-SITAC-PARITY](FEAT-CAMPAIGN-SITAC-PARITY/PRD.md) · ⬜

A real full-screen campaign map on the website, with a clean UI, carrying the 12 features the old SITAC had and the new one lost or half-kept (ruler, ranking and stats, cursor coordinates and formats, markpoints, settings, objectives, zoom labels, sortable tables, missions on the map, ejected pilots, freshness, language), and the convoy truck placed at the convoy's real progress for the game master or once detected (today always at two thirds of the line). The embedded view becomes a compact map. One repository (`VEAF/website-2026`), four tickets, mockup approved by David first (2026-12-07).
