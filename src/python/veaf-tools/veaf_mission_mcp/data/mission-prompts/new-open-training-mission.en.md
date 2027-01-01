# Prompt — build a VEAF Open Training mission on a DCS map

> Served by the `describe_mission_prompt` action when a user asks for a mission.
> The mission is built in an **empty folder**: the session's folder if it is empty, otherwise ask the user where to create it (for example `Documents\VEAF\Missions\<name>`).

---

You are going to build **from scratch** a **VEAF Open Training** mission for DCS World, with the
VEAF Mission Creation Tools v6 (`veaf-tools`) and the `veaf-mission-mcp` MCP server (Claude plugin
`veaf-mission-editor`).

An Open Training runs on the VEAF servers, open to all: airbases where anyone takes an aircraft
(dynamic slots), support (tankers, AWACS), graded training ranges, real combat zones spread over the
theatre, CAPs and QRAs, a credible air defense, and a plausible base weather (the VEAF server sets the weather and time of each session).
The pilots do not know the mission: everything they read must be right.

## 0. First of all

1. **Read the VEAF authoring guide** (`describe_authoring_guide`) and follow it: it is the source of
   truth for the VEAF conventions (reserved names, `#command`, `#veafInterpreter`, zones, QRA).
2. Call `capabilities` and `list_catalog`: note the `veaf-tools` version and the available actions.
   Read the **known limitations** (`describe_known_limitations`) and take them into account:
   the call with no argument returns a **short listing** (the whole text is too long for one result), `area` and `theatre` narrow that listing to what your mission touches; then read in full, with `id` or `ids`, only the entries your mission actually meets.
3. **Whatever is missing or does not work in the tools, you report it.** A missing action, a wrong
   result, a doc that says something other than the behaviour: work around it cleanly to move on, and
   write it down in a **"Feedback for VMCT"** block of your final report (what, where, how you saw it,
   what you did instead). That is how the tools get better.
   The two commands that need a DCS session, `terrain-sweep` and `capture-map --parking`, run **together**, with `dcs-serve` started once: one DCS session, not two.
4. Answer in English, concisely. Ask your questions **one at a time**, with choices and your
   recommendation.

## 1. The questions to ask (and only those)

One at a time:

1. **The map** (a theatre `scaffold_mission` supports).
2. **The era**: modern, Cold War (give a year) or WW2. It decides the equipment, the active airbases,
   the mission date and **the template** (next question): ask it before that one.
   With no tanker, no helicopter or no SAM, section 4.14 says what to leave out.
   Suggest the one that fits the map.
3. **The starting template** of `scaffold_mission`. Present it like this:
   - `minimal` — the infrastructure and the core (radio menu, spawn, shortcuts, interpreter,
     security). For a very simple mission or a test bench.
   - `standard` — the core, plus CTLD and CSAR, tanker moves, weather, named points, CAS and
     transport missions; combat zones and QRA are there as **commented examples**, which
     `create_combat_zone` and `create_qra` turn on at their first call. **Recommended**: it is the
     base of an Open Training; add what is missing (assets, CAP missions, Skynet).
   - `full` — everything, including Skynet, assets, CAP missions, sanctuaries, air waves, TUM,
     with the advanced configuration as commented examples. Heavier to read.
   (Check these contents in the generated `mission.yaml`: they may have changed.)
4. **An existing mission to draw on?** If so, section 3.
5. **Escorts** for the tankers and the AWACS, only for those orbiting close to the front (see 4.4).

Everything else, you decide with the rules below, and you announce it.

## 2. Method

- **Nothing from memory.** Unit types → `list_unit_types`; aliases → `list_shortcuts`; places →
  `geocode` (show the point found); coordinates → `resolve_coordinates`. A number in a briefing is
  **computed**; a weapon envelope is written only if it is sourced.
- **Do not trust an alias's description**: check what it really spawns (composition, era of the
  equipment) before choosing it.
- **Work in the folder** (`src/mission/` + `mission.yaml`, the durable world), not in a `.miz`.
- **Read back what each action writes**, at least once per kind of action and category (aircraft,
  vehicle, static, ship): a valid file can produce units that do not work.
- If you must change `src/mission/mission` without a dedicated action: a script that loads the Lua
  table, changes it and writes it back — never a text replacement — and note it in "Feedback for
  VMCT".
- **Check, then claim**: "it's ready" is said only after section 8.
- **Stop before any commit / push** and ask for the go.

## 3. Drawing on an existing mission (if question 1.4 = yes)

We **draw on it, we do not copy it.** It was made with other tools, often by accretion; the new
mission follows the rules of this prompt.

- **Read it entirely**: groups **and unit names** (a group that looks inert often carries a
  `#veafInterpreter["…"]` that spawns a whole battery), zones, triggers, drawings, coalitions of all
  the airfields, slots, bullseye, date, briefing, configuration, presets, weather.
- Keep **its intentions**: which bases, which support, which defenses, which zones, what spirit. Take
  over what is intended and good; fix what is inconsistent (and prove it); leave out what serves
  nothing; **report what you do not understand** instead of deleting or copying it.
- **A converted mission (`convert-v5`) is not the source**: read the original v5 (the `backup_v5/`
  folder the conversion leaves behind, or the v5 repository), then compare it with the converted
  one. A conversion loses content without a word (whole scripted missions), and the converted folder
  may carry hand edits made since: report every difference, in either direction.
- **Inventory the reusable resources**: kneeboard (approach charts, frequency plan), sounds
  (beacons, messages), pictures. They show only in the files.
- Hand back a **kept / adapted / left out / unknown** table, with the reason for each line.

## 4. Design — rules and quantities

The quantities depend on the **size of the map and of the front**. Before placing anything, measure
and announce: the length of the front (nm), the depth of each side, the number of usable airfields on
each side. The orders of magnitude below are starting points; adjust them to these measures and say
why.

### 4.1 Front and airfields

