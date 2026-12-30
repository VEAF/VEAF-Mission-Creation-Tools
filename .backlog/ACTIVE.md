# Active lots

[Back to the backlog](README.md)

Work started and not finished: in progress, waiting for a human, or deliberately paused.

## 🔄 In progress

Nothing.

## 🧑 Waiting for a human

### [FIX-CHATBOT-INDEX-PARTIAL-PROGRESS](FIX-CHATBOT-INDEX-PARTIAL-PROGRESS/PRD.md) · 🧑

The documentation assistant's index had not been rebuilt since 2026-12-08: the job's 10-minute timeout killed every large rebuild, which lost all its embeddings, and the missing chunks then outgrew Gemini's 1000 a day. The progress is now saved after every batch and a daily run goes on from there. Merged on David's go (2026-12-17, #1516); waiting for a green daily run, expected on 2026-12-19.

### [FEAT-CAMPAIGN-CHAINED-MISSIONS](FEAT-CAMPAIGN-CHAINED-MISSIONS/PRD.md) · 🧑

A campaign of chained persistent missions: each mission covers a limited sector, has objectives (destruction first) and ends when they are met; `campaign next` builds the next one from a reduced bridgehead, and a national economy carries over, so the capacity destroyed in one sector lowers the enemy's starting stock in the next. Garrison and SAM tables become settable per campaign, so red can field Western or Israeli equipment while players stay blue. Framed by the control session on 2026-12-06 from David's Israel scenario on the Syria map; six tickets, one PR. Tickets 01 to 05 implemented on 2026-12-06 and waiting for flight checks (🧑); 06 (the Israel campaign) is not started.

Since 2026-12-30: 01 to 05 done, not checked in game ([untested-in-production](../docs/agents/untested-in-production.md)); 06, the Israel campaign, waits for David's answer on the pilots' modules.

### [CHORE-CAMPAIGN-FOLLOWUPS-2026-12-07](CHORE-CAMPAIGN-FOLLOWUPS-2026-12-07/PRD.md) · 🧑

The loose ends of the evening of 2026-12-06. The campaign page of the site links `/documentation/latest/` in VEAF/VEAF-Servers#63; merging it and republishing the pages wait for the control session; the corrected public artifact is published (2026-12-13). The in-game checks are tracked by their own lots; the Israel campaign questions are David's.

Since 2026-12-30: 01 done; 02 waits for David's answers on the Israel campaign.

### [CHORE-BUMP-SKYNET-AND-CTLD](CHORE-BUMP-SKYNET-AND-CTLD/PRD.md) · 🧑

Skynet 3.5.0 → 3.7.0 and CTLD 2.1.0 → 2.1.1, from issue #1256: both vendored and merged in #1382 (2026-12-03), with the radio menu fix 3.7.0 called for. Not a mechanical bump: 3.6.0 changes how the network wakes and how HARM defence behaves, so it owes R56 of `DCS-SESSION-TODO.md`, no pilot needed but for the CTLD item. Then ticket 03, the answer owed to Flogas, who released both versions and asked David about the VMCT integration on 2026-11-08: David's go on the exact text.

Since 2026-12-30: both bumps shipped, not checked in game ([untested-in-production](../docs/agents/untested-in-production.md)); left: David's go on the text of the answer to Flogas (03).

### [FIX-CAMPAIGN-GROUP-LOSES-RADAR](FIX-CAMPAIGN-GROUP-LOSES-RADAR/PRD.md) · 🧑

The IRIS-T SLM site of waypoint 9 (Jisr al-Shughur) is saved without its radar and command post, so Skynet refuses it and it cannot engage (Rex, 2026-12-07; the slope was suspected, not the cause). `recordPlaced` drops units on concrete or near a building without a log line. Log each unit dropped with its reason, place again a group that lost a part it cannot do without, and repair the saved site on the server. Three tickets. Tickets 01 and 02 merged in #1432 on 2026-12-07; ticket 03 waits for the next rebuild of the campaign mission, after the release.

### [FIX-CAMPAIGN-THIRD-SERVER-FLIGHT](FIX-CAMPAIGN-THIRD-SERVER-FLIGHT/PRD.md) · 🧑

What the third evening of "Bouclier de l'Oronte" taught (2026-11-19): a captured airfield offers no slot, since only the airbases owned at build time get Dynamic Slots; the sitac should show what Foothold's does. Scope decided by David: slots on every campaign airfield; players, ranking, ejected pilots, task board and support aircraft in the sitac block. Ten tickets, merged in #1321 (2026-11-20) and #1326 (2026-11-22), shipped in 6.39.0. Waits for ticket 08's redraw of the red garrisons in the Oronte save (live server, server empty, David's go: the same redraw as ticket 12 of FIX-CAMPAIGN-SECOND-SERVER-FLIGHT); the other tickets' in-game checks are flight checks.

### [FIX-CAMPAIGN-SECOND-SERVER-FLIGHT](FIX-CAMPAIGN-SECOND-SERVER-FLIGHT/PRD.md) · 🧑

What the second evening of "Bouclier de l'Oronte" on the Campagne server taught (2026-11-17): red aircraft that never take off at Taftanaz, a depot that repairs itself forever (decided: a depot has buildings to destroy), deliveries that bring a whole group back, helicopters and convoys that never arrive, freezes when a zone wakes, garrisons on roofs, a heavier air defence, per-pilot credits, the Campaign menu's admin commands last. Thirteen tickets, one PR, merged in #1310 (2026-11-18), shipped in 6.39.0. Waits for ticket 12's redraw of the red garrisons in the Oronte save (live server, server empty, David's go) and its in-game check; the other tickets' in-game checks are flight checks.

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

### [FEAT-SITAC-AIRFIELD-DIAGRAMS](FEAT-SITAC-AIRFIELD-DIAGRAMS/PRD.md) · ⏸

Airfield diagrams on the SITAC, drawn in vector from DCS's own data at their exact place: runways, parking, frequencies, TACAN, ILS with its extended centreline. The capture kit dumps the runways, `veaf-build` writes one file per theatre, the website draws an « Aérodromes » layer. Real charts as images are left for later. Decided by David (2026-12-10, option a). Implementation started on 2026-12-14 (VMCT `feature/FEAT-SITAC-AIRFIELD-DIAGRAMS`, tickets 01 and 02; then the website, ticket 03). Shipped 2026-12-14 (VMCT #1498, site #295); runways of ten theatres captured by David on 2026-12-14; waiting for the check on veaf.org, and the capture of MarianasWWII, Iraq, Kola and Nevada.

Since 2026-12-30: shipped (VMCT #1498, site #295, #298); left: the runway capture of MarianasWWII, and of Iraq, Kola and Nevada by someone who has them. Nothing is expected of David.

### [FIX-DCS-CHECKS-2026-12-07](FIX-DCS-CHECKS-2026-12-07/PRD.md) · ⏸

What the in-game checks of 2026-12-07 found: an escort does not follow a group added by script (so the `-awacs` escort never joins), a CAP chases a leaving target far out of its zone with no watchdog order, a tanker moved by `veafMove` comes back in DCS's Tanker menu after 2.5 min instead of 1, an alias command drops `delayed` (`-cap fox3, delayed 30` spawns at once), a FARP laid around a landed helicopter is missing from its CTLD menu until it takes off, and an `Invisible FARP` resists explosions. Five tickets, all measured through the bridge. Implemented 2026-12-13: the tanker teleported facing its leg (03), the CAP rid of its template's unbounded `EngageTargets` (02), the FARP troop zone announced to CTLD (05), ticket 04 done earlier (#1469); each waits for its in-game check, and ticket 01 for the discriminating run written in it (DCS needed).

Since 2026-12-30: 02 to 05 done, not checked in game ([untested-in-production](../docs/agents/untested-in-production.md)); 01, the escort of a group added by script, is **not fixed** and needs its discriminating run in DCS. Nothing is expected of David.

### [FEAT-RADIO-MENU-WATCH](FEAT-RADIO-MENU-WATCH/PRD.md) · ⏸

Watching the F10 menu in a real multiplayer mission: the parked ids of FIX-RADIO-MENU-ID-RECYCLING pile up for the whole mission, cost nothing measurable in single player up to 50 000 (2026-10-10), but what a server sends its clients is not measured. A `RADIO.menu_stats` option logs the menu's size and changes, to turn on for an OT; the whitepaper on DCS recycling menu ids, FR and EN, ships with it. Merged on `develop` (#1117). Ticket 03 closed by David on 2026-10-29: the menu works on the Open Training missions, the network was not measured. Left, ticket 04: DCS's clear binary shows an 8191-per-node ceiling the parked pool may hit, to settle with an in-game check before any fix.

Since 2026-12-30: 04 only: the fix is designed, not coded; it is taken up if production shows the ceiling ([untested-in-production](../docs/agents/untested-in-production.md)).

### [FIX-CAMPAIGN-BOMBER-OWN-BOMB](FIX-CAMPAIGN-BOMBER-OWN-BOMB/PRD.md) · ⏸

A campaign B-1B with GBU-38 was hit by its own bomb 6 s after its first releases, at 8 147 m, 28 km out (raid 5 of FIX-CAMPAIGN-RAID-EFFECTIVENESS, 2026-12-08). The cause is not known; split from that lot by David. The code shows no cause; the lot logs the bomber and its bombs every second after a release, and waits for a raid in David's DCS (2026-12-13).

Since 2026-12-30: not fixed, the cause is unknown; the next raid that shows it in a log takes it up ([untested-in-production](../docs/agents/untested-in-production.md)).

### [FIX-OPEN-TRAINING-MARIANAS-FINDINGS](FIX-OPEN-TRAINING-MARIANAS-FINDINGS/PRD.md) · ⏸

What building the Marianas Open Training v6 through the MCP found: a QRA group with a CAP task that landed, the carrier tanker taking the tankers' callsigns, no `loadout_from` on `add_air_group`, a weaponless J-11A and three mods in the shipped catalogue, read actions that disagreed, no ROE for a ground group, a placement warning that said nothing useful. Tickets 01–06 and 07's code done; left, ticket 07: the MarianaIslands sweeps in DCS.

Since 2026-12-30: 01 to 06 and the code of 07 done; left: the MarianaIslands sweeps, at the next DCS session. Nothing is expected of David.
