# Set up a persistent campaign

> This page is for the mission maker: from a blank sheet to the `.miz` file on the server.
> Two routes lead to the same result: the AI assistant, or the command line.
> Each setting is detailed in the [reference](../PERSISTENT_CAMPAIGN.en.md).

## What you need {#prerequisites}

- The VEAF tools installed (`veaf-tools.exe`). The commands on this page are typed in PowerShell, the default shell on Windows.
- A **template** mission: a mission on the wanted map, with an AWACS and two tankers (a boom, a basket). It must contain them before the first `campaign next`.
- A DCS server whose `MissionScripting.lua` opens `io` and `lfs`. VEAF servers do. Without them the campaign runs but does not save.

## Route 1: with the AI assistant {#with-an-ai}

The assistant builds the campaign end to end, without a terminal.
You bring the theatre, the front and your choices: it writes the file, prepares the mission, builds it and checks it.
The step-by-step procedure is in [With an AI](../PERSISTENT_CAMPAIGN.en.md#with-an-ai).
Installing the assistant is covered in [Install the assistant](../AI_ASSISTANT_INSTALL.en.md#for-an-ai-assistant).

## Route 2: on the command line {#with-the-cli}

1. Create the campaign folder, for instance `C:\Campagnes\Georgie`.
2. Copy the shipped example into it, [`campaign-folder-persistent/campaign.yaml`](https://github.com/VEAF/VEAF-Mission-Creation-Tools/blob/develop/src/defaults/campaign-folder-persistent/campaign.yaml), and rewrite it for your campaign (see below).
3. Prepare the model mission, `template\`, in that folder like any mission folder: see [The campaign folder](../CAMPAIGN.en.md#campaign-folder).
4. Check the campaign, create its starting state, then make the mission:

```powershell
.\veaf-tools.exe campaign validate C:\Campagnes\Georgie
.\veaf-tools.exe campaign init C:\Campagnes\Georgie
.\veaf-tools.exe campaign next C:\Campagnes\Georgie
```

- `validate` checks the file and reports every known defect. An error stops, a warning is for reading.
- `init` writes the campaign's starting state (`campaign-state.yaml`) from `campaign.yaml`. It refuses to overwrite an existing state.
- `next` makes the mission and its briefings in `missions\mission-01\`. Run again on the same folder, it updates the mission without touching your work.

Then you build the mission in `missions\mission-01\mission` like any VEAF mission:

```powershell
.\veaf-tools.exe mission build mission.miz C:\Campagnes\Georgie\missions\mission-01\mission
```

The first argument, `mission.miz`, lets `mission.yaml` name the file; the second is the mission folder.

`campaign apply` does not apply here: there is no "between two missions".

## Describe the campaign: `campaign.yaml` {#campaign-yaml}

It is the `campaign.yaml` of a multi-mission campaign, with `mode: persistent` and, if needed, a `dynamic:` block.
Objectives are optional: without them, victory is holding every zone. With them, see [the mission's objectives](../PERSISTENT_CAMPAIGN.en.md#objectives).

```yaml
campaign:
  name: Georgia Front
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
```

A complete, ready-to-copy example ships with the tools: `src/defaults/campaign-folder-persistent/campaign.yaml`.
The full syntax is in [Declaring a persistent campaign](../PERSISTENT_CAMPAIGN.en.md#declare).

### Zones and their kinds {#zones}

| Kind | How to declare it | What it does |
|---|---|---|
| Airfield | `at: { airfield: … }`, no `kind` | can be captured, its slots follow |
| Outpost | `at: { lat, lon }`, no `kind` | a garrison |
| Factory | `kind: factory` | three buildings and a small garrison; it fills its side's resource stock |
| Depot | `kind: depot` | three buildings; it speeds up resupply and keeps a reserve |

Put a zone near an airfield **on** the airfield (`at: { airfield: … }`): within 4 km, with no `kind`, DCS and the campaign would each take their own object, and validation warns.
The detail is in [Factories and depots](../PERSISTENT_CAMPAIGN.en.md#zone-kinds).

### Links form the network {#network}

The `connections` link zones two by two.
They draw the supply network: production passes from zone to zone, and only through zones of the same side.
An enemy or neutral zone cuts the road.
A zone that no factory or depot reaches is no longer repaired by the network: no convoy leaves for it.
How it works is explained in [Resupply and rebuilding](supply.en.md); the keys are in [The supply network](../PERSISTENT_CAMPAIGN.en.md#network).

A good map has at least one factory and one depot per side, and links that leave a detour when a road is cut.

### Long-range SAMs {#long-range-sams}

`long_range_sam: true` on a zone places a long-range SAM there.
By default, validation refuses more than two per side, and two of the same side less than 120 km apart (`long_range_sams.per_side` and `min_spacing`): two SA-5s too close together covered a whole front on the first evening played.
Keep them for key points: a big base, a factory, a depot.
See [Long-range SAMs](../PERSISTENT_CAMPAIGN.en.md#long-range-sams).

### Settings: the `dynamic:` block {#dynamic}

All settings are optional and have a default value:

```yaml
dynamic:
  wake_radius: 60000
  economy:
    start_credits: 500
```

The full table is in [Every setting](../PERSISTENT_CAMPAIGN.en.md#settings).
Resupply settings are in [Resupply and rebuilding](supply.en.md#settings).

## What `campaign next` prepares for you {#what-next-does}

- **Slots**: the player side's `airports:` list, with **every airfield of the campaign**, whatever its side at the start. An airfield captured in flight then offers its slots.
- **Waypoints**: one per zone, at the centre, numbered. Players read them in the situation, the shop and every announcement. See [A waypoint per zone](../PERSISTENT_CAMPAIGN.en.md#waypoints).
- **The radio plan**: airfield VHF, AWACS and tanker UHF. See [The radio plan](../PERSISTENT_CAMPAIGN.en.md#radio-plan).
- **CTLD crates and troops**: the "Zone supplies" crate, the "Spy" team and the "Sappers".
- **The theatre dossier and the kneeboard**: the pilots' briefing, drawn from `briefing.yaml`. See [The theatre dossier and the kneeboard](../PERSISTENT_CAMPAIGN.en.md#theatre-dossier).
- **The "fog of war" F10 view**: a pilot sees only the enemies their side has detected.

Weather, date and time are **not** fixed: the server sets them (with RealWeather), because a campaign lasts weeks.

## What is refused or flagged {#checks}

`campaign validate` and `campaign next` warn about every defect seen on the first flight evening:

- a zone placed by coordinates less than 4 km from an airfield, with no `kind`;
- no AWACS or tanker in `dynamic.support.assets`, or a name that is no group of the template;
- no boom tanker, or no basket tanker: without a boom, F-16s could not refuel; without a basket, neither could F/A-18s and AV-8Bs.
  The A-10C II refuels at a basket, because the build ticks its PRA adapter ([`mission.probe_refueling_adapter`](../../MISSION_YAML_REFERENCE.en.md#probe-refueling-adapter)); without a boom, only the A-10s without that adapter could not refuel (A-10A, A-10C, A-10C II with `false`);
- a template radio channel named after an airfield of another theatre;
- more long- or medium-range SAMs than allowed, or too close together: this is an error.

A persistent campaign accepts no interpreter command (a unit named `#veafInterpreter["…"]` in the editor): its units would come back new at each restart, their losses forgotten.
Declare what the campaign must hold as a zone with its garrison.

## The mission file name {#mission-file}

DCS's server browser shows the file name: the default name is too long, and the date changes with each redeployment.
`mission_file` gives a fixed name:

```yaml
campaign:
  name: Northern Syria
  mode: persistent
  mission_file: Campagne_Oronte
```

The build then writes `Campagne_Oronte.miz`, and a redeployment simply replaces the file.
See [The mission's file name](../PERSISTENT_CAMPAIGN.en.md#mission-file).

## Put the mission on the server {#publish}

1. Build the mission (see above).
2. Put the `.miz` on the server and start it.
3. Give the pilots the theatre dossier (PDF) and the kneeboard.

For the save, the server files and the bot, see [Administer](admin.en.md).
A campaign already running keeps what its save drew: an added zone takes its declared state, a removed zone is ignored.

## Check before flying {#self-check}

In game, F10 → Other → VEAF → Campaign → **Self-check (admin)** shows an `OK` or `KO` line per mechanism: zones placed, save read back and written, dormancy, captures, factories, network.
The detail is in [Checking a mission in game](../PERSISTENT_CAMPAIGN.en.md#self-check).
