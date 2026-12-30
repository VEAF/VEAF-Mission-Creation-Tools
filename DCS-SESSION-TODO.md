# What to do next time DCS is running

Everything the backlog is waiting on that **needs DCS started** — nothing here can be done from a
keyboard on a workstation without the game. Each item says what to run, what to look at, and what it
unblocks, so a session can be worked through without re-reading the whole backlog.

**Since 2026-12-30 no session is planned** (David: nobody flies for these checks, production is the test).
[`docs/agents/untested-in-production.md`](docs/agents/untested-in-production.md) lists what shipped unchecked, by symptom: read it first when a fault is reported.
The procedures below stay as the way to reproduce a fault it names by its R number, and for the few lots that still need a measurement before their code is written.

**Tick a line off by deleting it**, and update the ticket it names. The backlog indexes (`.backlog/README.md`)
stay the source of truth for scope and status; this file is only the running order for a session in front of
the game.

Written 2026-08-12, reordered 2026-08-14 when items 0 and 0b arrived — they gate a release, so they
come first.

**Since 2026-10-29 the tools reach DCS through the VEAF bridge only** (ADR 0024): the items below that
say "the fiddle hook" or `fiddle.sh` run their Lua through the bridge instead — a mission carrying it
(`dcs_bridge` in `mission.yaml`, or `veaf-tools dcs inject-bridge`), `dcs-serve` running, and
`POST /api/exec`; another Lua state is one `net.dostring_in` away.

---

## ⏱ RELEASE GATE — fixes that are shipped and nobody has ever seen work

Added 2026-09-01, taking the inventory of open lots. Several lots sit at `🧑 waiting-human` with
their **code already merged**: it will go out with the next release whether or not anyone looks at it.
Two of them had no entry in this file at all, so the wait had nowhere to end. Items are appended here
as later lots land in the same state, so read the list rather than a count.

Each item below states what to run, what to look at, and **what each of the two outcomes means** — a
check that cannot come out negative proves nothing.

**Session of 2026-10-03, flown without a pilot** — R1, R2, R3, R5, R9, R11, R12, R13, R14, R15, R16,
R18, R21, R22, R32 and the three French items on the cloned QRA, the zone SA-6 and the neutral slot
were run and are removed below; the results are in the lots and in
[`FIX-IN-GAME-SESSION-2026-10-03`](.backlog/archive/FIX-IN-GAME-SESSION-2026-10-03.md). R7, R17 and R19
are rewritten to what is left. The missions are in `D:\dev\_VEAF\tmp\dcs-session-2026-10-03\`, with
the plan and a `fiddle.sh` that runs a Lua file in the live mission.

**Second pass prepared 2026-10-03 afternoon** — `D:\dev\_VEAF\tmp\dcs-session-2026-10-03b\`, built
from branch `fix/in-game-session-2026-10-03-followups`, plan in `SESSION-DCS-2026-10-03b.md`: the
#1054 colours and AirWaves fixes never seen in game, R7 (QRA half), R9 (the new floor), R17 (last
line), R19 (the escort beside its own props), and tickets 03, 04 and 06 of
`FIX-IN-GAME-SESSION-2026-10-03`. **Run the same afternoon**: R7 (QRA half), R17 (last line) and R19 passed and are removed below; the results are in those lots and in `FIX-IN-GAME-SESSION-2026-10-03`.

**Third pass, 2026-10-03 evening — the 6.27.0 release gate** —
`D:\dev\_VEAF\tmp\dcs-session-2026-10-03c\`, three missions built from `develop` (`d3823f7e`,
CTLD `2.0.0-rc12`), plan in `SESSION-DCS-2026-10-03c.md`, probes `probes\c_*.lua` run through
`fiddle.sh`. **Run the same evening**: R7 (wave half — each wave within 250 m of its offset), R34
(CTLD rc12 builds its menu and keeps a seated player) and R37 (the fixed CAP engages; without the task,
or with it after the orbit, it does not) passed and are removed; the results are in their lots.
R35 and R36 are rewritten to what is left, and the ticket 04 reconstruction is at the end of this file.
R38 needs a server, not the local game.

**Fourth pass prepared 2026-10-03 night** — `D:\dev\_VEAF\tmp\dcs-session-2026-10-03d\`, plan in
`SESSION-DCS-2026-10-03d.md`, probes `probes\d_*.lua`: every item left that needs no pilot. M1 is
GermanyCW rebuilt from `develop` (`ed94463b`) with `airbase_logistics_radius: 1100` — R39 and R36;
M2 is the Syria Open Training of 2026-08-30, unchanged — R4, measured by a probe instead of the editor.
**Run the same night, M1 only**: R39 (each call by the unknown name shows *introuvable*, no Lua error),
R36 (the C-130 on Ramstein stand #111, 997 m out, reads `EQUIPMENT (AB_Ramstein)`) and R4 passed and are
removed; GermanyCW turned out to have type-100 stands, so M2 was not needed. R4's answer — a C-130 on a
`100` is moved up to 1 473 m away or seated inside a hangar — is in `known-limitations.yaml`.

### R68. A server's live map gives the weather — **no pilot needed**

[`FEAT-SITAC-LIVE-WEATHER`](.backlog/FEAT-SITAC-LIVE-WEATHER/PRD.md). On the test mocks (`measure/weather-measure.lua`, 2026-12-18), one airfield costs 0.14 ms of our Lua and 14 DCS calls; a tick reads 5 airfields; the message for 70 airfields is about 15.5 KB of JSON. DCS's own calls are not in these figures.

**Prepare**: a Syria Open Training built from this lot's branch (Syria has the most airfields), with the bridge, on a local server the bot runs, with the bot's and the site's parts of the lot deployed. Static weather with clouds and some wind. No pilot.

1. **The cost.** Through the bridge, `os.clock()` around `veafLive.sitacAirfieldWeather(name)` for every airfield of `veafLive.airfields()`, 10 runs; then around `veafLive.sitacMissionWeather()`. Deadline: t+10 min of game time.
   - **5 airfields under 1 ms**: the tick holds its 2 ms with a ground batch; write the figures in ticket 01.
   - **5 airfields between 1 and 2 ms**: lower `veafLive.WEATHER_AIRFIELDS_PER_TICK` to keep the tick under 2 ms with a ground batch, and write why.
   - **One airfield above 0.4 ms**: a DCS call is slow; find which one before changing anything.
2. **The size.** Open the server's live map once, then read the bot's log or the route's answer: the `campaignLiveWeather` message's size, and its airfield count against `#veafLive.airfields()`.
   - **Every airfield there**: passed.
   - **Some missing**: read `dcs.log` for `no weather for the live map`; each one is a failing airfield.
3. **The map against `/atis`.** On the live map, open the « Météo » panel and one airfield's card; ask `/atis` for that airfield in game.
   - **Same wind, QNH, QFE, temperature, runway and clouds**: passed.
   - **A figure differs**: note both; the lot reopens.
4. **Does the temperature move with the time of day in static weather?** Read `veafLive.sitacMissionWeather().temperature_c` at the start, then after `timer` moves on six game hours (accelerated time, or a mission starting at 06:00 read at 12:00).
   - **Same temperature**: the static weather is static; reading it once is right.
   - **It changes**: the map keeps the first reading while `/atis` moves; write it in `known-limitations.yaml` (`live-map-weather-is-read-once`) and tell David.

### R67. A convoy's truck killed as the convoy splits leaves its wreck — **no pilot needed**

[`FIX-CONVOY-SPLIT-LOSS`](.backlog/FIX-CONVOY-SPLIT-LOSS/PRD.md). On the mocks only. The measurement of R65 item 5, on 2026-12-17 (written up in [`FEAT-SITAC-LIVE-GAPS` ticket 01](.backlog/FEAT-SITAC-LIVE-GAPS/tickets/01-mission.md)), run again: that day, one loss of six was missing.

**Prepare**: a copy of the Campagne mission with the bridge, built from `develop` once the lot is merged, on a local server, in a game master slot, security off. Start each try on a freshly loaded mission.

1. **The split teaches the names.** Wait for an enemy convoy with trucks on the road (`return #veafCampaign.convoys`). Place three blue AI Abrams 1.5 km from it, in sight. Deadline: the split within 5 min of their spawn, the last kill within 10 min.
   - At the split (`TROOPS IN CONTACT` on the screen), through the bridge: `local n = 0 for name in pairs(veafCampaign.convoyVehicleNames) do if name:find("unarmed") then n = n + 1 end end return n`.
   - **As many names as trucks left the convoy, read in the first seconds after the split**: the campaign learnt them in the frame of the split.
   - **0**: the listener is not registered; read `return tostring(veafGroundAI.convoyRespawnListeners.CAMPAIGN)`.
2. **Every loss has its wreck.** Once the Abrams have destroyed the convoy, or at the deadline: count the vehicles destroyed on the F10 map, then `local n = 0 for _, l in ipairs(veafCampaign.missionLosses) do if l.kind == "convoy" then n = n + 1 end end return n`.
   - **The same number (6 out of 6 for a convoy like the one of 2026-12-17)**: the fix holds; set the lot ✅.
   - **One fewer, a truck killed in the first second of the split**: DCS does not give the new group's units in the frame of `coalition.addGroup`; note that vehicle's name, and read `veafCampaign.convoyVehicleNames[<name>]`.
   - **Nobody fires within 5 min**: not a result; bring the Abrams closer.
   - **No split** (the convoy had no trucks, or fought as one): not a result; choose another convoy.

### R66. A combat zone of destroyed buildings announces its end — **no pilot needed**

[`FIX-COMBATZONE-BUILDING-COMPLETION`](.backlog/FIX-COMBATZONE-BUILDING-COMPLETION/PRD.md). On 2026-12-17, six buildings destroyed according to DCS, and no end message from the zone or its operation.

**Prepare**: a small Caucasus mission with the bridge and VEAF diagnostics on, holding one combat zone with the same six statics (`.Ammunition depot` twice, `Tank`, `Tank 2`, `Tank 3`, `Warehouse`) and one operation whose only tasking order is that zone. On a server, only when it is empty, and put its mission back afterwards.

1. **Read the six before.** Through the bridge, for each name of `veafCombatZone.GetZone("<zone>"):getSpawnedGroups()`: `StaticObject.getByName(name)`, its `isExist()` and `getLife()`.
2. **Destroy them** with `trigger.action.explosion` on each (power 2000), and check that each has its `dead` event. Read the same values 10 s and 70 s later. Deadline: t+5 min.
   - **One still answers `isExist=true` with life above 0, and the zone stays open**: the hypothesis holds; go to ticket 02.
   - **All six answer gone, and both end messages come**: not reproduced. Do it again with real bombs (an AI strike, GBU-31 or Mk-84), as the flight did.
   - **All six answer gone, and a message is missing**: the fault is in the zone's or the operation's watchdog; read the `watchdog` diagnostic lines.
   - **No `dead` event for one**: the explosion was too weak; raise the power.
3. **Look at the buildings** on the F10 map and in the external view: note any that still looks intact.

### R65. Each reader sees his side's weapons on a server's live map — **no pilot needed**

[`FEAT-SITAC-LIVE-GAPS`](.backlog/FEAT-SITAC-LIVE-GAPS/PRD.md). Items 1, 2, 3 and 5 passed in DCS on 2026-12-17, the results are in [ticket 01](.backlog/FEAT-SITAC-LIVE-GAPS/tickets/01-mission.md); item 4 stays, the only one that needs the website.

**Half of item 4 seen on 2026-12-17**, by David on Privé 1 during « Verrou de Goudaouta », under « Contrôleur », blue: blue missiles shown, no red missile. The red bullseye was not looked at: only that check is left.

**Prepare**: an Open Training built from `develop`, on a server the bot runs, with the bot's and the site's parts deployed, in a game master slot.

4. **Each reader sees his side's.** Open the server's live map as a game master, with the radar on, while a red SAM fires: `-sa11, side red` on flat ground, then `-cap F-15C - FOX3 - Radar OFF - ECM OFF - HARD X1, side blue, alt 15000, capradius 10` about 15 km from it. Not `_spawn samgroup`: it can draw short-range vehicles only, and nobody fires. Deadline: t+10 min.
   - **« Maître de jeu »: both bullseyes and the red missile. « Contrôleur », blue: the blue bullseye alone and no red missile. « Contrôleur », red: the red ones**: the cut holds.
   - **A red missile or the red bullseye under « Contrôleur », blue**: the cut leaks; the lot reopens at once.
   - **The bullseye away from the F10 map's**: the conversion is wrong; note both positions.

### R63. The game master's tasks, and acting in the mission from the website — **no pilot needed**

[`FEAT-CAMPAIGN-SITAC-GAME-MASTER`](.backlog/FEAT-CAMPAIGN-SITAC-GAME-MASTER/PRD.md) 05 and 09. On the mocks only: `_task` posts, closes and restores the game master's tasks; `veafCampaignEconomy.websiteAction` runs a marker command at the role's level and a shop order, and answers the bot. What the mocks cannot show: the F10 marks, DCS's smoke at the website's point, the whole chain site → bot → mission → bot → site.

**Prepare**: a copy of the Campagne mission built from the branch, with the bridge, its `persistent.state` beside it, security **on** (a level refusal must be able to happen); a game master slot. For items 6 to 8: the mission on a DCSServerBot node running the campaign plugin of `feature/campaign-sitac-game-master` (`campaign/action` enabled in `restapi.yaml`), and the website of `feature/campaign-sitac-game-master` pointed at it, with an advanced pilot account and a game master account.

Each item has a deadline in game time; past it, stop, note what the units and `dcs.log` say, and look for the cause in the code.

1. **An attack and a defence from the F10 map.** As game master, place a marker `_task attack` next to an enemy zone, then `_task defend, minutes 5` next to a friendly zone. Deadline: t+1 min.
   - **« Tâche n°N postée » twice, two new marks on the F10 map, both tasks in F10 → Campagne → Tâches**: tickets 01 and 02 work in DCS.
   - **« Une tâche attack ne va pas sur … »**: the nearest zone is not the one you meant; add `zone <name>`.
   - **Nothing at all**: `_task` is not registered; read `dcs.log` for `onTaskMarker`.
2. **The defence ends.** Wait for the 5 minutes. Deadline: t+6 min.
   - **« tâche accomplie » and the side's credits up by 300**: the timed defence pays.
   - **Still open after t+6 min**: note `veafCampaignEconomy.tasks` through the bridge; the defence's `ends` is wrong.
3. **A free task on a group.** Place `_task free, nearest, text Détruisez ce convoi` within 10 km of an enemy ground group. Through the bridge, destroy the group: `Group.getByName("<name>"):destroy()`. Deadline: 2 min after the destroy (one task beat).
   - **The task's mark on the group, then « tâche accomplie » and 200 credits**: ticket 03 pays on a real group.
   - **The mark at the marker instead of the group**: `nearest` found no group; note its distance.
4. **A free task at a point, closed by hand.** Place `_task free, text Reconnaissance du col`, then `_task list`, then `_task close, id <n>, paid`. Deadline: t+1 min.
   - **The list gives its number, the close pays 200**: the manual close works.
5. **A restart keeps the board.** With one defence (`minutes 30`) and one free task on a group open, restart the mission from the bot. Deadline: 2 min after the mission is back.
   - **Both tasks back on the F10 map, the defence with about the time it had left**: the save holds the game master's tasks.
   - **The board empty**: the `tasks` key of `persistent.state` is missing; open the file.
6. **A smoke from the website.** As the advanced pilot, right click on the campaign map near a blue zone → « Fumigène rouge ». Deadline: 15 s after the click.
   - **A notice « fait » on the website, red smoke at the point in DCS, and « <pseudo> (site) : -smoke, color red » to the blue side**: the whole chain works.
   - **« La mission n'a pas répondu »**: the bot sent the command and nothing came back; read `dcs.log` for `website action` and the bot's log for `campaignAction`.
   - **The smoke several kilometres away from the click**: the point's conversion is wrong; note both positions.
7. **A purchase from the website.** As the advanced pilot, open the « Campagne » panel, buy the cheapest item. Deadline: 15 s after the confirmation.
   - **The notice, the credits down by its price at the next refresh, and the item in game (a CAP or a drone taking off)**: ticket 08 works.
8. **A command above the level.** As the advanced pilot, type `-shell` in the menu's field. Deadline: 15 s.
   - **A refusal on the website (« Refusé… » or « réservée ou coupée »), and no shelling in DCS**: the level holds from the website as in game.
   - **Shells fall**: the website's level is not applied; the lot reopens.

### R62. Shipped lots waiting on DCS with no entry here until 2026-12-08 — **no pilot needed**

Found by the backlog reconciliation of 2026-12-08: these lots are 🧑 with their code merged, and their in-game check lived only in their ticket. Each item names the ticket that holds the full procedure.