- **Draw the front of the era**: which countries / regions are blue, red, neutral (historical reality
  or the map's usual scenario). One sentence before starting.
- **Blue bases with dynamic slots** (often 8 to 12). In this order:
  1. **real military bases of the era**; the main one becomes the "home base" (ICAO name, rear
     tanker);
  2. spread **in depth**: a few forward bases, the rest in the rear;
  3. an **enclave** if history offers one.
- **Red bases**: every airfield on the red side is coloured red. **A few have dynamic slots** (number
  depending on the front, often 2 to 4, spread as for blue): players fly red, for player-versus-player
  air combat. No combat zone on the red side, but **blue QRAs and CAPs** (4.8, 4.9) to oppose them.
- **Neutral**: the rest. Never a neutral airfield with slots.
- **If red is playable, write the player-versus-player rule**: where it is allowed, where it is not,
  and say it in the briefing. Two tools, to offer the user:
  - a dedicated **arena**, away from the theatre: air-start slots for both sides, by missile type
    (Fox 1, Fox 3), with an AWACS for each side;
  - a **sanctuary zone** (`SANCTUARY` module, `sanctuary_zones`) protecting one side's rear: an
    intruder is warned then destroyed, and `protect_from_missiles` destroys the missiles fired at
    the defenders. Round a base, a circle from a trigger zone (`trigger_zone`); a polygon drawn by
  late-activation units (`polygon_units`, never activated) only for a shape a circle does not fit.
- **FARPs**: a good practice to generalise — a blue FARP near the front and near every zone meant
  for helicopters (rearming, CTLD, CSAR). `add_farp` places it complete, with its **ammo dump**
  (`FARP Ammo Dump Coating` static, `<FARP> - Ammo`) that CTLD takes as a logistic point
  (`manage_logistics`, on by default); troop pickup at FARPs is open (`troopPickupAtFARP` in
  `ctld-config.yaml`).
- **`ctld-config.yaml`**: empty the example lists CTLD takes from its defaults (`extract1`…`extract25`,
  `logistic1`…`logistic10`) — none of those names exists in the mission, and they make 35 warnings at
  start.
- **Airfield logistics**: every airfield held becomes a CTLD loading point of
  `modules.CTLD.airbase_logistics_radius` metres (250 by default), one value for every field. Size it
  for the **largest** airfield the helicopters and transport aircraft start from: on a major air base,
  250 m covers almost no large-aircraft stand (measured at Ramstein: a C-130 parked 997 m away,
  **1,100 m** to cover it). Say the value you chose and why (`describe_known_limitations`,
  `airfield-logistics-is-one-250m-zone`).
- `set_airbase_coalition` for every airfield, with `dynamic_spawn: false` on those that must offer no
  slots. `src/warehouses.yaml`: unlimited fuel and weapons, hot start allowed.
  `src/dynamic-slot-templates.yaml`: templates for the coalitions that have slots, **of the mission's
  era only** — the shipped catalogue also offers WW2 and Cold War aircraft: remove those of another era
  (they clutter the list and their radios do not take the frequency plan).
  The shipped catalogue offers no mod any more; if the build warns about a template whose type the DCS unit database does not know, it is a mod: remove it (4.2, no mod required).

### 4.2 Identity and security

- **Name**: `VEAF_OpenTraining_<Map>_ICAO_<code>`, `<code>` = the home base's airfield **if it has a
  live METAR station** (check
  `https://tgftp.nws.noaa.gov/data/observations/metar/stations/<ICAO>.TXT`, today's day in
  `DDHHMMZ`); otherwise the nearest large airfield of the theatre that has one.
- `mission.era` and the **mission date** consistent with the era.
- **Language**: `mission.language: en` and an English briefing, unless told otherwise.
- `silence_atc_on_all_airbases: true`.
- **Slots without an aircraft, as in v5**: `mission.ground_control` at 5 per role and per side (`game_master`, `tactical_commander`, `jtac`, `observer`) and `pilot_control_vehicles: true`. Without the block, the mission has no game master slot.
- **Security on by default**: the mission runs on the VEAF servers. No `security.disabled: true` in
  the base configuration. Ask the user whether password hashes are needed, or whether the server's
  pilot levels are enough, and explain what that means:
  It locks the sensitive F10 and map-marker commands: spawning, teleporting, destroying.
  On the VEAF servers, the pilots the server lists pass without a password; on any other server nobody is listed, so only a password opens them.
  The password shipped with the tools is public: "on, without hashes" protects nothing outside the VEAF servers.
  A password becomes a hash with `.\veaf-tools.exe mission password-hash`, which **the user runs** in PowerShell (the input is hidden) and whose hash they give you: never ask for the password itself.
  `password_hashes` holds the SENIOR_PILOT one (spawning, markers), `password_mm_hashes` the Mission Master's.
  **Never a clear-text password** in a file, not even in a comment next to its hash: the sources get published.
- **No required mod**: the mission's `requiredModules` table stays empty unless explicitly asked.
  A single mod in it locks out of the server every player who does not have it. It fills up
  silently when a mod unit is placed, or when an existing mission is taken over.
- **Two uses, two configurations** in `mission.yaml`:
  - **default** = server: security on, `info` logs, **no weather variants** (`pipeline.weather: false`).
    The VEAF server sets the weather and time of each session: an Open Training has no `src/versions.yaml` and no variants (David's decision of 12/10/2026).
  - **`LOCAL_TEST` profile** (`veaf-tools mission build --profile LOCAL_TEST`): security off,
    `debug` logs, readable group names (`hide_names_from_spawned_groups: false`), and whatever makes a
    local test faster.
- **Mission date and time**: `set_mission_date`.
- **Base weather** (`set_weather`): plausible for the date and place, since it is the only one the mission carries.
  The scaffold's blank mission has its cloud base at the lowest its preset allows (Preset1 at 840 m): replace it.
  **Helicopters fly: little turbulence and a moderate wind** — on the wind DCS *simulates*, not on the setting. `set_weather` takes the wind wanted 10 m above a reference airfield and writes the setting that gives it; its answer (`simulated_wind`, and `inspect_built_mission` after the build) gives the wind by layer. The rule: from 0 to 600 m above each helicopter departure, objective and route point, the simulated wind stays at 20 kt or less and no more than 15 kt above the surface wind there — `set_weather`, `inspect_built_mission` and `veaf-tools dcs mission-check` warn otherwise. Turbulence near 0. On 2026-10-29 the real weather made the AH-64s of *Marteau du Golan* almost unflyable; on 2026-10-31, 17 kt set at the ground became 24 kt at the surface and 36 kt at 1,000 ft.
  **The briefing's wind is the simulated one**, read layer by layer from `set_weather`'s or `inspect_built_mission`'s answer — never the setting copied. A wind shift aloft is set with `wind_veer` (30° at most), never an upper wind opposed to the surface one: between them DCS makes a layer without wind.
- **Bullseye** (`set_bullseye`): a **landmark the pilots can name**, at the centre of the front, the
  same for both sides, **not on a zone** (it would hide it on the map).
- **Briefing** (`set_briefing`: title, situation, blue and red tasks): the context in two sentences,
  the bases, the support (frequencies, TACAN, altitudes), the zones by F10 menu, the QRAs, the useful
  VEAF commands.

### 4.3 Air support

- **Tankers: at least 2** (one boom, one basket), **more if the front is long**: one pair per sector
  of the front, each sector covering its combat zones. **Separate** tracks, **different altitudes**.
  `add_air_group` (air start), then `edit_route` `add_task`: race-track `orbit` at the point's
  altitude, `tanker`, `activate_beacon` (TACAN Y), `set_unlimited_fuel`.
- **AWACS: at least 1**, more if the front is longer than one covers while staying back (check the
  distance from its orbit to the farthest zones). Tasks `awacs`, `eplrs`, `set_unlimited_fuel`,
  `orbit`.
- **Red side**, if it has slots: at least one red tanker and one red AWACS, same rules.
- **One name everywhere**: group name = callsign (tanker families Texaco 1 / Arco 2 / Shell 3; AWACS
  Overlord 1 / Magic 2 / Wizard 3…) = preset label = `ASSETS` text. Same frequency everywhere. Declare
  them in `modules.ASSETS`, with `coalition: BLUE` or `RED` when red has slots: each side sees its own
  assets only.
- **Laser-designating drones** (option): an MQ-9 whose **group task is `AFAC`**, orbiting in a circle over
  its zone, declared in `modules.ASSETS` with its laser code and frequency (`jtac`, `freq`, `mod`): CTLD
  takes it as a JTAC and the pilots find it in the menu (checked in game on GermanyCW v6). Three things to
  know, and to say in the briefing:
  - CTLD moves it to `JTAC_droneAltitude` (3,000 m AGL by default) whatever altitude is written: the
    heavy AAA of a hard zone shoots it down (the `ASSETS` menu respawns it);
  - the JTAC designates **vehicles** only, not statics;
  - it lases within **10 km** only: no drone over a zone whose SAMs reach farther.
- **Friendly carrier group** (option, if the map has sea and the players fly carrier aircraft):
  `add_carrier_group` places the carrier with its TACAN, ICLS and Link 4, the recovery tanker and the
  rescue helicopter the `CARRIER` module looks for, and the ship's warehouse; deck slots are
  `add_air_group` with `start: deck-cold` or `deck-hot` and `carrier` = the carrier unit it returned.
  Put TACAN, ICLS and Link 4 in the `ASSETS` text and switch the `CARRIER` module on.
  **Always two carriers, the Stennis and the Roosevelt** (one `add_carrier_group` each, with distinct
  TACAN, ICLS, Link 4 and frequencies): David's decision of 2026-10-02, for every generated mission
  that has a carrier group.
  The recovery tanker takes the `Shell` family from flight 9 down (`Shell91`, then `Shell81`), so the tankers `Texaco 1`, `Arco 1` placed afterwards keep their callsign; `tanker_callsign` imposes another.

### 4.4 Escorts

- Orbit **far from the front** (out of reach of an enemy CAP or QRA): **escort** (a fighter flight
  with the `escort` task towards the escorted group).
  Arm it with `loadout_from`: a `veafSpawn-*` template of the catalogue, or the type's dynamic-slot template (`J-11A Template Red`) when the aircraft has no DCS named payload (`list_payloads`).
- Orbit **close to the front**: **ask the user** (question 1.5). An escort protects the asset, but it
  also shoots down the targets players spawn next to it.

### 4.5 Air defense of the bases and the rear

- **Every base with slots** (blue and red): **short range and medium range**.
- **A few long-range batteries**, placed with judgement to cover the key areas without closing the
  whole sky (SA-10, SA-11, Patriot… **depending on the era and the side**; read in `list_shortcuts`
  which alias really places long range — an alias's name is not enough).
- **No permanent defense covers an enemy base that has slots.** "Permanent" counts the
  `#veafInterpreter` batteries **and** the combat zones activated at start (`active_at_start`).
  Measure the distance from every medium- and long-range battery to every enemy base with slots, and
  compare it with the weapon's range — `list_unit_types` gives the launcher's `threat_range_m`, DCS's
  own (what the Mission Editor draws its circles from); otherwise, give the distance as an open point. A pilot taking off under an SA-10 is not training.
- **Early-warning radars (EWR) behind the lines**, on both sides.
- Placed permanently through `#veafInterpreter["-<alias>, country <country>, hdg <heading>"]`.
  **Carrier = a unit of the class spawned** (the alias's launcher), so the editor shows the range
  ring. **Unique unit names**: a suffix after the tag (`… #<base>-01`).
  **The country is one of the coalition's countries** (`thirdreich` for a Third Reich red side, not `germany`): a country of no coalition spawns neutral, with no Skynet network.

### 4.6 Training ranges — 3 families of 3 levels

Each family = **3 zones nested on the same circle** (easy ⊂ medium ⊂ hard): names that do not
overlap (`combatZone_<Place>_Easy`, `…_Medium`, `…_Hard`), each zone holds **only its own additions**,
and each level includes the one below (the `includes:` key of `combat_zones[]`).

1. **Helicopters**: near a blue base, or near a **FARP** placed next to it. Easy = inert targets (one-vehicle groups, below);
   medium = light AAA and infrared short range (SA-13, SA-18); hard = medium + two radar-guided short-range systems, drawn at random (SA-15, SA-19, SA-8), inside the zone's circle.
2. **Attack aircraft**: may be farther, as long as it stays **more than 75 nm from the front** and
   within reach of no real defense. Same progression, with more armor.
3. **SEAD / DEAD**: far enough aside that its SAMs reach no base, no tanker track and no other zone
   (4.7) — but **no farther than that**. Easy = one medium-range battery alone; medium = medium +
   short range; hard = medium, short range and EWR, networked by Skynet.

   **No long range in a training zone.** An SA-10 reaches 65 nm: forbidding it to reach a friendly
   base pushes it beyond 65 nm of everything blue, and on a narrow map there is no practicable
   ground left at that distance. Measured on the September 2026 Caucasus Open Training: the SEAD zone
   had landed on the Taman peninsula, **24 minutes of flight** from the nearest blue base and 243 nm
   from the first tanker, against 1 minute for the helicopter family and 9 for the attack family. A
   pilot who is shot down flies the 24 minutes again. David's decision (2026-10-01) fits in one
   sentence: *"a less violent SEAD training zone will do, and if you want to train against an SA-10
   the map has plenty"* — long range lives in the permanent defenses (4.5) and the real zones (4.7),
   where nobody comes back ten times.

   **General rule, for all three families**: the transit time from the nearest base is part of the
   design. Aim for the same order of magnitude for the three (a few minutes), and when a content
   forces an impractical distance, **it is the content that is cut**, not the distance that is
   suffered.

**Grade the difficulty with `defense N`.** The group spawn commands (`_spawn samgroup`, `armorgroup`,
`combatgroup`, `transportgroup`, `convoy`…) accept `defense 0` to `5`, which picks an increasingly
strong standard air-defense group (AAA at 0, IR then radar short-range SAMs further up). So you can
write the same carrier at each level with an increasing value:
`#command="_spawn samgroup, defense 1"` / `… defense 3` / `… defense 5`. The levels follow
`mission.era`. Two precautions:
- the roll **adds randomness** (one level more or less now and then);
- **check each level's composition** for the mission's era (`list_shortcuts`) before relying on it;
  if it does not fit, use explicit aliases.

**Vary a site from one activation to the next** with the draw tags, on unit names: every element
carrying the same `#spawngroup="<name>"` forms a set, `#spawncount=` says how many of them are sure to
come up, `#spawnchance=` the chance of each. Example: four SA-15s placed,
`#spawngroup="SA15" #spawncount=2` → two of them, never the same ones. A returning pilot does not
find the site they learnt. Applies to the real zones too (4.7).

**Inert targets of the easy levels: one-vehicle groups, not statics.** A static is **cold in the pod**
(no engine, no script warms it) and the laser drone does not designate it. Place each target as a
one-vehicle group at its exact spot, **hot at start** (`coldAtStart = false`), **weapons hold** and **no
dispersal under fire**: it stays still and silent, and a pod sees it (checked in game on GermanyCW v6).
Statics remain for what does not live: buildings, depots, parked aircraft.
`add_group` places it hot at start; give it `roe: "weapons_hold"` and `disperse: false` (the same keys on a `create_combat_zone` group).
`training: true`, one radio menu per family.

**No vehicle in the trees.** Every vehicle placed in the Mission Editor (the inert targets above, the zones' native groups; ships excepted) goes through `veaf-tools dcs clear-ground-check` on the built `.miz` before delivery, and is moved (`set_unit_properties`) when it fails.
Markers (`#command`) are exempt: the runtime itself places their group clear of the scenery.
The check needs DCS running on this computer (same sequence as `clear-ground-sweep`: `dcs-serve`, empty survey mission, instructions, wait); without DCS, it goes into what remains to be checked (8).
Reported on the Syria OT, read on 2026-11-12: the Akamas training family (A1 to A3) stands on a wooded peninsula, and its targets — Mission Editor groups, which the runtime never moves — are in the trees.
The theatre has no clear-ground catalogue, but `clear-ground-check` asks DCS itself, on any map.
**A clean check is not proof everywhere**: the DCS probe does not see every forest.
Measured on Syria on 2026-11-12, it saw no tree on the Akamas peninsula, where a T-72 it called clear stood in the middle of a wood (known limitation `disposition-blind-to-akamas-forest`).
In a wooded area, the vehicles are also looked at in game (F10 view, or smoke on each position); without DCS, that look goes into what remains to be checked (8).

**As an option, a non-combat helicopter zone**: navigation or search for a downed crew, with radio
beacons along the route (sounds played in a loop, FM frequencies given in the briefing) and a
distress signal on the site. `training: true`, `completable: false`. The sounds must exist in the
mission: `add_sound` embeds each one, then on each beacon unit's first point `edit_route` `add_task`
`set_frequency` (FM) followed by `transmit_message` (the sound, `loop`, a `subtitle`).

### 4.7 Real combat zones — at least 6 more than the training zones

With 9 training zones: **at least 15 real zones**, more if the front is long. Vary the kinds:

| Kind | Indicative number |
|---|---|
| Front — armor, artillery | 2-3 |
| SEAD — isolated radar or SAM sites | 2 |
| **Moving** convoys | 2-3 |
| Deep strike — headquarters, surface-to-surface missiles, depots, bridges, logistics | 3-4 |
| Enemy airbase (OCA) | 1-2 |
| Antiship (if the map has sea) | 1-2 |

Rules:
- **Real places, plausible for the era** (training grounds, bases, headquarters, road axes), looked
  up for this very map (`geocode`), spread along the whole front and in depth.
- **Era defense consistent with the target** (a large armored unit has its divisional defense, an
  airbase its base defense, a convoy its own AAA), through the aliases, carriers of the class spawned,
  unique unit names.
- **Each side defends from its own side of the front.** In a zone that sets both sides face to face, each side's armor stands on its own side of the line and its air defense behind it: the short range with its armor, **the medium range in depth**, never between the two lines nor beyond the opposing units.
  Markers are not laid in a geometric pattern around the zone centre (a cross, a circle): each has its place on its own side's ground.
  Measured on `combatZone_Beslan` of the Caucasus OT (radius 8 km), after a report read on 2026-11-12: red armor north, blue Abrams south, and the red markers laid in a cross around the centre — the SA-8 `Bes-o2` 2.5 km **south**, about 1 km from the Abrams of `allies-2`, the Shilka `Bes-a1` 1.5 km south.
  The SAM meant to stand far from the front appeared inside the blue lines.
- **No Mission Editor vehicle in the trees**: the `clear-ground-check` of 4.6 applies to the real zones.
- **Targets**: statics for buildings, bunkers, aircraft on the ground; native groups for what lives;
  convoys = **one native group** with a road route, its air defense in the same group.
  **Every point of a convoy, the start included, is on a road**: take the point DCS gives (`land.getClosestPointOnRoads` through the dcs-bridge), and set **all** the points "On Road".
  Measured on the Persian Gulf OT on 12/10/2026: starts placed by eye were 3 and 7 km from the road, and the first leg, leaving an "Off Road" point, went cross-country; snapped to the road, the three convoys drove on it from the first minute.
  A **convoy starts on firm ground**, not on a bridge nor in water: VEAF moves a group whose position is on invalid terrain to a random spot.
- **Ships of one group at least 150 m apart**: packed together they collide and get in each other's way.
- **Range of the active zones' SAMs**: none may reach a friendly base, a tanker track or a training
  zone. A zone activated at start is a permanent defense: the rule of 4.5 applies to it.
- Radio menus by kind, `training: false`.
- **Each zone's briefing**: what, where (**bullseye bearing/range computed** from the x/y: x is north,
  y is east, bearing = atan2(Δy, Δx)), what to destroy, what defense (no unsourced figure), which
  tanker is near and how far.

### 4.8 QRA — red, and blue if red is playable

- **Cover some places, not all**: a QRA everywhere makes the theatre unplayable. Protect the sensitive
  areas (a large base near the front, a strategic target), leave workable corridors, and say in the
  briefings which ones are covered.
- **Circle inside the defending side's territory** (it triggers on its distance, not on a border).
- **Graded response** (`groups_by_enemy_count`): few intruders → a light pair; more → more.
- **Several variants per level, drawn at random**: each level lists several groups (fighters of
  different threats) and `random_pick: 1` sends one of them. The pilots do not know what takes off.
- **Delay and helicopters, decided and written**: `delay_before_activating` (the reaction time
  between the first intruder's entry and the take-off) and `react_on_helicopters` (a QRA that reacts
  to helicopters closes the area to helicopter missions). Say both in the briefing.
- **No QRA radio menu open to all**: `radio_menu` only with `radio_menu_restrict_to_group`. Each level
  draws between **different aircraft**, never between copies of the same one.
- `create_qra`, era interceptors with a **loadout** (in each group: `pylons`, `payload` a DCS loadout
  by name — `list_payloads` —, or `loadout_from` a `veafSpawn-*` group of the same type), `airport_link`
  on the base.
- If red has slots: **blue QRAs** on a few blue bases, same rules.

### 4.9 On-demand CAPs

- **Red: 2 to 4**, of different threats (IR fighter, medium Fox 1, high and fast interceptor, maybe a
  bomber to intercept), race-track **inside the red territory**, turns included.
- **Blue** if red has slots, same logic.
- `create_cap_mission` with a `route` (the second point gives the race-track) and a loadout (`pylons`,
  `payload` or `loadout_from`), and a menu name that says type, sector, altitude.

### 4.10 Radio, weather, waypoints

- **Complete presets**: the build lists every AWACS, tanker or carrier no preset carries (its log and
  `presets-validation-report.md`); the mission is not ready until that list is empty.
  Only the assets deliberately left off the UHF radio may stay on it (arena AWACS such as Darkstar, drones): tell the user.
- **`src/presets.yaml` to finish for the map** (`adapt_scaffold` puts its airfields on the VHF radio and drops the other maps' lists), with the template's convention:
  **the VHF radio (`primary_2`) carries the airfields** (their tower frequency, `bases` collection) and the FARPs;
  **the UHF radio (`primary_1`) carries the assets, then the flights**: AWACS and tankers first (the carriers' S-3Bs included), then the carriers, then the flights (Archer, Bengal…) in the channels left.
  Never mix the two: with 20 channels per radio, an airfield or a flight put on either one at random is on only one of them, and the pilot looks for it on the other (Syria OT, 2026-11-11: Ramat David missing from the VHF, Archer missing from the UHF).
  No drones or exotic assets (Darkstar…).
  Beyond 20 channels: on the UHF, drop the last flights of the list; on the VHF, keep the airfields that have slots and the ones near the combat zones; tell the user what you left out.
  No Guard (channel 1 is the flight's starting frequency); FM 30-59; a red plan on the same convention if red flies.
  **Base channels carry the frequencies DCS gives the airfield**, even with ATC silenced: they are what the
  pilot reads on the F10 view, and an invented series misleads them. Never type an airfield frequency:
  `describe_airfield_channels` lists the mission's bases with their DCS frequencies, propose them to
  the user (a radio holds about twenty channels), then `set_airfield_channels` writes the chosen ones
  into the `bases` collection; then place them in the `channel_lists`.
- **The channels that are not airfields are chosen outside the tower band** (AWACS, tankers,
  carriers, flights). First read the band the theatre's towers occupy — `describe_airfield_channels`
  gives them all — and place the rest outside it: on the Caucasus they take **250.0 to 270.0 without a
  single gap**, one per MHz, and putting a tanker there makes a duplicate nothing reports. Measured
  on 2026-10-01: eight VEAF channels lived in that band, invisible while the base channels carried an
  invented series; with the real frequencies, four turned into duplicates, among them Magic 1 and
  Nalchik on 265.0 **at channels 2 and 16 of the same radio** — a pilot switching to Nalchik found
  himself on the AWACS. Keep the mnemonic when there is one (the tanker Arco 1's TACAN 51Y gives
  291.0).
- **Then check that no frequency appears twice** in one channel list, and that no non-airfield
  channel falls on a tower of the theatre. That check was the one missing.
- **No weather variants**: delete `src/versions.yaml` and set `pipeline.weather: false` (4.2).
  Measured on the Persian Gulf OT on 12/10/2026: a METAR without clouds makes every "clear" variant identical to its real twin, and the server replaces the weather anyway.
- **`src/waypoints.yaml`**: `adapt_scaffold` removes the template's examples; one plan per category and per playable
  side, with the bullseye.

### 4.11 Modules

`COMBATZONE`, `QRA`, `COMBATMISSION` (CAP, scripted missions), `ASSETS`, `MOVE`, `CTLD`, `CSAR`,
`STTS`, and **`SKYNET` with the spotter network** (`spotter_network: true`, F10 view off:
`spotter_view: "off"`, neither drawn nor offered on the radio menu). Depending on the options kept:
`SANCTUARY` (4.1), `CARRIER` (4.3). A sound named in the CSAR / CTLD settings must exist in the mission.

### 4.12 Scripted missions (option, 1 to 3)

Scenarios started from the radio menu, beyond the CAPs (`COMBATMISSION` module). Examples that
worked:
- **defend a base**: an attack wave (SEAD then bombers) towards a friendly base, failed if named
  buildings of the base are destroyed;
- **timed bomber wave**: a formation to shoot down within a set time;
- **intercept an escorted VIP transport** between two enemy bases;
- **protect a support aircraft** (ELINT, transport) along its route.

`combat_missions:` in `mission.yaml` carries only the elements and their groups: **no objectives**
(time limit, buildings to protect, loss rate), **no pilot skill**. A mission that needs them is
written in Lua (`VeafCombatMission`) in `src/scripts/mission-script.lua`, and you note it in
"Feedback for VMCT".

### 4.13 Briefing map and F10 drawings

A pilot discovering the mission must see the theatre at a glance, then be able to read the detail of
the area they fly to. **A theatre map and zoomed maps, two uses**: `docs/carte.jpg` at the top of the
README and the zooms in `docs/cartes/`, **each in the README section it illustrates**; the same pictures in the mission's
briefing, the theatre map first.

- **Generated from the mission's data, never drawn by hand**: a script reads `src/mission/`,
  `mission.yaml` and the files of `src/`, converts x/y to lat/lon (`resolve_coordinates`, or
  `veaf_libs.coordinates`), and redraws it at every change.
- **What it shows**: the bases with slots (side colour), the FARPs, the tankers' and AWACS'
  race-tracks, the on-demand CAPs, the QRA circles at their real radius, the combat zones **numbered
  as in the briefing**, the training zones (one letter per family), the sanctuaries, the front line
  (said to be approximate), the carrier, the bullseye. What falls outside the frame (a distant arena)
  is shown by an arrow on the edge. Plus a legend, a scale in nautical miles and the mission's title.
- **The zooms**: fewer than ten, one per area of the theatre (a group of bases, a sector of the front,
  the approaches to a capital, the arena). DCS's briefing panel **fits every picture to its own
  size**: the theatre map becomes unreadable there, the zoom is what gets read. Every zoom has **a
  title** naming the area and what it holds ("Front nord : Lübtheen, Ludwigslust, Parchim"). It is
  declared by the **list of the objects to frame**: the frame follows, radii included (a whole QRA
  circle), with a margin, never typed coordinates. The tiles come from the OpenStreetMap zoom level
  nearest the output resolution, so place names stay legible. What it adds: the **name of every
  combat zone next to its number**, the extent of the rescue area, the arena's circle, the name of the
  lines crossing the frame (front, sanctuary), a round scale read at the centre. A zoom does not
  repeat the legend.
- **Basemap**: OpenStreetMap tiles will do, provided their usage policy is followed. A `User-Agent`
  identifying the tool by its URL, **never any personal data** (no e-mail). The tiles cached locally,
  so they are not downloaded again at every render. The "© OpenStreetMap contributors" credit on the
  picture.
- **DCS briefing pictures**: the same maps as JPEGs about 1600 px wide (count about 0.5 MB per picture
  in the `.miz`). They are copied into `src/mission/l10n/DEFAULT/`, declared in `mapResource`, and
  listed, theatre map first, in **`pictureFileNameB` and `pictureFileNameN` only; `pictureFileNameR`
  stays empty**. When DCS does not know the player's side (a `Client` slot, a dynamic slot, a
  spectator), it shows the red list then the blue one: a picture in both is shown twice
  (`describe_known_limitations`, `briefing-pictures-red-then-blue`). The price: a red pilot DCS does
  identify may get no map (in multiplayer, to be confirmed); pay it only if the red classic slots do not need one (the
  arena), and say so. The script that draws the maps **writes those lists and `mapResource`
  itself**, and removes the pictures it no longer draws: the mission always lists what was drawn. If
  the MCP has no action for it, note it in "Feedback for VMCT".
- **F10 drawings** (`add_map_drawing`, so they survive the build): the front line, the sanctuaries,
  the support race-tracks, and **every zone with its outline as well as its name** — a circle at the
  real radius for every combat zone, every training zone and every QRA, plus its label; the arena dashed (`style: dash`) when the briefing map draws it so. A zone
  reduced to a name set at its centre does not say where it begins: the September 2026 Caucasus Open
  Training had 38 drawings, 10 lines and 28 labels, **not a single outline**. Each on the **layer of
  the side that must see it** (`Blue`, `Red`, or `Common` for what both share).
- **An F10 label's readability**: give it an **opaque, light** `fill_color`. Without one, the action
  applies its default background — `0x00000080`, half-transparent black — and the text, which carries
  its side's dark colour, becomes unreadable on the map. Reported in flight on the Caucasus on
  2026-09-29.
- **Look at every picture** before handing it over, zooms included: no label may overlap another,
  every zone number must match the briefing's, and a dashed line must stay dashed on small circles.

### 4.14 Eras with no tanker, no helicopter or no SAM

This section applies to **WW2** and, where it differs, to the **Cold War**.
It replaces the quantities of sections 4.1 to 4.13 that assume modern equipment.
The rest does not change: the 3 × 3 shape and `includes:`, combat zones, QRA, CAP, scripted missions (a Ju 88 raid, a B-17G escort, a recce interception), F10 drawings and OSM maps.

| What the prompt asks | In WW2 | What you do |
|---|---|---|
| At least 2 tankers, at least 1 AWACS (4.3) | 1944 has none, and DCS has no tanker or AWACS of the era | Place none (no E-3, no KC-135), say so in the briefing; the support escorts (4.4) drop out |
| FARP, CTLD, CSAR, `ctld-config.yaml`, laser drones (4.1, 4.11) | No helicopter of the era | Switch the modules off (`CTLD: false`, `CSAR: false`) rather than leave them on for nobody |
| "Always two carriers" (4.1) | No carrier of the era in the module list | `CARRIER: false`, no carrier |
| Skynet and EWR (4.5) | Meaningless | `SKYNET: false`; the Freya and Würzburg radars are native groups of their type, or `-freya` and `-wurzburg` |
| Short, medium and long range SAM (4.5, 4.6) | Flak (20, 37, 88 mm) | `-aaa`, `-samSR`, `-samLR` and `-samVLR` follow `mission.era`, `-flak88` places an 88 battery |
| SEAD family (4.6) | No radar to destroy | It becomes the anti-flak family |
| Helicopter family (4.6) | No helicopter | It becomes close air support (CAS) |
| Artillery | `-arty` is an M-109 | `-lefh`, `-pak40`, `-wespe` |
| QRA and CAP loadout (4.8, 4.9) | A gun fighter has no pylon | Neither `pylons` nor `payload`: `add_air_group` does not warn that it is "unarmed". The bombers have their loads in `list_payloads` |
| Missiles | No 1944 aircraft fires one | A "guns only" arena |

**Place no `post_ww2` alias** (`-ewr`, `-arty`, `-sa6`…): `list_shortcuts` with `era: WW2` gives what fits, and `validate_mission` warns about the others.
The starting template follows: in WW2, take `standard` and switch off what this table drops, `full` brings Skynet.
When a question of section 1 has no answer in this table, decide, announce it, and write it down in "Feedback for VMCT".

### 4.15 The kneeboard

The `README.md` stays the full briefing; the kneeboard is its cockpit version, inside the `.miz`: a few pages the pilot opens in flight.
It duplicates neither the README nor the briefing pictures of section 4.13: **no deck, no PDF, no DCS briefing picture**.

One call, **after the build**: `build_mission_briefing` with `kneeboard_only: true`.
The tool then touches the kneeboard alone (the `src/mission/KNEEBOARD/IMAGES/` folder and every built `.miz`); the mission's briefing pictures stay its own.
What you pass it:

- `title`: the mission's name.
- `sheets`, in this order, at the head of the kneeboard; `paragraphs` as a **list**, one item per line (a string joins its lines into one paragraph):
  1. **Mission** — you condense it from the README, which stays the source: what the Open Training is, the home base and the other bases, the support (tankers with TACAN, frequency and level, AWACS, carriers), the arena, the bullseye. Ten lines at most, every figure copied from the README, never computed again.
  2. **Conduct** — the text below, **copied as it is**.
  3. **Commands** — the text below, **copied as it is**: the list is settled, do not recompose it from one mission to the next.
- `objectives`: **every zone of `COMBATZONE.combat_zones` in `mission.yaml`**, training included, in the file's order.
  `zone` = its `zone_name`, `title` = its `friendly_name`, `task` = the F10 menu path that starts it: `F10 › VEAF › COMBAT ZONES › <radio_group_name> › <friendly_name> › Activate zone` (with no `radio_group_name`, that level goes).
  Do not group the easy / medium / hard levels of one site: one zone per objective.
  No `threats`, no `flights`, no `code_words`: an Open Training has neither a flight plan nor a code word.
- The recon photos are read from `docs/recon/` when there are some (`veaf-tools dcs recon-photos`, which needs DCS); a zone with no photo still gets its page.

The kneeboard reads in this order: the three sheets, the overview map, for each zone its zoom and its photos, then the zone list giving each one's menu path and coordinates.

**Keep what you pass the tool** in `docs/kneeboard.json`, the call's parameters without `mission_path`, and commit it with the mission.
On every rebuild that changes a zone, a base or the support: update that file, then call `build_mission_briefing` again with it.
With no change, nothing to redo: the pages are in `src/mission/KNEEBOARD/IMAGES/` and the build takes them along.

**"Conduct" sheet** (a first draft, for David to correct):

```text
Take off from the runway, never from a taxiway.
DCS's ATC is off: announce yourself on the airfield's VHF when taxiing, taking off and in the pattern (frequencies in the README and the radio plan).
Do not line up behind an aircraft taking off; vacate the runway as soon as you land.
A combat zone another pilot started is theirs: ask before stopping or clearing it.
Clean up YOUR combat zones by deactivating them before you leave.
Remove YOUR spawns before you leave: F10 menu › VEAF › SPAWN › Next page › My spawns.
```

**"Commands" sheet**:

```text
Marker: F10 map, right click, "Add marker", type the command, validate.
Tiers: [open] everyone · [VEAF pilot] a pilot the server knows · [trusted] a trusted member. A pilot the server does not know adds ", password <the tier's password>" to the marker.

-cas: a close air support zone, groups scattered around the marker, ended from the F10 menu [VEAF pilot]
-shilka, -manpads, -sa6, -sa11, -sa15, -samSR, -samLR: an air defence to suppress or avoid [VEAF pilot]
-armor, -infantry: a ground target [VEAF pilot]
-convoy, dest <point>: a moving target [VEAF pilot]
-cap <type> (e.g. -cap Su-27): an air target [VEAF pilot]
-tankerlow, -tankerhigh: the nearest tanker to FL120 / FL220 [VEAF pilot]
-farp <name>, -fob: a forward base [VEAF pilot]
-jtac (laser 1688), -smoke (option color), -tacan: designation, a visual mark, a beacon [open]
-point <name>: name a point (a convoy's destination) [open]
-destroy: removes what is within 100 m of the marker [trusted]
F10 › VEAF › SPAWN › Next page › My spawns: remove what your markers spawned, all of it or one by one [open]
_spawn unit, name <DCS type>, multiplier 4: one precise type, where -armor draws at random [VEAF pilot]

Options: side red/blue, defense 0-5, armor 0-5, size.
The rest goes through the F10 › VEAF menu: COMBAT ZONES, ASSETS, CARRIER OPS.
```

The tiers are the code's on 2026-11-10 (`veafShortcuts.lua`, then the command the alias runs); **no password** on any sheet, nor in `docs/kneeboard.json`.
A mission whose `mission.language` is `fr` takes the sheets of the French prompt.

## 5. Build order

1. `scaffold_mission` in the empty folder, then `adapt_scaffold` (guide section `after-scaffold`): name, era, date and time, position, the airfields, the dynamic-slot coalitions, SKYNET.
2. Measure of the front and a figured plan (bases, support, zones, QRA, CAP), **presented to the
   user** before building.
3. `mission.yaml`: identity, security and profiles, modules.
4. Airfields and FARPs (4.1), support (4.3-4.4), air defense (4.5).
5. Training zones (4.6), real zones (4.7), QRA (4.8), CAP (4.9), scripted missions (4.12).
6. Radio, weather, waypoints (4.10); date, bullseye, briefing; briefing map and F10 drawings (4.13).
7. `validate_mission`, `build_mission` (and the `LOCAL_TEST` profile), then section 8.
8. **`README.md` = the pilots' briefing**, in the mission's language, one file, **generated from the mission** by a script
   (like the map), never typed: situation, map, bases (frequencies, TACAN), permanent air defense,
   support, carriers, drones, training by family, combat zones by kind with each one's briefing, scripted
   missions, QRA, CAP, player-versus-player and arena, blue and red radio plan, base weather and time, useful
   commands; then "For mission makers": building, files, regenerating this document, known limitations.
9. **Kneeboard** (4.15): `build_mission_briefing` in `kneeboard_only`, from the README and `mission.yaml`; the content passed kept in `docs/kneeboard.json`.
10. **Local test mission** (section 8).

A short progress note after each step: what is done, not what you are about to do.

## 6. What you hand back at the end

- A summary by heading (bases, support, defense, zones, QRA, CAP, weather).
- The kept / adapted / left out / unknown table if a mission was drawn on.
- **What you checked, and what you could not check** (everything that needs DCS).
- The **"Feedback for VMCT"** block.
- **Numbered open points**, with your recommendation for each.

## 7. What belongs to the user

Commit, push, publishing; deleting an "unknown" element of a mission drawn on; changing the era or
the sides; running DCS.

## 8. Checks before saying "it's ready"

- **Read the whole build log**, not just the exit code: presets injected into how many aircraft,
  waypoints into how many groups, warehouse links, warnings. Any zero is suspect.
- **Check the built mission through the actions, never by unzipping it**: `inspect_built_mission` (slots, presets, bullseye, weather and date, briefing pictures, support, counters), `describe_mission` and `describe_units` on the built `.miz` (names, routes, units), `read_mission_file` (the sources).
  What no action reads, you report as not checked. Check:
  - **unique** group and unit names;
  - dynamic slots on the intended bases only;
  - the tankers' and AWACS' tasks;
  - the structure of aircraft (altitude > 0, fuel, loadout), statics (`category`), ships;
  - the convoys' routes;
  - zones, QRAs and CAPs in `veaf-config.lua`;
  - every name in `modules.ASSETS` (and its `linked` escort) names a group that exists: a name with
    no group gives an empty menu, with no error;
  - every `#veafInterpreter` carrier is of the type of the launcher its alias spawns (otherwise the
    editor shows the range ring of another weapon);
  - no permanent defense within reach of an enemy base with slots (4.5): the table of distances;
  - `requiredModules` empty (4.2);
  - a single mission, no weather variant, and a plausible base weather in the fields DCS reads
    (`clouds`, `season.temperature`, `wind`): no cloud base on the ground, and the wind read as DCS simulates it in `inspect_built_mission`, never the setting;
  - the `LOCAL_TEST` profile built without security, the default configuration with it;
  - the briefing pictures present in the `.miz`, listed in `pictureFileNameB` and
    `pictureFileNameN`, `pictureFileNameR` empty (4.13);
  - the kneeboard (4.15): its pages in the `.miz`, the three sheets first, a page per zone, and the mission's briefing pictures unchanged by the call.
- **Run `veaf-tools dcs clear-ground-check` on the built mission** (4.6): every Mission Editor vehicle that fails is moved, then the mission rebuilt and checked again. In a wooded area, look at the vehicles in game as well: the probe can miss a forest (Syria, Akamas). Without DCS on this computer, say so and put it in what remains to be checked.
- **Check the side of every defense** (4.7): in every zone with both sides, no marker or group of one side between the two lines or among the opponent's.
- **Run `veaf-tools dcs mission-check` on the built mission** before handing the briefing over: it needs no DCS for its wind check, and fails when the briefing's wind contradicts the wind DCS simulates.
- **Reread your briefings**: every range, bearing, altitude and place name recomputed or sourced.
- **Hand over a local test mission**, a copy of the `LOCAL_TEST` build (never in the sources) with: a blue
  and a red **game master**; a **classic `Client` slot of an A-10C II, on the ground with engines
  running** at the home base — dynamic slots only work in multiplayer, a test mission with only those is
  unusable solo; the dcs-bridge trigger (`veaf-tools dcs inject-bridge`). You start `dcs-serve`; the user
  only handles DCS and the slot. A probe through the bridge then measures what the `.miz` cannot tell:
  zone nesting (each level spawns more than the one it includes), targets in place, convoys moving,
  CAPs engaging.
- List what remains to check in DCS (statics placed on the airfields, convoys following their roads,
  zone nesting, the look of the sky, **and the F10 map drawings**). The briefing pictures are read at
  render time; an F10 drawing is seen **only in game**, and it slipped between those two nets on the
  Caucasus — missing outlines and unreadable labels held until a pilot reported them in flight.
