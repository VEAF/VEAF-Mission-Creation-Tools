# Multi-mission campaign

> A campaign for the squadron, flown mission after mission.
> Each mission starts from what the last one left: a bridge destroyed stays destroyed, a base freed stays ours, a garrison that lost two launchers has lost them for good.
> It is an **episodic** campaign, in the spirit of DCS Liberation: each mission is a bounded flying session, and the campaign moves on between two missions.

## The loop {#loop}

| step | who | how |
|---|---|---|
| declare the campaign | the mission maker, often with Claude | a campaign folder and its `campaign.yaml` |
| start | the tools | `campaign init` creates the starting state |
| build mission N | the tools, then Claude | `campaign next` prepares the mission folder from the state; Claude designs the mission in it through the MCP |
| fly | the squadron | the mission writes its **state file** during the flight and at its end |
| fetch the state file | the mission maker or Claude | from the server's `Saved Games` |
| apply | the tools | `campaign apply` merges the state file and plays the turn between missions |

Then back to `campaign next`, until the objectives are met or the planned missions have been flown.

```powershell
.\veaf-tools.exe campaign init C:\Campaigns\Caucasus
.\veaf-tools.exe campaign next C:\Campaigns\Caucasus
# … the mission is designed, built, flown …
.\veaf-tools.exe campaign apply "C:\Saved Games\DCS\Missions\Saves\Caucasus Front\mission-01.state" C:\Campaigns\Caucasus
.\veaf-tools.exe campaign next C:\Campaigns\Caucasus
```

With the AI assistant, the same steps go through the `campaign_status`, `campaign_apply` and `campaign_next` actions (see the [catalogue](AI_ASSISTANT_CATALOG.en.md)).

## The campaign folder {#campaign-folder}

```text
Caucasus/
├── campaign.yaml            what you declare; the tools never rewrite it
├── briefing.yaml            the text of the campaign briefing (see below); optional
├── campaign-state.yaml      what the campaign has become; rewritten after every mission
├── template/                an ordinary mission folder: every mission starts from it
└── missions/
    ├── mission-01/
    │   ├── mission/         the mission folder of mission 1
    │   ├── mission-01.state the state file the mission wrote
    │   ├── <operation>_mission-NN_briefing-campagne.pptx / .pdf / carte-strategique.png
    │   ├── <operation>_mission-NN_briefing-mission.pptx / .pdf / carte-tactique.png / zoom-<zone>.png
    │   ├── debriefing.fr.txt / debriefing.en.txt
    │   ├── campaign-state.before.yaml
    │   └── campaign-state.after.yaml
    └── mission-02/
        └── mission/
```

`template/` is prepared once, like any mission folder (`.\veaf-tools.exe prepare`, or the MCP action `scaffold_mission`): the map, the slots, the presets, the scripts.
Every mission of the campaign starts as a copy of it.

Its `src/presets.yaml` is therefore the frequency plan of the **whole** campaign: every mission inherits it.
Write it for the campaign's real assets — AWACS, tankers, ships, airfields — under the names the briefing uses, and update the template as soon as a mission adds an asset.
The plan `prepare` ships is an Open Training's (Magic 282.2, Arco-1 290.5…): left as it is, every radio and every kneeboard of the campaign follows it, not the mission.
The build lists every AWACS, tanker or ship no preset carries, in its log and in `presets-validation-report.md`: a mission is not ready until that list is empty.

The frequencies stay, but **the AWACS's and the tankers' positions are chosen again for every mission**, from the threat the campaign's state leaves.
A long-range air defence still alive keeps them far; destroyed or blinded, it lets them come closer and shortens the transits.
*Kolkhida* kept them more than 135 nm from Senaki for all three missions, the last one included, when the S-300 had no search radar left.
The briefing gives their new position, and why it changed.

The history is kept whole: to undo a merge, put `campaign-state.before.yaml` back in place of `campaign-state.yaml`.

## Declaring a campaign {#declare}

