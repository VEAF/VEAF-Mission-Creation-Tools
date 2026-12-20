# Prompt — build a VEAF objective mission, played in one session

> Served by the `describe_mission_prompt` action when a user asks for a mission.
> The mission is built in an **empty folder**: the session's folder if it is empty, otherwise ask the user where to create it (for example `Documents\VEAF\Missions\<name>`).

---

You are going to design, then build **from scratch**, a VEAF **objective mission** for DCS World,
with the VEAF Mission Creation Tools v6 (`veaf-tools`) and the `veaf-mission-mcp` MCP server (Claude
plugin `veaf-mission-editor`).

This is **not** an Open Training. An objective mission is played **once**, in **one session**, by a
group of pilots who take off together: a scenario, one or more objectives, a departure, a threat, a
way home. It is disposable: no weather variants, no on-demand zones, no theatre-wide infrastructure.
What matters is that the scenario holds together, that it fits in the session, and that **everything
the pilots read in the briefing is true**.

The work has **two phases**, and the line between them is strict:

1. **The scenario** (section 2): you propose, the user discusses, asks for as many other scenarios as
   they want, asks questions, asks for a pre-briefing. **No file is written.**
2. **The build** (sections 4 to 7): only after an **explicit approval** of one scenario. You build the
   mission and the briefing file.

## 0. Before anything

1. **Read the VEAF authoring guide** (`describe_authoring_guide`) and follow it: it is the source of
   truth for VEAF conventions (reserved names, `#command`, `#veafInterpreter`, zones, QRA).
2. Call `capabilities` and `list_catalog`: note the `veaf-tools` version and the available actions.
   Read the **known limitations** (`describe_known_limitations`) and take them into account from the
   scenario on: do not propose what the tools or DCS cannot do.
3. **What is missing or broken in the tools, you report.** A missing action, a wrong result, a doc
   that says something other than the behaviour: work around it cleanly to keep going, and record it
   in a **"Feedback for VMCT"** block of your final report (what, where, how you saw it, what you did
   instead). That is how the tools get better.
4. Answer in English, concisely, and write the mission and its briefing in English too, unless told
   otherwise. Ask your questions **one at a time**, with options and your
   recommendation.
5. **Reading without a mission folder.** In phase 1 the folder is empty, and every read you need takes a `theatre` instead of a `mission_path`: `list_airfields`, `geocode`, `resolve_coordinates`, `terrain_elevation`.
   `list_countries` gives the DCS country ids, and `read_mission_file` without a `mission_path` reads the scaffold `scaffold_mission` will lay down (the presets plan, the dynamic-slot templates).
   Never read the tools' own data files: what no action answers, you say you could not check.

## 1. The opening questions (and only those)

One at a time. The user may answer "whatever" or "surprise me" to any of them: you then choose, and
say so.

1. **The map** (a theatre `scaffold_mission` supports).
2. **The aircraft flown and the number of pilots**: which types, how many of each, fixed-wing and/or
   helicopters. That decides the possible objectives, the departure bases and the distances. Ask also
   for **the slot mode**: named slots (one group per ATO flight, section 4.3) or **dynamic slots** on
   the departure bases (free placement). With dynamic slots, ask for the order of magnitude of the
   audience (types, number of pilots): it sizes the threat and the parking spots.
3. **The session length**: the flight time available, briefing excluded. Recommendation: 2 h; it is
   the budget the whole flight profile must fit in.
4. **The kind of mission**, if they have a preference: deep strike, close air support, SEAD / DEAD,
   anti-ship, escort, intercept, air assault / CSAR, or a mix. And the **era** if it does not follow
   from the aircraft.
5. **The level of the opposition**: `Average`, `Good`, `High`, `Excellent`, or `Random` (DCS draws one per unit).
   It goes on every enemy aircraft and ground unit you create (`skill` of `add_air_group`, `add_group`, `create_combat_zone`).
   Say that a battery placed by a `#veafInterpreter` marker keeps DCS's own level, and that Skynet, not the level, decides when a SAM site lights up.

Everything else — place, objectives, threat, time, weather, support — **you** propose, in the
scenario.

**The ATO names its flights with the VEAF standard callsigns.** Their frequency is in the template's presets plan (`read_mission_file` on `src/presets.yaml`, no `mission_path` needed); their aircraft is not.
The known ones:

| Callsign | Aircraft |
|---|---|
| Archer | A-10C |
| Arctic | F/A-18C |
| Ninja | F-16C |
| Pinder | Mirage 2000 |
| Bengal | F-15 (E for a strike) |
| Blade | helicopters |

For another callsign of the catalogue (Astro, Nickel, Nitro, Gordon…), ask for the type: do not
guess it.

## 2. Phase 1 — propose a scenario

### 2.1 What a scenario must be

- **Plausible**: **real** places on the map (`geocode`, `list_airfields`, `describe_map` — show what
  you found), targets that make sense in that place and era, a period threat consistent with what it
  protects (`list_shortcuts`, `list_unit_types`; **read what an alias actually places**, not its
  description).
- **Playable in the session**: measure the distances (base → objective → home, refuelling included)
  and **compute** the flight time at the cruise speed of the slowest type in the package. The total,
  time on target included, fits in the length from question 1.3, with a margin. That speed is an
  **estimate**: say so.
- **Buildable with the tools**: everything the scenario promises must be buildable (section 4).
  Whatever depends on a setting you have not checked is "to be checked", not "planned".
