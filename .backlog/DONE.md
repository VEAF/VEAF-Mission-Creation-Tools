# Done lots

[Back to the backlog](README.md)

Closed lots still on disk; each moves to the archive three days after it closed.

## ✅ Done

### [FIX-OPEN-TRAINING-ALIGNMENT](FIX-OPEN-TRAINING-ALIGNMENT/PRD.md) · ✅

A combat zone menu renamed by the mission (`radio_menu_name`) keeps its place at the top of the VEAF menu: on the Germany Open Training it sorted at Z, on page 2. `validate` warns on assets shown to both sides and on `veaf.Diagnostics` left on, two things some Open Trainings had missed. Needs the missions rebuilt. Not checked in game ([untested-in-production](../docs/agents/untested-in-production.md)).

### [FIX-DELAYED-MARKER-LEVEL](FIX-DELAYED-MARKER-LEVEL/PRD.md) · ✅

A marker command put off (`-armor!600`, `delayed`) or repeated (`repeat`) keeps its author's level: the marker that names him is removed at once, so every secured one was refused later on a server with security on. The pilot guide explains the syntax. Needs the missions rebuilt. Not checked in game ([untested-in-production](../docs/agents/untested-in-production.md)).

### [DOC-SCREENSHOTS-SITAC-RADIO](DOC-SCREENSHOTS-SITAC-RADIO/PRD.md) · ✅

Screenshots for the pilot pages that were text only: the campaign map, the map for controllers and game masters, the web radio. All taken on a local build of the website with invented pilots. Asked by David (2026-12-08).

### [FEAT-CAMPAIGN-SAYS-SO](FEAT-CAMPAIGN-SAYS-SO/PRD.md) · ✅

The mission tells the bot which campaign it runs, or that it runs none, so the site's servers page shows the right map icon by itself instead of a box ticked by hand (VEAF/website-2026#356; bot 46, site 373). Needs the missions rebuilt. Not checked in game ([untested-in-production](../docs/agents/untested-in-production.md)).

### [FEAT-CAMPAIGN-REX-FEEDBACK-2026-12-12](FEAT-CAMPAIGN-REX-FEEDBACK-2026-12-12/PRD.md) · ✅

What Rex asked for after flying Oronte mission 1. The last two of its eight tickets: the players' side's assault convoys leave on their own when `attacks` lists it, with a task to escort them (04); a friendly convoy under fire calls for support, and a JTAC drone joins the players who attack a zone (05). Shipped before: the capture helicopter's refund, no take-off under a player's guns, a harder enemy, the friendly CAP, the time left on every timer; the civilian traffic was dropped. Not checked in game ([untested-in-production](../docs/agents/untested-in-production.md)).

### [CHORE-VENDOR-CTLD-2-3-0](CHORE-VENDOR-CTLD-2-3-0/PRD.md) · ✅

CTLD `2.3.0` vendored: « Parachute All » below the minimum altitude no longer freezes the server, a crate section can be hidden from the menu (`hiddenCrateSections`), and a troop template says where its group goes once on the ground (`dropOrder`). Catalogue `2.7.0` → `2.8.0`; no VMCT script to adapt (2026-12-30).

### [FIX-DOC-REVIEW-CODE-DEFECTS](FIX-DOC-REVIEW-CODE-DEFECTS/PRD.md) · ✅

Thirteen code defects, most of them found by the 6.43.0 doc review: a QRA without `enemy_coalitions` takes off, `/weather fog` from the chat needs the menu's level, the updater compares `-rc1`, the build creates the aircraft catalogues empty, `/carrier CVN-71` finds its ship, and eight more. Asked by David (2026-12-08).

### [FEAT-SITAC-GROUND-CONTACTS](FEAT-SITAC-GROUND-CONTACTS/PRD.md) · ✅

