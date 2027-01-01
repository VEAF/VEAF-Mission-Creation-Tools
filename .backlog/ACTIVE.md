# Active lots

[Back to the backlog](README.md)

Work started and not finished: in progress, waiting for a human, or deliberately paused.

## 🔄 In progress

Nothing.

## 🧑 Waiting for a human

### [DOC-SCREENSHOTS-SITAC-RADIO](DOC-SCREENSHOTS-SITAC-RADIO/PRD.md) · 🧑

Screenshots for the pilot pages that were text only. The campaign map's and the controller's pages have theirs, taken on a local build of the website with invented pilots. The web radio's are ready and wait for David to look at them before they are published. Asked by David (2026-12-08).

## ⏸ Paused

### [FEAT-LIVE-GAME-MASTER](FEAT-LIVE-GAME-MASTER/PRD.md) · ⏸

Claude acting in a running mission while the squadron flies — spawn, destroy, move convoys, text and voice messages — from the conversation, never with raw Lua. Rewritten 2026-12-14 on the bot (the route the website's game master already uses, opened to any mission) and the mission's own SRS voice through the gateway, instead of the `dcs-serve` bridge and an SSH tunnel; paused by David the same day. D1, D4 and D6 as rewritten wait for his confirmation.

### [FEAT-BRIEFING-MAP](FEAT-BRIEFING-MAP/PRD.md) · ⏸

The briefing map drawn by the tools rather than by each mission's own script. Paused 2026-09-30: only missions built from the Open Training prompt need it.

### [POC-AUTO-TOWER](POC-AUTO-TOWER/PRD.md) · ⏸

An automatic tower in French that frames the human pilots only, triggered by where they are, with no voice or F10 input. The idea came from reviewing the LivingRadio mod, not kept for our servers. Paused 2026-11-16: noted, not for now. Revised 2026-12-07: built on the VEAF SRS gateway (`veafRadio` → DCSServerBot → gateway), every frequency of the airfield, proof of concept limited to entering and leaving the airfield zone.

### [FEAT-SITAC-AIRFIELD-DIAGRAMS](FEAT-SITAC-AIRFIELD-DIAGRAMS/PRD.md) · ⏸

Airfield diagrams on the SITAC, drawn in vector from DCS's own data at their exact place: runways, parking, frequencies, TACAN, ILS with its extended centreline. The capture kit dumps the runways, `veaf-build` writes one file per theatre, the website draws an « Aérodromes » layer. Real charts as images are left for later. Decided by David (2026-12-10, option a). Implementation started on 2026-12-14 (VMCT `feature/FEAT-SITAC-AIRFIELD-DIAGRAMS`, tickets 01 and 02; then the website, ticket 03). Shipped 2026-12-14 (VMCT #1498, site #295); runways of ten theatres captured by David on 2026-12-14; waiting for the check on veaf.org, and the capture of MarianasWWII, Iraq, Kola and Nevada.

Since 2026-12-30: shipped (VMCT #1498, site #295, #298); left: the runway capture of MarianasWWII, and of Iraq, Kola and Nevada by someone who has them. Nothing is expected of David.

### [FIX-DCS-CHECKS-2026-12-07](FIX-DCS-CHECKS-2026-12-07/PRD.md) · ⏸

What the in-game checks of 2026-12-07 found: an escort does not follow a group added by script (so the `-awacs` escort never joins), a CAP chases a leaving target far out of its zone with no watchdog order, a tanker moved by `veafMove` comes back in DCS's Tanker menu after 2.5 min instead of 1, an alias command drops `delayed` (`-cap fox3, delayed 30` spawns at once), a FARP laid around a landed helicopter is missing from its CTLD menu until it takes off, and an `Invisible FARP` resists explosions. Five tickets, all measured through the bridge. Implemented 2026-12-13: the tanker teleported facing its leg (03), the CAP rid of its template's unbounded `EngageTargets` (02), the FARP troop zone announced to CTLD (05), ticket 04 done earlier (#1469); each waits for its in-game check, and ticket 01 for the discriminating run written in it (DCS needed).

Since 2026-12-30: 02 to 05 done, not checked in game ([untested-in-production](../docs/agents/untested-in-production.md)); 01, the escort of a group added by script, is **not fixed** and needs its discriminating run in DCS. Nothing is expected of David.

### [FIX-OPEN-TRAINING-MARIANAS-FINDINGS](FIX-OPEN-TRAINING-MARIANAS-FINDINGS/PRD.md) · ⏸

What building the Marianas Open Training v6 through the MCP found: a QRA group with a CAP task that landed, the carrier tanker taking the tankers' callsigns, no `loadout_from` on `add_air_group`, a weaponless J-11A and three mods in the shipped catalogue, read actions that disagreed, no ROE for a ground group, a placement warning that said nothing useful. Tickets 01–06 and 07's code done; left, ticket 07: the MarianaIslands sweeps in DCS.

Since 2026-12-30: 01 to 06 and the code of 07 done; left: the MarianaIslands sweeps, at the next DCS session. Nothing is expected of David.

### [FEAT-CLEAR-GROUND-COVERAGE](FEAT-CLEAR-GROUND-COVERAGE/PRD.md) · ⏸

Widen the shipped clear-ground catalogues to the places missions are built — round airfields, towns, road axes — under a weight ceiling per theatre. Needs a survey flown in DCS, so David's time; split from FIX-DEMO-VIDEO-FINDINGS (2026-10-23).

Paused 2026-12-30 by David: the survey waits for the next DCS session.

### [FEAT-SITAC-RADAR-TRIANGULATION](FEAT-SITAC-RADAR-TRIANGULATION/PRD.md) · ⏸

Locate the enemy radars from the RWRs that hear them: an ellipse on the live map, smaller with more aircraft, wider angles and time, and a better bearing for the aircraft being tracked. Measurements in DCS first (needs a pilot in a cockpit), then an RWR simulated by the mission, then the pilots' real RWR as an option. Asked by David (2026-12-17).

Paused 2026-12-30 by David: the first step is a measurement in flight, and none is planned.

### [DOC-LUA-API-REFERENCE-SECOND-HALF](DOC-LUA-API-REFERENCE-SECOND-HALF/PRD.md) · ⏸

Finish the review of LUA_API_REFERENCE from veafEventHandler to the end (50 listed corrections, examples that crash), write the Skynet and veafTransportMission sections, and fix five code defects the doc review found. Split from the 6.43.0 doc review by David (2026-12-08).

Paused 2026-12-30 by David: the correction of the second half is done; two sections and two stale texts are left.
