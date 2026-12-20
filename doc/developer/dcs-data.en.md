# DCS reference data generators

Some build tools need DCS database facts that are not in a mission file — the
numeric **country id** for a country name, the valid **radio frequency ranges**
for an aircraft, the list of known **unit types**. These facts are generated
into committed artifacts so the build never needs a DCS installation.

## Sourcing strategies

There are several ways for DCS data to enter the repository, and they are not
interchangeable:

| Source | How | Needs DCS? | Examples |
|--------|-----|-----------|----------|
| **Community datamine** | clone `Quaggles/dcs-lua-datamine` at a pinned ref | no | country table, **units database**, radio specs |
| **`dcs-world-schema` reference database** | SQLite asset of a pinned release (version and SHA-256) | no | airdrome name→id table and positions |
| **In-DCS export** | capture a dump in-game (dcs-bridge `world.getAirbases()`, or `dcsDataExport.lua`), commit the dump | yes (DCS running) | airbases the reference database lacks (a missing theatre, or airfields DCS added since), weapons |
| **DCS install files** | read files from a local DCS install (`--dcs-path`) | install only (not running) | airfield ATC frequencies, cockpit controls |

The datamine path is reproducible and CI-checkable; it is the default for all the
data VEAF needs at build/runtime. The in-DCS export now only covers data neither the
datamine nor the reference database exposes (weapons, TheChannel's airbases) and is a rare manual step.

## The `update-dcs-data` command

Datamine-sourced artifacts are regenerated with:

```bash
veaf-build update-dcs-data            # every pure artifact (countries + units + airdromes)
veaf-build update-dcs-data --countries
veaf-build update-dcs-data --units    # regenerates dcsUnits.yaml AND dcsUnits.lua
veaf-build update-dcs-data --radio
veaf-build update-dcs-data --airdromes    # reference database + committed runtime dumps
```

`--radio`, `--parking`, `--airfield-freqs`, `--cockpit-controls`, `--cities` and `--payloads` are excluded
from the no-flag / `--all` run: radio has manual overlays, parking comes from in-game captures, and the others read a local DCS
install (`--dcs-path`).

The datamine is cloned at a **pinned** ref
(`veaf_build.dcs_data.datamine.DATAMINE_REF`), so generation is reproducible:
re-running on the same ref yields a byte-identical artifact, and CI can detect a
committed artifact that drifts from the generator. To pick up newer DCS data,
bump `DATAMINE_REF`, re-run the command, and commit the diff.

### Pure vs. hybrid artifacts

- **`dcs-countries.yaml`** is a **pure** artifact — 100 % generator output. Never
  edit it by hand; CI fails if it drifts from the generator.
- **`dcsUnits.yaml`** and the rendered **`dcsUnits.lua`** are **pure** artifacts
  too (see [The units database](#the-units-database)). Both are CI-guarded; edit
  the generator, not the files.
- **`dcs-radio-specs.yaml`** is **generated**, then corrected by `dcs-radio-specs-overrides.yaml`, hand-maintained beside it: bands the datamine ignores, airframes it does not know, `dcs_rejects_on_load` flags (aircraft whose mission DCS refuses to load with an out-of-range preset).
  The generator applies these corrections on every run: a correction goes in that file, never in `dcs-radio-specs.yaml`.
- **`dcs-radio-specs.md` / `.en.md`** are hand-written; the generator rewrites only their marked blocks (`<!-- BEGIN generated: … -->`), each in its own language.
- `--all` still **skips** radio, and both `--radio` and `--all` still print a warning written before the corrections existed: it wrongly says the overlays must be re-applied by hand.

`update-radio-specs` remains as a compatibility alias for `--radio`.

## The country table

`src/python/veaf-tools/veaf_libs/data/dcs-countries.yaml` maps every DCS country
to its numeric id, matched by canonical name, Mission Editor display name
(e.g. `CJTF Blue`) and short code. It is read at design time by
`veaf_libs.dcs_countries.country_id_for_name()` — notably by the aircraft
injector, which must stamp a valid `country.id` on any country it synthesizes,
otherwise the DCS Mission Editor crashes on load
(`me_mission.lua` → `fixCountriesNames` → nil-index).

## The units database

The DCS unit database is generated from the datamine in **two stages**:

```text
_G/db/Units/**          (datamine, pinned ref)
   │  veaf_build.dcs_data.units   →  parse + derive
   ▼
dcsUnits.yaml           (committed canonical source, veaf_libs/data/)
   │  veaf_build.dcs_data.units_lua  →  render
   ▼
dcsUnits.lua            (committed runtime table, src/scripts/veaf/)
   │  loaded in DCS
   ▼
veafUnits / veafSkynetIadsHelper   (runtime consumers)
```

`veaf-build update-dcs-data --units` runs both stages.

### Derived `kind`

Each unit gets a single **`kind`** — `air` / `naval` / `infantry` / `vehicle` /
`static` — derived from the DCS `attribute` flags, in priority order:

| Priority | Signal (attribute) | kind |
|---|---|---|
| 1 | `Air` | `air` |
| 2 | `Naval` or `Ships` | `naval` |
| 3 | `Infantry` | `infantry` |
| 4 | `Ground vehicles` / `Vehicles` / `GroundUnits` / `RailwayUnits` | `vehicle` |
| 5 | *(none of the above)* | `static` |

`kind` replaces the four mutually-exclusive booleans the old in-DCS export wrote
(`naval`/`air`/`infantry`/`vehicle`). `RailwayUnits`/`GroundUnits` catch rail
stock (locomotives, wagons), which the old export classified as vehicles.

### YAML and Lua schema

`dcsUnits.yaml` is the source of truth:

```yaml
units:
- type: "1L13 EWR"          # DCS type id (database key)
  name: EWR 1L13            # display name
  kind: vehicle
  category: Air Defence     # DCS display category (planes/ships/helicopters derived from the folder)
  description: EWR 1L13
  attributes: [EWR, "Air Defence vehicles", ...]
- type: .Command Center
  kind: static
  shape_name: ComCenter     # statics only: the `shape_name` the editor writes
naval_statics:              # offshore statics DCS places on water (curated list)
- offshore WindTurbine
```

`dcsUnits.lua` renders that into the lean runtime table — keyed by `type`, with a
single `kind` and an `attribute` map (Skynet keys on `SAM SR` / `EWR`):

```lua
dcsUnits.NavalStatics = { ["offshore WindTurbine"] = true, ... }
dcsUnits.DcsUnitsDatabase = {
  ["1L13 EWR"] = {
    type = "1L13 EWR", name = "EWR 1L13", kind = "vehicle",
    category = "Air Defence", description = "EWR 1L13",
    attribute = { ["EWR"] = true, ... },
  },
}
```

The runtime reads `type`, `name`, `description`, `category`, `kind` and
`attribute`; `veafUnits.processUnit` turns `kind` back into the
`naval`/`air`/`infantry`/`vehicle`/`static` flags the rest of the code expects.
The Lua file is **excluded from `stylua`** (`.styluaignore`) because its
formatting is deterministic generator output.

`shape_name` is not rendered into the Lua: it is for design time. `add_group` writes it on a
static, and `validate` reports a static that has none while its type has one. DCS resolves many
types without it, not all: a `.Command Center` or an `.Ammunition depot` placed without a
`shape_name` is refused at load ("unknown static shape_name", measured 2026-09-28) and the
object does not exist.

### Carried-over units and naval statics

Two things the datamine does not provide are handled explicitly in
`veaf_build/dcs_data/units.py`:

- **`CARRIED_UNITS`** — units present in the old export but absent from the
  datamine (currently `Container_20ft` / `Container_40ft`). Carried verbatim so
  the migration never loses a unit.
- **`NAVAL_STATICS`** — the short offshore-static list (`Oil platform`, …). The
  datamine has no reliable flag for these (`isPutToWater` is false even for the
  offshore wind turbine), so the list is curated here.

When DCS ships a unit the datamine lacks, or a new offshore static, add it to the
relevant constant.

## The airdrome table

`src/python/veaf-tools/veaf_libs/data/airdromes.yaml` maps, **per theatre**, an
airfield display name to its numeric **airdrome id** — the same id a mission's
`warehouses` uses as `airports[<id>]`. It lets build tools (the Dynamic-Slot
warehouse wiring) accept airfield *names* instead of raw ids.

The only source for the *exact* name `Airbase.getByName` / a QRA `airport_link` expects is DCS itself (`Airbase:getName()`).
Terrain files carry *beacon*/*ATC* callsigns that differ from the real name (e.g. `Abu_Ad_Duhur` instead of `Abu al-Duhur`) — hence `Beacons.lua` is dropped.

**Main source: the `dcs-world-schema` reference database** (`veaf_build.dcs_data.reference`), a SQLite database that project reads from DCS and publishes with each release.
It is downloaded at a pinned release and checked against its SHA-256: an asset re-published upstream fails the generation instead of changing a committed artifact.
Measured on 2026-10-08 against `v0.5.0`: its 798 airbases of 13 theatres carry the same names and ids as our runtime dumps, without exception.
Its position is the terrain's **reference point**, which sits on the runways' centre (median gap 0 m); `Airbase:getPoint()`, what the dumps hold, lands about 1 km away.
`airdrome-positions.yaml` has therefore carried the reference point since FEAT-DCS-REFERENCE-DATA.

**Runtime dumps now only serve what the database lacks.** They cover a theatre the database does not have (TheChannel at `v0.5.0`).
For a theatre the database knows, the database wins on every id it has, and the dump only adds the ids it lacks: the airfields a DCS update added after it was read (20 on Cold War Germany in DCS 2.9.32).
The join is on the id: an airbase DCS renamed keeps its id, so an older dump never brings the old name back.
For those added airfields the position is the dump's, `Airbase:getPoint()`, not the reference point.
Each dump is captured once in-game with the **VEAF dcs-bridge** (`world.getAirbases()`, category `AIRDROME` — everything, airfields **and** terrain helipads, all valid `Airbase` objects with a warehouse).
Both sources being pinned or committed, both files are **CI-guarded** (`dcs-data-consistency.yml`):

```bash
veaf-build update-dcs-data --airdromes
```

For a newer database, change `REFERENCE_TAG`, `REFERENCE_ASSET` and `REFERENCE_SHA256` together (GitHub publishes the SHA-256 in the asset's `digest`), re-run the command and commit the diff.

**Capturing a dump (delegable, no source or Python).** Two `veaf-tools` commands (so
in the shipped executable, usable by a non-dev) produce the rich
`airbase_dumps/<theatre>.json` dump (`{id, name, lat, lon, coalition}` per airbase):

```powershell
# 1. inject the bridge into any mission on the target theatre
.\veaf-tools.exe dcs inject-bridge myMission.miz
# 2. launch myMission.miz in DCS + start dcs-serve, then capture
.\veaf-tools.exe dcs capture-map --api-key <dcs-serve superuser token> --out-dir <folder>
```

On the dev side, `veaf-build update-dcs-data --airdromes` then merges the committed
`.json` under `veaf_build/dcs_data/airbase_dumps/` into the YAML, for the theatres and the airbases the reference database does not know.
Full procedure for helpers: [capture-airbases](capture-airbases.en.md). See the
[VEAF-dcs-bridge repo](https://github.com/VEAF/VEAF-dcs-bridge) for `dcs-serve`.

`veaf_libs.dcs_airdromes.airdrome_id_for_name(theatre, name)` reads it. Coverage: **all 14 DCS theatres** (833 airbases: 798 from the reference database, 12 from the TheChannel dump, 20 from the Cold War Germany dump and 3 from the Kola dump, captured on DCS 2.9.32). Residual caveat:
the table only covers theatres the database knows or **already dumped**; any other theatre yields no
entries — callers fall back to ids. Resolution is case-insensitive.

## Parking spots {#parking}

`parking/<theatre>.json` lists, **per theatre**, the spots an aircraft can park on. Kept separate
from the airbase dumps rather than merged into them: the 14 theatres already captured need no
redoing, and the airbase capture stays the useful half if the second one fails.

Captured in game with the **VEAF dcs-bridge**, `Airbase:getParking(false)` per airbase:

```powershell
.\veaf-tools.exe dcs capture-map --parking
```

The rich capture goes to `veaf_build/dcs_data/airbase_dumps/parking/<Theatre>.json`.
`veaf-build update-dcs-data --parking` derives from it the slimmed table the MCP reads, `veaf_libs/data/parking/<Theatre>.json`: stand number, position, altitude, terminal type, distance to the runway.

**A parked aircraft carries two distinct numbers, and confusing them puts the aircraft somewhere
else**: `parking` and `parking_id`, which are 28 and 24 on the same F-14A in this repository's own
fixtures. That pair is what turned
`add_air_group` on a ramp into a data capture (ticket 08) and then a write (ticket 09) rather than
one task: no data shipped here carried those numbers — the 14 airbase dumps hold only
`{id, name, lat, lon, coalition}`.
Measured in game on 2026-08-15: `parking` is the capture's `Term_Index`; `parking_id` is not in it (`Term_Index_0` is -1 throughout) and carries nothing, a slot placed at the right position with `parking_id` = `parking` parks in the right spot.
The MCP therefore writes `parking_id` = `parking` (`veaf_build/dcs_data/parking.py`).

The dump keeps **every** key each spot carries, flattened one level and kept as strings: the API
schema shipped here declares four fields where a mission file already proves there are more, so the
shape comes from the runtime rather than from the schema. A test pins that an unknown future field
survives the read. A theatre reporting no spots is data, not a failure.

Not guarded by CI, like the other runtime-dependent tables. The operator's procedure is in
[Capture a map's airbases](capture-airbases.en.md).

## The airfield-frequency table

`src/python/veaf-tools/veaf_libs/data/airfield-frequencies.yaml` gives, **per theatre and DCS
airdrome id** (the key of a mission's `warehouses`), the airfield's name (`Airbase:getName()`),
its **ATC frequencies** (`uhf`, `vhf`, `fm`, in MHz) and its TACAN. It feeds the
`airports-<theatre>` collections of the default `presets.yaml`, the `content airfield-channels`
command and the `describe_airfield_channels` / `set_airfield_channels` MCP actions, and
`convert-v5` when it replaces hardcoded frequencies with aliases.
In the mission, the ATIS (`veafAirbases`) reads it from `src/scripts/veaf/veafAirfieldFrequencies.lua`, rendered from it.

**Where the frequencies come from.** The Mission Editor
(`MissionEditor/modules/Mission/AirdromeData.lua`) asks DCS for the frequencies of each of the
airfield's radios (`DCS.getATCradiosData`), and DCS returns **more than the text of**
`Mods/terrains/<T>/Radio.lua`: on Persian Gulf the file gives Al Dhafra one frequency, 126.5 VHF, and
DCS returns four, 39.5 / 126.5 / 251.1 / 4.3, the ones the editor's airport panel shows; Bandar-e-Jask
has no frequency in the file and four in DCS (measured 2026-10-01 on the seven installed theatres).
Where DCS completes them is not visible in the install: reading the file is therefore wrong, only a
running DCS is authoritative. The table is built in two steps.

1. **Capture**, guided, one map after the other, through the VEAF bridge: each capture mission
   embeds `dcs-bridge.lua`, the command starts `dcs-serve` when none runs, and the capture is sent to
   DCS's GUI state through `net.dostring_in`, where the editor's terrain data lives. It needs the
   `MissionScripting.lua` change described in [the CLI reference](../CLI_REFERENCE.en.md#dcs-bridge).
   For each installed map not
   captured yet (or those named with `--theatre`), the command writes an empty mission in DCS's
   `Missions\VEAF-capture-frequencies\` folder, says what to do (open it, launch it, take the
   spectator slot), **sees on its own** the map arrive in DCS, captures, then names the next one; at
   the end it says DCS can be closed. The TACAN and the ILS (each localizer, with its glideslope) are
   read at the same time from the install's `Beacons.lua`. Each map is committed as
   `veaf_build/dcs_data/airfield_freq_dumps/<Theatre>.json`; interrupted, the command resumes where
   it stopped.
   The same capture also records the map's runways (`Airbase:getRunways()`), in `veaf_build/dcs_data/airbase_dumps/runways/<Theatre>.json`, for the SITAC's [airfield diagrams](airfield-diagrams.en.md).
   A map is therefore "already captured" only when it has both its frequencies **and** its runways.

   ```bash
   poetry run veaf-build update-dcs-data --airfield-freqs --capture --dcs-path "C:/jeux/DCS World"
   ```

2. **Generation**, offline and reproducible, from the committed captures: the table, its Lua rendering `veafAirfieldFrequencies.lua`, and the `airports-<theatre>` collections of the default `presets.yaml`, rewritten **between their two markers only**. A second run changes nothing.

   ```bash
   veaf-build update-dcs-data --airfield-freqs
   ```

   With `--dcs-path` and without `--capture`, the command first reads the TACAN and the ILS again from the install's `Beacons.lua`, without starting DCS: they are files, not data of the running game.
   A map the install does not have keeps its capture.

A theatre never captured on this machine keeps its committed capture: the machine running the
command only touches the map it has loaded. A test recomputes the table and the collections offline
from the captures, and fails if either was edited by hand.

## The theatres' cities {#cities}

`veafNamedPoints` adds the theatre's cities as hidden named points: a city name then works as
a convoy's destination, a shortcut's position or a transport mission's start, and the weather
"at the closest point" knows them. They come from `Mods/terrains/<folder>/Map/towns.lua`,
filed under the name the terrain declares in its `entry.lua` (`self_ID`) — the one
`env.mission.theatre` carries, which is not the folder name (`GermanyColdWar` → `GermanyCW`,
`Sinai` → `SinaiMap`).

Two files, on the units database's model: `veaf_build/dcs_data/cities.yaml`, the source, and
`src/scripts/veaf/veafCities.lua`, rendered from it (excluded from `stylua`; a test fails if
it drifts from the YAML).

```bash
veaf-build update-dcs-data --cities --dcs-path "C:/Program Files/Eagle Dynamics/DCS World"
veaf-build update-dcs-data --cities    # no install: only re-renders the Lua
```

No install has every map, so the command **merges**: a theatre the install has is replaced, a
theatre it lacks is kept as it stands. Run it again on each install that brings a map. As of
2026-09-29 `cities.yaml` covers Afghanistan, Caucasus, Falklands, GermanyCW, MarianaIslands,
MarianaIslandsWWII, Normandy, PersianGulf, SinaiMap, Syria and TheChannel; Falklands comes from
the old table typed into `veafNamedPoints.lua`, no reachable install having that map. Kola, Iraq and
Nevada have no list yet: a mission on those maps says so at start.

## The cockpit-control indexes {#cockpit-controls}

`src/python/veaf-tools/veaf_libs/data/cockpit-controls/<type>.yaml` describes, for one
aircraft, each of its **clickable controls**: the animation argument to read, the hint DCS
shows on mouse-over, the named positions, the value window, and whether the control has a
**readable** position. This is what the guided-checklist resolver reads to turn an
instructor's `throttle sur idle` into technical fields, without anyone opening a DCS
install.

Source: `Mods/aircraft/<Module>/Cockpit/Scripts/clickabledata.lua` (or `Cockpit/` for
Heatblur), plus `clickable_defs.lua` for the value window and `draw_args.lua` when the
module names its arguments. **Install-dependent**, so **not CI-guarded**:

```bash
veaf-build update-dcs-data --cockpit-controls --dcs-path "C:/Program Files/Eagle Dynamics/DCS World"
```

`--aircraft F-16C` restricts generation to one module. A module the install does not have
is skipped; the number of elements the parser could not read is **printed**, never
swallowed.

### What the index says, and what it does not

Three traps, all measured on real cockpits:

- **`positions` is in hint order, not value order.** The F-16C's `MAIN PWR Switch, MAIN
  PWR/BATT/OFF` runs +1 / 0 / -1 in that order, while `DIGITAL BACKUP, OFF/BACKUP` runs
  0 / 1. Inferring a value from a rank is wrong half the time, silently.
- **Naming positions in the hint is a recent ED habit, not a rule.** Across the cockpits
  indexed here: F-16C 127 controls out of 284, AH-64D 123 of 478, A-10C 8 of 470, F-14B
  **none** (Heatblur writes `Hydraulic Transfer Pump Switch`, with no positions). A
  resolver that assumes named positions only works on ED aircraft.
- **`readable: false` is not a gap in the index.** A button has no position, and a
  spring-loaded switch is back at neutral before anything can poll it; a step on one of
  those has to be pilot-confirmed.

Every module has its own dialect, and each was found by indexing a real cockpit: the
AH-64D, a two-seater, names the crew station before the hint (`mpd_button(CREW.PLT,
_("..."), ...)`) and uses single quotes; the A-10C's UFC keypad passes an empty hint;
Heatblur names its arguments (`cockpit_args.HYD_ISOLATION_Switch`) instead of writing them
out. The F-14B(U) has no cockpit of its own: its `clickabledata.lua` is two lines of
`dofile` pointing at the F-14B's, so both aircraft share one index.