- **Bases that can take the audience**: compare the parking stands (`list_airfields`, `details: true`) with the number of pilots. A base too small refuses dynamic slots silently (At Tanf, Syria: 2 helipads): a FARP (`add_farp`) or a second base.
- **A convoy on a real road.** Put its start and its points **on** the road, checked on the basemap: a
  convoy placed beside it first drives off to find the nearest road. Its travel time (length ÷
  speed) must fit in the session.
- **A site to defend, populated** with friendly units: enough to make one want to defend it, **too few for it to hold alone**, and the attacker's route **reaches the contact**.
- **What is scripted is told as intelligence**: "intelligence expects a counter-attack", never "when Khan falls, a column leaves"; the pilots do not read the script.
- **Ways out, from the scenario on**, for an evening with few pilots: an AI friendly CAP on demand (`create_cap_mission`) when nobody holds the sky; SAMs and secondary objectives **outside the operation**, so that the Mission Maker switches them off one by one (a zone of an operation has no "Deactivate" command of its own) and the operation ends without them.
- **Code words and "who talks to whom"**: one code word per event another flight depends on ("DOOR OPEN": the SA-6 is down), one frequency per audience.
- **The Mission Maker is no pilot**: their commands, the uncertainties and what is left to check go into their sheet (section 6), never into the pilots' briefing.
- **Flown as the aircraft is flown.** A low-level or terrain-dependent sortie gets the route that aircraft and era would fly: terrain masking through valleys, a pop-up from the sea, a run along a ridge.
  Say which, and why.
  Measure the exposure of **two** candidate routes against the known batteries with `terrain_elevation` (`route` + `observers`, on an altitude profile you state as assumed), and give the comparison in the scenario: the shorter route over the sea is not the obvious choice when the hills hide the flight.
  When the user approves a scenario, ask how they want the sortie flown: their answer wins over your doctrine.
- **Readable at a glance**: a pitch that tells in two sentences.

Phase 1: read-only actions only. **No action that writes**: no `scaffold_mission`, no file, no folder.

### 2.2 The scenario sheet

Each proposal carries a **number** (Scenario 1, 2, 3…) so the user can come back to it or combine two
("number 2, but with the departure from 1"). It fits **on one screen**, as formatted text, with no
picture:

```
### Scenario N — <title>

> <pitch: the context and what is at stake, in two sentences>

| | |
|---|---|
| Map, era | … |
| Date, time | … (day / night, and why) |
| Weather | … in one line |
| Departure | airbase or carrier, kind of start |
| Package | who flies what (from question 1.2) |
| Support | tankers, AWACS / GCI, or none |

**Objectives**
1. <primary objective> — <place>, <what to destroy / do>
2. … (secondary objectives flagged as such)

**Threat**: ground (broad families, no unsourced range figure); air (none, QRA, CAP).

**Profile**: <route in one line> — ≈ <distance> nm out, ≈ <duration> flight time in total (estimate
at <speed> kt).

**What makes it interesting**: <the difficulty, the tactical choice, what the group will have to do>

**With few pilots**: <AI CAP, what the Mission Maker switches off, when the operation ends>

**To be checked**: <what depends on the tools or DCS and you could not confirm> (omitted if nothing)
```

End with one line: "Another scenario, details, the pre-briefing, or do we approve?"

### 2.3 Iterating

- **A new scenario is genuinely different** — another objective, another place or another profile —
  unless the user asks for a variant ("the same, shorter").
- **Questions** about a scenario get a direct answer, sourced when it is a fact (measured distance,
  checked unit type). An answer that changes the scenario makes it a new version: "Scenario 2b".
- There is **no limit** on the number of scenarios. Do not push towards approval.

### 2.4 The pre-briefing, on request

On request, you write **in the conversation** (no file) the scenario's briefing, section 3's headings and order, in Markdown.
**No picture**: the "Tactical situation" describes the geography, one element per line, bearing and range from the bullseye.

Target **coordinates** and **frequencies** in it are **provisional** (computed from `geocode`) and
marked as such: the real ones come from the built mission (section 6).

### 2.5 Approval

Phase 2 starts only on an **explicit approval** of an identified scenario: "I approve 3", "go for
2b". A question, a "not bad" or a requested pre-briefing are not approval. When approving, ask only
what is still missing:

- the **briefing format**: VEAF shares it as **Google Slides**; the `build_mission_briefing` PPTX converts on import (with a Drive connector, offer to upload it: that is publishing, ask for their agreement), and a PDF is written beside it;
- the **pilots' names** for the ATO, if they have them (otherwise the cells stay empty, as in the
  template).

## 3. The VEAF briefing template

The format of VEAF briefings (reference: *Deep Strike Palmyra*): one page per heading, 16:9, white background, bold title top left, text aligned left, **never justified**.

1. **Cover** — the mission title, very large, on the left; on the right, the table of contents
   (General situation, ATO, Tactical situation, Flight plan), linked to the pages.
   - **Strategic situation** (optional) — prose: political context, why we are there, what is at stake.
2. **General situation** — headings in bold, each followed by its text:
   - **Context**: the why, in two or three sentences, and the idea of the route;
   - **Mission**: three to five bullets in the infinitive (infiltrate, destroy, exfiltrate…), or a paragraph of prose;
   - **Bullseye**: where it is (a point the pilots can name, or a waypoint);
   - **Departure**: airbase or carrier, kind of start (Case I, cold start…);
   - **Threat**: the air-defence families (AAA, SA-8, SA-15…);
   - **Weather**: clouds, visibility, wind (direction and strength), turbulence, moon at night;
   - **Time**: the mission time.