One detection rule for the web map in every mission: a low pass, a CTLD JTAC, or a targeting pod held in range for 60 s (up to twice the aircraft's height, 15 km at most). A ground target lost from sight stays at its last known position until its time runs out, and starts again when it is seen again. The bot serves the position and its age (DCSServerBot #45); fading it is the website's (website-2026 #362). Not checked in game: see `docs/agents/untested-in-production.md`.

### [FIX-CAMPAIGN-NAMES-AND-BRIEFING-SECTIONS](FIX-CAMPAIGN-NAMES-AND-BRIEFING-SECTIONS/PRD.md) · ✅

A zone's `display_name` shows in the game as in the dossier: F10 map, Campaign menu, messages, and `label` in the `sitac` block, which the website does not read yet; `name` stays the key. A persistent campaign's dossier shows `intent`, `objectives` and `concept`, and `campaign validate` warns about what it does not show (2026-12-30).

### [FIX-CAMPAIGN-NEXT-BRIEFING-REFRESH](FIX-CAMPAIGN-NEXT-BRIEFING-REFRESH/PRD.md) · ✅

`campaign next` warns when the DCS briefing it keeps is no longer what `briefing.yaml` gives, and `--refresh-briefing` writes it again (2026-12-30).

### [FIX-REVIEW-ISSUES-2026-12-28](FIX-REVIEW-ISSUES-2026-12-28/PRD.md) · ✅

Six defects of the automatic code review (#1561 to #1565, #1572): the transport menu that piled up in French, the CH-47F's FM presets, the labels of a recon shot of statics, the carrier's obstruction message, the SUPPORT module silent on an asset it does not hold, and `_cas` with a `side` and a `country` that disagree. Approved on 2026-12-30.

### [FIX-SKYNET-OFF-SPAWN-AND-SCRIPTED-FARP](FIX-SKYNET-OFF-SPAWN-AND-SCRIPTED-FARP/PRD.md) · ✅

A SAM that appears in a Skynet network switched off by a script takes the state its neighbours were left in, instead of staying dark for good (#1556); a FARP a script asks for is built even when no clear ground is found for its escort, instead of being refused with nobody to read it (#1557). Reported by Sharko (2026-12-30).

### [FIX-CAMPAIGN-RESTART-STOCKS](FIX-CAMPAIGN-RESTART-STOCKS/PRD.md) · ✅

A restarted campaign keeps the weapons aboard an aircraft, back in the warehouse they were loaded from, and pays a supply convoy on the road back once instead of twice, without adding its vehicles to the reserve (#1566, #1567). Older saves load as they are. Approved on 2026-12-30.

### [FIX-SITAC-LIVE-ZONE-STATICS](FIX-SITAC-LIVE-ZONE-STATICS/PRD.md) · ✅

The static targets of the active combat zones show on the live map of a server, and a training zone's targets are known to both sides without a radar; an airfield above the clouds' base no longer gets a negative cloud base (issue 1571). Not checked in game; the missions must be rebuilt (2026-12-30).

### [FIX-CAMPAIGN-POSITIONS-AND-SPARE](FIX-CAMPAIGN-POSITIONS-AND-SPARE/PRD.md) · ✅

A persistent campaign aims its bombers, logs its impacts and drops the shop's smoke where the garrison's vehicles are now, not where they were drawn (#1568); the F10 map no longer searches the supply network again at every beat (#1569); a zone to spare is a constraint, neither announced as met nor able to win the mission alone (#1570). Approved on 2026-12-30.

### [DOC-REMOTE-AND-COMPARE](DOC-REMOTE-AND-COMPARE/PRD.md) · ✅

A page for `veafRemote` (the chat commands, and how to add one), and a section on comparing two versions of a mission with `mission extract`, which replaces the v5 Lua normalizers: the last two subjects the 2023 documentation issues asked for (2026-12-30).

### [FIX-ATIS-CAVOK](FIX-ATIS-CAVOK/PRD.md) · ✅

The ATIS and the slot welcome brief say CAVOK under a clear sky too, with 10 km of visibility, no precipitation and no dust, and the line no longer repeats itself. The campaign's `sitac` block does not change. Reported from VEAF-Academy; asked by David (2026-12-27).

### [FIX-CAMPAIGN-VALIDATE-BOOM-WARNING](FIX-CAMPAIGN-VALIDATE-BOOM-WARNING/PRD.md) · ✅

`campaign validate` no longer warns `no_boom_tanker` for A-10C II, which the build fits with the probe adapter; the `strike_radius` comment in `veafCampaign.lua` says what the code does. Found by the 6.45.0 doc review (#1548); asked by David (2026-12-21).

### [FIX-CAMPAIGN-RADIO-REAR-BASES](FIX-CAMPAIGN-RADIO-REAR-BASES/PRD.md) · ✅

`campaign next` gives the players' rear bases outside the zones a VHF channel after the zones' airfields (Akrotiri in the Israel campaign, checked on a copy: the same file as the hand edit), drops the last VEAF flights of a full radio and names them. `add_air_group` reads a callsign family after a role word (« AWACS Magic » is `Magic11`, no longer `Overlord11`), and `campaign validate` warns on a support callsign that is not the family its name says; the Oronte template still carries `Overlord11` until it is fixed and redeployed.

### [FIX-CAMPAIGN-DIRECTED-FOLLOWUPS](FIX-CAMPAIGN-DIRECTED-FOLLOWUPS/PRD.md) · ✅

Four defects the simulator found on the Israel campaign, fixed in one PR (#1546): an automatic raid never targets a civilian site; an unpaid raid is looked at again after `bombers.retry_seconds`; a failed objective is counted failed and the persistent campaign goes on (David's choice (b), 2026-12-20); a directed attack stops once its target's objectives are settled. The Israel campaign file switches its red bombers back on once merged.

### [FIX-DOC-REVIEW-6-44-LUA](FIX-DOC-REVIEW-6-44-LUA/PRD.md) · ✅

`side` in an alias that fixes a country, nine Lua bugs found while reviewing `LUA_API_REFERENCE`, and `_teleport` refusing a group with a player in it (guard without DCS test, David 2026-12-21).

### [FIX-MCP-PROMPT-NAMES](FIX-MCP-PROMPT-NAMES/PRD.md) · ✅

The MCP prompts « Campagne persistante » and « Mission dynamique » are renamed « Campagne multi-missions » and « Campagne persistante », as the doc names them; their names (`campagne_persistante`, `mission_dynamique`) stay, so a client that kept one gets the same prompt.

### [FIX-DOC-REVIEW-6-44-CLI](FIX-DOC-REVIEW-6-44-CLI/PRD.md) · ✅

Messages, defaults and help of `veaf-tools` and `veaf-build` that the 6.44.0 doc review found wrong; the doc already describes what the code does. Fixed in one PR: each fix with its test and its doc page.

### [FIX-SITE-DOC-REVIEW-6-44](FIX-SITE-DOC-REVIEW-6-44/PRD.md) · ✅

Radio hidden from listen-only members, no radio choice in the game master's timeshift, the recorder's auto-stop message, the Tacview retention written in the page, the live lease interval, the buffer named after the mission flying now. One PR on website-2026.

### [FEAT-REPLAYS-ONE-PAGE](FEAT-REPLAYS-ONE-PAGE/PRD.md) · ✅

One Replays page on the site with three tabs: the Tacview files, the SITAC recordings, and both grouped by mission run. The old SITAC recordings address redirects. Asked by David on 2026-12-20; one PR on website-2026.

### [FEAT-SITAC-REPLAY-LIVE-TOOLS](FEAT-SITAC-REPLAY-LIVE-TOOLS/PRD.md) · ✅

The replay of a SITAC recording gets the live map's tools, read-only: the radar (speed vector, trail, label), the contact sheet, follow a pilot, BRAA, the Radar panel, fuel and Winchester alerts, notes and control zones, point coordinates, the profile menu. Asked by David on 2026-12-20; one PR on website-2026.

### [FEAT-RADIO-RECORDING-REPLAY](FEAT-RADIO-RECORDING-REPLAY/PRD.md) · ✅

Record every SRS transmission of a server in the gateway, then replay a past flight on the SITAC with its radios. The radios in the Tacview file are proposed on VEAF/VEAF-Servers#59, where the replays are indexed. The rules on recording voices (switch, notice, retention) were confirmed by David on 2026-12-18. Asked by David (2026-12-17). Recording is in VEAF/VEAF-SRS-Gateway#11 (open, off on every server); the players' page is written; the replay on the SITAC (ticket 02) waits for VEAF/VEAF-Servers#59.

### [FEAT-PRA-DEFAULT](FEAT-PRA-DEFAULT/PRD.md) · ✅

The A-10C II « Probe Refuelling Adapter » (DCS 2.9.34) ticked by the build on every A-10C II, the Mission Editor's and the injected templates, unless `mission.probe_refueling_adapter: false`. Asked by David (2026-12-19). Whether DCS still allows a boom tanker with the adapter is not measured.

### [PERF-SITAC-MAP-RENDERING](PERF-SITAC-MAP-RENDERING/PRD.md) · ✅

The map of veaf.org draws only what changed: a live update takes 15 to 20 ms of browser work instead of 109 to 165, with no task over 50 ms. Asked by David and deployed on 2026-12-17 (VEAF/website-2026#324); closed on 2026-12-18 after his eye on his own screen.

### [FEAT-SITAC-CARD-COMMON-SETTINGS](FEAT-SITAC-CARD-COMMON-SETTINGS/PRD.md) · ✅

A controller sets the report distance, the coordinate format and the report circle of all the contact cards at once, for the aircraft on the map and those that arrive later. The setting is their own, in their browser; a card set by hand keeps its value. Deployed on 2026-12-17 (VEAF/website-2026#323) and seen working by David the same evening; closed on 2026-12-18.

### [CHORE-REMOVE-AIEN](CHORE-REMOVE-AIEN/PRD.md) · ✅

AIEN leaves VMCT: loaded without being started it did little, and started it works against the VEAF modules. Asked by David and done on 2026-12-17; the ten missions that load it lose it when they are rebuilt.

### [CHORE-BUMP-AIEN-1-5](CHORE-BUMP-AIEN-1-5/PRD.md) · ✅

Issue #1442: AIEN went to upstream 1.5.0.0201, and the drift watch stopped watching Hercules. Superseded the same day by CHORE-REMOVE-AIEN, 2026-12-17.

### [FIX-CONVERT-V5-CHANNEL](FIX-CONVERT-V5-CHANNEL/PRD.md) · ✅

`convert v5` dropped or changed nine things on The Channel Open Training without saying so, two of them gameplay (the QRA and the combat mission). Each is now converted or named in the report; done on 2026-12-17.

### [DOC-SITAC-MAP](DOC-SITAC-MAP/PRD.md) · ✅

The map of veaf.org (SITAC) documented as it is today: `site-map` covers a campaign's map and the live map of any server for the pilot, a new page `pilot/map-controller` teaches controllers and game masters step by step, and the mission maker's `GUIDE` keeps only its own facts. Merged on 2026-12-15 (VMCT #1515).

### [CHORE-CAMPAIGN-FOLLOWUPS-2026-12-14](CHORE-CAMPAIGN-FOLLOWUPS-2026-12-14/PRD.md) · ✅

Four loose ends of the campaign found on 2026-12-14. The ATIS names each runway of a multi-runway field on its own data and the campaign measures every runway between its spawn points (VMCT #1511); `ROLE_CAMPAIGN_MAP` is marked obsolete in the website admin (VEAF/website-2026#307); the CTLD troop menu follows a new FOB and an airfield that changes sides (VEAF/CTLD#375, released in CTLD 2.2.2 and vendored). Closed 2026-12-15.

### [FEAT-AWACS-EPLRS-IN-EDITOR](FEAT-AWACS-EPLRS-IN-EDITOR/PRD.md) · ✅

An AWACS placed by hand in the Mission Editor without « EPLRS(on) » sends nothing to the F-16C and F/A-18C datalinks: measured by David on DCS 2.9.33.31054 (2026-12-15). `mission build` and `mission validate` now warn on such a group, a known limitation records it, and the MCP `add_air_group` writes EPLRS on (VMCT #1510, merged 2026-12-15). The campaign's « AWACS Magic » got the action by hand and was redeployed the same day.

### [FEAT-CAMPAIGN-SITAC-ENEMY-AIRCRAFT](FEAT-CAMPAIGN-SITAC-ENEMY-AIRCRAFT/PRD.md) · ✅

The SITAC shows no enemy aircraft, not even to the game master. Send the enemy AI aircraft in the `units` list: all of them to the game master, the ones a players' side AWACS or EWR detects to the advanced pilot. Four tickets over VMCT, the bot plugin and the website. Decided by David (2026-12-10, options a + b). VMCT tickets 01 and 02 under way (2026-12-12); 03 (bot) and 04 (website) follow from the record format they fix.

### [FEAT-CAMPAIGN-SITAC-WEATHER](FEAT-CAMPAIGN-SITAC-WEATHER/PRD.md) · ✅

The SITAC shows the weather the mission's ATIS gives: each airfield's popup has its QNH, QFE, wind, runway in service and clouds (AGL), and the « Météo » panel reads only the mission's ATIS weather, clouds in MSL. A preset's cloud base is clamped to the range DCS gives it (a `base = 0` written by the blank mission had put the clouds at -1000 ft AGL), the open popup survives the refreshes without blinking. Five tickets across VMCT, the bot fork and the website, all deployed and checked by David on 2026-12-12.

### [FIX-MCP-GUIDE-SECTION-MARGIN](FIX-MCP-GUIDE-SECTION-MARGIN/PRD.md) · ✅

In the compact profile, every guide section read alone is now at least 300 characters under the 8 000 cap, and a test fails before a sentence added later makes it otherwise. Measured 2026-12-12: `combat-zone-vs-qra` had 215 of margin (now 399, two repeated sentences removed) and `checklist` was 13 975 characters, over the cap, so its end was cut: it is now three sections, `checklist`, `checklist-campaign` and `checklist-content`, with no text lost. The standard profile keeps the whole guide.

### [FEAT-CAMPAIGN-SITAC-ZONE-WAYPOINT](FEAT-CAMPAIGN-SITAC-ZONE-WAYPOINT/PRD.md) · ✅

The zone's map label on the SITAC reads « WP2 - Minakh »: the waypoint number of the pilots' flight plan, already in the `sitac` block, before the name. Website only, one ticket. Asked by David (2026-12-11). Merged in VEAF/website-2026#272 on 2026-12-12.

### [FEAT-CAMPAIGN-BOT-PLUGIN](FEAT-CAMPAIGN-BOT-PLUGIN/PRD.md) · ✅

A DCSServerBot plugin serves the persistent-campaign map data (the `sitac` block of `persistent.state`, Foothold saves if cheap) through the bot's existing `/serverapi` REST API, so the VEAF website can draw the SITAC and gate it by Discord role itself (David, 2026-12-05). Replaces `foothold-sitac` as the data gateway once the website page lives. Four tickets in three repositories: the plugin in the bot fork, the Caddyfile lines in VEAF-Servers, the website page, an optional Foothold adapter. Tickets 01 to 03 merged (VEAF/DCSServerBot#4, VEAF/VEAF-Servers#49, VEAF/website-2026#227); ticket 04, the Foothold adapter, dropped by David on 2026-12-12.

### [FEAT-CAMPAIGN-SITAC-UNITS](FEAT-CAMPAIGN-SITAC-UNITS/PRD.md) · ✅

The website map gets levels: visitor (the SITAC as it is today, the bot's `public` view brought to that parity), advanced pilot (the places and routes of the players' side units plus the enemy units the campaign already considers detected: a revealed zone's garrison and the convoys, no aircraft), game master (every unit, detected or not; actions such as smoke come later). Resources and supply routes by level too: blue only for visitor and advanced pilot (the advanced one adds the blue supply deliveries with their phase), both sides for the game master. Clicking a unit or a zone gives DCS's own coordinates, in DMS or MGRS (the MGRS string written by VMCT from `coord.LLtoMGRS`); clicking any point comes later, after a measure of DCS's conversion on David's PC. Three repositories in order: a `units` block in the `sitac` block (VMCT), three views in the bot plugin, a role ladder, a unit layer and click coordinates on the website page. Decided by David 2026-12-05 after the plugin's `public` view proved poorer than the SITAC. Tickets 01 to 05 and 07 merged (VMCT #1407 and #1410, VEAF/DCSServerBot#5, VEAF/website-2026#237); ticket 06, clicking any point, moved to FEAT-CAMPAIGN-SITAC-ELEVATION on 2026-12-12.

### [FEAT-CAMPAIGN-SITAC-REALTIME](FEAT-CAMPAIGN-SITAC-REALTIME/PRD.md) · ✅

A "Real-time" switch for the game master on the website map: while it is on, the mission sends the players' aircraft every second and the ground units every 3 s to the bot, which serves them to the site; zones stay on the 60 s state file plus a push at each capture. On demand with a lease, so nothing runs when no game master looks (David, 2026-12-07). All three tickets built: VMCT #1446 and VEAF/DCSServerBot#7 merged, the website VEAF/website-2026#258. Waits for the deployment (site, bot, campaign mission rebuilt) and David's sight of the aircraft moving every second. Checked in game by David on 2026-12-12.

### [FEAT-CAMPAIGN-SITAC-UNIT-ICONS](FEAT-CAMPAIGN-SITAC-UNIT-ICONS/PRD.md) · ✅

One icon per unit family on the campaign map (David, 2026-12-08): the mission writes each unit's `role` (`sam`, `aaa`, `heavy_armor`, `light_vehicle`, `infantry`, `other`) from its DCS attributes, the bot passes it to the advanced pilot, the site draws the icon. Three PRs merged on 2026-12-08; David checks the icons once the site is redeployed, the bot updated and the mission rebuilt. Checked on the map by David on 2026-12-12.

### [CHORE-VENDOR-CTLD-2-2-1](CHORE-VENDOR-CTLD-2-2-1/PRD.md) · ✅

CTLD `2.2.1` vendored for 6.43.0, with the Fat Cow FARP that keeps serving with an enemy near it (VEAF/CTLD#361), JTAC target selection and the 9-line sheet; and 2.2.0's troops (`troopSkill`, `Excellent` by default; ParaSim parachute; a march with mortar and JTAC). Catalogue `2.5.0` → `2.7.0`.

### [FEAT-CAMPAIGN-SITAC-PARITY](FEAT-CAMPAIGN-SITAC-PARITY/PRD.md) · ✅

A real full-screen campaign map on the website, with a clean UI, carrying the 12 features the old SITAC had and the new one lost or half-kept (ruler, ranking and stats, cursor coordinates and formats, markpoints, settings, objectives, zoom labels, sortable tables, missions on the map, ejected pilots, freshness, language), and the convoy truck placed at the convoy's real progress for the game master or once detected (today always at two thirds of the line). The embedded view becomes a compact map. One repository (`VEAF/website-2026`), four tickets, mockup approved by David first (2026-12-07). Merged in VEAF/website-2026#252; VMCT names each convoy's group in the `sitac` block (#1449). Ticket 05 (David, 2026-12-07): sleeping zones seen at a glance, and why a zone is awake for the game master; VMCT merged in #1447, the website in VEAF/website-2026#254; checked by David on 2026-12-08.

### [FIX-CAMPAIGN-RAID-EFFECTIVENESS](FIX-CAMPAIGN-RAID-EFFECTIVENESS/PRD.md) · ✅

The two bomber raids the Oronte players bought on 2026-12-07 hit nothing: flights taxied from the parking, the SEAD fired its HARMs one at a time and died, the B-1B's Mk-84 strung out over 5 km and killed no vehicle. David's four decisions (2026-12-08): runway take-off staggered, a SEAD salvo then home, GBU-38 one per vehicle, and the raid bought escorted or alone. Measured in game through the bridge.

### [FEAT-CAMPAIGN-SUPPLY-DOC](FEAT-CAMPAIGN-SUPPLY-DOC/PRD.md) · ✅

The persistent campaign documentation as a set, French and English (David, 2026-12-06): overview, set up, how it works, resupply and rebuilding, pilot guide, administer; `PERSISTENT_CAMPAIGN` stays the reference. Values read from the code. Merged in #1416 (2026-12-06).

### [FEAT-CAMPAIGN-SITAC-BORDERS](FEAT-CAMPAIGN-SITAC-BORDERS/PRD.md) · ✅

The SITAC web map shows the territory borders like the F10 map (David, 2026-12-05): the `sitac` block gains `front` (border segments) and `territory` (each zone's cell and owner) as `[lat, lon]` points, from the F10 map's own geometry. Merged in #1403; the drawing is the website's (FEAT-CAMPAIGN-SITAC-PARITY).

### [FEAT-CAMPAIGN-SITAC-ROUTES](FEAT-CAMPAIGN-SITAC-ROUTES/PRD.md) · ✅

The SITAC web map shows the bullseye and the tankers' and AWACS's planned tracks like the F10 map (David, 2026-12-05): the `sitac` block gains `bullseye` per side, and each flying support gains `route` and `orbit` (Race-Track or Circle) read once from its Mission Editor group. Merged in #1404; ticket 03 (other units' routes) won't fix.

### [FEAT-CAMPAIGN-OBJECTIVE-LOGISTICS](FEAT-CAMPAIGN-OBJECTIVE-LOGISTICS/PRD.md) · ✅

A held campaign objective without a runway gets a CTLD logistic zone at its centre, drawn green like the `AB_` zones: it opens after two continuous minutes of its side's ground troops, unopposed, closes when the side loses the objective, and is open at once at load. Rex reported the missing green zones on 2026-12-07; decided by David on 2026-12-08.

### [FIX-PLACEHOLDER-GROUP-SEEN-AS-ENEMY](FIX-PLACEHOLDER-GROUP-SEEN-AS-ENEMY/PRD.md) · ✅

The build's hidden placeholder group (`VEAF-placeholder-<side>`, kept so DCS does not drop an empty side's country) was alive for the scripts: on 2026-12-07 a red one stopped a blue supply convoy on the Oronte campaign. `veaf.lua` now destroys it when it loads (David's option (a)); measured in game on 2026-12-08, the emptied Russian country still accepts `coalition.addGroup` (12 campaign groups and one test group).

### [FIX-CAMPAIGN-CONVOY-SPEED](FIX-CAMPAIGN-CONVOY-SPEED/PRD.md) · ✅

Campaign convoys held their 40 km/h on roads of 78 to 158 km (2 to 4 h, Bouclier de l'Oronte, 2026-12-07): supply convoys now drive at their own `supply_speed` (70 km/h), assaults at `assault_speed` raised to 55 km/h, for the spawn, the expected time and retirement, and the SITAC ETA. Flight check on the Campagne server.

### [FIX-OPERATION-ZONE-DOUBLE-REGISTRATION](FIX-OPERATION-ZONE-DOUBLE-REGISTRATION/PRD.md) · ✅

An operation's `addTaskingOrder` registered again a zone the configuration had already added, so `veafCombatZone.zonesList` held it twice: `AddZone` now registers a name once. Merged in #1209; seen in game on *Marteau du Golan* on 2026-12-07: 10 zones, each once.

### [FEAT-MISSION-WIND-CHECK](FEAT-MISSION-WIND-CHECK/PRD.md) · ✅

All of the wind, on DCS's static-weather model decoded from `Weather.dll`: the model as a `veaf_libs` brick shared with the DCSServerBot fork, the tools setting the wind wanted at a reference airfield, the deck, MCP answers, guide and prompts describing the simulated wind, `mission-check` comparing the briefing with the model, and an ATIS that rounds its speeds and gains a "max wind 0-2000 ft" line. Merged in #1239 (2026-11-04); the ATIS line seen in game on *Marteau du Golan* on 2026-12-07 (shown at Ramat David and Rosh Pina, rightly left out at Marj Ruhayyil).

### [FIX-1320-FARP-CTLD2](FIX-1320-FARP-CTLD2/PRD.md) · ✅

Issue #1320 (Sharko): under CTLD 2 a VEAF FARP was a logistic zone only, and stayed one once destroyed. It is now a troop zone too, and both zones go when it is destroyed. Closed 2026-12-07 on R57, seen in game: troops loadable and crates offered at a `-farp`, both zones unregistered within 15 s of the static's removal. Found on the way: the menu misses a FARP laid around a landed helicopter, and an `Invisible FARP` does not die from explosions (FIX-DCS-CHECKS-2026-12-07 ticket 05).

### [FEAT-AIRWAVES-QRA-MERGE](FEAT-AIRWAVES-QRA-MERGE/PRD.md) · ✅

One shared base (`veafReactiveZone`) under QRA and AirWaves, which keep their own state machines; entity links, mobile zones, friendly and support groups, closed zones, QRA logistics in YAML, and #1078. Closed 2026-12-07 on R43, all five items seen in game through the bridge with AI aircraft standing for the humans: an untouched QRA scrambles and rearms, a QRA follows a sailing carrier, a deferred wave keeps its zone waiting, lost friendlies lose the zone, a closed zone warns, shells and destroys an intruder and leaves the first pilot alone. Found on the way: an alias drops `delayed` (FIX-DCS-CHECKS-2026-12-07 ticket 04).

### [FIX-DCS-CHECKS-2026-12-04](FIX-DCS-CHECKS-2026-12-04/PRD.md) · ✅

What David's in-game checks of 2026-12-04 found (#1398): the tanker moved by `veafMove` and its Tanker menu (#1378), the escort linked as `Arco 1 - Escort`, the `-awacs` callsign, `-cargoships` and Skynet. Closed 2026-12-07 on R59: the escort moved with its tanker, the AWACS has its callsign, the Tanker menu comes back after 151 s (2.5 min, not the minute intended). What the checks left — the escort that does not join a group added by script, the Tanker menu delay — is in FIX-DCS-CHECKS-2026-12-07.

### [FEAT-AIRFIELD-FREQS-IN-ATIS](FEAT-AIRFIELD-FREQS-IN-ATIS/PRD.md) · ✅

The ATIS and the welcome brief give the airfield's own tower and TACAN frequencies, and the mission's `bases` channel beside it when it differs, from a reference table loaded with the scripts. Closed 2026-12-07 on R40, seen in game on the demo: the ATIS of Batumi, Kutaisi and Senaki, the carrier with no Tour line, the welcome brief, and a different mission channel set through the bridge (silenced: the mission channel alone; not silenced: both lines; equal: one line).

### [FIX-SPAWN-GROUP-FIRST-ROUTE](FIX-SPAWN-GROUP-FIRST-ROUTE/PRD.md) · ✅

A ground group spawned with a destination or a route (`veafSpawnCore`) gets it 5 s after its birth instead of in its creation frame, where DCS dropped it; its route drives off road to the nearest road first. Merged in #1331, shipped in 6.39.0. Closed 2026-12-07: seen in game through the bridge, a `QRC_blue` group spawned 884 m from any road drove off within the 5 s delay, reached the road at 184 s and followed it toward its destination.

### [FIX-SUPPORT-ASK-THREAD-MESSAGE](FIX-SUPPORT-ASK-THREAD-MESSAGE/PRD.md) · ✅

When `/ask` cannot open a thread, the bot's message names both permissions a thread on a message needs, *Create Public Threads* and *Read Message History*, instead of blaming the first one. Measured 2026-12-07: `/ask` in `#support` opened no thread, the bot log on `docker2` said `ask.thread_failed` with `Forbidden: 403 Missing Access (50001)`, and the bot's role there lacked *Read Message History*, which `@everyone` denies; the message had sent David to *Create Public Threads*. David grants the permission by hand; the service README now lists it.

### [FEAT-CAMPAIGN-MISSION-BRIEFING](FEAT-CAMPAIGN-MISSION-BRIEFING/PRD.md) · ✅

Each campaign mission gets its own VEAF mission briefing (ATO, tactical map, a zoom per objective, frequencies), read from the built mission, and a date, a time and a weather fixed by the campaign's progress, one variant, the ground always visible. Waits for David's reading of a generated mission briefing (Kolkhida mission 2).

Closed 2026-12-07 on David's word: the Kolkhida campaign was won in three missions, each built from the state of the previous one (FEAT-MULTI-MISSION-CAMPAIGN ticket 11).

### [FIX-DEMO-RECETTE-FINDINGS](FIX-DEMO-RECETTE-FINDINGS/PRD.md) · ✅

Three defects the demo's first bridge recette found: `_destroy, radius` spares units it has already found, untranslated fog commands, the CAS group name stuck to « Blue CAS Group ». Implemented; waits for the demo's bridge recette (`recette_pont.py sandbox generated`) on a fresh test mission and the FR fog menu seen in DCS.

Closed 2026-12-07 on David's word: VMCT #1086 merged; the demo recipe went 48 of 48 in French on 6.28.0 (`retours-vmct.md` of the demo repository, items 19 to 21).

### [FIX-DUPLICATE-UNIT-NAMES](FIX-DUPLICATE-UNIT-NAMES/PRD.md) · ✅

Spawned units of the same type in one group shared one name, so DCS could not resolve them and `-menage` spared them; wanted in 6.28.0. Units are now numbered (`<group> - <type> #<n>`); waits for the demo's bridge recette (`recette_pont.py --lang fr sandbox`) on a fresh test mission.

Closed 2026-12-07 on David's word: VMCT #1087 merged; the same demo recipe, item 19 (`-menage`).

### [FIX-DEMO-MISSION-FINDINGS](FIX-DEMO-MISSION-FINDINGS/PRD.md) · ✅

What building and flying the v6 demo mission found: a `lua` user-menu action and an end-of-line comment in `ctld-config.yaml` each stopped the whole VEAF config with nothing in `validate` or the build to say so, and one module's init error takes all the others down; plus a build that exits 1 after succeeding, `-cargoships` spawning nothing, operations that cannot be activated from their menu, MCP authoring gaps and three small truths. Implemented; waits for the DCS check of tickets 01, 02, 03 and 05 and for the demo's workarounds to be removed.

Closed 2026-12-07 on David's word: VMCT #1083 merged; items 8, 9 and 15 of `retours-vmct.md` were verified in game, the cargo ships seen on 2026-12-04. Flight check: replay in game the module error of ticket 02 and the end-of-line comment of ticket 03, both covered by tests only.

### [DOC-PROMPTS-TWO-CARRIERS](DOC-PROMPTS-TWO-CARRIERS/PRD.md) · ✅

The Open Training and objective-mission prompts ask for both the Stennis and the Roosevelt, each with its own TACAN, ICLS, Link 4 and frequencies. Prompt text only; waits on a mission built from it.

Closed 2026-12-07 on David's word: the Open Training v6 presets name the Stennis and the Roosevelt, and the Syria mission was built with the prompts.

### [CHORE-SMS-QUICK-WINS](CHORE-SMS-QUICK-WINS/PRD.md) · ✅

Three small items from the dcs-sms study: DCS coordinate conventions documented, a `dev_condition` hatch for checklists (both done), and the authoring skill shipped to other agents — waits on a Gemini CLI round trip.

Closed 2026-12-07 on David's word: tickets 01 and 03 were done; ticket 02 (Gemini CLI test of the authoring skill) is struck off: the `plugin/` folder is gone, replaced by `ai-setup` and the guide the MCP serves (commit 1dc4b594).

### [CHORE-DCS-2932-DATA-REGEN](CHORE-DCS-2932-DATA-REGEN/PRD.md) · ✅

Regenerate the GermanyCW data that predates DCS 2.9.32 (cities, airfield frequencies and the clear-ground sweep, done 2026-11-26). Waits for the two in-game checks of R55 (static-kill coalition, Prepare Mission presets). The landmarks of `towns.lua` stay among the cities (David, 2026-11-26).

Closed 2026-12-07 on David's word: the data was regenerated (VMCT #1353, tickets 01 to 04 done); the R55 checks stay in `DCS-SESSION-TODO.md`.

### [FEAT-CAMPAIGN-SUPPLY-STAGING](FEAT-CAMPAIGN-SUPPLY-STAGING/PRD.md) · ✅

Nothing reappears in a campaign zone unseen, and a damaged factory repairs slowly. After the Al-Safira garrison came back by a timer under the strafing aircraft (2026-12-05): a zone that supplies itself gets a static, hot convoy and a two-minute warning to the players instead of a timer; the delay starts after a quiet period of 300 s and grows by 5 min per destroyed factory building; a destroyed building stays down 30 minutes, helicopters included; one rule (under fire, enemy convoy, enemy on the ground) decides whether a zone can be supplied, for the network, helicopters, crates and troops; `world.removeJunk` clears the wreck before a unit is brought back. Asked by David 2026-12-05; one PR. All five tickets are implemented and tested in Lua; what needs DCS (hot convoy, `removeJunk`, delays, the 5 min slope) is a flight check for David, and the PR awaits his review.

Closed 2026-12-07 on David's word: all six tickets done, VMCT #1408 merged 2026-12-06. Flight check: with players, a warm convoy, the delays, `removeJunk`, and the five-minute slope, as each ticket says.

### [FEAT-OPPOSITION-SCALES-WITH-PLAYERS](FEAT-OPPOSITION-SCALES-WITH-PLAYERS/PRD.md) · ✅

The air opposition sized to the number of players — an `opposition:` level set at generation, changed in flight (radio menu, `_opposition` marker) or following the players connected or airborne with a hysteresis — driving the QRA tiers and an "Auto scale" combat-mission entry; campaigns write it from `players` / `--players`. The three QRA defects found on Kolkhida mission 1 fixed on the way. With ticket 04, assault convoys sent by the campaign in flight. Merged on `develop` (#1100), the demo step in VEAF-Demo-Mission-v6; R46 in `DCS-SESSION-TODO.md` checks it in game. Ticket 05, after Kolkhida mission 1: the level counts only the players on CAP (`follow: air_to_air`), and the radio menu sets it in one click (#1115).

Closed 2026-12-07 on David's word: merged (#1100, #1115); R46 items 5, 6 and 8 passed in game on 2026-10-10, the demo recipe went 65 of 65 on 2026-10-15. Flight check: R46 item 7, the debrief line « encore en route : N unité(s) rendue(s) », needs a convoy still on the road at the end of a mission.

### [FEAT-DYNAMIC-CAMPAIGN](FEAT-DYNAMIC-CAMPAIGN/PRD.md) · ✅

A Foothold-like persistent campaign built on VMCT alone, on the multi-mission campaign's bricks. V1 (#1276, 2026-11-15) and V1.5 (#1282, 2026-11-16) were merged into the integration branch `feature/dynamic-campaign`, with the fixes of each evening flown on the Campagne server since 2026-11-16 (#1293 and the lots after it); the branch went into `develop` on 2026-11-23 (#1336) and shipped in 6.39.0. Tickets 01–09 and 11–20 are done; their in-game checks are flight checks. Waits for ticket 10, the server measurement against Foothold: David's call (the profiler plugin has to be added to `opt_plugins` on the production bot) and the FPS comparison of a Foothold evening and a campaign evening.

Closed 2026-12-07 on David's word: ticket 10, the FPS measure against Foothold with the `profiler` plugin, is not wanted; nothing else depended on it.

### [FIX-CAMPAIGN-FIFTH-SERVER-FLIGHT](FIX-CAMPAIGN-FIFTH-SERVER-FLIGHT/PRD.md) · ✅

What the 22/11 afternoon on the Campagne server showed. Done: red strikes open fire on their targets only (ROE OPEN_FIRE, not weapons free), an AWACS holds `awacs_standoff` (100 km) from every enemy zone, a supply helicopter's timeout comes from its distance. Waiting: the in-game checks, and ticket 02's DCS measure (a Hawk inside the garrison's mixed group), not taken since DCS was not running; the red medium-range batteries turned out to be groups of their own already. PR into `feature/dynamic-campaign`.

Closed 2026-12-07 on David's word: ticket 02, the Hawk of the blue level-5 template, is left as it is; the other tickets are done.

### [FEAT-MULTI-MISSION-CAMPAIGN](FEAT-MULTI-MISSION-CAMPAIGN/PRD.md) · ✅

A campaign flown mission after mission: each mission writes its state file during the flight, the tools merge it and play the enemy's bookkeeping, and Claude builds the next mission from the result — captured bases, destroyed bridges, depleted stocks and all. Builds the bricks `FEAT-DYNAMIC-CAMPAIGN` will reuse. Merged in #1092; waits for the in-game checks (R44 of `DCS-SESSION-TODO.md`) and the demo mission step.

Closed 2026-12-07 on David's word: the Kolkhida campaign, won in three missions, proves tickets 04 (live capture) and 05 (state file); tickets 06, 07 and 10 were never measured and are struck off.

### [FEAT-CAMPAIGN-BRIEFING-DECK](FEAT-CAMPAIGN-BRIEFING-DECK/PRD.md) · ✅

The campaign's strategic briefing as a PPTX the squadron reads — a military situation brief (situation, intent, objectives, concept, rules of engagement), facts generated from the campaign, prose written by Claude, the enemy kept to uneven intelligence. Prototype kept in the lot.

Closed 2026-12-07 on David's word: the writing rules held on the Kolkhida campaign run through the MCP; David read the Syria file on 2026-11-17.

### [FIX-ASSAULT-CONVOY-FINDINGS](FIX-ASSAULT-CONVOY-FINDINGS/PRD.md) · ✅

Found on *Kolkhida* mission 1: the red assault convoy fled one infantryman seen just beyond its engagement range, then held forever waiting for an order nobody on red can give; Poti, taken by the blue convoy, drew a 24-unit garrison anyway; and assault convoys carry no armour. Merged on `develop` (#1108); tickets 01, 02 and 04 to be checked in game, ticket 03's measurement to be read at the next capture by a convoy.

Closed 2026-12-07 on David's word: the defect did not reproduce: R47 item 6 passed on 2026-10-10 and the convoy became the garrison of Poti; the measure shipped in #1108.

### [FEAT-CAMPAIGN-SAVE-INCREMENTAL](FEAT-CAMPAIGN-SAVE-INCREMENTAL/PRD.md) · ✅

The campaign save is written a little at a time into two slots, the older first, each ending with a keyword that says it is whole; the reload and the bot take the newest whole slot. Delivered in VMCT #1412 (2026-12-06) and in the bot plugin (VEAF-DCSServerBot `veaf-3.0.5`, commit 568b4eaa). Closed 2026-12-07 on David's word: he runs none of the in-game checks, usage will tell. Flight check: kill DCS with `taskkill` during a save several times in a row; the server restarts on the previous whole slot, and `dcs.log` says which. Also time the snapshot tick and one batch of 50 units on the Campagne mission through the bridge: the numbers set the default `save_batch_units`.

### [FIX-SHOP-JTAC-CTLD-CONTROL](FIX-SHOP-JTAC-CTLD-CONTROL/PRD.md) · ✅

The JTAC drone bought in the campaign shop is a plain CTLD JTAC, already registered with its F10 menu; what it lacked, like every v2 JTAC, was the target selection of v1. Added in CTLD (VEAF/CTLD#357, merged 2026-12-07): F10 > CTLD > JTAC > the group > Target Selection, with a reset. Nothing to change in VMCT. Closed 2026-12-07 on David's word ("consider it good, we will test on the server"). Flight check: with the CTLD of the next release (or the `dev` build) on the campaign server, buy the drone at a zone and pick a target type from its Target Selection menu; the drone lases that type, and Reset returns it to its own choice.

### [FIX-CAMPAIGN-REBUILD-ANNOUNCE](FIX-CAMPAIGN-REBUILD-ANNOUNCE/PRD.md) · ✅

The enemy now reads an "Intelligence" announcement when a factory building is rebuilt by a supply delivery (Al-Safira, 2026-12-06: blue was told nothing). The documentation no longer says a zone cut off from every factory stays damaged: the network stops repairing it, but the AI's supply helicopter still can, from the shared stock.

### [FIX-CAMPAIGN-MANPAD-KILL-REWARD](FIX-CAMPAIGN-MANPAD-KILL-REWARD/PRD.md) · ✅

A destroyed MANPAD (Igla, Stinger, and their C2 posts) paid as infantry: +5 instead of the SAM reward. `killStat` now ranks a unit carrying `MANPADS` or `MANPADS AUX` as `SAM` before the `Infantry` test (David, 2026-12-06).

### [FIX-CAMPAIGN-SIXTH-SERVER-FLIGHT](FIX-CAMPAIGN-SIXTH-SERVER-FLIGHT/PRD.md) · ✅

What the 22/11 evening on the Campagne server showed: the capture shows the time left, no repair with an enemy convoy within `network.threat_radius`, an assault convoy gives up the enemies it pressed on in vain, a respawned aircraft keeps its callsign, a garrison's infantry holds one position near the centre, Menagh renamed Minakh in the campaign data (done on the server, 2026-11-23). One PR, merged in #1343 (2026-11-23), shipped in 6.39.1. Ticket 05 measured in DCS on 2026-12-04 (#1398): `Overlord 1` respawned through the bridge kept `Overlord1-1` and answered a picture. Closed 2026-12-04. Flight checks: each ticket's `## Flight check` section.

### [FEAT-CAMPAIGN-IMPACT-LOG](FEAT-CAMPAIGN-IMPACT-LOG/PRD.md) · ✅

Say where each bomb or missile ends, for any shooter, players included: "GBU-31 fired by X hit 12 m from Y" with the nearest campaign target and the distance, so a bomb that misses a building by 40 m is read as a miss and not as a tough building. Asked by David 2026-12-04, after the factory measure showed the damage is local. Also writes the factory measure into `known-limitations.yaml`. Closed 2026-12-04. Flight check: on a campaign server with debug on, drop one bomb on a building and one 100 m away; the two lines read about 0-10 m and about 100 m. Ticket 03 (2026-12-05): a second line per impact lists every target within 300 m with its life after the blast, in percent. Flight check: after a campaign evening, a bomb dropped near the Al-Safira Tech hangar A shows its percent life in `dcs.log`; the 2 s read delay is unmeasured and may need raising.

### [FIX-CAMPAIGN-FACTORY-BUILDINGS](FIX-CAMPAIGN-FACTORY-BUILDINGS/PRD.md) · ✅

The Al-Safira factory kept a building after 4 x 2000 lb (2026-12-03). Measured on 2026-12-04 through the bridge: every candidate building falls to a GBU-31(V)3/B, so no type is dropped; the survivor was most likely a miss, the damage being local to the model. Ticket 02 (change the defaults) won't fix.

### [FIX-1271-STALE-KNEEBOARD-PAGES](FIX-1271-STALE-KNEEBOARD-PAGES/PRD.md) · ✅

Issue #1271: with the presets or their kneeboard turned off, the presets pages of an earlier build stayed in the built mission. The build now removes the VEAF presets pages it no longer generates, never a page the mission maker added (option 1, David, 2026-12-03). One ticket, branch `fix/1271-stale-kneeboard-pages`.

### [FIX-1270-EXTRACT-SCIENTIFIC-NOTATION](FIX-1270-EXTRACT-SCIENTIFIC-NOTATION/PRD.md) · ✅

`mission extract` stops on `3E-05`, a number Lua and DCS accept, written with an uppercase exponent by a third-party tool (issue #1270). The bundled Lua reader now takes `E` as well as `e`; David chose to fix the reader (2026-12-03).

### [FIX-1122-EDITOR-CLOSED-DYNAMIC-SLOTS](FIX-1122-EDITOR-CLOSED-DYNAMIC-SLOTS/PRD.md) · ✅

Issue #1122 (tripack): dynamic slots unticked in the Mission Editor on a built mission came back at the next build, because `pipeline.warehouses` opens every base of a side declared with no `airports:` list. `extract` now records such a base under `<side>.exclude_airports` in `src/warehouses.yaml` and removes one ticked again, on a build output only (David's option 1, 2026-12-03). One ticket, branch `fix/1122-warehouses-keep-dynamic-slots`.

### [FIX-1248-SBOM-BEST-EFFORT](FIX-1248-SBOM-BEST-EFFORT/PRD.md) · ✅

Issue #1248: the release SBOM step sat between the publication and the `published-latest` move, with no `continue-on-error` and an unpinned `pip install cyclonedx-bom`; a failure would have left everyone on the previous version and skipped the kit and the Unix binaries. Now the last step, best effort, with `cyclonedx-bom` pinned in the dev group of `pyproject.toml` (David's option 1, 2026-12-03). One ticket, branch `fix/1248-sbom-best-effort`.

### [FIX-1244-SET-ROUTE-RETURN-HOME](FIX-1244-SET-ROUTE-RETURN-HOME/PRD.md) · ✅

Issue #1244: `set_route` refused HOME, IP, TGT, HOME. The refusal was already lifted by FIX-AUDIT-FINDINGS-2026-11 (#1236); the schema of a point's `name` still said "unique" and the MCP doc "a repeated name refused". Both now describe the return to the departure point, accepted without a warning as the build does, and one name at two places still refused.

### [CHORE-SDB-MOD-REQUEST](CHORE-SDB-MOD-REQUEST/PRD.md) · ✅

Rex asked twice (2026-11-22, 2026-12-02) for the Modern F-15E mod so the F-15E can carry GBU-39 SDBs on the campaign server. Measured 2026-12-03 in DCS 2.9.32.30490: one mod unit in a mission — a static object included — kills the join button for every client without the mod, and the SDBs only work in multiplayer with that object planted. David decided no on 2026-12-03, and both tickets are closed: the rule is recorded as a DCS trap, and Rex has his answer, posted as David.

### [FIX-CAMPAIGN-BOMBER-CARPET](FIX-CAMPAIGN-BOMBER-CARPET/PRD.md) · ✅

A bought bomber raid killed nothing (bombs on the runway, Rex 2026-11-29): the aim was the zone's centre, an airfield's runway. A raid now aims at the densest cluster of the garrison, and the log tells where each bomb falls and the garrison before and after. Flight check: the next raid on the server gives the per-bomb numbers (why 24 bombs left over 4.7 km); AttackGroup and JDAM stay open if the aim is not enough.

### [FEAT-CAMPAIGN-AIR-THREAT](FEAT-CAMPAIGN-AIR-THREAT/PRD.md) · ✅

Rex found the red air threat harmless. The log showed one red CAP of two MiG-29 at a time, engaging only inside its 22 km circle: a CAP now goes for a player within 30 km of its circle, `cap_per_players` 3 → 2 and `max_flights` 4 → 6, and a light sweep (L-39ZA with R-60M, a chance, a cooldown, paid from the stock) goes for helicopters and attack airplanes when no fighter is up. Closed 2026-12-01; the fight is a flight check.

### [FIX-CAMPAIGN-REX-FIELD-REPORTS](FIX-CAMPAIGN-REX-FIELD-REPORTS/PRD.md) · ✅

Two of Rex's reports of 2026-11-29: the vehicles of a zone garrison drive about their zone and scatter when attacked (`dynamic.garrison`, with a `static` option), and a captured airfield's dynamic slots spawned the red template (no waypoints, no presets) because the enemy side's default sweep re-linked the airfields the player side lists. Closed 2026-11-30; a flight check stays.

### [FEAT-MCP-EDIT-PROMPTS](FEAT-MCP-EDIT-PROMPTS/PRD.md) · ✅

Nine MCP prompts to add one thing to an existing mission (QRA, combat zone, JTAC, ground group, tanker or AWACS, FARP, carrier group, on-demand CAP, static object), phase 2 of the MCP prompts; moving a group stays out. Closed 2026-11-30.

### [FIX-MCP-LIST-CATALOG-COMPACT-CAP](FIX-MCP-LIST-CATALOG-COMPACT-CAP/PRD.md) · ✅

The compact MCP profile keeps 300 characters of margin under its 8 000 cap: `list_catalog` is one object `{name: summary}` (7 921 → 6 458), the guide's default answer leaves its preamble out (7 848 → 7 436), and the guide's calls keep no value of one mission (no more Israeli Merkava). PR #1368. Closed 2026-11-30.

### [FEAT-KOLA-2-9-32-CAPTURE](FEAT-KOLA-2-9-32-CAPTURE/PRD.md) · ✅

Kola captured again on DCS 2.9.32 by Reaper: Honningsvag, Hasvik and Vardo resolve by name, and Kola ships its parking data (1 249 stands on 40 airfields). Closed 2026-11-29.

### [FEAT-CAMPAIGN-SUPPLY-CONVOYS](FEAT-CAMPAIGN-SUPPLY-CONVOYS/PRD.md) · ✅

A repair of a damaged zone is a convoy that drives from the factory or depot that feeds it, not a timer then a spawn in place (Rex's remarks of 2026-11-29): the units come back on arrival, beside their wrecks, in waves of at most `network.convoy_units` vehicles (an air-defence group whole); a destroyed convoy loses its points; the network text and the F10 label say which factory feeds a cluster, and a zone no source reaches stays damaged. Closed 2026-11-30; the flight check with the squad on the Campagne server is still to do.

### [MCP-CONTEXT-BUDGET](MCP-CONTEXT-BUDGET/PRD.md) · ✅

A local model at 65 000 tokens of context runs a whole mission through the MCP: compact profile, `adapt_scaffold`, guide and prompts by section, a budget test. Shipped in 6.40.0 (PRs #1349 and later), run end to end with the local model. Closed 2026-11-29.

### [FEAT-CHERRY-AI-SETUP](FEAT-CHERRY-AI-SETUP/PRD.md) · ✅

`ai-setup` connects Cherry Studio: it sets the MCP server `veaf` in Cherry's database with Cherry closed, with `--only`, `--cherry-assistant` and `--cherry-data-dir`. Closed 2026-11-27.

### [FEAT-MCP-PROMPTS](FEAT-MCP-PROMPTS/PRD.md) · ✅

The MCP server publishes four prompts, one per kind of mission, with typed arguments in French; phase 2 (editing prompts) is a list only. Closed 2026-11-27.

### [FIX-MCP-REPLAY-FINDINGS](FIX-MCP-REPLAY-FINDINGS/PRD.md) · ✅

What the local-model replay of Marteau du Golan block 1 found: the guide's examples are placeholders, the action `list_airfield_aircraft` says what an airfield offers, a misspelt aircraft type gets a suggestion. Closed 2026-11-27.

### [FEAT-AIRDROMES-DUMP-UNION](FEAT-AIRDROMES-DUMP-UNION/PRD.md) · ✅

The airfields DCS adds after the reference database resolve by name: the generator joins the database and the runtime dumps on the airdrome id, and GermanyCW was captured again on DCS 2.9.32 (+20 airfields). Kola's three new airfields wait for a capture. Closed 2026-11-26.

### [FIX-BRIEFING-ZONE-WAYPOINT-NUMBER](FIX-BRIEFING-ZONE-WAYPOINT-NUMBER/PRD.md) · ✅

Every zone page of a mission briefing gives its waypoint as the maps label it (`Point : W4/H4 — TALBISEH du plan de vol`). Closed 2026-11-24.

### [FEAT-ASSIST-FOLLOWUP](FEAT-ASSIST-FOLLOWUP/PRD.md) · ✅

What `FEAT-ASSIST-CHECKLISTS` left open: content-hashed resource names (DCS caches images by name), two pilots at once, and a pilot's review of the F-16C slice. Closed 2026-11-24. Flight check: change a label, rebuild and fly without restarting DCS (ticket 01); two assisted pilots at once, and an F-16C pilot through the checklist (tickets 02, 03). Ticket 04, the `c_cockpit_param_in_range` probe, was dropped.

### [FIX-CAMPAIGN-MISSION-1-FINDINGS](FIX-CAMPAIGN-MISSION-1-FINDINGS/PRD.md) · ✅

What the squadron found flying *Kolkhida* mission 1 on 2026-10-08, with no script error all evening: no radio presets nor right kneeboard on any aircraft, ATC not silenced, garrison units on the runways, CTLD crates and troops unavailable at the blue airfields, objective waypoints in the air, a red convoy smoking itself for blue, and the server's DCSServerBot replacing the campaign's date, time and clear sky with real weather. Decided: a QRA takes off from the ground by default. Ten tickets, one PR: the code is in; left are the CTLD release that takes the unit's country, the server's MizEdit filter, and the in-game checks of R47. Ticket 11, `campaign apply` crashing on a state file already in its mission folder, ships in its own PR. Flight check: none left; tickets 05, 08 and 09 were closed unchecked when the campaign was won (2026-11-24).

### [FEAT-CAMPAIGN-OBJECTIVE-WAYPOINTS](FEAT-CAMPAIGN-OBJECTIVE-WAYPOINTS/PRD.md) · ✅

`campaign next` writes the mission's objectives as waypoints for the players' side (planes at 10 000 ft, helicopters at 500 ft above the ground), and the mission briefing gains a navigation page read from the built mission. Merged on `develop` (#1107, 2026-10-08). Flight check: on a campaign mission, the waypoints are on the players' route and the briefing's navigation page matches them.

### [FIX-BUNDLE-LOCAL-LIMIT](FIX-BUNDLE-LOCAL-LIMIT/PRD.md) · ✅

The VEAF bundle built from `develop` no longer loaded in DCS: concatenated, its modules declared more than the 200 top-level locals a Lua 5.1 chunk accepts. Each module goes into its own `do … end` block, and a test runs the bundle under Lua 5.1. Merged on `develop` (#1102, 2026-10-08). Flight check: a mission built from `develop` loads its VEAF bundle in DCS.

### [FIX-SPAWN-DATA-LOAD-ORDER](FIX-SPAWN-DATA-LOAD-ORDER/PRD.md) · ✅

A campaign draws its garrisons while `veaf-config.lua` runs, but the groups database loaded from a last trigger, after it: every garrison came out without its air defence (no SA-10 at Senaki). The spawn data loads with the framework instead, as the last action of its load triggers. Merged on `develop` (#1104, 2026-10-08). Flight check: a campaign mission's garrisons come with their air defence and `dcs.log` has no `cannot find group`.

### [FIX-CAMPAIGN-ARROW-ALTITUDE](FIX-CAMPAIGN-ARROW-ALTITUDE/PRD.md) · ✅

DCS drew each assault-convoy arrow twice on the F10 map, one copy sliding as the map was panned; points on the terrain (#1103) did not change it. The axis becomes a line in the side's colour over the link. Merged on `develop` (#1105, 2026-10-08). Flight check: one line, which does not slide when the map is panned.

### [FEAT-CAMPAIGN-INTEL-DELAY](FEAT-CAMPAIGN-INTEL-DELAY/PRD.md) · ✅

The other side hears of an assault convoy `rules.intel_seconds` after it left (20 minutes by default), message and map line together; its own side at once. Merged on `develop` (#1106, 2026-10-08). Flight check: on a campaign mission, the other side hears of a convoy 20 minutes late.

### [FIX-COMBATZONE-DEAD-UNIT-HAS-NO-GROUP](FIX-COMBATZONE-DEAD-UNIT-HAS-NO-GROUP/PRD.md) · ✅

A combat zone's info panel and its completion disagreed: the panel was blind to static targets (fixed, #1030) and spawned vehicles now start warm — the scripts were seen asking for it in game on 2026-10-03. Flight check: the thermal look (R35 of `DCS-SESSION-TODO.md`), an IR pod finding a zone's vehicles.

### [FIX-SECU-VERB-AND-LOG-NOISE](FIX-SECU-VERB-AND-LOG-NOISE/PRD.md) · ✅

A private1 session where a level-99 pilot could not activate a zone, plus traceback-raising chat commands and log noise. Merged in #1032 (2026-09-30), deployed (6.26.0, hook on the six servers 2026-10-01). Flight check: R38 — a listed pilot clicks a secured command on a live server, before and after a reload.

### [FIX-SANCTUARY-WEAPON-TARGET-NO-ISEXIST](FIX-SANCTUARY-WEAPON-TARGET-NO-ISEXIST/PRD.md) · ✅

12 `attempt to call method 'isExist' (a nil value)` in the Privé 1 log of the Sinai Open Training (2026-10-12): `weapon:getTarget()` returned an object with no `isExist`. The sanctuary now ignores such a target and logs its category once per mission. Merged in #1139 (2026-10-14). Measured: a Maverick on a unit gets a complete `Unit`. Flight check: R50 — the logged category in the next server `dcs.log`, or a pilot's shots on a house and a hangar.

### [FEAT-COMBAT-LOG](FEAT-COMBAT-LOG/PRD.md) · ✅

A combat log for an exact debrief: every shot, hit, kill and gun burst written as JSON lines by the mission, and `veaf-tools mission combat-log` for the recap per pilot. Merged (#1222, #1223, 2026-10-30). Flight check: R54 of `DCS-SESSION-TODO.md`, a fight flown by two pilots, one in a helicopter with a gun, to measure what DCS gives for gun shells.

### [FIX-CAMPAIGN-GROUND-KILLS-UNPAID](FIX-CAMPAIGN-GROUND-KILLS-UNPAID/PRD.md) · ✅

Since 2026-11-15 a player's kill of a ground unit paid nothing and counted nothing: the kill's target was read by name after the unit was gone, so it looked neutral and `readPlayerKill` dropped it (31, 24, 13, 10 and 8 kills unpaid on 2026-11-21; only air kills paid). Fixed: the raw target is asked, then the campaign's own records; every pilot who took a slot is on the sitac's ranking; the evening's summary is written when the last player leaves his slot. Merged in #1327 (2026-11-22), shipped in 6.39.0. Flight check: an evening's ground kills paid and ranked on the Campagne server.

### [FIX-CAMPAIGN-CONVOY-STUCK-IN-CONTACT](FIX-CAMPAIGN-CONVOY-STUCK-IN-CONTACT/PRD.md) · ✅

A convoy that cannot drive onto its enemy renewed its own contact at every push, so `convoyMayLeave` kept it "in contact" for ever (Menagh, 2026-11-21). Fixed: only a shot or an enemy newly seen is a contact, and after 3 pushes that move nothing the convoy drives on. Merged in #1326 (2026-11-22), shipped in 6.39.0. Flight check: no convoy held in contact for hours on the Campagne server.

### [FIX-GROUNDAI-CLOSE-IN-REACHABLE](FIX-GROUNDAI-CLOSE-IN-REACHABLE/PRD.md) · ✅

The cause behind FIX-CAMPAIGN-CONVOY-STUCK-IN-CONTACT: `closeIn` drove a convoy onto the enemy's exact point in one off-road segment, which DCS may refuse silently. Fixed: the close in aims 300 m short of the enemy along a path checked for water and slope, an order that moved nothing is known 25 s later and the next push takes another aim at once, no route starts `On Road` off the road, and a spawned convoy gets its first route 5 s after its creation. Merged in #1328 and #1331 (2026-11-22), shipped in 6.39.0. Flight check: convoys seen closing in on the Campagne server.

### [FEAT-CAMPAIGN-PILOT-EARNINGS-MENU](FEAT-CAMPAIGN-PILOT-EARNINGS-MENU/PRD.md) · ✅

A "Mes gains" entry in the persistent campaign's F10 Campaign menu, split per pilot: each pilot reads, to him alone, what he earned this session by reason, what his aircraft holds until landing, his campaign total and rank, his kills and deaths, and the team's gains. "This session" is the period of the `CREDITS SUMMARY`. Merged in #1329 (2026-11-22), shipped in 6.39.0. Flight check: the entry read in game on the Campagne server.

### [FEAT-CAMPAIGN-AIR-DEFENCE-VARIETY](FEAT-CAMPAIGN-AIR-DEFENCE-VARIETY/PRD.md) · ✅

Every air defence DCS offers in the campaign: the Tor M2 and the Pantsir S1 in red's modern short range, a `medium_range_sam` zone option giving red an SA-11, SA-6 or SA-3 battery, and the IRIS-T SLM and the Rapier for blue, as a VEAF group and shop upgrades. One PR, merged in #1330 (2026-11-22), shipped in 6.39.0. Flight check: the new batteries seen on the Campagne server.

### [FEAT-CAMPAIGN-SKYNET](FEAT-CAMPAIGN-SKYNET/PRD.md) · ✅

The persistent campaign's SAM sites run under Skynet, both sides: `campaign next` turns the SKYNET module on (`dynamic.skynet.enabled: false` keeps it off); a garrison's multi-piece SAM (the blue level-5 Hawk) moves to a group of its own, `<zone> SAM`, on a fresh draw and on a loaded save; the campaign declares every SAM group it spawns to its side's network, replacing an old site of the same name, one `[CAMPAIGN SKYNET]` line each. Merged in #1335 (2026-11-22), shipped in 6.39.0. Flight check: on the Campagne server after the redeploy.

### [FIX-RADIO-NEXT-PAGE-IN-F10](FIX-RADIO-NEXT-PAGE-IN-F10/PRD.md) · ✅

"Next page" is the last entry of every radio menu page. DCS lists a menu's entries in the order they were created, so a per-group entry rendered when its pilot joins (the shop's escort, My earnings, My spawns, a secured command) or an entry recreated with new parameters landed below the "Next page" rendered before; `veafRadio` now renews the link, with the pages under it, when anything was created on its page. Merged in #1342 (2026-11-23), shipped in 6.39.1. Flight check: on the Campagne server, "Next page" is the last entry in F10 as in F9.

### [FEAT-CAMPAIGN-CONVOYS-FOLLOW-STRIKERS](FEAT-CAMPAIGN-CONVOYS-FOLLOW-STRIKERS/PRD.md) · ✅

The enemy's assault convoys sized for the players who can stop them (Griffin and David, 2026-11-21): one convoy on the road per 4 strikers, CAS aircraft or attack helicopters, neutral-zone assaults included, fighters and SEAD-only aircraft not counted; a counter-attack prefers a zone no such player is defending. Two tickets, merged in #1324 (2026-11-21), shipped in 6.39.0. Flight check: on the Campagne server, never two red convoys on the road for one or two strikers.

### [FIX-CAMPAIGN-ECONOMY-BALANCE](FIX-CAMPAIGN-ECONOMY-BALANCE/PRD.md) · ✅

What the players earn pays for what the shop sells (David, 2026-11-20): rewards aligned on Foothold's (SAM 30, aircraft 50, building 100, rescue 200), the NASAMS and the Patriot at Foothold's prices, an evening's balance of earned and spent in the log for both sides, an economy simulator and one price rule. Five tickets, merged in #1323 (2026-11-20), shipped in 6.39.0. Flight check: read an evening's `ECONOMY SUMMARY` and tune the prices.

### [FEAT-CAMPAIGN-SHOP-UPGRADES](FEAT-CAMPAIGN-SHOP-UPGRADES/PRD.md) · ✅

Air defence and the CAS and SEAD flights in the campaign shop (David, 2026-11-19, after comparing with Foothold's catalogue): zone upgrades — Hawk, NASAMS, Patriot, Avenger, Gepard, infantry, armour — that join the zone's garrison, two per zone, priced at their spawn price; CAS and SEAD flights against an enemy zone. Two tickets, merged in #1322 (2026-11-20), shipped in 6.39.0. Flight check: a pilot buys an upgrade and a SEAD flight on the Campagne server.

### [FEAT-CAMPAIGN-MISSION-FILE](FEAT-CAMPAIGN-MISSION-FILE/PRD.md) · ✅

A persistent campaign names its mission file in `campaign.yaml` (`campaign.mission_file`), and the build writes it with no date (`mission.date_suffix: false` in `mission.yaml`), so the DCS server browser shows a readable name and a redeploy just replaces the file. Decided by David on 2026-11-18 for "Bouclier de l'Oronte": `Campagne_Oronte.miz`. One ticket, merged in #1313 (2026-11-18), shipped in 6.39.0. Flight check: the server browser lists the mission without a date.

### [FEAT-CAMPAIGN-SITAC-STATE](FEAT-CAMPAIGN-SITAC-STATE/PRD.md) · ✅

The persistent campaign's `persistent.state` gains a `sitac` block for VEAF's web map `foothold-sitac`: zones with position, kind, waypoint, owner, garrison counts, capture, buildings and dormancy; the connections; the convoys under way; each side's credits and stock. One file, ignored by the reload. Merged in #1309 (2026-11-18), shipped in 6.39.0; the reader landed in `VEAF/foothold-sitac` (#148, 2026-11-18). Flight check: the web map draws the Campagne server's live save.

### [FIX-CAMPAIGN-ASSAULT-ORDER-OPEN](FIX-CAMPAIGN-ASSAULT-ORDER-OPEN/PRD.md) · ✅

Every player can order a paid blue assault (Rex and David, 2026-11-21): in a persistent campaign the Campaign → Assaults order is a purchase, so it is no longer secured, and the shop and the player guide say where it is and what it costs. One ticket, merged in #1325 (2026-11-21), on `develop` with #1336, shipped in 6.39.0. Flight check: on the Campagne server, a player who has not logged in to VEAF security orders an assault and a blue convoy leaves.

### [FEAT-PERSISTENT-CAMPAIGN-AI](FEAT-PERSISTENT-CAMPAIGN-AI/PRD.md) · ✅

Build a persistent campaign with the AI assistant alone, no repository and no terminal (David, 2026-11-24): MCP actions `campaign_init` (with the shipped example) and `campaign_validate`, `campaign.yaml` and `briefing.yaml` reachable by `read_mission_file` / `edit_mission_file`, a `persistent-campaign` mission prompt, and a "With an AI" section in the campaign page and the AI catalogue. Four tickets, one PR; done 2026-11-24.

### [FEAT-BRIEFING-PER-LANGUAGE](FEAT-BRIEFING-PER-LANGUAGE/PRD.md) · ✅

A `language` parameter for `build_mission_briefing`, writing only the archives of that language, so a bilingual mission (the demo's `_FR` and `_EN`) gets its briefing and kneeboard pages in each language. One ticket; asked from the demo's kneeboard step (2026-10-26), done 2026-11-23.

### [FIX-CONVERT-V5-PARITY](FIX-CONVERT-V5-PARITY/PRD.md) · ✅

A converted v5 mission behaves as it did in v5 or says what changed (#1300-#1303): a v5-parity configuration, a conversion that cannot finish writes nothing, `VEAF_DYNAMIC_MISSIONPATH` on the mission folder, `custom_scripts` syntax checked. Four tickets; opened 2026-11-23.

### [FIX-BFR-PORT-FINDINGS](FIX-BFR-PORT-FINDINGS/PRD.md) · ✅

What BFR's port of SeaShepherd, Bluestorm and SandBlast found in the runtime and the docs (#1296-#1299, #1304-#1306, #1308): Skynet set-up warnings off the players' screens, a coalition that holds under a per-pilot parent, the player's name on a per-pilot menu, a QRA draw that keeps its count, and the docs. Five tickets; opened 2026-11-23.

### [CHORE-VENDOR-CTLD-2-1-0](CHORE-VENDOR-CTLD-2-1-0/PRD.md) · ✅

CTLD `2.1.0` vendored for 6.39.0, with the fixes BFR asked for: dropped groups act on their own again, players can drive what CTLD creates, inactive troop and waypoint zones stay inactive, nothing is lost when DCS refuses a pack or an unpack. Catalogue `2.3.0` → `2.5.0` with three new settings (`maximumMoveDistance`, `spawnedUnitsPlayerCanDrive`, `forbidUnpackInLogisticZone`).

### [FIX-OT-KNEEBOARD-LAYOUT](FIX-OT-KNEEBOARD-LAYOUT/PRD.md) · ✅

The kneeboard pages of an Open Training, as the eight OTs regenerated with 6.37.0 showed them: a long title wrapped instead of running off the page, the "Commandes" sheet on one page, a zone's one recon photo under its zoom rather than on a half-empty page, the caption in DDM, and a zone entry never cut between two pages.

### [FIX-COMBATZONE-FIRST-ROUTE](FIX-COMBATZONE-FIRST-ROUTE/PRD.md) · ✅

A group a combat zone spawns from a VEAF command gets its route from the zone's hook in its creation frame, where DCS drops it; give it through `veafSpawn.giveFirstRoute`, 5 s later. Left over by FIX-SPAWN-GROUP-FIRST-ROUTE (2026-11-22). Merged into `feature/dynamic-campaign` (#1332). Done 2026-11-22: checked in game, the command group drove off 5 to 10 s after the zone's activation and followed its route north.

### [FIX-OPEN-TRAINING-SYRIA-FINDINGS](FIX-OPEN-TRAINING-SYRIA-FINDINGS/PRD.md) · ✅

What building the Syria Open Training v6 through the MCP found: callsigns, loadouts, QRA simple groups, FARP ammo, FAC task, METAR and more. All 18 tickets done on 2026-11-24; the last, the CTLD JTAC imposed laser code and ASSETS radio, shipped with CTLD `2.0.0-rc13` in 6.29.0.

### [FEAT-CAMPAIGN-DIRECTED-OBJECTIVES](FEAT-CAMPAIGN-DIRECTED-OBJECTIVES/PRD.md) · ✅

Red attacks a target the campaign chooses, under the rule that an automatic sortie never drains the stocks; then the objectives that need it: escort a humanitarian convoy, defend a refugee camp, military interdiction of a zone; plus `destroy_group` and « hold N minutes ». Six tickets, one PR, before the Israel campaign is written. Decided by David (2026-12-20).

Closed 2026-12-30, shipped and not checked in game (David: production is the test); see [untested-in-production](../docs/agents/untested-in-production.md).

### [FEAT-SITAC-LIVE-WEATHER](FEAT-SITAC-LIVE-WEATHER/PRD.md) · ✅

The weather on a server's live map, outside a campaign: the « Météo » panel and each airfield's weather in its popup, from the functions the campaign's map already uses. Three parts: mission, bot, site. Best before the 6.44.0 release. Reported by David on Privé 1 (2026-12-17). Coded in the mission, the bot and the site, one pull request each, under review; the cost in DCS is R68.

Closed 2026-12-30, shipped and not checked in game (David: production is the test); see [untested-in-production](../docs/agents/untested-in-production.md).

### [FIX-CONVOY-SPLIT-LOSS](FIX-CONVOY-SPLIT-LOSS/PRD.md) · ✅

A convoy's truck killed just after the convoy splits left no wreck on the campaign's map: the campaign learnt the new names of the unarmed vehicles too late. `veafGroundAI` now tells the campaign at the split and at the merge, tested on the mocks. Asked by David (2026-12-18). Waiting for the measurement in DCS (R67 of `DCS-SESSION-TODO.md`).

Closed 2026-12-30, shipped and not checked in game (David: production is the test); see [untested-in-production](../docs/agents/untested-in-production.md).

### [FEAT-SITAC-LIVE-GAPS](FEAT-SITAC-LIVE-GAPS/PRD.md) · ✅

Three things the map missed: the wrecks of a detected convoy that an AI destroyed, and, on a server with no campaign, the bullseye and the weapons in flight. Asked by David (2026-12-17). Coded in the mission, the bot and the site; the mission's part passed in DCS on 2026-12-17. The three parts are deployed and the Open Trainings and the Campagne rebuilt since 2026-12-17. Waiting for the last check, what each reader sees on the website (R65 item 4).

Closed 2026-12-30, shipped and not checked in game (David: production is the test); see [untested-in-production](../docs/agents/untested-in-production.md).

### [FEAT-SITAC-CONTROLLER-PROFILE](FEAT-SITAC-CONTROLLER-PROFILE/PRD.md) · ✅

The map gets a « Contrôleur » profile between Pilote and Maître de jeu: the same data as a pilot, with the controlling tools, its own layers, and real time and radar on at opening. Nothing is taken from the pilots. Decided by David (2026-12-16). Deployed the same day (VEAF/website-2026#320); waiting for David's check on a live server.

Closed 2026-12-30, shipped and not checked in game (David: production is the test); see [untested-in-production](../docs/agents/untested-in-production.md).

### [FEAT-CAMPAIGN-CONVOY-OVERFLIGHT](FEAT-CAMPAIGN-CONVOY-OVERFLIGHT/PRD.md) · ✅

A player who passes within 3 km of an enemy convoy, under 1,500 m above the ground, detects it for ten minutes: its vehicles show at their real position on the website map. A low pass detected the zones only. The in-game tasks menu lists the enemy convoys too. Decided by David (2026-12-16). Coded and documented (tickets 01 and 03, step 1 of 02); the Campagne was rebuilt and restarted the same day; the check in game remains.

Closed 2026-12-30, shipped and not checked in game (David: production is the test); see [untested-in-production](../docs/agents/untested-in-production.md).

### [FEAT-SITAC-PILOT-SIDE-BY-SLOT](FEAT-SITAC-PILOT-SIDE-BY-SLOT/PRD.md) · ✅

On a server's live map, a pilot in a red slot gets the red side's map instead of blue's: the bot gives the side of each slot by UCID, the website's backend imposes it. Option B, decided by David (2026-12-16). VEAF/DCSServerBot#29 and VEAF/website-2026#314 merged 2026-12-16, with no new route, no Lua hook change and no DCS restart. Waiting for David's check in game, once deployed.

Closed 2026-12-30, shipped and not checked in game (David: production is the test); see [untested-in-production](../docs/agents/untested-in-production.md).

### [FEAT-SITAC-LIVE-FEEDBACK](FEAT-SITAC-LIVE-FEEDBACK/PRD.md) · ✅

David's first evening on the live map of the Open Training Syria (2026-12-15): the side and the profile to choose, enemies named by their type only, the airfields shown in their side's colour, airspaces in green, orange and white, commands that say what they did, and tactical notes in place of the tasks outside a campaign. Written and reviewed in the three repositories on 2026-12-15; waits for the deployment and David's check in game.

Closed 2026-12-30, shipped and not checked in game (David: production is the test); see [untested-in-production](../docs/agents/untested-in-production.md).

### [FEAT-SITAC-LIVE-ANY-MISSION](FEAT-SITAC-LIVE-ANY-MISSION/PRD.md) · ✅

The SITAC's real time (radar, contact cards, transponder, BRAA, radio, actions) on any VEAF server running a VMCT mission, not only the campaign: the live feed moves out of `veafCampaign` into a module every mission loads, the bot serves it per server, the website gets a live map per server. Real time only, no `sitac` block (David, 2026-12-14). Starts by measuring the feed's cost on a full Open Training mission. Started on 2026-12-15: ticket 01 (the measurement) first, then a checkpoint with David.

Closed 2026-12-30, shipped and not checked in game (David: production is the test); see [untested-in-production](../docs/agents/untested-in-production.md).

### [CHORE-WEBSITE-CI-AND-TAILWIND](CHORE-WEBSITE-CI-AND-TAILWIND/PRD.md) · ✅

The website's CI builds the images and runs no test, no ruff, no linter; 4 ruff errors sit on `main`, eslint is not installed; and tailwind 4 was held back from the Dependabot batch (#305). Found on 2026-12-15; implementation started the same day. VEAF/website-2026#306 merged and deployed on 2026-12-15: the CI runs ruff, pytest, eslint, vue-tsc and vitest, the four checks are required on `main`, and tailwind 4 showed no visible change on 30 pages and the campaign map. Waiting for David's look at hover states and phone widths, which the bench did not measure.

Closed 2026-12-30, shipped and not checked in game (David: production is the test); see [untested-in-production](../docs/agents/untested-in-production.md).

### [FEAT-SITAC-NATO-NAMES](FEAT-SITAC-NATO-NAMES/PRD.md) · ✅

A table from DCS air defence types to their NATO names (« SA-11 Gadfly »), shown on the SITAC before the DCS type. Asked by David (2026-12-14); VMCT #1508 and VEAF/website-2026#303 merged and deployed on 2026-12-15. Waiting for David's check on the live SITAC.

Closed 2026-12-30, shipped and not checked in game (David: production is the test); see [untested-in-production](../docs/agents/untested-in-production.md).

### [FEAT-CAMPAIGN-SITAC-WEAPONS](FEAT-CAMPAIGN-SITAC-WEAPONS/PRD.md) · ✅

Missiles, bombs and rocket salvos (one icon per salvo) on the game master's real-time SITAC, and their impacts kept on a hideable layer for the running mission. Three tickets over VMCT, the bot plugin and the website. Decided by David (2026-12-10, options a + b); its precondition was met on 2026-12-14, David having used the real time on the Campagne server, and the implementation started that day. Ticket 05 (2026-12-16) adds the impacts of the weapons DCS cannot name, « Arme inconnue » on the map: waits on the next Campagne republication, then an AGM-88F of the mod fired on a site. Ticket 06 (2026-12-16) sends each aircraft's pressure altitude, for a true flight level on the contact cards: waits on the same republication, the bot and the website, then a level flight with the altimeter on 1013.

Closed 2026-12-30, shipped and not checked in game (David: production is the test); see [untested-in-production](../docs/agents/untested-in-production.md).

### [FEAT-SITAC-FLIGHT-RECORDING](FEAT-SITAC-FLIGHT-RECORDING/PRD.md) · ✅

The SITAC keeps the last 2 h of every flight (each side's view, drawings, tasks, cards) and can save them, record like a video recorder, or by schedule; replays on the site, export and import as one file with the radio. Driven from the site, Discord and the DCS chat, behind three roles. Asked by David (2026-12-18).

Closed 2026-12-30, shipped and not checked in game (David: production is the test); see [untested-in-production](../docs/agents/untested-in-production.md).

### [FEAT-SITAC-CARD-CONTENT](FEAT-SITAC-CARD-CONTENT/PRD.md) · ✅

Choose with checkboxes what the aircraft show on the map: the label's common checkboxes move to the « Fiches » tab, and the sheet that opens on a click gets its own. Also one colour per radio, worn on the map by the pilot who talks. Site and documentation only. Asked by David (2026-12-17). Implementation: VEAF/website-2026#328 (merged 2026-12-18) and VMCT #1531 (doc); waiting for the deployment and David's check on veaf.org.

Closed 2026-12-30, shipped and not checked in game (David: production is the test); see [untested-in-production](../docs/agents/untested-in-production.md).

### [FEAT-SITAC-ATC-OWN-SIDE](FEAT-SITAC-ATC-OWN-SIDE/PRD.md) · ✅

The controller's view of the SITAC shows only the selected side's airfields and their control zones (CTR, TMA…), not the enemy's. R, P and D areas stay visible to everyone (David, 2026-12-14). Asked by David (2026-12-14). Implementation: VEAF/website-2026#304, doc VMCT #1507, waiting for the review and the check on veaf.org.

Closed 2026-12-30, shipped and not checked in game (David: production is the test); see [untested-in-production](../docs/agents/untested-in-production.md).

### [FEAT-SITAC-BRAA-ON-SHEET](FEAT-SITAC-BRAA-ON-SHEET/PRD.md) · ✅

A contact's sheet on the SITAC lists the BRAA lines that touch it, each with a delete button, as the Radar panel's BRAA tab does. Asked by David (2026-12-14). Implementation: VEAF/website-2026#304, doc VMCT #1507, waiting for the review and the check on veaf.org.

Closed 2026-12-30, shipped and not checked in game (David: production is the test); see [untested-in-production](../docs/agents/untested-in-production.md).

### [FEAT-WEB-RADIO-PTT-PER-RADIO](FEAT-WEB-RADIO-PTT-PER-RADIO/PRD.md) · ✅

One push-to-talk key per radio in the website's live radio, set independently, instead of a single key on the selected radio. Asked by David (2026-12-14). Implementation: VEAF/website-2026#304, doc VMCT #1507, waiting for the review and the check on veaf.org.

Closed 2026-12-30, shipped and not checked in game (David: production is the test); see [untested-in-production](../docs/agents/untested-in-production.md).

### [FIX-CAMPAIGN-WALLCLOCK-NO-OS](FIX-CAMPAIGN-WALLCLOCK-NO-OS/PRD.md) · ✅

`veafCampaign.wallClock()` returns nil on the VEAF servers, which sanitize `os`: the SITAC loses `started` (so the website shows no controller contact card) and the times of the losses. Fallback through `io` + `lfs`, the modification time of a file written at most once per mission second (David, 2026-12-14, option a). Code done (VMCT PR), waiting for the check on a VEAF server: the website shows the controller contact card on a campaign player.

Closed 2026-12-30, shipped and not checked in game (David: production is the test); see [untested-in-production](../docs/agents/untested-in-production.md).

### [FEAT-SITAC-AIRSPACES](FEAT-SITAC-AIRSPACES/PRD.md) · ✅

Real airspaces (CTR, TMA, restricted zones) on the SITAC: fetched from openAIP (CC BY-NC 4.0, attributed) on the countries it covers, clipped per theatre and frozen in the repository, plus Syrian CTRs drawn by hand from a source, since openAIP has nothing for Syria, Lebanon and Jordan. Not the period theatres. Tickets over VMCT and the website (David, 2026-12-14: « a+b »); the LotATC ticket 04 is 🚫, David wants the controllers on the SITAC. Implementation started on 2026-12-14: VMCT #1503, VEAF/website-2026#299 (merged), waiting for the checks on the map.

Closed 2026-12-30, shipped and not checked in game (David: production is the test); see [untested-in-production](../docs/agents/untested-in-production.md).

### [FEAT-CAMPAIGN-SITAC-GAME-MASTER](FEAT-CAMPAIGN-SITAC-GAME-MASTER/PRD.md) · ✅

The game master on the SITAC, in one lot (David, 2026-12-13): part A, tasks posted on the campaign board with a `_task` marker command (the existing kinds, a new `defend` kind, free tasks with his own text); part B, actions in the running mission from the website's map (VEAF marker commands at a map point, the players' campaign menus), at the user's security level. 9 tickets. Implementation started on 2026-12-14 (VMCT `feature/FEAT-CAMPAIGN-SITAC-GAME-MASTER`, then the bot and the website).

Closed 2026-12-30, shipped and not checked in game (David: production is the test); see [untested-in-production](../docs/agents/untested-in-production.md).

### [FEAT-CAMPAIGN-SITAC-CONTROLLER](FEAT-CAMPAIGN-SITAC-CONTROLLER/PRD.md) · ✅

The controller (GCI and air traffic control) on the SITAC, in one lot (David, 2026-12-13): part A, a website role « Contrôleur » with the advanced pilot's picture in real time; part B, a scope like LotATC's without its radar simulation (heading, speed vector, trail, data blocks, BRAA and bullseye, filters, track list, threat circles, fuel and weapons); part C, the contact card (IFF and IDENT, callsign from a VEAF flights list, mission, zones, notes). 21 tickets across VMCT, the bot, the SRS gateway and the website. Parts A and B shipped and deployed on 2026-12-14; part C (tickets 15 to 21) in progress since 2026-12-14: the spike (15) found that the SRS server relays each client's transponder, so the IDENT tickets go on; one PR per repository: #1497 (VMCT, ticket 16), VEAF/VEAF-SRS-Gateway#9 and VEAF/DCSServerBot#24 (17), VEAF/website-2026#294 (18 to 21), open and not merged; the in-game check is to do.

Closed 2026-12-30, shipped and not checked in game (David: production is the test); see [untested-in-production](../docs/agents/untested-in-production.md).

### [FEAT-CAMPAIGN-SITAC-ACCESS](FEAT-CAMPAIGN-SITAC-ACCESS/PRD.md) · ✅

The SITAC and the radio give, server by server, what the mission gives in DCS: a campaign is private when its DCS server has a password (cadets and members are its base pilots), public otherwise (every logged-in account); the base pilot sees the F10 picture in real time and buys from the shop, the level above comes from the Discord roles by the in-game table (`veafpilots`), the game master does everything; real time costs one bot read per campaign, not per viewer. Six tickets over the bot, VMCT and the website (David, 2026-12-14). Shipped 2026-12-14 (bot #25, site #296, VMCT #1499); waiting for the in-game check in the PRD.

Closed 2026-12-30, shipped and not checked in game (David: production is the test); see [untested-in-production](../docs/agents/untested-in-production.md).

### [FEAT-CAMPAIGN-SITAC-ELEVATION](FEAT-CAMPAIGN-SITAC-ELEVATION/PRD.md) · ✅

A height with every SITAC coordinate: altitude for aircraft, DCS terrain elevation for ground units, zones, wrecks and markpoints. A markpoint asks a new bot route for DCS's elevation, MGRS and lat/lon, and a click on any point of the map uses the same route (ticket 06 of FEAT-CAMPAIGN-SITAC-UNITS, moved here). Four tickets over VMCT, the bot plugin and the website. Asked by David (2026-12-10). Shipped 2026-12-14 (VMCT #1496, bot #23, site #293); waiting for the in-game check in the PRD.

Closed 2026-12-30, shipped and not checked in game (David: production is the test); see [untested-in-production](../docs/agents/untested-in-production.md).

### [FEAT-CAMPAIGN-AIR-ECONOMY](FEAT-CAMPAIGN-AIR-ECONOMY/PRD.md) · ✅

Two stocks per side (David, 2026-12-13): an air stock made by the airbases pays everything that flies, a ground stock made by the factories, depots and background pays the rest; a side whose air stock cannot keep its CAP up concentrates on one priority base (CAP, supply, point defence). Both sides follow it. Taking or destroying the enemy's airbases empties his sky. 7 tickets across VMCT, the bot and the website. Implementation started on 2026-12-14 (VMCT branch `feature/FEAT-CAMPAIGN-AIR-ECONOMY`, then the bot and the website).

Closed 2026-12-30, shipped and not checked in game (David: production is the test); see [untested-in-production](../docs/agents/untested-in-production.md).

### [FEAT-CAMPAIGN-SITAC-LOSSES](FEAT-CAMPAIGN-SITAC-LOSSES/PRD.md) · ✅

Keep the destroyed units on the SITAC, in grey, on a layer that can be hidden: garrison wrecks already kept by VMCT, convoy vehicles and aircraft recorded for the running mission. Enemy wrecks by detection (revealed zone or destroyed by a player). Three tickets over VMCT, the bot plugin and the website. Asked by David (2026-12-10); implementation started on 2026-12-13 (VMCT, bot, website).

Closed 2026-12-30, shipped and not checked in game (David: production is the test); see [untested-in-production](../docs/agents/untested-in-production.md).

### [FEAT-CAMPAIGN-SAVE-HISTORY](FEAT-CAMPAIGN-SAVE-HISTORY/PRD.md) · ✅

Every campaign keeps a tiered history of its saves (10 in the current hour, 11 hourly, 30 daily) on the Storage Box behind the CDN, outside its public folder; a website admin page lists them, shows each on the frozen campaign map, and restores one after a before-restore copy (last 5 kept). Game masters restore only with no player connected; admins even with players, optionally warning them by DCS text, Discord and the SRS guard. Bot, website, VEAF-Servers. Decided by David (2026-12-13); implementation started the same day (bot, website, VEAF-Servers).

Closed 2026-12-30, shipped and not checked in game (David: production is the test); see [untested-in-production](../docs/agents/untested-in-production.md).

### [FEAT-CAMPAIGN-SITAC-RADIO-LISTEN](FEAT-CAMPAIGN-SITAC-RADIO-LISTEN/PRD.md) · ✅

Today one role, `ROLE_RADIO`, gates both hearing the live radio on the SITAC and sending. Add a listen-only role (`ROLE_RADIO_LISTEN`), with `ROLE_RADIO` including it and a radio ban removing only sending. Website-2026, one PR. Asked by David (2026-12-13), who accepted the four recommendations the same day; implementation started on website-2026 (branch `feature/campaign-sitac-radio-listen`).

Closed 2026-12-30, shipped and not checked in game (David: production is the test); see [untested-in-production](../docs/agents/untested-in-production.md).

### [FEAT-CAMPAIGN-SITAC-ENEMY-VISIBILITY](FEAT-CAMPAIGN-SITAC-ENEMY-VISIBILITY/PRD.md) · ✅

What « détecté » means on the SITAC: today an enemy ground unit is shown to the advanced pilot while its zone is reconnoitred or its convoy reported, no sensor involved, and the word clashes with the radar sense the ENEMY-AIRCRAFT lot will give it. Decided by David (2026-12-12): two levels, « renseigné » (garrison or convoy known: bought intelligence, spy, reported convoy) and « détecté » (each unit seen: low pass, drone, JTAC, and since ticket 04 a players' side radar). Ticket 04 done on the VMCT side; the in-game check by David is pending.

Closed 2026-12-30, shipped and not checked in game (David: production is the test); see [untested-in-production](../docs/agents/untested-in-production.md).

### [FIX-CAMPAIGN-SITAC-SUPPORT-ORBIT](FIX-CAMPAIGN-SITAC-SUPPORT-ORBIT/PRD.md) · ✅

The SITAC draws the tankers' and AWACS' Mission Editor orbit, cached once, while the SUPPORT module and the players' move markers send them elsewhere. Record the orbit `veafMove.moveTanker` gives and send that one. Reported by David (2026-12-10).

Closed 2026-12-30, shipped and not checked in game (David: production is the test); see [untested-in-production](../docs/agents/untested-in-production.md).

### [FIX-CAMPAIGN-CONVOY-INTEL-REMINDER](FIX-CAMPAIGN-CONVOY-INTEL-REMINDER/PRD.md) · ✅

An enemy column is reported once, at its departure: pilots who join later, or missed 20 s of text, never hear of it (Jisr al-Shughur, 2026-12-11). A reminder of the reported columns still on the road when a pilot takes a slot, and one alert to the side when an assault column comes within 15 km of its target. Decided by David (2026-12-11, options a + b).

Closed 2026-12-30, shipped and not checked in game (David: production is the test); see [untested-in-production](../docs/agents/untested-in-production.md).

### [FIX-CAMPAIGN-BOUGHT-FLIGHT-STUCK](FIX-CAMPAIGN-BOUGHT-FLIGHT-STUCK/PRD.md) · ✅

A bought `bomber_alone` sat on Hatay's ground for good: DCS found no taxi path for the B-1B, and the take-off timeout skips the players' flights, so 600 credits were lost. Take away and refund a bought flight stuck on the ground, and start the bomber from a field it can taxi on, measured, else in the air. Decided by David (2026-12-10, options a + b). Implemented 2026-12-13 (PR #1481): the refund, and the B-1B from Akrotiri or Gaziantep else in the air; waiting for David to measure in a local DCS which other Syria fields take a B-1B (ticket 02).

Closed 2026-12-30, shipped and not checked in game (David: production is the test); see [untested-in-production](../docs/agents/untested-in-production.md).

### [FIX-CAMPAIGN-FRIENDLY-BASE-LOGISTICS](FIX-CAMPAIGN-FRIENDLY-BASE-LOGISTICS/PRD.md) · ✅

A blue pilot on a blue rear base of the campaign had no CTLD logistics on 2026-12-07: the logistics module took the campaign's ownership for a capture (class A→B) and waited for ground troops a sleeping zone never puts in the world, and Abu al-Duhur's garrison stands out of the probe's 2 km. Two fixes decided by David: a friendly player wakes his zone, and a campaign base's logistic zone follows the campaign's owner with no troops required. Merged in #1450 (2026-12-08); waits for its in-game check, R61 of `DCS-SESSION-TODO.md`.

Closed 2026-12-30, shipped and not checked in game (David: production is the test); see [untested-in-production](../docs/agents/untested-in-production.md).

### [FIX-FATCOW-FARP-NO-SERVICE](FIX-FATCOW-FARP-NO-SERVICE/PRD.md) · ✅

The FARP a Fat Cow lays down gives no service while an enemy ground unit stands within 1.5 to 3 km: DCS makes it contested and the ground crew stops answering. Measured 2026-12-07 on the campaign mission through the bridge, with red CSAR ejected pilots (invisible, immortal) 158 m away; with `autoCapture(false)` the FARP stays blue and serves. The fix merged in VEAF/CTLD#361 (2026-12-08), after CTLD v2.2.0: it waits for a CTLD release, its vendoring here, then the in-game check.

Closed 2026-12-30, shipped and not checked in game (David: production is the test); see [untested-in-production](../docs/agents/untested-in-production.md).

### [FEAT-CAMPAIGN-SCENERY-SAVE](FEAT-CAMPAIGN-SCENERY-SAVE/PRD.md) · ✅

The destroyed scenery (11 203 objects, 768 KB, 90 % of the campaign state) is written to a file of its own only when something falls, not every minute, with the same two slots and keyword as FEAT-CAMPAIGN-SAVE-INCREMENTAL; the state falls from 972 KB to 204 KB on the Campagne save. Noted for later by David 2026-12-06; questions to read first are in the PRD.

Closed 2026-12-30, shipped and not checked in game (David: production is the test); see [untested-in-production](../docs/agents/untested-in-production.md).

### [FIX-RECON-OT-FINDINGS](FIX-RECON-OT-FINDINGS/PRD.md) · ✅

The recon commands taught by the eight Open Training photo shoots (2026-11-17/18): one combat zone active at a time, DCS's own screenshot with the window in the background, terrain warm-up and positions read at the grab, one shot per combat zone from the kneeboard's objectives, one ring per group with plural category labels, names shown last in `veaf-config.lua`, a guard on a copy without its spawn database, and fourteen unit types of the spawn database called by their DCS ids. Five tickets, done in the code; waits for an Open Training shot end to end in David's DCS.

Closed 2026-12-30, shipped and not checked in game (David: production is the test); see [untested-in-production](../docs/agents/untested-in-production.md).

### [FIX-MARTEAU-PLAY-FINDINGS](FIX-MARTEAU-PLAY-FINDINGS/PRD.md) · ✅

Fixes and rules from the evening of 2026-10-29 on Marteau du Golan, merged in #1221: AIEN counter-battery crash, the Opposition menu by default, a false CAP error, target coordinates in DDM + MGRS, four design rules, profiles that edit a combat zone by name, and a budget of recon photos. Waits for its in-game check, R53 of DCS-SESSION-TODO.md.

Closed 2026-12-30, shipped and not checked in game (David: production is the test); see [untested-in-production](../docs/agents/untested-in-production.md).

### [FIX-COWORK-SESSION-FINDINGS](FIX-COWORK-SESSION-FINDINGS/PRD.md) · ✅

What Trakdah's Claude Cowork session of 2026-10-25 ("Fire at Adler") taught us: five defects (briefing pictures, same-named waypoints, `~`, diversion fields, slots by era), security explained, the briefing in the kneeboard, the opposition's skill, route planning and a `set_route` action, Cowork in the docs. Thirteen tickets, done in the code; waits on one check in David's DCS: the kneeboard pages (ticket 09's skill measured 2026-12-07).

Closed 2026-12-30, shipped and not checked in game (David: production is the test); see [untested-in-production](../docs/agents/untested-in-production.md).

### [FEAT-FORCED-MISSION-OPTIONS](FEAT-FORCED-MISSION-OPTIONS/PRD.md) · ✅

The mission options a mission maker sets by hand in the editor — labels, F10 view, external views… — from `mission.forced_options` in `mission.yaml`, the F10 view per role, an MCP action, and the carrier deck lights following VEAF air operations. From the `dcs-re` study of the editor's Lua (2026-10-19), with a page of editor tips. Done on the tests; left: what DCS applies in game, and three editor actions (`DCS-SESSION-TODO.md` R52).

Closed 2026-12-30, shipped and not checked in game (David: production is the test); see [untested-in-production](../docs/agents/untested-in-production.md).

### [FEAT-OPPOSITION-ZERO-AIRCRAFT](FEAT-OPPOSITION-ZERO-AIRCRAFT/PRD.md) · ✅

An opposition level that sends no aircraft: *Opposition → Niveau → 0 avion* (or `_opposition 0`) keeps the QRA that scale with the opposition on the ground until the level is raised; a level followed down to 0 stays a count. Asked by David after *Kolkhida* mission 2. Done on the mocks; left: seeing Senaki's QRA stay down in game (`DCS-SESSION-TODO.md` R51).

Closed 2026-12-30, shipped and not checked in game (David: production is the test); see [untested-in-production](../docs/agents/untested-in-production.md).

### [FIX-OPEN-TRAINING-CAUCASUS-FINDINGS](FIX-OPEN-TRAINING-CAUCASUS-FINDINGS/PRD.md) · ✅

What recompiling the Caucasus Open Training v6 in 6.29.0 found, each fixed by hand in the mission: no game master slot nor vehicle control in any v6 scaffold, a CTLD catalogue upgrade seen only in game, no dashed line on the F10 map, and (found on GermanyCW-v6) a committed presets report that names the machine. Plus (found on Syria-v6) a presets channel dropped without a word. Five tickets, one PR; ticket 03 waits for a look in DCS (R49).

Closed 2026-12-30, shipped and not checked in game (David: production is the test); see [untested-in-production](../docs/agents/untested-in-production.md).

### [FIX-FARP-PLACEMENT](FIX-FARP-PLACEMENT/PRD.md) · ✅

A FARP placed in the jungle and on a slope with no warning (Marianas OT v6, seen in game). `add_farp` now checks its pad for trees (moved off them within 1 km, or `keep_position`) and slope (more than 3 m over 40 m) and says what it could not check; `veaf-tools dcs farp-spot` finds a flat, clear spot in DCS (#1125). Clearing the trees by trigger removed nothing in DCS and was taken out (ticket 02, two known limitations). Left: one live `farp-spot` run.

Closed 2026-12-30, shipped and not checked in game (David: production is the test); see [untested-in-production](../docs/agents/untested-in-production.md).

### [FEAT-CAP-WATCHDOG](FEAT-CAP-WATCHDOG/PRD.md) · ✅

A CAP weighs its targets' aspect, does not chase a cold one more than 40 km away, and gives each aircraft its own target (#187). The removal handle (#178) and cruise missiles were dropped. Done on the mocks; waits on R42 in `DCS-SESSION-TODO.md` — does DCS honour a task on one aircraft's controller.

Closed 2026-12-30, shipped and not checked in game (David: production is the test); see [untested-in-production](../docs/agents/untested-in-production.md).

### [FEAT-AWACS-ESCORT-COMMANDS](FEAT-AWACS-ESCORT-COMMANDS/PRD.md) · ✅

`-awacs` (an AWACS from its type, in Skynet, datalink on, optional escort) and `-escort` (fighters escorting the airplane next to the marker, or the pilot's own from F10). Done on the mocks; waits on R41 in `DCS-SESSION-TODO.md` — does the escort defend.

Closed 2026-12-30, shipped and not checked in game (David: production is the test); see [untested-in-production](../docs/agents/untested-in-production.md).

### [FEAT-CONVOY-UNDER-FIRE](FEAT-CONVOY-UNDER-FIRE/PRD.md) · ✅

A convoy that watches ahead for the enemy, splits when it sees one — the armed vehicles fight, the others flee at once — calls for CAS with smokes, and falls back behind terrain to a friendly place, instead of driving on while DCS lets it be destroyed. In `veafGroundAI`; DCS's behaviours measured in game first (2026-10-08). Merged on `develop` (#1099), seen working in game with the module hot-loaded; the demo step is in (VEAF-Demo-Mission-v6#2); R45 in `DCS-SESSION-TODO.md` checks the build.

Closed 2026-12-30, shipped and not checked in game (David: production is the test); see [untested-in-production](../docs/agents/untested-in-production.md).

### [FEAT-SUPPORT-ASK-ESCALATE](FEAT-SUPPORT-ASK-ESCALATE/PRD.md) · ✅

`@bot bug` / `@bot suggest` in an `/ask` thread opens `/bug` or `/suggest` pre-filled from the thread record, through the usual draft and confirmation; the answer's *Report a bug* button carries the whole thread too. Done on the fakes; waits on a check in the real Discord once the bot is redeployed.

Closed 2026-12-30, shipped and not checked in game (David: production is the test); see [untested-in-production](../docs/agents/untested-in-production.md).

### [FIX-COMBATMISSION-MENU-MISSING](FIX-COMBATMISSION-MENU-MISSING/PRD.md) · ✅

The generated config called `veafCombatMission.initialize()` before adding the missions, so the MISSIONS radio menu was never built; `initialize()` now comes after them. Done and tested; waits on its in-game check with the v6 demo mission. Ticket 02 fixes the 6.29.0 regression it caused: missions declared in a `mission-script.lua` put their « Activate mission » commands at the VEAF root; they now wait for MISSIONS, rebuilt once after the declarations.

Closed 2026-12-30, shipped and not checked in game (David: production is the test); see [untested-in-production](../docs/agents/untested-in-production.md).

### [FIX-RELAY-RENDERS-MARKDOWN](FIX-RELAY-RENDERS-MARKDOWN/PRD.md) · ✅

Comments relayed from GitHub to Discord showed their markup in a code block. Now a block quote with formatting applied, long comments split; one reading left in a real thread.

Closed 2026-12-30, shipped and not checked in game (David: production is the test); see [untested-in-production](../docs/agents/untested-in-production.md).

### [FIX-TRIPACK-FIELD-REPORTS](FIX-TRIPACK-FIELD-REPORTS/PRD.md) · ✅

Three defects from one 6.19.0 flight: Skynet dead and silent, naval groups dragged onto land, a QRA that scrambles and never engages. All landed (#917, #918, #921); R12 and R13 are the in-game readings.

Closed 2026-12-30, shipped and not checked in game (David: production is the test); see [untested-in-production](../docs/agents/untested-in-production.md).

### [FEAT-SRS-GATEWAY-BRIDGE](FEAT-SRS-GATEWAY-BRIDGE/PRD.md) · ✅

On a server run by DCSServerBot, `veafRadio` sends its SRS messages to the bot (`dcsbot.sendBotTable`), whose `srsgateway` plugin hands them to the VEAF SRS gateway; no exe started per message. Built 2026-12-07; waits on the deployment of the plugin and the gateway, then on one in-game check.

Closed 2026-12-30, shipped and not checked in game (David: production is the test); see [untested-in-production](../docs/agents/untested-in-production.md).

### [FEAT-ASSIST-AUTHORING](FEAT-ASSIST-AUTHORING/PRD.md) · ✅

Guided checklists written by an instructor (`control: bouton power sur main pwr`) instead of element ids, through a deterministic matcher. Delivered in #651; ticket 05 (another aircraft) paused by David.

Closed 2026-12-30 by David: the tool is delivered; a checklist for another aircraft will be a request of its own.

### [FEAT-CAMPAIGN-CHAINED-MISSIONS](FEAT-CAMPAIGN-CHAINED-MISSIONS/PRD.md) · ✅

A campaign of chained persistent missions: each mission covers a limited sector, has objectives (destruction first) and ends when they are met; `campaign next` builds the next one from a reduced bridgehead, and a national economy carries over, so the capacity destroyed in one sector lowers the enemy's starting stock in the next. Garrison and SAM tables become settable per campaign, so red can field Western or Israeli equipment while players stay blue. Framed by the control session on 2026-12-06 from David's Israel scenario on the Syria map; six tickets, one PR. Tickets 01 to 05 implemented on 2026-12-06 and waiting for flight checks (🧑); 06 (the Israel campaign) is not started.

Closed 2026-12-30 by David: the code is shipped, not checked in game ([untested-in-production](../docs/agents/untested-in-production.md)), and the Israel campaign is live since 2026-12-21 as « Le Rameau d'Olivier ».

### [CHORE-CAMPAIGN-FOLLOWUPS-2026-12-07](CHORE-CAMPAIGN-FOLLOWUPS-2026-12-07/PRD.md) · ✅

The loose ends of the evening of 2026-12-06. The campaign page of the site links `/documentation/latest/` in VEAF/VEAF-Servers#63; merging it and republishing the pages wait for the control session; the corrected public artifact is published (2026-12-13). The in-game checks are tracked by their own lots; the Israel campaign questions are David's.

Closed 2026-12-30 by David: the questions left were about the Israel campaign, live since 2026-12-21.

### [FIX-CAMPAIGN-SECOND-SERVER-FLIGHT](FIX-CAMPAIGN-SECOND-SERVER-FLIGHT/PRD.md) · ✅

What the second evening of "Bouclier de l'Oronte" on the Campagne server taught (2026-11-17): red aircraft that never take off at Taftanaz, a depot that repairs itself forever (decided: a depot has buildings to destroy), deliveries that bring a whole group back, helicopters and convoys that never arrive, freezes when a zone wakes, garrisons on roofs, a heavier air defence, per-pilot credits, the Campaign menu's admin commands last. Thirteen tickets, one PR, merged in #1310 (2026-11-18), shipped in 6.39.0. Waits for ticket 12's redraw of the red garrisons in the Oronte save (live server, server empty, David's go) and its in-game check; the other tickets' in-game checks are flight checks.

Closed 2026-12-30 by David: no redraw needed, the Oronte campaign restarted from scratch on 2026-12-21, on a build that holds the fix.

### [FIX-CAMPAIGN-THIRD-SERVER-FLIGHT](FIX-CAMPAIGN-THIRD-SERVER-FLIGHT/PRD.md) · ✅

What the third evening of "Bouclier de l'Oronte" taught (2026-11-19): a captured airfield offers no slot, since only the airbases owned at build time get Dynamic Slots; the sitac should show what Foothold's does. Scope decided by David: slots on every campaign airfield; players, ranking, ejected pilots, task board and support aircraft in the sitac block. Ten tickets, merged in #1321 (2026-11-20) and #1326 (2026-11-22), shipped in 6.39.0. Waits for ticket 08's redraw of the red garrisons in the Oronte save (live server, server empty, David's go: the same redraw as ticket 12 of FIX-CAMPAIGN-SECOND-SERVER-FLIGHT); the other tickets' in-game checks are flight checks.

Closed 2026-12-30 by David: no redraw needed, the Oronte campaign restarted from scratch on 2026-12-21, on a build that holds the fix.

### [FIX-CAMPAIGN-GROUP-LOSES-RADAR](FIX-CAMPAIGN-GROUP-LOSES-RADAR/PRD.md) · ✅

The IRIS-T SLM site of waypoint 9 (Jisr al-Shughur) is saved without its radar and command post, so Skynet refuses it and it cannot engage (Rex, 2026-12-07; the slope was suspected, not the cause). `recordPlaced` drops units on concrete or near a building without a log line. Log each unit dropped with its reason, place again a group that lost a part it cannot do without, and repair the saved site on the server. Three tickets. Tickets 01 and 02 merged in #1432 on 2026-12-07; ticket 03 waits for the next rebuild of the campaign mission, after the release.

Closed 2026-12-30 by David: nothing to repair, the Oronte campaign restarted from scratch on 2026-12-21, on a build that holds the fix.

### [ENRICH-DEFAULT-PRESETS](ENRICH-DEFAULT-PRESETS/PRD.md) · ✅

Broaden the shipped default radio presets, after phase 1 of the radio preset projection.

Closed 2026-12-30 by David: reached another way, the shipped role-based channel lists (ADR 0010) give every aircraft its presets.

### [FIX-CHATBOT-INDEX-PARTIAL-PROGRESS](FIX-CHATBOT-INDEX-PARTIAL-PROGRESS/PRD.md) · ✅

The documentation assistant's index had not been rebuilt since 2026-12-08: the job's 10-minute timeout killed every large rebuild, which lost all its embeddings, and the missing chunks then outgrew Gemini's 1000 a day. The progress is now saved after every batch and a daily run goes on from there. Merged on David's go (2026-12-17, #1516); waiting for a green daily run, expected on 2026-12-19.

Closed 2026-12-30 by David: the daily rebuild has been green since at least 2026-12-25.

### [CHORE-BUMP-SKYNET-AND-CTLD](CHORE-BUMP-SKYNET-AND-CTLD/PRD.md) · ✅

Skynet 3.5.0 → 3.7.0 and CTLD 2.1.0 → 2.1.1, from issue #1256: both vendored and merged in #1382 (2026-12-03), with the radio menu fix 3.7.0 called for. Not a mechanical bump: 3.6.0 changes how the network wakes and how HARM defence behaves, so it owes R56 of `DCS-SESSION-TODO.md`, no pilot needed but for the CTLD item. Then ticket 03, the answer owed to Flogas, who released both versions and asked David about the VMCT integration on 2026-11-08: David's go on the exact text.

Closed 2026-12-30 by David: both bumps shipped, not checked in game ([untested-in-production](../docs/agents/untested-in-production.md)); no answer is sent.

## 🚫 Won't fix

### [FEAT-CHERRY-PORTABLE-KIT](FEAT-CHERRY-PORTABLE-KIT/PRD.md) · 🚫

Study of a portable Cherry Studio shipped with prefilled data. Abandoned 2026-11-29: the starting backup restored first, then `ai-setup --only cherry`, does the job.

### [FIX-CAMPAIGN-SLOPE-AWARE-SITES](FIX-CAMPAIGN-SLOPE-AWARE-SITES/PRD.md) · 🚫

A SAM or artillery site is placed without looking at the slope. Closed 2026-12-07: the waypoint 9 failure that prompted it was a radar and a command post lost from the record, not the slope, and nothing shows a slope blocking a site. The nine placement points stay listed in ticket 01; reopen if a whole site still does not deploy once `FIX-CAMPAIGN-GROUP-LOSES-RADAR` is out.

### [REFACTOR-SPAWN-AIR-TEMPLATES](REFACTOR-SPAWN-AIR-TEMPLATES/PRD.md) · 🚫

How an air template is chosen for a spawn has no clear model (#284). Its one visible symptom (#240) is fixed; resume when a lot is already in this code.

Dropped 2026-12-30 by David: no gain for the players, and the visible symptom is fixed.

### [FEAT-RADIO-MENU-WATCH](FEAT-RADIO-MENU-WATCH/PRD.md) · 🚫

Watching the F10 menu in a real multiplayer mission: the parked ids of FIX-RADIO-MENU-ID-RECYCLING pile up for the whole mission, cost nothing measurable in single player up to 50 000 (2026-10-10), but what a server sends its clients is not measured. A `RADIO.menu_stats` option logs the menu's size and changes, to turn on for an OT; the whitepaper on DCS recycling menu ids, FR and EN, ships with it. Merged on `develop` (#1117). Ticket 03 closed by David on 2026-10-29: the menu works on the Open Training missions, the network was not measured. Left, ticket 04: DCS's clear binary shows an 8191-per-node ceiling the parked pool may hit, to settle with an in-game check before any fix.

Dropped 2026-12-30 by David: 01 to 03 are delivered; the ceiling of 04 was never seen. The log line and the designed fix stay in [untested-in-production](../docs/agents/untested-in-production.md).

### [FIX-CAMPAIGN-BOMBER-OWN-BOMB](FIX-CAMPAIGN-BOMBER-OWN-BOMB/PRD.md) · 🚫

A campaign B-1B with GBU-38 was hit by its own bomb 6 s after its first releases, at 8 147 m, 28 km out (raid 5 of FIX-CAMPAIGN-RAID-EFFECTIVENESS, 2026-12-08). The cause is not known; split from that lot by David. The code shows no cause; the lot logs the bomber and its bombs every second after a release, and waits for a raid in David's DCS (2026-12-13).

Dropped 2026-12-30 by David: seen once, cause unknown, not fixed. The leads and the log lines stay in [untested-in-production](../docs/agents/untested-in-production.md).

### [POC-DCS-DYNAMIC-WEATHER](POC-DCS-DYNAMIC-WEATHER/PRD.md) · 🚫

Measure DCS's dynamic weather on our server before using it in persistent campaigns: does it change during a mission, do clients see the same, what a restart gives. A test mission flown by two clients on Privé 2; answers go to the DCS traps and the campaign page. Until then, persistent campaigns take the bot's real weather (David, 2026-11-17).

Dropped 2026-12-30 by David: persistent campaigns keep the real weather the bot injects.
