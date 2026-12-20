# AI mission-editing assistant — action catalogue

> **Audience**: Mission Makers driving their mission's editing with an AI (Claude) wired to the
> `veaf-mission-mcp` MCP server.
>
> 🇫🇷 [`AI_ASSISTANT_CATALOG.md`](AI_ASSISTANT_CATALOG.md)
>
> 📓 Technical doc (developers/integrators): [`developer/mission-editing-mcp.en.md`](../developer/mission-editing-mcp.en.md).

This page lists **everything you can ask the AI** to do today, in plain language. You don't need
to know the technical action names: you phrase your request, the AI picks the action.

> 🌱 **Living doc** — this catalogue grows with every new capability added to the MCP. The
> "frequency" column is an **estimate** of usage, to be adjusted with field feedback.

## Two editing levels (keep this in mind)

The AI can act in two places, and it changes what "survives":

- **The recipe (the source `mission.yaml`)** — the config file the VEAF tooling *builds* your
  mission from. Editing the recipe is **durable**: the next rebuild starts from the updated
  config. Prefer this level for anything configuration-related.
- **The built mission (the `.miz`)** — direct edits to the final mission file, **without a
  rebuild**. Fast and handy for a one-off tweak, but a rebuild from the recipe will **overwrite**
  those edits.

The actions marked "Folder or built" (listing, adding, changing or removing groups, units, routes, zones, drawings) accept both.
Given the mission **folder**, they write into `src/mission/`: the edit is **durable**, the rebuild keeps it.
Given the `.miz`, they edit it directly, and the rebuild overwrites it.

> 🛟 **Safety net**: before *every* change, the AI takes a **timestamped backup** of the file
> concerned. Nothing is overwritten without a copy. In a mission folder the copies go to
> `.veaf-backups/` at the folder's root — not into `src/`, which the build packs, nor into your
> commits (the directory ignores itself) — and only the last 20 of each file are kept.

## Frequency legend

| Icon | Estimated frequency |
|------|---------------------|
| 🔥 | Very frequent (every editing session) |
| ⭐ | Frequent |
| ◽ | Occasional |
| 🔧 | Advanced / rare |

## Complete index