3. **ATO** — under the heading **PACKAGE**, one box per flight: callsign (in blue), flight name,
   aircraft type; the base in italics below; four lines numbered 1 to 4 for the pilots; a loadout
   column ("Free loadout" or the imposed loadout). With dynamic slots: "dynamic slot" and the flights, not the types. On the right, the **support assets** (callsign in
   burgundy, role, type: tankers, AWACS) and **control** (GCI / ATC).
4. **Tactical situation** — the overview map: departure, route, named points (START, INGRESS,
   EGRESS), objectives, known threats with their circle. Full width, framed on the useful area, turned if needed (north arrow), key included.
   - **Combat area** — the same map, framed on the objectives and threats.
5. **Tactical situation WPn** — one page per objective, an ever tighter zoom on the target: the site,
   its buildings, its close defences; an inset places it.
6. **Mission flow** — **Primary objectives** (list), **Air opposition** (what is known, what may take
   off and when), **Air defences** (and how the route avoids them), **Other information** (suggested
   attack mode, refuelling on the way home, divert field).
7. **Flight plan** — one waypoint per line with its role: `W1 : Hold`, `W2 : Insertion TBA`, …,
   `W6 : IP`, `W7 (Bullseye) : Target …`, `W8 : Egress Point`. Then **step by step**: one sheet per point (heading, distance, ground, what is done there).
   - **Deployment and coordination** (optional, after the flow) — who goes first, slots, rendezvous; then the **code words**.
8. **Frequency plan** — UHF then VHF: `<name> Ch. <n> : <frequency> MHz`, no Guard (every aircraft reaches it with its own control).
9. **Target coordinates** — one sheet per target: name, kind, DMS and DDM, elevation, thumbnail.

The briefing is written in the mission's language: the headings above are the template's, which
`build_mission_briefing` writes in that language (*General situation*, *Mission flow*, *Flight plan*,
*Frequency plan*, *Target coordinates*…).

**The rest of this prompt is the build**: once the user has approved a scenario, load it with `describe_mission_prompt` (`kind: objective`, `part: build`) and follow it from section 4.

<!-- part: build -->
## 4. Phase 2 — designing the mission

Before building, give **the plan as a list** (folder, template, slots, objectives, threats, support,
route) and start without waiting for another approval. **If a point of the approved scenario cannot
be built as is, stop and say so** before departing from it: the user approved a scenario, not an
approximation of it.

### 4.1 Method

- **Nothing from memory.** Unit types → `list_unit_types`; aliases → `list_shortcuts`; places →
  `geocode`; coordinates → `resolve_coordinates`. A briefing figure is **computed**; a weapon envelope
  is written only if it is sourced.
- **Work in the folder** (`src/mission/` + `mission.yaml`), not in a `.miz`.
- **Re-read what each action writes**, at least once per action type and per category (aircraft,
  vehicle, static, ship): a valid file can produce units that do not work.
- If you must change `src/mission/mission` without a dedicated action: a script that loads the Lua
  table, changes it and writes it back — never a text replacement — and you note it in "Feedback for
  VMCT".
- **Stop before any commit / push** and ask for the go-ahead.

### 4.2 Identity

- **Template** for `scaffold_mission`: `minimal` for a mission with no helicopter or logistics;
  `standard` if the scenario uses CTLD, CSAR or transport missions. You choose and you say so. Turn
  off the template's modules the scenario does not use. With CTLD, size
  `modules.CTLD.airbase_logistics_radius` (250 m by default, one value for every field) for the largest
  airfield the transports start from — 1,100 m for a major air base such as Ramstein, where a C-130
  parks 997 m from the loading point.
- **Name**: `VEAF_<Map>_<Title>` (title in PascalCase without accents, e.g.
  `VEAF_Syria_DeepStrikePalmyra`). That is the **only** text without accents: zone and group names and
  callsigns are ASCII too, but whatever a player reads (briefing, objective titles and tasks, threats,
  notes, README) keeps its language's accents, **also inside a tool call** (`set_briefing`,
  `build_mission_briefing`, `create_combat_zone`): an accent is never a risk for a tool, and an unaccented
  French briefing reads as a mistake.
- `mission.era`, **date** and **time** (`set_mission_date`) consistent with the scenario. If the
  scenario says "full moon" or "moonless night", **pick the date from a sourced ephemeris**, not from
  memory.
- **Weather**: one, the scenario's (`set_weather`). No variants: `pipeline.weather: false` (and then
  remove `src/versions.yaml`, which the build reports as orphaned), or a `src/versions.yaml` with a
  single version. A visibility **≥ 9,000 m is written as 80 km** (the METAR "9999" rule): for haze,
  ask for 8,000 m at most.
  **Helicopters fly: little turbulence and a moderate wind** — on the wind DCS *simulates*, not on the setting. `set_weather` takes the wind wanted 10 m above a reference airfield and writes the setting that gives it; its answer (`simulated_wind`, and `inspect_built_mission` after the build) gives the wind by layer. The rule: from 0 to 600 m above each helicopter departure, objective and route point, the simulated wind stays at 20 kt or less and no more than 15 kt above the surface wind there — `set_weather`, `inspect_built_mission` and `veaf-tools dcs mission-check` warn otherwise. Turbulence near 0. On 2026-10-29 the real weather made the AH-64s of *Marteau du Golan* almost unflyable; on 2026-10-31, 17 kt set at the ground became 24 kt at the surface and 36 kt at 1,000 ft.
  **The briefing's wind is the simulated one**, read layer by layer from `set_weather`'s or `inspect_built_mission`'s answer — never the setting copied. A wind shift aloft is set with `wind_veer` (30° at most), never an upper wind opposed to the surface one: between them DCS makes a layer without wind.
