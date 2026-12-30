# Pipeline Reference

This page documents the optional **build pipeline** steps that `veaf-tools mission build` can run after generating `veaf-config.lua`. Each step injects data into the `.miz` file from a separate YAML configuration file.

---

## Overview

The pipeline runs the following optional steps, in this order:

| Step | Config file | What it does |
|------|-------------|--------------|
| `spawnable_aircrafts` | `src/spawnables.yaml` | Injects **spawnable** aircraft groups (`veafSpawn-` prefix, cloned by `veafSpawn`) |
| `dynamic_slot_templates` | `src/dynamic-slot-templates.yaml` | Injects **dynamic-slot templates** (`dynSpawnTemplate = true`, consumed by DCS) |
| `presets` | `src/presets.yaml` | Injects radio frequency presets into human-piloted aircraft groups |
| `waypoints` | `src/waypoints.yaml` | Injects waypoint templates into human-piloted aircraft groups |
| `warehouses` | `src/warehouses.yaml` | Wires the warehouses for Dynamic Slots |
| `spawn_data` | `src/spawn-groups.yaml` *(optional)* | Injects the spawn database (`_spawn unit`/`_spawn group`); **always on** (framework data is embedded) |
| `weather` | `src/versions.yaml` | Creates multiple mission variants with different weather and time |

The two aircraft steps run first: they create the slots that then receive the presets and the waypoints.
The section numbers below follow the reading order, not the build order.