```yaml
campaign:
  name: Caucasus Front
  theatre: Caucasus
  era: MODERN                # MODERN, COLD_WAR or WW2: what the garrisons draw
  missions: 10               # the objectives are sized for about this many
  player_side: blue          # the players' side; blue by default
  capture_seconds: 120       # ground presence needed to take a neutral zone
  state_write_seconds: 60    # how often the state file is written in flight
  start_date: 2016-06-01     # the first mission's date; the template's otherwise
  start_time: sunrise+30*60  # start time: "06:30" or a solar expression; this is the default
  players: 5-7               # the squadron's expected size: a count (6) or a range
  objectives:
    - capture: [Senaki, Kutaisi]
    - destroy: { zone: Gudauta depot, kind: logistics }
size_classes:                # override the shipped classes, or declare new ones
  outpost: { size: 2 }
zones:
  - name: Kobuleti
    at: { airfield: Kobuleti }
    size: airfield
    side: blue
  - name: Senaki
    at: { airfield: Senaki-Kolkhi }
    size: airfield
    side: red
    radius: 3000             # in metres; 2000 by default
  - name: Gudauta depot
    at: { lat: 43.10, lon: 40.58 }
    size: outpost
    side: red
    kind: logistics          # feeds its side's reserve between missions
    display_name: Gudauta depot      # the name the players read; the name stays the key
    intel: Active depot, guarded.    # what the intelligence says, in place of the generated text
    garrison: [sa8, shilka, T-72B]   # replaces the draw, for the side declaring it
connections:
  - [Kobuleti, Senaki]
  - [Senaki, Gudauta depot]
sides:
  red: { reserve: { armor: 12, air_defense: 4, transport: 6 } }
rules:
  repairs_per_mission: 4
  assault_seconds: 600       # delay before an assault convoy leaves (see "In flight")
  intel_seconds: 1200        # delay before the other side hears it left; 0: at once
```

