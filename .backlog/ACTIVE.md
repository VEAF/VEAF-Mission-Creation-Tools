# Active lots

[Back to the backlog](README.md)

Work started and not finished: in progress, waiting for a human, or deliberately paused.

## 🔄 In progress

### [FIX-CAMPAIGN-DIRECTED-FOLLOWUPS](FIX-CAMPAIGN-DIRECTED-FOLLOWUPS/PRD.md) · 🔄

Four defects the simulator found on the Israel campaign: a red raid targets the refugee camp, the raid almost never leaves under the air ceiling, a failed objective ends the whole persistent campaign (David chose to count it as failed instead, 2026-12-20), a directed attack keeps going once its objective is settled. Four tickets coded, one branch.

### [FEAT-CAMPAIGN-DIRECTED-OBJECTIVES](FEAT-CAMPAIGN-DIRECTED-OBJECTIVES/PRD.md) · 🔄

Red attacks a target the campaign chooses, under the rule that an automatic sortie never drains the stocks; then the objectives that need it: escort a humanitarian convoy, defend a refugee camp, military interdiction of a zone; plus `destroy_group` and « hold N minutes ». Six tickets, one PR, before the Israel campaign is written. Decided by David (2026-12-20).

### [FEAT-SITAC-LIVE-WEATHER](FEAT-SITAC-LIVE-WEATHER/PRD.md) · 🔄

The weather on a server's live map, outside a campaign: the « Météo » panel and each airfield's weather in its popup, from the functions the campaign's map already uses. Three parts: mission, bot, site. Best before the 6.44.0 release. Reported by David on Privé 1 (2026-12-17). Coded in the mission, the bot and the site, one pull request each, under review; the cost in DCS is R68.

### [FIX-DOC-REVIEW-6-44-LUA](FIX-DOC-REVIEW-6-44-LUA/PRD.md) · 🧑

`side` in an alias that fixes a country, and nine Lua bugs found while reviewing `LUA_API_REFERENCE`: ten tickets fixed in one PR. Ticket 10 waits for David's local DCS test of a `_teleport` on a piloted group.

### [FIX-CONVOY-SPLIT-LOSS](FIX-CONVOY-SPLIT-LOSS/PRD.md) · 🧑

A convoy's truck killed just after the convoy splits left no wreck on the campaign's map: the campaign learnt the new names of the unarmed vehicles too late. `veafGroundAI` now tells the campaign at the split and at the merge, tested on the mocks. Asked by David (2026-12-18). Waiting for the measurement in DCS (R67 of `DCS-SESSION-TODO.md`).

### [FEAT-SITAC-LIVE-GAPS](FEAT-SITAC-LIVE-GAPS/PRD.md) · 🧑

Three things the map missed: the wrecks of a detected convoy that an AI destroyed, and, on a server with no campaign, the bullseye and the weapons in flight. Asked by David (2026-12-17). Coded in the mission, the bot and the site; the mission's part passed in DCS on 2026-12-17. The three parts are deployed and the Open Trainings and the Campagne rebuilt since 2026-12-17. Waiting for the last check, what each reader sees on the website (R65 item 4).

### [FEAT-SITAC-CONTROLLER-PROFILE](FEAT-SITAC-CONTROLLER-PROFILE/PRD.md) · 🧑

