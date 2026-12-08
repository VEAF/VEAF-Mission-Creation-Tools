# Active lots

[Back to the backlog](README.md)

Work started and not finished: in progress, waiting for a human, or deliberately paused.

## 🔄 In progress

### [FIX-CAMPAIGN-RAID-EFFECTIVENESS](FIX-CAMPAIGN-RAID-EFFECTIVENESS/PRD.md) · 🔄

The two bomber raids the Oronte players bought on 2026-12-07 hit nothing: flights taxied from the parking, the SEAD fired its HARMs one at a time and died, the B-1B's Mk-84 strung out over 5 km and killed no vehicle. David's four decisions (2026-12-08): runway take-off staggered, a SEAD salvo then home, GBU-38 one per vehicle, and the raid bought escorted or alone. Measured in game through the bridge.

### [FIX-CAMPAIGN-FRIENDLY-BASE-LOGISTICS](FIX-CAMPAIGN-FRIENDLY-BASE-LOGISTICS/PRD.md) · 🔄

A blue pilot on a blue rear base of the campaign had no CTLD logistics on 2026-12-07: the logistics module took the campaign's ownership for a capture (class A→B) and waited for ground troops a sleeping zone never puts in the world, and Abu al-Duhur's garrison stands out of the probe's 2 km. Two fixes decided by David: a friendly player wakes his zone, and a campaign base's logistic zone follows the campaign's owner with no troops required.

### [FEAT-CAMPAIGN-SITAC-PARITY](FEAT-CAMPAIGN-SITAC-PARITY/PRD.md) · 🔄