1. **Combat missions under MISSIONS** — [`FIX-COMBATMISSION-MENU-MISSING`](.backlog/FIX-COMBATMISSION-MENU-MISSING/PRD.md) 01 and 02. Rebuild the Caucasus Open Training v6 from `develop`, start it, open F10 → VEAF.
   - **No « Activer la mission » at the VEAF root, and « Interception-VIP », « Attaque-Gudauta » and « Vague-Tu-160 » under MISSIONS from the start**: both tickets hold; close the lot.
   - **The missions at the root, or MISSIONS empty**: the rebuild after the declarations does not run; read `dcs.log` for `veafCombatMission`.
2. **The briefing in the kneeboard** — [`FIX-COWORK-SESSION-FINDINGS`](.backlog/FIX-COWORK-SESSION-FINDINGS/PRD.md) 08. Any mission built with briefing pages, one slot, open the kneeboard.
   - **The briefing pages shown, in order, a JPEG page read like a PNG one**: close the lot.
   - **A page missing, out of order, or a JPEG blank**: note which; the ticket reopens.
3. **`farp-spot` against DCS** — [`FIX-FARP-PLACEMENT`](.backlog/FIX-FARP-PLACEMENT/PRD.md) 03. With the bridge on the Marianas OT, run `.\veaf-tools.exe dcs farp-spot MarianaIslands --at -22300,-12450` (Merizo, the example of `doc/CLI_REFERENCE.md`).
   - **A spot about 1.2 km away, 2.5 m over 80 m, the one the mission's probe found**: close the lot.
   - **Another spot, or none**: note the spot and its slope; the search or the slope test differs from the probe.
4. **The parked F10 commands against the 8191 ceiling** — (dropped 2026-12-30, kept as the way to reproduce it) [`FEAT-RADIO-MENU-WATCH`](.backlog/FEAT-RADIO-MENU-WATCH/PRD.md) 04. Load a mission as a multiplayer server, park 9 000 commands for group 999999 through the bridge with VMCT's own call, have a client join.
   - **`commandCount enormous` in the server's `dcs.log`**: the ceiling is real; the ticket's fix (submenus of a thousand) is due.
   - **No such line, the client's menu works**: no ceiling at 9 000; close the ticket with the count.