Each step is **on by default**.
When its file is missing from the mission folder, the build first copies the shipped file (`published/src/defaults/mission-folder/`) there, with a warning, and the step runs on that copy (the two aircraft catalogues are created [empty](#shipped-catalogue-fallback)).
To skip a step, set it to `false` in `mission.yaml`: its file is then not copied.
`spawn_data` also embeds the framework spawn database: `src/spawn-groups.yaml` only extends it.

Put your files in `src/`: with no `file:` under `pipeline:`, the build looks only there.
A `waypoints.yaml`, `warehouses.yaml` or `versions.yaml` at the root of the mission folder is ignored, unless a `file:` names it.

---

## Controlling the Pipeline (`mission.yaml`)

```yaml
pipeline:
  presets: false                        # skip even if src/presets.yaml exists
  waypoints: true                       # default: runs, shipped file copied when missing
  spawnable_aircrafts:
    file: src/my-spawnables.yaml        # non-default file path
    mode: replace                       # add (default) | replace
  dynamic_slot_templates: false         # skip dynamic-slot-template injection
  spawn_data: false                     # disable spawn-database injection (framework included)
  weather: false                        # skip weather variants
```

### `pipeline:` fields

| Field | Type | Default | Required | Description |
|-------|------|---------|----------|-------------|
| `presets` | bool \| object | on | No | `true`/unset = runs (shipped file copied when missing), `false` = always skip, object = custom options |
| `waypoints` | bool \| object | on | No | `true`/unset = runs (shipped file copied when missing), `false` = always skip, object = custom options |
| `spawnable_aircrafts` | bool \| object | on | No | `true`/unset = runs (shipped catalogue when the file holds no group, see [the fallback](#shipped-catalogue-fallback)), `false` = always skip, object = custom options |
| `dynamic_slot_templates` | bool \| object | on | No | `true`/unset = runs (shipped catalogue when the file holds no group, see [the fallback](#shipped-catalogue-fallback)), `false` = always skip, object = custom options |
| `spawn_data` | bool \| object | always | No | `true`/unset = **always runs** (framework data embedded), `false` = disable entirely, object `{file: …}` = non-default mission file |
| `warehouses` | bool \| object | on | No | `true`/unset = runs (`src/warehouses.yaml`; shipped file copied when missing), `false` = always skip, object = custom options |
| `weather` | bool \| object | on | No | `true`/unset = runs (shipped file copied when missing), `false` = always skip, object = custom options |

When set to an object, the following sub-fields apply:

| Sub-field | Type | Default | Description |
|-----------|------|---------|-------------|
| `file` | string | *(see step defaults)* | Path to the config file, relative to the mission folder |
| `mode` | `add` \| `replace` | `add` | *(group-injection steps only)* `add` keeps existing groups; `replace` updates same-named groups |
| `enabled` | bool | `true` | Disables the step without losing the other sub-fields — the long form of `<step>: false` |
| `kneeboards` | bool | `true` | *(`presets` step only)* `false` keeps the frequency injection and renders no kneeboard PNG |

**Missing file** (step unset or `true`): the build copies the shipped file into the mission folder, with a warning, then runs the step.
Only `false` (or `enabled: false`) prevents both the copy and the step.

---

## Step 1 — Radio Presets (`presets.yaml`) {#pipeline-step-1-presets}

Injects radio frequency presets into every aircraft group that has at least one human pilot (Client/Player skill). Also generates one kneeboard PNG per aircraft type that receives presets.

> **Disabling kneeboards**: the step's mapping form accepts a `kneeboards` sub-flag (default `true`). Setting `pipeline: { presets: { enabled: true, kneeboards: false } }` keeps the radio frequency injection but generates no kneeboard PNG plates (`KNEEBOARD/<type>/IMAGES/presets[-<coalition>][_<n>].png`, plus the shared calibration page `KNEEBOARD/IMAGES/00-veaf-calibration.png`).
>
> The kneeboard pages an earlier build wrote are removed from the built mission, with `kneeboards: false` as with `presets: false`, and so are those of an aircraft type that no longer gets one. Their copies may stay in `src/mission/KNEEBOARD/` (`extract` deletes nothing from the folder): every build leaves them out, and they are safe to delete. A page added by hand in `KNEEBOARD/` stays.

### Default file location

```
<mission-folder>/src/presets.yaml
```

### Two authoring formats {#two-authoring-formats}

Since [ADR 0010](https://github.com/VEAF/VEAF-Mission-Creation-Tools/blob/develop/docs/adr/0010-per-type-radio-preset-projection.md), `presets.yaml` accepts two layers, which coexist:

- **`channel_lists`** (recommended): the mission-maker declares their channel lists once per coalition, by functional **Radio role** (primary UHF, primary VHF, FM…), and the build automatically projects each list onto every aircraft type's physical radios, honouring that type's hardware quirks (channel 0, reserved slots, hardcoded special channels, radio fusion — AJS-37, OH-58D, Mi-24P…). One frequency change propagates to the whole fleet. These per-type projection rules are documented on the developer side: [Per-type radio-preset projection](developer/radio-preset-projection.en.md).
- **`radios_collection` / `presets_collection` / `presets_assignments`** (legacy): the mission-maker defines each preset's content radio by radio, then explicitly assigns it per aircraft type. This format remains fully supported and now serves as the **manual override mechanism**: an explicit assignment in `presets_assignments` for a given type always wins over the `channel_lists` automatic projection — including the special value `none` (no injection at all).

In both cases, `channels_collection` (the frequencies) stays the shared source for both formats.

> **`convert-v5` names frequencies automatically.** When converting a v5 mission, hardcoded frequencies are replaced with **names** in `presets.yaml` — the theatre's airfields (`Gudauta`, `Batumi`…) and VEAF call-signs (`Guard`, `Archer`, `Texaco-1`…) — and the matching `channels_collection` is inserted to resolve them. A frequency with no known name is left as a raw number. The faithful copy `presets.v5.yaml` keeps the raw frequencies.

> **An airfield frequency is never typed.** The `airports-<theatre>` collections of the default `presets.yaml` are generated from DCS (the frequencies the F10 view shows, and the TACAN): refer to an airfield by its name (`02: Batumi`). To choose the bases that deserve a channel and write a mission's `bases` collection with their real frequencies: [`content airfield-channels`](CLI_REFERENCE.en.md#airfield-channels).

### Schema — `channel_lists` (recommended model)

```yaml
# ── Channel definitions (shared by both formats) ───────────────────────────
channels_collection:
  <set-name>:                           # logical group of channels (e.g. airports-caucasus)
    <channel-name>:                     # individual channel identifier
      title: "Batumi / 16X"            # human-readable label
      freqs:
        uhf: 260                        # UHF frequency (MHz)
        vhf: 131                        # VHF-AM frequency (MHz)
        fm: 40.4                        # FM frequency (MHz)

# ── Channel lists by radio role ─────────────────────────────────────────────
channel_lists:
  <coalition>:                          # blue | red
    primary_1:                          # 1st V/UHF radio (uhf band)
      01: Guard
      02: Batumi
    primary_2:                          # 2nd V/UHF radio (vhf band); also the warbirds' single radio
      01: Guard
      02: Batumi
    fm_supplement:                      # FM as a 3rd radio, atop two primaries (e.g. A-10C)
      01: 30
    fm_substitute:                      # FM as the 2nd radio, replacing a 2nd primary (e.g. helicopters)
      01: 30
    fm_secondary:                       # a 2nd supplemental FM radio (e.g. OH-58D); defaults to a copy of fm_supplement
      01: 31
```

**Radio roles** (fixed vocabulary):

| Role | Band | Usage |
| --- | --- | --- |
| `primary_1` | uhf | 1st V/UHF radio |
| `primary_2` | vhf | 2nd V/UHF radio; the warbirds' single radio |
| `fm_substitute` | fm | FM replacing a 2nd primary radio (helicopters with a single primary radio) |
| `fm_supplement` | fm | FM atop two primary radios (attack aircraft, e.g. A-10C) |
| `fm_secondary` | fm | a 2nd supplemental FM radio (e.g. OH-58D); defaults to a copy of `fm_supplement` if not declared |

The build automatically assigns each aircraft type's physical radios to the role they match (deduced from their hardware frequency ranges), then projects that role's declared channel list onto it. A channel lacking a frequency for the role's band is dropped: the build says so with a warning, and `validate` reports it too.

Channel **1** of the first radio also becomes the group's frequency: the flight starts on it. The shipped plan therefore puts no Guard on channel 1, nor anywhere: every aircraft reaches Guard with its own control, and a flight used to start on the distress frequency.

### Schema — legacy format (manual override)

```yaml
# ── Radio definitions ──────────────────────────────────────────────────────
radios_collection:
  <set-name>:                           # logical group of radios (e.g. blue_radios)
    <radio-name>:                       # identifier referenced in presets_collection
      title: "UHF"                      # label shown on kneeboard
      type: uhf                         # uhf | vhf | fm
      channels:
        01: Guard                       # channel number → channel-name (from channels_collection)
        02: Batumi
        10: Stennis

# ── Preset definitions ────────────────────────────────────────────────────
presets_collection:
  <set-name>:                           # logical group of presets (e.g. blue_presets)
    <preset-name>:                      # identifier referenced in presets_assignments
      title: "Blue coalition - UHF/VHF/FM"
      radios:
        radio_1: <radio-name>           # slot → radio-name (from radios_collection)
        radio_2: <radio-name>
        radio_3: <radio-name>

# ── Assignment rules (manual override of channel_lists) ────────────────────
presets_assignments:
  <coalition>:                          # blue | red
    <category>:                         # plane | helicopter
      all: <preset-name>               # default preset for all aircraft of this type
      <aircraft-type>: <preset-name>   # override for a specific DCS type (e.g. A-10C_2) or a regex pattern (e.g. A[-]10C.*)
      <aircraft-type>: none             # disables all injection for this type (no channel_lists equivalent)
```

### Minimal example

```yaml
channels_collection:
  common:
    Guard:
      title: Guard
      freqs:
        uhf: 243.0
        vhf: 121.5

channel_lists:
  blue:
    primary_1:
      01: Guard
```

### Channel value

A channel can be defined in three ways, in `channel_lists` as well as `radios_collection`:

- a **channel name** (alias resolved from `channels_collection`): `01: Guard`;
- a direct **frequency** (MHz): `01: 243.0`;
- an **object**: `01: { freq: 243.0, mod: 1 }`, where `mod` is the modulation (`0` = AM, `1` = FM). The `mod` field is optional; when absent, DCS uses its default.

### Heading on the VEAF website (`kind:`) {#channel-kind}

The build also sends the plan's named channels to DCSServerBot, for the VEAF website's radio; nothing to declare in `mission.yaml`.
It reads them from the `presets` step's file (its `file:`, else `src/presets.yaml`); with `presets: false`, nothing is sent.
`kind:` files a channel under a heading of that radio: `airfield`, `support`, `carrier`, `jtac`, `flight`, `beacon` or `other`.
It goes on the channel's definition in `channels_collection`, or on a `channel_lists` entry with no channel name (`{freq, title, kind}`).
Without `kind:`, the heading comes from the collection: `flights` gives `flight`, `bases` and `airports-*` give `airfield`, any other gives `other`.
Details: [On the VEAF website](mission-maker/concepts/radio-presets.en.md#website).

### Channel priority and colour (kneeboards)

On a plan entry (object form), two optional attributes enrich the kneeboard
([ADR 0012](https://github.com/VEAF/VEAF-Mission-Creation-Tools/blob/develop/docs/adr/0012-channel-priority-colour-and-ajs37-packing.md)):

- **`priority: <n>`** — highlights the channel on **every** kneeboard (a `Pn`
  marker + orange Name/Freq cells). On the **AJS-37 (Viggen)** only, priorities
  1 to 4 additionally fill the FR22 Special 1/2/3 and FR24 H shortcut buttons.
  Declare it **in `channel_lists`** (one entry per priority value).
- **`color: <colour>`** — colours the **CH** cell to group channels visually.
  Value: a colour name (`green`, `blue`…) or `#RRGGBBAA`. Accepted in
  `channel_lists` **and** in `channels_collection` (the plan entry wins over the
  channel definition).

```yaml
channel_lists:
  blue:
    primary_1:
      01: { channel: Guard, priority: 4, color: red }   # Pn + highlight; on the Viggen → FR24 H
      02: { channel: Texaco-1, priority: 1 }             # on the Viggen → FR22 Special 1
      03: { channel: Batumi, color: "#2E7D32" }          # visual grouping (CH cell)
```

Kneeboards are generated **one per injected aircraft type**, in that type's DCS
folder (`KNEEBOARD/<type>/IMAGES/`).

### v5 conversion: two files (`convert-v5`)

Since [ADR 0010](https://github.com/VEAF/VEAF-Mission-Creation-Tools/blob/develop/docs/adr/0010-per-type-radio-preset-projection.md), `convert-v5` emits **two** preset files:

- **`presets.yaml` — simplified plan (default, loaded by the build)**: `channel_lists`, plus the v5 preset of the aircraft on which the plan would make a radio unusable (see below). The build projects the crystallisation onto every aircraft automatically — warbirds included (VHF/FM-capable radios), dropping out-of-band channels. This is the file that fully exploits the preset-plan model.
- **`presets.v5.yaml` — faithful copy (reference / rollback, NOT loaded by the build)**: the complete iso-functional conversion (`channel_lists` + a dedicated `{coalition}_{aircraft}` preset per bespoke layout, reproducing the exact channel → frequency map and `mod`, see ADR 0003).

**Caution**: the plan may make some frequencies **diverge** from the original v5 mission — the fused or modulated radios of some jets and helicopters (AJS37, F-15E, AH-64D…) are projected at best effort (partially) until a dedicated `dcs-radio-layouts.yaml` entry exists for their type. `convert-v5` warns which aircraft are projected at best effort. An aircraft keeps its v5 preset in `presets.yaml`, however, when the plan would empty one of its radios, fill it with another band's channels or give it a frequency it cannot tune: the Bf 109's FuG 16 stays between 38 and 42 MHz, the Mosquito keeps its HF radio. The report gives that list too. **Review and edit `presets.yaml`**; when in doubt, the exact v5 reproduction stays in `presets.v5.yaml` (copy it over `presets.yaml` to restore iso-functional behaviour).

### Frequency validation

At injection time, every frequency assigned to an aircraft is checked against the hardware specs of that aircraft's radios.

**Default behaviour (normal build):**

- **Critical aircraft** (`dcs_rejects_on_load: true` in the specs): if a frequency is out of range, a `WARNING` is emitted in the log. These are the aircraft for which DCS raises an error when the mission loads.
- **Other aircraft**: no warning in the log.

For every aircraft, critical or not, the build removes the out-of-range channels before injecting: otherwise DCS would refuse to save the mission.
When no frequency of the preset is in the aircraft's range, the group keeps its original radio, with a warning.

**Automatic report:**

After each preset injection, a file `presets-validation-report.md` is automatically created in the mission folder if at least one aircraft (critical or not) has out-of-range frequencies. The file lists all issues with the invalid values and a YAML snippet to disable them temporarily. If no issues are found, the file is deleted.

The report, and the build's log, also list **every AI AWACS and tanker whose frequency is on no preset injected for its coalition**: its pilots would find it neither on their radios nor on their kneeboard. It is the sign that the shipped channel plan was kept instead of the mission's; add its channel to `src/presets.yaml`. A coalition that received no preset is not checked.

```
<mission-folder>/presets-validation-report.md
```

The report commits without noise: it carries no date and no machine path. The presets file is named from the mission folder (`src/presets.yaml`) and the mission by its name, without the `.miz`'s date; two builds of the same presets, from two folders or on two days, write the same file.

**Temporarily disabling injection for an aircraft:**

While fixing the presets, you can disable injection for a specific aircraft type by assigning it the value `none` in `presets_assignments`:

```yaml
presets_assignments:
  blue:
    plane:
      MiG-19P: none   # DCS rejects standard frequencies — fix pending
```

Once the presets are corrected, remove the `none` line to re-enable injection.

Specs cover the player-flyable aircraft of the [reference table](mission-maker/dcs-radio-specs.en.md) and are sourced from [dcs-lua-datamine](https://github.com/Quaggles/dcs-lua-datamine).
If an aircraft is not in the database the check is silently skipped.

> **See also**: [`doc/mission-maker/dcs-radio-specs.md`](mission-maker/dcs-radio-specs.en.md) — full reference table of valid frequency ranges and list of critical aircraft.  
> To regenerate after a DCS update: `poetry run veaf-build update-dcs-data --radio`

---

## Step 2 — Waypoints (`waypoints.yaml`) {#pipeline-step-2-waypoints}

Injects waypoint templates into human-piloted aircraft groups. Only groups with at least one Client/Player unit are modified.

### Default file location

```
<mission-folder>/src/waypoints.yaml
```

### Schema

```yaml
# ── Waypoint definitions ───────────────────────────────────────────────────
waypoints:
  <WAYPOINT_NAME>:
    type: "Turning Point"               # DCS waypoint type
    action: "Turning Point"             # DCS waypoint action
    alt: 6096                           # Altitude in metres
    alt_type: "BARO"                    # BARO | RADIO
    speed: 200                          # Speed in m/s
    speed_type: "TAS"                   # TAS | IAS
    x: 75869                            # Mission X coordinate
    y: 48674                            # Mission Y coordinate
    name: "POTI"                        # What the cockpit shows (optional, the key when absent)
    ETA: 364.89                         # Estimated time of arrival in seconds (optional)
    ETA_locked: false                   # Lock ETA (optional)

# ── Flight plan assignments ────────────────────────────────────────────────
settings:
  <PLAN_NAME>:
    category: "plane"                   # plane | helicopter (optional filter)
    coalition: "blue"                   # blue | red (optional filter)
    type: "F-16C_50"                    # DCS aircraft type (optional filter)
    country: "USA"                      # Country name (optional filter)
    waypoints:                          # the waypoints' KEYS, in flight order
      - <WAYPOINT_NAME>
```

### A plan takes its waypoints by key {#waypoints-by-key}

A waypoint has a **key** (`<WAYPOINT_NAME>`) and a `name:`. A plan refers to it by its key; the cockpit shows its `name:`, or its key when it has none. Two waypoints may share a name but never a key: `POTI` at 10 000 ft for the planes and `POTI_LOW` at 500 ft above the ground for the helicopters, both shown as `POTI`.

A plan lists its waypoints as a list of keys. The older mapping form — `HOLDING_POINT: "HOLDING_POINT"` — still loads, but **only its keys are read**: the value is ignored, so `POTI: "POTI_LOW"` flies to `POTI`. The build warns when a value names another waypoint.

The build also appends a `BULLSEYE` waypoint, at the mission's own bullseye, to every flight plan: do not declare one.
It stands on the ground (0 m above it, `RADIO`), where a targeting pod or a weapon slaved to the steerpoint looks; it was at 20,000 ft `BARO` until 2026-11-17.

### Matching priority

When several flight plans fit a group, the one stating the most criteria wins (`type`, `category`, `coalition`, `country`).
The criteria are not ranked against each other: a plan stating `category` and `coalition` beats a plan stating only `type`.
On a tie, the plan declared first in the file wins.
A plan with no criterion is the wildcard for every other group.

### Minimal example

```yaml
waypoints:
  POTI:
    type: "Turning Point"
    action: "Turning Point"
    alt: 3048
    alt_type: "BARO"
    speed: 180
    speed_type: "TAS"
    x: -295152
    y: 617091

settings:
  BLUE_PLANES:
    category: "plane"
    coalition: "blue"
    waypoints:
      - POTI
```

---

## Step 3 — Aircraft Groups: spawnables (B) and dynamic-slot templates (C) {#pipeline-step-3-aircraft-groups}

Two **distinct uses** of injected aircraft groups, handled by two independent steps (see [ADR 0002](https://github.com/VEAF/VEAF-Mission-Creation-Tools/blob/develop/docs/adr/0002-aircraft-group-injection-sort-criteria.md)):

- **(B) spawnable groups** (`src/spawnables.yaml`, step `spawnable_aircrafts`): real hidden groups cloned on demand in-game by `veafSpawn`. Marker: the `veafSpawn-` name prefix.
- **(C) dynamic-slot templates** (`src/dynamic-slot-templates.yaml`, step `dynamic_slot_templates`): groups used as a **model** for DCS Dynamic Slots, consumed natively by the engine. Marker: the DCS flag `dynSpawnTemplate = true`.

At extraction (`extract-aircraft-groups`), each group is routed to one of the two families by this criterion (the flag wins over the prefix); other groups are ignored. By default extraction writes **both** files; `--kind spawnable|dynamic-template` restricts it to one. The old `.*[tT]emplate.*` name sort is abandoned (it misrouted a spawnable named "… Template …").

### Default file locations

```
<mission-folder>/src/spawnables.yaml              # (B) spawnable_aircrafts
<mission-folder>/src/dynamic-slot-templates.yaml  # (C) dynamic_slot_templates
```

> **v6 hard break**: the old `src/aircraft-templates.yaml` / `src/templates.yaml` names and the `aircraft_groups` step are gone. `convert-v5` produces the new files directly, the dynamic slot templates one only when the v5 mission had some.

#### Falling back to the shipped catalogue {#shipped-catalogue-fallback}

These two steps are the only ones in the pipeline with a **fallback**: their input is a catalogue, most of which nobody edits. `prepare` therefore no longer lays down a copy — it writes an empty file — and resolution goes in this order:

1. the mission folder's file, **when it holds at least one group**;
2. otherwise the shipped catalogue, under `published/src/defaults/mission-folder/src/`.

An empty file means "I add nothing to the shipped catalogue", not "inject nothing".
An **absent** file is recreated empty by the build, with a warning: the shipped catalogue applies then too.
A mission built before 6.45.0 may hold a whole copy, which no longer follows the tools' updates: empty it if you changed nothing in it.
Two consequences worth knowing:

- `spawnable_aircrafts: false` / `dynamic_slot_templates: false` remains the only way to disable the step, and the fallback does not resurrect it;
- an explicit `file:` is taken at its word: when the named path does not exist the step is **skipped** rather than falling back to the shipped catalogue — a typo must not inject a catalogue nobody asked for.

When the fallback applies, the build report says so. To pull entries from the shipped catalogue selectively into a file that already has some, see [`pull-aircraft-groups`](CLI_REFERENCE.en.md#pull-aircraft-groups).

### Injection modes

| Mode | Behaviour |
|------|-----------|
| `add` *(default)* | Appends the file's groups; a group whose name already exists in the mission is left as it is (counted as skipped) |
| `replace` | Groups with the same name in the mission are updated; others are preserved |

### Schema

```yaml
airplanes:
  coalitions:
    <coalition>:                        # blue | red
      <Country Name>:                   # DCS country name (e.g. "France", "USA")
        <Group Name>:
          name: "Group Name"            # REQUIRED — must match the key
          type: "M-2000C"               # REQUIRED — primary DCS aircraft type
          units:                        # REQUIRED — at least one unit
            - type: "M-2000C"
              name: "Pilot-1"
            - type: "M-2000C"
              name: "Pilot-2"

helicopters:
  coalitions:
    <coalition>:
      <Country Name>:
        <Group Name>:
          name: "Group Name"
          type: "UH-1H"
          units:
            - type: "UH-1H"
              name: "Helo-1"
```

### Minimal example

```yaml
airplanes:
  coalitions:
    blue:
      France:
        Mirage-Flight:
          name: "Mirage-Flight"
          type: "M-2000C"
          units:
            - type: "M-2000C"
              name: "Mirage-1"
            - type: "M-2000C"
              name: "Mirage-2"
```

---

## Step 4 — Dynamic-Slot Warehouses (`warehouses.yaml`) {#pipeline-step-4-warehouses}

Configures DCS **Dynamic Slots** per coalition. It runs **after** aircraft
injection (so the `dynSpawnTemplate` groups already exist) and edits the
mission's `warehouses`: it enables `dynamicSpawn` on the selected airbases, sets
fuel / munitions and aircraft stock, and links each offered aircraft type to its
template group via `linkDynTempl`.

### Default file location

`src/warehouses.yaml`.
When it is missing, the build copies the shipped file there; disable the step with `pipeline: { warehouses: false }`.

### Schema

```yaml
<coalition>:                 # blue | red | neutral. An undeclared coalition is left untouched.
  defaults:                  # applied to every selected airport
    fuel: unlimited          # optional -> unlimitedFuel
    weapons: unlimited       # optional -> unlimitedMunitions
    hot_start: false         # optional -> allowHotStart = false (default: true, engines-running starts allowed)
    aircrafts:               # aircraft types offered as dynamic slots
      <DCS type>: { amount: unlimited | <int>, template: "<group name>" }
  airports:                  # optional. Absent -> ALL airports of this coalition get `defaults`.
    <name or id>: { }                       # defaults only
    <name or id>: { aircrafts: { ... } }    # defaults + per-airport override
  exclude_airports:          # optional. These airports NEVER get a slot, listed or not.
    - <name or id>
```

- `exclude_airports` is what the MCP action `set_airbase_coalition(…, dynamic_spawn: false)` writes:
  without it, a `dynamicSpawn = false` in the mission's `warehouses` was **turned back on at build**
  for every base of a declared coalition with no `airports:` list (measured on GermanyCW-v6: 61
  airports opened instead of 12). A base both listed and excluded stays closed, with a warning.

- `extract` writes it too (#1122): on a mission that came out of the build, a base the build opened and the mission maker closed in the editor is listed under `exclude_airports`, and an excluded base reopened by hand leaves the list.
  An undeclared coalition and a mission never built are not read: there `dynamicSpawn = false` is the editor's default, not a choice.
  Nothing is read either when `pipeline: { warehouses: false }` turns the step off everywhere: the build then opened no base.

- `template` references a template group by **name**; omit it to auto-match a
  template group of the same **aircraft type** (same coalition).
- Airports may be named only on installed theatres present in the committed
  airdrome table (`veaf-build update-dcs-data --airdromes`); otherwise use the
  numeric id (visible in the mission's `warehouses` as `airports[<id>]`).

### Minimal example

```yaml
blue:
  defaults:
    fuel: unlimited
    aircrafts:
      UH-1H: { amount: unlimited, template: "DST - UH-1H" }
  airports:
    Senaki-Kolkhi: {}
```

### Where does a base's list of offered aircraft come from? {#dynslot-offered-aircraft}

This is the most frequent question about dynamic slots, and the answer is **written nowhere in
`warehouses.yaml`**: the list is computed at build time.

A base offers the aircraft that have, **in the mission**, a dynamic-slot template group
(`dynSpawnTemplate`) of **its own coalition**. In practice:

1. you place one group per aircraft type in the Mission Editor, ticked as a dynamic-slot template
   (or you let step 3, `dynamic-slot-templates.yaml`, do it for you);
2. at build time, the `warehouses` step collects those template groups per coalition;
3. every selected airbase gets **all** of its coalition's ones, stocked unlimited, plus a
   `linkDynTempl` link to the matching template group.

That is why a three-line `warehouses.yaml` is enough to open the whole map: the list does not come
from the file, it comes from the template groups present in the mission. To add an aircraft, add its
template group; to remove one, remove the template group.

An explicit `aircrafts:` list (in `defaults:` or in an airport override) **replaces** that automatic
choice: only the types you list are stocked.

### DCS only offers what the airfield can park {#dynslot-parking-limit}

Even with the right stock and a linked template group, **DCS only offers an aircraft when a parking
spot able to take it exists**. This is a terrain limit, not a tool limit: a field with nothing but
helicopter pads will never offer a plane, whatever the stock says.

Measured on the Open Training Syria mission (2026-08-31), all of them blue bases with
`dynamicSpawn` on and the templates linked:

| Airfield | Parking spots | Offered |
|---|---|---|
| Akrotiri | 41 plane spots + 4 helipads | planes **and** helicopters (in game) |
| Lakatamia | 8 helipads only | helicopters only (in game) |
| Naqoura | 9 helipads only (no runway) | helicopters only (in game) |
| Taftanaz | 48 helipads only | helicopters only (from the parking data) |

**What the tool does.** It asks the terrain before filling: an airbase is stocked only with the
categories it can park, and stock that has become unplayable (written by an earlier build) is
removed. This applies to an explicit `aircrafts:` list too — DCS would ignore what it cannot park
anyway. The filtering is **silent**: no build warning.

**Reach.** Parking data ships for every map but **Iraq and Nevada**.
On those two theatres — and on an airfield absent from the data — nothing is filtered and the behaviour is unchanged.

**How to check it in game.** Start the mission, pick the side, open the slot picker on the airfield
in question: the list shown is what DCS can actually spawn. If a plane is missing on a field that
only has helipads, that is the expected behaviour; the fix is to pick another airfield, not to edit
the stock.

---

## Step 5 — Spawn Data (`spawn-groups.yaml`) {#pipeline-step-5-spawn-data}

The `_spawn unit <alias>` and `_spawn group <alias>` marker commands rely on two Lua tables (`veafUnits.UnitsDatabase` and `veafUnits.GroupsDatabase`). Since v6 these are no longer hard-coded in `veafUnits.lua`: they come from YAML, are rendered to Lua, and **injected into the `.miz` at mission build** (DCS cannot parse YAML at runtime). See [ADR 0005](https://github.com/VEAF/VEAF-Mission-Creation-Tools/blob/develop/docs/adr/0005-spawn-data-externalization.md).

### Always on

Unlike the other steps, `spawn_data` **always** runs (even with no mission file) because the framework spawn database must be embedded for `_spawn` to work. To disable it entirely:

```yaml
pipeline:
  spawn_data: false
```

### Extending the database (`src/spawn-groups.yaml`)

An optional `src/spawn-groups.yaml` lets a mission add or override units/groups. It is **merged over** the framework data:

- a brand-new alias is **appended**;
- an alias already present in the framework **replaces** that entry (override).

### Schema

```yaml
units:                              # -> _spawn unit <alias>
  - aliases: [myaaa]                # one or more case-insensitive aliases
    unitType: ZSU-23-4 Shilka       # a DCS unit type id

groups:                             # -> _spawn group <alias>
  - aliases: [mysam]
    disposition: {h: 3, w: 3}       # placement grid in cells (10m x 10m)
    units:
      - {type: ZSU-23-4 Shilka, cell: 1}
      - {type: Ural-375, random: true}                       # randomized within its cell
      - {type: Soldier M4, number: {min: 2, max: 4}, random: true}
    description: My custom SAM site
    groupName: MySAM
```

Group-unit fields: `type` (required), `cell` (preferred cell), `number` (count, or `{min, max}` random), `hdg` (heading), `size` (fixed cell size in m), `random` (randomize within the cell), `fitToUnit` (cell shrunk to the unit's exact footprint).

The framework database lives in `veaf_libs/data/veaf-units.yaml` (bundled with the tool).

---

## Step 6 — Weather & Time Versions (`versions.yaml`) {#pipeline-step-6-versions}

Creates multiple `.miz` variants from a single base mission, each with a different time and/or weather configuration.

### Default file location

```
<mission-folder>/src/versions.yaml
```

### Schema

```yaml
# ── Geographic position for solar calculations (optional) ─────────────────
# Absent: one point per theatre, on the mission's map (near Batumi on the Caucasus…).
position:
  latitude: 33.5                        # Decimal degrees, -90 to 90
  longitude: 35.5                       # Decimal degrees, -180 to 180
  timezone: "Asia/Damascus"             # IANA zone, fallback for an unknown theatre (else: the theatre's DCS clock)

# ── Date used for sunrise and sunset (default: today) ─────────────────────
base_date: "2024-03-15"                 # ISO 8601 (YYYY-MM-DD); not the mission's date

# ── Mission variants ───────────────────────────────────────────────────────
versions:
  - name: dawn                          # REQUIRED — variant name (output filename suffix)
    time: "sunrise+30*60"               # Time expression (see below)
    date: "today"                       # Date expression (see below, optional)
    metar: "METAR OSDI 151420Z 27015G25KT 9999 SKC 15/10 Q1018"  # optional

  - name: noon
    time: "12:00"
    weather:                            # manual weather (alternative to metar)
      temperature: 25.0                 # °C, range -50..50
      wind_speed: 8.0                   # m/s, wanted 10 m above the reference airfield
      wind_direction: 270.0             # degrees (0=North)
      visibility: 9999                  # metres
      cloud_type: "clear"               # clear | few | scattered | broken | overcast
      cloud_height: 2000                # cloud base in metres
      fog_enabled: false                # enable fog effect
```

### `versions[]` fields

| Field | Type | Required | Description |
|-------|------|----------|-------------|
| `name` | string | Yes | Variant name. Inside `mission build`, the output is `missions/<BaseName>_<name>.miz` (e.g. `dawn` → `My-Mission_dawn.miz`); the bare `<name>.miz` form only exists with standalone `inject-weather` |
| `time` | string | No | Time expression — see below |
| `date` | string | No | Date expression — see below |
| `metar` | string | No | Full METAR string — parsed for the weather data, and showable in the briefing through [`${METAR}`](#briefing-variables) |
| `airport_icao` | string | No | ICAO code whose live weather is fetched (used without `metar`) |
| `weather` | object | No | Manual weather override (used without `metar` or `airport_icao`) |
| `clearsky` | boolean | No | Caps the weather to visual-flight conditions: clouds at most FEW, a simulated surface wind under 15 kt at the reference airfield, no gusts, visibility 10 km or more, no rain, no fog. Keeps an `airport_icao`'s real weather flyable without instruments; the briefing's [`${METAR}`](#briefing-variables) describes the capped sky. Default `false` |

### Showing the weather in the briefing: `${METAR}` {#briefing-variables}

Write `${METAR}` in the mission briefing (in the DCS editor: Situation, or one of the per-coalition
tasks) and the build replaces it with **this variant's** weather. Seven weather variants therefore give
seven different briefings, with nothing retyped.

```
Situation: reconnaissance flight over the north of the theatre.

Weather at departure: ${METAR}
```

This was the point of [#40](https://github.com/VEAF/VEAF-Mission-Creation-Tools/issues/40): a mission is
rebuilt from its sources on every build, so anything typed into the briefing by hand is overwritten next
time. Substituting during the build is what fixes that.

What `${METAR}` resolves to, per variant:

| The variant declares | `${METAR}` shows |
|---|---|
| `metar: "..."` | the string exactly as you wrote it |
| `airport_icao: LFRS` | the live METAR fetched for that station |
| `metar:` or `airport_icao:`, with `clearsky: true` | a METAR **recomposed from the capped weather** the mission flies, built the same way as for `weather:` below but keeping the report's station, its temperature and its QNH — `METAR LTAG 150203Z 35006KT 9999 FEW090 19/// Q1015`. Always recomposed, even when the caps change nothing: a `TEMPO TSRA` left in the published text would announce a storm the sky never has |
| only `weather:` | a METAR **composed from it**: wind, visibility, rain and fog, cover and base (the one DCS flies, which moves the base into its cloud preset's range), temperature (no dew point: written `///`), the mission's QNH, stamped with the variant's date and time in UTC and no station — `METAR 150900Z 27010KT 9999 SKC Q1013`. With `clearsky: true`, the values are the capped ones |
| no weather at all | **nothing** — there is no METAR to show, so the text `${METAR}` stays as written and a warning says so in the log |

!!! warning "A published METAR keeps its own time"
    A `metar:` written in the file or one fetched for an `airport_icao` is shown as published, time
    group included: a report fetched at 18:20Z on the 2nd reads `021820Z` in a variant that starts at
    dawn on another date. Only a composed or recomposed METAR (`weather:`, or `clearsky: true`) is stamped
    with the variant's date and time.

!!! note "An unknown `${...}` is never blanked"
    `${METRA}` stays written as `${METRA}` in the briefing. Deliberately: a briefing is read by players,
    and a hole where the text should be reads as the build having eaten your prose, while a visibly
    misspelt name tells you what to fix.

!!! tip "No network call if you do not use it"
    The ICAO METAR fetch only happens when the briefing actually contains `${METAR}`.

---

### Time expressions

| Format | Example | Meaning |
|--------|---------|---------|
| `HH:MM` | `14:30` | Absolute time (14:30 local) |
| `sunrise` | `sunrise` | Sunrise time (at `position:`, else at the theatre's point) |
| `sunset` | `sunset` | Sunset time (at `position:`, else at the theatre's point) |
| Expression | `sunrise+30*60` | Arithmetic — seconds offset |
| Seconds | `54000` | Raw seconds since midnight |

### Date expressions

| Format | Example | Meaning |
|--------|---------|---------|
| ISO 8601 | `2024-03-15` | Specific date |
| Keyword | `today`, `tomorrow`, `yesterday` | Relative to run date |
| Relative | `+1`, `-7` | Days from the run date (not from `base_date`) |

### `weather` object fields

| Field | Type | Default | Description |
|-------|------|---------|-------------|
| `temperature` | number | — | Air temperature in °C |
| `wind_speed` | number | — | Wind **wanted 10 m above the reference airfield**, in m/s — not the editor's setting, which DCS multiplies by up to 2.1: the build writes the setting that gives it ([the wind](mission-maker/concepts/weather-variants.en.md#wind)) |
| `wind_direction` | number | — | Direction the wind **comes from**, in degrees (0 = North), as in a METAR |
| `visibility` | number | — | Visibility in metres; 9,000 m or more is written as DCS's maximum, 80 km — a METAR's `9999`, "10 km or more" |
| `cloud_type` | string | — | `clear` \| `few` \| `scattered` \| `broken` \| `overcast` |
| `cloud_height` | number | — | Cloud base altitude in metres |
| `fog_enabled` | boolean | `false` | Enable fog effect |
| `precipitation` | boolean | `false` | Rain: picks one of DCS's rainy cloud presets (`RainyPreset…`) |
| `reference_airfield` | string | — | Airfield the wind is wanted at (DCS name); the METAR's station on the map wins, the first player group's departure is the default, sea level the last resort |
| `wind_gust` | number | — | Gust in m/s, made into DCS turbulence (gap over the mean / 0.62, capped at 3 m/s) |
| `turbulence` | number | — | Turbulence in m/s, as the editor shows it; wins over `wind_gust` |
| `wind_veer` | number | `20` | Turn of the wind to the right from the surface to 2,000 m, 0 to 30° |
| `wind_speed_2000` / `wind_direction_2000` | number | — | 2,000 m wind set by hand (m/s, where it comes from); default: 2.2 times the ground setting, veered `wind_veer`; a direction alone keeps that speed and wins over `wind_veer` |
| `wind_speed_8000` / `wind_direction_8000` | number | — | 8,000 m wind set by hand; default: the 2,000 m one plus 3 m/s; a direction alone keeps that speed |

Coverage and base pick a DCS **cloud preset**, the only thing DCS renders since 2.7: the first preset
of that coverage whose altitude range holds the base, otherwise the base is moved into the nearest
one's range (ranges read from DCS's `Config/Effects/clouds.lua`). A METAR also brings the pressure
(`Q1018`, `A2992`), rain (`RA`, `DZ`, `TS`...) and fog (`FG`).

### Minimal example

```yaml
position:
  latitude: 42.3
  longitude: 43.4
  timezone: "Asia/Tbilisi"

base_date: "2024-06-01"

versions:
  - name: dawn
    time: "sunrise+20*60"
    metar: "METAR UGTB 010500Z 27010KT 9999 FEW030 18/10 Q1016"

  - name: afternoon
    time: "15:00"
    weather:
      temperature: 28.0
      wind_speed: 5.0
      wind_direction: 180.0
      cloud_type: "few"
      cloud_height: 2500
```

---

---

## See Also

- [mission.yaml Reference](MISSION_YAML_REFERENCE.en.md) — top-level mission configuration
- [Mission Maker Guide](mission-maker/GUIDE.en.md) — complete workflow