A real full-screen campaign map on the website, with a clean UI, carrying the 12 features the old SITAC had and the new one lost or half-kept (ruler, ranking and stats, cursor coordinates and formats, markpoints, settings, objectives, zoom labels, sortable tables, missions on the map, ejected pilots, freshness, language), and the convoy truck placed at the convoy's real progress for the game master or once detected (today always at two thirds of the line). The embedded view becomes a compact map. One repository (`VEAF/website-2026`), four tickets, mockup approved by David first (2026-12-07). Merged in VEAF/website-2026#252; VMCT names each convoy's group in the `sitac` block (#1449). Ticket 05 (David, 2026-12-07): sleeping zones seen at a glance, and why a zone is awake for the game master.

### [FEAT-CAMPAIGN-CHAINED-MISSIONS](FEAT-CAMPAIGN-CHAINED-MISSIONS/PRD.md) · 🔄

A campaign of chained persistent missions: each mission covers a limited sector, has objectives (destruction first) and ends when they are met; `campaign next` builds the next one from a reduced bridgehead, and a national economy carries over, so the capacity destroyed in one sector lowers the enemy's starting stock in the next. Garrison and SAM tables become settable per campaign, so red can field Western or Israeli equipment while players stay blue. Framed by the control session on 2026-12-06 from David's Israel scenario on the Syria map; six tickets, one PR. Tickets 01 to 05 implemented on 2026-12-06 and waiting for flight checks (🧑); 06 (the Israel campaign) is not started.

### [FEAT-CAMPAIGN-SUPPLY-DOC](FEAT-CAMPAIGN-SUPPLY-DOC/PRD.md) · 🔄

The persistent campaign documentation as a set, French and English (David, 2026-12-06): overview, set up, how it works, resupply and rebuilding, pilot guide, administer; `PERSISTENT_CAMPAIGN` stays the reference. Values read from the code.

### [FEAT-CAMPAIGN-SITAC-BORDERS](FEAT-CAMPAIGN-SITAC-BORDERS/PRD.md) · 🔄

The SITAC web map shows the territory borders like the F10 map (David, 2026-12-05): the `sitac` block gains `front` (border segments) and `territory` (each zone's cell and owner) as `[lat, lon]` points, from the F10 map's own geometry. This repository only; the drawing in `foothold-sitac` is a follow-up.

### [FEAT-CAMPAIGN-SITAC-ROUTES](FEAT-CAMPAIGN-SITAC-ROUTES/PRD.md) · 🔄

The SITAC web map shows the bullseye and the tankers' and AWACS's planned tracks like the F10 map (David, 2026-12-05): the `sitac` block gains `bullseye` per side, and each flying support gains `route` and `orbit` (Race-Track or Circle) read once from its Mission Editor group. This repository only; the drawing in `foothold-sitac` is a follow-up.

### [CHORE-BUMP-SKYNET-AND-CTLD](CHORE-BUMP-SKYNET-AND-CTLD/PRD.md) · 🔄

The vendored Skynet is still 3.5.0 while upstream is at 3.7.0, and CTLD is 2.1.0 against 2.1.1 — both open in the drift watch issue #1256 since 2026-11-30. Not a mechanical bump: 3.6.0 changes how the network wakes and how HARM defence behaves, so it owes an in-game check. Third ticket is the answer owed to Flogas, who released both versions, asked David about the VMCT integration on 2026-11-08 and has had no reply (noted 2026-12-03).

### [FEAT-CAMPAIGN-SITAC-UNITS](FEAT-CAMPAIGN-SITAC-UNITS/PRD.md) · 🔄

The website map gets levels: visitor (the SITAC as it is today, the bot's `public` view brought to that parity), advanced pilot (the places and routes of the players' side units plus the enemy units the campaign already considers detected: a revealed zone's garrison and the convoys, no aircraft), game master (every unit, detected or not; actions such as smoke come later). Resources and supply routes by level too: blue only for visitor and advanced pilot (the advanced one adds the blue supply deliveries with their phase), both sides for the game master. Clicking a unit or a zone gives DCS's own coordinates, in DMS or MGRS (the MGRS string written by VMCT from `coord.LLtoMGRS`); clicking any point comes later, after a measure of DCS's conversion on David's PC. Three repositories in order: a `units` block in the `sitac` block (VMCT), three views in the bot plugin, a role ladder, a unit layer and click coordinates on the website page. Decided by David 2026-12-05 after the plugin's `public` view proved poorer than the SITAC.

## 🧑 Waiting for a human

### [FIX-CAMPAIGN-GROUP-LOSES-RADAR](FIX-CAMPAIGN-GROUP-LOSES-RADAR/PRD.md) · 🧑

The IRIS-T SLM site of waypoint 9 (Jisr al-Shughur) is saved without its radar and command post, so Skynet refuses it and it cannot engage (Rex, 2026-12-07; the slope was suspected, not the cause). `recordPlaced` drops units on concrete or near a building without a log line. Log each unit dropped with its reason, place again a group that lost a part it cannot do without, and repair the saved site on the server. Three tickets. Tickets 01 and 02 merged in #1432 on 2026-12-07; ticket 03 waits for the next rebuild of the campaign mission, after the release.

### [FEAT-CAMPAIGN-SITAC-UNIT-ICONS](FEAT-CAMPAIGN-SITAC-UNIT-ICONS/PRD.md) · 🧑

One icon per unit family on the campaign map (David, 2026-12-08): the mission writes each unit's `role` (`sam`, `aaa`, `heavy_armor`, `light_vehicle`, `infantry`, `other`) from its DCS attributes, the bot passes it to the advanced pilot, the site draws the icon. Three PRs merged on 2026-12-08; David checks the icons once the site is redeployed, the bot updated and the mission rebuilt.

### [FEAT-CAMPAIGN-SCENERY-SAVE](FEAT-CAMPAIGN-SCENERY-SAVE/PRD.md) · 🧑

The destroyed scenery (11 203 objects, 768 KB, 90 % of the campaign state) is written to a file of its own only when something falls, not every minute, with the same two slots and keyword as FEAT-CAMPAIGN-SAVE-INCREMENTAL; the state falls from 972 KB to 204 KB on the Campagne save. Noted for later by David 2026-12-06; questions to read first are in the PRD.

### [FIX-CAMPAIGN-THIRD-SERVER-FLIGHT](FIX-CAMPAIGN-THIRD-SERVER-FLIGHT/PRD.md) · 🧑

What the third evening of "Bouclier de l'Oronte" taught (2026-11-19): a captured airfield offers no slot, since only the airbases owned at build time get Dynamic Slots; the sitac should show what Foothold's does. Scope decided by David: slots on every campaign airfield; players, ranking, ejected pilots, task board and support aircraft in the sitac block. Ten tickets, merged in #1321 (2026-11-20) and #1326 (2026-11-22), shipped in 6.39.0. Waits for ticket 08's redraw of the red garrisons in the Oronte save (live server, server empty, David's go: the same redraw as ticket 12 of FIX-CAMPAIGN-SECOND-SERVER-FLIGHT); the other tickets' in-game checks are flight checks.

### [FIX-RECON-OT-FINDINGS](FIX-RECON-OT-FINDINGS/PRD.md) · 🧑

The recon commands taught by the eight Open Training photo shoots (2026-11-17/18): one combat zone active at a time, DCS's own screenshot with the window in the background, terrain warm-up and positions read at the grab, one shot per combat zone from the kneeboard's objectives, one ring per group with plural category labels, names shown last in `veaf-config.lua`, a guard on a copy without its spawn database, and fourteen unit types of the spawn database called by their DCS ids. Five tickets, done in the code; waits for an Open Training shot end to end in David's DCS.

### [FIX-CAMPAIGN-SECOND-SERVER-FLIGHT](FIX-CAMPAIGN-SECOND-SERVER-FLIGHT/PRD.md) · 🧑

What the second evening of "Bouclier de l'Oronte" on the Campagne server taught (2026-11-17): red aircraft that never take off at Taftanaz, a depot that repairs itself forever (decided: a depot has buildings to destroy), deliveries that bring a whole group back, helicopters and convoys that never arrive, freezes when a zone wakes, garrisons on roofs, a heavier air defence, per-pilot credits, the Campaign menu's admin commands last. Thirteen tickets, one PR, merged in #1310 (2026-11-18), shipped in 6.39.0. Waits for ticket 12's redraw of the red garrisons in the Oronte save (live server, server empty, David's go) and its in-game check; the other tickets' in-game checks are flight checks.

### [FIX-MARTEAU-PLAY-FINDINGS](FIX-MARTEAU-PLAY-FINDINGS/PRD.md) · 🧑

Fixes and rules from the evening of 2026-10-29 on Marteau du Golan, merged in #1221: AIEN counter-battery crash, the Opposition menu by default, a false CAP error, target coordinates in DDM + MGRS, four design rules, profiles that edit a combat zone by name, and a budget of recon photos. Waits for its in-game check, R53 of DCS-SESSION-TODO.md.

### [FIX-COWORK-SESSION-FINDINGS](FIX-COWORK-SESSION-FINDINGS/PRD.md) · 🧑

What Trakdah's Claude Cowork session of 2026-10-25 ("Fire at Adler") taught us: five defects (briefing pictures, same-named waypoints, `~`, diversion fields, slots by era), security explained, the briefing in the kneeboard, the opposition's skill, route planning and a `set_route` action, Cowork in the docs. Thirteen tickets, done in the code; waits on one check in David's DCS: the kneeboard pages (ticket 09's skill measured 2026-12-07).

### [FEAT-FORCED-MISSION-OPTIONS](FEAT-FORCED-MISSION-OPTIONS/PRD.md) · 🧑

The mission options a mission maker sets by hand in the editor — labels, F10 view, external views… — from `mission.forced_options` in `mission.yaml`, the F10 view per role, an MCP action, and the carrier deck lights following VEAF air operations. From the `dcs-re` study of the editor's Lua (2026-10-19), with a page of editor tips. Done on the tests; left: what DCS applies in game, and three editor actions (`DCS-SESSION-TODO.md` R52).

### [FEAT-OPPOSITION-ZERO-AIRCRAFT](FEAT-OPPOSITION-ZERO-AIRCRAFT/PRD.md) · 🧑

An opposition level that sends no aircraft: *Opposition → Niveau → 0 avion* (or `_opposition 0`) keeps the QRA that scale with the opposition on the ground until the level is raised; a level followed down to 0 stays a count. Asked by David after *Kolkhida* mission 2. Done on the mocks; left: seeing Senaki's QRA stay down in game (`DCS-SESSION-TODO.md` R51).

### [FIX-OPEN-TRAINING-CAUCASUS-FINDINGS](FIX-OPEN-TRAINING-CAUCASUS-FINDINGS/PRD.md) · 🧑

What recompiling the Caucasus Open Training v6 in 6.29.0 found, each fixed by hand in the mission: no game master slot nor vehicle control in any v6 scaffold, a CTLD catalogue upgrade seen only in game, no dashed line on the F10 map, and (found on GermanyCW-v6) a committed presets report that names the machine. Plus (found on Syria-v6) a presets channel dropped without a word. Five tickets, one PR; ticket 03 waits for a look in DCS (R49).

### [FIX-FARP-PLACEMENT](FIX-FARP-PLACEMENT/PRD.md) · 🧑

A FARP placed in the jungle and on a slope with no warning (Marianas OT v6, seen in game). `add_farp` now checks its pad for trees (moved off them within 1 km, or `keep_position`) and slope (more than 3 m over 40 m) and says what it could not check; `veaf-tools dcs farp-spot` finds a flat, clear spot in DCS (#1125). Clearing the trees by trigger removed nothing in DCS and was taken out (ticket 02, two known limitations). Left: one live `farp-spot` run.

### [FIX-OPEN-TRAINING-MARIANAS-FINDINGS](FIX-OPEN-TRAINING-MARIANAS-FINDINGS/PRD.md) · 🧑

What building the Marianas Open Training v6 through the MCP found: a QRA group with a CAP task that landed, the carrier tanker taking the tankers' callsigns, no `loadout_from` on `add_air_group`, a weaponless J-11A and three mods in the shipped catalogue, read actions that disagreed, no ROE for a ground group, a placement warning that said nothing useful. Tickets 01–06 and 07's code done; left, ticket 07: the MarianaIslands sweeps in DCS.

### [FEAT-RADIO-MENU-WATCH](FEAT-RADIO-MENU-WATCH/PRD.md) · 🧑

Watching the F10 menu in a real multiplayer mission: the parked ids of FIX-RADIO-MENU-ID-RECYCLING pile up for the whole mission, cost nothing measurable in single player up to 50 000 (2026-10-10), but what a server sends its clients is not measured. A `RADIO.menu_stats` option logs the menu's size and changes, to turn on for an OT; the whitepaper on DCS recycling menu ids, FR and EN, ships with it. Merged on `develop` (#1117). Ticket 03 closed by David on 2026-10-29: the menu works on the Open Training missions, the network was not measured. Left, ticket 04: DCS's clear binary shows an 8191-per-node ceiling the parked pool may hit, to settle with an in-game check before any fix.

### [FEAT-CAP-WATCHDOG](FEAT-CAP-WATCHDOG/PRD.md) · 🧑

A CAP weighs its targets' aspect, does not chase a cold one more than 40 km away, and gives each aircraft its own target (#187). The removal handle (#178) and cruise missiles were dropped. Done on the mocks; waits on R42 in `DCS-SESSION-TODO.md` — does DCS honour a task on one aircraft's controller.

### [FEAT-AWACS-ESCORT-COMMANDS](FEAT-AWACS-ESCORT-COMMANDS/PRD.md) · 🧑

`-awacs` (an AWACS from its type, in Skynet, datalink on, optional escort) and `-escort` (fighters escorting the airplane next to the marker, or the pilot's own from F10). Done on the mocks; waits on R41 in `DCS-SESSION-TODO.md` — does the escort defend.

### [FEAT-CONVOY-UNDER-FIRE](FEAT-CONVOY-UNDER-FIRE/PRD.md) · 🧑

A convoy that watches ahead for the enemy, splits when it sees one — the armed vehicles fight, the others flee at once — calls for CAS with smokes, and falls back behind terrain to a friendly place, instead of driving on while DCS lets it be destroyed. In `veafGroundAI`; DCS's behaviours measured in game first (2026-10-08). Merged on `develop` (#1099), seen working in game with the module hot-loaded; the demo step is in (VEAF-Demo-Mission-v6#2); R45 in `DCS-SESSION-TODO.md` checks the build.

### [FEAT-SUPPORT-ASK-ESCALATE](FEAT-SUPPORT-ASK-ESCALATE/PRD.md) · 🧑

`@bot bug` / `@bot suggest` in an `/ask` thread opens `/bug` or `/suggest` pre-filled from the thread record, through the usual draft and confirmation; the answer's *Report a bug* button carries the whole thread too. Done on the fakes; waits on a check in the real Discord once the bot is redeployed.

### [FIX-COMBATMISSION-MENU-MISSING](FIX-COMBATMISSION-MENU-MISSING/PRD.md) · 🧑

The generated config called `veafCombatMission.initialize()` before adding the missions, so the MISSIONS radio menu was never built; `initialize()` now comes after them. Done and tested; waits on its in-game check with the v6 demo mission. Ticket 02 fixes the 6.29.0 regression it caused: missions declared in a `mission-script.lua` put their « Activate mission » commands at the VEAF root; they now wait for MISSIONS, rebuilt once after the declarations.

### [FIX-RELAY-RENDERS-MARKDOWN](FIX-RELAY-RENDERS-MARKDOWN/PRD.md) · 🧑

Comments relayed from GitHub to Discord showed their markup in a code block. Now a block quote with formatting applied, long comments split; one reading left in a real thread.

### [FIX-TRIPACK-FIELD-REPORTS](FIX-TRIPACK-FIELD-REPORTS/PRD.md) · 🧑

Three defects from one 6.19.0 flight: Skynet dead and silent, naval groups dragged onto land, a QRA that scrambles and never engages. All landed (#917, #918, #921); R12 and R13 are the in-game readings.

### [FEAT-SRS-GATEWAY-BRIDGE](FEAT-SRS-GATEWAY-BRIDGE/PRD.md) · 🧑

On a server run by DCSServerBot, `veafRadio` sends its SRS messages to the bot (`dcsbot.sendBotTable`), whose `srsgateway` plugin hands them to the VEAF SRS gateway; no exe started per message. Built 2026-12-07; waits on the deployment of the plugin and the gateway, then on one in-game check.

### [FEAT-CAMPAIGN-SITAC-REALTIME](FEAT-CAMPAIGN-SITAC-REALTIME/PRD.md) · 🧑

A "Real-time" switch for the game master on the website map: while it is on, the mission sends the players' aircraft every second and the ground units every 3 s to the bot, which serves them to the site; zones stay on the 60 s state file plus a push at each capture. On demand with a lease, so nothing runs when no game master looks (David, 2026-12-07). All three tickets built: VMCT #1446 and VEAF/DCSServerBot#7 merged, the website VEAF/website-2026#258. Waits for the deployment (site, bot, campaign mission rebuilt) and David's sight of the aircraft moving every second.

## ⏸ Paused

### [FEAT-ASSIST-AUTHORING](FEAT-ASSIST-AUTHORING/PRD.md) · ⏸

Guided checklists written by an instructor (`control: bouton power sur main pwr`) instead of element ids, through a deterministic matcher. Delivered in #651; ticket 05 (another aircraft) paused by David.

### [FEAT-BRIEFING-MAP](FEAT-BRIEFING-MAP/PRD.md) · ⏸

The briefing map drawn by the tools rather than by each mission's own script. Paused 2026-09-30: only missions built from the Open Training prompt need it.

### [POC-AUTO-TOWER](POC-AUTO-TOWER/PRD.md) · ⏸

An automatic tower in French that frames the human pilots only, triggered by where they are, with no voice or F10 input. The idea came from reviewing the LivingRadio mod, not kept for our servers. Paused 2026-11-16: noted, not for now. Revised 2026-12-07: built on the VEAF SRS gateway (`veafRadio` → DCSServerBot → gateway), every frequency of the airfield, proof of concept limited to entering and leaving the airfield zone.

### [REFACTOR-SPAWN-AIR-TEMPLATES](REFACTOR-SPAWN-AIR-TEMPLATES/PRD.md) · ⏸

How an air template is chosen for a spawn has no clear model (#284). Its one visible symptom (#240) is fixed; resume when a lot is already in this code.