5. **The MarianaIslands sweeps** — [`FIX-OPEN-TRAINING-MARIANAS-FINDINGS`](.backlog/FIX-OPEN-TRAINING-MARIANAS-FINDINGS/PRD.md) 07. Run `terrain-sweep MarianaIslands`, `capture-map --parking` and `clear-ground-sweep` on MarianaIslands; ship the parking capture and the clear-ground catalogue. No verdict to read: the files are the result.
6. **An Open Training photo shoot end to end** — [`FIX-RECON-OT-FINDINGS`](.backlog/FIX-RECON-OT-FINDINGS/PRD.md). The four recon commands on one Open Training mission, no local script, as `doc/CLI_REFERENCE.md` (#recon-photos) says.
   - **One picture per combat zone, rings and labels drawn, names in `veaf-config.lua` last**: close the lot.
   - **A command stops or a picture is empty**: note which command and which zone.

### R61. A campaign base keeps its CTLD logistics, and a friendly player wakes his zone (#1450, #1455) — **no pilot for items 1, 2 and 4; a helicopter hovering for item 3**

[`FIX-CAMPAIGN-FRIENDLY-BASE-LOGISTICS`](.backlog/FIX-CAMPAIGN-FRIENDLY-BASE-LOGISTICS/PRD.md) 01 and 02, and the load half of FEAT-CAMPAIGN-OBJECTIVE-LOGISTICS. On the mocks only: a base red in the `.miz` and blue in the campaign opens for blue at once, and a friendly player within `friendly_wake_radius` (5 km), landed or under 300 m and 150 km/h, wakes his zone. What the mocks cannot show: CTLD's real menu and smoke, and DCS's own altitude and speed of a hovering helicopter.

**Prepare**: a copy of the Campagne mission (`Campagne_Oronte`) built from `develop` with the bridge, its current `persistent.state` beside it, security off; a blue Mi-8 or UH-1H slot cold at Taftanaz (blue in the campaign, red in the `.miz`), and a game master slot.

1. **Load.** Start the mission, read `dcs.log`.
   - **`followCampaignOwner: the campaign gives Taftanaz to coalition 2, AB_Taftanaz serves it`, and no `reclassified A→B` for Taftanaz, Aleppo, Kuweires or Abu al-Duhur**: the campaign's owner reaches the logistics module.
   - **`reclassified A→B` for one of them**: the fix is not in the build, or the campaign set the owner before CTLD; the lot is not done.
2. **The logistic zone at Taftanaz.** Take the helicopter slot, stay on the ground, engines off. Open F10 → CTLD.
   - **The load and unpack commands of a logistic zone, and the green smoke on request**: a campaign base serves its owner with no troops on the ground.
   - **No logistics**: read `dcs.log` for `followCampaignOwner` and `AB_Taftanaz`; note what it says.
3. **A friendly player wakes his zone.** Pick a blue rear zone that `dcs.log` shows asleep since the load. Hover the helicopter low and slow (under 300 m, under 150 km/h) within 5 km of its centre.
   - **`wakes for a friendly player, N km` in `dcs.log` within one beat, and its garrison in the world**: ticket 01 works on a real aircraft.
   - **Nothing until the helicopter lands**: DCS's height or speed of a hovering helicopter misses the limits; note the values read through the bridge.
   - **Nothing even landed**: the friendly wake does not run; read `dcs.log` for the zone.
4. **An objective without a runway, at load.** In `dcs.log`, find the objectives held by a side.
   - **One `followCampaignObjective: <name> is held by coalition N, OBJ_<name> serves it` per held objective without a runway, and its green zone on the F10 map**: FEAT-CAMPAIGN-OBJECTIVE-LOGISTICS opens at load as written.
   - **No such line**: the objectives are not handed to the logistics module; the lot reopens.

### R58. A menu reserved to one side is not shown to the other side's slot (#1317) — **no pilot needed**

Branch `fix/1317-human-group-coalition`. `veafRadio` now records each human group's side from the birth event (`unitCoalition`); before, it stayed `nil` and every side guard let every group through. On the mocks: a blue and a red group get their side, and a blue per-pilot menu is rendered for the blue group only. What the mocks cannot show: what DCS hands over for a real slot, and for a dynamic slot.

**Prepare**: a scratch mission built from the branch, with the bridge and security off; one blue and one red client slot, both **cold on a parking spot** (nothing to fly), and, if the map has them, one red dynamic slot.

1. Take the blue slot. Through the bridge (`POST /api/exec`), run
   `local r = {} for id, g in pairs(veafRadio.humanGroups) do r[#r + 1] = id .. "=" .. tostring(g.coalition) end return table.concat(r, " ")`.
   - **`<id>=2`**: the blue group has its side.
   - **`<id>=nil`**: the fix is not in the build — check the scripts the mission loads.
2. Through the bridge, add a blue-only per-pilot menu:
   `veafRadio.addSubMenuPerPilot("TEST 1317 BLUE", veafRadio.radioMenu, nil, coalition.side.BLUE) veafRadio.refreshRadioMenu()`.
   Press `\` → F10 → VEAF.
   - **`TEST 1317 BLUE` is listed**: expected.
   - **It is not**: the blue group lost its menu — re-open #1317.
3. Press `Esc` → choose the red slot. Run the query of step 1 again.
   - **`<id>=1`**: the red group has its side.
4. Press `\` → F10 → VEAF.
   - **`TEST 1317 BLUE` is not listed**: verified; close #1317.
   - **It is listed**: the side guard does not hold in game — re-open #1317 with the output of step 3.
5. If there is a red dynamic slot: take it, then repeat steps 3 and 4. Same verdicts; this is the case Sharko flagged.

### R56. Skynet 3.7.0 and CTLD 2.1.1, from the shipped build — **no pilot for items 1 to 5, a pilot sitting in a helicopter for item 6**

[`CHORE-BUMP-SKYNET-AND-CTLD`](.backlog/CHORE-BUMP-SKYNET-AND-CTLD/PRD.md) 01 and 02. Skynet 3.6.0 changed on purpose how a network wakes and how HARM defence works; no test here runs Skynet in DCS. Use the demo mission built from this branch: it has a red IADS (EWR, SA-11 and SA-15 near Gudauta, SA-6 at Ochamchire) and `include_red_in_radio: true`. "No pilot" means AI aircraft spawned through the bridge and read through the bridge; sitting in the game master slot to click the F10 menu is not flying.

1. **Load.** Start the mission, read `dcs.log`.
   - **`--- SKYNET VERSION: 3.7.0 ---`, `CTLD` 2.1.1, no Lua error, the VEAF radio menu present**: both scripts load.
   - **A Lua error in either script, or no VEAF menu**: the vendored file breaks the shared loading chunk (the #957 failure); the lot does not ship.
2. **The Skynet radio menu.** In the game master slot, open F10 > Other > SKYNET IADS COALITION: RED.
   - **Five commands — `IADS Status - Show/hide`, `Contacts - Show/hide`, `Map - Show/hide` and the two `Map - Show/hide …` layer commands — and `Map - Show/hide` draws the red sites on the F10 map, a second click erases them**: 3.7.0's menu and map view work in our missions.
   - **The old `show IADS Status` commands, or nothing drawn**: the menu is not 3.7.0's; check which file the build injected.
3. **An aircraft still wakes the network.** Through the bridge, spawn an AI blue F-16C at 15 000 ft, 60 km south-east of Ochamchire, routed over the SA-6. Every 10 s, log `site:getDCSName()` and `site:isActive()` for each site of `veafSkynet.getIADS("red iads"):getSAMSites()`.
   - **The SA-6 is dark until the F-16 is detected, then live, then dark again after it leaves**: the network wakes for aircraft as before.
   - **The SA-6 never goes live**: 3.6.0's "wake only for what it can engage" also stopped aircraft wake-ups; report it to Flogas with the log.
4. **HARM defence and point defence.** Spawn an AI blue F-16CM with AGM-88 tasked SEAD against the Gudauta SA-11 (the SA-15 protects it). Log the same readings every 2 s, plus the count of `SA-15` units live.
   - **The SA-11 goes dark when the HARM is seen, the SA-15 stays live while the HARM flies, and goes dark again within a minute of the last HARM's end**: HARM defence works and 3.7.0's point-defence fix holds.
   - **The SA-15 stays live for minutes after the last HARM**: the point defence is latched, the 3.7.0 bug is back; note the times.
   - **The SA-11 stays live under the HARM**: HARM detection did not recognise the AGM-88 by its seeker; note it.
5. **Deactivate then reactivate the red network.** Through the bridge, run `veafSkynet.deactivateNetworkOfCoalition(coalition.side.RED)`, open the F10 menu, then run `veafSkynet.activateNetworkOfCoalition(coalition.side.RED)`, open it again.
   - **The SKYNET IADS COALITION: RED menu disappears, then comes back**: the menu fix of this lot works in game.
   - **It does not come back**: `veafSkynet.activateNetwork` did not restore it; read `dcs.log` for an error.
6. **CTLD 2.1.1 Fat Cow log lines.** On a mission where CTLD offers an AI Fat Cow (the demo, if it does; otherwise any CTLD mission with the Fat Cow on), in a CH-47F slot on the ground (no flight needed), call an AI Fat Cow from the CTLD menu, then give it `Hold here` and `RTB`.
   - **One `CTLDFatCowManager: cow '…' order '…'` line per order and one `phase … -> …` line per change in `dcs.log`**: 2.1.1's logging is there.
   - **No such line**: the vendored CTLD is not 2.1.1; check the `ctld.VERSION` the build carries.

The low-fuel return of an AI cow (2.1.1's actual fix) needs a cow flying for hours: it is not checked here.

### R57. Three tool fixes merged on 2026-12-03, seen in DCS — **session of 2026-12-04**

A copy of the Persian Gulf OT built from `develop` (6.41.0+20087877), in `D:\dev\_VEAF\tmp\dcs-checks-2026-12-04\M8-PersianGulf\`.

- **#1250 (#1389), an upper wind's direction given alone** — a weather variant with `wind_speed: 5`, `wind_direction: 270`, `wind_direction_8000: 180` and no `wind_speed_8000`. Mission Editor, *Time and weather*, 2026-12-04: at 26000 ft 27 kt **blows to 0°** (from 180, applied), at 6600 ft 21 kt to 110°, at 33 ft 10 kt to 90°. ✅
- **#1122 (#1395), a base closed in the Mission Editor after a build stays closed** — David unticked *Dynamic Spawn* on Ras Al Khaimah Intl (open in the build) and saved; `mission extract` logged it and wrote it under `blue.exclude_airports`; the rebuilt `.miz` has it `dynamicSpawn = false`, and the Mission Editor shows it unticked. ✅
- **#1271 (#1394), stale presets kneeboard pages removed** — the same extract brought the 72 presets pages back into `src/mission/KNEEBOARD/`; with `pipeline.presets.kneeboards: false` the build logged « 73 pages de kneeboard d'un build précédent retirées », the `.miz` holds 0 presets or calibration page and its 38 briefing pages; in game (F/A-18C), the kneeboard shows the briefing pages and no presets nor calibration page. ✅

### R56. #1378 — a tanker moved by `veafMove` leaves DCS's native Tanker menu — **measured 2026-12-04**

**Fixed on branch `fix/dcs-checks-2026-12-04`** (FIX-DCS-CHECKS-2026-12-04 tickets 01 and 02), seen 2026-12-07: the escort moves with its tanker; the Tanker menu comes back 151 s after the move, not a minute — [`FIX-DCS-CHECKS-2026-12-07`](.backlog/FIX-DCS-CHECKS-2026-12-07/PRD.md) ticket 03.

Issue #1378 (Oulsky, Persian Gulf Open Training). Measured with David on 2026-12-04, DCS 2.9.32, the Persian Gulf OT rebuilt from `develop` (6.41.0+20087877), slot « Stennis F/A-18C #2 » on deck, engines running, COMM 1 on preset 4 (Arco 1, 291.0 AM):

1. Native comms menu → Tanker, before the move: **Arco 1 listed**.
2. F10 → VEAF → DÉPLACER → « Arco 1 … — ouest - WEST » (`dcs.log`, 17:08:59 UTC: `teleportEscort: Arco 1 escort not found for move tanker escort command` — the asset links `Arco 1 - Escort`).
3. Tanker menu right after the move: **absent**; 4 minutes later: **absent**.
4. F10 map: the aircraft reads `Arco1-1` (callsign kept).
5. COMM 1 set by hand to 124.0 AM: **Arco 1 listed**.

Reading, corrected by David the same day: DCS's native Tanker menu lists every tanker running its Tanker task **whatever the radio is tuned to** — the frequency only matters to be answered. So step 5 says nothing about the frequency: Arco 1 reappeared because step 5 came later than step 3. The tanker drops out of the menu for several minutes after the move (the recreated group has not yet resumed its Tanker task) — line « absent right after, present later » of the investigation's table, with a delay of several minutes.
**Second run, a fresh mission, 2026-12-04**: move at 17:19:30 UTC (`dcs.log`); Arco 1 back in the Tanker menu, with the radio call « Arco1-1, on station at bullseye 238 for 100 at 18000 » (mission time 09:05:41), before 17:24:19 UTC — so under 4 min 49 s — **right after it passed its first waypoint**, the one the move put near the player. The Tanker task sits on that waypoint (the route's WP1 carries Tanker, Orbit, beacon, unlimited fuel); the teleported group only starts it once it flies past the point, about three minutes away by design (`moveTanker`). Not a frequency problem: the tanker is missing from the menu while it transits to its first waypoint. Separate defect: the escort is not moved (`Arco 1 escort not found`, the asset names it `Arco 1 - Escort`). Not written to the issue: waits for David's go.

### R55. Two DCS 2.9.31 fixes, still unmeasured on 2.9.32 — **a pilot for (a), none for (b)**

[`CHORE-DCS-2932-DATA-REGEN`](.backlog/CHORE-DCS-2932-DATA-REGEN/PRD.md) 04. DCS 2.9.31 (build 29434) lists two fixes that touch what VMCT reads or writes; David runs DCS 2.9.32.30490 since 2026-11-26. Nothing is known yet: a measurement goes to `known-limitations.yaml` (`kind: dcs`, with its date and the value), no measurement, nothing is written.

**(a) The coalition of a killed static — « Wrong attribution of coalition on kills of statics and S_EVENT_KILL missing in some cases ».**
Handlers that read the kill: `veafEventHandler` (what it hands over as `target`), `veafCampaign.readPlayerKill`, `veafCampaignOps.onKill`, `veafCampaignEconomy.onKill`.
Already measured on 2.9.31 (vehicles only): the fix does **not** resolve « kill target gone by name ».

1. On a mission with the bridge, spawn a blue and a red static (a hangar, a barrel) and a blue A-10C II slot with guns armed.
2. Through the bridge, log the events: register an event handler that writes `id`, `initiator`, `target`, `target:getCoalition()`, `target:getName()` for `S_EVENT_KILL` and `S_EVENT_DEAD`.
3. Destroy the red static, then the blue static, with the guns.
   - **S_EVENT_KILL arrives with the right coalition for both statics**: the DCS fix holds on statics. The fallback in `readPlayerKill` (ask the raw `dcsTarget`) stays as it is, harmless; write the measurement.
   - **S_EVENT_KILL arrives with coalition 0 or the wrong one**: the fix is not complete; the campaign pays or misses the kill on statics. Write the symptom in `known-limitations.yaml`.
   - **No S_EVENT_KILL at all, only `S_EVENT_DEAD`**: the kill reaches the campaign through the DEAD path only; note which handlers see it.

**(b) « Prepare Mission » and the radio presets — « Prepare Mission stores unchangeable radio presets ».** No pilot needed.

**Not measured, dropped (David, 2026-12-04)**: « Prepare Mission » puts the player in the cockpit to set it up, so the check means reprogramming a channel at the UFC — cockpit work for a case VEAF does not meet, since the tools write the presets.

1. Build any mission with a preset radio plan (the Open Training Caucasus does), open it in the Mission Editor.
2. Run « Prepare Mission » (find its menu entry in the editor and say which one it was), save, open a client slot's radio page.
   - **Presets are editable in the cockpit and in the Mission Editor**: fixed in 2.9.31; write the measurement with the date.
   - **They are locked**: the injector's presets cannot be changed after Prepare Mission; write it as a limitation with the exact button.

### R54. What the combat log records of a real fight — **two pilots, one of them in a helicopter with a gun**

[`FEAT-COMBAT-LOG`](.backlog/FEAT-COMBAT-LOG/PRD.md), ticket 03.
On the mocks: each event becomes a line, a burst's rounds are counted from the shells carried. What the mocks cannot show: what DCS really hands over, above all for a gun's shells.

**Prepare**: a scratch mission built from the lot's branch with `modules.COMBATLOG: true`, security off, on a server or a local game whose `MissionScripting.lua` keeps `io`, `os` and `lfs` (VEAF servers do); a blue AH-64D and a blue F/A-18C slot, a red group of BMP-2 near the Apache, a red MiG-29 late-activated or spawned for the Hornet.

1. `dcs.log`: `COMBATLOG` says `writing …veaf-combat-log-….jsonl`.
   - **Re-opened, `no io/os/lfs`**: the scripting environment is sanitized — nothing to measure here, use a desanitized one.
2. Apache: two gun bursts on the BMPs, one Hellfire. Hornet: one AIM-120 on the MiG. Then end the mission.
3. Read the file, and note the measures in `known-limitations.yaml` (`kind: dcs`, dated):
   - does `hit` arrive for gun shells, and with `weapon_object` false, `weapon_name` set (what value)?
   - does a gun kill bring a `kill` line naming the Apache, and with which weapon?
   - `shooting_end`'s `rounds`: does it match the counter in the cockpit before and after the bursts?
   - does `shot` carry a `target` for the Hellfire and the AIM-120?
4. `.\veaf-tools.exe mission combat-log <the file>`: the recap names both pilots, the AIM-120, the Hellfire, the gun rounds and the kills.
   - **Verified**: close ticket 03, and FEAT-COMBAT-LOG with it.

### R53. *Marteau du Golan* in training — **one pilot**

[`FIX-MARTEAU-PLAY-FINDINGS`](.backlog/FIX-MARTEAU-PLAY-FINDINGS/PRD.md), ticket 06.
Ticket 01, AIEN's counter-battery, has nothing left to check: AIEN is no longer shipped (CHORE-REMOVE-AIEN).

**Prepare**: *Marteau du Golan* (a copy, never the live one) rebuilt from the lot's merge with `--profile TRAINING`.

1. A blue slot: F10 menus.
   - **Verified**: no QRA ever scrambles; the SA-6 and SA-11 zones are listed inactive and can be activated; the zones offer their training entries.

### R52. Enforced options, the F10 view per role, the deck lights, and three editor actions — **one pilot for items 2 and 3**

[`FEAT-FORCED-MISSION-OPTIONS`](.backlog/FEAT-FORCED-MISSION-OPTIONS/PRD.md), ticket 06.
The tests check what is written in the mission; what DCS applies is only seen in game.
The shape of the F10 view per role comes from the editor's code: no saved mission used it.

**Prepare**: a scratch mission folder built from the lot's branch, on Caucasus, with a carrier group (`add_carrier_group`, the Stennis), a blue F/A-18C air-start slot 20 nm from it, `mission.ground_control: {game_master: 1, observer: 1}`, `modules.CARRIER: true`, and in `mission.yaml`:

```yaml
mission:
  forced_options:
    labels: none
    external_views: false
    f10_view_by_role:
      pilot: {view: fog_of_war, hide: [enemies_ground]}
      observer: map_only
```

Plus three triggers set by hand in the editor (ticket 06's editor half), each on its own F10 radio item: *SCENERY DESTRUCTION ZONE* at 100 % on a zone over Gudauta's buildings, *(dev) ZONE_INCREMENT_SIZE* of 2000 m on a 500 m zone named `grow`, and an IL-76MD AI group with a *Paratroopers drop* task on its route. DCS's public build may hide that task from the editor (`me_action_db.lua:4262`, the *Airborne* list): if the editor does not offer it, note that and drop the last check of item 5 — VMCT cannot write that task yet.

1. Open the built `.miz` in the editor, *Mission options*.
   - **Verified**: labels *NO LABELS* and external views unticked, both enforced; *F10 View Options* on *Extended*, and its window shows the pilot on *FOG OF WAR* with *Enemies / Ground* unticked, the observer on *MAP ONLY*, the others on *ALL*.
   - **Not verified, a Lua error on load** naming `me_extendedF10ViewOptions`: the table shape is wrong — re-save from the editor and compare its `optionsViewExtended` with ours.
   - **Not verified, the roles are shuffled**: the role numbers are wrong — note which role shows which view.
2. Fly the F/A-18C slot, open F10.
   - **Verified**: no labels; F2 refuses the external view; the map shows friendly units and the enemy air, not enemy ground.
   - **Not verified, enemy ground shown**: DCS does not read the mask, or the bit order is wrong — try `hide: [allies_ground]` and see which layer goes.
3. Still in the slot: F10 → **CARRIER OPS** → start air operations on the Stennis, fly to it, look at the deck; then *End air operations*.
   - **Verified**: the deck goes to recovery lighting at start and back at the end; `dcs.log` has `deck lights of … set to 2`, then `to -1`.
   - **Not verified, `deck lights … not set`** in `dcs.log`: the action refused the arguments — note the message; the unit id may need to be the mission's, not `getID()`.
   - **Not verified, nothing logged and nothing changes**: `net` is missing on this install — `deck lights left to DCS` should be logged.
4. Take the observer slot (no pilot needed for this one), open F10.
   - **Verified**: map only, no unit.
5. The three editor actions, each from its radio item, watched from the F10 map and the F12 view.
   - Gudauta buildings destroyed: **works** → the tips page says so; still standing → write the measurement in `known-limitations.yaml` like `a_remove_scene_objects`.
   - Zone `grow`, read by the fiddle hook (`trigger.misc.getZone("grow").radius`) before and after: 2500 → **works**; 500 → it does nothing in game.
   - The transport over its drop point: paratroopers come out → the editor offers the task and it works; none → note it in the tips page and in `known-limitations.yaml`.

### R51. *Opposition → Niveau → 0 avion* keeps the QRA on the ground — **one pilot**

[`FEAT-OPPOSITION-ZERO-AIRCRAFT`](.backlog/FEAT-OPPOSITION-ZERO-AIRCRAFT/PRD.md).
On the mocks: the menu entry and the marker reach the QRA's decision, a followed 0 still lets the zone tiers answer, a QRA without `scale_with_opposition` is untouched. What the mocks cannot show: the menu as DCS draws it, and a real QRA staying down with a player in its zone.

**Prepare**: *Kolkhida* mission 2 (or a copy of the campaign's current mission, never the live one) rebuilt from the lot's branch, security off, a game master slot, a blue A-10C air-start slot a few minutes from Senaki; Senaki's QRA has `scale_with_opposition: true`.

1. F10 → **Opposition** → *Niveau* → **0 avion**, then *Niveau actuel*.
   - **Verified**: « aucune chasse adverse (fixe) » shows to everybody, « 0 avion » being the first entry of *Niveau*.
   - **Re-opened, no « 0 avion » entry**: the mission was built with older scripts — `dcs.log`, the VEAF build stamp.
2. Fly the A-10C into Senaki's QRA zone and stay there two minutes.
   - **Verified**: no MiG-29 rolls, no scramble message.
   - **Re-opened, they scramble**: `dcs.log` with the QRA trace level — `opposition fixed at 0 aircraft, no scramble` should be there; if not, the QRA is not marked `scale_with_opposition` in the built `veaf-config.lua`.
3. Still in the zone, F10 → **Opposition** → *Niveau* → « 2 joueur(s) en CAP ».
   - **Verified**: Senaki's QRA scrambles within its usual delay, with the tier of 2.
   - **Re-opened, still nothing**: the QRA left its `ready` state while switched off — note its status in the QRA radio menu.

### R50. What `weapon:getTarget()` returns that has no `isExist` — **one pilot, or the next Open Training's log**

[`FIX-SANCTUARY-WEAPON-TARGET-NO-ISEXIST`](.backlog/FIX-SANCTUARY-WEAPON-TARGET-NO-ISEXIST/PRD.md).
On the Sinai Open Training of 2026-10-12 (Privé 1), twelve player shots got a target with no `isExist` method; the sanctuary now ignores such a target and logs once per mission `weapon target with no isExist method: Object.getCategory=…, Object.getName=…, type=…`.

- **Without a session**: grep that line in the next server `dcs.log` of a mission built with the fix; the category answers it (5 = scenery, 1 = unit, 3 = static, 4 = base).
- **Already measured, 2026-10-14**: an AI Maverick on a unit gets a complete `Unit`. AI would not fire on a house or a static, so the rest **needs a pilot**.
- **In a session (a pilot, ~10 min)**: `Saved Games\DCS\Missions\TEST-getTarget-probe.miz` (blank Caucasus, USA/Russia) with an A-10C II air-start slot over Batumi added, Mavericks + GBU-12 + TGP; through the fiddle hook, run the S_EVENT_SHOT probe from `D:\dev\_VEAF\tmp\dcs-session-2026-10-14-gettarget\` (`fiddle.sh probe_install.lua`, then `probe_read.lua`) (it logs `getTarget()` at the shot and 2 s later, type, metatable, `Object.getCategory`) and spawn a house marker, a static hangar and a vehicle. Fire a Maverick locked on the house, a lased GBU-12 on the house, a Maverick on the hangar.
  - **Line with category 5**: the scenery hypothesis holds; write the measurement into `weapon-gettarget-object-with-no-isexist` in `known-limitations.yaml`.
  - **Line with category 1 or 3**: a unit or static came through with no methods — the sanctuary is then skipping real targets, and the guard must ask by `Object.getName` instead of returning; re-open the lot.

### R49. A dashed F10 drawing, and the game master slot from `mission.yaml` — **no pilot needed**

[`FIX-OPEN-TRAINING-CAUCASUS-FINDINGS`](.backlog/FIX-OPEN-TRAINING-CAUCASUS-FINDINGS/PRD.md), ticket 03 (and a look at ticket 01 on the way).
The tests check what is written in the mission; what DCS draws from `style = "dash"` is only seen in game.

**Prepare**: a scratch mission folder built from the lot's branch, with `mission.ground_control: {game_master: 2, pilot_control_vehicles: true}` in `mission.yaml`, and three drawings added to its folder through the MCP `add_map_drawing` on the `Common` layer: a circle `style: dash`, a line `style: dot`, a rect `style: boundry1`.

1. Open the built `.miz` in the Mission Editor.
   - **Verified**: it loads without a Lua error, the draw panel lists the three drawings, and each shows its style (dashes, dots, boundary marks) on the editor map.
   - **Not verified**: a Lua error naming `me_draw_panel.lua` on load — the style name is wrong or a field is missing; note the line.
2. Start the mission and open the F10 map.
   - **Verified**: the circle is dashed, the line dotted, the rect drawn with boundary marks.
   - **Not verified**: they show solid — DCS needs more than `style` in game; the drawing as the editor re-saves it (step 1, then save) says which field.
3. Open the slot list.
   - **Verified**: two Game Master slots per side, and a pilot can take a ground vehicle from the F10 map.

### R47. What *Kolkhida* mission 1 found, once fixed — **a pilot for items 1 to 3, two for item 7**

[`FIX-CAMPAIGN-MISSION-1-FINDINGS`](.backlog/FIX-CAMPAIGN-MISSION-1-FINDINGS/PRD.md), and ticket 02 of [`FIX-CAPTURE-ZONE-MEMBERSHIP`](.backlog/archive/FIX-CAPTURE-ZONE-MEMBERSHIP.md).
Measured with David on 2026-10-09 (`D:\dev\_VEAF\tmp\dcs-session-2026-10-09-kolkhida`, mission 1 rebuilt as flown, fiddle hook): every stand of Batumi and Senaki is on `RUNWAY` surface; a CH-47F inside Batumi's zone gets *Request Equipment* and no crate, because CTLD creates it under the USA, absent from a campaign's coalitions (fixed in VEAF/CTLD, to be vendored); "Escort me" spawns its escort locally, from a placed slot in the air and from a dynamic slot on the ground.

**Prepare**: a copy of `D:\dev\_VEAF\_campaigns\campaign-kolkhida` (never the live campaign), mission 1 rebuilt from the lot's branch **with the CTLD release that takes the unit's country**, security off in the copy, a game master slot, a CH-47F slot on Batumi stand 6 and on a Kobuleti stand **inside its logistic circle** (stand 24 is 1 200 m out of it: no crate, no troops — measured 2026-10-10; David keeps the 250 m zone, pilots taxi into the circle), an A-10C slot in the air near Batumi, `rules.assault_seconds: 60`.

**Run 2026-10-10** (`D:\dev\_VEAF\tmp\dcs-session-2026-10-10`, CTLD rc13, no pilot): item 1 at Batumi — troops board, the crate appears **20 m** abeam, because the campaign's `ctld-config.yaml` predates rc13's per-type `crateSpawnSector`/`crateSpawnDistance` (to be completed before mission 2); item 2 passed (`EL:16` on the CDU, ground 5.0 m); item 3 — ATC silent and no garrison unit on the concrete at all three fields, but the QRA on the runway was destroyed 5 s after its scramble: fixed in [`FIX-QRA-GROUND-START`](.backlog/archive/FIX-QRA-GROUND-START.md), to be run again. The QRA counts **human** aircraft only: an AI intruder does not trigger it. Item 4 passed without a red player (no smoke, no call; the red-player half needs a second pilot); item 6 passed (the convoy became Poti's garrison and drove on to the centre, 0 m); item 7 passed (A-10C 0, Hornet with AIM-120 1, *3 player(s) on CAP* fixes 3). Found on the way: a convoy holding at its standoff in front of an enemy DCS does not make it engage stays frozen, its watch refreshing the contact for ever. **Second pass, the same afternoon** (`TEST-Kolkhida-M1b`, built from `develop` with FIX-QRA-GROUND-START): item 1 passed at Kobuleti too, the CH-47F set to a ground start 40 m from the circle's centre (a client helicopter on a stand is seated elsewhere by DCS, now in `known-limitations.yaml`); item 3 passed, the Senaki MiG-29 pair rolling from the runway with its wheels up 25–35 s after the scramble. Not explained: on the first entry into the air slot inside the zone the QRA did not react for about 90 s; on the second it did within 5 s.

4. *(ticket 07)* Fire on the red assault convoy until it falls back, no red player connected.
   - **Verified**: no smoke, no troops-in-contact call; with a red player connected, both come back.
5. *(ticket 09, on dcs.veaf.org)* "Escort me" from a blue dynamic slot, as on 2026-10-08.
   - **Verified**: the escort comes, or a message says why it does not; the server's `dcs.log` has an `Escort me` line either way.
   - **Re-opened, no message and no `Escort me` line**: the click reached another command — F10 id reuse after a menu rebuild (ticket 09's hypothesis, CTLD's `FIX-MENU-STABLE-ENTRIES`); note which menu screen was open and for how long.
### R46. The opposition level, from the shipped build — **one pilot for item 3**

[`FEAT-OPPOSITION-SCALES-WITH-PLAYERS`](.backlog/FEAT-OPPOSITION-SCALES-WITH-PLAYERS/PRD.md), tickets 02, 04 and 05.
On the mocks: the tiers, the hysteresis, the marker and its security, the "Auto scale" choice. What the mocks cannot show: the radio menu as DCS draws it, `coalition.getPlayers` on a real server, and a QRA scrambling the tier of the level.

**Prepare**: a Caucasus test mission built from the branch, security off, a game master slot and one blue client slot, `opposition: { level: 6 }`, a red QRA over Kobuleti with `scale_with_opposition: true` and tiers `1` → `MiG-29 QRA-1` and `5` → `MiG-29 QRA-1`, `MiG-29 QRA-2` (no `random_pick`), and a combat mission `CAP Red` with its skills and scales.

1. F10 → **Opposition** → *Niveau actuel*.
   - **Verified**: "dimensionnée pour 6 avion(s) (fixe)" shows to everybody.
   - **Re-opened, no menu**: `dcs.log` around `OPPOSITION` — the generated `veaf-config.lua` should carry `veafOpposition.configure({level = 6})` before the modules and `veafOpposition.initialize()` after them.
2. Marker `_opposition 2`, then `_opposition players`.
   - **Verified**: two announcements, "2 avion(s) (fixe)" then the count of players connected with "suit les joueurs connectés".
   - **Re-opened, nothing**: the marker stayed on the map — the handler did not answer (`dcs.log`, `COMMANDS`).
3. `_opposition 6`, then fly one blue aircraft into the QRA zone.
   - **Verified**: **both** MiG-29 groups scramble (the tier of 6, not the tier of 1).
   - **Re-opened, one group**: the tier came from the zone count — `dcs.log`, `chooseGroupsToDeploy(` should read `6`.
4. F10 → combat missions → `CAP Red` → a skill → *Taille auto (niveau d'opposition)*.
   - **Verified**: the copy at scale 3 activates (`* scale 3` in the menu).
   - **Re-opened, no entry**: the menu was built before the level was configured.

**Run 2026-10-10** on *Kolkhida* mission 1 (`D:\dev\_VEAF\tmp\dcs-session-2026-10-10`, two passes): item 5 passed (both columns left 60 s after the start, the reserves down by the units sent; the message and the arrow not looked at by eye); item 6 passed (the red column took Poti, its 9 units became the garrison, no `Poti garrison` group, both axes gone); item 7 half passed — `campaign apply` on a copy listed « convoi Kobuleti → Poti : 10 » in the losses, but no convoy was on the road at the end, so « encore en route » is still unseen; item 8 passed as R47 item 7.

5. *(ticket 04, assault convoys)* A test campaign mission (`campaign next`) with Poti neutral between a blue Kobuleti and a red Senaki, `rules.assault_seconds: 60`.
   - **Verified**: after 60 s a red column leaves Senaki by road towards Poti (blue gets "une colonne ennemie quitte Senaki…", an arrow on the F10 map), and a blue one from Kobuleti; the red reserve in the state file is down by the units sent.
   - **Re-opened, nothing leaves**: `dcs.log` around `assault convoy` — "nothing left in reserve", or no `will send` line (the rule did not plan it).
7. F10 → Campaign → Assaults → *Kobuleti vers Poti* in a blue slot, then end the mission with the convoy on the road and run `campaign apply`.
   - **Verified**: the debriefing lists "convoi Kobuleti → Poti" losses and "encore en route : N unité(s) rendue(s) à la réserve".
8. *(ticket 05, the players on CAP)* `_opposition air_to_air`, then two players in the air: one with AIM-120 (or R-77, AIM-7, R-27R), one with bombs and two AIM-9.
   - **Verified**: after a minute at most the level announced is 1 — the fighter, not the bomb truck; the bomb truck rearmed on the ground with AIM-120 and back in the air makes it 2.
   - **Re-opened, 0**: `getAmmo` on a player aircraft does not give `desc.missileCategory` and `desc.guidance` as the schema says: dump one with `fiddle.sh` (`return veaf.p(Unit.getByName("<pilot unit>"):getAmmo())`).
   - **Re-opened, 2 from the start**: the AIM-9 is reported radar-guided — the same dump says which field to read.

### R45. A convoy under fire, from the shipped build — **no pilot needed**

**2026-12-07**: item 3 not run, no SRS server on DAVID-BUREAU. Item 2 cut short twice; the second time both groups fell back on the road (1–17 m), at 4–7 m/s, the trucks out of the BMPs' sight within 30 s. First time: an `armor 0, defense 0` convoy stayed on the road, unseen by the BMPs, then fell back and called for help, its trucks driving off by the road; where it ends is not measured, and `GROUNDAI.convoys` from `mission.yaml` needs its own mission.

**Measured 2026-12-04** on `DCS-CHECKS-M1-Demo-FR.miz` (6.41.0+d256a55f), the convoy spawned through the bridge (`veafShortcuts.executeCommand`) in the `Embuscade` zone, David in a blue A-10C II slot on the ground at Kutaisi:

- `armor 1, defense 0` is not a weak convoy: it came with 4 IFV Warrior, saw one BMP-2 at a time, fought, and destroyed two of the three without calling.
- Items 2 (`GROUNDAI.convoys`, outgunned fall back toward an airbase) and 3 (SRS voice): not run.
- Item 1, the last point: ✅. `armor 0, defense 0` (no armoured vehicle) made contact at 18:35:15 UTC, fell back and held (`no contact for 60 s, holding`), set `calledForHelp`; David saw the *TROOPS IN CONTACT* message, the green smoke on the convoy and the red one on a BMP-2.
- Item 4: ✅. With the renewal switched off through the bridge (`SMOKE_RENEW_PERIOD = 3600`), the green smoke set at 09:03:54 mission time went out at 09:09:07: **313 s**. `SMOKE_RENEW_PERIOD = 300` is already just below it, nothing to change; written to `known-limitations.yaml` (`a-smoke-lasts-five-minutes`).


[`FEAT-CONVOY-UNDER-FIRE`](.backlog/FEAT-CONVOY-UNDER-FIRE/PRD.md), ticket 07.
Already seen on 2026-10-08 with the module hot-loaded into a running mission (`D:\dev\_VEAF\tmp\dcs-session-2026-10-08-convoy\`, probes `p*.lua` through `fiddle.sh`): the watch made contact at 1.9 km before any shot, the trucks left at once and whole, the Bradleys closed in and destroyed a BMP-2 and a BTR-80 in 16 s from ~1.3 km without a loss, the convoy held after 60 s, and `resume` brought the trucks back.
**Run again on the shipped build the same day**, the demo's `convoy-ambush` step (`recette_pont.py`, 2 checks, 0 failed): `-convoy, dest EMBUSCADE, side blue` was attached to the watch by the spawn itself, made contact, split, closed in and destroyed the three red vehicles without a loss (20 vehicles out of 20 intact), held, and `_gc convoy, resume` merged it back into one group. Items 1 and 5 below are done but for the text and the smokes, not looked at.
**Third pass, the same afternoon**, hot-loaded into the demo's test mission after David's remarks: a strong convoy reported the contact under its callsign (*Bison, contact avant, …, on engage le combat*), without a call or smoke, the tactical message 18 s after; an F10 marker showed it during the contact and went with it; it drove on only once the ambush was destroyed, fetched its trucks and drove on as one group, by road. An outgunned convoy fell back with both groups on the road, out of the ambush's sight, called for help and held.
What is left: `GROUNDAI.convoys` from `mission.yaml`, an **outgunned** convoy falling back behind terrain to a friendly airbase, the **voice**, how long a smoke lasts, and the call and the smokes seen by eye.

**Prepare**: a Caucasus test mission built from the branch, security off, a game master slot, `GROUNDAI: { enabled: true, convoys: [ "Supply North" ] }` with a Mission Editor group `Supply North` (one HMMWV, three trucks) on a road 6 km from Kutaisi, and on DAVID-BUREAU the `SRS_for_scripting_config.lua` of the ground AI page ([Faire parler la mission](doc/mission-maker/scripts/veafGroundAI.md#srs-voice)) with an SRS server running.

1. `_spawn convoy` toward a road with two BMP-2 400 m off it; a ridge beside the road. **Done on 2026-10-08 but for the last point** — `side blue`: `-convoy` is red by default.
   - **Verified**: `_gc convoy, status` answers (the spawn attached it); contact before the first red shot; `<convoy> unarmed` leaves at once; the call for help appears to blue with a red smoke on the nearest BMP and a green one on the convoy.
   - **Re-opened, no status**: the convoy was not handed to the watch — `veafGroundAI.initialized` was false when it spawned.
2. Let `Supply North` drive into three BMP-2 (outgunned: 1 against 9).
   - **Verified**: armed and unarmed fall back, through a point the BMPs cannot see, toward Kutaisi; the column does not bog down on the first leg.
   - **Re-opened**: it stays in sight of the BMPs, or bogs down — note where (F10 map) and whether a road was near.
3. Listen on 243.0 AM in SRS during item 1.
   - **Verified**: the call is heard.
   - **Re-opened, silent**: `dcs.log` says `SRS is not configured` (the file was not read) or nothing at all (`os` missing).
4. Note when the green smoke of item 1 disappears, by eye.
   - **Answer**: its duration — write it into `known-limitations.yaml` and set `ConvoyUnitHandler.SMOKE_RENEW_PERIOD` just below it.
5. After a won fight, a minute with nothing in sight. **`_gc convoy, resume` and the merge done on 2026-10-08**, on the shipped build; the convoy then drove on **across country**, 330 to 376 m from the road — fixed since (it goes back to the road first), and the resume is automatic after a fight.
   - **Verified**: without any order, *back on the road*; the trucks drive straight to the armed vehicles, the convoy becomes one group (`dcs.log`: `merged back`) and drives on **by road**; no call for help nor smoke during that fight, only the contact message.
   - **Re-opened**: it holds after a won fight, or drives across country — note the distance to the road (`land.getClosestPointOnRoads`).

### R44. A multi-mission campaign, two missions end to end — **no pilot for items 1 to 5**

[`FEAT-MULTI-MISSION-CAMPAIGN`](.backlog/FEAT-MULTI-MISSION-CAMPAIGN/PRD.md), tickets 04, 06, 07 and 11.
The 62 Lua tests and the Python suite prove what `veafCampaign` hands to DCS and what `campaign apply` makes of it; what DCS does with an airbase changing hands, a warehouse read, a unit started short of missiles or a bridge destroyed again is unmeasured.

**Prepare**: copy `src/defaults/campaign-folder/` to a working folder, add a `template/` mission folder (`prepare --theatre Caucasus`, security off), `campaign init`, `campaign next`, build `missions/mission-01/mission`, `dcs-serve` running for `fiddle.sh`.

1. Start mission 1, wait 70 s.
   - **Verified**: eleven garrisons on the F10 map with their circles and labels, `Campaign → Situation` lists 12 zones, `Saved Games/DCS/Missions/Saves/Western Georgia/mission-01.state` exists.
   - **Re-opened, nothing drawn**: `veafCampaign.data` missing — look for `no campaign data` in `dcs.log`.
   - **Re-opened, no file**: `io`/`lfs` sanitized on this install, or the folder not created — `cannot write the campaign state` in `dcs.log`.
2. Destroy every unit of `Gali garrison` with `fiddle.sh` (explosions, not `destroy()`), then put one blue ground unit in Gali for 130 s.
   - **Verified**: *Gali … est neutre*, then *Gali a été prise par le camp bleu*, a blue garrison appears, the circle turns blue.
   - **Re-opened, never taken**: `dcs.log` says `neutral zone [Gali] held by …` at each change and names the object of each side — a red one after the garrison died is what blocks it (on 2026-10-06 Senaki stayed neutral with two Abrams in it; dead units are filtered out since, and the retest took it at once).
   - **Re-opened**: no capture — `sidesPresent` saw nothing; dump `world.searchObjects` over the zone in `fiddle.sh`.
3. Destroy all of `Senaki garrison`, put blue ground units on Senaki-Kolkhi for 130 s, then read `Airbase.getByName("Senaki-Kolkhi"):getCoalition()` and spawn a blue dynamic slot there.
   - **Verified**: coalition 2, the blue slot is offered, and no red unit standing on it makes DCS take it back (`autoCapture(false)` holds).
   - **Re-opened**: the coalition stays 1, or the slot list is unchanged — record which one in `known-limitations.yaml` (`kind: dcs`).
4. Read `Airbase.getByName("Kobuleti"):getWarehouse():getInventory()` before and after a blue aircraft takes off with two missiles.
   - **Verified**: the aircraft count drops by one and the missile count by two — the state file's `warehouse` can be written back (ticket 06).
   - **Re-opened**: counts unchanged or absent — record what the call answers; writing back stays out of scope.
5. Spawn a SAM with `coalition.addGroup` and a reduced ammunition entry if the API takes one, or check `Unit.getAmmo` after `fiddle.sh` fires two missiles; destroy a bridge (`scenery-objects` gives its id) and try both an explosion at its position and a scenery destruction zone at the next start.
   - **Verified**: one way leaves the bridge down without collateral — note it for ticket 07; a SAM can start short — note it for ticket 06.
   - **Re-opened**: neither — record it, and the PRD says how the low stock is rendered instead (fewer launchers, a more cautious IADS).
6. End mission 1, `campaign apply` its state file, `campaign next`, build and start mission 2.
   - **Verified**: Gali and Senaki are blue, Senaki offers blue slots, the destroyed units of the other garrisons are missing, the strategic briefing tells it.
   - **Re-opened**: anything not carried over — compare `missions/mission-01/campaign-state.after.yaml` with what mission 2 shows.
7. Kill the server process in the middle of mission 2.
   - **Verified**: `mission-02.state` (or its `.tmp`) holds the last interval, and `campaign apply` reads it.

### R42. A CAP splits over two targets, and lets a leaving one go — **no pilot needed**

**Measured 2026-12-07**: item 1 ✅ twice (each blue aircraft its own target and its own shots; ticket 02 closed). Item 2 ❌: a blue CAP chased a red that turned away 62 km off until 79 km from its zone centre, with no watchdog order — DCS's own pursuit; [`FIX-DCS-CHECKS-2026-12-07`](.backlog/FIX-DCS-CHECKS-2026-12-07/PRD.md) ticket 02. Beware the demo's carrier escorts and red air when choosing where to run it.

[`FEAT-CAP-WATCHDOG`](.backlog/FEAT-CAP-WATCHDOG/PRD.md) tickets 02 and 03.
The mocks prove what the watchdog hands to DCS; they cannot say whether DCS lets an aircraft's own `EngageUnit` (on the **unit** controller) win over its group's tasks — the whole of ticket 02 rests on that.

**Run** on any mission built from the branch, with the log level of `veafSpawn` at `debug` (security off, `security.disabled: true`):

1. A blue two-ship CAP — `_spawn cap, name fox3, side blue, hdg 90` — then two red fighters 30 NM east of it, a few miles apart, flying west at it (two `_spawn cap, name fox3, side red, hdg 270`).
   - **Verified**: `dcs.log` shows `CAP aircraft … goes for target …` with a different target for each blue aircraft, and each one shoots at its own (F10 view, or the shot events).
   - **Re-opened, unit tasks ignored**: both blue aircraft fire on the same red one — DCS keeps the group's task; drop the spread (`applyCapSpread`) and close ticket 02 with this measurement.
   - **Re-opened, unit tasks break the group**: an aircraft given its own target leaves the fight or the patrol and does not come back after `follows its group again` — note what `resetTask` did to it.
2. Once a red fighter has turned away and is more than 40 km from the blue CAP.
   - **Verified**: `targetName=… is leaving, not chasing it`, the blue CAP flies back to its zone.
   - **Re-opened, chases anyway**: the CAP keeps after it — read `targetAspect=` in the trace; the velocity may not answer, which ranks it flanking.
   - **To tune**: a CAP that gives up too early or too late — the cut-off (`veafSpawn.CAP_COLD_CUTOFF`) and the boundaries are estimates, change them through `fiddle.sh` on the live mission before changing the code.

### R41. `-awacs` and `-escort` — does the escort defend? — **no pilot needed for the AWACS half**

**Measured 2026-12-07**: item 2 ✅ (the escort of `Texaco 1` engaged a red two-ship, shot both down, came back to 0.4 NM); item 3 ✅ for the marker (*Escort me* needs a pilot airborne); item 4 not answered — the neutral C-130 was added by script, and a group added by script is not escorted whatever its side ([`FIX-DCS-CHECKS-2026-12-07`](.backlog/FIX-DCS-CHECKS-2026-12-07/PRD.md) ticket 01); it needs a neutral airplane placed in the Mission Editor.

**Measured 2026-12-04** on `DCS-CHECKS-M1-Demo-FR.miz` (6.41.0+d256a55f), bridge readings:

- Item 1, the AWACS: ✅. `-awacs hdg 90, escort fox3` spawned a **red** `AWACS A-50` (red is the command's default side) at FL300, 294 kt, on its race-track (track 090, then turning back through 039, 339, 277); the message gave 251.000 MHz AM; Skynet logged it added to `red iads` with a 204 km radar range.
- Item 1, the escort: ❌. `AWACS A-50 escort` (an F-15C, one aircraft) never joined: it went down and landed at Gudauta.
  The `-awacs` AWACS now gets a callsign (FIX-DCS-CHECKS-2026-12-04 ticket 03); Seen 2026-12-07: it does not, a group added by script is not escorted at all — [`FIX-DCS-CHECKS-2026-12-07`](.backlog/FIX-DCS-CHECKS-2026-12-07/PRD.md) ticket 01.
  Three escorts respawned through the bridge did the same: `#2` with the `Escort` task also pushed by `controller:setTask`, `#3` with the group's main task forced to `Escort` (the clone keeps the template's, `Intercept`).
  The single-waypoint route is not the cause: `Overlord 1 escort`, placed in the editor, also has one waypoint and follows its E-3A.
  **The discriminating run**: `veafSpawn.spawnEscort("fox3", "Overlord 1", …)` — same code, but escorting the editor's E-3A — joined it at FL300 within 2 min (1.1 NM and closing).
  So DCS refuses to escort the AWACS **spawned from its type** by `-awacs`, not the escort's task. No error in `dcs.log`.
  A lead, not proven: the spawned A-50 has **no callsign** (`getCallsign()` answers `-1`), and `dcs.log` logs `Error in wMessage::buildSpeech(), event = wMsgFlightOnStation` at the second it appeared (17:57:24.723).
- Item 2: not run, no escort to defend. Items 3 and 4: not run.


[`FEAT-AWACS-ESCORT-COMMANDS`](.backlog/FEAT-AWACS-ESCORT-COMMANDS/tickets/04-in-game-check.md) ticket 04.
The mocks prove what is handed to DCS; three things only DCS can answer: whether an AWACS built from its type (no template, no callsign set) flies its race-track and answers on its frequency, whether the datalink and Skynet take it, and above all **whether an escort shoots** or only flies alongside — the defect David asked this lot not to ship.

**Run** on any mission built from the branch, with a blue slot (security off, `security.disabled: true`):

1. `-awacs hdg 90, escort fox3` on open ground.
   - **Verified**: an E-3A on an east-west race-track at FL300, `AWACS E-3A escort` 3 km behind it then in formation; the AWACS answers on 251 AM from the radio menu; `veafSkynet` logs it added to the blue network.
   - **Re-opened, the AWACS**: it flies straight on, or lands — the `Orbit` task is not taken; read its route with `veafAircraftSpawn.groupRoutes["AWACS E-3A"]`.
   - **Re-opened, the radio**: no answer on 251 — the group's `frequency` is not what DCS reads for an AWACS; a callsign may be needed too.
2. A red CAP flying at the AWACS: `_spawn cap, name fox3, side red, hdg 270` 40 NM east of it.
   - **Verified**: the escort leaves the AWACS to engage the red CAP, and comes back to it afterwards.
   - **Re-opened, decorative**: the escort stays in formation while the CAP shoots — `Escort` with `OPEN_FIRE` is not enough; try `WEAPON_FREE` through `fiddle.sh` on the live escort before changing the code.
3. A `-escort fox3` marker next to a blue AI airplane, and *F10 → VEAF → SPAWN → +Escort me (fox3)* from the slot once airborne.
   - **Verified**: each escort spawns behind its charge and follows it.
   - **Re-opened**: *Escort me* answers nothing — read `dcs.log` for the refusal (level, or no group).
4. A `-escort fox3` marker next to a **neutral** AI airplane (a country of the neutral coalition).
   - **Verified**: the blue escort follows the neutral airplane.
   - **Re-opened**: it spawns, then flies its waypoint and goes home — DCS does not take an `Escort` task on a group of another coalition; the doc must then say friendly only, and `findEscortableAircraft` drop the neutral side.

### R35. Combat-zone ground units start warm — the thermal look

**Field reports, 2026-10-15 and 10-22** (*Kolkhida*): an F/A-18C TGP found nothing on Senaki's S-300 site, and no IR pod found anything at Zugdidi, whose 22 garrison units were alive and swept for. A ready test mission: *Kolkhida* mission 3 (`D:\dev\_VEAF\_campaigns\campaign-kolkhida\missions\mission-03\mission\`, kept for this), Zugdidi's units — see the ticket.

[`FIX-COMBATZONE-DEAD-UNIT-HAS-NO-GROUP`](.backlog/FIX-COMBATZONE-DEAD-UNIT-HAS-NO-GROUP/tickets/02-zone-defences-start-warm.md)
ticket 02. **The script half passed on 2026-10-03**: the five vehicles `combatZone_WahnerHeide_Easy`
handed DCS all carried `coldAtStart = false`. What DCS makes of it cannot be read by a script.

**Run** (session c, M3, `c_warm.lua`, slot `TEST-WARM A-10 TGP`): the zone plus three BMP-2 controls
600 m north of its centre, west to east `coldAtStart = true`, `false`, no key. Pod in white-hot:

- **Verified**: the `true` control dark, the `false` control bright, the zone's vehicles bright — and
  the `no key` control says what DCS does with a missing key.
- **Nothing concluded**: the three controls alike (the pod cannot tell at that range or hour).
- **Re-opened**: controls distinct but the zone's vehicles dark. A second look 15 min later says
  whether a warm vehicle cools standing still.

### R38. `/secu login` and a listed pilot on a live server — **needs a server, not the local game**

[`FIX-SECU-VERB-AND-LOG-NOISE`](.backlog/FIX-SECU-VERB-AND-LOG-NOISE/tickets/01-secu-login-promises-nothing.md)
ticket 01. The mission half shipped in 6.26.0; the hook half (`VEAF-Server-hook.lua` v2.7.1, sending
the pilot's level with every slot change) was copied by hand to all six servers on 2026-10-01. The
reported scenario needs a multiplayer server and a pilot listed in `veaf-pilots.txt`, which a local
single-player session cannot give.

**It could not pass before [`FIX-SECURITY-GROUP-LEVEL`](.backlog/archive/FIX-SECURITY-GROUP-LEVEL.md)**: from 6.14.0 every secured `+` click was refused to every pilot (`Group.getByID` does not exist, found on `private1` on 2026-10-10).
Run it on a mission built with that fix, and add what that lot leaves to check: the click passes from a **dynamic** slot and from a **placed** one, an **unlisted** pilot is refused, and `/secu elevate` answers on a mission whose `mission.yaml` does not list `SECURITY`.
That closes the lot too.

**Run**, on any VEAF server running a 6.26.0+ mission: a pilot listed at level ≥ 10 takes a slot and
clicks a secured `+` combat-zone command **without any verb**; then, **still connected**, the mission
is reloaded and he clicks it again; then `/secu login` in chat. With `VEAF-REMOTE` and
`VEAF-SECURITY` at `debug`, the log shows which way in each click took.

- **Verified**: both clicks pass with no verb, no `took [...] with no known level` warning, and
  `/secu login` answers that there is no global login any more, pointing to `/secu elevate`.
- **Re-opened**: the click after the reload is refused (the slot was registered with no level —
  the hook's level did not arrive), or `/secu login` still announces "authenticated for 10 minutes",
  or the `unusable auth duration []` warning is back (an old mission or an old hook is loaded:
  check the version lines before concluding).

### R20. Does a departing player's slot change still arrive after DCS forgot the player, in 2.9.30?

Re-measures the known limitation `player-leaves-slot-after-dcs-forgot-the-player`
(`known-limitations.yaml`, measured 2026-09-30 on **2.9.29**). DCS 2.9.30.28536, released the same day,
says only *"Coalition change and aircraft Slot change events are corrected"* — which may or may not
be this ordering. Nothing breaks either way: `VEAF-Server-hook.lua` accepts a nil player info.

**Run**: no game needed, only the six VEAF servers running **2.9.30** for a day of ordinary play. Over
SSH, grep each instance's `dcs.log` for the disconnects and the slot changes that follow them, the same
count as the 2026-09-30 measurement (21 disconnects → 21 slot changes with no player info). Check the
version line at the top of each log first: a log still on 2.9.29 answers nothing.

- **Unchanged**: every disconnect is still followed by a slot change with no player info. Update
  `measured` to the date and add the DCS version to the symptom, then regenerate
  `docs/agents/dcs-runtime-traps.md` (`poetry run python -m veaf_libs.known_limitations`).
- **Changed**: the slot change arrives before the disconnect, or with the player info still readable.
  Record the new order in the entry, mark it fixed by DCS 2.9.30, and decide whether the hook's
  remembered-disconnect list is still needed.


**Partial reading, 2026-10-03 morning**: all six servers on **2.9.30.28536** since 2026-10-02 19:50.
Four disconnects overnight (private1 ×2, private2, public1): DCSServerBot logs `disconnect` then
`change_slot` in the same second every time — the order is unchanged. Whether the player info is nil
at the second call no longer shows in these logs (the hook writes it at `debug`). Four cases on a
quiet night: count again after an ordinary evening before touching `known-limitations.yaml`.

**Second reading, 2026-10-03 14:15**: five real departures since 2.9.30 (private1 ×3, private2,
public1), each `onGameEvent(disconnect)` then `onGameEvent(change_slot)` in the same millisecond, and
no `_playerDetails is nil` warning from the VEAF hook. Still unchanged, still few: an ordinary
evening is what is missing. The hundreds of `ASYNCNET … Client connect timeout` lines are aborted
connections, not players — do not count them.

### ✅ R23. How does DCS keep a scripted helicopter on the ground? — **run 2026-10-02**

**Result** (DCS session of 2026-10-02 15:49 UTC, `dcs.log` lines `HELITEST`, 5 min after the spawn):

| | Variant | What it did |
|---|---|---|
| A | `_spawn group` today | **refused**: `Mi-8MT MISMATCH DESCRIPTOR TYPE`, `Invalid Unit Module: "Mi-8MT"` — no group |
| B | `HELICOPTER`, no route | appeared 16 m up (ground height read as a height above ground), started its engine at once and **hovered 5–12 m up** for the whole 5 minutes |
| C | `TakeOffGround` | sat cold, started its engine at T+80 s, **took off at T+278 s**, landed at T+466 s (where, not measured) |
| D | `TakeOffGroundHot` | took off at T+11 s, flew off at ~50 m/s, landed at T+193 s (where, not measured) |
| E | `TakeOffGround` + `uncontrolled` | **stayed put** — on the ground, engine off, speed 0, the whole 5 minutes |

Only E keeps a helicopter on the ground. C and D behave alike once started: take off, fly about three
minutes, land. David, watching: C's rotor was still, then it started; D he never saw turning — which
the log contradicts (engine start at T+0, 54 m/s at T+90 s) unless D had already come back to its spot
when he looked. Positions were not logged, and the Tacview file is empty: `dcs.log.old` stops dead at
15:57:58 with no shutdown lines, so the session ended without Tacview writing it. Not worth a rerun —
the design takes E — but a rerun should log each helicopter's distance from its spawn point. Each of B–E logged `Error: Unit [Mi-8MT]: Corrupt damage model.`
on spawn, and all four kept `life=18` throughout — not investigated.

The original protocol follows.

Not a shipped fix but a **measurement**, which decides the design of
[`FEAT-HELICOPTER-SPAWN`](.backlog/archive/FEAT-HELICOPTER-SPAWN.md) ticket 02
([#164](https://github.com/VEAF/VEAF-Mission-Creation-Tools/issues/164)): a helicopter spawned by
`_spawn group` should sit where the marker is, and nobody knows which group data DCS keeps on the ground.

**Run**: `D:\dev\_VEAF\tmp\verify-helicopter-spawn\missions\Verify-Helicopter-Spawn_noon.miz` (built
2026-10-02 with 6.26.0, outside the repository; its script is `src/scripts/mission-script.lua` there).
Take the A-10C at Kobuleti and do nothing: **60 s after start** five Mi-8MT appear in a line on the
runway, 120 m apart, and a table is printed on screen every 15 s for 5 minutes — one line per variant,
`cat=1` meaning DCS sees a helicopter. `F10 Other… > HELITEST: relevé maintenant` prints it on demand.
Takeoffs, landings and crashes are printed as they happen. Everything also goes into `dcs.log`
(`grep HELITEST`).

| | Variant | What it stands for |
|---|---|---|
| A | `veafSpawn.doSpawnGroup("helotest")` | `_spawn group` as it is today: category `AIRPLANE`, speed 0, no route |
| B | category `HELICOPTER`, no route, altitude as `doSpawnGroup` writes it | fixing the category alone |
| C | one waypoint `TakeOffGround` | a cold helicopter on open ground |
| D | one waypoint `TakeOffGroundHot` | rotors running |
| E | `TakeOffGround` + `uncontrolled = true` | parked, waits for a start order |

**Read, for each letter, after the 5 minutes** (the last table, or `dcs.log`):

- `AGL=0`, `inAir=false`, `speed=0` all along: **it stays put** — a candidate for ticket 02.
- a `TAKEOFF` event or `AGL` rising: **it leaves** — it needs a task or the uncontrolled flag.
- `GONE`, a `CRASH` or `DEAD`: **it falls or is refused** — expected for A, and probably B, the altitude
  being read as a height above the ground.
- `not spawned` or a `… ERROR:` line: the group data was refused; the error text says why.

The answer to give is the five letters, each with what it did. Also say whether C and D look the same on
the ground (rotors stopped or turning).

### ✅ R33. An undamaged helicopter escorts a moving ground group — **run 2026-10-02**

**Result**: D took off from grass, kept its **20 life** to the end, and stayed **74 m to 2.9 km** from G
the whole drive, coming back close again and again (74, 136, 346 m) — circling the group within its 3 km
engagement radius. David, watching: "ça a l'air de bien fonctionner". `escort` ✅; R31 and R32 had been
spoilt by D hitting a map object as it took off from the runway.


R32's question again, without what spoilt it: D now takes off from grass away from the runway, where it
hit a map object in R31 and R32, and only G and D are in the mission. Expected: D's `from-escorted`
under ~2 km the whole way, and D's life staying at 20.

### ⚠ R32. A helicopter escorts a moving ground group — **run 2026-10-02, spoilt by damage**

**Result**: G drove ~2.9 km at 8 m/s; D was 262 m from it once and up to **6.4 km** in between — but D
was damaged from T+39 s (life 20 → 4), hitting a **map object** (a numeric scenery id) just after taking
off from the runway, as in R31, and David saw it **land at Senaki**: a damaged AI going home, not an escort
measured. C hit a map object too (T+49 s), and the tank again at T+217 s — `attack` ✅ twice. Hence R33.

The protocol was:


R31's mission with G driving to `ROUTE`, 3 km out on land (`_spawn unit, name M1126 Stryker ICV, dest
ROUTE`), so that D escorts a group that moves; HIT events now name what they hit; 20 minutes of
readings.

- **Fixed**: G's `from-spawn` grows as it drives, and D's `from-escorted` stays under ~2 km the whole
  way. `escort` is done.
- **D still wanders kilometres off**: `GroundEscort` does not hold a scripted helicopter on its group;
  `escort` leaves this lot for a known limitation.
- The HIT lines say what hit D and C around T+45 s in R31, if it happens again.

### ⚠ R31. Helicopters patrol, attack and escort — R30 with a passive target — **run 2026-10-02**

**Result** (21:39–21:49 UTC): **C** fired at T+160 s and T+174 s, hit twice, and the tank was gone at
T+197 s; it then circled 1.8–2 km from the target — `attack` ✅. **B** landed 16 m from `SHUTTLE`, took off
after its time on the ground and landed 100 m from home at T+570 s — a full shuttle ✅ (the next round not
watched). **A** looped as in R29 ✅. **D** came back near G now and then (460–590 m) but wandered up to
**7.2 km** from it in between — `escort` ❌ on a stationary group; `GroundEscort` is meant for a moving
convoy, not yet tried. Unexplained: D fell from 20 to 4 life around T+45 s and C from 15 to 13 around
T+60 s, each with a gun `HIT` of its own and no target logged. Hence R32.

### R31. Helicopters patrol, attack and escort — R30 with a passive target

R30's mission again, three placements corrected: the red tank spawned `alarm 1` (green: it does not
fire), A's engagement radius cut to 500 m (`capradius 500`) so it cannot reach the tank 1.1 km away, and
G moved to the other side of the runway, far from the tank. Read with R29's table below.

### ⚠ R30. Helicopters patrol, attack and escort — **run 2026-10-02, spoilt by the test's placements**

**Result** (21:07–21:12 UTC, events matched by group this time): the red tank, 200 m from G, opened
fire at T+11 s, **destroyed G** and hit D (life 4) and A. **A** fired at T+138 s and destroyed the tank —
an armed `patrol` engages a ground unit inside its zone ✅. **C** never fired: the tank was gone before it
was in a position to. **D** had nothing left to escort. **B** took off and landed at `SHUTTLE` as in R29.
Hence R31.

### R30. Helicopters patrol, attack and escort — the R29 mission corrected

Same mission, rebuilt: the red tank on open grass beside the far end of the runway rather than in a
village, G a real type (`M1126 Stryker ICV`), events matched by **group** name (R29 logged none), and
20 minutes of readings so B's shuttle goes round twice. Read it with R29's table below.

### ⚠ R29. Helicopters patrol, attack and escort — **run 2026-10-02, half-readable**

**Result** (20:53–21:08 UTC): **A** looped for 15 minutes 1.3–2.4 km from its point without drifting
— ✅. **B** landed **17 m** from `SHUTTLE`, stayed ~4 min 30, took off, landed **63 m** from home, and
was still down when the readings stopped — the `Land` task with a duration hands the route back ✅, the
second round not seen. **C** made attack passes down to 39 m and 750 m from the tank, which never lost a
point of life — the tank was hidden in a village (David's F10 capture) — then wandered 4 km off: not
readable. **G** and **D** were never spawned: `M1128` is not a DCS type, the script's mistake. No event
was logged: the script matched unit names against group names. Hence R30.

The protocol:

Tickets 05 and 06 of [`FEAT-HELICOPTER-SPAWN`](.backlog/archive/FEAT-HELICOPTER-SPAWN.md): none of
`SwitchWaypoint` loops, `Land` with a duration, `EngageTargetsInZone` or `GroundEscort` is measured on a
scripted helicopter.

**Run**: `D:\dev\_VEAF\tmp\verify-helicopter-combat\missions\Verify-Helicopter-Combat_noon.miz` (built
2026-10-02 from the branch, `--dev-mode`). Take the A-10C at Kobuleti; **10 s after start** six real
marker commands run, and a table is printed every 15 s for 15 minutes (`grep HELITASK` in `dcs.log`).
Takeoffs, landings, shots, hits and deaths are printed as they happen.

| | Marker command | Expected |
|---|---|---|
| A | `mi24, task patrol` | `AIR`, `from-spawn` around 1 km for the whole run |
| B | `mi8, task patrol, dest SHUTTLE` (grass beside the far end of the runway) | `LAND` near `SHUTTLE` (`from-shuttle` < 100 m), `GND` ~5 min, takes off, `LAND` back home, and again |
| T | `T-72B, side red`, 3 km out on open ground | the target: `GONE` or a `DEAD` event once C has done its job |
| C | `ka50, task attack, dest TARGET` | flies to `TARGET`, `SHOT` events, T destroyed, then circles (`from-target` stays under ~2 km) |
| G | `M1126 Stryker ICV` beside the runway | the escorted vehicle, `GND` |
| D | `ah64, task escort, dest <G>` | `AIR`, `from-escorted` staying under ~2 km |

**What each outcome means:**

- **As expected**: tickets 05 and 06 are done.
- **B never takes off again after its first landing**: a `Land` task with a duration does not hand the
  route back; the shuttle needs another shape.
- **A or B stops after one pass**: the `SwitchWaypoint` loop does not hold.
- **C reaches the target and never shoots**: `EngageTargetsInZone` is not honoured (or the Ka-50's
  loadout is not what it uses) — the `SHOT` events say which.
- **D flies off or circles its spawn point**: `GroundEscort` is not honoured.
- **`NOTHING SPAWNED` or an `ERROR` line**: the command was refused — the text says why.

### ✅ R28. A transport helicopter lands on open ground — **run 2026-10-02**

The destination moved to grass 150 m beside the far end of the Kobuleti runway (182 m from the field's
reference point), to separate the landing from the forest. **Result** (20:25–20:29 UTC): D flew 1.2 km,
was down **30 m from its point** 90 s after taking off, and stayed down to the end. The `Land` task
works, an airfield next to the point does not divert it, and ticket 04 is done.

### ❌ R27. A transport helicopter sent into a forest lands in the nearest clearing — **run 2026-10-02**

**Result**: as R26 — D hovered 8–34 m up, 106–121 m from its point, for minutes. David, watching: it was
trying to land where it stood, over the open field next to the forest (F10 capture). The clearing search
does not help here: asked for 30 m, `veaf.findSpawnPoint` steps down to 10 m, and the DCS call under it is
a lottery (`disposition-getsimplezones-is-a-lottery`). Recorded as
`helicopter-hovers-at-a-forest-edge`. The protocol was:


R26 showed the `Land` task working — D flew to its point, slowed and tried to land — but the point was
in a forest, and it hovered over the forest's edge 110–130 m from it for minutes (David's F10 capture,
2026-10-02). The landing point is now moved to the nearest clearing within 300 m, 30 m clear, found by
`veaf.findSpawnPoint`. Same mission, rebuilt, **same forest destination** on purpose.

- **Fixed**: a `LAND` event, then `GND`, with `from-dest` under ~300 m (the clearing, not the point).
- **Still hovering**: the search found nothing usable or DCS still finds no room — read `from-dest`.

### ⚠ R26. A transport helicopter lands on its point, with a `Land` task — **run 2026-10-02**

**Result**: the detour to Kobuleti is gone — D flew straight to its point, slowed to 15 m/s at 199 m
from it and descended — but it did not land: 2 min 30 s hovering 10–28 m up, 110–130 m from the point,
which was in a forest. Hence R27.

R25 again, the mission rebuilt: the landing is now a `Land` **task** handed over by the cruise point,
500 m short of the destination — no waypoint of type `Land` any more. Same mission, same outcomes to
read as R25 below; D is the one that matters.

### ❌ R25. A transport helicopter lands on its point, on open ground — **run 2026-10-02**

**Result** (20:07–20:11 UTC, `HELITASK`): the destination was 2 851 m from Kobuleti, on land. D
flew to it, passed **193 m** from it at 59 m/s without slowing, turned back and landed on Kobuleti's
parking again (David, watching). So not the airfield under the point: the `Land` waypoint sends the
helicopter to the nearest field (`helicopter-land-waypoint-goes-to-the-nearest-airfield`). The role now
lands with a `Land` task — **R26**.

The original protocol:

R24 again, after two changes: the cruise now ends 500 m short of the landing point, and D's
destination is searched for by the script — 3 km from the runway, on land, more than 2.5 km from every
airbase (logged as `HELITASK HELIDEST x=… z=…, … m from <airbase>`). Same mission, rebuilt:
`D:\dev\_VEAF\tmp\verify-helicopter-tasks\missions\Verify-Helicopter-Tasks_noon.miz`. A, B, C and E are
there as a regression check.

- **Fixed**: D's `from-dest` falls without a loop, a `LAND` event, then `GND` with `from-dest` under
  ~100 m. Ticket 04 is done.
- **Lands, but far from the point**: the `Land` waypoint is not honoured on open ground either — the
  role needs another way to land (a `Land` task rather than a waypoint type).
- **Loops again**: the approach point is not enough; read `from-dest` against time in `dcs.log`.

### R24. A helicopter spawned from a marker parks, orbits and transports — **run 2026-10-02**

**Result** (DCS session of 2026-10-02 19:57 UTC, `dcs.log` lines `HELITASK`, read to T+5 min):

| | Command | What it did |
|---|---|---|
| A | `mi8` | stayed `GND`, speed 0 — ✅ |
| B | `mi24, task orbit` | airborne at T+15 s, circled 1.5–1.9 km from its point at ~150 m AGL — ✅, wider than the 1 km guessed below |
| C | `uh1, task orbit` | the same, 1.5–2 km — ✅ |
| D | `mi8, task transport, dest HELIDEST` | passed 291 m from the point at 150 m without descending, flew on 1.9 km, came back and landed **1 678 m from it, on Kobuleti's parking** (David, watching) — ❌ |
| E | `helopair, task orbit, alt 1000` | both Ka-50 airborne by T+36 s, ~300 m AGL, 1–2.3 km — ✅ |

D first read as two things: the cruise point sat right over the landing point (the cruise now ends
500 m short, `HELICOPTER_APPROACH`), and the destination was on an airfield. R25 showed the second
reading wrong: it is the `Land` waypoint itself that sends a helicopter to the nearest field.

The original protocol follows.

The checkpoint of [`FEAT-HELICOPTER-SPAWN`](.backlog/archive/FEAT-HELICOPTER-SPAWN.md) ticket 04, before
`patrol`, `attack` and `escort` are written: none of the DCS tasks the roles use is measured on a
scripted helicopter.

**Run**: `D:\dev\_VEAF\tmp\verify-helicopter-tasks\missions\Verify-Helicopter-Tasks_noon.miz` (built
2026-10-02 from the branch `feature/FEAT-HELICOPTER-SPAWN`, `--dev-mode`; outside the repository, script
in its `src/scripts/mission-script.lua`). Take the A-10C at Kobuleti and do nothing: **10 s after start** (60 s until R25)
five real marker commands run on the runway, 120 m apart, and a table is printed every 15 s for
8 minutes (`AIR`/`GND`, height above the ground, speed, distance from the spawn point). Events —
takeoff, landing, crash, shots — are printed as they happen; everything also goes into `dcs.log`
(`grep HELITASK`).

| | Marker command | Expected |
|---|---|---|
| A | `_spawn unit, name mi8` | `GND`, speed 0, the whole 8 minutes |
| B | `_spawn unit, name mi24, task orbit` | `AIR` within ~15 s, then `from-spawn` staying under ~1 km at ~150 m AGL |
| C | `_spawn unit, name uh1, task orbit` | the same, unarmed |
| D | `_spawn unit, name mi8, task transport, dest HELIDEST` | takes off, `from-dest` falling, a `LAND` event, then `GND` with `from-dest` under ~100 m |
| E | `_spawn group, name helopair, task orbit, alt 1000` | two lines, both `AIR`, around 300 m AGL |

**What each outcome means:**

- **As expected**: the role works; ticket 07 records it, and 05–06 can be built on it.
- **`NOTHING SPAWNED` or an `ERROR` line**: the command was refused — the text after it says why.
- **`from-spawn` growing without end (B, C, E)**: the `Orbit` task does not hold a scripted helicopter;
  the route needs another shape.
- **D never lands, or lands far from `HELIDEST`**: the `Land` waypoint is not honoured on open ground.
- **A takes off**: `uncontrolled` stopped holding it — R23 said otherwise, so read `dcs.log`.

The answer to give: the five letters, each with what it did.

---

---

## ✅ SETTLED — there was no DCS SAM bug (2026-08-22)

**Ground SAMs fire in 2.9.28.26385.** Measured twice on a bare map with no scripts whatsoever:

| Control test | Result |
|---|---|
| Three **SA-15 (Tor 9A331)**, red, alarm red, ROE fire-at-will | locked and fired |
| A complete **SA-6** — 2 × `Kub 1S91 str` + 4 × `Kub 2P25 ln` **in one group** — alarm red, ROE fire-at-will | **fired** |

So the theory this page carried for two days — *"ground SAMs do not engage at all in the current DCS
build"* — was wrong, and the second test is what closes it: the SA-6 is the multi-unit family, the one
whose launchers depend on a separate tracking radar, and it engages normally.

### What the first attempt at that test taught, which is the transferable part

The SA-6 control test **failed on its first run**: locked, launchers inert. The mission had the six
vehicles in **six separate groups**, one unit each. In DCS a SAM site *is* a group — the group's
controller is what hands a target from the radar to a launcher. Four launchers alone have no radar and
never fire; a lone `1S91` has its own radar and locks perfectly with nothing to command. That is
precisely what was seen, and it is indistinguishable from "DCS is broken" unless you look at the group
structure.

Which raises a question worth putting to Sharko rather than assuming: his report was *"j'ai reproduit le
bug sans script aucun, juste 3 sams sur une carte"*, with no mention of how they were placed. If they
were dropped as individual units — the natural thing to do when throwing a quick test together — his
mission had no SAM sites in it at all. **Unverified**, and his to answer.

### What this moves onto us

The cycling seen inside `verify-mission-c` — the SA-6 locks, slews, elevates, then returns to travel
state, five times, without firing — is therefore **ours**. A site that behaves correctly with no scripts
and stands down mid-engagement with Skynet running is being switched off by Skynet. See
[`FIX-SKYNET-SITE-GOES-DARK-BEFORE-FIRING`](.backlog/archive/FIX-SKYNET-SITE-GOES-DARK-BEFORE-FIRING.md).

It also reopens **Tripack's** report of silent zone SAMs on 6.15.2, which had been filed under "DCS is
broken for everyone". It never was.

Items **11** and **16** are fully measurable, with no double reading and no caveat.

## The session mission — built 2026-08-27, twice corrected 2026-08-28

`D:\dev\_VEAF\tmp\dcs-session-2026-08-27\` — **load
`missions\VEAF-session-2026-08-27-escortfix_noon.miz`**, the newest of the three. Caucasus, noon,
`language: fr`, security off, built with `--dev-mode` against the repository so it carries fixes no
release has yet.

Items 21, 22 and 10 were all run on it on 2026-08-28 and are closed — item 21's counts are recorded in
[`FIX-PLACEMENT-IGNORES-SCENERY` ticket 04](.backlog/archive/FIX-PLACEMENT-IGNORES-SCENERY.md),
item 22's answer in the `scenery-death-events-in-dcs` note and in `DROP-MIST` ticket 09. What remains
here is the mission itself, still the right one to load for anything needing a live VEAF mission on
Caucasus.

⚠️ **Two defects of the 27th's build, both fixed on the 28th — do not reintroduce them.**

1. **It carried two VEAF configurations.** `src/scripts/` held the demo mission's v5 `missionConfig.lua`
   (59 KB, `MISSION_NAME = "VEAF-Demo-Mission"`) *next to* the generated `veaf-config.lua`. Both ran, so
   every module initialised twice and **every radio submenu appeared twice**, the second one inert —
   19 submenus under the VEAF root where there should be 9. Deleting `missionConfig.lua` and rebuilding
   fixed it, confirmed by probing the live menu tree. The repository's own demo mission
   (`test/veaf-tools/demo-mission/src/scripts/`) is clean; the stale file came from extracting a v5
   `.miz`. **Anyone converting a v5 mission will hit this** — worth a guard of its own.
2. It was built before the `findEscortTask` fix, so item 10 could not pass on it.

**The item 10 control is built in and worth keeping**: one escort is named `Arco escort` (matching the
`<asset name> .. " escort"` convention, [`veafMove.lua:37`](src/scripts/veaf/veafMove.lua)) and the other
deliberately left as `Arco-escort1`, so a run can tell a working repair from a silent no-op.

⚠️ **The folders for items 3 and 4 are gone.** `dcs-session-2026-08-14` and `dcs-session-2026-08-24` no
longer exist; `tmp/` holds only the Foothold archives, now **4.7.0** where item 4's text targets 4.4.1.
Those two need rebuilding before they can be run — see `LIRE-MOI.md`.

⚠️ **`mission extract` → `mission build` does not round-trip.** The demo `.miz` stores its members under
lowercase `l10n/default/`, the extractor reproduces that faithfully, and the builder demands
`l10n/DEFAULT/` — it aborts with *"These components are missing … they are mandatory in a DCS
mission!"*. Renamed by hand for this session; worth a lot of its own, since a repository test mission
triggers it.

## An older mission, for items 0 and 0b — both since closed

`D:\dev\_VEAF\tmp\dcs-session-2026-08-14\TestMenuFR.miz` — Caucasus, `language: fr`, with the modules
that build menus (RADIO, SPAWN, COMBATZONE, ASSETS, WEATHER, NAMEDPOINTS, MOVE, TRANSPORTMISSION,
CASMISSION, SHORTCUTS, SECURITY) and security **left on**.

**It embeds the repository's scripts, not the published ones**, and that matters: release 6.13.0 has
none of these fixes, so a mission built the ordinary way would show the old behaviour and read as
"the fix does not work". Verified before shipping it here — the embedded bundle contains
`ZONES DE COMBAT`, `APPARITION`, `Activer la mission` and `menu.combatzone.root`, and its
`veaf-config.lua` declares `veaf.config.language = "fr"`.

**Utiliser `TestMenuFR-fixed.miz`**, à côté, et non `TestMenuFR.miz` : la première corrige les trois
défauts mesurés le 2026-08-15 sur la seconde — l'A-10 marqué `dynSpawnTemplate`, sa radio coupée, et un
démarrage à 03:48 ([ticket 04](.backlog/archive/FIX-SCRATCH-MISSION-PLAYABLE.md)). Tout
le reste est identique, octet pour octet.

Rebuild it, if needed, with:

```bash
veaf-build build --version 6.13.100 --skip-python
```

then from the mission folder:

```bash
veaf-tools mission build TestMenuFR . --dev-mode --scripts-path D:/dev/_VEAF/VEAF-Mission-Creation-Tools
```

## ✅ 0. The F10 menu reads French — verified in game 2026-08-14

David, in front of the game: the labels are correct. The 90 localised labels of
[`FIX-RADIO-MENU-I18N`](.backlog/archive/FIX-RADIO-MENU-I18N.md) are confirmed, and the release is no
longer gated on this. Kept as a line rather than deleted because it is the release's evidence.

## ✅ Le slot A-10 du 2026-08-14 : `dynSpawnTemplate`

David, en jeu : *"je le prends, et je reste spectateur"*. Le différentiel contre l'A-10 qu'il a ajouté
lui-même dans l'éditeur (mission `-david`) donne :

| | mon script (ko) | éditeur (ok) |
|---|---|---|
| `dynSpawnTemplate` | **`true`** | **`false`** |
| `communication` / `frequency` | `false` / 121.5 | `true` / 251 |
| `skill` | `Client` | `Player` |
| ids | 9001 | 9003 |
| parking | `43` / `16`, `airdromeId` 24 | `6` / `01`, `airdromeId` 22 |

`dynSpawnTemplate = true` ne décrit pas un slot : il désigne le groupe comme **modèle de spawn
dynamique**, ce qui suppose une base aérienne configurée pour ça — cette mission n'en a aucune. J'avais
copié le groupe depuis la démo avec son drapeau. David l'avait dit dès le premier jour : *"il n'y a que
des templates de groupe, et pas de base aérienne configurée pour les slots dyn"*.

**`skill` est innocenté** : David, 2026-08-15 — *"c'est pas le slot Client ; ça fonctionne dans une
mission DCS"*. Les ids forcés aussi (l'éditeur écrit 900x lui-même), et la paire parking, complète des
deux côtés. Consigné dans
[`FIX-SCRATCH-MISSION-PLAYABLE` 03](.backlog/archive/FIX-SCRATCH-MISSION-PLAYABLE.md).

**`TestMenuFR-fixed.miz`** corrige les trois défauts (drapeau, radio, midi), et **le slot a été pris en
jeu le 2026-08-15** — *"le A-10 fonctionne"*. Le correctif est donc mesuré, pas supposé, et cette
mission est celle à utiliser pour la suite de la session.

### ❌ R6. A FARP escort on clear ground must not move — **run 2026-09-01, negative**

**Run 2026-09-01: the escort moved on all three markers, open ground included.** The guard's line
never appeared. Instrumented in #898, twelve decisions gave gaps of 43.9 m to 127 m against a 12 m
clearance — the condition cannot hold, because `Disposition.getSimpleZones` samples at random rather
than tessellating. `FIX-PLACEMENT-MOVES-ON-CLEAR-GROUND` is reopened with these numbers, and its
ticket 03 replaces the method. **Re-run this item once that lands.**

Unblocks [`FIX-PLACEMENT-MOVES-ON-CLEAR-GROUND`](.backlog/archive/FIX-PLACEMENT-MOVES-ON-CLEAR-GROUND.md)
(shipped 2026-09-01) and item 04 of `FIX-PLACEMENT-IGNORES-SCENERY`. **Written up as item 25 at the
end of this file** — three markers, and the point worth repeating here: *a run where nothing moves in
any of the three is a failure, not a pass*. It would mean the fix turned tier 1 off.

### ✅ R8. Does a teleported escort hold formation — and does it engage? — **both yes, 2026-09-01**

Gates [`FIX-TELEPORT-ESCORT-WAYPOINT`](.backlog/archive/FIX-TELEPORT-ESCORT-WAYPOINT.md), which cannot be
started without this. Nothing shipped depends on it: this morning's escort fix
(`FIX-ESCORT-RESPAWN-DISTANCE`, #882) respawns the escort and repairs the task, and never touches the
teleport path's waypoint arithmetic.

**Why it needs measuring rather than reading.** The repository tells two stories. In the code, right
after the call that is supposed to make the escort escort:

```lua
veafMove.replaceMission(unitGroup_escort, EscortData)
--this method appears to not work very well, the escort just doesn't defend the group
```

And `FIX-ESCORT-RESPAWN-TASK`'s PRD says the opposite — *"works (escort held for 30 min)"* — and used
this path as the reference the respawn path was ported from. **They are not actually contradictory**:
an escort can fly formation for thirty minutes without ever engaging anything. Which is why this is
**two** observables and not one.

**Run**: on the session mission, drop a map marker somewhere clear and type

```
_move tanker, name Arco, teleport
```

Then watch two things, separately:

1. **Formation** — does the escort end up with Arco and stay with it?
2. **Engagement** — bring a threat to the pair (a `-spawn` fighter, or fly at them red) and does the
   escort actually engage it?

**What each answer means.** Four combinations, and they do not lead to the same repair:

| Formation | Engages | What it means, and what the lot then does |
|---|---|---|
| yes | yes | the path works; the code comment is wrong and gets deleted, and the lot is only the waypoint arithmetic |
| yes | **no** | **both notes are true** — the author was right about engagement, `RESPAWN-TASK` right about formation. The Escort task is being written to a waypoint that is not the one carrying it: the arithmetic *is* the defect, and finding 2 of the PRD is the whole fix |
| no | yes | unexpected; record exactly what was seen before anyone theorises |
| no | no | the path has never worked. The answer is probably to rebuild it on the respawn mechanism shipped in #882 rather than correct its waypoints — and the ASSETS / MOVE pages need updating |

**The control that is already built into the mission**, worth using here too: one escort is named
`Arco escort` (matching the `<asset name> .. " escort"` convention) and the other is deliberately left
as `Arco-escort1`. So a run can tell a working repair from a silent no-op — only the first is ever
found by name.

**Answered in game 2026-09-01, on the session mission's Arco: formation yes, engagement yes.** Every
escort engaged a threat brought to the pair. That is the first row of the table above — *the path
works* — so the code comment claiming the escort "just doesn't defend the group" was wrong and has
been removed, and `FIX-ESCORT-RESPAWN-TASK`'s PRD was right all along. The repository tells one story
now.

What remains is finding 2 only: the rewrite still targets the **last** waypoint, while `findEscortTask`
searches every one of them because the demo mission puts the task on waypoint 2 of 3.

**What to write down**: the mission, the date, and the two answers. Whichever of the two notes turns
out wrong gets corrected in the code comment *and* in `FIX-ESCORT-RESPAWN-TASK`'s PRD — the point of
this item is that the repository stops telling two stories.

### Reste de la session

- **0b** — l'avertissement de dépréciation dans `dcs.log`, qui doit être **absent**.
- **1** — la capture parking, 5 min par carte. Débloque le ticket 09 *et* la moitié au sol du slot
  joueur.
- Les items 2 à 8 inchangés ci-dessous.

---

## ✅ 0b. Les deux correctifs de sécurité — vérifiés en jeu 2026-08-15

Tous deux issus de [`FIX-DOCAUDIT-CODE`](.backlog/archive/FIX-DOCAUDIT-CODE.md) (PR #730). Gardés comme
preuve de release plutôt que supprimés.

- **Les noms de paliers passent.** `dcs.log` ne contient **aucun** avertissement de dépréciation — la
  migration des 24 déclarations vers `ADMIN` / `SENIOR_PILOT` / `KNOWN_PILOT` est donc complète. Le
  message qu'on cherchait est celui de [`veafSecurity.lua:112`](src/scripts/veaf/veafSecurity.lua:112),
  émis une seule fois par ancien nom rencontré.
- **`_transport` et le pilote listé.** Éprouvé le 2026-08-14 : la commande refuse bien, et l'essai a
  fait tomber un **second** défaut — le message affiché trois fois — corrigé depuis par la PR #735.

⚠️ **#735 n'est pas dans `TestMenuFR-fixed.miz`** : cette mission embarque les scripts du dépôt tels
qu'ils étaient le 2026-08-14, donc avant ce correctif. Pour vérifier que le message ne s'affiche plus
qu'une fois, reconstruire la mission d'abord.

## ✅ 1. La capture parking — faite le 2026-08-15

Caucasus, Syria et PersianGulf : **276 aérodromes, 6521 places**, dans
`veaf_build/dcs_data/airbase_dumps/parking/`. Le ticket
[08](.backlog/archive/FEAT-MCP-MUTATION-ACTIONS.md) est clos.

Ce que la donnée a **révélé, et qui bloque le 09** : `Term_Index_0` vaut `-1` sur les 6521 places,
donc `parking_id` **ne vient pas** de cette capture — voir l'item 9 ci-dessous. Au passage, `Term_Type`
change de jeu de valeurs d'une carte à l'autre (PersianGulf n'a aucun `68`, Syria est seule à avoir
`100`). D'autres cartes peuvent être capturées à l'identique : `tmp\bridge-maps\collect\` contient
aussi des missions pour GermanyCW, MarianaIslands, Normandy et SinaiMap.

## 🔎 9. D'où vient `parking_id` ? — débloque le ticket 09

[`FEAT-MCP-MUTATION-ACTIONS` 09](.backlog/archive/FEAT-MCP-MUTATION-ACTIONS.md)
(*"un deux-ship de F-16 sur la ramp à Incirlik"*) a besoin de `parking` **et** `parking_id` pour un
départ au parking. La capture donne `parking` (= `Term_Index`) et la **position exacte** du stand, mais
**pas** `parking_id` (`Term_Index_0` = -1 partout, et les paires parking/parking_id des vraies missions
n'ont aucune fonction dérivable). David, 2026-08-15 : investiguer d'abord, ne rien deviner.

Deux mesures à faire, dans cet ordre :

1. **D'où sort `parking_id`.** Dans l'éditeur, poser 3-4 avions sur des stands **connus** d'un même
   aérodrome (p. ex. Kobuleti), sauver, et me donner pour chacun `(parking, parking_id)` + le stand
   visé. Je corrèle à `Term_Index` et à la position de la capture : soit `parking_id` correspond à
   quelque chose de capturable (alors on étend la capture du ticket 08 pour le sortir), soit il est
   interne à l'éditeur et il faut l'obtenir autrement.
2. **Est-il indispensable si la position est exacte ?** Je te prépare une mission bâtie via
   `add_player_slot` avec la position + `parking` capturés et `parking_id` = `parking` ; tu la charges
   et tu regardes si l'avion se pose sur le bon stand. Si DCS se cale sur la position quoi qu'il
   arrive, un départ ramp n'a pas besoin du vrai `parking_id` et le 09 est débloqué tel quel ; s'il
   déplace l'avion ou refuse, le 09 attend le vrai `parking_id` de l'étape 1.

Rien à lancer côté outils pour l'étape 1 (c'est de l'éditeur) ; pour l'étape 2 je fabrique la mission
quand tu me diras que tu es en jeu.

## ✅ 2 et 2b — faits le 2026-08-15

Les deux aller-retours dans l'éditeur ont eu lieu. Résultats consignés dans
[`FIX-MCP-EDITOR-ROUNDTRIP`](.backlog/archive/FIX-MCP-EDITOR-ROUNDTRIP.md) (4 tickets) et dans le
[ticket 07](.backlog/archive/FEAT-MCP-MUTATION-ACTIONS.md), qui donne naissance au
[ticket 10](.backlog/archive/FEAT-MCP-MUTATION-ACTIONS.md).

Ce que l'éditeur a **gardé** : le groupe déplacé de 6 km avec sa route, le renommage, l'emport, la
ligne et l'étiquette sur la couche Blue, le waypoint retiré avec son reverrouillage d'heure — et la
**zone à 6 sommets**, ce qui tranche une question ouverte : `edit_zone` ne doit pas se mettre à
refuser au-delà de 4.

Ce qu'il a **jeté** : la tâche `Bombing`, écrite avec 6 paramètres là où une vraie en porte 11.

Ce qu'il a **recalculé** : le cap d'un avion en vol, remplacé par l'`atan2` du premier segment de sa
route, à la septième décimale. DCS recalcule, il ne casse rien.

Les cinq formes de dessin sont mesurées (`bridge-Syria-editeur.miz`) — et il y en avait cinq, pas six.

Ce qui reste de l'item 2, non fait : **voler** la route avec sa tâche d'attaque (l'éditeur l'ayant
supprimée, ça attend le correctif du ticket 01), et le rebuild qui confirme qu'un dessin survit à une
reconstruction depuis le dossier.

<details>
<summary>Consigne d'origine de l'item 2, conservée pour le prochain aller-retour</summary>

## 2. Open a mutated mission in the Mission Editor

The acceptance criterion of
[`FEAT-MCP-MUTATION-ACTIONS` 02 and 03](.backlog/archive/FEAT-MCP-MUTATION-ACTIONS.md), and the only half
no test can cover — `FIX-MAPRESOURCE-KEY` is what a plausible-looking write the editor rejects costs.

Take any built `.miz`, then through the MCP (or a Python call):

- `set_unit_properties` — change a loadout and a heading on one aircraft.
- `set_group_properties` — move a group **that has a route** a few km, and rename another.

Then open it in the ME and **save it**. What to watch for: no complaint on load, the moved group's
route still attached to its units, the loadout as asked, and — the one that would be silent — the
group still where you put it after the save.

Four more edits ship in the same lot and want the same pass, each with one thing that could be
silently wrong:

- `edit_route` — add a waypoint with an **attack task**, then *fly it*. The editor accepting a task
  table is not proof DCS runs it, and a flight that quietly does nothing is this ticket's worst case.
  Also remove the route's only ETA-locked waypoint and check the mission still **saves** (the action
  re-locks the first, which is what `FIX-WAYPOINTS-ETA-LOCKED` says DCS itself does).
- `edit_zone` — reshape a combat zone into a polygon with **more than four vertices**, save, reopen.
  The VEAF runtime handles any polygon through mist, but the ME has **no UI** for a non-quad zone, so
  whether it preserves or flattens the shape is unknown. If it flattens it, the action should refuse
  above four rather than warn.
- `add_map_drawing` — place a line and a textbox on the **Blue** layer, and check red cannot see them.
- The **rebuild**: build the mission from its folder again and confirm the drawing is still there. That
  is the entire reason drawings are not left to the editor.

## 2b. Measure the five drawing shapes that no mission here contains

`FEAT-MCP-MUTATION-ACTIONS` ticket 07 ships three shapes — line, rect, textbox — because those are the
only field layouts present in any `.miz` in this repository. `circle`, `oval`, a free-form `Polygon`,
`arrow` and `icon` are **refused by name** rather than guessed, since inventing a layout is
what `FIX-MAPRESOURCE-KEY` and `FIX-COMMUNITY-SOUNDS-PRUNED` both cost.

**It was six until 2026-08-15**, when David opened the editor and found no `chevron` tool. That name
came from a table of proposed verbs, never from a measurement — so the list that exists to stop
invented shapes was carrying one of its own. Removed from the code, the test and the ticket.

Five minutes in the editor closes it: draw **one of each** on any layer, save, and send the `.miz` (or
just its `mission` file). Each shape is then a table entry, not an investigation.

</details>

## ✅ 11. Checks 6 and 7 of `verify-mission-c` — verified in game 2026-08-22

`FIX-SKYNET-DYNAMICSPAWN-SCOPE` confirmed: `group added to RED IADS`, and `0 actual reactivations`
on a spawn into a dark network. The cycling seen alongside it is a **different** defect and now has
its own lot, [`FIX-SKYNET-SITE-GOES-DARK-BEFORE-FIRING`](.backlog/archive/FIX-SKYNET-SITE-GOES-DARK-BEFORE-FIRING.md).

---

## ✅ 12. Check 8 of `verify-mission-c` — verified in game 2026-08-22

`FIX-COMBATZONE-DELAYED-COMMAND`: a delayed `#command` dies with its zone.

---

## ✅ 13. Check 12 of `verify-mission-c` — verified in game 2026-08-22

`FIX-CARRIER-MENU-COALITION`: the carrier menu is there from the red side.

---

## ✅ 14. The FARP escort — verified in game 2026-08-24, after five rounds

[#232](https://github.com/VEAF/VEAF-Mission-Creation-Tools/issues/232), open since 2023 and "fixed" in
6.15.11 by a change that could not work. Confirmed still broken on 2026-08-22, then fixed for real
in #792 — **five** distinct defects, three of them sizing guesses of mine that a measurement would
have killed sooner. David's verdict: *« c'est bon, tout est en dehors du farp statique »*.

The transferable lesson, and the reason this took five in-game rounds instead of one: the placement
logged nothing about **why** it refused a spot, so each hypothesis cost a full DCS reload. It logs
at info now.

---

## ✅ 16. The combat zone alarm state — verified in game 2026-08-22

`FIX-COMBATZONE-ALARM-BY-NATURE`, as far as it was testable: the convoy drives. The armour half
was **not** a valid check — see the withdrawal of item 17 below, which is the same mistake.

---

## 17. ~~A tag on one unit of a group~~ — withdrawn 2026-08-22, the criterion was wrong

[`FIX-COMBATZONE-TAGS-FIRST-UNIT-ONLY`](.backlog/archive/FIX-COMBATZONE-TAGS-FIRST-UNIT-ONLY.md), 6.15.14.
Closed on unit coverage instead. **Nothing to do in game.**

This check told the tester to activate the zone and watch two M-1 Abrams: *"they stay put"* meant the tag
had been read, *"they drive off"* meant it had not. David ran it and reported the tanks moving — which
turns out to be what happens either way.

`#alarm=2` reduces to `setOption(AI.Option.Ground.id.ALARM_STATE, 2)` in `veaf.readyForCombat`
(`veaf.lua:2117`), reached from `veafCombatZone.lua:1505`. Nothing on that path immobilises a group. A
mobile group with a route drives it under RED exactly as under AUTO, so the two states this check meant to
tell apart are **visually identical for this group**. The observation could not have failed, and could not
have succeeded either.

What the game would have added is only "DCS honours the option", which is not our code. The part that *is*
ours — reading a tag off any unit of the group rather than the first one met — is covered by enumerated
tests over the whole tag family with the tag on the **second** unit
(`test/lua/test_veafCombatZone.lua:1674`, `:1872`).

Also recorded because it cost real time: the zone shows as **"Convoy Test Zone"** in the radio menu, its
`friendly_name`. `SmokeZone` is the trigger-zone name and appears nowhere a player looks.

The lesson worth keeping is not about alarm states. An in-game check is only worth a session if it can
**come out both ways**; this one was written from an assumption about DCS behaviour that was never tested,
and the assumption was wrong. Two waypoints were even added to the group on 2026-08-21 to make the check
possible — and that hand-copied waypoint is what later broke the mission for the DCS editor
([`FIX-VALIDATE-CONTRADICTORY-WAYPOINT-LOCKS`](.backlog/archive/FIX-VALIDATE-CONTRADICTORY-WAYPOINT-LOCKS.md)).
The whole cost came from a check that could never conclude.

## ✅ 18. The dispersion — verified in game 2026-08-22

`FIX-COMBATZONE-DEAD-SPAWN-RADIUS-DEFAULT`: *« tout est comme prévu »*.

---

## ✅ 19. A convoy walking an itinerary — verified in game 2026-08-22

`FEAT-CONVOY-WAYPOINTS`: the commands work. The ergonomic reservation David raised at the same
time — one command per submenu — was fixed separately in #791.

---

## ✅ 20. The two CSAR-over-water checks — run 2026-08-23

`FEAT-SMOKE-CSAR-WATER`. Worth recording what it actually cost: **five successive defects in the
harness**, each of which read as a product regression and none of which was one — no bridge
injected, bridge and CSAR on different branches, `CSAR: false`, the check calling a function the
replacement had superseded, and an "open sea" defined at 150 m against a 500 m search radius. The
checks pass, and #790 is what made them able to fail.

---

## 3. Confirm a rebuilt checklist picture is not served stale — **prepared 2026-08-24**

[`FEAT-ASSIST-FOLLOWUP` 01](.backlog/FEAT-ASSIST-FOLLOWUP/PRD.md) shipped the fix: a checklist image's
file name now carries 8 hex of its own content hash, so DCS cannot serve a cached bitmap under a name
it already knows. **No unit test can see DCS's resource cache**, hence this flight.

Four missions are built and waiting, with the full procedure, in
`D:\dev\_VEAF\tmp\dcs-session-2026-08-24\` (`LIRE-MOI.md` + `missions-a-charger\`). F-16C at
Kobuleti parking, cold; **F10 → Assistance → Démarrage à froid** (the missions build `language: fr`),
and the picture appears at state 0 on its own. The marker sits on the highlighted first line:
`AVANT -- cache probe build A` / `APRES -- cache probe build B`.

**Three loads, no DCS restart between them** — a restart clears the very cache under test:

| # | Mission | Must read | What it says |
|---|---|---|---|
| 1 | `2-item3-controle-A-AVANT` | AVANT | the picture enters DCS's cache |
| 2 | `3-item3-controle-B-APRES` | **AVANT** (stale) | DCS still caches by file name → the check means something |
| 3 | `4-item3-corrige-B-APRES` | APRES | the fix works |

**Why a control pair at all**, and the reason this is three loads rather than one: missions 1 and 2 are
built normally and then rewritten back to the **pre-fix** naming (`assist-f16c-cold-start-0.png`, no
digest) in both the archive and `mapResource` — two different pictures under one name, the artefact the
bug was made of. Without them, mission 3 showing the right text would be equally consistent with "the
fix works" and with "DCS stopped caching between 2.9 builds", and we would not know which. If step 2
reads APRES, the check is void and step 3 proves nothing.

Measured on the built files: the fixed pair changes **7 file names out of 7** with the label while
keeping identical resource keys (so a label edit does not move the mission's Lua, which was the design
constraint); the control pair shares **7 out of 7**.

## 4. Confirm the staggered script loading — **prepared 2026-08-24, and half of it is already answered**

[`FEAT-CUSTOM-SCRIPT-LOAD-DELAY`](.backlog/archive/FEAT-CUSTOM-SCRIPT-LOAD-DELAY.md) is ✅ and verified
against the real Foothold Caucasus 4.4.1 `.miz`, but never watched in game.

**The staging itself no longer needs DCS.** Foothold Caucasus 4.4.1 was adopted fresh today and the
built `.miz` was read back: `Mission scripts loading - static` carries 8 files at t=0,
`- delayed 3s` carries 5, `- delayed 12s` carries AIEN alone — exactly the upstream table. The mission
runs in **static** mode (both selector triggers `return false`), so those are the triggers that execute,
and the generated `veafDynamicConfig.lua` schedules the same delays, so the documented claim that both
modes stage alike holds. Nothing left to look at there.

**What the game still has to say is the PRD's own open question:** does the delay change anything? The
lot settled it by reading code — AIEN inventories ground groups once, at load, and Foothold creates part
of its groups from t+2 s — but never measured it.

AIEN's log cannot answer: its line that would count each inventoried group is **commented out** upstream
(only MLRS-with-guidance and unidentified-class groups log), and it writes no total. So
`1-item4-foothold-echelonnement.miz` (same folder as item 3) carries an instrument in
`mission-script.lua` that counts ground groups at t=0, +3 s, +12 s and +30 s.

Load it, take any slot, let it run 40 s, quit, and grep `dcs.log` for `VEAF-PROBE` (five lines) and
`STATIC Mission scripts loading` (three, for their timestamps).

- count at +12 s **equal** to t=0 → the upstream staging is caution, and the lot is a fidelity nicety;
- count at +12 s **higher** → AIEN at t=0 was demonstrably shown fewer groups, and the lot delivered a
  correctness fix as it claimed.

Either way it is a result, which is why it is worth the load.

## 5. Fly the F-14B(U) startup checklist

[`FEAT-ASSIST-AUTHORING` 06](.backlog/FEAT-ASSIST-AUTHORING/tickets/06-f14b-manual.md) — written,
resolved, and its four automatic steps already verified in game on 2026-08-03. All that is left is
your verdict on whether the procedure matches what you actually do.

## ✅ 6. The smoke harness's remaining slice — closed 2026-08-15

[`FEAT-DCS-SMOKE-HARNESS`](.backlog/archive/FEAT-DCS-SMOKE-HARNESS.md) — locate, launch, load, quit.
The runner shipped; the unattended single-player load was **dropped rather than built** — DCS does
not document it, David's call. Nothing left here.

This is the lever that pays: run once on 2026-08-06 it closed `FEAT-COMBATZONE-MENU-COALITION` (open
since July) and turned `Disposition` from assumed into existing.

## ✅ 7. Test a token on the fiddle-server port — validated in game 2026-08-15

[`FIX-SECREV2-EXPIRED-DEFERRALS` 02](.backlog/archive/FIX-SECREV2-EXPIRED-DEFERRALS.md) — **VMR-013**, and
it is a live security hole rather than a nicety: the port executes arbitrary Lua from unauthenticated
HTTP, and with `cors='*'` plus a GET channel, any web page visited while the hook is installed gets
code execution.

It was deferred for want of a DCS to test a token on, over the transport the smoke harness speaks
through — and the harness has since run in game, so the dependency is live.

## 8. Two lower-priority pilot items

- [`FEAT-ASSIST-FOLLOWUP` 02](.backlog/FEAT-ASSIST-FOLLOWUP/PRD.md) — whether an
  `a_cockpit_highlight` leaks into another cockpit. Needs **a second pilot**; the per-session id
  exists for it and has never been exercised.
- [`FEAT-ASSIST-FOLLOWUP` 03](.backlog/FEAT-ASSIST-FOLLOWUP/PRD.md) — an F-16C pilot's review of the
  six shipped steps. The engine was flown and works; the *procedure* was never checked by a pilot.

---

## ✅ 23. CSAR sans MiST — vérifié en jeu le 2026-08-31, et il a trouvé deux défauts

Les quatre étapes passées : pilote abattu créé (`Wounded Pilot #200084`, identifiant de
l'allocateur VEAF), message radio `requests SAR at bullseye 333 for 62, beacon at 300.00 KHz`,
direction « 2 heures » recoupée par un calcul indépendant, et ramassage effectif. `mist` était
`nil` du début à la fin.

Deux défauts trouvés au passage, qu'aucun des 3950 tests ne voyait : l'assertion de dépendance
s'exécutait au chargement, là où `veaf` ne peut pas encore exister ; et un groupe créé en vol
n'avait pas de pays, ce qui cassait **tout** téléport de groupe dynamique. Détail complet dans
`.backlog/archive/REFACTOR-CSAR-WITHOUT-MIST.md`.

## ✅ 24. Skynet sans MiST — vérifié en jeu le 2026-08-31, sans un seul décollage

Piloté par le hook fiddle plutôt que volé, David n'ayant pas de matériel sous la main — et c'est
mieux tombé ainsi : les deux morceaux risqués sont du comportement dans le temps, qui se mesure
mieux qu'il ne se regarde.

Ordonnanceur exact (13 exécutions en 26 s à 2 s d'intervalle), annulation propre, défense HARM qui
éteint **et rallume** à l'échéance, 13 sites SAM et 8 radars EW recensés par préfixe, site créé en
vol vu immédiatement. Le piège MiST a mordu 31 fois, **31 fois depuis `dcs-bridge.lua`** (l'outil
d'observation lui-même) et **zéro depuis Skynet**.

Détail complet, y compris mes deux fausses alertes de méthode, dans
`.backlog/archive/REFACTOR-SKYNET-WITHOUT-MIST.md`.


---

## 25. The FARP escort on clear ground must not move — unblocks `FIX-PLACEMENT-IGNORES-SCENERY` 04

Opened by [`FIX-PLACEMENT-MOVES-ON-CLEAR-GROUND`](.backlog/archive/FIX-PLACEMENT-MOVES-ON-CLEAR-GROUND.md),
whose code fix and tests landed 2026-09-01. Item 21's own non-regression case failed on 2026-08-28: a
`-farp` on open ground, nothing within a kilometre, logged `FARP escort: bearing 0 requested, 25 used at
1.054x distance`. Tier 1 of `findClearBearing` selected out of `Disposition`'s cloud before testing the
requested bearing, and the wanted spot is never one of the cloud's candidates.

Three markers, on the session mission rebuilt with `--dev-mode` against the fix. Grep `dcs.log` for
`FARP escort:` and `findClearBearing:`.

| Marker | Case | Expected |
|---|---|---|
| open ground, nothing within a kilometre | the non-regression | bearings **equal**, `1x`, plus `bearing N is inside a scenery-clear area, keeping it` |
| in or beside a wood | the reason tier 1 exists | bearings **differ**, escort visibly out of the trees |
| beside a static FARP | the reason the occupancy probe still decides | bearings differ or scale above 1, escort off the apron |

**A run where nothing moves in any of the three is a failure, not a pass** — it would mean the fix
turned tier 1 off. The last two rows are the half that makes this a real check.

`no usable point in Disposition's cloud, walking the bearings instead` now logs at **info**, so the
old instruction to set `veafGrass.LogLevel = "debug"` for this no longer applies.

Full protocol: [ticket 02](.backlog/archive/FIX-PLACEMENT-MOVES-ON-CLEAR-GROUND.md).

---

## Zone de combat : un groupe très étalé garde-t-il sa forme ?

Ouvert par `FIX-TRIPACK-FIELD-REPORTS` (ticket 04), correctif du 2026-09-05.

Ce qui est établi sans DCS : le décalage qui translate tout le groupe d'une zone était lu à **deux
sources différentes** — le spawner le mesure contre `units[1]` de l'enregistrement de mission (l'unité
que l'éditeur a mise en premier), la zone ancrait l'élément sur `Group:getUnit(1)` (la première unité
**vivante**, dont l'indice glisse quand DCS compacte sa liste). Dès qu'elles divergent, le décalage
devient l'écart entre deux unités différentes et tout le groupe se déplace d'autant. Mesuré dans le
harnais sur les vraies coordonnées de `CMBT_ABU_MUSA_AIRPORT - AAA` (cinq ZU-23 étalées sur 4 330 m) :
**1 975,9 m** si la première ZU-23 est perdue avant la construction de la zone, **3 340,4 m** si la
liste vivante n'est pas dans l'ordre de l'éditeur. Après correctif, ≤ 50 m dans les deux cas.

Ce qu'ils ne peuvent pas dire : **lequel des deux scénarios s'est produit chez Tripack**, ni même si
l'un des deux s'est produit. Au démarrage de la mission les cinq ZU-23 sont vivantes, et les deux
« unité 1 » devraient donc désigner le même objet. Le correctif supprime toute la famille, il ne
referme pas un cas observé.

**À faire** : lancer `Snowfox_20260903.miz` avec le niveau de log **`trace`** sur la zone de combat
(`logLevel: trace` sous `COMBATZONE` dans `mission.yaml`), activer `CMBT_ABU_MUSA_AIRPORT`, et
relever dans `dcs.log` les deux lignes que la zone trace — `spawnElement` : `position=[...]` (la
position déclarée) puis `found=[...]` (le point retenu).

> **Corrigé le 2026-09-07.** Cette consigne demandait `debug` et **trois** nombres. Elle était
> inexécutable : les deux positions sont tracées en `trace`, pas en `debug`, et le troisième nombre —
> le décalage calculé par `_drawOrigin` — n'est journalisé à aucun niveau. Elle aurait consommé une
> session DCS pour rien. Trouvé par la relecture post-merge de la PR #921.

Comparer `position` aux coordonnées éditeur de `AAA-1` — attention à la convention : la trace runtime
écrit l'est en `z`, là où le fichier de mission l'écrit en `y`. Donc `position.x` se compare à
`x = -30382,9` et `position.z` à `y = -122247,2`.

- **Attendu après correctif** : `position` tombe sur `AAA-1` à quelques mètres près, le décalage est
  inférieur à 50 m, et les cinq ZU-23 sont à terre sur la carte F10.
- **Ce qui rouvrirait le sujet** : `position` tombe sur une **autre** ZU-23 (donc l'ancrage par nom
  n'a pas suffi), ou les cinq sont bien à leur place et deux restent quand même dans l'eau — ça
  voudrait dire que le déplacement n'était pas la cause du rapport de Tripack et qu'il faut chercher
  ailleurs. Candidat restant, non traité ici : la validation de terrain
  (`veaf.findSpawnPoint` dans `spawnElement`) ne teste que le point d'ancrage, jamais les quatre
  autres unités du groupe — une unité déjà au bord de l'eau dans l'éditeur peut donc passer dedans
  sans que rien ne le remarque.

**Première piste préparée le 2026-10-03 au soir** (M4 de `D:\dev\_VEAF\tmp\dcs-session-2026-10-03c\`).
`Snowfox_20260903.miz` **n'est pas sur DAVID-BUREAU** (cherché sur `D:\` et le profil) : la zone a été
reconstruite dans une mission Persian Gulf vierge à partir des chiffres de ce ticket — même centre,
même rayon, pas de `#spawnradius`, les cinq ZU-23 aux coordonnées éditeur exactes, rien d'autre sur la
carte. Les sondes `c_t04_*.lua` enveloppent `coalition.addGroup` et donnent, unité par unité et sur
cinq cycles d'activation, trois écarts : **remise à DCS − éditeur** (une translation commune > 50 m =
l'ancrage), **position réelle − remise** (> 5 m = DCS déplace l'unité après le spawn), et la **nature
du sol** sous la position éditeur. Tout propre sur les cinq cycles ne clôt rien : cela dit seulement
que les données éditeur ne suffisent pas à reproduire, et qu'il faut le `.miz` de Tripack.

**Mesuré le soir même : non reproduit.** Sur les cinq cycles, les cinq ZU-23 reçoivent à chaque fois
un même vecteur de 4 à 43 m (la dispersion de 50 m), DCS ne les déplace pas après le spawn, et toutes
les positions — éditeur comprise — sont sur `LAND`. Il reste à rejouer la mesure sur `Snowfox_20260903.miz`
quand il sera disponible ; la question n'est pas reposée d'ici là.

---