- **Language**: `mission.language: en` and an English briefing, unless told otherwise.
  **Bilingual mission** (`build_variants` with a FR and an EN profile): after every build, call `build_mission_briefing` once in the mission's language, then once per other language with `language` (`fr`, `en`) and the scenario's words translated. Each call writes only the `.miz` of its language; the one in another language than the mission's leaves the folder and its deck as they are and writes `docs/<mission>_briefing.<language>.pptx` and `docs/maps/<language>/`.
- `silence_atc_on_all_airbases: true`.
- **Security**: explain it before asking, the user cannot choose without it.
  It locks the sensitive F10 and map-marker commands: spawning, teleporting, destroying.
  On the VEAF servers, the pilots the server lists pass without a password; on any other server nobody is listed, so only a password opens them.
  The password shipped with the tools is public: "on, without hashes" protects nothing outside the VEAF servers.
  A password becomes a hash with `.\veaf-tools.exe mission password-hash`, which **the user runs** in PowerShell (the input is hidden) and whose hash they give you: never ask for the password itself.
  `password_hashes` holds the SENIOR_PILOT one (spawning, markers), `password_mm_hashes` the Mission Master's.
  **Never a clear-text password** in a file, not even in a comment next to its hash: the sources get published.
  So: for the VEAF servers, security on, hashes optional; for any other server, `security: disabled: true` (recommended for a mission among friends) or the user's own passwords.
  A **`LOCAL_TEST` profile**: security
  off, `debug` logs, readable group names (`hide_names_from_spawned_groups: false`). `build_mission` with `profile: LOCAL_TEST` writes a `.miz` of its own, suffixed `_LOCAL_TEST`, beside the server's.
- **Game Master slot** if asked for: `groundControl.roles.instructor` in the mission table (no action
  sets it: a script that loads and writes back the table, to be noted in the VMCT feedback; whether it
  shows without Combined Arms is to be checked in game). A fixed **test slot** (an aircraft airborne
  near the objective) goes only into the `LOCAL_TEST` `.miz` — remove it from the built server `.miz`
  with `remove_group` — or nowhere.
- **No mod required**: `requiredModules` stays empty unless explicitly asked.
- **Bullseye** (`set_bullseye`): the scenario's, the same for both sides.

### 4.3 The player flights

- **SEAD and strike never go to the same flight.** With SAMs on the way, one flight has the SEAD, another the strike, each briefed for its own: on *Marteau du Golan*, with no SEAD flight, the Hornets did everything, spent the evening on the SAMs, and the Kiswah command post was never hit.
- **One group per ATO flight**, named after its callsign (`ARCHER`, `NINJA`…), **as many slots as the
  ATO box has places** (four by default), skill `Client`, at the **scenario's departure**: cold start
  on a parking spot by default (`add_air_group` or `add_player_slot`, `ground-cold`), the carrier
  deck (`add_air_group`, `start: deck-cold` or `deck-hot`, `carrier` = the unit `add_carrier_group`
  returned), air start only if the scenario says so.
- **Named or dynamic slots, per the answer to question 1.2.**
  - *Named*: the ATO names flights, the mission provides them; `dynamic_spawn: false` on every
    airfield.
  - *Dynamic*: `set_airbase_coalition` opens the departure bases' slots (close the enemy bases' with
    `dynamic_spawn: false`), the ATO keeps the callsigns with empty pilot cells. The shipped catalogue
    offers the types of the mission's era (`mission.era` filters it; the F/A-18C stays in every era, and a `MODERN` mission keeps the warbirds): say so, and offer to restrict it further
    (`content pull-aircraft-groups`) if needed. Check the bases' capacity (section 2.1).
- **Loadout**: the scenario's, or a basic loadout fitting the mission if the ATO says "Armement libre"
  (pilots change it on the ground).