The map gets a « Contrôleur » profile between Pilote and Maître de jeu: the same data as a pilot, with the controlling tools, its own layers, and real time and radar on at opening. Nothing is taken from the pilots. Decided by David (2026-12-16). Deployed the same day (VEAF/website-2026#320); waiting for David's check on a live server.

### [FEAT-CAMPAIGN-CONVOY-OVERFLIGHT](FEAT-CAMPAIGN-CONVOY-OVERFLIGHT/PRD.md) · 🧑

A player who passes within 3 km of an enemy convoy, under 1,500 m above the ground, detects it for ten minutes: its vehicles show at their real position on the website map. A low pass detected the zones only. The in-game tasks menu lists the enemy convoys too. Decided by David (2026-12-16). Coded and documented (tickets 01 and 03, step 1 of 02); the Campagne was rebuilt and restarted the same day; the check in game remains.

### [FEAT-SITAC-PILOT-SIDE-BY-SLOT](FEAT-SITAC-PILOT-SIDE-BY-SLOT/PRD.md) · 🧑

On a server's live map, a pilot in a red slot gets the red side's map instead of blue's: the bot gives the side of each slot by UCID, the website's backend imposes it. Option B, decided by David (2026-12-16). VEAF/DCSServerBot#29 and VEAF/website-2026#314 merged 2026-12-16, with no new route, no Lua hook change and no DCS restart. Waiting for David's check in game, once deployed.

### [FEAT-SITAC-LIVE-FEEDBACK](FEAT-SITAC-LIVE-FEEDBACK/PRD.md) · 🧑

David's first evening on the live map of the Open Training Syria (2026-12-15): the side and the profile to choose, enemies named by their type only, the airfields shown in their side's colour, airspaces in green, orange and white, commands that say what they did, and tactical notes in place of the tasks outside a campaign. Written and reviewed in the three repositories on 2026-12-15; waits for the deployment and David's check in game.

### [FEAT-SITAC-LIVE-ANY-MISSION](FEAT-SITAC-LIVE-ANY-MISSION/PRD.md) · 🔄

The SITAC's real time (radar, contact cards, transponder, BRAA, radio, actions) on any VEAF server running a VMCT mission, not only the campaign: the live feed moves out of `veafCampaign` into a module every mission loads, the bot serves it per server, the website gets a live map per server. Real time only, no `sitac` block (David, 2026-12-14). Starts by measuring the feed's cost on a full Open Training mission. Started on 2026-12-15: ticket 01 (the measurement) first, then a checkpoint with David.

### [FIX-CHATBOT-INDEX-PARTIAL-PROGRESS](FIX-CHATBOT-INDEX-PARTIAL-PROGRESS/PRD.md) · 🧑

The documentation assistant's index had not been rebuilt since 2026-12-08: the job's 10-minute timeout killed every large rebuild, which lost all its embeddings, and the missing chunks then outgrew Gemini's 1000 a day. The progress is now saved after every batch and a daily run goes on from there. Merged on David's go (2026-12-17, #1516); waiting for a green daily run, expected on 2026-12-19.

### [CHORE-WEBSITE-CI-AND-TAILWIND](CHORE-WEBSITE-CI-AND-TAILWIND/PRD.md) · 🧑

The website's CI builds the images and runs no test, no ruff, no linter; 4 ruff errors sit on `main`, eslint is not installed; and tailwind 4 was held back from the Dependabot batch (#305). Found on 2026-12-15; implementation started the same day. VEAF/website-2026#306 merged and deployed on 2026-12-15: the CI runs ruff, pytest, eslint, vue-tsc and vitest, the four checks are required on `main`, and tailwind 4 showed no visible change on 30 pages and the campaign map. Waiting for David's look at hover states and phone widths, which the bench did not measure.

### [FEAT-SITAC-NATO-NAMES](FEAT-SITAC-NATO-NAMES/PRD.md) · 🧑

A table from DCS air defence types to their NATO names (« SA-11 Gadfly »), shown on the SITAC before the DCS type. Asked by David (2026-12-14); VMCT #1508 and VEAF/website-2026#303 merged and deployed on 2026-12-15. Waiting for David's check on the live SITAC.

### [FEAT-CAMPAIGN-SITAC-WEAPONS](FEAT-CAMPAIGN-SITAC-WEAPONS/PRD.md) · 🧑

Missiles, bombs and rocket salvos (one icon per salvo) on the game master's real-time SITAC, and their impacts kept on a hideable layer for the running mission. Three tickets over VMCT, the bot plugin and the website. Decided by David (2026-12-10, options a + b); its precondition was met on 2026-12-14, David having used the real time on the Campagne server, and the implementation started that day. Ticket 05 (2026-12-16) adds the impacts of the weapons DCS cannot name, « Arme inconnue » on the map: waits on the next Campagne republication, then an AGM-88F of the mod fired on a site. Ticket 06 (2026-12-16) sends each aircraft's pressure altitude, for a true flight level on the contact cards: waits on the same republication, the bot and the website, then a level flight with the altimeter on 1013.

## 🧑 Waiting for a human

### [FEAT-SITAC-FLIGHT-RECORDING](FEAT-SITAC-FLIGHT-RECORDING/PRD.md) · 🧑

The SITAC keeps the last 2 h of every flight (each side's view, drawings, tasks, cards) and can save them, record like a video recorder, or by schedule; replays on the site, export and import as one file with the radio. Driven from the site, Discord and the DCS chat, behind three roles. Asked by David (2026-12-18).

### [FEAT-SITAC-CARD-CONTENT](FEAT-SITAC-CARD-CONTENT/PRD.md) · 🧑

Choose with checkboxes what the aircraft show on the map: the label's common checkboxes move to the « Fiches » tab, and the sheet that opens on a click gets its own. Also one colour per radio, worn on the map by the pilot who talks. Site and documentation only. Asked by David (2026-12-17). Implementation: VEAF/website-2026#328 (merged 2026-12-18) and VMCT #1531 (doc); waiting for the deployment and David's check on veaf.org.

### [FEAT-SITAC-ATC-OWN-SIDE](FEAT-SITAC-ATC-OWN-SIDE/PRD.md) · 🧑

The controller's view of the SITAC shows only the selected side's airfields and their control zones (CTR, TMA…), not the enemy's. R, P and D areas stay visible to everyone (David, 2026-12-14). Asked by David (2026-12-14). Implementation: VEAF/website-2026#304, doc VMCT #1507, waiting for the review and the check on veaf.org.

### [FEAT-SITAC-BRAA-ON-SHEET](FEAT-SITAC-BRAA-ON-SHEET/PRD.md) · 🧑

A contact's sheet on the SITAC lists the BRAA lines that touch it, each with a delete button, as the Radar panel's BRAA tab does. Asked by David (2026-12-14). Implementation: VEAF/website-2026#304, doc VMCT #1507, waiting for the review and the check on veaf.org.

### [FEAT-WEB-RADIO-PTT-PER-RADIO](FEAT-WEB-RADIO-PTT-PER-RADIO/PRD.md) · 🧑

One push-to-talk key per radio in the website's live radio, set independently, instead of a single key on the selected radio. Asked by David (2026-12-14). Implementation: VEAF/website-2026#304, doc VMCT #1507, waiting for the review and the check on veaf.org.

### [FIX-CAMPAIGN-WALLCLOCK-NO-OS](FIX-CAMPAIGN-WALLCLOCK-NO-OS/PRD.md) · 🧑

`veafCampaign.wallClock()` returns nil on the VEAF servers, which sanitize `os`: the SITAC loses `started` (so the website shows no controller contact card) and the times of the losses. Fallback through `io` + `lfs`, the modification time of a file written at most once per mission second (David, 2026-12-14, option a). Code done (VMCT PR), waiting for the check on a VEAF server: the website shows the controller contact card on a campaign player.

### [FEAT-SITAC-AIRSPACES](FEAT-SITAC-AIRSPACES/PRD.md) · 🧑

Real airspaces (CTR, TMA, restricted zones) on the SITAC: fetched from openAIP (CC BY-NC 4.0, attributed) on the countries it covers, clipped per theatre and frozen in the repository, plus Syrian CTRs drawn by hand from a source, since openAIP has nothing for Syria, Lebanon and Jordan. Not the period theatres. Tickets over VMCT and the website (David, 2026-12-14: « a+b »); the LotATC ticket 04 is 🚫, David wants the controllers on the SITAC. Implementation started on 2026-12-14: VMCT #1503, VEAF/website-2026#299 (merged), waiting for the checks on the map.

### [FEAT-CAMPAIGN-SITAC-GAME-MASTER](FEAT-CAMPAIGN-SITAC-GAME-MASTER/PRD.md) · 🧑

The game master on the SITAC, in one lot (David, 2026-12-13): part A, tasks posted on the campaign board with a `_task` marker command (the existing kinds, a new `defend` kind, free tasks with his own text); part B, actions in the running mission from the website's map (VEAF marker commands at a map point, the players' campaign menus), at the user's security level. 9 tickets. Implementation started on 2026-12-14 (VMCT `feature/FEAT-CAMPAIGN-SITAC-GAME-MASTER`, then the bot and the website).

### [FEAT-CAMPAIGN-SITAC-CONTROLLER](FEAT-CAMPAIGN-SITAC-CONTROLLER/PRD.md) · 🧑

The controller (GCI and air traffic control) on the SITAC, in one lot (David, 2026-12-13): part A, a website role « Contrôleur » with the advanced pilot's picture in real time; part B, a scope like LotATC's without its radar simulation (heading, speed vector, trail, data blocks, BRAA and bullseye, filters, track list, threat circles, fuel and weapons); part C, the contact card (IFF and IDENT, callsign from a VEAF flights list, mission, zones, notes). 21 tickets across VMCT, the bot, the SRS gateway and the website. Parts A and B shipped and deployed on 2026-12-14; part C (tickets 15 to 21) in progress since 2026-12-14: the spike (15) found that the SRS server relays each client's transponder, so the IDENT tickets go on; one PR per repository: #1497 (VMCT, ticket 16), VEAF/VEAF-SRS-Gateway#9 and VEAF/DCSServerBot#24 (17), VEAF/website-2026#294 (18 to 21), open and not merged; the in-game check is to do.

### [FEAT-SITAC-AIRFIELD-DIAGRAMS](FEAT-SITAC-AIRFIELD-DIAGRAMS/PRD.md) · 🧑

Airfield diagrams on the SITAC, drawn in vector from DCS's own data at their exact place: runways, parking, frequencies, TACAN, ILS with its extended centreline. The capture kit dumps the runways, `veaf-build` writes one file per theatre, the website draws an « Aérodromes » layer. Real charts as images are left for later. Decided by David (2026-12-10, option a). Implementation started on 2026-12-14 (VMCT `feature/FEAT-SITAC-AIRFIELD-DIAGRAMS`, tickets 01 and 02; then the website, ticket 03). Shipped 2026-12-14 (VMCT #1498, site #295); runways of ten theatres captured by David on 2026-12-14; waiting for the check on veaf.org, and the capture of MarianasWWII, Iraq, Kola and Nevada.

### [FEAT-CAMPAIGN-SITAC-ACCESS](FEAT-CAMPAIGN-SITAC-ACCESS/PRD.md) · 🧑

The SITAC and the radio give, server by server, what the mission gives in DCS: a campaign is private when its DCS server has a password (cadets and members are its base pilots), public otherwise (every logged-in account); the base pilot sees the F10 picture in real time and buys from the shop, the level above comes from the Discord roles by the in-game table (`veafpilots`), the game master does everything; real time costs one bot read per campaign, not per viewer. Six tickets over the bot, VMCT and the website (David, 2026-12-14). Shipped 2026-12-14 (bot #25, site #296, VMCT #1499); waiting for the in-game check in the PRD.

### [FEAT-CAMPAIGN-SITAC-ELEVATION](FEAT-CAMPAIGN-SITAC-ELEVATION/PRD.md) · 🧑

A height with every SITAC coordinate: altitude for aircraft, DCS terrain elevation for ground units, zones, wrecks and markpoints. A markpoint asks a new bot route for DCS's elevation, MGRS and lat/lon, and a click on any point of the map uses the same route (ticket 06 of FEAT-CAMPAIGN-SITAC-UNITS, moved here). Four tickets over VMCT, the bot plugin and the website. Asked by David (2026-12-10). Shipped 2026-12-14 (VMCT #1496, bot #23, site #293); waiting for the in-game check in the PRD.

### [FEAT-CAMPAIGN-AIR-ECONOMY](FEAT-CAMPAIGN-AIR-ECONOMY/PRD.md) · 🧑

Two stocks per side (David, 2026-12-13): an air stock made by the airbases pays everything that flies, a ground stock made by the factories, depots and background pays the rest; a side whose air stock cannot keep its CAP up concentrates on one priority base (CAP, supply, point defence). Both sides follow it. Taking or destroying the enemy's airbases empties his sky. 7 tickets across VMCT, the bot and the website. Implementation started on 2026-12-14 (VMCT branch `feature/FEAT-CAMPAIGN-AIR-ECONOMY`, then the bot and the website).

### [FEAT-CAMPAIGN-REX-FEEDBACK-2026-12-12](FEAT-CAMPAIGN-REX-FEEDBACK-2026-12-12/PRD.md) · 🧑

Rex's feedback after flying Oronte mission 1: a bought capture helicopter dies at once and blocks the next one (defect), enemy fighters spawning over the players, a harder enemy (Tor M2, Pantsir, fighters), friendly assault convoys leaving on their own, events (JTAC, convoy calling for support), civilian traffic, a friendly CAP going up on its own, the time left on every campaign timer (capture, rebuild, assault). Eight tickets; 01 first, the others for David to choose. Ticket 01 implemented (2026-12-13, VMCT #1483), waiting for its local in-game check; ticket 02 (no take-off from a field a player flies over) done and 08 (the time left, in game and in the sitac block) done in VMCT, its bot and website part left; 03 (a Tor M2 or a Pantsir in every red garrison, MiG-29S with R-77, one CAP per fighter, `Excellent` pilots) implemented, in review, then 07 in David's order; 04 to 06 wait for his word.

### [FEAT-CAMPAIGN-SITAC-LOSSES](FEAT-CAMPAIGN-SITAC-LOSSES/PRD.md) · 🧑

Keep the destroyed units on the SITAC, in grey, on a layer that can be hidden: garrison wrecks already kept by VMCT, convoy vehicles and aircraft recorded for the running mission. Enemy wrecks by detection (revealed zone or destroyed by a player). Three tickets over VMCT, the bot plugin and the website. Asked by David (2026-12-10); implementation started on 2026-12-13 (VMCT, bot, website).

### [FEAT-CAMPAIGN-SAVE-HISTORY](FEAT-CAMPAIGN-SAVE-HISTORY/PRD.md) · 🧑

Every campaign keeps a tiered history of its saves (10 in the current hour, 11 hourly, 30 daily) on the Storage Box behind the CDN, outside its public folder; a website admin page lists them, shows each on the frozen campaign map, and restores one after a before-restore copy (last 5 kept). Game masters restore only with no player connected; admins even with players, optionally warning them by DCS text, Discord and the SRS guard. Bot, website, VEAF-Servers. Decided by David (2026-12-13); implementation started the same day (bot, website, VEAF-Servers).

### [FEAT-CAMPAIGN-SITAC-RADIO-LISTEN](FEAT-CAMPAIGN-SITAC-RADIO-LISTEN/PRD.md) · 🧑

Today one role, `ROLE_RADIO`, gates both hearing the live radio on the SITAC and sending. Add a listen-only role (`ROLE_RADIO_LISTEN`), with `ROLE_RADIO` including it and a radio ban removing only sending. Website-2026, one PR. Asked by David (2026-12-13), who accepted the four recommendations the same day; implementation started on website-2026 (branch `feature/campaign-sitac-radio-listen`).

### [FEAT-CAMPAIGN-SITAC-ENEMY-VISIBILITY](FEAT-CAMPAIGN-SITAC-ENEMY-VISIBILITY/PRD.md) · 🧑

What « détecté » means on the SITAC: today an enemy ground unit is shown to the advanced pilot while its zone is reconnoitred or its convoy reported, no sensor involved, and the word clashes with the radar sense the ENEMY-AIRCRAFT lot will give it. Decided by David (2026-12-12): two levels, « renseigné » (garrison or convoy known: bought intelligence, spy, reported convoy) and « détecté » (each unit seen: low pass, drone, JTAC, and since ticket 04 a players' side radar). Ticket 04 done on the VMCT side; the in-game check by David is pending.


### [FEAT-CAMPAIGN-CHAINED-MISSIONS](FEAT-CAMPAIGN-CHAINED-MISSIONS/PRD.md) · 🧑

A campaign of chained persistent missions: each mission covers a limited sector, has objectives (destruction first) and ends when they are met; `campaign next` builds the next one from a reduced bridgehead, and a national economy carries over, so the capacity destroyed in one sector lowers the enemy's starting stock in the next. Garrison and SAM tables become settable per campaign, so red can field Western or Israeli equipment while players stay blue. Framed by the control session on 2026-12-06 from David's Israel scenario on the Syria map; six tickets, one PR. Tickets 01 to 05 implemented on 2026-12-06 and waiting for flight checks (🧑); 06 (the Israel campaign) is not started.

### [FIX-CAMPAIGN-SITAC-SUPPORT-ORBIT](FIX-CAMPAIGN-SITAC-SUPPORT-ORBIT/PRD.md) · 🧑

The SITAC draws the tankers' and AWACS' Mission Editor orbit, cached once, while the SUPPORT module and the players' move markers send them elsewhere. Record the orbit `veafMove.moveTanker` gives and send that one. Reported by David (2026-12-10).

### [FIX-CAMPAIGN-CONVOY-INTEL-REMINDER](FIX-CAMPAIGN-CONVOY-INTEL-REMINDER/PRD.md) · 🧑

An enemy column is reported once, at its departure: pilots who join later, or missed 20 s of text, never hear of it (Jisr al-Shughur, 2026-12-11). A reminder of the reported columns still on the road when a pilot takes a slot, and one alert to the side when an assault column comes within 15 km of its target. Decided by David (2026-12-11, options a + b).

### [CHORE-CAMPAIGN-FOLLOWUPS-2026-12-07](CHORE-CAMPAIGN-FOLLOWUPS-2026-12-07/PRD.md) · 🧑

The loose ends of the evening of 2026-12-06. The campaign page of the site links `/documentation/latest/` in VEAF/VEAF-Servers#63; merging it and republishing the pages wait for the control session; the corrected public artifact is published (2026-12-13). The in-game checks are tracked by their own lots; the Israel campaign questions are David's.

### [FIX-CAMPAIGN-BOMBER-OWN-BOMB](FIX-CAMPAIGN-BOMBER-OWN-BOMB/PRD.md) · 🧑

A campaign B-1B with GBU-38 was hit by its own bomb 6 s after its first releases, at 8 147 m, 28 km out (raid 5 of FIX-CAMPAIGN-RAID-EFFECTIVENESS, 2026-12-08). The cause is not known; split from that lot by David. The code shows no cause; the lot logs the bomber and its bombs every second after a release, and waits for a raid in David's DCS (2026-12-13).

### [FIX-DCS-CHECKS-2026-12-07](FIX-DCS-CHECKS-2026-12-07/PRD.md) · 🧑

What the in-game checks of 2026-12-07 found: an escort does not follow a group added by script (so the `-awacs` escort never joins), a CAP chases a leaving target far out of its zone with no watchdog order, a tanker moved by `veafMove` comes back in DCS's Tanker menu after 2.5 min instead of 1, an alias command drops `delayed` (`-cap fox3, delayed 30` spawns at once), a FARP laid around a landed helicopter is missing from its CTLD menu until it takes off, and an `Invisible FARP` resists explosions. Five tickets, all measured through the bridge. Implemented 2026-12-13: the tanker teleported facing its leg (03), the CAP rid of its template's unbounded `EngageTargets` (02), the FARP troop zone announced to CTLD (05), ticket 04 done earlier (#1469); each waits for its in-game check, and ticket 01 for the discriminating run written in it (DCS needed).

### [FIX-CAMPAIGN-BOUGHT-FLIGHT-STUCK](FIX-CAMPAIGN-BOUGHT-FLIGHT-STUCK/PRD.md) · 🧑

A bought `bomber_alone` sat on Hatay's ground for good: DCS found no taxi path for the B-1B, and the take-off timeout skips the players' flights, so 600 credits were lost. Take away and refund a bought flight stuck on the ground, and start the bomber from a field it can taxi on, measured, else in the air. Decided by David (2026-12-10, options a + b). Implemented 2026-12-13 (PR #1481): the refund, and the B-1B from Akrotiri or Gaziantep else in the air; waiting for David to measure in a local DCS which other Syria fields take a B-1B (ticket 02).

### [FIX-CAMPAIGN-FRIENDLY-BASE-LOGISTICS](FIX-CAMPAIGN-FRIENDLY-BASE-LOGISTICS/PRD.md) · 🧑

A blue pilot on a blue rear base of the campaign had no CTLD logistics on 2026-12-07: the logistics module took the campaign's ownership for a capture (class A→B) and waited for ground troops a sleeping zone never puts in the world, and Abu al-Duhur's garrison stands out of the probe's 2 km. Two fixes decided by David: a friendly player wakes his zone, and a campaign base's logistic zone follows the campaign's owner with no troops required. Merged in #1450 (2026-12-08); waits for its in-game check, R61 of `DCS-SESSION-TODO.md`.

### [CHORE-BUMP-SKYNET-AND-CTLD](CHORE-BUMP-SKYNET-AND-CTLD/PRD.md) · 🧑

Skynet 3.5.0 → 3.7.0 and CTLD 2.1.0 → 2.1.1, from issue #1256: both vendored and merged in #1382 (2026-12-03), with the radio menu fix 3.7.0 called for. Not a mechanical bump: 3.6.0 changes how the network wakes and how HARM defence behaves, so it owes R56 of `DCS-SESSION-TODO.md`, no pilot needed but for the CTLD item. Then ticket 03, the answer owed to Flogas, who released both versions and asked David about the VMCT integration on 2026-11-08: David's go on the exact text.

### [FIX-FATCOW-FARP-NO-SERVICE](FIX-FATCOW-FARP-NO-SERVICE/PRD.md) · 🧑

The FARP a Fat Cow lays down gives no service while an enemy ground unit stands within 1.5 to 3 km: DCS makes it contested and the ground crew stops answering. Measured 2026-12-07 on the campaign mission through the bridge, with red CSAR ejected pilots (invisible, immortal) 158 m away; with `autoCapture(false)` the FARP stays blue and serves. The fix merged in VEAF/CTLD#361 (2026-12-08), after CTLD v2.2.0: it waits for a CTLD release, its vendoring here, then the in-game check.

### [FIX-CAMPAIGN-GROUP-LOSES-RADAR](FIX-CAMPAIGN-GROUP-LOSES-RADAR/PRD.md) · 🧑

The IRIS-T SLM site of waypoint 9 (Jisr al-Shughur) is saved without its radar and command post, so Skynet refuses it and it cannot engage (Rex, 2026-12-07; the slope was suspected, not the cause). `recordPlaced` drops units on concrete or near a building without a log line. Log each unit dropped with its reason, place again a group that lost a part it cannot do without, and repair the saved site on the server. Three tickets. Tickets 01 and 02 merged in #1432 on 2026-12-07; ticket 03 waits for the next rebuild of the campaign mission, after the release.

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

## ⏸ Paused

### [FEAT-LIVE-GAME-MASTER](FEAT-LIVE-GAME-MASTER/PRD.md) · ⏸

Claude acting in a running mission while the squadron flies — spawn, destroy, move convoys, text and voice messages — from the conversation, never with raw Lua. Rewritten 2026-12-14 on the bot (the route the website's game master already uses, opened to any mission) and the mission's own SRS voice through the gateway, instead of the `dcs-serve` bridge and an SSH tunnel; paused by David the same day. D1, D4 and D6 as rewritten wait for his confirmation.

### [FEAT-ASSIST-AUTHORING](FEAT-ASSIST-AUTHORING/PRD.md) · ⏸

Guided checklists written by an instructor (`control: bouton power sur main pwr`) instead of element ids, through a deterministic matcher. Delivered in #651; ticket 05 (another aircraft) paused by David.

### [FEAT-BRIEFING-MAP](FEAT-BRIEFING-MAP/PRD.md) · ⏸

The briefing map drawn by the tools rather than by each mission's own script. Paused 2026-09-30: only missions built from the Open Training prompt need it.

### [POC-AUTO-TOWER](POC-AUTO-TOWER/PRD.md) · ⏸

An automatic tower in French that frames the human pilots only, triggered by where they are, with no voice or F10 input. The idea came from reviewing the LivingRadio mod, not kept for our servers. Paused 2026-11-16: noted, not for now. Revised 2026-12-07: built on the VEAF SRS gateway (`veafRadio` → DCSServerBot → gateway), every frequency of the airfield, proof of concept limited to entering and leaving the airfield zone.

### [REFACTOR-SPAWN-AIR-TEMPLATES](REFACTOR-SPAWN-AIR-TEMPLATES/PRD.md) · ⏸

How an air template is chosen for a spawn has no clear model (#284). Its one visible symptom (#240) is fixed; resume when a lot is already in this code.