| # | Action (in plain language) | Theme | Level | Freq. |
|---|-----------------------------|-------|-------|-------|
| 1 | [List the groups and zones already present](#list-groups-and-zones) | Mission state | Folder or built | 🔥 |
| 2 | [Inspect the units, their loadouts and their routes](#inspect-units) | Mission state | Folder or built | 🔥 |
| 3 | [List VEAF modules and their settings](#list-veaf-modules) | Mission state | Recipe | 🔥 |
| 4 | [Add a group (vehicles, ships, statics)](#add-a-group) | Order of battle | Folder or built | ⭐ |
| 5 | [Change an existing aircraft or vehicle](#change-a-unit) | Order of battle | Folder or built | ⭐ |
| 6 | [Move, rename or reconfigure a group](#change-a-group) | Order of battle | Folder or built | ⭐ |
| 7 | [Change a flight's route and what it does there](#change-a-route) | Order of battle | Folder or built | ⭐ |
| 8 | [Enable / disable / configure a module (recipe)](#configure-a-module-recipe) | Modules & settings | Recipe | ⭐ |
| 9 | [Enable / disable a module (built mission)](#enable-a-module-built) | Modules & settings | Built mission | ⭐ |
| 10 | [Change the log level](#log-level) | Modules & settings | Recipe + built | ◽ |
| 11 | [Enable / disable password security](#password-security) | Modules & settings | Recipe + built | ◽ |
| 12 | [Set a specific VEAF parameter](#veaf-parameter) | Modules & settings | Recipe + built | ◽ |
| 13 | [Add a circular trigger zone](#add-a-zone) | Zones & triggers | Folder or built | ◽ |
| 14 | [Change a zone (move, resize, polygon)](#change-a-zone) | Zones & triggers | Folder or built | ◽ |
| 15 | [Add a startup script to the mission](#startup-script) | Zones & triggers | Built mission | ◽ |
| 16 | [Draw on the F10 map](#draw-on-the-f10-map) | Zones & triggers | Folder or built | ◽ |
| 17 | [Search-and-replace text in scripts](#search-replace) | Advanced edits | Built mission | 🔧 |
| 18 | [List DCS unit types](#list-dcs-units) | Domain knowledge | — | ⭐ |
| 19 | [List VEAF aliases / shortcuts](#list-veaf-aliases) | Domain knowledge | — | ⭐ |
| 20 | [Explain the naming conventions](#naming-conventions) | Domain knowledge | — | ◽ |
| 21 | [Look up a VEAF module](#describe-module) | Domain knowledge | — | ◽ |
| 22 | [Check a group name](#check-group-name) | Domain knowledge | — | ◽ |
| 23 | [Create a full combat zone (one pass)](#create-combat-zone) | 🏗️ Composites | Recipe (folder) | 🔥 |
| 24 | [Create a full QRA (one pass)](#create-qra) | 🏗️ Composites | Recipe (folder) | 🔥 |
| 25 | [Create an on-demand CAP mission (one pass)](#create-cap) | 🏗️ Composites | Recipe (folder) | ⭐ |
| 26 | [Create a mission folder from scratch](#create-mission-folder) | 🏗️ Getting started | Folder | ⭐ |
| 27 | [Read the map (orientation)](#read-the-map) | 🗺️ Map & coordinates | — | ⭐ |
| 28 | [Convert coordinates (x/y ↔ lat/lon)](#convert-coordinates) | 🗺️ Map & coordinates | — | ◽ |
| 29 | [Place by real place name (geocoding)](#geocode) | 🗺️ Map & coordinates | — | ⭐ |
| 30 | [Validate a mission before build](#validate-mission) | 🏁 Validate & build | Folder | ⭐ |
| 31 | [Build the playable .miz](#build-mission) | 🏁 Validate & build | Folder | 🔥 |
| 32 | [Colour a base and enable its dynamic slots](#colour-base) | 🛫 Bases & airfields | Recipe (folder) | 🔥 |
| 33 | [Date the mission and set its start time](#mission-date) | 🕰️ Mission settings | Recipe + built | ⭐ |
| 34 | [Place a coalition's bullseye](#set-bullseye) | 🕰️ Mission settings | Recipe + built | ⭐ |
| 35 | [Write the briefing](#set-briefing) | 🕰️ Mission settings | Recipe + built | ⭐ |
| 36 | [Know the known limitations](#known-limitations) | Domain knowledge | — | ⭐ |
| 37 | [List a theatre's airfields](#list-airfields) | 🛫 Bases & airfields | — | ⭐ |
| 38 | [Place a complete FARP](#add-farp) | 🛫 Bases & airfields | Recipe + built | ⭐ |
| 39 | [Set the mission's weather](#set-weather) | 🕰️ Mission settings | Recipe + built | ⭐ |
| 40 | [Place a complete carrier group](#add-carrier) | 🛫 Bases & airfields | Recipe + built | ◽ |
| 41 | [Embed a sound in the mission](#add-sound) | Zones & triggers | Recipe + built | ◽ |
| 42 | [Give the bases their real radio frequencies](#airfield-channels) | 🛫 Bases & airfields | Recipe (folder) | ⭐ |
| 43 | [Know the ground elevation and terrain masking](#terrain-elevation) | 🗺️ Map & coordinates | — | ⭐ |
| 44 | [List an aircraft's default loadouts](#list-payloads) | Domain knowledge | — | ⭐ |
| 45 | [Complete the statics placed without a shape](#repair-static-shapes) | 🏁 Validate & build | Recipe + built | ◽ |
| 46 | [Create an operation (chained zones)](#create-operation) | 🏗️ Composites | Recipe (folder) | ◽ |
| 47 | [Add a picture to the briefing](#briefing-picture) | 🕰️ Mission settings | Recipe + built | ◽ |
| 48 | [Read where a campaign stands](#campaign-status) | 🎖️ Campaign | Campaign (folder) | ⭐ |
| 49 | [Apply a flown campaign mission](#campaign-apply) | 🎖️ Campaign | Campaign (folder) | ⭐ |
| 50 | [Prepare a campaign's next mission](#campaign-next) | 🎖️ Campaign | Campaign (folder) | ⭐ |
| 51 | [Write the campaign briefing](#campaign-briefing) | 🎖️ Campaign | Campaign (folder) | ⭐ |
| 52 | [Build a whole mission, from the questions to the briefing](#build-whole-mission) | 🏗️ Getting started | Folder | ⭐ |
| 53 | [Read and edit the mission folder's files](#mission-files) | Modules & settings | Recipe | ⭐ |
| 54 | [Make a mission's briefing (PPTX, maps, DCS pictures)](#mission-briefing) | 🕰️ Mission settings | Folder (built) | ⭐ |
| 55 | [Write the players' flight plan](#set-route) | 🕰️ Mission settings | Recipe (folder) | ⭐ |
| 56 | [Announce the mission (poster, calendar banner, Discord post)](#mission-promotion) | 🕰️ Mission settings | Folder (built) | ⭐ |
| 57 | [Also build the training versions, one per role](#training-versions) | 🏁 Validate & build | Recipe (folder) | ⭐ |
| 58 | [Build a persistent campaign end to end](#build-persistent-campaign) | 🎖️ Persistent campaign | Campaign (folder) | ⭐ |
| 59 | [Start a campaign](#campaign-init) | 🎖️ Campaign | Campaign (folder) | ⭐ |
| 60 | [Check a campaign](#campaign-validate) | 🎖️ Campaign | Campaign (folder) | ⭐ |
| 61 | [Know which aircraft an airfield can offer](#airfield-aircraft) | 🛫 Bases & airfields | Recipe (folder) | ⭐ |
| 62 | [Create a player slot](#add-a-player-slot) | Order of battle | Folder or built | ⭐ |
| 63 | [Put a flight on the ramp](#add-a-flight) | Order of battle | Folder or built | ⭐ |
| 64 | [Remove a group](#remove-a-group) | Order of battle | Folder or built | ◽ |
| 65 | [Check the built mission](#inspect-built) | 🏁 Validate & build | Built mission | ⭐ |
| 66 | [Check in DCS what the tools cannot see](#dcs-checks) | 🏁 Validate & build | — | ◽ |
| 67 | [Force mission options on the players](#forced-options) | 🕰️ Mission settings | Recipe (folder) | ◽ |

---

## 🧠 Domain knowledge (the AI knows DCS + VEAF)

*The AI leans on these to pick the right unit types, name groups correctly and configure modules
— so you don't have to know the technical details. They read from VEAF's canonical
(generated / vendored) data, so they're always current. You can also query them directly.*

### List DCS unit types {#list-dcs-units}

*Knowledge · ⭐* — DCS unit types (filter by category or name), from the DCS database shipped
with the tools.

> 💬 *"Which Russian fighters are available?"* · *"Show me the DCS SAMs."*

Every weapon and radar carries its range as DCS gives it (the Mission Editor's circles): enough to
check that a battery does not reach an enemy base.

### List an aircraft's default loadouts {#list-payloads}

*Knowledge · ⭐* — The loadouts the Mission Editor offers an AI aircraft, by name (« R-40T*2,R-33*4 »
for a MiG-31). The assistant can then arm a flight, a QRA or a CAP by that name, without copying the
weapons one by one.

> 💬 *"Arm the QRA MiG-31s with their R-33 loadout."*

### List VEAF aliases / shortcuts {#list-veaf-aliases}

*Knowledge · ⭐* — The VEAF alias vocabulary (`shilka`, `sa8`, …) for spawning units and composite
groups (SAM sites, convoys), and the `-samLR`, `-armor`… shortcuts with the range of each
parameter they draw at random (`defense`, `armor`, `size`).

> 💬 *"What's the alias for a Shilka?"* · *"List the ready-made SAM groups."*

### Explain the naming conventions {#naming-conventions}

*Knowledge · ◽* — The reserved naming patterns (combat zone, `veafSpawn-`, `#command`,
interpreter…) the AI must respect so it doesn't break a mission.

> 💬 *"Why does my group vanish at start?"* (the AI checks the conventions)

### Look up a VEAF module {#describe-module}

*Knowledge · ◽* — Confirms a module exists, points to its doc page, and says whether it's enabled
in a given mission.

> 💬 *"How is the QRA module configured?"*

### Check a group name {#check-group-name}

*Knowledge · ◽* — Checks that a group name doesn't fall into a reserved pattern
(`veafSpawn-`/`OnDemand-` prefixes, `#command`/interpreter markers, QRA syntax…) and, against a
given mission, warns about the **combat-zone capture trap**. The AI uses it before adding a group
and relays any warning to you.

> 💬 *"Could this group name cause a problem?"*

### Know the known limitations {#known-limitations}

*Knowledge · ⭐* — Read before building a mission. For the installed veaf-tools version: what the
tools cannot do yet (and how to do without), and the DCS behaviours that raise no error and are
wrong anyway — a late-activated group visible to scripts, a `start_time` that does not delay an
aircraft, a SAM without early-warning radar permanently lit… A fixed limitation is no longer
returned from the version that fixes it.

> 💬 *"Read the known limitations before you start."*

---

## 🏗️ Getting started — a mission from scratch

*Before anything else: start from an **empty folder** and get a ready-to-use VEAF mission folder.
The AI downloads the VEAF tools from GitHub, installs them into the folder, and lays down the
default files for the chosen template.*

### Create a mission folder from scratch {#create-mission-folder}

*Folder · ⭐* — In one call, on an **empty folder**: the AI fetches the latest VEAF tools (updater +
`veaf-tools`) from the GitHub release, installs them, then prepares the folder with the chosen
template. This is **step 0** before adding combat zones, QRAs, etc. The AI **asks which template**
first:

- `minimal` — infrastructure + core modules;
- `standard` — the everyday set (recommended);
- `full` — everything, advanced config as commented examples.

You can also name the **theatre** (Caucasus, …): the AI then generates a blank mission for that map
directly, ready for combat zones / QRAs — **with no DCS round-trip**.

> 💬 *"Create a new VEAF mission on Caucasus in this folder."* (the AI asks for the template +
> theatre, then installs and generates everything)

### Build a whole mission, from the questions to the briefing {#build-whole-mission}

*Folder · ⭐* — Saying "create a mission" is enough.
The AI asks which of the three kinds you want, then loads the VEAF instructions that describe it end to end: the questions to ask, the design rules, the build order.

- **Objective mission, played in one session** — a package, objectives, a threat, a way home.
  The AI proposes a scenario, proposes others as long as you want, and writes nothing before you have approved one; then it builds the mission and its briefing.
- **Open Training** — a VEAF training mission on a whole map: airfields, support, air defence, graded training zones, combat zones, QRA.
- **Persistent campaign** — one mission that runs for weeks on a server, its front moving on its own ([below](#build-persistent-campaign)).

These instructions ship with the tools: nothing to paste, nothing to fetch.

> 💬 *"Create a mission."* · *"Create an Open Training on Syria."* · *"An objective mission for four F-16s on the Caucasus, one hour of play."*

## 🎖️ Multi-mission campaign

*A [campaign](CAMPAIGN.en.md) flown mission after mission, each mission starting from what the last one left.
The AI runs the loop: read the situation, apply the mission flown, prepare the next one, then design it with the other actions.*

### Read where a campaign stands {#campaign-status}

*Campaign (folder) · ⭐* — The missions flown, each zone's owner and garrison strength, both sides' reserves, the objectives met or not, and what changed in the last mission.
This is what the AI decides the enemy's intent for the next turn from.

> 💬 *"Where does the Caucasus campaign stand? What will red try next?"*

### Apply a flown campaign mission {#campaign-apply}

*Campaign (folder) · ⭐* — Once the mission is flown and its state file fetched from the server, the AI merges it into the campaign, plays the turn between missions (reserves, repairs, counter-attacks) and says what changed.
It also writes the mission's debriefing, and can tell it as a story for the squadron.
A file already applied, from another campaign, or skipping a mission is refused without writing anything.

> 💬 *"Here is mission 3's state file, apply it."*

### Prepare a campaign's next mission {#campaign-next}

*Campaign (folder) · ⭐* — The AI prepares the next mission's folder from the state: each base to its owner with its dynamic slots, the garrisons with their losses, the campaign module turned on.
It gets the factual part of the strategic briefing in French and English — already the briefing of a new mission folder — then designs the mission on top and writes the narrative part.
One mission, no weather variant: date, time and weather are fixed in the mission, the date moving on with the campaign and the ground staying visible; the AI adjusts date and time to the story ([details](CAMPAIGN.en.md#mission-conditions)).

> 💬 *"Prepare mission 4: red counter-attacks at Senaki."*

### Write the campaign briefing {#campaign-briefing}

*Campaign (folder) · ⭐* — The AI writes the campaign's situation brief in `briefing.yaml` — political, economic and military situation, mission and intent, objectives, concept of operations by phase, rules of engagement, the mission's tasks — and the tools turn it into a PPTX after the VEAF briefing template, with the strategic map, the intelligence on the enemy and an annex of the rules.
The enemy stays mysterious: never a strength, only intelligence of uneven reliability, and fixed sites named once known.
After each mission, the AI rewrites the coming mission's page from the debriefing.
Once the mission is built, the tools also write its [mission briefing](CAMPAIGN.en.md#mission-briefing) — ATO, tactical map, one zoom per objective, frequencies —, read from the mission itself.

> 💬 *"Write the campaign briefing: red has crossed the Inguri, the coalition has three missions to retake Senaki."*

### Start a campaign {#campaign-init}

*Campaign (folder) · ⭐* — In two steps.
First the AI lays down, in an empty folder, the example shipped with the tools — persistent (the Georgian front) or multi-mission —, to rewrite it for your campaign.
Then, once `campaign.yaml` is clean, it starts the campaign: it draws its starting state, which the first mission starts from.
It never overwrites a `campaign.yaml` nor a campaign already started.

> 💬 *"Start from the persistent campaign example, in Documents\VEAF\Campaigns\Levant."*

### Check a campaign {#campaign-validate}

*Campaign (folder) · ⭐* — What `campaign validate` does: `campaign.yaml`, the state, `briefing.yaml` and the template mission (AWACS and tankers declared, a radio plan of the right theatre, long-range SAMs).
The AI gets the list of errors and warnings, and fixes until none is left.

> 💬 *"Check the campaign and fix what is wrong."*

## 🎖️ Persistent campaign

*A [persistent campaign](PERSISTENT_CAMPAIGN.en.md): one mission that runs for weeks on a server, zones that change hands, a front that moves on its own, a save.
The AI builds it end to end with the actions above; the campaign page says [what to tell it, step by step](PERSISTENT_CAMPAIGN.en.md#with-an-ai).*

### Build a persistent campaign end to end {#build-persistent-campaign}

*Campaign (folder) · ⭐* — The AI loads the VEAF instructions for the persistent campaign, shipped with the tools, and asks its questions one at a time: the map and the era, your side, the front and its zones, the factories and depots, the SAMs.
It starts from the shipped example, writes `campaign.yaml`, prepares the template mission with its AWACS and its two tankers, checks until no warning is left, writes the briefing's axes of effort, then prepares and builds the mission.
It hands you the `.miz` to put on the server, the theatre dossier and the kneeboard pages for the pilots, and what the server must have.

> 💬 *"Create a persistent campaign on Syria: blue holds the coast, red the inland."* · *"Add a zone at Hama to the campaign, and rebuild the mission."* · *"The pilots find the enemy too passive: what can we tune?"*

## 🗺️ Map & coordinates

*Orient and convert without launching DCS. DCS theatres are the real world projected: the AI can
convert between DCS local coordinates (x/y) and lat/long.*

### Read the map {#read-the-map}

*Orientation · ⭐* — The AI reads the **theatre**, per-coalition **bullseyes**, and existing zones/groups as reference points, each with its position (and each group its size), to place things relative to known anchors.

> 💬 *"Which theatre is this? Show me the bullseyes and existing zones."*

### Convert coordinates {#convert-coordinates}

*Conversion · ◽* — Converts a position between **DCS x/y** and **lat/long** for the mission's
theatre (the AI reads the theatre; you supply nothing else).

> 💬 *"What's x=-291000 y=617000 in lat/long?"*

### Place by real place name {#geocode}

*Geocoding · ⭐* — DCS theatres are the real world: the AI resolves a **place name** ("Batumi",
"Kobuleti airport"), optionally offset ("10 km north of X"), to DCS coordinates. Via OpenStreetMap
by default (free); Google Maps if a key is configured. **Approximate result** (DCS terrain
approximates reality): the AI always shows the resolved point for you to confirm. **Named** places
work; vague terrain ("the woods") does not.

> 💬 *"Put a SAM 15 km south-east of Batumi airport."* (the AI geocodes, offsets, then places)

### Know the ground elevation and terrain masking {#terrain-elevation}

*Ground elevation · ⭐* — With no DCS running, the AI gives the **ground height** under a target (for
the briefing), the **highest ground** along each leg of a route (the floor of a low-level ingress),
**how much of each leg a SAM sees** over the terrain, and the top of each 10 km square of the F10
grid. **Terrain only**: no buildings, pylons or trees, and a measured margin to add, which the AI
reminds you of.
The grids of the theatres VEAF has swept are downloaded on first use, with no DCS ([list](https://github.com/VEAF/VEAF-Mission-Creation-Tools/releases/tag/terrain-data)).
Another theatre must first be swept **once** in DCS (`.\veaf-tools.exe dcs terrain-sweep Caucasus`, under three minutes); without it, the AI offers you the command.

> 💬 *"Does my low-level route stay under the Damascus SA-6's coverage?"*

## 🏁 Validate & build

*The last step: from recipe to a playable `.miz`, without leaving the assistant.*

### Validate a mission {#validate-mission}

*Folder · ⭐* — Checks the folder before build (config, modules, references) and lists errors and
warnings. Do this before building.

> 💬 *"Check my mission is OK before building it."*

### Complete the statics placed without a shape {#repair-static-shapes}

*Recipe + built · ◽* — A static placed by a tool before 6.26 can lack the shape (`shape_name`) the
editor writes; DCS refuses some types without it and the object never exists. Validation lists them,
this action completes them all at once.

> 💬 *"Validation complains about shape_name: fix them."*

### Build the playable .miz {#build-mission}

*Folder · 🔥* — Builds the folder into a `.miz` ready to play in DCS (runs `veaf-tools mission build`). The
payoff: empty folder → content → **playable mission**.

> 💬 *"Build the mission."* · *"Build the local test version."*

### Check the built mission {#inspect-built}

*Built mission · ⭐* — What the `.miz` really holds after the build, in one answer: each airbase, FARP and ship with its side, its dynamic slots and the aircraft linked to a template; the presets of each radio, per aircraft type; the bullseyes; the time and weather of the mission and of each variant; the tankers and AWACS with their frequency and TACAN.
Counters (presets injected, routes, dead warehouse links, variants) make a zero stand out.
Nothing is changed.

> 💬 *"Check the built mission: are the dynamic slots and the presets there?"*

### Check in DCS what the tools cannot see {#dcs-checks}

*Offer · ◽* — Two checks need DCS, and the AI never runs them itself: it gives you the command and what it will do, and you decide.

- Once the mission is built: find the ground vehicles standing in trees or buildings (`.\veaf-tools.exe dcs clear-ground-check`).
- Before taking a map object (a bridge, a building) as a combat zone objective: find its DCS id, which exists only inside the game (`.\veaf-tools.exe dcs scenery-objects`).

> 💬 *"Could my tanks be standing in the forest?"* · *"I want the Gori bridge as an objective."*

### Also build the training versions, one per role {#training-versions}

*Recipe (folder) · ⭐* — So that pilots train **before** the mission night, on the same setting, without finding out in advance what the briefing does not announce.
The AI proposes a classification of the mission (enemy CAP, QRA, long-range SAMs, A2G targets, the SAMs protecting them), checks it against the briefing — what the briefing states stays fixed, what it describes vaguely is drawn again at every launch —, shows it to you, then writes it.
The next build produces, beside the night's mission, one version per role (`_TRAINING_A2G`, `_TRAINING_CAP`, `_TRAINING_SEAD`) and a common one (`_TRAINING_ALL`), with the same briefing.
The mission briefing gets one page per version.
The details: [Training versions, one per role](TRAINING_VERSIONS.en.md).

> 💬 *"Also build the training versions of this mission."* · *"Make a SEAD version so we can train on Thursday."*

## 🏗️ Composites — create a full feature (one pass)

*The core goal: from a single request, the AI lays down a whole VEAF feature across **both worlds**
(source `src/mission` + `mission.yaml`) of a **mission folder**. Durable: a later `veaf-tools mission build`
produces the `.miz`.*

### Create a full combat zone {#create-combat-zone}

*Recipe (folder) · 🔥* — In one call: the trigger zone, the groups placed inside it (auto-named so
the zone captures them) **and** the `COMBATZONE` block in `mission.yaml`. You describe, the AI
assembles. The AI can also make the zone **spawn predefined VEAF groups** on activation (SAM sites,
convoys…) instead of hard-placing units.

> 💬 *"Create a “North” combat zone with two enemy armor groups."*

### Create a full QRA {#create-qra}

*Recipe (folder) · 🔥* — In one call: the protected zone, the **Late-Activation** interceptors (on
the right coalition) **and** the `QRA` definition in `mission.yaml` (referencing the groups by
exact name). You name the aircraft, the AI picks the type and assembles. The interceptors take off by default from the runway of their side's airfield nearest the zone (airborne only if you ask), fuelled.
Give them a loadout, or ask for it to be copied from a `veafSpawn-*` template — an unarmed interceptor intercepts nothing.

> 💬 *"Create a red QRA in Mirage 2000s over the North zone, armed like the Mirage veafSpawn template."*

### Create an on-demand CAP mission {#create-cap}

*Recipe (folder) · ⭐* — In one call: the `OnDemand-<name>` **Late-Activation** template group
**and** the `cap_missions` entry in `mission.yaml`. The template is created **airborne** and fuelled;
give it a second point and it flies a race-track between the two — without one it patrols nowhere.

> 💬 *"Create an on-demand CAP “Escort” with two F-15s."*

### Create an operation (chained zones) {#create-operation}

*Recipe (folder) · ◽* — Groups **combat zones already created** into an operation: activating it brings **all** its zones to life at once, and each task becomes the current objective once the ones it depends on are complete — an objective that must not exist before another is a chained zone instead.
Players start it from its F10 menu, or it starts with the mission.
The AI refuses a task that names no zone of the mission.

> 💬 *"Make an operation Thunder: CZ-Alpha first, then CZ-Bravo once Alpha has fallen."*

## 🛫 Bases & airfields

### Colour a base and enable its dynamic slots {#colour-base}

*Recipe (folder) · 🔥* — Assign an airfield to a coalition (blue / red / neutral). A base's colour
is **not** changed by placing a unit nearby: just say "Mezzeh is blue" and the assistant colours the
airfield **durably**, then **enables its Dynamic Spawn slots**, filling its warehouse with the
coalition's dynamic aircraft at build time. For a base that must offer **no** slot (an enemy
base, say), say so: the colour changes and the slots stay closed.

> 💬 *"Make Mezzeh blue."* · *"Turn Stendal red, with no dynamic slots."*

### List a theatre's airfields {#list-airfields}

*Read · ⭐* — A map's bases, with their exact name, their DCS number and their position: enough to
choose which bases to colour, or to place something near one of them, without guessing a name.
Works before a mission exists too, by naming the map.

> 💬 *"Which bases are there in East Germany on GermanyCW?"*

### Know which aircraft an airfield can offer {#airfield-aircraft}

*Read · ⭐* — The aircraft an airfield can offer as dynamic slots, with the **exact name the build expects** (`F-16C_50`, not `F-16C`; `AV8BNA`, not `AV-8B`). The AI reads the template catalogue the build injects, keeps the mission's era, and keeps only what the base can park: a helipad-only base offers helicopters only. The build stocks a base of its side with all of them, unless `src/warehouses.yaml` gives an `aircrafts:` list for it, which replaces them. A neutral base offers none until it has a side: the answer says so.

> 💬 *"Which aircraft can Ramat David offer?"*

### Give the bases their real radio frequencies {#airfield-channels}

*Recipe (folder) · ⭐* — A radio holds about twenty channels, a map has dozens of airfields: a choice
has to be made. The AI reads the mission, lists the bases each side holds (those with slots first,
red ones included), with the frequencies and TACAN **DCS gives them** — the ones the pilot sees on
the F10 view — and proposes which to put in the radio plan. It only writes the ones you choose, and
refuses to invent a frequency: a base DCS does not declare gets no channel. The tactical and flight
channels do not move.

> 💬 *"Which bases deserve a radio channel in my mission?"* · *"Put Batumi, Kutaisi and Vaziani in the radio plan."*

### Place a complete FARP {#add-farp}

*Recipe + built · ⭐* — A FARP that actually serves: the heliport, its radio frequency, its callsign,
and the warehouse that lets helicopters refuel and rearm there. Placing the "FARP" object alone is
not enough: nobody can use it.

> 💬 *"Place a blue FARP at Fulda, on 127.5 MHz."*

### Place a complete carrier group {#add-carrier}

*Recipe + built · ◽* — A carrier ready for flight operations: the ship (and its escorts) steaming on a
heading at a speed, its radio, its **TACAN**, its **ICLS**, and on an arrested-landing deck its
**Link 4** with **ACLS**; the recovery tanker and rescue helicopter the `CARRIER` module looks for under
the exact names `<carrier> S3B-Tanker` and `<carrier> Pedro`; and the ship's warehouse, which the build
then stocks. Deck slots are then placed like a [flight on the ramp](#add-a-flight), with a **deck**
start.

> 💬 *"Place a blue carrier group off Batumi, heading 270, TACAN 74X, ICLS 7."*
> 💬 *"Put four F/A-18C slots on the Stennis deck, cold start."*

Worth knowing: the build stocks a deck only with the aircraft that can both **take off from and land
on** that ship, by DCS's own data — an F-14 on the Stennis, not on the Tarawa; a Harrier and the
helicopters on both. An aircraft list written by hand in `warehouses.yaml` is still obeyed as written.
Remember to switch the `CARRIER` module on.

## 🕰️ Mission settings

### Date the mission and set its start time {#mission-date}

*Recipe + built · ⭐* — The date and the start time, like the editor's time panel. A mission created
from scratch is dated 2016; a Cold War mission wants 1980. The time is the theatre's, the one DCS
shows. The weather variants of `versions.yaml` can still set their own, variant by variant.

> 💬 *"Date the mission 1 June 1980, starting at 09:30."*

### Place a coalition's bullseye {#set-bullseye}

*Recipe + built · ⭐* — A coalition's bullseye. The build takes each flight plan's BULLSEYE waypoint
from it, and the VEAF scripts announce positions relative to it: place it early, on a known landmark.

> 💬 *"Put the blue bullseye on Point Alpha, in the Fulda Gap."*

### Write the players' flight plan {#set-route}

*Recipe (folder) · ⭐* — The route the players' aircraft carry, in one call: the points in order (place or coordinates), each set on the ground, the names checked — two places with one name cannot be told apart in the cockpit or the briefing, while the same name at the same place is a return to the departure point (HOME, IP, TGT, HOME) — and the plan that gives them to the chosen aircraft.
It returns each leg's magnetic heading and distance, for the briefing and the F10 labels, and names any plan of the file that would still win over it.

> 💬 *"Lion's route: feet wet off Anaklia, push, IP, the depot, egress, feet dry."*

### Write the briefing {#set-briefing}

*Recipe + built · ⭐* — The mission's name, the situation and each coalition's task; only the texts
given change. A mission saved by the editor keeps these texts in its dictionary: the assistant writes
them where the mission already keeps them. `${METAR}` and the other briefing variables are replaced
at build, variant by variant.

> 💬 *"Write the situation: Central Europe, June 1980. Blue task: hold the Fulda Gap."*

### Set the mission's weather {#set-weather}

*Recipe + built · ⭐* — Clouds, wind, temperature, visibility, rain, fog, or a whole METAR. A mission
created from scratch has its clouds on the ground: this is where to fix it. The weather variants of
`versions.yaml` still override it, variant by variant.
The wind asked for is the one pilots will meet 10 m above the departure airfield (or an airfield you name): the tool sets DCS to get it, and the AI gives you the simulated wind by layer, with a warning when helicopters meet more than 20 kt in the first 600 metres.

> 💬 *"Broken clouds at 1,500 m, 12 °C, westerly wind at 10 knots."*

### Force mission options on the players {#forced-options}

*Recipe (folder) · ◽* — The editor's "Mission options" panel: the options DCS enforces on every player whatever their own settings — labels, F10 view, external views, F10 marks, wake turbulence, G-effects, civil traffic…
Only the options given change; the build writes them into the mission.

> 💬 *"No labels, F10 view limited to my aircraft, no external views."*

---

## 🔥 Mission state

*The AI looks at what exists before acting — just like you open the DCS editor outliner before
adding something.*

### List the groups and zones {#list-groups-and-zones}

*Folder or built mission · 🔥* — The AI lists the groups (name, coalition, country, category) and trigger
zones (name, position, radius) present in the mission.

> 💬 *"What groups are in my mission?"*
> 💬 *"List the trigger zones for me."*

### Inspect the units, their loadouts and their routes {#inspect-units}

*Folder or built mission · 🔥* — A deeper level of detail than the group list. For every aircraft or vehicle the AI
gives you its **type**, its **AI skill**, its **livery**, its **callsign**, its side number, position,
heading, fuel — and its **loadout, pylon by pylon**. Per group: its task, its radio frequency, whether
it is hidden, whether it starts engines-off or late-activated, and its **full route** with the tasks
at each waypoint.

This is what to read **before asking for a change**: to alter a loadout the AI first has to see the
one that is there, and on which stations.

> 💬 *"What is Colt flight carrying, and on which pylons?"*
> 💬 *"Show me Enfield's route and what it is meant to do at each waypoint."*

> ⚠️ **On a big mission, say what you are after.** An adopted mission (a Foothold, say) holds hundreds
> of groups — megabytes of detail — so ask for one flight by name ("Colt" is enough), a coalition or a
> category. Say so if you do not care about the routes; it shortens the answer a lot.

### List VEAF modules {#list-veaf-modules}

*Recipe · 🔥* — The AI reads the source config and tells you which VEAF modules are enabled,
disabled, or configured (with their settings).

> 💬 *"What's enabled in my mission?"*
> 💬 *"Is CTLD active?"* (its settings live in `ctld-config.yaml`)

---

## ⭐ Order of battle

### Add a group {#add-a-group}

*Folder or built mission · ⭐* — The AI inserts a group of vehicles, ships or statics: the units (you say what and how
many), a position, and optionally a route (with a looping patrol). Adding twice creates two
groups — like two placements in the editor. The AI **names the group correctly itself** from your
intent: attached to a combat zone (zone-name prefix), **Late Activation** for a QRA, or a spawn
template (`veafSpawn-`).
It also sets the **AI skill** of the units (Average to Excellent, or Random), the level of the opposition you chose; a combat zone takes it too.
A static placed where the clear-ground data says the ground is not clear is not moved, but the AI is told where the nearest clear spot is.

> 💬 *"Add a section of 3 T-72s patrolling around this point."*
> 💬 *"Put two armor groups in the North combat zone."*
> 💬 *"Place Su-27 interceptors in Late Activation for the QRA."*

### Create a player slot {#add-a-player-slot}

*Folder or built mission · ⭐* — The AI creates a **flyable slot**: the one thing needed before anybody can fly
a mission built from scratch. You give the aircraft, a position, and the start type — **airborne**
(altitude, speed, heading) or **on the ground** cold/hot (there you supply the parking spot). A ground
start with no spot is **refused** rather than guessed: parking spots are data captured in DCS, not
invented. The AI writes the right start waypoint pair for you and sets the group radio.

> 💬 *"Add an A-10C slot on parking 43 at Kobuleti, cold start."*
> 💬 *"Put an F-16 slot airborne at 15,000 ft over the zone."*

As in the editor, the slot gets a **callsign** (Enfield, Springfield… ; a number for an Eastern
country), an **onboard number** no other aircraft of the mission carries, and the **countermeasures**
(chaff and flare) the editor gives that type — an airborne slot cannot rearm.

One thing to know: a slot is **Client** skill (playable in single-player too) and is **never** a
dynamic-spawn template — that setting, left on, is exactly what makes a slot sit in the file but not
appear in the slot list.

### Put a flight on the ramp {#add-a-flight}

*Folder or built mission · ⭐* — The AI places a **flight** (one or more aircraft) on the parking stands of an
airfield you **name** — it picks the free stands itself, so you never need their numbers. It takes the
stands nearest the runway, skips the ones already taken, and **refuses** if a requested stand is
occupied (telling you which group holds it) or the airfield has no real aircraft stand. Start cold or
hot on the ramp, from the runway, airborne, or **on the deck** of a carrier ([carrier
group](#add-carrier)) — an aircraft that cannot use that deck is refused. Each aircraft gets its
countermeasures, a callsign (Texaco for a tanker, Overlord for an AWACS) and an onboard number unique in
the mission.

> 💬 *"Put a two-ship of F-16s on the ramp at Kobuleti."*
> 💬 *"Add four Su-25s at Batumi parking, engines hot."*
> 💬 *"Scramble a flight of F-15s from Incirlik's runway."*

Aircraft are **AI by default** — handy for traffic or targets. An AI flight does **not** appear in the
"Choice of role" screen (which lists only playable slots): to spawn into it and fly it, ask explicitly
for **player slots**. The airfield must have been **captured** first (parking data); otherwise the AI
tells you rather than guessing.

### Change an existing aircraft or vehicle {#change-a-unit}

*Folder or built mission · ⭐* — Change what is **already** in the mission, unit by unit: its **loadout**
(pylon by pylon), its **countermeasures** (chaff and flare), its **AI level**, its **livery**, its **heading**, its **callsign** and its
**onboard number**, its **name**, its **position**. You give the heading in degrees, the AI converts it. Only the settings you ask
for change, and the AI tells you what was there before.

> 💬 *"Give Colt flight an air-to-ground loadout."*
> 💬 *"Take the bombs off pylon 4 of Colt 1-1-1."*
> 💬 *"Set this MiG to Excellent and point it at 270."*
> 💬 *"Rename this flight's callsign to Colt 2-3."*

Three things worth knowing, because each one saves a surprise:

- **The AI has to look first** ([inspect the units](#inspect-units)): it addresses the unit by its
  **exact** name, so an edit can never land on the wrong group.
- **A livery and a weapon cannot be checked** by the tool: DCS shows the default skin, or drops a
  weapon the airframe cannot carry, **without saying so**. The AI will remind you; verify it in the
  editor.
- **Turning an AI unit into a player slot is refused** (and the reverse too): that is not a skill
  level but a multiplayer slot, which would appear in — or vanish from — the list of available
  places.

### Move, rename or reconfigure a group {#change-a-group}

*Folder or built mission · ⭐* — Act on a **whole** group: **move** it, **rename** it, change its **radio
frequency**, put it in **Late Activation**, **hide** it or leave it with **engines off**.

> 💬 *"Move that SAM battery 5 km east."*
> 💬 *"Rename this group to the VEAF convention."*
> 💬 *"Put this flight in Late Activation, engines off."*
> 💬 *"Set this flight's frequency to 305 AM."*

The move is the part that needed the most care, and here is why:

- **A group is not a point.** It is units in a formation, plus possibly a route. The tool moves
  **every unit, every waypoint and the group's anchor** by the same vector: otherwise the formation
  shears, or the route detaches from the units — and neither shows until somebody flies it.
- **A bearing and a distance are computed on the globe**, with the same machinery as placing by a
  real-world place name, not by adding metres to a coordinate.
- ⚠️ **The terrain at the destination cannot be checked** at build time: a ground group can end up in
  the water or on a slope with nothing to say so. That is also why *runtime* placement (a VEAF spawn)
  is the thing that knows how to avoid villages and forests. Verify it in the editor.

Two useful refusals: **renaming onto a name already taken** is blocked (two groups sharing a name
make every later edit ambiguous), and so is **a name that triggers a reserved VEAF convention** — for
instance prefixing a group with a combat zone's name, which makes it *vanish at mission start*. If
that is exactly your intent, the AI can go through by saying so explicitly. Finally, **the frequency
is checked against what the aircraft can actually tune**: out of range, the DCS editor would refuse to
save the mission.

### Remove a group {#remove-a-group}

*Folder or built mission · ◽* — The AI removes a group from the mission, named by its **exact** name.
It renumbers the remaining groups: a block deleted by hand leaves a list with a hole in it, which loads but makes the build fail.
It does not refuse because of references, but it **names** what would break silently: a combat zone capturing the group by its prefix, an escort task aimed at it, a `mission.yaml` `ASSETS` entry naming it.
If several groups share the name, it refuses and gives you their ids.

> 💬 *"Remove the group CZ-Alpha-ARMOR-2."*

### Change a flight's route and what it does there {#change-a-route}

*Folder or built mission · ⭐* — Add, insert, remove or reorder a **waypoint**, change its altitude, speed, name
or type — and above all give it a **task**: orbit, attack a group, bomb a point, engage the targets in
a zone, land, set a frequency, or loop the route back on itself. For a **support flight**: refuel others
(`tanker`), act as AWACS, turn on a **TACAN** (channel, X/Y mode, callsign), enable the datalink (EPLRS),
carry unlimited fuel, or **escort** another group named by its name. For a **radio beacon**: a unit
that **plays a sound** in a loop on its frequency, which a helicopter homes on with its direction
finder ([embed the sound](#add-sound) first, and set the frequency just before).
For a **convoy**, each waypoint can follow the **roads** or drive straight across.

> 💬 *"Add a waypoint after the third, at 20,000 feet."*
> 💬 *"Have this tanker orbit a race-track at 20,000 feet, 300 knots."*
> 💬 *"Put an attack task on that group at waypoint 3."*
> 💬 *"Loop the patrol from the last waypoint back to the second."*
> 💬 *"Make Texaco a tanker, TACAN 30Y callsign TXO, unlimited fuel."*
> 💬 *"Have the two F-15s escort Texaco."*
> 💬 *"Make this truck a beacon on 31 MHz FM playing beacon.ogg in a loop."*
> 💬 *"Have the convoy follow the road up to the third waypoint."*

Three things worth knowing:

- **You speak feet and knots**, the tool converts (the mission file itself is in metres and metres per
  second). Answers give you both.
- **Tasks are a closed list**, each with its parameters checked. That is deliberate: a made-up task is
  accepted by the file, **ignored by DCS**, and you only find out in flight when the aircraft does
  nothing. If a task you need is missing, it can be added — on request, never at random.
- **DCS refuses to save a mission whose route has no waypoint with a locked time.** Removing or
  reordering can take out the only locked one: the tool re-locks one and tells you.

### Change a zone: move it, resize it, fit it to the terrain {#change-a-zone}

*Folder or built mission · ◽* — A VEAF combat zone **is** a trigger zone. Until now, adjusting one meant deleting
it and building it again; now it moves, resizes, gets renamed, changes shape, can **follow a carrier**,
or go away.

> 💬 *"Shift the combat zone 3 km north."*
> 💬 *"Have this zone follow the ridge line rather than a circle."*
> 💬 *"Make the QRA zone bigger."*
> 💬 *"Attach this zone to the Stennis."*

- **A polygon zone follows the terrain**: you give three points or more. The VEAF runtime handles any
  polygon — but the DCS editor only **draws** 4-point quads, so beyond that the tool warns you and it
  needs one check in the editor.
- **Moving a polygon zone carries its shape** (otherwise the zone would cover terrain nobody chose).
- ⚠️ **Renaming a zone does not update what references it**: the combat zone's `mission.yaml` entry and
  its groups' name prefix need doing by hand. The tool reminds you.

### Draw on the F10 map {#draw-on-the-f10-map}

*Folder or built mission · ◽* — A coordination line, an ingress corridor, a no-fly box, a label. **The reason to
do it here rather than in the editor**: a drawing made by hand is **lost** the moment the mission is
rebuilt from its folder, while one the AI places is part of the recipe.

> 💬 *"Draw the FSCL and label the ingress corridor on the F10 map."*
> 💬 *"Draw a no-fly box around Maykop."*
> 💬 *"Move that label 5 km south."*

- **The layer decides who sees the drawing** — red, blue, neutral, common, or the author's own — and it
  is never a default: a drawing on the wrong layer is invisible to those who need it and visible to
  those who should not see it.
- **Six shapes are available**: the line (two points or more, closed to outline an area), the
  rectangle, the text label, the circle (a radius), the oval (two axes and an angle), and the free-form
  filled polygon (three points or more). The arrow and the icon are still **refused** with a reason —
  an arrow's outline needs an in-game check, and an icon needs a file name from DCS's own icon set that
  nothing here lists — rather than a guess the editor would silently drop.

---

## ⭐ Modules & settings

### Read and edit the mission folder's files {#mission-files}

*Recipe · ⭐* — For an AI with no access to your files (Claude Desktop in chat mode): it reads and edits `mission.yaml` and the `src/*.yaml` files (presets, weather and time variants, waypoints, slots…) of the mission folder, and nothing else.
In a campaign folder, they are `campaign.yaml` and `briefing.yaml`.
It replaces one exact passage, after a backup; an edit that would leave the file unreadable is refused, and the file stays as it was.
It can also create one of these files when it does not exist yet, never overwrite one.
That is how it renames the mission or changes its era.

> 💬 *"Rename the mission helico_convoi_Montagnes."*

### Enable / disable / configure a module — recipe {#configure-a-module-recipe}

*Recipe · ⭐* — The AI edits the source config: it enables or disables a module (simple toggle),
or sets a full settings block (e.g. a combat zone with its zones, messages…). **Durable**:
survives a rebuild. Your comments in the file are preserved.

> 💬 *"Enable CTLD in my mission."*
> 💬 *"Add a combat zone “Alpha” with these settings…"*

### Enable / disable a module — built mission {#enable-a-module-built}

*Built mission · ⭐* — Toggles a module's activation directly in the already-built mission,
without a rebuild. Handy for a quick test (⚠️ overwritten on the next rebuild from the recipe).

> 💬 *"Quickly disable the SPAWN module in the .miz to test."*

### Change the log level {#log-level}

*Recipe + built · ◽* — Sets the VEAF logging level (error / warning / info / debug / trace). On
the **recipe** (durable) or the **built mission** (fast, overwritten on rebuild).

> 💬 *"Put the VEAF logs in debug (in the recipe)."*

### Enable / disable password security {#password-security}

*Recipe + built · ◽* — Enables or disables the VEAF security flag (the password required for
protected commands). On the **recipe** it also handles the **password hashes** (JTF / Mission
Master) — which the built mission does not.
You make a hash yourself, never the AI: `.\veaf-tools.exe mission password-hash` asks for the password with the input hidden and prints the hash to give it.
Outside the VEAF servers no pilot is known to the mission, so only a password opens the protected commands, and the one shipped with the tools is public: turn security off for a mission among friends, or set your own.

> 💬 *"Turn off password security on this test mission."*

### Set a specific VEAF parameter {#veaf-parameter}

*Recipe + built · ◽* — Sets a given VEAF configuration parameter to a value (recipe: the
`settings:` block → `veaf.config.<key>`; built: directly in `veaf-config.lua`).

> 💬 *"Set such-and-such VEAF parameter to this value."*

---

## ◽ Zones & triggers

### Add a circular trigger zone {#add-a-zone}

*Folder or built mission · ◽* — Inserts a named **circular** trigger zone (centre, radius). This is the
zone a VEAF combat zone references — combined with adding groups, it lets you lay down a full
combat zone.

> 💬 *"Create a “North” trigger zone of 3 km here."*

### Add a startup script to the mission {#startup-script}

*Built mission · ◽* — Adds a "mission start" trigger that runs a script — useful to outfit a
**vanilla or CTLD** mission with scripting without the DCS editor's Triggers tab (inline Lua, or
a `.lua` file embedded / loaded from disk).

> 💬 *"Run this bit of Lua at mission start."*
> 💬 *"Embed and load this .lua script at launch."*

### Embed a sound in the mission {#add-sound}

*Recipe + built · ◽* — Copies a sound (`.ogg` or `.wav`) into the mission and declares it, as the editor
does when you pick a file. It is what a unit needs before it can [play it](#change-a-route) — the radio
beacon of a helicopter zone, a distress signal. Embedding the same file twice reuses the first.

> 💬 *"Embed beacon.ogg and sos.ogg in the mission."*

### Add a picture to the briefing {#briefing-picture}

*Recipe + built · ◽* — Copies a picture (`.png` or `.jpg`) into the mission and adds it to a side's briefing (blue, red or neutral), after the pictures it already has — as the editor does when you pick a briefing picture.
Avoid putting the same picture on both sides: a player whose side the briefing does not know (a dynamic slot, for instance) would see it twice.

> 💬 *"Put map.jpg in the blue briefing."*

### Make a mission's briefing {#mission-briefing}

*Folder (built) · ⭐* — The AI writes the scenario's words (title, context, objectives, known threats, flow); the tool reads everything else in the built mission — date, weather, bullseye, flights, support, flight plan, the presets in the cockpits, each target's coordinates — and writes `docs/<mission>_briefing.pptx` on the VEAF template, an overview map and one zoom per objective in `docs/maps/`, and puts those maps in the DCS briefing (the players' side, and neutral).
No script: an AI with no command line on your PC (Claude Desktop in chat mode) does it too.
Build the mission first, and run it again after every change: it replaces its own pictures.
The PPTX imports into Google Slides. `docs/<mission>_briefing.pdf` is written beside it — the same pages, maps and words with a layout of its own, no PowerPoint or other program needed on your PC. The tool also warns the AI when a waypoint number of its text does not match the route, and when its French text lacks its accents.
OpenStreetMap background, or OpenTopoMap (relief) for a desert or a low-level mission; without the network, the maps are drawn on a plain background.
The pictures go into every built `.miz`, each weather variant included, and the **kneeboard** of every aircraft gets the maps drawn for its page, a flight card (points, heading and distance of each leg, highest ground; not the frequencies, already in the cockpits' presets) and the targets.
The overview takes the page's whole width, framed on the route, the objectives and the threats, turned when that holds it tighter (an arrow shows north), its key drawn inside; each zoom carries an inset placing it on the overview.
The targets and the flight plan's steps are sheets, six to a page: name, what it is, coordinates in DMS and DDM, elevation, a thumbnail of the map — and for a step, the heading and distance that reach it and what is done there.
The AI can add a **strategic situation** page and a **deployment and coordination** page, in prose; with dynamic slots, the ATO says "dynamic slot" and lists the package's flights under their base, not the dozens of types it offers.
A second map, the **combat area**, follows the situation map, framed on the objectives and the threats; on the kneeboard every map is turned so that the attack axis (from the base to the objectives) runs up the page.
The AI can also give the package's **code words** (a page in the deck and on the kneeboard), and the briefing takes the **recon photos** left in `docs/recon/` (a JPEG photo and its JSON sheet: zone, title, heading, pitch, position), two to a page after their objective's zoom (on an Open Training, the one photo of a zone goes under its zoom).
**The kneeboard alone**, for an Open Training: its README is already the full briefing and its briefing pictures are its own, so the tool writes the kneeboard pages and nothing else — no PPTX, no PDF, no DCS briefing picture.
It opens on **text sheets** the AI writes (the mission, the conduct on the server, the useful commands with their security tier), then the overview map, a zoom per combat zone with its recon photos, and the zone list giving the F10 menu path that starts each one and its coordinates.
The text sheets also go at the head of an objective mission's kneeboard.
**A bilingual mission**, built in French and in English (`build_variants` with a FR and an EN profile), has a briefing in each language: after every build, the AI runs the briefing once in the mission's language, then once in English (or French) with the words translated.
Each run writes only into the `.miz` of its language; the second leaves the folder and the mission's PPTX as they are, and writes `docs/<mission>_briefing.en.pptx`, its PDF and its maps in `docs/maps/en/`.

> 💬 *"Make the mission's briefing, topo background."*

### Announce the mission {#mission-promotion}

*Folder (built) · ⭐* — Once the briefing is made, the tool makes the evening's announcement: a 16:9 **poster** (`docs/poster.jpg`), a **banner** for the VEAF calendar (`docs/calendar-banner.jpg`, 2400 × 432, the 5.55:1 the calendar shows uncropped) and a **Discord post** under 2,000 characters (`docs/discord-post.md`).
The background is a recon photo graded in evening light (or the map), with the combat-area map and the photo pinned on it, the title and two or three tagline lines.
The post takes the map, the time of day, the sky and the departure bases from the mission; the AI writes the rest (pitch, programme by role, practical lines).
**The evening's date and hour, and the links** (calendar sign-up, shared briefing) **are yours to give**: the tool never invents them, and without them nothing carries a date.

> 💬 *"Make the poster and the Discord post: Thursday 29 October, 21:00, sign-up https://www.veaf.org/calendar/1423."*

---

## 🔧 Advanced edits

### Search-and-replace text in scripts {#search-replace}

*Built mission · 🔧* — Text or regular-expression replacement across the mission's embedded Lua
files (restricted to scripts, never the raw tables or binaries). A troubleshooting tool — handle
with care.

> 💬 *"Replace “debug” with “info” in the veaf-* scripts."*

---

## What's next?

This page grows with each new capability. For the technical detail, see the
[developer doc](../developer/mission-editing-mcp.en.md).