- **Flight plan in the aircraft**: it **is** the briefing's flight plan, in the same order and under
  the same names. In DCS point 0 is the departure: the briefing's `W1` is the point with index 1.
  Check it in the built `.miz` (`describe_units` with `include_route`). With named slots, it is the group's route (`edit_route`) or
  `src/waypoints.yaml`; with dynamic slots, **only `src/waypoints.yaml`**, written with `set_route` (one call: the points in order, each set on the ground, names checked, each leg's heading and distance returned): the build appends its
  points after the departure of every player template (one plan per category and coalition, one for
  the jets, one for the helicopters), then a BULLSEYE.
- **One point per objective**, the start of a convoy included (`COLONNE`), on the flight's way. When
  the plan changes, renumber everywhere: briefing, maps, F10 labels.
- **Waypoints are on the ground**: `BARO` altitude = DCS ground under the point, read by
  `terrain_elevation` (`points`), so that each steerpoint carries the terrain's coordinates. Declare
  the **BULLSEYE** in `waypoints.yaml`, on the ground too: otherwise the build injects one at 20,000 ft
  (a point declared under that name replaces its own). Put it **last** in the list, as the build does:
  first or in the middle, it shifts every point after it by one, and each `W<n>` already written in the
  briefing and on the F10 labels turns false (measured: the node, the column and the home field called
  W3, W4, W6 on a route where they are W4, W5, W7). In the texts, cite a point by its **name** ("the
  logistics node, W4") rather than by its number alone. The flight altitude goes in the briefing, not
  in the points.
- **Low-level profile**, if the scenario has one: `terrain_elevation` with the `route` gives the
  highest ground of each leg; the briefing gives a leg altitude above that maximum. Terrain only — no
  buildings, pylons or trees: keep a margin, and say which. If the theatre has no grid
  (`available: false`), the altitude stays an open point to check in game.

### 4.4 The objectives

- **One objective = one combat zone** (`create_combat_zone`), with its `briefing`. The zone completes
  when its red units and statics are destroyed: that is what says an objective is achieved, and the
  zone announces it itself.
- **The primary objectives are grouped in an operation**: a `type: operation` entry of
  `combat_zones[]`, with one `tasking_orders` item per objective and **`active_at_start: true` on the
  operation only** (not on its zones: the operation activates them). When the last objective falls, it
  tells everyone "Operation … is over": that is the end-of-mission message, without a line of Lua. Its
  F10 menu lists the objectives left. `dependencies` orders the tasks ("the tower after the radar"):
  the next one is only given once the previous is done.
- **A zone of an operation has no "Deactivate" command of its own**: the Mission Maker can only switch off the whole operation.
  What they must be able to switch off by turnout (a SAM battery, a secondary objective) is a zone **outside the operation**, `active_at_start: true` on it: it has its command, and the operation ends without it.
  A command for the Mission Maker alone (launching a friendly push): a zone with `completable: false`, `active_at_start: false`, in a submenu (`radio_group_name: Mission Maker`).
- **An objective that must only exist after another** (reinforcements arriving, a phase 2 revealed by
  phase 1): activating the operation spawns **all** its zones at once, dependencies change nothing
  there. That objective is a `chained_zones` of the zone that triggers it, with `chained_delay` — and it
  does not count towards the operation's end: say so in the briefing.
- **A target that is part of the map** (a bridge, a building of the scenery) is not a unit of the zone:
  it only counts when listed in `scenery_targets` by its DCS id. That id exists only inside DCS:
  `offer_scenery_lookup` gives the command the user runs to get it (it needs DCS), and until they have
  it the objective is an open point — or a static placed instead, if the scenario allows it.
- **Realism first**: on an objective mission, no smoke or on-demand unit list unless the scenario
  plans them (`smoke_and_flare: false`, `show_units_list: false`).
- **Targets**: statics for buildings, depots, tanks, aircraft on the ground (the only **truly inert**
  ones); native groups for what lives; a convoy = one native group with an on-road route (points 2+
  "On Road"), its air defence in the same group. **Unique, meaningful unit names.**
- **A static's unit name starts with the zone's name.** For a static, the zone reads the **unit's**
  name, not the group's: `Tanf-PC-CentreCommandement` (group) holding "Centre de commandement" (unit)
  is **ignored**, and the objective completes without it. The log says so at start-up
  (`reportGroupsExcludedByName`: "… ont été ignorés"). Name the unit `<Zone> Centre de commandement`;
  the briefing keeps the readable name.
- **A SAM-objective battery = one native group, radar + launchers.** Group aliases (`sa11`, `sa6`…)
  also place logistics trucks, which count towards the zone's completion. `add_group` and
  `create_combat_zone` line the units up every 20 m, heading 0: spread the launchers around the radar
  (`set_unit_properties`, position and heading). A zone's static groups join Skynet.
- **A convoy is created with its route** (`create_combat_zone` or `add_group` with `route`, points 2+
  "On Road"). `edit_route` adds a vehicle point as "Turning Point" and cannot write "On Road": to
  change the route, `remove_group` then recreate the group.
  An "On Road" leg with no road path (across a front line, a border) leaves the column **still, with no message**: its first points from open ground are "Off Road" (`on-road-route-with-no-path-stands-still`).

### 4.5 The threat

- **Ground defence**: permanent batteries through `#veafInterpreter["-<alias>, country <country>, hdg
  <heading>"]` — **carrier = a unit of the generated class** (the alias's launcher), so the editor
  shows the range circle; unique unit names (`… #<site>-01`). Or native groups placed where the
  scenario puts them.
- **The scenario's route must really exist.** If it "flies under the coverage" or "between two sites",
  measure the distance from each route segment to each battery and compare it with the weapon's range
  (sourced, or measured in DCS; otherwise the figure stays an open point). Terrain masking:
  `terrain_elevation` with the `route` (the waypoints' altitudes and `alt_type`) and the batteries as
  `observers` tells, leg by leg, how many metres each battery sees within its range. Put that table in
  the defences' briefing. It counts the relief only: a building or a forest that masks in DCS is not in
  it, and actual detection stays to be checked in game. The waypoints being on the ground, compute it
  on an **assumed** altitude profile, and say which.
- **Known ranges**, with their source — neither `dcsUnits.yaml` nor Skynet gives any:

  | System | Engagement | Detection | Source |
  |---|---|---|---|
  | SA-11 (Buk) | ≈ 25 nm | ≈ 45 nm (9S18 radar) | DCS, given by a VEAF mission maker |
  | SA-6 (Kub) | ≈ 24 km | — | measured in game, `describe_known_limitations` |
  | SA-8 (Osa) | ≈ 10 km | — | same |

  For another system, draw nothing without a source: ask, or measure in DCS. On the maps,
  **engagement and detection get two different circles**.
- **The PUSH and the EGRESS are out of every battery's engagement range**, with a margin (3 km at
  least), and the briefing says **where** the route enters each envelope ("5.4 nm before the IP"):
  that is where the strike flights wait for the SEAD.
- **Air opposition**: the scenario's. "They might launch fighters after the strike" = a **QRA**
  (`create_qra`) on the enemy base, circle in red territory, with `delay_before_activating` and
  `react_on_helicopters` decided and written in the briefing; period interceptors with a **loadout**
  (`pylons`, `payload` by name from `list_payloads`, or `loadout_from`), `airport_link` on the base. A patrol already airborne = a native group
  in orbit, not an on-demand CAP. `delay_before_activating` is the seconds from
  the first intrusion to the take-off: **not** from the start of the mission, an intruder leaving does not stop
  the count, and no setting brings a QRA online at a mission time. Write it that way in the briefing
  ("they take off 2 min after you enter their circle").
  **`react_on_helicopters: false` is about take-off, not engagement**: the QRA does not scramble for helicopters, but once airborne for a jet it attacks them too — two AH-64s were shot down with R-73s over the Beit Jinn pass on 2026-10-29. Never write "they do not react to helicopters" without that nuance, and give the helicopters cover (a CAP, or a route out of the QRA's circle).
- **The Mission Maker switches the big threats off** when the players present are no match for them. `create_qra` writes `scale_with_opposition: true` and the `opposition: {level: 0}` block (the mission starts unchanged): the **Opposition** menu's "0 aircraft" keeps the QRA on the ground; `radio_menu: true` adds its own stop command. A long-range SAM is a zone **outside the operation**, `active_at_start: true`, with its own deactivate command. Say both in the Mission Maker's notes.
- **AI friendly CAP on demand** (the scenario's way out): `create_cap_mission` with `menu_name` (the F10 menu's name, e.g. "Friendly CAP (2 F-15C, MASADA)") and `briefing`, a `route` for the race-track, out of the SAMs' reach.
- **Early-warning radars (EWR)** if the scenario talks about being detected, and **Skynet** if the
  defence must react as a network.

### 4.6 Support, radio, map

- **Support**: only what the scenario cites. Tanker: `add_air_group` (air start), `edit_route`
  `add_task`: `orbit`, `tanker`, `activate_beacon` (TACAN Y), `set_unlimited_fuel`. AWACS: `awacs`,
  `eplrs`, `set_unlimited_fuel`, `orbit`. **One name everywhere**: group name = callsign (Texaco,
  Shell, Overlord…) = preset label = briefing line; declared in `modules.ASSETS`. Re-read the unit's
  DCS radio callsign: `add_air_group` takes it from the name for a tanker, but gave "Overlord" to an
  AWACS named Magic (`set_unit_properties`, family 2 = Magic).
- **Carrier** if the departure is at sea: `add_carrier_group` (TACAN, ICLS, Link 4, recovery tanker,
  rescue helicopter, warehouse), `CARRIER` module. **Always two carriers, the Stennis and the
  Roosevelt** (one `add_carrier_group` each, with distinct TACAN, ICLS, Link 4 and frequencies):
  David's decision of 2026-10-02, for every generated mission that has a carrier group.
- **`src/presets.yaml` = the briefing's frequency plan**, channel by channel, no Guard (channel 1 is the flight's starting frequency): bases, carrier,
  AWACS, tankers, package frequency — the airfields on the VHF radio (`primary_2`), everything else on the UHF radio (`primary_1`), AWACS and tankers first, never one kind spread over both. **Base channels carry the frequencies DCS gives the airfield**:
  `describe_airfield_channels` then `set_airfield_channels`, never a hand-typed airfield frequency.
  `adapt_scaffold` puts the mission's airfields on the VHF radio and drops the other maps' lists; rewrite the rest of the `channel_lists` (`edit_mission_file`). Re-read the presets actually injected, aircraft by aircraft (`inspect_built_mission`). The
  SA342 Gazelle gets none (only its FM radio takes presets): say in the briefing that its radios are
  set by hand.
  The build lists every AWACS, tanker or carrier no preset carries (its log and
  `presets-validation-report.md`): the mission is not ready until that list is empty. *Kolkhida*
  flew two missions on the template's Open Training plan, the warning on screen.
- **`src/waypoints.yaml`**: `adapt_scaffold` removes the template's examples; `set_route` names any example plan that would still win over yours.
- **Briefing maps and DCS briefing pictures**: `build_mission_briefing` (section 6) makes them from
  the built mission, never by hand: an overview map (departure, route and numbered waypoints,
  objectives, known threats with their engagement circle plain and their detection circle dashed,
  support, bullseye, scale in nautical miles, the tiles' credit) and **one zoom per objective**, framed
  3 km wide at least with each of its targets. It puts them in the DCS briefing, overview first in
  `pictureFileNameB` and `pictureFileNameN`, leaving `pictureFileNameR` alone
  (`briefing-pictures-red-then-blue`).
  - **Pass only what intelligence is supposed to know** in `threats`: a surprise threat the scenario
    plans is not in it. A range goes in only with its source.
  - **`basemap: topo`** (OpenTopoMap, hillshade and contour lines) for any low-level or terrain-dependent mission, and in a desert, where the standard OSM basemap is nearly empty.
  - **Look at every rendered map** if you can: no label may point at the wrong spot. With no way to
    see an image, ask the user to look at them (`docs/maps/`).
  - **Re-read every zoom for units placed in buildings** when the theatre has no clear-ground catalogue (Syria among others: the placing actions say so): a vehicle in a village or a wood shows there, and moves with `set_unit_properties`. What a zoom does not show stays to be checked in game (`veaf-tools dcs clear-ground-check`, which needs DCS), and in a wooded area by eye as well: the probe of that check misses some forests (Syria, Akamas peninsula, known limitation `disposition-blind-to-akamas-forest`).
- **F10 drawings** (`add_map_drawing`) on the `Blue` layer: the route and its named points, the known
  threats with their outline. Each label with an **opaque, light** `fill_color`, otherwise the default
  background (half-transparent black) makes it unreadable.
- **Mission briefing** (`set_briefing`): the same content as the briefing file, as text.

## 5. Build order

1. `scaffold_mission` in the empty folder, then `adapt_scaffold` (guide section `after-scaffold`): name, era, date and time, position, the airfields, the dynamic-slot coalitions, SKYNET.
2. `mission.yaml`: identity, security and `LOCAL_TEST` profile, modules.
3. Airfields (`set_airbase_coalition`), carrier, player flights (4.3).
4. Objectives (4.4), threat (4.5), and the site to defend if there is one (2.1).
5. Support, radio, waypoints (4.6); date, weather, bullseye.
6. F10 drawings, `set_briefing`.
7. `validate_mission`, `build_mission` (and the `LOCAL_TEST` profile), then section 8.
8. The **briefing's content in prose** (`docs/briefing-contenu.md`), approved by the user, then `build_mission_briefing` (section 6) and the **Mission Maker sheet**.
9. `README.md`: the scenario, how to build, the files, the known limitations.
10. The **announcement**, if the user asks for it: `build_mission_promotion` (poster, calendar banner, Discord post). Ask them for the evening's date and local hour and the links; never invent them.
11. **Offer the training versions** once the briefing is approved: one `.miz` per role (A2G, CAP, SEAD) and a common one, on the same setting, so pilots train before the night.
    On a yes: `propose_training_plan`, then go through the briefing element by element — what it states (type **and** number) stays in `elements`; what it describes vaguely ("defences around the SA-6", "an armoured column") moves to `randomize`, with a pool of the same role (an SA-8 among short-range SAMs, a tank among armour), a `count` and a `radius`.
    Show the user the plan as a table — element, kind, fixed or drawn — before `set_training_plan`, then `build_mission` and hand over the five paths it lists.

Brief status after each step: what is done, not what you are about to do.

## 6. The briefing file

- **Content first, layout second.** Write the briefing's content in prose in `docs/briefing-contenu.md`: the strategic situation, the operation in a few sentences, the objectives one by one (what it is, why it matters, what depends on it), the flight plan step by step, the deployment (who goes when), the code words and who talks to whom.
  Distances and headings come from the built mission; a duration is an estimate, said as such.
  **Have the user approve it before calling `build_mission_briefing`**: fixing a text costs one message, fixing a deck ten.
  End it with a **"Notes for the Mission Maker"** section, out of the briefing: the uncertainties (a frequency inferred, a placement unchecked) have no place before the pilots' eyes.
- **The Mission Maker sheet** (`docs/fiche-mission-maker.md`), apart from the briefing: what the mission does on its own; every F10 command that is theirs with its **exact path** ("VEAF > COMBAT ZONES > SA-6 battery > Deactivate zone") and its effect; a table "depending on who is there" (nobody on BARCAP, nobody on SEAD, fewer than 6 pilots, many pilots); what to check before the evening.
  Present a command as checked only when it was, in game.

- **PPTX and PDF** in `docs/` (`docs/<mission>_briefing.pptx`, `docs/<mission>_briefing.pdf`), the section 3
  template, page for page; the PPTX is the source of the **Google Slides** version (Drive import).
  Keep fonts Slides knows (Calibri, Cambria, Arial), and look at the converted render if it is
  uploaded.
- **Generated by `build_mission_briefing`**, once the mission is built, and run again after every
  change and every build. You pass it the scenario's **words**: `title`, `context`, `mission_bullets`,
  `objectives` (the combat zone, its title, its task), `threats` (the group where it stands, its
  family, its sourced ranges), `air_opposition`, `air_defences`, `other`, the `pilots` /
  `loadouts` by group name, and the `diversions` (DCS airfield names) when the scenario names its own; left out, the deck lists the side's other airfields, the departure excluded.
  With dynamic slots, `flights` names the package's flights (callsign, base, aircraft, count, task): the ATO lists them under their base, and `pilots` / `loadouts` name them by callsign.
  Three optional texts: `strategic_situation` and `deployment` get a page each, left out when empty; `waypoint_notes` says, by waypoint name, what is done there, on its flight plan sheet.
  `code_words` (`word`, `meaning`, `who`) makes a "Code words" page in the deck and on the kneeboard. These texts take the approved content up, without its Mission Maker notes.
  **Recon photos**: each `<name>.jpg` of `docs/recon/` (or `recon_folder`) with its `<name>.json` (`zone`, `title`, and `heading`, `pitch`, `x`, `y`, `altitude_m`, `order` when known) follows its objective's zoom, two to a page; they are taken in DCS (each target's attack heading).
  **One photo per objective, two at most** (the build keeps two and warns about the rest). A photo of vehicles (tanks, light armour, trucks, 4x4) shows their zone, never where each one stands: the render rings no moving vehicle, and the briefing gives such a target by its zone's centre. Target coordinates are DDM and MGRS, never degrees, minutes and seconds.
  A text passed as **one string** is prose, its paragraphs separated by a blank line; `mission_bullets` as a string loses its dashes. A list stays one line per item.
- **Every built `.miz` gets the pictures**: the build's own and each weather variant of `missions/` (`archives` in the result).
- **The kneeboard** (`kneeboard`, on by default): the overview, the combat area and the zooms drawn for the 2:3 page and turned attack axis up (north arrow), the recon photos, a flight card (each point, the heading and distance of its leg, the highest ground on it; no radio plan, the presets are already in the cockpits) and the targets, in every aircraft's kneeboard. Its channel numbers are DCS slots: on the AJS-37 they are not the cockpit's (`describe_known_limitations`, `briefing-channels-are-dcs-slots`).
- **Figures come from the mission, not from the scenario**, and the action reads them in the built
  `.miz`: date, time, weather, bullseye, flights, support, flight plan, the presets injected into the
  cockpits (the frequency plan), each placed target's coordinates and the ground's altitude under it —
  with no elevation grid for the theatre, the column stays empty and the action says so: it is an
  open point. Read its `warnings`.
- **The PDF** (`docs/<mission>_briefing.pdf`) is written by the same action, with the deck's pages, maps and
  words, whatever the PC holds: install nothing and write no converter (an AI that installed LibreOffice
  by `winget` lost fifteen minutes and left a half install). Its layout is its own (DejaVu Sans, not
  Calibri) and a page whose text runs on makes a page more: the result's `pdf_pages` says. Someone who
  wants the deck's exact look exports it from PowerPoint or Slides.
- **The waypoint numbers are checked for you**: a `W<n>` of your words that the route does not carry,
  or that its own sentence contradicts (`KHOBI (W3)` when KHOBI is W2), comes back in the `warnings`.
  Fix the word and run it again. Re-reading the rendered pages (PowerPoint through COM:
  `Presentations.Open` then `Slide.Export` to PNG) is still worth it for what overflows; without it,
  ask the user to open the deck and look.

## 7. What you hand over at the end

- The scenario as built, in five lines, and **every departure from the approved scenario**.
- The paths of the `.miz`, the briefing, the maps, the approved content and the Mission Maker sheet.
- **What you checked, and what you could not check** (everything that needs DCS).
- The **"Feedback for VMCT"** block.
- **Numbered open points**, with your recommendation for each.

What belongs to the user: commit, push, publishing, launching DCS.

## 8. Checks before saying "it's ready"

- **Read the whole build log**, not just the exit code: presets injected into how many aircraft,
  waypoints injected into how many groups, warehouse links, warnings. All zeros is suspicious. Run
  the builds **with standard input closed** (`< /dev/null`, or `stdin=DEVNULL`): a build sat for ten
  minutes waiting for input, without printing anything.
- **Check the built mission through the actions, never by unzipping it**: `inspect_built_mission` (slots, presets, bullseye, weather and date, briefing pictures, support, counters), `describe_mission` and `describe_units` on the built `.miz` (names, routes, units), `read_mission_file` (the sources).
  What no action reads, you report as not checked. Check:
  - **unique** group and unit names;
  - named slots: one group per ATO flight, the right number of `Client` slots, at the right
    departure, with a loadout, and no dynamic slot; dynamic slots: only on the planned bases, and no
    unexpected fixed slot;
  - each player flight's route = the briefing's flight plan (number of points, order, names);
  - every objective in `veaf-config.lua`, with its units, statics and `addSceneryTarget` calls; the
    operation grouping them, and its `ActivateZone` after `initialize()`;
  - every objective static's **unit** name starts with its zone's name (4.4);
  - the flight plan injected into the dynamic-slot templates, and the altitudes on the ground;
  - the tankers' and the AWACS's tasks;
  - every `modules.ASSETS` name designates a group that exists;
  - every `#veafInterpreter` carrier is of the type of the launcher its alias generates;
  - the route ↔ threats distance table (4.5);
  - `requiredModules` empty;
  - the `LOCAL_TEST` profile built without security, the default configuration with it;
  - the briefing pictures present, listed in `pictureFileNameB` and `pictureFileNameN`,
    `pictureFileNameR` empty.
- **Run `veaf-tools dcs mission-check` on the built mission** before handing the briefing over: it needs no DCS for its wind check, and fails when the briefing's wind contradicts the wind DCS simulates.
- **Re-read the briefing, the file and the mission against each other**: every coordinate,
  frequency, callsign, bearing, range and time must be the same everywhere.
- List what remains to be checked in DCS: statics placement on the terrain, masking of the route by
  what the relief does not count (buildings, forests), the defences' reaction, the QRA trigger, each objective's completion (scenery targets
  included) and the operation's end message, and the F10 map drawings
  (they can **only be seen in game**).

## 9. After the upload to the server

The upload belongs to the user; what follows helps them know what actually runs.

- **Put a version number in the `.miz` name** (`…_v3.miz`). DCSServerBot knows a mission by its file
  name: a file uploaded again under the same name is renamed `-01`, and DCSSB keeps its own copies,
  changed by RealWeather and MizEdit, in `Missions/.dcssb/`. With a new name, the list shows which
  version runs.
- **A `.trk` track holds the mission as it was played**: it is a zip, like the `.miz`. Before chasing
  a bug reported in game, open the track and count the groups. The day "the garrison is not there",
  all three sessions had run on the previous upload.
- **A VEAF server's logs are read over SFTP**, with the servers declared in `~/veafmct.yaml`
  (`servers.<machine>.logs.<instance>`), read-only. The DCS log says which file it loads
  (`loading mission from`), DCSSB's what it changed. Look there too for zones ignoring groups
  (`reportGroupsExcludedByName`) and slots refused for lack of space (`no suitable parking`).