A complete campaign, ready to copy — western Georgia in 12 zones and 10 missions — ships with the tools: [`src/defaults/campaign-folder/campaign.yaml`](https://github.com/VEAF/VEAF-Mission-Creation-Tools/blob/develop/src/defaults/campaign-folder/campaign.yaml).

A zone is **on an airfield** (`at: { airfield: <DCS name> }`) or **at coordinates** (`at: { lat, lon }`).
An airfield zone gives its base to its owner: dynamic slots for its side, none for a neutral base.

A `capture` objective is met when the players' side holds every zone it names.
A `destroy` objective is met when the enemy no longer holds the zone: its garrison destroyed, or the zone taken.

`.\veaf-tools.exe campaign validate <folder>` checks the file, and the state against it: unknown airfield, duplicate zone, connection to an unknown zone, a graph in pieces, an objective on an unknown zone, an unknown garrison alias, a parameter out of range.
A zone renamed or removed in `campaign.yaml` after the start is reported, never silently forgotten.

## Garrisons {#garrisons}

A garrison is drawn **once** by the CAS mission generators (`veafCasMission`), for the side holding the zone and the campaign's era.
Its composition is recorded, and every following mission spawns it again **minus its losses**: a SAM site that lost two launchers starts without them.
A zone that loses its whole garrison turns **neutral**, and can be captured.

**No garrison unit on an airfield's concrete**: no runway, no taxiway, no parking.
DCS classes all of these surfaces as `RUNWAY` — at Batumi and Senaki all 82 stands are, and the concrete reaches more than 300 m from the runway centreline.
A group drawn onto it is placed again elsewhere in the zone, and a unit an older mission recorded on it is moved to the nearest bare ground when it spawns again, where the state file then keeps it.
On *Kolkhida*, a Patriot standing on Batumi's runway was blue's only loss of the evening, and Senaki's garrison would have kept its QRA on the ground.

**A SAM site is never recorded without its radar and its command post.**
When a draw of a group loses one of them (on concrete, against a building, or refused by the terrain), the group is placed again from another point and the draw that keeps them all is retained.
If none of the ten tries keeps them, the best one is recorded and DCS's log carries a warning naming the missing part.
Every unit left out of the record is also logged, with the reason.

### Size classes {#size-classes}

A size class is a set of parameters of the CAS generators: the garrison has as many infantry sections, armour platoons and air defence groups as a CAS mission of the same size, **without its transport company** — a garrison has no use for fifteen lorries.

| shipped class | `size` | `defense` | `armor` | long-range SAM | units (average, min – max) |
|---|---|---|---|---|---|
| `outpost` | 1 | 3 | 1 | no | not measured yet (23, from 12 to 36, at defence 1) |
| `airfield` | 1 | 5 | 2 | no | about 34 (40 draws on 2026-11-22, air defence included) |

The figures in brackets come from 40 draws on 2026-10-06, before the air defence went up.
Since 2026-11-18 an airfield draws an air defence group of level 5, one notch lower or higher one time in five each (SA-8, SA-15, Tunguska in the modern era, an HQ-7 one notch lower; since 2026-11-22, a Tor M2 in place of an SA-15 and a Pantsir in place of a Tunguska one time in two) — **a single one** since 2026-11-19: two groups of level 5 gave Aleppo 32 units and 121 missiles — and an outpost one group of about level 3 (Strela-10, Strela-1); before, an airfield had only short-range infrared SAMs and an outpost a Shilka.
A campaign that wants a lighter defence lowers it with `size_classes:`, for instance `airfield: { defense: 3 }`.

A long-range SAM belongs to a zone, not to its class: `long_range_sam: true` on the zone adds the battery (about 20 units) to its garrison.
Until 2026-11-17 every airfield zone drew one, and on the first evening of a persistent campaign two SA-5 17 nautical miles apart covered the whole front.
`campaign validate` refuses more than `long_range_sams.per_side` (2) zones of a side with one, and two of a side closer than `long_range_sams.min_spacing` (120 km); keep them for the key points of the network.

```yaml
long_range_sams: { per_side: 2, min_spacing: 120000 }
zones:
  - { name: Kutaisi, at: { airfield: Kutaisi }, size: airfield, side: red, long_range_sam: true }
```

A medium-range SAM is added the same way, with `medium_range_sam: true` on the zone (or on a size class): an SA-11, an SA-6 or an SA-3 for red in the modern era, an SA-6 or an SA-3 in the cold war; a Hawk or a NASAMS for blue, a Hawk in the cold war.
Red had none before 2026-11-22: short range everywhere, and one long-range battery where a zone asks for it.
`campaign validate` refuses more than `medium_range_sams.per_side` (3) per side, and two of a side closer than `medium_range_sams.min_spacing` (60 km); both values are estimates, to tune after an evening.
A zone may have both batteries.

```yaml
medium_range_sams: { per_side: 3, min_spacing: 60000 }
zones:
  - { name: Hama, at: { airfield: Hama }, size: airfield, side: red, medium_range_sam: true }
```

`size` runs from 1 to 5, `defense` and `armor` from 0 to 5, as for a `_cas` marker.
A new class must set `size`, `defense` and `armor`.

### Before the first mission {#first-mission}

The starting garrisons are drawn by mission 1 itself, in game.
The first briefing therefore speaks in intelligence terms ("estimated strength"); the real figures come with mission 1's state file.

## In flight {#in-flight}

- The **F10 map** shows each zone as a circle in its owner's colour, with its name and its garrison's strength, and the connections as dashed lines.
- The **Campaign → Situation** radio menu gives the zones, the objectives and the mission number.
- **Taking a neutral zone**: ground units of a single side stay there for `capture_seconds` (120 s by default) — CTLD 2 troops or vehicles, a convoy, a `_spawn` group, a Combined Arms vehicle, a **landed** helicopter, a CTLD 2 crate.
  The F10 map and the situation show the time left until the zone is taken ("blue capture in progress, taken in 4 min 30 s").
  Both sides present stop the clock; everybody gone cancels it.
  An aircraft in flight never counts, nor does a wreck.
  The DCS log (`dcs.log`) says, at each change, who holds a neutral zone and through which unit: that is where to read why a capture does not start.
  The zone taken gets its new side's garrison at once, paid from that side's reserve — unless an assault convoy takes it: its survivors become the garrison.

### Assault convoys {#assault-convoys}

A neutral zone is the target of every side that holds a neighbouring (connected) zone.
After `rules.assault_seconds` (600 s by default, sooner when the [opposition level](scripts/veafQraManager.en.md#opposition-level) is above 4 players: half as long at 8), a convoy leaves by road from that side's first neighbour for the target — for a mission starting with a neutral zone as for a zone turning neutral in flight.
One convoy at a time per side and target; it does not leave if its start zone changed hands.
It is armour after its start zone's size class plus a few trucks, **paid from its side's reserve**, unit by unit; an empty reserve sends nothing.
Its armour is tanks and infantry fighting vehicles of its side and of the campaign's era — two per `armor` level of the class, plus two: 4 from an `outpost`, 6 from an `airfield` —, drawn from the CAS missions' armour without scouts or personnel carriers.
It brings two trucks and at most one or two anti-aircraft guns (Vulcan, Gepard; ZU-23, ZSU-57, Shilka), never missiles, whatever its start zone's air defence.
It behaves like any convoy under fire ([veafGroundAI](scripts/veafGroundAI.en.md)): it watches ahead, splits, calls for help, falls back — except that, strong enough to fight, it does not stop short of the garrison: it drives into the zone, firing.
Its side is told it leaves and sees its axis on the F10 map at once: a line in its colour, over the link, until it arrives or is destroyed.
The other side hears of it as intelligence `rules.intel_seconds` later (1,200 s, 20 minutes, by default; 0: at once): the message ("an enemy column is leaving Senaki towards Poti") and the same line on its map come together, and a convoy destroyed before then is never reported.
Once there, it holds the zone like any ground unit and takes it after `capture_seconds`: its survivors in the zone become the garrison, with no second draw from the reserve.
The units that took the zone are the ones that become its garrison: "in the zone" is what DCS's search over the zone's circle finds, which reaches a few percent beyond its radius — a convoy halted right at the edge, 2,040 m from the centre of a 2,000 m zone, takes it and keeps it.
Blue players also send them from the **Campaign → Assaults** menu, from a blue zone to a neighbour that is not, at the mission's security level; in a [persistent campaign](PERSISTENT_CAMPAIGN.en.md#shop) it is a purchase in credits, open to every pilot.
`rules.assault_convoys: false` turns the rule off; the menu stays.

## The state file {#state-file}

The mission writes everything the next one depends on — each zone's owner, garrisons and losses, reserves, destroyed scenery, the missiles the SAMs have left, the warehouses' content — to:

```text
<Saved Games>\DCS\Missions\Saves\<campaign name>\mission-NN.state
```

In the folder name, any character other than an unaccented letter, a digit, a space, `-` or `_` becomes `_`.

It writes it every `state_write_seconds` during the flight, and at the end of the mission: a server that crashes loses one interval at most.
Every write starts with a complete temporary (`mission-NN.state.tmp`).
When `os` is available the temporary replaces the file; otherwise the file is written in turn.
Either way a write cut short leaves a whole file behind, and `campaign apply` falls back on the temporary when the file itself is cut short.

The mission scripting environment needs `io` and `lfs` (`MissionScripting.lua` not sanitizing those two).
The VEAF servers sanitize only `os` and `loadlib` (measured 2026-10-03).
Without `os`, the campaign reads the real time (the mission start, the time of the losses on the map) from the modification time of a `Logs\veafCampaign-clock.txt` file, which it rewrites at most once a second.
Without `io` or `lfs`, the mission says so once and runs anyway: the campaign simply cannot record it.

### Fetching the file from a server {#fetch-state}

The file is in the `Saved Games` of the DCS instance that ran the mission: on dcs.veaf.org, `C:/Users/veaf/Saved Games/<instance>_server/Missions/Saves/<campaign name>/`, reachable over SFTP.
Copy `mission-NN.state` to your machine — with its `.tmp` when there is one — then pass its path to `campaign apply`.

## Between missions {#between-missions}

`campaign apply` refuses a file already applied, one from another campaign, or one that skips a mission; in those cases nothing is written.
Otherwise it merges the file, then plays the **turn** with fixed rules, for both sides:

| rule | setting | default |
|---|---|---|
| each `logistics` zone held feeds its side's reserve | `rules.logistics_output` | `{armor: 2, air_defense: 1, transport: 1}` |
| lost units are replaced from the reserve, category by category | `rules.repairs_per_mission` | 4 units per side |
| a neutral zone bordered by a single side is retaken by it | `rules.counter_attack` | `true` |
| an assault convoy still on the road when the flight ends returns its survivors to its side's reserve; its dead are campaign losses | — | — |

Destroying an enemy depot means a smaller reserve, so fewer repairs and thinner garrisons behind it: an empty reserve only allows a token garrison.

The enemy's **intent** — where it puts its effort, what the next mission asks of the players — is not in the rules: Claude decides it while building the next mission, and writes it in the briefing.

## The opposition sized to the squadron {#players}

What scales with the number of players is the **enemy air**: the QRAs and the on-demand CAPs.
The ground garrisons are the campaign's books — reserves, losses, repairs — and do not depend on who came tonight.

`players` in `campaign.yaml` says the usual attendance; `campaign next --players 6` says tonight's, and wins:

```powershell
.\veaf-tools.exe campaign next . --players 6
```

`campaign next` then writes the mission's [`opposition:`](scripts/veafQraManager.en.md#opposition-level) block: a level equal to the most expected, which then follows the players **on CAP** on the players' side (`follow: air_to_air`, the ones flying with radar-guided air-to-air missiles) — if the squadron comes four-strong with two on CAP, the opposition comes down to two after a few minutes.
A second `campaign next` on the same folder changes the level only: a follow mode or a delay set in the mission since is kept.
With neither `players` nor `--players`, the mission's block is left alone.

The mission's enemy QRAs need tiers up to that size (`groups_by_enemy_count`); Claude writes them when designing the mission.
The mission briefing says it as intelligence — "the enemy reinforces its alert against a large package" — never as tiers or numbers.
It likewise announces an [expected ground counter-attack](#assault-convoys) towards a neutral zone the enemy borders, without its strength.

## The debriefing {#debriefing}

`campaign apply` also writes the debriefing of the mission flown, in French and English, in `missions/mission-NN/` (`debriefing.fr.txt`, `debriefing.en.txt`): the ground that changed hands, each side's losses zone by zone and unit type by unit type, the scenery destroyed, what the turn did next, and where the objectives stand.
It is a text to read after the evening or to post as it is; the AI assistant tells it as a story for the squadron when asked, keeping to its facts.

## The strategic briefing {#strategic-briefing}

`campaign next` writes, at the root of the mission folder, the factual part of the strategic briefing in French and English (`strategic-situation.fr.txt`, `strategic-situation.en.txt`): the front, what changed in the last mission, the enemy's reserve and garrisons, the objectives and the missions left.
The text, in the language the tools run in, also becomes the mission's briefing when the folder is created, so a mission built as it is does not fly without one; Claude adds the narrative part while designing the mission, and a second `campaign next` on the same folder does not overwrite it.

## A mission's date, time and weather {#mission-conditions}

A campaign mission is **one** mission: no weather variants.
The folder `campaign next` creates has `pipeline.weather: false` as the last block of `mission.yaml` and no `src/versions.yaml`; date, time and weather are **fixed in the mission** itself.

- **The date moves on with the campaign**: mission N+1 takes place the day after mission N, whose date `campaign apply` keeps in the campaign state. The first one takes `start_date` from `campaign.yaml`, or the template's date.
- **The time serves the mission**: `start_time` from `campaign.yaml`, a clock time (`"06:30"`) or a solar expression (`sunrise+30*60`, the default). The expression is computed for the campaign's ground — the centre of its zones — and the mission's date, on the theatre's clock: sunrise over Colchis, not over the Caucasus map's point.
- **The weather may change from one mission to the next, the ground stays visible**: no clouds, few or scattered, based between 1,500 and 3,500 m, visibility 8 km or more (9 km or more is written as 80 km, DCS's maximum; the mission briefing shows it as "10 km or more"), neither fog nor rain — CAVOK or nearly. The draw depends on the campaign's name and the mission's number: the same mission draws the same sky again.

DCS rains only under its "rainy" clouds, which are overcast: light rain under a clear sky does not exist, so a campaign's weather never has rain.

What `campaign next` set is a starting point: Claude, preparing the mission, moves the date on when the story wants it and sets the hour the mission needs (action `set_mission_date`), and may change the weather (`set_weather`) while keeping the ground visible.
A second `campaign next` on the same folder keeps what was set.
The DCS briefing shows the mission's date, time and weather; the mission briefing writes them too.

### A server that rewrites missions {#server-rewrite}

A DCSServerBot server with RealWeather or MizEdit active **replaces the date, time and weather** of every mission it serves, a campaign's included: on *Kolkhida*, mission 1 flew on 8 October, under Kutaisi's sky capped at 3,000 m, instead of the CAVOK 1 June the briefing announced.
An `ICAO_xxxx` suffix in a mission's name only picks the weather station: without it, the bot takes the one of its own configuration.
That is why `campaign next` names the mission `Campaign_<campaign>_Mission_<NN>_<title>_NoMizedit` (see [what `campaign next` sets](#squadron-settings)); a [persistent campaign](PERSISTENT_CAMPAIGN.en.md#build), whose weather the server sets, does not.
What to ask of the server's administrators, on the instance serving the campaign: that **MizEdit skip every mission whose name contains `_NoMizedit`** (`filter: '^(?!.*_NoMizedit)'`), and that **RealWeather be switched off at the instance level**, where it has no filter — the MizEdit preset keeps applying it to the other missions.
The build appends its date after the name (`…_NoMizedit_20261015.miz`): the filter looks for the marker anywhere.

## What `campaign next` sets for the squadron {#squadron-settings}

On every run, `campaign next` writes into the mission's `mission.yaml`:

- **its name**, `Campaign_<campaign>_Mission_<NN>_<title>_NoMizedit`: the title is the mission's in `briefing.yaml`, once designed, in ASCII letters, digits and dashes; no title yet, no title part. The name never contains `ICAO_`. A persistent campaign can fix it, with no date, with [`mission_file`](PERSISTENT_CAMPAIGN.en.md#mission-file).
- **`silence_atc_on_all_airbases: true`**, as on the other VEAF missions, unless the key is already there: a value set to `false` on purpose is kept.
- **the server's security**: it removes `security.disabled` and the passwords. A pilot listed in the server's `veaf-pilots.txt` passes by his level, with no password. It is a **test copy** that runs with security off, never the campaign: *Kolkhida*'s template had it, and the squadron flew mission 1 with every protected command open.

## The players' waypoints {#objective-waypoints}

`campaign next` writes the mission's `src/waypoints.yaml` from its objectives, instead of keeping the template's example: one waypoint per zone the mission's tasks name in `briefing.yaml` (else the campaign's objectives), at the zone's centre, in the tasks' order, for the players' side.

- **On the ground**, for planes and helicopters alike (`RADIO`, 0 m): the objective is on the ground, and that is where a targeting pod or a weapon slaved to the steerpoint looks. Planes and helicopters share the waypoint; the mission briefing writes "ground".
- **The name** is the zone's first word, in capitals and without accents: *Khobi depot* becomes `KHOBI`. A leading article of one or two letters is skipped: *Al-Safira* becomes `SAFIRA`. Two zones starting with the same word keep their whole names (`SENAKI_NORTH`).
- **The build adds `BULLSEYE`** to every flight plan.

Once edited, the file is yours: it carries the fingerprint of what `campaign next` wrote, and a second `campaign next` rewrites it only while that fingerprint matches.
A hand-written file in a folder created earlier is kept the same way.
The file's format is described in the [pipeline reference](../PIPELINE_REFERENCE.en.md#waypoints-by-key).

## The campaign briefing deck {#briefing-deck}

A [persistent campaign](PERSISTENT_CAMPAIGN.en.md#theatre-dossier) gets its theatre dossier and its kneeboard pages instead of this deck and the mission briefing.

`campaign next` also writes, in `missions/mission-NN/`, the **campaign's strategic briefing** as a PPTX (`<operation>_mission-NN_briefing-campagne.pptx`) and its map (`carte-strategique.png`).
It is a situation brief after the VEAF briefing template — 16:9, white, bold title top left — that imports as it is into Google Slides.
`.\veaf-tools.exe campaign briefing <folder>` regenerates it at any time, for instance after touching up the text.

Each briefing file is named after the operation (`operation:` in `briefing.yaml`, else the campaign's name) and the mission's number: `Kolkhida_mission-02_briefing-campagne.pptx`.

Every PowerPoint briefing is also written as a **PDF** beside it, under the same name (`<operation>_mission-NN_briefing-campagne.pdf`, `<operation>_mission-NN_briefing-mission.pdf`, `<operation>_dossier-de-theatre.pdf`): the same pages in the same order, readable without PowerPoint. The tool draws it itself with its own font and asks nothing of the machine: it is not a pixel copy of the slides, and a long page may run on to the next.

| Page | Where it comes from |
|---|---|
| Strategic situation — political, economic | `briefing.yaml` |
| Military situation — enemy forces, friendly forces, neutral ground | the tools, and the enemy's course of action from `briefing.yaml` |
| Strategic map | the tools: each zone at its radius, in its owner's colour, and the axes |
| Mission and intent — mission, purpose, main effect, method, end state | `briefing.yaml` |
| Campaign objectives — political, military, economic, conditions of victory | `briefing.yaml`, and the objectives of `campaign.yaml` |
| Concept of operations — one phase per mission, points of attention | `briefing.yaml` |
| Rules of engagement — targeting, protection of civilians and infrastructure, self-defence | `briefing.yaml` |
| Mission N — its tasks | `briefing.yaml` |
| Annex — Campaign rules | the tools, from the rules of `campaign.yaml` |

**Facts are generated, prose is written.**
The tools write what the campaign knows; the situation, intent, concept and rules of engagement are written in `briefing.yaml`, next to `campaign.yaml`, by Claude or by hand.
Without `briefing.yaml`, the deck holds the generated part only, and says so; `campaign validate` checks the file.
Only the annex speaks of the game's mechanics: the rest reads as a staff would speak.

**The enemy stays mysterious.**
The deck never gives an enemy strength, nor its reserve: only what the intelligence says of it, with the reliability of its source.
A fixed site — a zone's long-range SAM — is named as soon as the campaign state records it: its battery is drawn when the mission starts, so it is "likely, type unconfirmed" before mission 1, then named ("SA-10 battery confirmed") from mission 2 on.
A zone can carry its own intelligence text (`intel:`) and the name the players read (`display_name: Khobi depot`).
That name also shows in the game: on the F10 map, in the Campaign menu and in the messages. `name` stays the key of the save, the objectives and the connections: changing `display_name` resets nothing.

```yaml
operation: Kolkhida
situation:
  political:
    - Ten days ago, red forces crossed the Inguri and gained a foothold in the Colchis plain.
    - Negotiations are opening; every kilometre the enemy holds when they do will be his.
  economic: The port of Poti has stopped working.
  enemy_course_of_action: Hold Senaki under its air defence, then resume the offensive.
mission: In 3 missions, the coalition retakes Senaki and destroys the Khobi depot.
intent:
  purpose: Deprive the enemy of the means to resume the offensive.
  main_effect: Cut Senaki off from its logistic support.
  end_state: Senaki and Poti held, Khobi destroyed, the towns spared.
objectives:
  political: [Restore the government's authority up to the Inguri.]
  military: [Retake Senaki airfield., Destroy the Khobi depot.]
  economic: [Reopen the port of Poti, intact.]
concept:
  phases:
    - { title: "Phase 1 — mission 1: the gate of Poti", text: Take Poti and start wearing down Khobi. }
  attention: [Zugdidi is not an objective.]
rules_of_engagement:
  targeting: [Positive identification of every target before firing.]
  civilians: [No area bombing in built-up areas.]
  self_defence: [The right of self-defence is never restricted.]
missions:
  1:
    title: The gate of Poti
    tasks:
      - { title: Take Poti — priority 1, text: Secure the port with heliborne troops. }
```

Each text is a string or a list of paragraphs.
A text holding ": " goes in quotes (`"Targets: red units."`): without them YAML reads it as a key and its value, and `campaign validate` says so.
After each mission, the coming mission's page and the concept's progress are rewritten from the debriefing; the rest is kept as long as the situation does not change it.

The map is drawn on OpenStreetMap tiles, cached in `%LOCALAPPDATA%\veaf-tools\tiles`; the tools identify themselves to the server by their GitHub address, and nothing else.
Without the network, the map is drawn on a plain background and the deck says so: run `campaign briefing` again once online.

## The mission briefing {#mission-briefing}

Next to the campaign briefing, each mission has its **mission briefing**: `missions/mission-NN/<operation>_mission-NN_briefing-mission.pptx`, after the VEAF mission briefing, with its tactical map (`carte-tactique.png`) and one zoom per objective (`zoom-<zone>.png`).
It is read from the **built** mission: `campaign briefing` writes it as soon as a `.miz` exists in `missions/mission-NN/mission` (at its root or in `build/`), and says how to get one otherwise.
Run `campaign briefing` again after every change to the mission.

| Page | What it says |
|---|---|
| Cover | the operation and the mission's number, its title (`briefing.yaml`), the date and time |
| General situation | context, mission (the tasks), bullseye (DMS, bearing and range from a friendly base), departures, threat (the intelligence, and the enemy's interception alert), weather and time **read from the mission** |
| ATO | the players' flights (callsign, type, count, base, pilot lines, free loadout), the airfields with dynamic slots, the support (AWACS, tankers) with frequency and TACAN, the control (the carrier's tower in VHF, airfields) |
| Tactical situation | zones, axes, interception alert zone, carrier, AWACS orbit, tanker track, bullseye, the players' waypoints numbered as in the navigation plan, a scale in nm |
| One page per objective | the zone at its radius, its intelligence, the task naming it |
| Mission flow | objectives, air opposition, air defences, other information (refuelling, diversion fields, rescue) |
| Frequency plan | UHF then VHF, guard first |
| Navigation plan | the waypoints the players' planes then helicopters carry after their departure, `BULLSEYE` included: name, DMS position, altitude and its reference (`BARO`, or `AGL` above the ground); the aircraft types when a category carries several routes |
| Objective coordinates | each zone's centre in DMS, and its elevation when the theatre has a terrain grid (swept by `terrain-sweep`, or downloaded when published) |

The objectives are the zones the mission's task titles name in `briefing.yaml` ("Frapper le dépôt de Khobi" names the zone *Dépôt de Khobi*), or else the campaign's objectives.
The flights are the players': neither the dynamic-slot templates nor the VEAF spawn templates are flights; a support aircraft appears once, by its task; the wind is said from where it comes, as a pilot reads it.

The navigation plan is read from the players' flights and from the dynamic-slot templates, which a campaign's players fly from: these are the [waypoints](#objective-waypoints) the build injected into them.

**No target coordinate**: a garrison is drawn when the mission starts, so no unit's position is known when the briefing is written, and it says so — exact positions are found in flight.
The maps' labels never overlap one another or a symbol.

## What is still to verify in game {#to-verify}

These points are written and tested outside DCS, but not measured in game yet:

- what `Airbase.setCoalition` and `Airbase.autoCapture(false)` do to the dynamic slots and warehouses of a base changing sides;
- how exact the warehouse content read in flight is, and writing it back into the next mission (not done yet);
- whether a SAM can start a mission with fewer missiles (the count left is recorded, not replayed yet);
- how to make a bridge or a building start destroyed (the destroyed scenery is recorded, not replayed yet);
- airfield garrisons kept off the concrete, and an older unit moved off the runway, at Batumi and Senaki;
- the altitude a module shows for an objective steerpoint on the ground (`RADIO`, 0 m).

See also the [`veafCampaign` module reference](scripts/veafCampaign.en.md).
