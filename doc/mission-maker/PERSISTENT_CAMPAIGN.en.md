# Persistent campaign

> One mission that runs on a server for weeks, in the spirit of Foothold: zones that change hands, a front that moves on its own, enemy air, credits to spend, and a save that resumes where the server stopped.
> Built on the VEAF tools and scripts alone, without Moose.
> It is the other mode of the [multi-mission campaign](CAMPAIGN.en.md): same `campaign.yaml`, same zones, same garrisons, but the campaign moves during the flight rather than between two missions.

> This page is the **reference**: every key and every detail.
> For a guided read, start from the [overview](persistent-campaign/overview.en.md): [set up](persistent-campaign/setup.en.md), [how it works](persistent-campaign/how-it-works.en.md), [resupply and rebuilding](persistent-campaign/supply.en.md), [pilot guide](persistent-campaign/pilot-guide.en.md), [administer](persistent-campaign/admin.en.md).

## What the players see {#players}

- **The F10 map** shows each zone as a circle in its owner's colour, with its name, the number of its [waypoint](#waypoints) and its garrison's state, and the connections between zones.
  An enemy zone reads "strength unknown" until it has been [reconnoitred](#intel).
- **A zone never changes hands directly**: when its garrison is destroyed it turns **neutral** (grey).
  A neutral zone is taken by holding the ground: ground units of a single side staying there for `capture_seconds` (120 s by default) — CTLD 2 troops or crate, a convoy, a `_spawn` group, a Combined Arms vehicle, a **landed** helicopter.
  Landed helicopters alone take `helicopter_capture_seconds` (600 s), and leave a token garrison: what a helicopter carries, `helicopter_garrison` soldiers (6) and no vehicle, whatever the zone's size class.
  The F10 map and the situation show the time left until the zone is taken.
  The situation (*Campaign* → *Situation*) also gives the time left before a depot's buildings are rebuilt ("depot rebuilt in 23 min"), before a destroyed factory building can be rebuilt by a delivery, and before an assault convoy of the reader's own side leaves ("red assault convoy leaves Senaki in 6 min"; in French « colonne d'assaut du camp rouge »): the enemy's assaults stay unknown until their convoy is on the road.
  The new garrison appears at once.
  Its infantry holds one position, within `infantry_radius` (600 m) of the zone's centre, off the concrete and the buildings; armour and air defence keep the whole zone.
  A garrison already in the save keeps its positions: only a garrison drawn anew (a capture, a new draw) is placed this way.
- **A garrison's vehicles move**: armour, artillery and lorries drive about their zone now and then, in platoons, and scatter when attacked. They stay put while a bomber raid is out against their zone.
  Infantry, air defence and the SAM sites under Skynet stay put, and so do buildings.
  A vehicle never drives beyond 80% of its zone's radius: a zone is taken by the ground held within that radius.
  The `garrison.behaviour` setting chooses `wander` (the default) or `static`, for a mission maker who wants a predictable target.
  What the campaign records does not depend on where a vehicle stands: a zone that goes back to sleep, wakes or is repaired finds its vehicles at the place they were drawn.
- **A pilot on the ground after an ejection is nobody's enemy**: the survivor the CSAR module puts down neither holds nor contests a zone, wakes no zone and stops no convoy, in every VEAF script.
- **Slots follow the bases**: an airfield taken goes to the side that took it, with its dynamic slots.
  Every airfield of the campaign has its slots ready from the build, even those the players' side does not hold yet (see [Building the mission](#build)).
  The campaign alone decides who owns an airfield: DCS's own capture of an airbase by the units around it is turned off on every airfield of the map.
- **The front moves on its own**: the enemy [counter-attacks](#front), reinforces its zones by helicopter, and sends CAP, strikes and [bombers](#bombers).
- **The enemy pays for what it sends** from [two stocks](#air-stock): its factories and depots pay for its ground forces, its airbases for everything that flies. Destroying its [factories](#zone-kinds) or cutting its [supply network](#network) weakens its troops; taking or destroying its airbases empties its sky. Short of aircraft, it [falls back](#concentration) on a single base.
- **The map is tinted** by side, each zone holding the [territory](#territory) nearest to it, and the front reads between the two colours.
- **Every announcement says who speaks**: "Blue command:" (or red) for what a side does or suffers, "Intelligence:" for what is learnt of the enemy — a convoy or a helicopter leaving, a raid inbound.
- **An enemy column is recalled to the pilots who arrive**: a player taking a slot gets, for his group only, the enemy columns already reported to his side and still on the road, with their distance to their target. A reported assault column that comes within `intel_close_km` (15 km) of its target is announced once to the side it attacks ("An enemy column is 14 km from Jisr al-Shughur."); the distance is measured every `convoy_report_seconds`, so the alert may come a little closer in.
- **The F10 → Other → VEAF → Campaign menu** gives the situation, the credits, [my earnings](#my-earnings), the tasks, the intelligence and the shop; the "(admin)" commands come last.
- **The game ends** when one side holds no zone left: a victory if it is the enemy, a defeat if it is us. A mission with [objectives](#objectives) is won by them only.
  Everyone is told, and the campaign starts afresh at the next load of the mission.

## With an AI {#with-an-ai}

The AI assistant builds a persistent campaign end to end, with no terminal and no repository of the tools: it needs the VEAF tools installed and the assistant connected ([install the assistant](AI_ASSISTANT_INSTALL.en.md#for-an-ai-assistant)).
It knows the rules of this page and the ones learnt on the first campaign; you bring the theatre, the front and your choices.

1. **Ask for the campaign.**
   > "Create a persistent campaign on Syria: blue holds the coast, red the inland."

   The assistant loads its instructions, then asks its questions one at a time: the map and the era, your side, the campaign's name and the mission's file name.
2. **Approve the front.** It offers a table of the zones: each side's airfields, the outposts between them, the neutral zones, the connections.
   Correct it in plain words, then approve it.
   > "Add an outpost at the Bab al-Hawa pass, and make Hama neutral."
3. **Choose factories, depots and SAMs.** It recommends a factory and a depot per side, and two long-range SAMs a side at most.
   > "Fine with your recommendation, but put the red SAM on the factory."
4. **Give it a folder.** It lays the shipped example down there, rewrites it for your campaign, prepares the template mission (`template\`) with its AWACS and its two tankers, and checks the campaign until no warning is left.
   > "Create it in Documents\VEAF\Campaigns\Levant."
5. **Read the axes of effort.** It writes the pilots' briefing in `briefing.yaml`: the operation's name, the situation, the priorities of the moment.
   > "Put the capture of the Orontes bridges first."
6. **Let it build.** It starts the campaign, prepares the mission, builds it and checks it.
   It hands you the `.miz` to put on the server, the [theatre dossier and the kneeboard](#theatre-dossier) to give the pilots, and what the server must have for the [save](#save).
7. **Later, ask for the changes.** It changes the campaign, checks it, rebuilds the mission, and you redeploy the same file.
   > "Add a zone at Idlib and rebuild the mission."

   A campaign already running keeps what its save drew: the assistant tells you what changes at once, and what waits for a reset.

**A zone added after the start is refused** by the check, as long as the folder's `campaign-state.yaml` file exists.
For a persistent campaign that file keeps nothing useful: delete it in the File Explorer, and the assistant starts the campaign again.
The game under way lives in the server's save, and does not change.

## Declaring a persistent campaign {#declare}

It is a [multi-mission campaign](CAMPAIGN.en.md#declare) `campaign.yaml` with `mode: persistent`, and, when needed, a `dynamic:` block.
The number of missions plays no part. The objectives, if any, decide the victory: see [the mission's objectives](#objectives). With none, winning is holding every zone.

```yaml
campaign:
  name: Georgian Front
  theatre: Caucasus
  era: MODERN
  mode: persistent
  player_side: blue

zones:
  - { name: Kobuleti, at: { airfield: Kobuleti }, size: airfield, side: blue, radius: 3000 }
  - { name: Poti, at: { lat: 42.155, lon: 41.705 }, size: outpost, side: neutral }
  - { name: Senaki, at: { airfield: Senaki-Kolkhi }, size: airfield, side: red, radius: 3000 }

connections:
  - [Kobuleti, Poti]
  - [Poti, Senaki]

dynamic:            # all optional: every key has its default, below
  wake_radius: 60000
  economy:
    start_credits: 500
```

A complete example, ready to copy, ships with the tools: [`src/defaults/campaign-folder-persistent/campaign.yaml`](https://github.com/VEAF/VEAF-Mission-Creation-Tools/blob/develop/src/defaults/campaign-folder-persistent/campaign.yaml).

Without a `sides:` block, a side keeps no reserve: its garrisons are drawn without limit.
With a reserve, it empties as in a multi-mission campaign, and a side with nothing left only fields token garrisons.

### Building the mission {#build}

```powershell
.\veaf-tools.exe campaign init C:\Campaigns\Georgia
.\veaf-tools.exe campaign next C:\Campaigns\Georgia
```

Then the mission of the `missions\mission-01\mission` folder is built like any mission, and put on the server.
`campaign next` run again on the same folder updates it without touching the rest of the work done in it.
The [DCS briefing](#dcs-briefing) is part of that work: `--refresh-briefing` writes it again.

**Slots on every airfield of the campaign.** `campaign next` writes, in the mission's `src\warehouses.yaml`, the players' side's `airports:` list with **every airfield of the campaign**, whatever its side at the start.
Without that list, the build opens dynamic slots only on the airfields the side holds when the mission is built: an airfield captured in flight had no slot to offer (Minakh, 2026-11-19).
An airfield already in the list keeps its settings; a base the mission gives the side outside the campaign's zones (a rear base set in the template) is added by its id, to keep its slots; a side the file does not declare stays without slots.
`campaign apply` has no use here: there is no "between two missions".

**Weather and time come from the server.** A persistent campaign runs for weeks: `campaign next` fixes neither date, start time nor weather, and the mission's name carries no `_NoMizedit` (`Campaign_<campaign>_Mission_01_<title>`), so the server's MizEdit preset (with RealWeather) sets them at each load. A [multi-mission campaign](CAMPAIGN.en.md#squadron-settings) keeps its fixed conditions and its `_NoMizedit`.

### The mission's file name {#mission-file}

The DCS server browser shows the file name, and `Campaign_<campaign>_Mission_01_<title>_<YYYYMMDD>.miz` is too long to read there.
The date also changes the name at each redeploy, and the server's configuration must then be edited.
`mission_file` gives the file a fixed name, with no date:

```yaml
campaign:
  name: Northern Syria
  mode: persistent
  mission_file: Campagne_Oronte     # the build writes Campagne_Oronte.miz
```

`campaign next` writes this name into `mission.name` and adds `mission.date_suffix: false` to `mission.yaml`: the build then writes `Campagne_Oronte.miz` in the mission folder, and a redeploy just replaces the file.
The name is made of ASCII letters, digits, dashes and underscores, with no extension or `.miz`; `campaign validate` refuses any other name.
Without the key, the name stays `Campaign_<campaign>_Mission_01_<title>`, dated by the build.
The key is refused on a [multi-mission campaign](CAMPAIGN.en.md#squadron-settings): each of its missions needs `_NoMizedit` in its file name, and a file of its own.

The briefings are those of a campaign with no mission of the day: the [theatre dossier and the kneeboard](#theatre-dossier) replace the campaign briefing and the mission briefing.

`campaign next` also adds to the mission's `ctld-config.yaml` what the players carry for the campaign: the **"Zone supplies"** crate (one per side), the **"Spy"** troop group (one man) and the **"Sappers"** group (two men, the [demolition team](#demolition)).
It writes the players' [waypoints](#waypoints), one per zone, and, when it creates the mission folder, its [radio plan](#radio-plan) and its [DCS briefing](#theatre-dossier) from `briefing.yaml` — so a mission folder created afresh keeps it; write it there, not in the mission alone.
It also enforces the "fog of war" F10 view (`mission.forced_options.f10_view: fog_of_war`): a pilot sees only the enemies their side has detected, and a garrison's strength is learned by [reconnaissance](#intel). A view already chosen in `mission.yaml` is kept.

**No interpreter command in a persistent campaign.**
A unit named `#veafInterpreter["…"]` in the Mission Editor spawns its units afresh at every start of the mission: in a persistent campaign, they come back whole after each server restart, their losses forgotten, paid by nobody.
What the campaign must hold is declared in `campaign.yaml`, as a zone with its garrison (an explicit `garrison:` list when the composition matters): the zone is saved with its losses, and the [network](#network) rebuilds it at its side's expense.
`campaign next` reports the interpreter commands it finds in the mission.

**What `campaign validate` and `campaign next` warn about**, each a defect of the first evening flown:

- a zone at coordinates within 4 km of an airfield, with no `kind:`: put it on the airfield (`at: { airfield: … }`), or DCS and the campaign each capture their own object;
- no AWACS nor tanker in `dynamic.support.assets`, no `dynamic.economy.tanker`, or one of them that is no group of the template mission: the players fly without, and the shop has no tanker;
- no boom tanker (KC-135, KC-10A) or no basket tanker (KC-135MPRS, KC-130, KC-130J, S-3B, IL-78M, KC-10A) among `dynamic.support.assets`: the F-16 and F-15 (and the A-10 when the template switches `mission.probe_refueling_adapter` off, the A-10C II's probe), or the F/A-18 and the AV-8B, cannot refuel;
- a channel of the template's `src/presets.yaml` named after an airfield of another theatre: write the campaign's frequency plan for its theatre;
- an AWACS or a tanker whose callsign is not the one its name says (« AWACS Magic » answering as « Overlord 1-1 »): set the right callsign in the Mission Editor;
- more [long- or medium-range SAMs](#long-range-sams) than allowed, or too close, is an error.

### A waypoint per zone {#waypoints}

`campaign next` writes in `src/waypoints.yaml` a waypoint per zone of the campaign, at its centre, on the ground, for the players' planes and helicopters, the most strategic first: the zones of the front (connected to a zone of another owner), then the airfields, the factories, the depots and the rest, nearest the players' zones first.
A module that holds fewer steerpoints than there are zones keeps the first ones.
Each zone keeps its number, the one after the departure point: the F10 label, the situation, the shop, the intelligence and every announcement name it "Taftanaz (WP 7)".
The order is the one of the campaign's state when `campaign next` runs; the build adds BULLSEYE after them.
A `waypoints.yaml` edited by hand is left alone, as for a [multi-mission campaign](CAMPAIGN.en.md), and the numbers the players read are the ones it holds: a zone it leaves out shows none.

### The radio plan {#radio-plan}

When it creates the mission folder, `campaign next` writes the players' radio plan in `src/presets.yaml`; edited afterwards, it is the mission maker's.

| Radio | Channels |
|---|---|
| VHF, the airfields' radio | 1 **Home Base**, which each pilot sets to the field taken off from; then the players' side's airfields, with the frequencies DCS gives them on this theatre; then its rear bases, the airfields the template gives it outside the campaign's zones; then the VEAF flights, on their VHF frequency: a flight tuned to a tanker's UHF still talks on the VHF |
| UHF | the AWACS, then the tankers of `dynamic.support.assets` and `economy.tanker`, on their group's frequency, each named with how it refuels ("Tanker Texaco (boom)", "Tanker Arco (basket)"); **Air-Sol**, the common air-to-ground frequency (305.0); then the VEAF flights, Archer first |

A channel needs a frequency for the build to keep it on the radio and the kneeboard: Home Base carries a placeholder no airfield of DCS uses (VHF 118.025, UHF 230.025), which the pilot overwrites.
The AWACS and the tankers must therefore be in the template before the first `campaign next`.
A radio holds 20 channels: when a list is longer, its last channels give way, and `campaign next` names each channel left out.
The VEAF flights come last in the list: they give way first.
An airfield or a support aircraft gives way only when the airfields, or the support aircraft, overflow the radio on their own.
On a server run by DCSServerBot, the mission also sends these named channels to the VEAF website's radio: see [On the VEAF website](concepts/radio-presets.en.md#website).

### The theatre dossier and the kneeboard {#theatre-dossier}

A persistent campaign has no mission of the day: instead of the [campaign briefing](CAMPAIGN.en.md#briefing-deck) and the [mission briefing](CAMPAIGN.en.md#mission-briefing), `campaign next` and `campaign briefing` write the **theatre dossier** into `missions\mission-01\`, `<operation>_dossier-de-theatre.pptx`, with its two maps (`carte-du-reseau.png`, `carte-des-defenses.png`).
It is a dated picture of the situation ("État au 17/11/2026"), not an operation order: no objectives of the day, no ATO, no weather.
The same dossier is also written as a PDF beside it, `<operation>_dossier-de-theatre.pdf`, readable without PowerPoint ([as every briefing is](CAMPAIGN.en.md#briefing-deck)).

| Page | What it says |
|---|---|
| Cover | the operation, the theatre, the date of the picture |
| Strategic situation | `briefing.yaml`: `mission` and `situation` (political, economic, enemy course of action, friendly forces) |
| Commander's intent | `intent:` from `briefing.yaml`, when written |
| Campaign objectives | `objectives:` from `briefing.yaml` (political, military, economic), when written |
| Network map | each zone in its side's colour, a symbol per kind (square airfield, circle outpost, triangle factory, diamond depot), its [waypoint](#waypoints) number, the connections, the territory tinted by side and the front with its short hatches on each side, as on the F10 map |
| The enemy network | which factory feeds which zones, what each depot speeds up, the zones already cut off, and the **critical nodes**: the enemy zones whose capture cuts other zones off from their factory |
| Known air defences | the [long- and medium-range SAMs](#long-range-sams) with their reach drawn as a circle, and what intelligence knows of them ("probable" until a reconnaissance confirms it); ours too |
| Axes of effort | `axes:` from `briefing.yaml`, given as indicative: the situation moves, adapt |
| Concept of operations | `concept:` from `briefing.yaml`, when written: the phases and the points of attention |
| Our means | our zones, our airfields, the AWACS and the tankers |
| Radio plan | the UHF and VHF channels of the [radio plan](#radio-plan), read from `src/presets.yaml` |
| Player's guide | the F10 Campaign menu, the rule for taking a zone, the [shop](#shop) prices |
| Rules of engagement | `briefing.yaml` |

The **axes of effort** are written in `briefing.yaml`, under an `axes:` key, each with a title and a text:

```yaml
axes:
  - title: Take Menagh and Afrin
    text: Drop troops or supply crates in both neutral towns and hold them for two minutes.
  - title: Cut the red network
    text: The critical nodes of the theatre dossier cut zones off from their factory; taking them weakens everything those zones hold.
```

A `briefing.yaml` written before `axes:` still works: without that key, the tasks of `missions: 1:` stand in for it.
The dossier shows neither `subtitle`, nor the tasks of the other missions, nor those of any mission when `axes:` is written: `campaign validate` warns about each text the pilots would not read.

**The kneeboard.** `campaign next` also writes four kinds of pages into the mission's `src/mission/KNEEBOARD/IMAGES`, which the build puts into the `.miz` and every aircraft shows:

1. the network map, in the kneeboard's format;
2. the zone table: waypoint, name and kind, coordinates (DDM and MGRS), elevation in feet, the airfield's VHF/UHF frequencies;
3. the radio plan;
4. a cheat sheet: the F10 Campaign menu, the capture rule, the shop prices.

No weather page (the server makes the weather) and no objectives.
These pages are named `NN-briefing-campaign-….jpg`: `campaign next` replaces them at every run and leaves the folder's other pages alone.
They show the state at the time of `campaign next`, not the server's save: run `campaign next` and the build again to refresh them.

#### The DCS briefing {#dcs-briefing}

**The DCS briefing** comes down to the situation (the operation, the mission statement, the strategic situation), the axes of effort, and a pointer to the kneeboard for the map, the coordinates, the frequencies and the cheat sheet.

`campaign next` writes it when it creates the mission folder, then keeps it: what you typed there is yours.
After a change to `briefing.yaml` or to the campaign's name, it therefore warns that this briefing is out of date, and names the fields (`sortie`, `situation`, `blue_task`).
To bring the change into the mission:

```powershell
.\veaf-tools.exe campaign next C:\Campaigns\Georgia --refresh-briefing
```

This option writes those fields again and **erases what was typed there by hand**.
A field `briefing.yaml` no longer gives (the blue tasks, without an axis of effort) keeps its text: clear it in the Mission Editor.
It is refused while `briefing.yaml` has an error.

### Long-range SAMs {#long-range-sams}

A long-range SAM is a zone's own: `long_range_sam: true` on the zone.
Two SA-5 17 nautical miles apart put a whole front under 240 km of missile reach on the first evening flown; `campaign validate` therefore refuses more than `long_range_sams.per_side` (2) per side, and two of a side closer than `long_range_sams.min_spacing` (120 km).
Keep them for the key points of the network: a large base, a factory, a depot.

```yaml
long_range_sams: { per_side: 2, min_spacing: 120000 }
zones:
  - { name: Aleppo, at: { airfield: Aleppo }, size: airfield, side: red, long_range_sam: true }
```

A medium-range SAM is set the same way: `medium_range_sam: true` on the zone adds a battery `<zone> medium-range SAM` to its garrison.
Red draws an SA-11, an SA-6 or an SA-3 (an SA-6 or an SA-3 in the cold war), blue a Hawk or a NASAMS (a Hawk in the cold war).
`medium_range_sams` caps them per side (`per_side`, 3) and spaces them (`min_spacing`, 60 km); both are estimates, to tune after an evening.
A sleeping zone that holds one is assumed to reach 40 km: the AI keeps its CAPs and strikes out of that circle, as it does at 75 km for a long-range battery.
A zone taken loses its battery and the new owner draws its own, as for the long range.

```yaml
medium_range_sams: { per_side: 3, min_spacing: 60000 }
zones:
  - { name: Hama, at: { airfield: Hama }, size: airfield, side: red, medium_range_sam: true }
```

### Point defence {#point-defence}

Every garrison drawn for a red zone also gets one point defence launcher: a Tor M2 or a Pantsir S1 in the modern era, an SA-8 (Osa) in the cold war, nothing in WW2.
Each launcher carries its own radar and fires alone.
Before, only the highest defence levels (4 and 5) could draw a Tor or a Pantsir: the outposts of the front, at defence 3, had only Strelas, Shilkas and HQ-7s, and Rex found "no Tor M2 nor Pantsir" (2026-12-12).
`garrison.point_defense` sets how many per side, `{ red: 1, blue: 0 }` by default; a number alone applies to both sides.
Blue draws a Roland.
A declared garrison (`garrison_list`), the token garrison a helicopter capture leaves and the token garrison of a side whose reserve is empty get none.
While a side [concentrates](#concentration), only its priority base gets one.
The launcher costs the side like any air defence unit of the garrison.

```yaml
dynamic:
  garrison:
    point_defense: { red: 2, blue: 1 }
```

## The mission's objectives {#objectives}

A persistent mission can have objectives besides its zones.
With none, it is won when the enemy holds no zone left.
With objectives, it ends once every objective is met or failed: it is won when none failed, or when at least one objective other than a `spare` is met; otherwise it is lost.
A `spare` untouched is a constraint: it does not win a campaign whose other objectives all failed.
It is not announced as met, and the situation report shows it as `[-]`, held so far, until the end.
A mission needs at least one objective other than a `spare`: `campaign validate` refuses a list that has none.
A failed objective stays failed, but the campaign goes on: one quiet evening must not end a campaign meant to last weeks.
It is also lost when you hold no zone left.

```yaml
campaign:
  objectives:
    - destroy: { zone: Tkibuli, kind: factory }   # every building of the factory
    - capture: [Senaki]                           # the players hold the zone
    - intercept_convoys: 3                        # three enemy convoys destroyed
    - intercept_raids: 1                          # one bomber raid shot down
    - destroy_battery: Kutaisi                    # the zone's long-range battery
    - spare: Poti                                 # cause no loss in this zone
    - capture: { zones: [Zugdidi], hold_minutes: 30 }              # the zone held 30 minutes in a row
    - destroy_group: Hermon radar                                  # a group declared under groups:
    - defend_site: { zone: Camp, hold_minutes: 60, max_losses: 1 } # a civilian site
    - escort_convoy: { convoy: UN 1, arrive: 3 }                   # a humanitarian convoy
    - deny_area: { area: Golan, hold_minutes: 45, max_entries: 0, ceiling: 300 } # a no-go area
```

| Objective | Met when | Final? |
|---|---|---|
| `destroy` | Every building of the factory or depot is destroyed (`kind: factory` or `depot`) | Yes: a rebuilt factory does not take the objective back |
| `capture` | The players hold every zone named | No: a zone retaken by the enemy is not held any more |
| `intercept_convoys` | The number of enemy convoys destroyed is reached | Yes |
| `intercept_raids` | The number of enemy raids shot down is reached | Yes |
| `destroy_battery` | The long-range battery's group is destroyed, or the zone lost its whole garrison | Yes |
| `spare` | No unit and no building of the zone is lost | The failure is final |
| `capture` with `hold_minutes` | The players hold the zones named that long in a row; a zone lost starts the count again | Yes, once the time is reached |
| `destroy_group` | Every unit of the [declared group](#directed) is destroyed | Yes |
| `defend_site` | The civilian site (`kind: civilian`) is held `hold_minutes` in a row, with at most `max_losses` buildings destroyed (0 by default) | Yes; the site taken, or one building too many destroyed, and the objective is failed |
| `escort_convoy` | The [humanitarian convoy](#directed) arrives with at least `arrive` vehicles (1 by default) | Yes; the convoy destroyed, too damaged to arrive with enough vehicles, or late, and the objective is failed |
| `deny_area` | The [no-go area](#directed) took no more than `max_entries` enemy entries (0 by default) for `hold_minutes` | Yes; one entry too many, and the objective is failed |

`campaign validate` refuses an objective the mission cannot measure.
A `destroy` without `kind: factory` or `depot` is refused: the mission does not measure the destruction of a garrison.
A `destroy_battery` on a zone without `long_range_sam: true` is refused too, and so is one on a zone that lists its own `garrison`: that list draws no battery, so the objective could never be met.
The `intercept_convoys`, `intercept_raids`, `destroy_battery` and `spare` objectives exist in a persistent campaign only, as do `capture` with `hold_minutes`, `destroy_group`, `defend_site`, `escort_convoy` and `deny_area`.
An objective that names a group, a convoy, an area or a civilian site the campaign does not declare is refused.
A `defend_site` on a site the players do not hold at the start is refused, and so is an `escort_convoy` that wants more vehicles than the convoy brings: either would be failed from the start.
A failed objective does not lose the mission: it is counted failed, and the campaign goes on.

A met or failed objective is announced to the players by a radio message.
The *Campaign* radio menu, *Situation* entry, lists the objectives: `[x]` met, `[ ]` to do, `[!]` failed, with the count of convoys and raids, the time already held, the buildings a site lost and the entries into a no-go area.
The state of the objectives is written into the [save](#save): a server restart does not reset them.
The mission briefing lists the objectives.

Known limits: the objective is not drawn on the F10 map yet, and a precise bridge or building cannot be an objective (its DCS id is only found in game).

## What the campaign places and aims at {#directed}

Four blocks of `campaign.yaml`, next to `zones:`, serve the named objectives.
They exist in a persistent campaign only.

```yaml
groups:
  - { name: Hermon radar, lat: 33.41, lon: 35.86, heading: 90, units: [55G6 EWR, Ural-375] }
  - { name: Ramat David aircraft, lat: 32.66, lon: 35.18, static: true, units: [MiG-21Bis, MiG-21Bis] }

humanitarian_convoys:
  - { name: UN 1, from: Haifa, to: Camp, at_minutes: 20, vehicles: 4, deadline_minutes: 60 }

areas:
  - { name: Golan, lat: 33.00, lon: 35.75, radius_km: 15 }
  - name: Corridor
    points: [[32.9, 35.5], [33.1, 35.5], [33.1, 35.7]]

directed_attacks:
  - { target: { zone: Camp }, by: [convoy, strike], at_minutes: 30, every_minutes: 60 }
  - { target: { convoy: UN 1 }, by: [strike], at_minutes: 10 }
  - { target: { area: Golan }, by: [strike], at_minutes: 45 }
```

**`groups:`** places a named group: a radar site, a command post, aircraft on the ground, ships in a port.
Its units line up 40 m apart, across its heading, around its position.
A group of vehicles spawns as a DCS group; a group of aircraft, helicopters or ships must say `static: true`, and becomes statics.
Its side is red by default (`side: blue` otherwise).
What is destroyed stays destroyed from one restart to the next: a vehicle does not come back, a static comes back as a wreck.
It is the target of the `destroy_group` objective.

**`humanitarian_convoys:`** sends a convoy of the players' side from a zone to another, `at_minutes` after the mission starts.
`vehicles` gives a number of trucks (6 by default) or the list of their types.
The convoy drives at `supply_speed`, its axis is drawn on the map and its departure announced.
It flies the flag of the UN peacekeepers (DCS country 82, `UN_PEACEKEEPERS`, or the country `country:` gives) when the mission puts that country in the players' coalition; otherwise the flag of the coalition's first country, and `dcs.log` says so.
It arrives as soon as one of its vehicles enters its destination zone.
It is late after `deadline_minutes` on the road.
Without `deadline_minutes`, it is late after half as long again as its road needs, start-up included, and never before `convoy_timeout` (45 minutes).
It is not an AI convoy: `convoy_timeout` does not withdraw it, and a server restart puts it back on the road where it was, with the vehicles it had left.
It is the target of the `escort_convoy` objective.

**`areas:`** declares a no-go area: a circle (`lat`, `lon`, `radius_km`) or a polygon (`points`, three corners at least).
The `deny_area` objective counts each entry of an enemy group into it: on the ground if `ground` is true (the default), in the air under `ceiling` metres above the ground if it is given.
An entry is a group seen outside the area, then inside: a group that stays in the area enters once, a group that leaves and comes back enters a second time.
A group seen inside at its first look does not count: the garrison of a zone that overlaps the area, a zone waking up, the first look after a restart.
Each entry is announced to the players with its MGRS position, and a campaign convoy that enters is detected as by a low pass: its vehicles go on the web map.

**`directed_attacks:`** sends the AI at a target the campaign chooses, rather than the one the AI would have picked: a zone, a humanitarian convoy or a no-go area.
`by` gives the means, one or more of `convoy` (the assault convoy, from the side's nearest zone), `strike` (a CAS strike) and `raid` (bombers, on a zone only).
A humanitarian convoy is attacked with `strike` only, and a no-go area not with `raid`.
The attack leaves `at_minutes` after the mission starts, or after the targeted convoy leaves, then every `every_minutes` if given.
`players_only` (true by default) holds it while no player of the players' side is on the server.
An attack stops once every objective on its target is settled, met or failed: a site defended is no longer harassed, and the enemy no longer pays for nothing.
A `spare` still untouched and a `capture` without `hold_minutes` never settle.
A target no objective names is attacked to the end.
`stop_when_settled: false` keeps the attack going.
A strike on a humanitarian convoy searches within `directed.strike_radius` (10 km) of the convoy.
A strike on a no-go area searches the area: its `radius_km`, or for a polygon the distance from its centre to its farthest corner.

These attacks follow the same rule as every automatic sortie of the AI: they do not drain the stocks.
Each is paid from the side's stock, and refused if it would take the stock under its reserve (`resources.reserve`).
In one hour, they spend no more than `resources.auto_share` % (25 %) of what the side had to spend: its stock, plus what it already spent and what it produces in the hour.
This ceiling is counted apart for the ground stock and for the air stock.
After two sorties lost in a row against a target, the AI leaves it aside for `route_failure_seconds` (one hour).
Each means of an attack is a sortie: one `by: [convoy, strike]` attack whose two means are lost is enough.
A sortie is lost when the convoy has no survivor left, when the flight loses an aircraft without shooting anything down, or when the raid is shot down.
An attack does not leave again while the previous one is on its way.
An attack on a zone the attacking side already holds does not leave.
Two attacks declared on the same target never leave together: the second waits until the first one's sortie is over.
A refused attack is looked at again `directed.retry_seconds` (300 s) later, and `dcs.log` says why.

## Chained missions {#chain}

A persistent campaign can be played as **several persistent missions, one after the other**.
Each mission is a sector of the theatre: it has its own zones and objectives, and ends once each of its objectives is met or failed.
You declare the whole theatre once in `campaign.yaml`, then cut it into `sectors`.

```yaml
campaign:
  mode: persistent
  missions: 2            # the number of sectors
sectors:
  - name: Coast
    zones: [Kobuleti, Senaki]
    objectives:
      - capture: [Senaki]
  - name: North
    zones: [Tkibuli]
    bridgehead: [Kobuleti, Senaki]     # 2 to 4 zones of the earlier sectors
    objectives:
      - destroy: { zone: Tkibuli, kind: factory }
```

- Objectives are declared in each sector, not at the top of `campaign`.
- The **bridgehead** is 2 to 4 zones of the earlier sectors that the next mission starts on the players' side. You choose them, the tool does not compute them. The first sector has none.
- A zone is in one sector only. The zones of a sector must be connected to each other, bridgehead included.
- `campaign validate` warns about a zone in no sector, and about a sector of more than 14 zones.

When a mission is won or lost, the server writes the `persistent.result` file next to the save.
Fetch it, then start the next mission:

```powershell
.\veaf-tools.exe campaign next . --result "C:\path\to\persistent.result"
```

`campaign next --result` records the finished mission in `campaign-registry.yaml` (in the campaign folder, off the server: a reset does not touch it), then builds the next mission.
Without `--result`, it builds the mission being played again.

- A **defeat** is not recorded: the same mission is played again.
- A result of another campaign or another mission is refused, and nothing is written. A victory result with an objective not met is refused too. After a victory, the same result given twice is refused, since the next mission is the one expected. After a defeat, the same mission is replayed: the next result is accepted.
- When the last sector is won, `campaign next` says there is no next mission.
- The next mission starts from the state declared in `campaign.yaml`: only the bridgehead keeps what the players took. You stop the finished mission and start the next one on the server.
- The mission file carries the mission number: `Campagne_02` for `mission_file: Campagne`.

### The nation's economy {#national-economy}

A mission of a chain only holds the factories of its sector, but the enemy has all those of the campaign.
At every `campaign next`, the tool **computes** the enemy's starting stock and background production from the factories it has left.
With `F` the factories the enemy declares in the whole campaign, `D` those the registry says are destroyed, `b` the background production an hour, `p` what a factory makes an hour (`factory.per_hour`) and `s` the starting stock:

| Quantity | Computation |
|---|---|
| The nation's capacity | `b + p × F` |
| What it makes now | `b + p × (F − D)` |
| Target | the greater of "what it makes now" and `floor` × the capacity |
| The mission's starting stock | `s` × target ÷ capacity, rounded |
| The mission's background production | target − `p` × the enemy factories of the mission, rounded |

A mission's background production carries the nation's factories the mission does not hold: the runtime adds the production of the sector's own factories itself.
With no factory destroyed, the economy is the one the campaign declares, whatever the sector.

```yaml
economy:
  floor: 0.3        # at least 30% of the capacity, the default
```

- The floor (`floor`, from 0 to 1) only acts when the players destroyed almost the whole nation: the mission stays playable.
- Every mission must hold at least one enemy factory: `campaign validate` refuses a sector without one, because the players must have a factory to destroy.
- `resources.start` and `resources.background_per_hour` also take a number per side: `{ blue: 800, red: 300 }`. The players' side keeps what the campaign declares.
- `campaign next` prints the computed economy, and the MCP action returns it in its `economy` field.
- The [air stock](#air-stock) is not carried from one mission to the next: the runtime computes its start and follows the bases as they change hands. `campaign next` only says how many airbases the enemy holds at the start and what they make (`airbases`, `air_per_hour` in the `economy` field).

## The save {#save}

The mission writes its state every `save_seconds` (60 s) and at mission end, in turn to one of two files:

```text
<Saved Games>\DCS\Missions\Saves\<campaign name>\persistent.state
<Saved Games>\DCS\Missions\Saves\<campaign name>\persistent.state.b
```

In the folder name, every apostrophe becomes `_` and every accented letter `__` ("Bouclier de l'Oronte" gives `Bouclier de l_Oronte`).

A save never goes in one frame: the mission notes the state in memory at one instant, then writes it a little at a time, `save_batch_units` items per tick (50; a unit, a destroyed building or a zone's garrison unit is an item).
On a big campaign the write lasts a few seconds.
A save is always written to the **older** of the two files, so the other one stays whole if the server stops in the middle.
A whole file ends with a line `-- VEAF-STATE-COMPLETE <n>`, where `<n>` is the save's number, also written at the top of the file; a file without that line was cut short.
The end of the campaign and the end of the mission write their save in one go, the same way.

The **destroyed scenery** (the buildings and poles that fell) has a file of its own, also in two copies:

```text
<Saved Games>\DCS\Missions\Saves\<campaign name>\persistent.scenery
<Saved Games>\DCS\Missions\Saves\<campaign name>\persistent.scenery.b
```

On a campaign that has run for a while it is most of the save's weight (over ten thousand objects, close to 800 KB), and it changes only when an object falls.
So the mission writes it **only when an object has fallen** since the last write, without waiting for the 60 s: the write starts on the next tick (10 s at most) and lasts a few seconds.
A burst inside one tick costs one write; under continuous destruction the file is whole about twenty seconds after the fall, and the mission rewrites another as soon as one more object has fallen.
It follows the state's rules: two files in turn, the older one rewritten, a `-- VEAF-STATE-COMPLETE <n>` line to say a file is whole, and the end of the mission writes it in one go.
`persistent.state` no longer carries it: on the Bouclier de l'Oronte campaign's save it falls from 972 KB to 204 KB.
The state still carries it until the scenery file is known whole: at the reload a whole file must hold everything; otherwise a write of this mission must have gone through, with no failure since.
A file of another campaign, or one that lacks something, does not count.
So the state grows back for a few seconds after a fall, until the scenery file is whole: it is small again at the next save.

At start the mission reads the newer of the two **whole** files, and the log says which one.
A `persistent.state` written before this version, without that line, is read only when neither file is whole; the next save replaces it.
The `persistent.state.tmp` left by those versions stays the last resort while neither file is whole; the mission then resumes from it and writes `persistent.state.b` first. Once a file is whole it is no longer read: it can be deleted.

At the same start the mission reads the newer of the two **whole** scenery files.
A `persistent.state` from before these files, still carrying the scenery, is read once and merged by id with them; the first write puts it in `persistent.scenery`.
A campaign that starts from its declared state (reset, no state, another campaign, unreadable state) ignores these files: it starts from the declared scenery.
If the files exist, the mission rewrites them at once, in one go, at the reload, with that scenery; whatever falls afterwards is added as usual.

**Backing up a campaign**: copy **all four** files, `persistent.state`, `persistent.state.b`, `persistent.scenery` and `persistent.scenery.b`.
Put them back side by side in the campaign's folder; the mission picks the whole ones itself.

What the save read back restores: each zone takes back its owner, its garrison with its losses and its capture in progress, a factory its buildings standing or destroyed, an airfield its weapon stocks; the credits, each side's resources and the current intelligence come back too.
A zone added to `campaign.yaml` since starts from its declared state; a zone removed is ignored, and the log says so.

What is **not** restored after a restart: the aircraft, helicopters and convoys under way. They are lost; the zones and garrisons are not, and the survivors of a convoy paid from a reserve go back to it.
What survives comes home: an assault convoy, a paid spawn still standing or a delivery of the network on its way when the server stopped pay their price back into their side's resources at the next load.

The file is a Lua table read with no access to anything: it cannot run code.
The server's `MissionScripting.lua` must leave `io` and `lfs` open, as the VEAF servers do.
Without them the campaign runs anyway, but does not save, and says so once.

**Reset**: F10 → Other → VEAF → Campaign → **Reset the campaign (admin)**.
The campaign starts again from its declared state at the next load of the mission; a victory or a defeat does the same.

### The block for the web map {#sitac}

Every save adds a `sitac` block to the same file, made for a map read outside DCS: the `campaign` plugin of the DCSServerBot bot reads it and the VEAF website draws the [campaign map](#site-map) from it.
The mission never reads this block back: it is computed again at every save.

```lua
sitac = {
  theatre = "Syria", campaign = "Bouclier de l'Oronte", updated = 5432.1, -- simulation time, in seconds
  started = 1765648800, -- the real time the mission started
  player_side = "blue",
  zones = {
    { name = "Minakh", waypoint = 3, kind = "airfield", lat = 36.52, lon = 37.04, owner = "blue",
      garrison = { alive = 9, total = 12 }, awake = true,
      weather = { qnh_hpa = 1016, qnh_inhg = 30.00, qfe_hpa = 1003, qfe_inhg = 29.62, temperature_c = 15,
        wind_from_true = 90, wind_from_mag = 85, wind_kt = 15, wind_mps = 8, calm = false } },
    { name = "Tal Rifaat", kind = "outpost", lat = 36.47, lon = 37.10, owner = "neutral",
      capture = { side = "blue", seconds = 42 }, awake = false },
    { name = "Kafr Naya", kind = "factory", lat = 36.41, lon = 37.02, owner = "red",
      garrison = { alive = 5, total = 6 }, structures = { standing = 2, total = 3 }, awake = false },
  },
  connections = { { "Minakh", "Tal Rifaat" }, { "Tal Rifaat", "Kafr Naya" } },
  front = { { { 36.46, 37.02 }, { 36.46, 37.20 } } }, -- [lat, lon] of the two ends of each border segment
  territory = {
    { zone = "Minakh", owner = "blue", polygon = { { 36.60, 36.90 }, { 36.60, 37.20 }, { 36.46, 37.20 }, { 36.46, 36.90 } } },
  },
  convoys = { { side = "blue", from = "Minakh", to = "Tal Rifaat", units = 4, group = "convoy 1" } },
  sides = { blue = { credits = 1915, resources = 600 }, red = { resources = 250 } },
  players = {
    { coalition = "blue", unitType = "A-10C_2", playerName = "Zip", latitude = 36.50, longitude = 37.01, altitude = 3048,
      callsign = "Enfield11", spawnedAt = 1260 },
  },
  playerStats = {
    Zip = { Points = 420, Air = 1, SAM = 2, ["Ground Units"] = 7, Infantry = 3, Helo = 0, Structure = 1, Deaths = 1,
      ["Warehouse delivery"] = 2 },
  },
  ejectedPilots = { { playerName = "Paluche", latitude = 36.45, longitude = 37.08, altitude = 412, lostCredits = 15 } },
  missions = {
    { title = "Capture Tal Rifaat (300 cr.)", description = "", isRunning = true, isEscortMission = false,
      kind = "capture", zone = "Tal Rifaat", reward = 300 },
    { title = "Air superiority (200 cr.)", description = "1/3", isRunning = true, isEscortMission = false,
      kind = "air", reward = 200 },
  },
  support = {
    { name = "Arco", kind = "tanker_boom", side = "blue", latitude = 36.20, longitude = 36.60, altitude = 7620,
      frequency = 252.5, tacan = "51Y", alive = true,
      route = { { latitude = 36.0, longitude = 37.0, altitude = 3000, speed = 150 } },
      orbit = { pattern = "Race-Track", altitude = 7620, speed = 210,
        points = { { latitude = 36.1, longitude = 37.2 }, { latitude = 36.1, longitude = 37.6 } } } },
    { name = "Overlord", alive = false },
  },
  bullseye = { blue = { latitude = 36.5, longitude = 37.2 }, red = { latitude = 35.9, longitude = 37.3 } },
  losses = {
    { side = "red", kind = "garrison", type = "T-72B", role = "heavy_armor", group = "Kafr Naya garrison", lat = 36.41,
      lon = 37.03, mgrs = "37S BV 12345 67890", zone = "Kafr Naya", at = 4810.5, time = 1765648800, by = "Zip",
      detected = true },
  },
  impacts = {
    { lat = 36.43, lon = 37.05, mgrs = "37S BV 12345 67890", altitude = 312, elevation = 310, at = 4805.2,
      time = 1765648795, firedAt = 4771.0, type = "AGM_88", name = "AGM-88C HARM", category = "missile", shooter = "Zip",
      shooterType = "F-16C_50", side = "blue", count = 1, target = { type = "Kub 1S91 str", side = "red" } },
  },
}
```

- `zones` follows the order of `campaign.yaml`; `kind` is `airfield`, `outpost`, `factory` or `depot`; `lat`/`lon` are the zone's centre, in decimal degrees.
- `label` is the name to show the players (`display_name` in `campaign.yaml`), absent when the zone has none; `name` stays the key, the one the connections, the convoys and the orders use.
- `garrison` gives only the **counts** of units alive and in total, never their type: the composition stays hidden until the zone is reconnoitred, and the map is public. A neutral zone has none.
- `capture` is there only during a capture; `structures`, only for a factory or a depot that has buildings.
- `started` is the real time (seconds since 1970, UTC) the mission started: a new value means the mission restarted, and the website then clears the controller's contact cards. Without `os`, the mission reads the time from a file's date (see [The state file](CAMPAIGN.en.md#state-file)); absent when the scripting environment has neither `os` nor `io` and `lfs`.
- The **running timers** give the mission time they end at, in seconds, on the same clock as `updated` (a countdown is that time minus `updated`, minus the time since the block was read); each is absent when it does not run:
  `capture_ends`, the zone taken if the side holding it alone stays;
  `rebuilt_at` with `rebuild_kind`: `depot`, its buildings rebuilt by themselves (`network.depot_rebuild_seconds`), or `factory`, the first destroyed building a delivery may rebuild (`factory.rebuild_seconds`);
  `assaults`, each assault convoy announced on the zone, `{ side, from, at }`, `at` when it leaves: only its side may know it;
  `bans`, each kind of sortie a side gave up sending to the zone after its failures, `{ kind, side, ends }` (`kind` is `convoy`, `helicopter` or `cap`, the [friendly CAP](#friendly-cap)): the game master's.
- `awake` is false for a sleeping zone.
- `wake_reason` says why the zone is kept awake: `always` (a front zone, or the target of a sortie), `player` (an enemy player comes near), `ai` (an enemy aircraft or vehicle comes near), `friendly` (a player of its own side has landed on it or comes in low and slow). Absent when nothing calls for it. A sleeping zone may have one: it waits for a place among the awake zones (`max_awake_zones`). The bot gives it to the game master's view only.
- `weather` exists on an airfield only (a zone whose airbase has a runway; not a FARP, not a town): the weather the ATIS gives at the airbase's reference point, computed again at each write of the block, rounded the way the ATIS prints it. `qnh_hpa` and `qfe_hpa` are whole hPa, `qnh_inhg` and `qfe_inhg` inHg to two decimals. `temperature_c` is whole °C, read at sea level like the QNH: it is the ATIS's, not the ground's. The wind is the surface wind, 10 m above the ground: `wind_from_true` and `wind_from_mag` are the direction it blows **from**, in true and magnetic degrees (the ATIS gives the magnetic one), `wind_kt` its speed in whole knots, `wind_mps` in whole m/s; `calm` is true when the ATIS says "calm" (0.5 m/s or less). `runway` is the runway in service as the ATIS recommends it ("09"), computed on the same wind as the ATIS, calm wind included; absent when the ATIS gives none. `clouds` gives the clouds as the ATIS does: `coverage` (`FEW`, `SCT`, `BKN`, `OVC`) and `base_ft` (feet **above the ground**, rounded to 500 ft, like the ATIS's cloud line); `{ coverage = "CAVOK" }` when the ATIS says CAVOK with clouds higher up; absent with no clouds, even when the ATIS says CAVOK.
- `weather` (on the block itself, not on a zone) carries the mission's weather, the website weather panel's one source: what the ATIS would give at a point at **sea level**, rounded as an airfield's weather is. `qnh_hpa`, `qnh_inhg`, `temperature_c`, `wind_from_true`, `wind_from_mag`, `wind_kt`, `wind_mps` and `calm` as for an airfield (the wind 10 m above the sea); `visibility_m` (rounded as the ATIS does, `10000` meaning 10 km or more); `clouds`, with `coverage` (`FEW`, `SCT`, `BKN`, `OVC`) and `base_ft` (feet **above sea level**, rounded to 500 ft), or `{ coverage = "CAVOK" }` when the ATIS would say CAVOK with clouds higher up, absent with no clouds, even when the ATIS would say CAVOK. A DCS cloud preset keeps its coverage (the mission's density is then 0, which the bot cannot read), and its base is read inside the preset's range, as the Mission Editor keeps it.
- `front` is the **front line** as the F10 map draws it: a list of segments, each `{ { lat, lon }, { lat, lon } }`, the edges between the cells of zones of different owners. It is empty when one side holds every zone.
- `territory` gives each zone's **cell** (the tinted territory of the F10 map): `zone`, `owner` and `polygon`, a list of `{ lat, lon }` points (Leaflet's order). The cells come from the same computation as the front; their outer edge is the box around the zones, widened by `territory.margin`.
- `convoys` lists the convoys still on the road, assault and supply alike (without saying which); `units` counts their vehicles alive; `group` is the convoy's group name, the same as the `group` of its vehicles in `units`. The website uses it to place each convoy's truck at its lead vehicle, even when two convoys of one side head for the same zone.
- `player_side` says which side is the players' (`"blue"` or `"red"`, the `player_side` of `campaign.yaml`): the bot and the website use it to choose the stock, the units and the supply they show the public; when it is absent they take blue.
- `sides` gives the players' side's credits and each side's resources, when they are counted: `resources` the ground stock, `air` the [air stock](#air-stock), and `priority_base` the base the side [concentrates](#concentration) on, while it does.
- `units` lists the units the map can place: `{ side, kind, type, role, group, lat, lon, mgrs, zone, detected, heading, speed }`, `elevation` on a ground unit, plus `route` on the first vehicle of each convoy and `threat` on an air defence unit.
  `kind` is `garrison` (a living unit of the garrison of a zone held by a side, at its **current** position in the world when its zone is awake; at its recorded point when the zone sleeps or the unit is not in the world yet; a neutral zone has none) or `convoy` (a vehicle of a convoy under way; `zone` is its destination, `route` the two ends of the axis the F10 map draws, as `[lat, lon]` pairs) or `aircraft` (an enemy AI aircraft in flight, [below](#sitac-aircraft)).
  A destroyed unit is no longer there: it moves to `losses` ([below](#sitac-losses)).
  `role` is the unit's family, which the website's map draws as an icon: `sam` (any piece of a surface-to-air missile system: launcher, radar, command post, and the MANPADS soldier), `aaa` (anti-aircraft artillery), `heavy_armor` (tanks), `light_vehicle` (light armour, armed vehicle, truck, car), `infantry` (soldiers) or `other` (artillery, early-warning radar, train, unknown type). The mission reads it from the type's DCS attributes: a new type is classified with nothing to update.
  `detected` is true for the players' side; for the other side it is a unit of a zone [detected](#intel), or of a convoy [detected](#convoy-intel), at the time of the save; an enemy unit a radar of the players' side sees is detected too. The file is not public: the bot filters by access level.
  `contacts` goes with an enemy ground unit detected that way: `{ blue = { age, left, lat, lon, mgrs, elevation, heading } }`, under the players' side, `age` in seconds since it saw the unit and `left` before the unit leaves the map; the position, where it saw it, is there only once the unit is lost from sight. The unit's own `lat` and `lon` stay its real position: the bot shows the pilot the other one.
  `heading` is where the unit points, in degrees from the **true** north (0 to 360), and `speed` its ground speed in m/s: a unit at its recorded point (a sleeping zone) stands still, `speed = 0`, facing the way it was placed.
  The mission turns the map's heading into a true one: the DCS map's north is off the true north by a degree or two over a theatre, which a web map would draw as a skewed vector.
  `threat` is an air defence unit's engagement range in metres (role `sam` or `aaa`): the longest maximum range of the missiles its type carries (`getAmmo`, `rangeMaxAltMax`), read once on a live unit of that type; a gun-only unit gets 3 000 m (`veafCampaign.GUN_THREAT`, an estimation: DCS gives a shell no range).
  A radar, a command post, and a launcher whose type no unit was read awake of during the mission carry no `threat`.
- `mgrs`, on every unit and every entry of `zones`, is the string DCS computes with `coord.LLtoMGRS` to 1 m (grid zone, 100 km square, then easting and northing as 5 + 5 digits), for example `37S BV 12345 67890`: the site displays it without converting anything.
- `elevation` is the terrain elevation, in whole metres above sea level, as DCS gives it (`land.getHeight`) and the F10 map shows it under the cursor. It is on every zone (at its centre, read once per mission: a zone does not move), on every unit that is not an aircraft, on every loss (where the wreck lies) and on every ejected pilot (under him, besides his `altitude`).
  An aircraft has no `elevation`: it has its `altitude`, in metres above sea level, and its [`pressure_altitude`](#sitac-aircraft). The live feed carries `elevation` with the ground units it moves.
  For any other point of the map, the website asks the bot for the terrain elevation, which the bot reads in DCS (route `/campaign/point` of the `campaign` plugin).
- `supply` gives, **per side** (`blue`, `red`), the supply network: `{ stock, per_hour, factories, routes, deliveries }`.
  `stock` and `per_hour` are the ground stock's points and its production per hour, `air_stock` and `air_per_hour` the air stock's; `sides[side].resources` stays as it is for the other readers.
  `factories` lists the side's factories: `{ zone, standing, total }` (buildings standing and total).
  `routes` gives, for each zone of the side, `{ zone, source, kind, delay }`: the zone that supplies it, its kind (`factory` or `depot`) and the delay in **seconds**; a zone no source reaches is `{ zone, cut_off = true }`, with no source.
  `deliveries` lists what is on its way: `{ zone, source, how, phase, eta, cost, route }`.
  `how` is `convoy` (a road convoy exists), `staged` (a static convoy stands in view), `timer` (nothing physical exists, only the delay: an isolated zone, or a zone that supplies itself before its convoy appears) or `helicopter` (a supply helicopter; a capture helicopter is not listed).
  `phase` is `waiting_calm` (the zone cannot be supplied: under fire, an enemy convoy near, an enemy on the ground), `waiting_delay` (the delay is running), `staged`, `on_road`, or `in_the_air` / `landed` for a helicopter.
  `eta` is the time left in **seconds** when it can be told (on the road, it is the straight line to the zone at `supply_speed`: an under-estimate; for a helicopter, the distance left to its landing spot at its cruise speed, 0 once landed); `cost` is the resource points the delivery was paid.
  `route` is the path, as `[lat, lon]` pairs: a convoy on the road follows the same axis as its entry in `units`; a helicopter, the line from its exact take-off point to its landing spot in the zone it supplies; a staged convoy, the point where it stands; a delivery waiting for calm or for its delay, the line from its source to the zone (one point for a zone that supplies itself).
  The lists have **no hole**, so that they stay lists once the bot converts them to JSON.

#### An enemy aircraft {#sitac-aircraft}

The `units` list also carries the enemy side's AI aircraft and helicopters **in flight**, whatever spawned them (campaign CAP, raid, bomber, QRA, Mission Editor group).
Left out: an aircraft on the ground, a group not activated yet, a unit with a human pilot (the `players` list has it), and an AWACS or tanker of the SUPPORT module (the `support` list has it).
The friendly AI aircraft are not listed.

| Field | Type | Unit, values |
|---|---|---|
| `side` | string | the enemy side: `"red"` when the players fly blue, `"blue"` when they fly red |
| `kind` | string | always `"aircraft"` |
| `type` | string | the DCS type, e.g. `"MiG-29A"` |
| `role` | string | the family, from the type's DCS attributes, first match in this order: `awacs`, `tanker`, `uav`, `helicopter`, `bomber`, `attack`, `fighter`, `transport`, `other` |
| `group` | string | the DCS group's name |
| `lat`, `lon` | number | degrees (WGS 84) |
| `mgrs` | string | as for any unit, e.g. `"37S BV 12345 67890"` |
| `altitude` | number | metres above sea level |
| `pressure_altitude` | number | the pressure altitude, in whole metres: what an altimeter set to 1013.25 hPa reads, hence the flight level. The mission works it out from the pressure DCS gives where the aircraft flies: the pressure and the temperature of the day both count. Absent when DCS gives no pressure |
| `heading` | number | degrees from the true north, 0 to 360, the players' aircraft's field in the live feed |
| `speed` | number | ground speed in m/s (the climb left out), the players' aircraft's field in the live feed |
| `detected` | boolean | true when a radar of the players' side sees it now, directly or by datalink |
| `name` | string | the DCS unit's name: **live feed only**, as for the ground units |

There is no `zone` and no `route`.
`detected` comes from `Controller:getDetectedTargets(Controller.Detection.RADAR, Controller.Detection.DLINK)`, asked once of each group of the players' side that holds a working radar: an AWACS, an EWR, a SAM's search or tracking radar, a warship, an AI fighter or helicopter with a radar.
The mission reads which types carry a radar from DCS (`Unit:hasSensors`, or the attributes `AWACS`, `EWR`, `SAM SR`, `SAM TR` when DCS cannot say), never from a list of types.
An aircraft's radar counts in the air only, and a human pilot's never: DCS gives no access to what it sees. Visual and optical detection do not count either: they are not on a controller's screen.
A pass of these radars stands for 10 s (`veafCampaign.DETECTION_SECONDS`) and nothing sticks: an aircraft no radar sees any more is `false` at the next pass.
Without any radar of the players' side alive, every enemy aircraft is `detected = false`.
A radar switched off sees nothing: a SAM Skynet IADS keeps dark until it is cued, or a SAM in alarm state green, marks no aircraft.
Even switched on, a SAM radar may report nothing: measured on 2026-12-12, a Patriot search radar alone, then with its command post, reported no fighter 100 km away for 5 min, when an EWR in the same place saw it.
In a campaign, a blue SAM may therefore add nothing to what the pilot sees; with no blue EWR (Northern Syria), the map shows no enemy aircraft once the AWACS is down.

Which view sees it, as the bot will filter it: the **game master** (`full`) sees every enemy aircraft; the **pilot** (`advanced`) and the controller see only those with `detected = true`, with their `altitude`, `pressure_altitude`, `heading` and `speed`; the **public** view carries no `units`.

#### A destroyed unit {#sitac-losses}

The `losses` list carries the destroyed units, which the website's map draws in grey on the "Pertes" layer.
It has the same fields as a unit of `units` (`side`, `kind`, `type`, `role`, `group`, `lat`, `lon`, `mgrs`, `elevation`, `zone`, `detected`), plus:

| Field | Type | Unit, values |
|---|---|---|
| `at` | number | the simulation time of the loss, in seconds; absent when the mission does not know it |
| `time` | number | the real time of the loss, in seconds since 1970 (UTC), for the site's timeline; absent when the DCS scripting environment gives neither `os` nor `io` and `lfs` |
| `by` | string | the name of the player who destroyed it, or `"ai"` for an AI; absent when no kill event said so |

`kind` says where the wreck comes from, and how long it stays:

- `garrison`: a dead unit of a zone's garrison, where its wreck is (at its recorded place when the mission did not learn it). It stays from one mission to the next, as the death the save records, and leaves the list when a delivery brings it back: the unit takes its colour back on the map. A loss of an earlier mission has neither `at` nor `by`, but keeps its `time`: the save writes it in the unit's record (`diedAt`).
  A zone that loses its whole garrison turns neutral and forgets its units: its wrecks then stay until the end of the running mission.
- `convoy`: a destroyed convoy vehicle; `zone` is the convoy's destination.
- `aircraft`: an enemy side AI aircraft or helicopter shot down, with no `zone`. As in `units`, a human's aircraft, an AWACS or a tanker of the SUPPORT module, and the players' side aircraft are not there.

A convoy or aircraft wreck stays only until the end of the running mission: the save does not keep it, so that the map does not fill with grey over the evenings.

`detected` is true for a loss of the players' side.
For a loss of the enemy side, it is true when its zone is **detected** at the time of the save (a wreck shows where the living unit would have shown: a zone that is only informed shows none), or when a player of the players' side destroyed it: they know what they hit.
It is also true for a convoy vehicle the players' side was detecting when it died, by a low pass or by a radar: it stays true until the end of the mission, even after the ten minutes of the low pass.
It is false otherwise, for example an enemy unit an AI destroyed in a zone the players do not see.

Which view sees it, as the bot filters it: the **game master** (`full`) sees every loss; the **pilot** (`advanced`) sees only those with `detected = true`; the **public** view carries no `losses`.

#### An impact {#sitac-impacts}

The `impacts` list carries where the missiles, bombs and rocket salvos of the running mission ended: the website's map draws them on the "Impacts" layer, for the game master only.
A weapon ends when DCS no longer has it: it hit something, reached the ground, or destroyed itself in the air.

| Field | Type | Unit, values |
|---|---|---|
| `lat`, `lon`, `mgrs` | number, string | the place: where the weapon was last seen, or where it was when it hit |
| `altitude` | number | metres above sea level; above `elevation` for a weapon that ended in the air |
| `elevation` | number | the terrain elevation at that place, in metres |
| `at` | number | the simulation time the mission saw the weapon gone, in seconds |
| `time` | number | the real time of the impact, in seconds since 1970 (UTC); absent when the DCS scripting environment gives neither `os` nor `io` and `lfs` |
| `firedAt` | number | the simulation time of the shot, in seconds; absent for an [unknown weapon](#unknown-weapons) |
| `type` | string | the weapon's DCS type (`AGM_88`); absent for an unknown weapon |
| `name` | string | its display name (`AGM-88C HARM`); absent when DCS gives none |
| `category` | string | `missile`, `bomb`, `rocket`, or `unknown` for an unknown weapon |
| `shooter` | string | the name of the player who fired, else the name of the unit |
| `shooterType` | string | the shooter's type (`F-16C_50`) |
| `side` | string | the shooter's side, `blue` or `red` |
| `count` | number | the rockets of a salvo; 1 for any other weapon |
| `target` | table | what the weapon hit, when DCS said so (`S_EVENT_HIT`): `type`, `side`, and `player` for a human's aircraft; absent otherwise |

What the mission follows:

- Missiles, bombs and rockets. Shells, gun bursts and torpedoes are left out. Cluster submunitions are not followed: only the dispenser shows, and it keeps the first target they hit.
- The rockets one aircraft fires less than `shots.salvo_seconds` (1 s) apart are one salvo: one weapon, the first rocket, with their `count`. A pod of 19 rockets is one impact.
- The mission looks at the weapons in flight every `shots.poll_seconds` (1 s). A weapon that hit nothing ends where it was last seen, up to one look before its end: a fast missile can end some hundred metres further.
- At most `shots.max_in_flight` (100) weapons are followed at once: a new one beyond that is not followed. At most `shots.max_impacts` (300) impacts are kept, the latest.
- The impacts stay until the end of the running mission, never from one mission to the next, like the convoy and aircraft wrecks. They are recorded with or without the [real time](#realtime).

Which view sees it, as the bot filters it: the **game master** (`full`) only; the pilot's and the public views carry no `impacts`.

##### An unknown weapon {#unknown-weapons}

A pilot can fire a weapon of a mod the server does not have, an AGM-88F for example.
DCS then does not tell the server about the shot: the mission cannot follow the weapon, and the map does not show it in flight.
DCS only tells of the hits, without saying which weapon made them.
The mission records them as an impact of category `unknown`, at the place of the target hit.

- The hits of one shooter less than 2 s and 150 m apart are one impact.
- An unknown weapon that hits nothing leaves no impact: DCS says nothing of it.
- DCS also leaves out the weapon of some hits of a player's stock weapons: a missile, submunitions, the shells of their gun. The mission gives them to the missile or the bomb it follows, and leaves out those of the gun.
- A hit with no shooter, or whose shooter is of no side (an explosion nearby), and a collision give no impact. The mission takes a shooter less than 100 m from what it hits for a collision.
- An unknown weapon that hits while its shooter fires their gun, or less than 5 s after, passes for shells: it leaves no impact.
- An unknown weapon that hits less than 2 km from a bomb of the same shooter, within the next 30 s, passes for that bomb's submunitions. It does not when DCS named what the bomb hit.
- Beyond `shots.max_in_flight` weapons in flight, the mission follows no new one: a hit DCS does not name is then an unknown weapon's, even for a stock weapon.

The next five lists use the **field names of Foothold's save**, so that the sitac shows them as it shows Foothold's.
They are as fresh as the save: one every `save_seconds` (60 s) of simulation, and none while the server is paused.

- `players`: each player in a slot, both sides, with his side, aircraft and position (`altitude` in metres), and his [`pressure_altitude`](#sitac-aircraft).
  `callsign` is his slot's callsign as DCS gives it (`Unit.getCallsign`, "Enfield11"), absent when DCS gives none.
  `spawnedAt` is the mission time, in whole seconds, of his birth in that aircraft: a respawn in the same slot gives a new one. The website's contact card belongs to the pair "player + spawn". When the script did not see his birth, it is the time it first saw him.
- `playerStats`: the ranking, by pilot name. `Points` is the total of the credits he earned; `Air`, `Helo`, `SAM` (all the ground-based air defence), `Ground Units`, `Infantry` and `Structure` count what he destroyed; `Deaths` his deaths, `Warehouse delivery` his weapon deliveries.
  These figures are kept in the save and start from zero with the campaign. A capture is credited to no pilot: it does not show in the ranking.
  A pilot of the players' side is in it as soon as he takes a slot, at zero if he has earned nothing yet.
- `ejectedPilots`: the players' side's pilots on the ground the CSAR waits to rescue, AI included; `lostCredits` gives the credits he carried, lost at the ejection (a rescue does not give them back); `elevation` the terrain elevation under him. A pilot picked up leaves the list.
- `missions`: the [task board](#tasks), with the title the F10 menu gives; `description` gives an air superiority task's progress; `kind`, `zone` and `reward` on top of Foothold's.
- `support`: the players' side's [AWACS and tankers](#support), where they fly, with their kind (`awacs`, `tanker_boom`, `tanker_basket`, `tanker_both`, `tanker`), their frequency in MHz, their TACAN and their [`pressure_altitude`](#sitac-aircraft); one destroyed has only its name and `alive = false`.
  One in flight also carries `route`, its waypoints **as planned** in the editor (`latitude`, `longitude`, `altitude` in metres, `speed` in m/s), and `orbit` when a waypoint holds an Orbit task: `pattern` (`Race-Track` or `Circle`), `altitude`, `speed` and `points`, one point for a `Circle`, two for a `Race-Track` (the waypoint holding the task and the next one: DCS flies the leg between the two). This is the editor's plan, static: it follows neither the aircraft nor an orbit the support module moved. It is read once per aircraft, capped at 40 waypoints, and absent when the mission has none.
- `bullseye`: the bullseye of each side the mission declares one for, `{ latitude, longitude }`; a side with none is absent.

The enemy's units, zone by zone, are never there: that is the [intelligence](#intel) rule.

## The map on the website {#site-map}

The campaign map is a page of the website: <https://www.veaf.org/campaign>.
The bot's `campaign` plugin reads `persistent.state` and `persistent.state.b` on the server, keeps the most recent one that is whole, and serves its `sitac` block to the website.
The website refreshes the map every 30 seconds; it is as fresh as the save (see below).

**Three levels, by the campaign's server.**
The website takes the level from the campaign's DCS server, as in game: a campaign is private when its server has a password ([who is a pilot](persistent-campaign/site-map.en.md#who)).

| Level | Who | What is shown |
|---|---|---|
| Visitor | everyone; on a private campaign, an account neither cadet nor member | zones, front, territory, links, convoys, credits, players, support (tankers and AWACS, with their racetrack), and only the players' side resources |
| Pilot | a cadet or a member on a private campaign, any signed-in account on a public one, the controller (same view, with their tools, in a **Controller** profile) | also: the detected units (`units` with `detected`), their losses and the detected enemy losses (`losses`), and the supply network (`supply`) of the players' side |
| Game master | `ROLE_CAMPAIGN_GAMEMASTER` | everything: undetected enemy units, every loss, and the resources and supply of both sides |

The filter works twice: the bot gives `units`, `losses` and `supply` only to the levels entitled to them, and the website removes again whatever the user's level does not allow, whatever the bot answered.
`player_side` tells the bot and the website which side to talk about in the public and advanced views.

**On the map.**

- A click on a unit or a zone opens a panel with its coordinates in degrees, minutes, seconds (cut from `lat`/`lon`) and in MGRS, the `mgrs` string as DCS wrote it, with no conversion.
- A button in the top bar enlarges the map in the same tab; the [map page](persistent-campaign/site-map.en.md) describes everything the pilot sees.
- Base maps are Satellite, Plan, Relief and, depending on the block's theatre, Olympus; the layers (zones, convoys, players, support, and, for the levels that see them, units and supply) can be ticked.
  The browser remembers the base map and the unticked layers from one visit to the next.
- A **profile** selector (Public, Pilot, Controller, Game master) shows what a lower level sees, up to the user's real level.
  The page opens on Public (on Controller for a controller, on Game master for a game master), and the **Personnalisation** menu unticks capability by capability (units, supply, the other side's resources…).
  A profile grants nothing more: it only filters what the server sent.
  The bot does not know the Controller profile: it gives the controller the `advanced` view, as it does the pilot.
- At pilot level, the **Ravitaillement** layer draws each delivery along its `route`, and the panel lists the routes with their delay, and the deliveries with their mode (`convoy`, `staged`, `helicopter`, `timer`), phase, cost and time left: these are the `supply` fields described above, and the rules of the [network](#network) (static convoy visible for `network.staging_seconds`, a factory building rebuilt after at least `factory.rebuild_seconds`, an attacked zone not supplied).

**For the website administrator.**
A campaign role is given by hand (Administration, Users) or from Discord: in Administration, Discord roles, a row maps a Discord role id to a site role. One Discord role can have several rows, so give several site roles; only the exact duplicate is refused.
The roles are then granted or removed at login and every hour, from the member's roles on the VEAF Discord server; a linked Discord account is required.
On the server side, the `VEAF-Servers` Caddyfile lets through to the bot, from the website's address only, `/serverapi/campaign/list`, `/serverapi/campaign/sitac` and `/serverapi/campaign/live` as GET, and `/serverapi/campaign/live/lease` as POST.
The last two serve [real time](#realtime).

### Real time {#realtime}

The save is written again only every `save_seconds` (60 s): refreshing the map faster shows nothing new.
To follow the aircraft closely, the mission also sends positions straight to the bot, but only on demand.

- The bot's `campaign` plugin opens a **lease** by calling `veafLive.lease(seconds)` in the mission (the VMCT module that carries the live feed of [any mission](GUIDE.en.md#live-map), campaign or not): 60 s by default, 300 s at most.
  The website renews the lease while a pilot, a controller or the game master keeps the "Temps réel" (real-time) switch on, and while the SITAC records the flight (its [memory of the last two hours](../pilot/sitac-recording.en.md#memory), as soon as a player is on the server); with no renewal, the mission stops by itself when the lease runs out.
  The website reads the positions once a second for everyone watching the same campaign: ten open browsers make as many reads as one.
  It forwards the lease to the bot at most once every 20 s: every 30 s for a lone browser, every 20 s while the SITAC records.
- During the lease, the mission sends the bot the players' aircraft every `realtime.players_seconds` (1 s): position, heading, altitude and speed; the enemy AI aircraft go with them, at the same rate, with their `detected` flag.
- The missiles, bombs and rocket salvos in flight go with the players' aircraft, at the same rate (the message's `weapons`, below). The bot gives them all to the game master; to a pilot and a controller, it gives only those of their side.
- It also sends the ground units every `realtime.ground_seconds` (3 s), in batches of `realtime.batch_units` (50) per tick, so that no tick walks every unit.
- With no lease, the mission sends nothing. Without DCSServerBot, it sends nothing either and reports no error.
- At each capture, the mission starts a save and, once the file is written, asks the bot to read it again (`campaignRefresh`): the zone changes colour on the map without waiting for the next read. This push goes out with or without a lease.

The messages sent to the bot, through `dcsbot.sendBotTable`:

| `command` | Content |
|---|---|
| `campaignLivePlayers` | `time`, `started` (when the mission run started, in real time), `side` (the players' side; absent outside a campaign, where both sides play), `players`: the shape of `players` in the `sitac` block (`coalition`, `unitType`, `playerName`, `latitude`, `longitude`, `altitude`, `pressure_altitude`), plus `name` (the unit), `heading` (degrees from the true north) and `speed` (ground speed, m/s), `callsign` and `spawnedAt` as in the block, and `objectId`, the aircraft's DCS object id, the one SRS gives its clients as `unitId`; a players' side aircraft also carries `fuel` (its internal fuel, a fraction of a full internal tank, above 1 with external tanks) and `weapons` (a list of `{ name, count, kind }`, `kind` one of `missile`, `rocket`, `bomb`, `torpedo`, guns left out; an empty list when it carries nothing), never an enemy one; `aircraft`: the enemy AI aircraft in flight, each [an enemy aircraft record](#sitac-aircraft) with its `name`; `weapons` (the message's own, not a player's): the missiles, bombs and rocket salvos in flight, each with `id` (the same through its flight), `latitude`, `longitude`, `altitude`, `heading` (degrees from the true north), `speed` (m/s), and `type`, `name`, `category`, `shooter`, `shooterType`, `side` and `count` as in [an impact](#sitac-impacts) |
| `campaignLiveUnits` | `time`, `pass` (the pass number), `first` (rank of the batch's first unit in the pass), `count`, `total` (units in the pass), `last` (true on the batch that ends the pass), `units`: the shape of `units` in the `sitac` block, plus `name`; no aircraft (they go with `campaignLivePlayers`) |
| `campaignLiveAirfields` | `time`, `airfields`: a list of `{ id, name, side }`, the side that holds each airfield; outside a campaign, also `bullseye`: each side's, in the shape of the `sitac` block. It is sent when the lease opens, at each renewal and each time an airfield changes hands |
| `campaignRefresh` | `time`, `captures`: the list of `{ zone, side }` the save just written holds |

## Sleeping zones {#dormancy}

Away from the players, a zone has no unit in the world: its garrison is only a line of the save, losses included.
It comes back exactly as it was:

- **always**, when it is within `front_depth` (40 km) of the front line drawn on the map, or connected to a zone of another side, or targeted by a sortie: an enemy going round finds someone there;
- when an **enemy player's aircraft** comes within `wake_radius` (60 km), or within its air defence's reach plus `reach_wake_margin` (20 km) when that reach is longer;
- when an **enemy aircraft in the air**, AI included, comes within its air defence's reach plus `reach_wake_margin`: a long-range SAM therefore wakes much earlier than a zone with guns only;
- when an **enemy ground group** that is no garrison (a convoy, troops dropped, a spawn) comes within `ground_wake_radius` (10 km);
- when a **player of its own side** is within `friendly_wake_radius` (5 km) of its centre, landed, or in the air lower than `friendly_wake_altitude` (300 m) above the ground and slower than `friendly_wake_speed` (150 km/h): a helicopter coming to load finds its base guarded. A friend passing high or fast wakes nothing.

Among AI aircraft and ground groups, only a zone's enemies wake it; vehicles placed in the editor and aircraft not yet activated wake nothing.
A defence's reach is its missiles', read from DCS while the zone is awake and kept in the save; a zone never seen awake has an assumed reach (75 km with a long-range SAM, 40 km with a medium-range SAM, 20 km otherwise).
It disappears when nobody has come near for `sleep_seconds` (600 s), except near the front.
Awake, a zone keeps its garrison `sleep_margin` (20 km) farther than it wakes: a player hovering around 60 km does not make it disappear and appear again.
Asleep for less than `wake_rest_seconds` (300 s), it wakes for the front, a sortie or a player only, not for an AI aircraft passing by.

At most `max_awake_zones` (12) zones of the rear are awake at once; the front and the targets of sorties do not count.
When the cap is reached, a zone wanted by a player takes the place of a zone only AI wants, or of a zone wanted by a player farther away; a zone wanted by a friendly player comes after all the others; between zones wanted by AI, the first keeps its place, so that passing aircraft do not make zones appear and disappear in a loop.
Only one zone wakes per 10-second beat, so the whole front does not appear in one go.
Its garrison comes group by group, about `wake_units_per_beat` (10) units per beat, its long-range battery last, a group never split (a launcher apart from its radar does not fire): Hama's 42 units in one go froze the server; the garrison of a zone just taken comes the same way.

## A front that moves on its own {#front}

- **Counter-attacks**: every `attack_seconds` (900 s), a side listed in `attacks` (red by default) sends an assault convoy against the weakest enemy zone it borders.
  Only those sides send convoys on their own toward a neutral zone too; the players' side buys theirs (F10 → Other → VEAF → Campaign → Assaults), unless it is listed too (see [Friendly assaults](#friendly-assaults)), and no automatic convoy leaves for a zone a convoy of the same side already drives to.
- **As many convoys as there are players to stop them**: a side has one assault convoy on the road per `players_per_convoy` (4) enemy players armed to stop one, rounded up, at least 1, at most `max_convoys` (3); assaults on a neutral zone count too, and wait for a free place.
  A player counts in a slot, airborne or on the ground, carrying bombs, rockets or air-to-ground missiles (Maverick, Hellfire, APKWS…); a fighter armed for air-to-air only, or a SEAD aircraft carrying anti-radiation missiles only, does not, nor does the gun.
  A convoy already on the road stays there when players leave: the count only decides whether a new convoy leaves. On 2026-11-20, with three players, red kept three convoys on the road all evening.
- **A counter-attack goes where the players are not**: a zone is defended when one of those players is within `defended_radius` (30 km) of its centre; the counter-attack takes the weakest undefended zone, and the weakest of all only when every one is defended.
  The players hear of the convoy as before and can turn back: the rule makes them choose between defending and attacking, it does not hide the attack.
- **An assault convoy drives at `assault_speed` (55 km/h)**, a supply convoy at `supply_speed` (70 km/h), without dispersing under fire; at its departure, `dcs.log` gives the length of its road, the time it needs and when it will be retired, then every `convoy_report_seconds` (300 s) its distance to its target and whether it moves on, stands still or turns back.
  Under aircraft it drives on; if it falls back before a stronger ground force for `fall_back_seconds` (120 s) without taking its road again, its assault is over: it is retired.
- **A convoy that will not arrive frees its place**: once its target is its side's (a helicopter took it first), when it falls back, or after the time its road needs (half as long again as expected, `convoy_timeout`, 2,700 s, at least), it is taken off the map and the price of its survivors goes back to its side; on 2026-11-17, at 20 km/h on roads of 40 to 60 km, the 45 minutes retired every convoy before it arrived.
  **Never in front of the players**: a convoy to retire stays in play while a player is within `wake_radius` of it, or it was in contact in the last `retire_quiet_seconds` (300 s) — a shot fired or taken, an enemy newly in sight, but not its own attempts to drive onto an enemy it does not reach; its losses count, and only its survivors when it leaves are given back. On 2026-11-19, Aleppo's assault on Menagh vanished under a player's fire.
- **The other side is told at once** of a convoy leaving, and sees its axis on the map.
- **Resupply**: a delivery to a damaged friendly zone brings back the dead units of its first damaged group, **paid from the side's [resource](#resources) stock** at the price their spawn would cost, cheapest first; what the stock cannot pay stays dead (a side whose resources are not counted gets the whole group back).
  Deliveries are: a "Zone supplies" crate set down in the zone, CTLD 2 troops deployed in the zone (the spy team and the JTAC teams excepted), a supply helicopter landed in it.
- **AI helicopters**: every `supply_seconds` (600 s), a side listed in `supply` (red by default) sends a helicopter (`helicopter`, a Mi-8MT for red, a UH-1H for blue) to a neutral zone it borders, which it takes by landing there, or else to its most damaged zone, which it resupplies; `max_helicopters` (2) in the air at most, and one that has not landed in time is removed: its route's flight at 40 m/s, times 1.5, plus 5 minutes for the start-up and the landing, and at least `helicopter_timeout` (1,200 s); `dcs.log` says it when it leaves (`… leaves [Bassel Al-Assad] to resupply [Jisr al-Shughur], 57 km, timeout 41 min`). On 2026-11-22 the fixed 20 minutes removed on its way every Mi-8 sent 57 km away, and the next one left at once.
  The other side is told when it leaves, to intercept it.
  One that lands again away from its zone has failed at once, and `dcs.log` says where it landed.
  In an airfield zone it lands on the field; in any other zone (a town, a point), on the clear spot nearest the centre, within 60 % of its radius: sent to Afrin's centre, four Mi-8 turned back at once.
- **The AI remembers what fails**: after `route_failures` (2) helicopters or assault convoys of a side failed in a row to the same zone, that side sends nothing of the kind there for `route_failure_seconds` (3,600 s); a success clears the count.

## Enemy air {#air}

- **CAP**: the enemy keeps one CAP up per `air.cap_per_players` (1) players of the [opposition level](scripts/veafQraManager.en.md#opposition-level), over its front zone nearest our fighters.
  That level follows the **fighters** in the air: the players carrying a radar-guided air-to-air missile (the `air_to_air` follow, set by default when the mission follows nothing else). Helicopters and attack airplanes (A-10, Su-25, AV-8B…) do not count: when no fighter flies, no CAP takes off.
  Its patrol circle (40 km at most) stops 15 km short of our zones' air defence reach; when even a 5 km circle would be in their reach, it takes the next front zone, and does not fly when none suits: it does not throw itself at our SAMs.
  It engages our combat airplanes; a helicopter or an attack airplane it detects is engaged only on a draw of `air.cap_helicopter_chance` (25 %), made once per aircraft, as Foothold's `InvisibleA10` option.
  Since 2026-12-13 it keeps one per fighter (one per two before): Foothold keeps two for one player, three for two. Its default CAP is a MiG-29S with four R-77, as Foothold's: on 2026-12-12 the CAP's MiG-29A fired only R-60s and R-73s before Rex's F-15E shot them down from 30 km.
  It also **goes for** a player it would engage who is out of its circle but within 30 km of it (`CAP_COMMIT_MARGIN`), and lets go when he leaves that distance; it does not follow him under the air defence of our zones. Before 2026-12-01 it engaged only what its own radar showed inside the circle (22 km over Hama), and a player at 40 km was never met. At most `air.max_flights` (6) flights are up at once, strikes and CAP together.
- **Light sweeps**: with no fighter up, every minute a roll of `air.sweep_chance` (20 %) may send one light aeroplane (`air.<side>.sweep`: an L-39ZA with two R-60M by default; a Su-25 needs a loadout of the shipped list) after the nearest helicopter or attack airplane within 50 km of a zone of the enemy side, from its nearest usable airfield. It is paid from the side's [air stock](#air-stock) like any sortie, and `air.sweep_cooldown_seconds` (1,800 s) must pass before the next one. It attacks that player's group only.
- **Strikes**: every `air.strike_seconds` (900 s), a CAS strike (on the zone with the most units) or a SEAD strike (on the one with the most air defence), in turn, on a zone bordering the enemy's territory.
  A CAS strike leaves out a zone under a measured air defence of 15 km or more (a Hawk, an SA-6), the zone's own or a neighbour's: that is the SEAD's job.
  A strike opens fire only on its zone's ground units (ROE open fire, not weapons free), even with air-to-air missiles on board: on 2026-11-22 a Su-25, weapons free, shot the AWACS down with its R-60M.
- They **take off** from the nearest enemy airfield, hot on free stands (shelters first, open stands after; a large aircraft, bomber or transport, never in a shelter), or from the runway when there are not enough; no airfield, no sortie. So do the CAP, the BARCAP and the Hunter; the flights of a [bomber raid](#bombers) take off from the runway, save a bomber that can taxi on no field in reach.
  Nothing takes off from an airfield within `takeoff_threat_range` (40 km) of an enemy air defence whose reach was measured (a Patriot would shoot the aircraft down while they climb); the reach DCS gives is the missile's against a high target, much longer than the range at which the SAM sees an aircraft taking off, hence this cap, an estimation to tune.
  No aeroplane of the AI leaves a field whose longest runway is shorter than `min_runway_length` (1,500 m), and one flight at a time leaves a field's runway: on 2026-11-17 fifteen aircraft sent from Taftanaz piled up on one spot of its strip and never took off.
  A flight still on the ground `takeoff_timeout` (600 s) after its spawn is taken away, its price back in the stock, and its field sends no aeroplane for `grounded_seconds` (3,600 s).
  Nothing takes off from an airfield a player of the other side flies within 10 km of: on 2026-12-12 MiG-29s spawned under Rex's nose, over the field he was attacking. The nearest other field sends the flight, and none leaves when the side has no other.
  A **SEAD** flight takes off all the same: putting that defence out is its job, and what it destroys frees the field for the strikes.
  Otherwise the sortie leaves from another airfield, or does not leave, and `dcs.log` says so (`[CAMPAIGN DECISION] nothing of red takes off from [Senaki]: it is under the air defence of [Kobuleti]`).
  `air.max_flights` (6) flights in the air at most per side.
- **Pilots' skill**: every aeroplane the campaign flies (the AI's CAP, strikes, raids, sweeps and Hunter, and the flights bought in the shop) has the skill `air.skill`, `Excellent` by default (`High` before 2026-12-13); DCS's values are `Average`, `Good`, `High`, `Excellent` and `Random`.
- **Hunter**: a player flying a fighter on a kill streak (between 8 and 16 on the ground, or between 4 and 8 in the air, drawn once per life) then has a 10 % chance at every kill to have two enemy fighters scrambled at that player, whose side is told.

Aircraft are declared by type and loadout **by the name** the Mission Editor gives it; the tools check both and turn them into pylons, so the mission needs no aircraft template.

```yaml
dynamic:
  air:
    red:
      cap:  { type: MiG-29S, loadout: "R-77*4,R-73*2,Fuel-1500", count: 2 }
      cas:  { type: Su-25, loadout: "FAB-250*4,UB-13*2,R-60M*2,Fuel*2", count: 2 }
      sead: { type: MiG-27K, loadout: "Kh-25MPU*2,R-60M*2,Fuel", count: 2 }
    blue:
      cap:  { type: F-15C, loadout: "AIM-9*2,AIM-120*2,AIM-7*4,Fuel*3", count: 2 }
```

These are the defaults, made for the `MODERN` era: a campaign of another era declares its own.
A `COLD_WAR` campaign keeps the MiG-29A with `R-73*2,R-60M*2,R-27R*2` for red's CAP on its own: the R-77 entered service in the 1990s.
An unknown loadout is refused by `campaign validate`, with the list of the type's loadouts.

## The friendly CAP {#friendly-cap}

A side listed in `cap` keeps a CAP up on its own, without the [shop](#shop).
By default, `cap: [red]`: only the enemy keeps one.
For a campaign whose players fly blue, `cap: [red, blue]` adds the friendly CAP.
The players' enemy keeps its CAP whatever the list says: it is sized on the players (see [the enemy air](#air)).

- **When**: a friendly CAP takes off as soon as an enemy fighter is in the air: a CAP, a sweep, or an enemy player armed for air combat.
  Only one flies at a time.
  It is replaced when lost, as long as the side can pay for it.
- **Where**: over our front zone nearest the enemy fighters, from our nearest airfield.
  Its circle stops 15 km short of the enemy air defence's reach, as the enemy CAP's does.
  It goes for an enemy fighter within 30 km of its circle.
- **Who pays**: the side's [air stock](#air-stock), at the price of its aircraft (`air.<side>.cap`, two F-15C by default for blue).
  The players' credits are not used.
  A flight stuck on the ground is taken away, and its price goes back to the stock.
- **The players are told** when it leaves: "Friendly CAP up: 2 F-15C take off from Kobuleti to cover Poti within 30 km."
  It does not show on the web map yet.

Three safeguards keep it from emptying the stock, as DCS's AI often loses its aircraft:

- **A budget per hour**: a side's automatic sorties spend at most `resources.auto_share` (25%) of its air stock over a sliding hour; that stock counts an hour of its bases' production too, without which 25% of the 220 starting points would not pay a CAP of 60.
  Beyond that, `dcs.log` says so once: `blue sends no CAP: its automatic sorties spent their 25% of the stock this hour (… points left, a CAP costs …)`.
- **The reserve**: as every sortie of the AI, it does not leave if the air stock would drop below `resources.reserve` (100).
- **A back-off after failures**: a CAP shot down, or stuck on the ground, with no kill counts as a failure.
  After `route_failures` (2) failures in a row over a zone, the side sends no CAP there for `route_failure_seconds` (3,600 s), and takes its next front zone if it has one.
  A CAP that shot an aircraft down clears the count; a CAP back home with no loss counts for nothing.

## Friendly assaults {#friendly-assaults}

Add the players' side to `attacks` and its assault convoys leave on their own: the players then have convoys to protect, without going through the shop.

```yaml
dynamic:
  attacks: [red, blue]
```

- **When and where**: like the enemy's counter-attacks, every `attack_seconds` (900 s), against the weakest enemy zone bordering ours, and toward a neighbouring neutral zone.
  Against an AI with no player, only one of our assault convoys drives at a time; a bought convoy counts too.
- **The players are told**: a message at the departure, an "Escort the assault convoy" [task](#tasks) whose mark follows the convoy, a reminder to each pilot who takes a slot, then a message at `intel_close_km` (15 km) from the target.
- **Who pays**: the side's ground stock, not the players' credits.

The same safeguards as the friendly CAP's protect that stock:

- **A budget per hour**: at most `resources.auto_share` (25%) of the ground stock, counted apart from the air stock.
- **The reserve**: no convoy leaves if the ground stock would drop below `resources.reserve` (100).
- **A back-off after failures**: after `route_failures` (2) convoys lost in a row toward a zone, the side sends nothing there for `route_failure_seconds` (3,600 s).

`dcs.log` tells each departure, and each refusal once: `blue sends no assault on [Senaki]: …`.
Bought assaults are not limited by these rules.

## Events {#events}

Two events happen on their own, only while at least one player of the side is flying:

- **A convoy calls for support**: one of our convoys, assault or supply, that fires or is fired at calls the players, once per convoy.
  A "Support the convoy under attack" [task](#tasks) appears.
  It pays 200 credits if the convoy arrives, or if nothing is fired any more for `retire_quiet_seconds` (300 s).
  It costs the side `events.support_penalty` (150) credits if the convoy is destroyed; the balance never drops below zero.
  If no player flies any more when the convoy is destroyed, or the convoy is withdrawn before it arrives, the task is withdrawn and neither pays nor costs anything.
- **A JTAC drone joins an attack**: when an enemy zone has just lost a unit or a building and a player flies within `events.jtac_range` (30 km), an MQ-9 arrives over it and lases its targets, code 1687.
  The zone is then [detected](#intel).
  It stays `events.jtac_seconds` (1,800 s), or until the zone falls.
  Only one event drone flies at a time, and the next one waits `events.jtac_cooldown_seconds` (1,800 s).
  The side's air stock pays for it, with the same safeguards as the friendly CAP.
  When the players' side is in `cap`, the drone leaves only if the hour's budget can still pay a CAP after it: a small campaign with a friendly CAP may therefore never see it, unless `resources.auto_share` is raised.
  It does not come over a zone that already has a drone bought in the shop.

`events.convoy_support: false` and `events.jtac: false` each switch their own off.

## Credits and shop {#shop}

The players' coalition has an account, saved with the campaign: `economy.start_credits` (500) at the start.

| Gain | Setting | Default |
|---|---|---|
| a player destroys a ground unit | `economy.kill_ground` | 10 |
| a player destroys a SAM (a unit the ranking counts as `SAM`: DCS attribute `SAM related` or `Air Defence`; a MANPAD shooter (Igla, Stinger) or its command post counts, although they are infantry too) | `economy.kill_sam` | 30 |
| a player shoots down an aeroplane or a helicopter | `economy.kill_air` | 50 |
| a player destroys a building of an enemy zone (a [factory](#zone-kinds), a depot) | `economy.kill_building` | 100 |
| a pilot brings downed pilots the CSAR module set down back to the MASH, per pilot, to that pilot | `economy.rescue` | 200 |
| a zone taken | `economy.capture` | 200 |
| a delivery to a friendly zone | `economy.delivery` | 100 |
| a [task](#tasks) done | `tasks.rewards` | 200 to 400 |

These rewards are Foothold's, proven on its servers (2026-11-20).
A player's kill — a unit, a SAM, an aircraft or a building — pays in two parts: `economy.landing_share` (50 %) of it is held until the pilot lands at a friendly airfield, FARP or carrier, and lost on an ejection, a death or a crash; the rest is earned at once.
Both parts go to the coalition's account.
A ground unit destroyed counts even when DCS no longer finds it by name at the kill: its side is asked of the DCS object, else of the campaign's garrisons, assault convoys and aircraft.
The other gains, which no single pilot carries, are paid whole.

### My earnings {#my-earnings}

F10 → Other → VEAF → Campaign → **My earnings** → Show: each pilot reads his own figures, to him alone.
In a group of several player slots, the entry has one submenu per pilot, under his callsign.

- **This session**: what he earned, by reason (kills, bonus banked at landing, rescues, weapon deliveries).
  The session is the one of the log's `CREDITS SUMMARY`: it starts again when nobody is left in a slot, never under a pilot who is flying.
- **Held in your aircraft**: the share of his kills his aircraft holds until it lands at a friendly airfield, FARP or carrier.
- **Campaign**: his total since the campaign started, and his rank among the pilots.
- **Score**: his kills by category (aircraft, helicopters, air defence, ground units, infantry, buildings), his weapon deliveries and his deaths, only what is above zero.
- **The team**: what captures, tasks and network deliveries brought the whole side during the session.

A pilot who has earned nothing yet reads "nothing yet this session".

F10 → Other → VEAF → Campaign → **Shop**: each item lists the zones it applies to.
A purchase refused (no target left, nothing in reach) costs nothing.

| Item | Effect | Price |
|---|---|---|
| JTAC drone | an MQ-9 over an enemy zone, lasing (code 1688); the zone is reconnoitred too | 300 |
| Illumination | illumination flares over a zone | 50 |
| Smoke on targets | red smoke on three units of an enemy zone | 50 |
| Intel | the composition of an enemy zone for an hour | 150 |
| Friendly CAP | a CAP of our side over one of our zones | 400 |
| BARCAP | a CAP of our side held in front of an enemy zone, out of its air defence's reach, to cover the helicopters and aircraft going to strike it | 400 |
| Capture helicopter | a helicopter that goes and takes a neutral zone | 250 |
| Resupply helicopter | a helicopter that goes and resupplies one of our damaged zones | 200 |
| Escorted bomber raid | a [combined raid](#bombers) — BARCAP, SEAD, bomber — on an enemy zone, its buildings first | 1300 |
| Unescorted bomber raid | the bomber alone, with no BARCAP nor SEAD: it gets through or is shot down | 600 |
| CAS flight | an attack flight of our side (`air.<side>.cas`) that strikes the ground units of an enemy zone, then flies home; one in the air at a time | 500 |
| SEAD flight | a SEAD flight of our side (`air.<side>.sead`) that strikes the air defence of an enemy zone, then flies home; one in the air at a time | 600 |
| Escort for my group | two fighters for the buyer's group, starting in the air over our nearest airfield: an airplane gets the DCS escort task; a helicopter, too slow for fighters, a 15 km CAP over it, moved when it has gone 8 km. In each pilot's menu | 300 |
| Tanker | one item per tanker `economy.tanker` names — one name, or a list: the boom and the basket —, which it respawns (an asset of the mission), then [places](#support) out of reach again; absent without one | 300 |

The **assault convoy** is bought in credits too, but elsewhere: F10 → Other → VEAF → Campaign → **Assaults (300 cr.)**, one entry per zone of ours and neighbour we do not hold.
An armoured convoy leaves the first for the second at once; it is open to every pilot of the players' side, without the VEAF password, like the shop.
It is refunded when no convoy leaves (nothing left in reserve), and refused with nothing charged when the start zone is no longer ours, the target already is, or a convoy is already on its way.
The convoy cap (`max_convoys`) holds back only the convoys the AI sends on its own, never a bought assault.
Outside a persistent campaign the order is free and stays reserved to senior pilots.
The BARCAP holds on the axis between the enemy zone and our nearest airfield, at the first point where its 15 km circle stays 15 km out of the reach of **every** enemy air defence (not only the target zone's), its centre thus 30 km beyond; when no point of the axis is out of reach, it holds over its airfield.
The reach is measured on the missiles the zone's units carry when it is awake; a sleeping zone is assumed to reach 75 km when it holds a [long-range SAM](#long-range-sams), 40 km when it holds a medium-range one, 20 km otherwise, and the message says so.

The CAS and SEAD flights are the [enemy air](#air)'s strikes, flown by our side's aircraft: they take off from our airfield nearest the zone an aircraft may leave from (a runway long enough, not under an enemy air defence, but for the SEAD), and the message says which.
The SEAD leaves at once: it does not wait for a player's order (Foothold's "push on command", not done).

Prices change in `economy.prices` (`jtac`, `illumination`, `smoke`, `intel`, `cap`, `barcap`, `capture`, `resupply`, `bomber` (escorted raid), `bomber_alone` (bomber alone), `cas`, `sead`, `escort`, `tanker`, the [zone upgrades](#upgrades) by their name, and `assault` for the assault order of F10 → Other → VEAF → Campaign → Assaults, 300).
What the players buy is paid in credits, never from the [resources](#resources).
The flight a purchase sends at once (a raid's bomber, the CAP, the strike), still on the ground `takeoff_timeout` (600 s) after its spawn, is taken away like the AI's: the purchase is refunded in credits, once, its raid ends with all its flights, and the side gets a message that says so ("Unescorted bomber raid could not take off from Hatay: taken away, 600 credits back, balance …").
The escort, SEAD and BARCAP of an escorted raid leave afterwards: stuck on the ground, they are taken away the same way, with nothing back, since the bomber has left.
The field sends no aeroplane for `grounded_seconds` (3,600 s), so that the next purchase does not get stuck at the same place.
A bought helicopter (capture or resupply) lost before it got more than 5 km from its start (`veafCampaignOps.HELICOPTER_REFUND_RADIUS`) is refunded the same way, once; lost farther, shot down or not, it gives nothing back.
On 2026-12-12 a bought capture UH-1H aborted 5 s after its take-off, no shot and no hit seen, and its 250 credits were lost.
Every refused purchase is also written in `dcs.log` with its reason (`refused [capture] for [Bassel Al-Assad]: …`), and the line of a lost helicopter says what DCS still answers of it: whether its unit is still in the world, its life, in the air or on the ground, its distance from its start.

### Zone upgrades {#upgrades}

F10 → Other → VEAF → Campaign → Shop → **Zone upgrades** → one of our zones: a group bought that joins the zone's garrison, as Foothold's "Zone Upgrades".

| Upgrade | Name in `economy.prices` | Group | Eras |
|---|---|---|---|
| Hawk battery | `hawk` | `hawk` of `veaf-units.yaml` | cold war, modern |
| NASAMS battery | `nasams` | `nasams` | modern |
| IRIS-T SLM battery | `iristslm` | `iristslm` (Currenthill pack, shipped with DCS) | modern |
| Patriot battery | `patriot` | `patriot`; one per zone | modern |
| Avenger section | `avenger` | `avenger_squad` | modern |
| Rapier battery | `rapier` | `rapier_radar` (with its Blindfire radar) | cold war, modern |
| Gepard section | `gepard` | three Gepards and a lorry | cold war, modern |
| Infantry section | `infantry` | drawn as the garrisons' are | all |
| Armour platoon | `armor` | drawn as the garrisons' are | all |

- The group is placed as the garrison is, off the concrete and the buildings, then is part of it: saved, put to sleep and woken with the zone, reinforced by the deliveries at its units' price, lost with the zone.
- A zone holds `economy.upgrades_per_zone` (2) bought upgrades; the shop refuses the next one, and a second Patriot battery on the same zone, saying why. A refused purchase costs nothing.
- An upgrade costs its units' [paid spawn](#paid-spawns) price, in credits (`economy.credits_per_point`, 6): a Hawk battery costs what spawning it costs.
  Its composition is drawn once a mission, so the menu's price is the group placed.
- The [per-type prices](#resources) of the SAM elements put the air defence upgrades near Foothold's prices (2026-11-20, over 8 draws):

  | Upgrade | Price | Foothold |
  |---|---|---|
  | Hawk battery | 1,970 to 2,030 | 2,000 |
  | NASAMS battery | 1,980, or 2,970 when its group draws a second Avenger | 2,000 |
  | IRIS-T SLM battery (2026-11-22) | 2,040 to 2,050 | — |
  | Patriot battery | 4,960 to 5,060 | 5,000 |
  | Avenger section | 1,000 | 1,000 |
  | Rapier battery (2026-11-22) | 1,060 to 1,070 | — |
  | Gepard section | 750 | 750 |
  | Infantry section | 40 to 60 | 500 |
  | Armour platoon | 70 to 145 | 1,000 |

  Infantry and armour stay at their units' price: bringing them to Foothold's would multiply the price of soldiers and armour 7 to 10 times, and so red's garrisons, convoys and reinforcements.
- `economy.prices` sets an upgrade's price by hand.
- `dcs.log` tells each purchase (`bought the upgrade [hawk] for [Hatay]`, and `[CAMPAIGN SHOP]` with the [debugging log](#debug-log)).

### Testing the balance without a server {#economy-simulator}

The economy simulator plays the Oronte campaign with the real campaign code (its four modules), without DCS, as Iron Gall's pacing report does.
It advances time beat by beat; combat is not simulated: what a team of virtual players does is drawn from rates (kills an hour, captures an evening, ejections), set on the server logs of 2026-11-17 and 2026-11-19.
The red AI plays with its real decision code: production, CAP and strikes, helicopters, convoys, reinforcements at their units' price.

From the repository:

```powershell
poetry run campaign-sim report 9 5 --csv economy.csv
```

It plays 9 h (three evenings of 3 h), on 5 seeds, three teams (occasional, average, expert) with four shop strategies: buy nothing, buy the cheapest item not bought yet, save for a Hawk, save for a Patriot.
For each, the median run gives the hour of each item's first purchase, the credits earned and spent hour by hour, the red stock, and the hour from which red can no longer pay a SEAD or a raid; `--csv` writes the hour-by-hour rows.
`poetry run campaign-sim calibrate` checks the rates: the average team must earn about 2,000 credits an evening with the rewards of before 2026-11-20, which the server measured.

The test `test/lua/test_campaignEconomySim.lua` keeps three bounds, measured on 2026-11-20: the average team buys its first CAP between 1 h and 3 h of play (2 h 30 measured), its Hawk between 1 h 30 and 6 h saving for it (2 h 50), and red can pay a SEAD for 45 minutes at least (1 h). A price or a reward that breaks this pacing turns the CI red.
What the simulator does not play is written in `test/lua/campaign_sim.lua`: the players' zones take no damage, nothing happens between two evenings.

## The task board {#tasks}

F10 → Other → VEAF → Campaign → **Tasks**: `tasks.count` (3) tasks at once, drawn from the situation and filled up every `tasks.refresh_seconds` (300 s), each marked on our side's map.
The same menu then lists the known [enemy convoys](#convoy-intel), which are not tasks.

| Task | Done when | Reward |
|---|---|---|
| Attack the weakest enemy zone on the front | it is no longer the enemy's | 300 |
| Capture a neutral zone bordering ours | it is ours | 300 |
| Resupply our most damaged zone | it is back to full strength | 200 |
| Air superiority | `tasks.air_kills` (2) aircraft shot down | 200 |
| Intercept the enemy bombers on their way | the bomber is shot down; withdrawn if it goes home | 400 |
| Escort a [friendly assault convoy](#friendly-assaults) that left on its own | the target zone is ours; withdrawn if the convoy does not arrive | 300 |
| Support a [convoy under attack](#events) | it arrives, or nothing is fired any more for 300 s; its loss costs 150 credits | 200 |

A convoy's tasks come on top of the others without taking their place, and are not restored after a restart.

A task whose target went to the enemy is withdrawn, without reward.

## Intelligence {#intel}

An enemy zone's garrison is **unknown** to the players ("strength unknown" on the map) until it is reconnoitred, for `intel.seconds` (one hour):

- by an **overflight**: a player's aircraft within the zone's circle, less than `intel.overflight_altitude` (1,500 m) above the ground;
- by a **targeting pod**: a player's aircraft that has one, no farther from the zone's centre than twice its height above the ground, 15 km at most, for 60 seconds;
- by a CTLD **JTAC** within 10 km of the zone's centre;
- by a **JTAC drone** or **intel** bought in the shop;
- by a **spy team**: the "Spy" CTLD 2 troop group deployed within `intel.spy_range` (5 km) of an enemy zone walks into it on its own, and reveals it on arrival.

A reconnoitred zone shows its strength on the map, and F10 → Other → VEAF → Campaign → **Intel** gives its composition, air defence first.
An overflight, a pod or a JTAC also puts each unit on the website's map, at its [last known position](persistent-campaign/site-map.en.md#ground-contacts); while they see the zone, its hour starts again.
Neither the pod nor the terrain is checked: the pod is taken to be there on the types that can carry one (`veafLive.POD_AIRCRAFT`).
After a mission restart, a detected zone stays so for the time it had left, its units where the mission places them.
`intel.hidden: false` shows every garrison to everyone.

### Enemy convoys {#convoy-intel}

An enemy convoy on the road is **informed** as soon as its departure is announced: its route is known, not its vehicles.

It becomes **detected** when a player passes within `intel.convoy_range` (3,000 m) of one of its vehicles, less than `intel.overflight_altitude` (1,500 m) above the ground.
A targeting pod or a JTAC detects it too, as for a zone, the distance counted to one of its vehicles.
All its vehicles then show on the website map for `intel.convoy_seconds` (600 s) after the last pass, at their [last known position](persistent-campaign/site-map.en.md#ground-contacts).
A new pass starts that time again and puts them back at their real position.
The side gets one message, when the convoy becomes detected.
The pass is judged on the aircraft's whole path, so a fast pass counts too.
A player on the ground near the convoy counts as well, as in a zone's circle.

A radar of the players' side also detects a convoy vehicle, for as long as it sees it.

F10 → Other → VEAF → Campaign → **Tasks** lists the informed enemy convoys under the tasks: kind, departure, destination and distance left, as in the reminder an arriving pilot gets.
For a detected convoy, it adds its vehicles by type, the position of the first one (bullseye and MGRS) and, after an overflight, the minutes left.
They are not tasks: they bring no extra reward.

With `intel.hidden: false`, an overflight does not detect convoys, and the menu gives only their reminder line, unless a radar sees a vehicle.
A convoy on the road does not survive a mission restart, and neither does its detection.

## Factories and depots {#zone-kinds}

A zone is declared of a kind, `kind:`, besides its location:

| Kind | How it plays |
|---|---|
| none, on an airfield | an **airfield**: it is captured, its slots follow |
| none, on a point | an **outpost**: a garrison |
| `factory` | a **factory**: a few buildings and a small garrison; it makes its side's [resources](#resources) while its buildings stand |
| `depot` | a **depot**: a few buildings; it speeds the [supply network](#network) up and keeps a store of it while its buildings stand |
| `civilian` | a **civilian site**, a refugee camp or a hospital: a few buildings that make nothing and are never rebuilt; the target of the `defend_site` objective |

```yaml
zones:
  - { name: Tkibuli, at: { lat: 42.350, lon: 42.998 }, size: outpost, side: red, kind: factory }
  - { name: Samtredia, at: { lat: 42.165, lon: 42.335 }, size: outpost, side: red, kind: depot }
```

A factory's buildings are drawn once, at the first start: `factory.buildings` (3) among `factory.types` (`Workshop A`, `Tech combine`, `Tech hangar A`), in a row 60 m apart on open ground in the zone.
They are statics: they stay in the world even while the zone sleeps.
The map counts those standing, "factory 2/3".
They are destroyed by bombs or by the [demolition team](#demolition); a factory is also captured like any other zone, and what stands of it then works for its new side.
A delivery (crate, troops, helicopter) to a factory whose garrison is whole rebuilds one building, **but not before it has been destroyed for `factory.rebuild_seconds` (1800 s)** of mission time: the count belongs to each building, is saved with the zone, and restarts from zero at the capture. A helicopter that lands before that delay supplies the garrison and nothing else, and none is sent for a building that cannot be rebuilt yet. One building per delivery. Once the delay is over, the factory becomes a helicopter target **even when its garrison is whole**: the AI sends one, the player can buy one and the "resupply" task is offered, all three through the same test. The order of targets: a neutral zone to capture, then the most damaged garrison, then a factory with a building that can be rebuilt; the next building waits for its own delay.

A depot has buildings too, drawn the same way: `network.depot_buildings` (3) among `network.depot_types` (`Warehouse`, `Fuel tank`, `Tank`); the map says "depot 2/3".
While one of its buildings stands it is a depot: it keeps its store, shortens the hops and may supply itself.
**Its buildings all destroyed**, its store burns with them and it is only an ordinary node of the network: supplied like any other zone, from a factory or another depot.
It is a depot again only after `network.depot_rebuild_seconds` (2,700 s), all its buildings rebuilt at once for the side holding the zone: time enough to destroy its garrison and take it.
No delivery rebuilds a depot's building.
To take a depot: destroy its buildings first, or it repairs its garrison itself; then its garrison, before the rebuild.

A civilian site has its buildings, drawn the same way: `civilian.buildings` (4) among `civilian.types` (`FARP Tent`, `Small house 1A`, `Container white`, `Small house 2C`); the map says "civilian site 3/4".
It makes nothing, and a destroyed building is never rebuilt.

## The AI's resources {#resources}

Each side has **one stock of resource points** (`resources.start`, 1,000), saved with the campaign, and **everything the AI puts into play on the ground is paid from it** at the price of its units: the garrison of a captured zone, a reinforcement by the [network](#network), an assault convoy.
What flies (a supply helicopter, a CAP, a strike, the Hunter, a [bomber raid](#bombers)) is paid from a second stock, the [air stock](#air-stock), which the airbases make.
An empty stock sends nothing: a sortie leaves only if the stock stays above `resources.reserve` (100) once it is paid, so that the AI keeps what it needs to rebuild its zones.
A captured zone its side cannot pay gets a token garrison, and so does a zone taken by helicopters alone.
A [paid spawn](#paid-spawns) can take the stock below zero: the AI then pays for nothing, sortie nor reinforcement, until production brings it back up.

**Production** is added at every beat: a background production, `resources.background_per_hour` (60 points an hour), even with no factory, enough to just about hold a base; and each factory, `factory.per_hour` (180) times the share of its buildings standing.
These three values were raised after the first evening flown: with 500, 30 and 120, red had nothing left after 1 h 20, no CAP, strike nor raid.

**A unit's price** is read from the DCS unit database, by what the unit is:

| Unit | Points |
|---|---|
| infantry | 1 |
| unarmed vehicle | 2 |
| APC, IFV | 4 |
| tank | 6 |
| artillery | 5 |
| AAA, short-range air defence | 8 |
| short-range SAM | 25 |
| medium- or long-range SAM element (attribute `MR SAM` or `LR SAM`) | 40 |
| SAM launcher (attribute `SAM LL`) | 15 |
| SAM command post (attribute `SAM CC`) | 10 |
| helicopter | 15 |
| aeroplane | 30 |
| bomber | 100 |
| anything else | 5 |

Until 2026-11-20 a SAM launcher and a SAM command post counted as guns (8 points): a Patriot battery cost less than a Hawk battery.
A launcher does not carry its system's range: a Patriot launcher and a Hawk launcher have the same attribute, `SAM LL`.
The elements the attributes cannot tell apart therefore have a price by type (`veafCampaign.TYPE_PRICES`), which puts the shop's upgrades near Foothold's prices:

| Type | Points | Why |
|---|---|---|
| `M1097 Avenger` | 165 | the Avenger section, one Avenger and a lorry: 1,000 credits |
| `Gepard` | 41 | the Gepard section, three Gepards and a lorry: 750 credits |
| `Hawk sr`, `Hawk cwar`, `Hawk tr` | 14 | the `hawk` group, six radars, nine launchers, a command post, an Avenger, Vulcans and lorries: 2,000 credits, its Avenger included |
| `Hawk ln` | 5 | the same |
| `NASAMS_LN_B`, `NASAMS_LN_C` | 28 | the `nasams` group, a radar (40), a command post, four launchers, an Avenger and lorries: 2,000 credits |
| `CHAP_IRISTSLM_LN` | 72 | the `iristslm` group, a radar (40), a command post (10), four launchers of 8 missiles and lorries, no point defence: 2,000 credits as the Hawk and the NASAMS (at the bare `SAM LL`, 680 credits, less than an Avenger section) |
| `Patriot str` | 93 | the `patriot` group, a radar, four command posts, eight launchers, Vulcans and lorries: 5,000 credits |
| `Patriot ln` | 85 | the same |
| S-300 launchers (`S-300PS 5P85C ln`, `5P85D ln`) | 85 | red's long-range system, as the Patriot |
| S-300 radars (`40B6M tr`, `5H63C 30H6_tr`, `64H6E sr`, `40B6MD sr`, `40B6MD sr_19J6`) | 93 | the same |

The SA-11 needs none: its launcher and its radar carry `MR SAM` (40 points), its command post `SAM CC` (10).
Red's Strela, Tor, Osa, Tunguska and Shilka keep their price (25 and 8).
This price holds everywhere: the shop, the players' paid spawns (a Patriot or NASAMS `-sam` costs as much as the upgrade), the AI's garrisons and reinforcements.

`resources.prices` changes a type's price: `{ "T-72B": 7 }`, and wins over both tables.
Air defence was made dearer on 2026-11-19 (from 4, 8 and 15): a lost Tor was worth about a BMP, and one SEAD sortie 25 Tor. A randomly drawn airfield garrison now costs 190 points on average (370 at most), an outpost's 130 (210 at most), against 100 and 75 before; a garrison the side cannot pay for is replaced by a token one.
These are starting values, to be tuned on a server: one factory pays for about one counter-attack and one CAP an hour.

Credits stay the players': what they buy does not come out of the resources, and what survives of a purchase is added to them at the next load.
`resources.enabled: false` makes the AI free and unlimited, as before.

### The air stock {#air-stock}

Since 2026-12-14, each side has **two stocks**:

| Stock | What makes it | What it pays for |
|---|---|---|
| **ground** (`resources`) | the background production, the factories, carried by the depots | garrisons, network reinforcements, convoys, paid ground spawns |
| **air** | the airbases the side holds | everything the AI flies: CAP, strikes, SEAD, sweeps, the Hunter, bomber raids, the AI's helicopters |

One stock never pays for the other, and the reserve (`resources.reserve`) holds for each.
Taking or destroying the enemy's airbases therefore empties its sky; its factories and depots only feed its ground forces.

- **Production**: each airfield zone a side holds makes `air.per_base_per_hour` (120) points an hour, times the share of its buildings standing when it has any.
  A base taken produces for the taker from the capture on; the next status line shows it.
- **The start**: `air.start`, or when it is left out, the reserve plus the dearest of two of the side's CAP and its SEAD.
  On Oronte, red starts with 100 + 200 = 300 points: its SEAD (200) costs more than two CAP (120).
- **The ceiling**: `air.stock_max`, or when it is left out, the reserve plus the dearest of three CAP (or every CAP the side keeps up, when it wants more) and a whole raid (bomber, BARCAP and SEAD), when bombers fly.
  What goes over the ceiling is lost, and counted: a side does not hoard while nobody plays, to release ten flights when the players arrive.
  The session summary writes it on a `lost` line.
- **An old save**, from before the two stocks, holds one number per side: on loading, `resources.air_share` (40%) of it goes to the air stock, the rest to the ground stock, and `dcs.log` says so.

Each `air` setting above takes one number for both sides, or one per side: `{ blue: 400, red: 250 }`.

The status line of `dcs.log` gives both stocks: `red: 10 zones, ground 861 (+240/h), air 300 (+720/h), …`.

### A side short of aircraft concentrates {#concentration}

A side whose air stock no longer keeps its CAP up **concentrates its defence** on a priority base:

- **When**: the price of the CAP it wants up (one at least) is more than its air stock, less the reserve, plus what its bases make in `air.concentrate_horizon_minutes` (15) minutes.
  It stops when its air stock alone pays those CAP above the reserve.
- **Which base**: its airbase that makes the most; on a tie, the nearest to an enemy zone.
  It keeps it while it holds it.
- **What changes**:
  1. its CAP patrols over that base only;
  2. it sends no strike, sweep or raid any more (a bought raid still leaves);
  3. its network supplies that base first;
  4. only that base draws its point defence; its other zones go without.
- **How to read it**: `dcs.log` writes `[CAMPAIGN DECISION] red concentrates its defence on [Hama]: …` then `red no longer concentrates its defence …`; the status line adds `, concentrated on [Hama]`; the web map's block gives `priority_base`, which the game master's map marks.

The values (120, 15, and the computed start and ceiling) come from a simulation on the Oronte save of 2026-12-13 (`poetry run campaign-sim air`): see ticket 07 of lot `FEAT-CAMPAIGN-AIR-ECONOMY`.

## The supply network {#network}

> A step-by-step explanation, with diagrams: [Resupply and rebuilding](persistent-campaign/supply.en.md).

A side's factories feed its zones hop by hop, along the connections, and only through the side's zones: an enemy or neutral zone cuts the path, and the rest of the network is served by a detour, later.

- **A hop** from one zone to the next takes `network.hop_seconds` (600 s); **a hop that touches a depot** half of it: factory → base → base is two full hops, factory → depot → base one.
- **A depot** keeps a store of `network.depot_store` (4) deliveries, full while a factory reaches it: cut from its factories, it still feeds the zones around it until it runs dry. Its [buildings](#zone-kinds) destroyed, it keeps nothing and shortens no hop.
- **A damaged zone**, of either side, orders a delivery, paid from the resources at the order at the price of the units it carries; `network.max_deliveries` (3) deliveries of a side on their way at once.
  **The delivery is a convoy**: it leaves the factory or depot that feeds the zone and drives to it (the same departure, route and watch as an assault convoy, without counting under the assault cap), and the units come back only when it arrives, once the zone is out of the fire and the siege. A convoy that does not get through in time is retired and its points go back to the stock.
  **The players can stop it**: a destroyed convoy brings nothing and its points are lost (the log says so), and the zone is not ordered another at once: it waits `network.hop_seconds` before a new order; a convoy that was hit brings the share of its vehicles still there. The red convoy is announced to the blue side as an enemy column, with its line on the map.
  A convoy carries at most `network.convoy_units` (6) vehicles, **the cheapest first** of the dead of the first damaged group; an air-defence group leaves **whole**, in one convoy, so that a launcher is never parted from its radar. Infantry rides in trucks, one for four. A bigger need makes several convoys one after the other, in waves. Setting `convoy_units` to 0 keeps the previous delivery for the zones served by road: a `network.hop_seconds` timer per hop, then the units come back in place.
  What the convoy pays for, it brings back **up to what it paid**: a unit killed since the order stays dead.
  Before a unit comes back, its **wreck is cleared** (`world.removeJunk`, a 15 m sphere centred on the real place of its death, never on the whole zone: a factory's destroyed buildings and the players' wrecks stay) and the unit takes **its recorded place** again; the log says how many wrecks were cleared. When nothing was cleared, the units brought back appear beside their wreck, at least 12 m away, as before; the living ones do not move.
  **A zone under fire** — a unit **or a building** lost less than `network.under_fire_seconds` ago — is not reinforced: the convoy waits at its door.
  **A zone under siege** — a living vehicle of an enemy assault convoy within `network.threat_radius` (5,000 m) of its centre — is not either: the convoy waits for the assault to be gone or destroyed. An enemy supply convoy does not count: it is unarmed.
  **A zone where an enemy stands on the ground** — a vehicle or troops, not an aircraft passing over nor a landed helicopter — is not reinforced either. This single rule (`canBeSupplied`) applies to all four circuits: the network, the helicopter, crates and troops. A helicopter landed in a refused zone waits on the ground and retries at each beat until its timeout; a crate or troops stay in place, not consumed. The AI's capture helicopter no longer aims at a neutral zone where an enemy stands.
  **Nothing reappears in a zone by a timer.** A zone that feeds itself (a factory or a depot), or repaired anyway for lack of a source (`network.isolated_seconds`), gets, once calm and the delay elapsed, a **static convoy of trucks next to its buildings**, and the players' side reads "Supply of X in 2 minutes, convoy spotted" (no composition of the garrison, and **no F10 marker**: it has to be looked for). After `network.staging_seconds` (120 s) the convoy is removed, which does not count as a loss, and the zone is reinforced in proportion to the trucks that remain; all destroyed, the delivery is lost and the zone waits `network.hop_seconds` before a new order. **The players can destroy it.** A zone attacked meanwhile waits for a new calm, the convoy staying in place, still a target. No convoy is saved: a restart pays the delivery back. *Not verified in game*: that the trucks run their engines, hence show hot in infrared in a targeting pod (see the known limitations).
  **The delay starts when the zone is quiet**: it no longer runs alongside `network.under_fire_seconds` (300 s), it adds to it. **A damaged factory starts later**: `network.damaged_factory_seconds` (300 s) per destroyed building is added to the start of all its deliveries, to itself as to its neighbours. A zone that feeds itself adds `network.staging_seconds` (120 s). After the last loss of a factory that feeds itself: 7 min (3 of 3 buildings), 12 min (2 of 3), 17 min (1 of 3). The 5 min slope is a first value, to tune on the server.
  A zone lost meanwhile receives nothing and the convoy turns back; a delivery with nothing left to repair, or what it did not spend, goes back to the stock.
  Players who fly logistics go faster: a crate, troops or a helicopter reinforce at once, without waiting for the network; the units brought back are paid from the stock, at their spawn price (see **Resupply** in [A front that moves on its own](#front)).
- **A zone cut off** from every factory and depot is **no longer repaired** by the network: no convoy leaves for it. The players' own supplies (crates, troops, helicopter) still work, and so does the AI's supply helicopter: it is paid from the side's [air stock](#air-stock), with no factory, as long as that stock covers its price and the reserve. Destroying the factory therefore does not leave the zone damaged: the helicopter must also be shot down, or the air stock emptied, by taking or destroying the side's airbases. Setting `network.isolated_seconds` (absent by default) brings the repair back, after that delay and from the background production.
- **The factory that feeds a cluster of zones can be read**: the network menu says "factory, feeds X, Y" on its line and "N min from the Z factory" on each zone's; the F10 map adds "feeds X, Y" to the factory's label.

F10 → Other → VEAF → Campaign → **Supply network** gives the players their stock, their production, and for each of their zones its delay or "cut off".

## Paid spawns {#paid-spawns}

In a persistent campaign, every VEAF spawn command a person drops as a marker — `_spawn`, `-armor`, `-cap`, a convoy, a crate, game masters included — is paid:

- **in credits** when it spawns units for the players' side;
- **from the resources** of the other side otherwise;
- at the price of **the units it made**, one by one, on the [resources' scale](#resources): a random armoured platoon costs what it drew, two tanks and an IFV are 6 + 6 + 4 = 16 points;
- the players' side pays `economy.credits_per_point` (6) credits a point: those 16 points are 96 credits; a `-sam` costs more since 2026-11-19, a short-range SAM being worth 25 points (150 credits) instead of 8;
- the price is known only once the units are drawn: the spawn therefore always goes through **whole** — multiplier included — and is paid its exact price, into **debt** if need be;
- a side at zero or in debt spawns nothing more: the command is refused before the spawn, with the balance, until the balance is above zero again; a gain pays the debt off first.

Smoke, flares, drawings, destroy, teleport and mission master stay free: they put no unit into play.
A batch alias (`-arty1`) is paid like its aliases: its battery is charged, though the password is checked only once.
What a script spawns (a combat zone, a command the interpreter reads from a name placed in the editor, the campaign's own sorties) is no person's action and is not paid here.

### Reserved commands {#reserved-commands}

Some commands would be cheating in a persistent campaign: it reserves them to the **admin** level (the one of the VEAF pilots file), whatever their level elsewhere.

| Reserved to admins | What they do |
|---|---|
| `-shell`, `-cesar`, `-flak`, `_spawn bomb` | explosions wherever one likes |
| `-destroy`, `_destroy` | destroy the units around the marker |
| `-tanker`, `-tankerhere`, `_teleport`, `_move … teleport` | teleport a group or the tanker |
| `-zonestart`, `-zonestop`, `-airstart`, `-airstop` | start or stop a combat zone or an air wave |
| `-send`, `-play`, `_radio` | broadcast a message or a sound to the whole server |
| `-light`, `_spawn flare` | free illumination, which the shop sells |

**`-cas` is turned off**: a CAS training zone makes no sense in a campaign.
Everything else keeps its module's level: smoke, signals, named points, beacons, drawings, the tanker's altitude, the commands of an artillery battery already placed.
The same rule holds for a command a pilot sends from afar.
A mission with security off (a test copy) lets everything through, `-cas` excepted.

## The demolition team {#demolition}

The CTLD 2 troop group **"Sappers"** (`demolition.troops`), dropped by the players' side, walks to the enemy factory whose buildings are within `demolition.range` (5 km) of where it was dropped.
Within 200 m of the buildings, it plants its charges on every one standing, says so, and walks back to its drop point.
The charges blow `demolition.fuse` (120 s) later, even if the team was killed meanwhile.
Each building destroyed is worth `economy.demolition` (100) credits, as much as a pilot gets for one, and the factory makes that much less.
With no enemy factory in range, the team says so and stays where it is.

## Weapon stocks {#warehouses}

The weapon stocks of each airfield of the campaign, read at every save, are set back as they were at the restart; an unlimited stock is left as it is.
The campaign makes no warehouse limited or unlimited: that is the Mission Editor's choice.

The players move stock from one field to another, in a helicopter or a transport aircraft:

1. on the ground at an airfield of the coalition, F10 → Other → VEAF → Campaign → Warehouse → **Load weapons** takes `warehouse.load` (10) of each weapon the warehouse holds (fewer when it has fewer);
2. on the ground at **another** airfield of the coalition, **Unload weapons** puts in exactly what is aboard, and earns `economy.warehouse_delivery` (50) credits, once per airfield in each flight;
3. **Cargo** tells what is aboard.

The cargo is lost when the aircraft is destroyed.
If the server restarts during the transport, or after the pilot left the aircraft without unloading, the weapons aboard go back to the warehouse they were loaded from, or to another airfield of the coalition if the enemy took that one.
`warehouse.enabled: false` removes the menu and the restoring of the stocks.

## Strategic bombers {#bombers}

Every `bombers.seconds` (3,600 s), the enemy sends a **combined raid** at the players' zone with the most to hit: a factory or depot with a building still standing first (the one with the most), else the zone with the most units, among those one of its airfields can reach.
A civilian site (`kind: civilian`) is never this raid's target; a [directed attack](#directed) may aim at one on purpose.
A raid that cannot leave on time, its air stock short above the reserve, is looked at again `bombers.retry_seconds` (300 s) later, not an hour later: the stock touches its ceiling between two CAP, seldom right at the raid's time.
The price and the reserve do not change, and only one raid flies at a time.
Everything **takes off from the runway** of the enemy airfield nearest the target that is at least `bombers.min_distance` (80 km) from it, to leave the players time to intercept, like every campaign aircraft.
The bomber spawns first, the other flights 30 s after one another (escort, SEAD, BARCAP); DCS holds each until the runway is clear: on 2026-12-08, a B-1B took off 106 s after it spawned, and each following flight about 65 s after the one before.
From a parking stand, they taxied for minutes before taking off.

1. a **BARCAP** holds the axis, out of the reach of every enemy air defence (see the [BARCAP](#shop));
2. a **SEAD** flight, at the zone whose air defence covers the target (when one does), and the **bomber** meet at a hold point on the target's axis, the first point out of the defences' reach plus 15 km (over their airfield when there is none);
3. once both circle there, climbed to their altitude (within 1,000 m) and within 15 km of the point (a holding circle's radius), the SEAD pushes to the target, and the bomber `bombers.package_delay` (30 s) behind it, on the same axis; when the SEAD was shot down on the way, the bomber pushes alone. Neither circles the hold point longer than 20 minutes.

The SEAD fires **all** its anti-radiation missiles in one salvo at that zone's search and track radars, shared between them, as soon as it is in range, then flies home without passing over the defence.
On 2026-12-08, two F/A-18C fired their eight AGM-88 in 12 s, 65 km from a Kub, then turned back.

The bomber flies at the SEAD's speed, to stay behind it; it does not react to threats nor jettison its bombs: it presses on to the target.
It aims at the **densest cluster of the garrison** (vehicles within 300 m of each other), not at the middle of the zone: an airfield's is its runway, where no garrison unit stands. A factory or a depot is still aimed at by its buildings.

- **Guided bombs** (the B-1B and its 84 GBU-38, by default): once at its altitude (within 1,000 m), and the target zone all in the world, it is given each live vehicle of that cluster, one bomb each, and each standing building, four bombs each (on 2026-12-08, twelve GBU-38 brought down two factory buildings of three; the sturdiest, a workshop, stood). It fires at those targets only, releases some 25 km out, and never flies over them: it turns back, comes round for a second pass if it has targets left, then flies home. On 2026-12-08, eight GBU-38 fell within 20 m of their eight vehicles; the B-1B never came within 10 km of the target.
- **Unguided bombs** (the Tu-22M3 and its FAB-500, by default): it drops its whole load in one pass, in a 100 m carpet, flies over the target, then flies 20 km back along the axis it came in on, which its SEAD cleared, before it turns home.

In debug mode, the log says where each bomb falls (distance to the aim and to the nearest unit) and, at the end of the raid, how many garrison units were left before and after.
With no defence to put out, no SEAD and no hold: the bomber climbs toward a point 50 km out on the target's axis (halfway at most), and heads for the target from there.
On 2026-12-08, given its target from take-off, a B-1B flew its whole raid at 930 m and never climbed.

No escort by default: the BARCAP holds the approach, and the last leg is the players' interception window; `bombers.escort: true` gives it one back.
The package is paid whole, from the [air stock](#air-stock), or does not leave.
The players are told at once, and the [task board](#tasks) posts an intercept task.
One raid of a side in the air at a time.

The players buy the same package in the [shop](#shop): **Escorted bomber raid**, on an enemy zone, or the bomber alone, cheaper: **Unescorted bomber raid**, with no BARCAP, no SEAD, no escort.

On Syria, a B-1B leaves only from a field where DCS can taxi it: Akrotiri or Gaziantep, the two it took off from (`veafCampaignOps.BOMBER_RUNWAY_FIELDS`), the one nearest the target, 396 km away at most, or farther when it is the nearest field anyway.
With no listed field in reach, it starts in the air, at its altitude, over the nearest field, and its escort starts in the air beside it.
On 2026-12-10, two B-1B put on Hatay's runway never moved: DCS found no taxiway wide enough for their wingspan (`No path found … width=41.670 m` in `dcs.log`).
Any other bomber type, or a B-1B on another map, leaves from the nearest field, on its runway.

The bombers are declared like the other aircraft, role `bomber`:

```yaml
dynamic:
  air:
    red:
      bomber: { type: Tu-22M3, loadout: "FAB-500*33", count: 1 }
    blue:
      bomber: { type: B-1B, loadout: "GBU-38*84", count: 1 }
```

## AWACS and tankers {#support}

The AWACS and tankers named in `support.assets` (assets of the mission, with an orbit in the Mission Editor) are held out of the enemy's air defence by the [`veafSupport` module](scripts/veafSupport.en.md), which `campaign next` turns on in `mission.yaml` with these settings; the campaign hands it the reach of its zones, asleep or awake, and its front:

- on the line from their Mission Editor orbit to the enemy zone nearest it, at the first point out of the reach of **every** enemy air defence plus `support.margin` (30 km), never ahead of their side's own zone nearest that enemy;
- an AWACS, besides, at least `support.awacs_standoff` (100 km) from **every** enemy zone, even one held by MANPADS alone: on 2026-11-22 a zone reaching 4 km left it 35 km away; the tankers stay as near the front as the reach allows;
- out at once, with `support.retreat_margin` (50 km), when a reach comes over its orbit; closer only after 30 minutes of calm and for a step of 30 km at least (`support.advance_seconds`, `support.min_advance`), so a SAM that wakes and sleeps does not make it shuttle; its leg (`support.leg`, 30 nm) laid across the axis;
- its F10 marks (leg and label, for its side) redrawn at each move;
- each move told to its side: the new orbit in bearing and range from the bullseye, frequency unchanged.

A persistent campaign holds **two tankers**, a boom (a KC-135) and a basket (a KC-135MPRS or a KC-130 for blue), each placed out of reach like the AWACS, and both sold in the shop.

```yaml
dynamic:
  support:
    assets: [ "AWACS Magic", "Tanker Texaco", "Tanker Arco" ]
  economy:
    tanker: [ "Tanker Texaco", "Tanker Arco" ]
```

The reach is the one [the BARCAP](#shop) uses: measured on the missiles while a zone is awake, assumed for a zone never seen awake.

## SAM sites under Skynet {#skynet}

The SAM sites of both sides are commanded by [Skynet](scripts/veafSkynetIadsHelper.en.md), VEAF's air defence network: `campaign next` turns the `SKYNET` module on in `mission.yaml`, and the campaign declares each SAM group it spawns to its side's network.

What a pilot sees:

- a site that sees an anti-radiation missile coming often turns its radar off, then on again once the missile has gone;
- a dark site keeps a small defence radius of its own (Skynet's "last line of defence"): it lights up when an aircraft enters that radius;
- with no early-warning radar (EWR), and the campaign has none, a site keeps its own radar on, as before.

What runs under Skynet:

- a garrison's SAM made of several vehicles (a launcher that fires on another vehicle's radar, its radars, its command post): it is drawn into a group of its own, `<zone> SAM` (for instance `Hatay SAM`, the Hawk of a blue level-5 zone);
- the long- and medium-range batteries (`<zone> long-range SAM`, `<zone> medium-range SAM`);
- the [zone upgrades](#upgrades) that carry a missile launcher: Hawk, NASAMS, IRIS-T SLM, Patriot, Rapier.

The short-range weapons (Gepard, Avenger, Stinger, Shilka, Tunguska…) stay in the garrison's main group, with DCS's AI: Skynet commands a whole group, and would turn the whole group dark with its SAM.
A save from before this change is split the same way at load, with no new draw: each unit keeps its type, position, heading and state, and the split is written at the next save.
The SAM group wakes whole, last, like the batteries.

`dcs.log` records each declaration, with or without `debug`: `[CAMPAIGN SKYNET] [Hatay SAM] declared to blue iads`.
A group spawned again under its name (a zone woken again, a SAM brought back by a delivery) replaces its old site in the network (`its old site replaced`).
`skynet.enabled: false` leaves the SAM sites to DCS's AI, as before.

```yaml
dynamic:
  skynet:
    enabled: false
```

## The CTLD logistics of bases and objectives {#ctld-logistics}

The campaign tells the CTLD logistics who holds each of its zones, at load and at every capture.
A base the campaign gives to a side opens its `AB_` logistic zone at once for that side, without waiting for ground troops, and keeps it as long as the campaign gives it the base.
An objective without a runway (a town, a depot, a FARP) held by a side gets an `OBJ_<zone name>` logistic zone at its centre, of radius `airbase_logistics_radius`, with its green circle on the F10 map.
At load it is open at once; after a capture it opens after two continuous minutes of the new owner's ground troops, unopposed, within the objective's radius.
It closes when the side loses the objective.
The details are in the [mission maker guide](GUIDE.en.md#ctld-airbase-logistics).

## Territory {#territory}

Each zone holds the part of the map nearer to it than to any other zone (its Voronoi cell), tinted on the F10 map in its side's colour, grey for a neutral zone; a dark line runs between two cells of different sides: the front, edged on each side with short slanted hatches in the side's colour, plain to see where the tint is faint.
The map is redrawn only when a zone changes hands.
`territory.margin` (70 km) extends the cells beyond the outer zones; `territory.hatch_spacing` (3,000 m) and `territory.hatch_length` (2,500 m) set the hatches' spacing and length; `territory.enabled: false` removes the tint.

## The debugging log {#debug-log}

While the campaign is being tuned, `dynamic.debug` (on by default) writes in `dcs.log` what the campaign does, in lines easy to search for:

| Tag | What it says |
|---|---|
| `[CAMPAIGN DECISION]` | every decision of the AI and its reason: a sortie sent, or not (no target, no airfield, no room left, nothing to pay with — with the price and the stock); a raid's package; a refusal examined again at every beat is told once, until its reason changes |
| `[CAMPAIGN FLIGHT]` | the fate of every campaign aircraft, and where every bomb or missile fired by anyone (players included) ends: the nearest campaign target (building, garrison unit or convoy unit) and its distance, or the nearest zone beyond 300 m; and for a campaign aircraft: a weapon released (with its distance to the aim, the nearest zone and what it has left), a kill or a loss and by whom, a landing (on an airfield, or in the open near a zone), a raid leaving its hold; a wreck crushing the scenery is not a kill |
| `[CAMPAIGN AIRDEF]` | every `debug_status_seconds` (300 s): for each zone, its air defence units and the missiles they have left, empty launchers included |
| `[CAMPAIGN SUPPLY]` | the network's deliveries ordered, arrived, lost |
| `[CAMPAIGN ZONE]` | zones captured and turned neutral |
| `[CAMPAIGN SHOP]` | each purchase in the [shop](#shop): the item, the zone, the price and the balance; for a [zone upgrade](#upgrades), the group placed and its units |
| `[CAMPAIGN STATUS]` | every `debug_status_seconds` (300 s): per side, zones, stock and production, deliveries on their way, flights up, raid out, and the players' credits |

In debug mode, a second `[CAMPAIGN FLIGHT]` line follows each bomb or missile impact: `… fired by X, life after the blast: Tech hangar A in [Al-Safira] 47 m 30% of 500 (table), T-72B in [Poti] 80 m dead`. It lists every building, garrison unit and convoy unit within 300 m of the impact, nearest first, with the life left as a percent of the initial life, read **once, 2 s after the weapon ends** (a blast's damage is not applied at the instant of the end). The list stops at **12 targets**, then `… and N more`: a CBU on a garrison hits dozens. `dead`: the unit no longer exists or has no life left; `life ?`: its life cannot be read. DCS gives no initial life for a building: its percent is told against the measured life of its type (`(table)`), and an unknown type shows `life ? (N left)`. No line is written when no target is within 300 m, and nothing is sent to the players.

After each release by a campaign bomber, one `[CAMPAIGN FLIGHT]` line a second follows it until **15 s** after its last release: `… #1, 6 s after its release: 8147 m, heading 152, climbing 0.4 m/s, 221 m/s; nearest of 2 bomb(s): 310 m ahead, 4 m left, 95 m below`. It gives its altitude, heading, vertical speed and speed, and where its nearest bomb lies against its track (ahead or behind, right or left, above or below). A B-1B was hit by its own GBU-38 6 s after its first releases (2026-12-08): on the next raid, these lines tell whether it turns, climbs or dives into its bombs, or whether a bomb rises to it.

`debug: false` turns it off, once the campaign is trusted.

The credits earned are written whether `debug` is on or not:

- one line `CREDITS <pilot> +<amount> (<reason>)` per gain — `kill`, `kill_held`, `landed`, `rescue`, `warehouse` for a pilot; `capture`, `delivery`, `task`, `demolition` under `team`;
- a `CREDITS SUMMARY` at the mission's end, and when the last player leaves his slot (he leaves it, quits the server from his cockpit, dies, ejects or crashes): what each earned since the previous summary, and the side's total;
  DCS pauses the mission in the second the last player quits the server, hence this summary written at the event; failing that, it is written at the first beat with nobody left in a slot;
- at the same moment, an `ECONOMY SUMMARY` block covering the session, from the first beat a player sits in a slot to the summary, to tune the prices on what is really earned and spent:
  the session's length; then, for the players' credits and each side's resources (when they are counted), the balance at the start and at the end, what was earned and what was spent, by kind, each with its amount and its count;
  for the credits, the gains (`kill_ground`, `kill_sam`, `kill_air`, `kill_building`, `rescue`, `capture`, `delivery`, `task`…) and the spending (`shop <item>`, `upgrade <upgrade>`, `spawn`, `shop assault`);
  for the resources, the production, the refunds (`refund`) and the spending (`flight`, `helicopter`, `convoy`, `garrison`, `reinforcement` at the units' price, `raid`, `spawn`);

  ```text
  ECONOMY SUMMARY (nobody left in a slot): 180 min of play
  ECONOMY SUMMARY blue credits: 1200 at the start, 950 at the end
  ECONOMY SUMMARY blue credits earned 2000: capture 1200 (x6), kill_air 500 (x10), kill_ground 300 (x30)
  ECONOMY SUMMARY blue credits spent 2250: upgrade hawk 2250 (x1)
  ECONOMY SUMMARY red resources: 900 at the start, 640 at the end
  ECONOMY SUMMARY red resources earned 760: production 720, refund 40 (x2)
  ECONOMY SUMMARY red resources spent 1020: flight 480 (x8), convoy 300 (x3), reinforcement 240 (x12)
  ```

- each pilot's total over the whole campaign, in the save (`parts.economy.pilots`), for the debrief.

## Checking a mission in game {#self-check}

F10 → Other → VEAF → Campaign → **Self-check (admin)** prints one `OK` or `KO` line per mechanism: zones placed, save read and written, outcome, dormancy, captures, factories, territory, both sides' resources, network (deliveries and zones cut off), paid spawns, sappers, warehouses, helicopters, air, bombers, credits, tasks, intelligence.
A `KO` line is enough to know where to look.

## An army that is not the runtime's {#garrison-types}

The runtime draws a zone's garrison from tables written per side and era: blue is Western, red is former Warsaw Pact.
A campaign whose red side is Israel, or another Western army, declares its own tables in `garrison_types`.
The block is read like `dynamic.air`: `campaign validate` refuses a type the runtime cannot spawn.

```yaml
garrison_types:
  red:
    armor:                              # per armour level, 1 to 5
      3: [Merkava_Mk4]
      5: [Merkava_Mk4, "M-1 Abrams"]
    infantry_ifv: { 0: [Land_Rover_109_S3] }   # the infantry's vehicle, levels 0 to 5
    infantry: ["Soldier M4 GRG"]
    long_range_sam: [patriot]           # group aliases of veaf-units.yaml
    medium_range_sam: [hawk, nasams]
    air_defense_like: blue              # blue's short-range air defence
```

| Key | Holds | Replaces |
|---|---|---|
| `armor` | A list of types per level (1 to 5) | The armour of garrisons and escorts |
| `infantry_ifv` | A list of types per level (0 to 5) | The vehicle that goes with the infantry |
| `infantry` | A list of types | The foot soldiers |
| `long_range_sam` | Group aliases | Long-range batteries (a zone's `long_range_sam: true`) |
| `medium_range_sam` | Group aliases | Medium-range batteries (a zone's `medium_range_sam`) |
| `air_defense_like` | `blue` or `red` | Short-range air defence: the side draws the other side's lines |

- Only the campaign's own era (`era`) is replaced. What the block does not name stays as the runtime has it.
- The block only applies to a `persistent` campaign. An episodic one gets a warning.
- A side with no exact equivalent must tell the players: DCS has no Iron Dome, no David's Sling, no Arrow. The Patriot, the Hawk or the NASAMS stand in for them, and the briefing says so.
- Limit: short-range air defence is written into the code per side. `air_defense_like` picks the other side's lines, it does not let you name each type.

## Every setting {#settings}

| `dynamic:` key | Default | What it sets |
|---|---|---|
| `save_seconds` | 60 | interval between two saves |
| `save_batch_units` | 50 | items a save writes per tick (units, destroyed buildings, a zone's garrison units): an estimate, not measured in game yet |
| `realtime.players_seconds` | 1 | seconds between two sends of the players' aircraft to the bot, during the [real time](#realtime) |
| `realtime.ground_seconds` | 3 | seconds between two passes over the ground units, during the real time |
| `realtime.batch_units` | 50 | ground units sent per tick of a pass |
| `shots.poll_seconds` | 1 | seconds between two looks at the [weapons in flight](#sitac-impacts) |
| `shots.salvo_seconds` | 1 | seconds: rockets one aircraft fires this close together are one salvo |
| `shots.max_in_flight` | 100 | weapons followed at once; a new one beyond that is not followed |
| `shots.max_impacts` | 300 | impacts kept for the running mission, the latest |
| `wake_radius` | 60000 | metres: an enemy player this close wakes a zone |
| `ground_wake_radius` | 10000 | metres: an enemy ground group that is no garrison, this close, wakes a zone; vehicles placed in the editor wake nothing |
| `reach_wake_margin` | 20000 | metres: an enemy aircraft this far beyond a zone's air defence reach wakes it |
| `takeoff_threat_range` | 40000 | metres: nothing but a SEAD takes off this close to an enemy air defence measured |
| `min_runway_length` | 1500 | metres: no aeroplane of the AI leaves a field whose longest runway is shorter |
| `takeoff_timeout` | 600 | a flight still on the ground after this long is taken away, its price back: to the stock for the AI, in credits for a purchase |
| `grounded_seconds` | 3600 | a field that kept a flight on the ground sends no aeroplane for this long |
| `front_depth` | 40000 | metres: a zone this close to the front line drawn on the map is always awake |
| `sleep_seconds` | 600 | a zone with no player near it for this long goes back to sleep |
| `sleep_margin` | 20000 | metres added to an awake zone's wake distances before it goes back to sleep |
| `wake_rest_seconds` | 300 | a zone asleep for less than this does not wake for an AI aircraft |
| `wake_units_per_beat` | 10 | the units of a garrison that appear per beat, at a wake or after a capture; a group is never split |
| `max_awake_zones` | 12 | zones of the rear awake at once (the front and the targets of sorties do not count) |
| `friendly_wake_radius` | 5000 | metres: a player of a zone's side, landed or low and slow, this close to its centre wakes it |
| `friendly_wake_altitude` | 300 | metres above the ground below which a friendly player in the air counts |
| `friendly_wake_speed` | 150 | km/h below which a friendly player in the air counts |
| `attacks` | `[red]` | the sides that counter-attack on their own; with the players' side, see [friendly assaults](#friendly-assaults) |
| `attack_seconds` | 900 | interval between two counter-attacks of a side |
| `max_convoys` | 3 | a side's assault convoys on the road, at most |
| `players_per_convoy` | 4 | enemy players armed to stop a convoy that are worth one more convoy on the road |
| `defended_radius` | 30000 | metres: a zone with one of those players this close to its centre is defended, a counter-attack leaves it aside |
| `infantry_radius` | 600 | metres: a drawn garrison's infantry holds one position this close to the zone's centre |
| `garrison.behaviour` | `wander` | `wander`: a garrison's vehicles drive about their zone and scatter under fire; `static`: they stay where they were drawn |
| `garrison.wander_range` | 400 | metres: a platoon wanders this far from where it was drawn, never beyond 80% of the zone's radius |
| `garrison.pause` | 600 | seconds between two moves of a platoon, between half and one and a half times this |
| `garrison.disperse_seconds` | 90 | seconds an attacked platoon scatters for (DCS's "disperse on attack" option); 0: it does not scatter |
| `garrison.point_defense` | `{ red: 1, blue: 0 }` | [point defence](#point-defence) launchers added to every drawn garrison, per side; a number alone applies to both |
| `cap` | `[red]` | the sides that keep a [CAP](#friendly-cap) up on their own; the players' enemy keeps its own anyway |
| `supply` | `[red]` | the sides whose AI helicopters capture and resupply |
| `supply_seconds` | 600 | interval between two helicopters of a side |
| `max_helicopters` | 2 | a side's supply helicopters in the air |
| `helicopter_timeout` | 1200 | the least time a helicopter has to land before it is removed; a long route gives it more (1.5 times its flight, plus 5 minutes) |
| `helicopter_capture_seconds` | 600 | a neutral zone held by landed helicopters alone is taken after this long |
| `helicopter_garrison` | 6 | the soldiers a capture by landed helicopters alone leaves; no vehicle |
| `convoy_timeout` | 2700 | the least time an assault convoy has before it is taken off the map, its place freed; else half as long again as its road needs |
| `assault_speed` | 55 | km/h: an assault convoy's speed |
| `supply_speed` | 70 | km/h: a supply convoy's speed |
| `convoy_report_seconds` | 300 | seconds between two `dcs.log` lines on an assault convoy's progress |
| `intel_close_km` | 15 | distance (km) to its target under which a reported enemy assault column is announced once to the side it attacks |
| `fall_back_seconds` | 120 | how long an assault convoy must fall back, without taking its road again, for its assault to be over |
| `retire_quiet_seconds` | 300 | a convoy to retire leaves only after this long without contact (a shot fired or taken, an enemy newly in sight), and with no player within `wake_radius` |
| `route_failures` | 2 | helicopters or convoys failed in a row to a zone before the side gives it up |
| `route_failure_seconds` | 3600 | how long it gives it up |
| `helicopter` | `{red: Mi-8MT, blue: UH-1H}` | each side's helicopter type |
| `supply_crate` | `Zone supplies` | the name of the CTLD 2 crate that resupplies |
| `hunter` | `{enabled: true, ground_kills: 8, air_kills: 4, chance: 10}` | the Hunter |
| `air` | see [enemy air](#air) and [the air stock](#air-stock) | `strike_seconds` (900), `max_flights` (6), `cap_per_players` (1), `cap_helicopter_chance` (25), `sweep_chance` (20), `sweep_cooldown_seconds` (1800), `skill` (`Excellent`), `start` (computed), `per_base_per_hour` (120), `stock_max` (computed), `concentrate_horizon_minutes` (15), and each side's aircraft (`cap`, `cas`, `sead`, `bomber`, `sweep`) |
| `economy` | see [the shop](#shop) | `start_credits`, `kill_ground`, `kill_sam` (30), `kill_air` (50), `kill_building` (100), `rescue` (200), `capture`, `delivery`, `prices`, `tanker`, `credits_per_point` (6), `demolition` (100), `warehouse_delivery` (50), `landing_share` (50), `upgrades_per_zone` (2) |
| `tasks` | see [the tasks](#tasks) | `count`, `refresh_seconds`, `air_kills`, `rewards` (`attack`, `capture`, `resupply`, `air`, `intercept`, `escort`, `support`) |
| `events` | see [the events](#events) | `convoy_support` (true), `support_penalty` (150), `jtac` (true), `jtac_range` (30000 m), `jtac_seconds` (1800), `jtac_cooldown_seconds` (1800) |
| `intel` | see [intelligence](#intel) | `hidden`, `seconds`, `overflight_altitude`, `convoy_range` (3000 m), `convoy_seconds` (600), `spy_troops`, `spy_range` |
| `resources` | see [the resources](#resources) | `enabled` (true), `start` (1000), `background_per_hour` (60), `reserve` (100), `auto_share` (25), `air_share` (40), `prices` |
| `factory` | see [the factories](#zone-kinds) | `buildings` (3), `per_hour` (180), `types`, `rebuild_seconds` (1800) |
| `network` | see [the network](#network) | `hop_seconds` (600), `convoy_units` (6), `isolated_seconds` (absent), `depot_store` (4), `max_deliveries` (3), `under_fire_seconds` (300), `damaged_factory_seconds` (300), `staging_seconds` (120), `threat_radius` (5000), `depot_buildings` (3), `depot_types`, `depot_rebuild_seconds` (2700) |
| `demolition` | see [demolition](#demolition) | `troops` (`Sappers`), `range` (5000), `fuse` (120) |
| `warehouse` | see [the stocks](#warehouses) | `enabled` (true), `load` (10) |
| `bombers` | see [the bombers](#bombers) | `enabled` (true), `seconds` (3600), `retry_seconds` (300), `min_distance` (80000), `escort` (false), `package_delay` (30) |
| `civilian` | see [the civilian sites](#zone-kinds) | `buildings` (4), `types` |
| `directed` | see [what the campaign aims at](#directed) | `retry_seconds` (300), `strike_radius` (10000) |
| `debug` | see [the debugging log](#debug-log) | `true` while testing |
| `debug_status_seconds` | 300 | seconds between two status lines of the log |
| `territory` | see [territory](#territory) | `enabled` (true), `margin` (70000), `hatch_spacing` (3000), `hatch_length` (2500) |
| `skynet` | see [SAM sites under Skynet](#skynet) | `enabled` (true) |
| `support` | see [AWACS and tankers](#support) and the [`veafSupport` module](scripts/veafSupport.en.md#settings) | `assets` (none), `margin` (30000), `retreat_margin` (50000), `seconds` (60), `advance_seconds` (1800), `min_advance` (30000), `leg` (30, nm), `awacs_standoff` (100000), `sam_reach_floor` (15000) |

The caps are conservative by default; they will be tuned from what the servers hold.

## Still to check in game {#to-verify}

These are written and tested outside DCS, not yet measured in game:

- a humanitarian convoy under the UN peacekeepers' flag (`UN_PEACEKEEPERS`, country 82), when the mission puts that country in the players' coalition;
- the destruction of a static of a declared group (aircraft on the ground, ships), recognised by its name;
- an AI helicopter landing in a zone (DCS's known traps on a scripted landing are in [the DCS runtime traps](https://github.com/VEAF/VEAF-Mission-Creation-Tools/blob/develop/docs/agents/dcs-runtime-traps.md));
- the CAS and SEAD strikes and their return;
- the spy team walking to its zone;
- a garrison disappearing and reappearing as a player passes;
- a factory's buildings placed on open ground, and raised again under the captor's flag;
- the `CarpetBombing` task of the bomber with unguided bombs, the `AttackUnit` attacks of the bomber with guided bombs, its "no reaction to threats" and "no jettison" options, and the combined raid's common hold point (flags `campaign raid <n> sead` / `bomber`);
- the sappers' charges, strong enough for a building, and the team out of their blast;
- an unlimited warehouse's stocks, which `getInventory` may report without counting them;
- the territory tint, made of triangles, on the F10 map;
- an AWACS or a tanker moved out of reach, and its leg across the axis;
- a supply helicopter told not to abort its task under a threat (twice on 2026-11-16 a Mi-8 sent from Aleppo to Afrin landed back at Aleppo three minutes after leaving: a probable cause, not a measured one);
- the waypoint numbers, as each module shows them;
- an airfield neutral or enemy at the start, captured in flight, offering its dynamic slots to the side that took it (Foothold relies on it; not measured on ours yet);
- a building destroyed counted in the ranking: DCS has to send an `S_EVENT_KILL` for a static object;
- a ground unit destroyed by a player, counted and paid: `CREDITS <pilot> +<amount> (kill_held)` in `dcs.log` (whether the target's DCS object still answers `getCoalition` at the kill, or the campaign has to take it from its records, is still to measure);
- the evening's summary written when the last player quits the server from his cockpit: `grep "SUMMARY" dcs.log`, at the time he left;
- a zone upgrade bought (a Hawk battery on Hatay): placed in the zone, there after a restart, and the third one refused;
- a garrison's vehicles driving about their zone and scattering when hit, a zone still repaired and taken as before;
- the SAM sites under Skynet: one `[CAMPAIGN SKYNET]` line per SAM group as its zone wakes, `Hatay SAM` in a group of its own, Hatay's Gepard and Avenger still firing, and a red site going dark under an anti-radiation missile, then lighting up again;
- a SEAD flight bought on Aleppo: it takes off from Hatay or Gaziantep and engages Aleppo's air defence, and a second SEAD is refused while it flies;
- the [two stocks](#air-stock): the status line gives them after 5 minutes, a base taken lowers the air production of the side that loses it, and a side short of aircraft writes its [concentration](#concentration) line.

See also the [`veafCampaign` module reference](scripts/veafCampaign.en.md).
