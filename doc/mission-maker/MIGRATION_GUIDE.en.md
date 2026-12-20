# Migrating a Mission to VEAF MCT v6


This guide covers two scenarios:

1. **[From VEAF MCT v5.xx](#migrating-from-veaf-mct-v5xx)** — your mission already uses VEAF MCT scripts but predates the v6 toolchain
2. **[From a vanilla DCS mission](#integrating-veaf-mct-into-a-vanilla-dcs-mission)** — your mission has no VEAF MCT scripts at all

In both cases the end result is a **VEAF MCT v6 mission folder** that you manage with `veaf-tools.exe`.

```mermaid
flowchart TD
    V5[VEAF MCT v5 mission] -->|veaf-tools convert v5| FOLDER[v6 mission folder]
    VAN[Vanilla DCS .miz] -->|veaf-tools mission extract| FOLDER
    FOLDER --> CFG[Edit mission.yaml]
    CFG --> BUILD[veaf-tools mission build]
    BUILD --> MIZ[v6 .miz ready to fly]
```

---

## Before You Start

### Terminology

| Term | Meaning |
|------|---------|
| **Mission folder** | The directory managed by `veaf-tools` — contains source files, config, and the `.miz` |
| **`.miz` file** | The DCS mission file (a ZIP archive); the output of the build step |
| **`published/`** | Where `veaf-tools-updater.exe` installs the VEAF scripts |
| **`src/`** | Your mission-specific source files (scripts, data) |

### Prerequisites

1. Install `veaf-tools-updater.exe` — download from the [latest GitHub release](https://github.com/VEAF/VEAF-Mission-Creation-Tools/releases/tag/published-latest)

   > **Windows security:** Windows may block `.exe` files downloaded from the internet. If the file doesn't run, right-click it → **Properties** → **General** tab → check **Unblock** at the bottom → **OK**.

2. Run the updater once to install `veaf-tools.exe` and all VEAF scripts:

```powershell
.\veaf-tools-updater.exe
```

3. Have your v5 mission folder on hand

> **The `.\` is required.** The default Windows terminal is PowerShell, which does not search the
> current directory — on purpose. `cmd.exe` accepts both forms, so `.\` works everywhere. See
> [PowerShell or Command Prompt?](GUIDE.en.md#powershell-vs-cmd).

> **Tip — Global User Configuration:** Before starting, create `~/veafmct.yaml` (i.e. `C:\Users\YourName\veafmct.yaml` on Windows) to set persistent defaults for all your VEAF projects on this machine — for example your language preference (`lang: fr`). See [Global User Configuration](GUIDE.en.md#global-user-configuration) for the full reference and CLI commands.

---

## Migrating from VEAF MCT v5.xx

### What Changed in v6

| Area | v5 | v6 |
|------|----|----|
| **DCS trigger** | Manual `DO SCRIPT FILE` triggers pointing at each `.lua` file | Loading triggers injected automatically by `veaf-tools mission build`; no manual trigger work |
| **Build toolchain** | No build step — scripts loaded directly from disk at mission start | `.\veaf-tools.exe mission build` assembles the `.miz` from `src/mission/` + `src/scripts/` |
| **Build script** | Complex `build.cmd` with one line per inject command | No `build.cmd` — just run `.\veaf-tools-updater.exe` then `.\veaf-tools.exe mission build`; your own steps go in a script of your own ([Your own steps after the build](#post-build-steps)) |
| **Auto-inject pipeline** | Each inject command (`inject-presets`, `inject-waypoints`, etc.) had to be added manually to `build.cmd` | `veaf-tools mission build` auto-detects and runs each step when the matching file is present in `src/` |
| **Tool updates** | NPM (`npm install`) — scripts distributed as a versioned package | `veaf-tools-updater.exe` — downloads and verifies the latest release in one command |
| **Build-time config** | No build-time config file | `mission.yaml` — controls log levels, module enable/disable, pipeline step overrides |
| **Module enable/disable** | Edit `missionConfig.lua` (or simply omit the `initialize()` call) | `mission.yaml` → `modules:` block; generates `veaf-config.lua` automatically |
| **Module configuration** | Direct assignment: `veafSpawn.SpawnKeyphrase = "_spawn"` in `missionConfig.lua` | Same direct assignment still works in `mission-script.lua`; or `veaf.setConfig("MODULE_ID", "key", value)` for config-driven overrides |
| **Module init pattern** | Bare `veafXxx.initialize()` calls | Auto-generated into `veaf-config.lua` by `veaf-tools mission build`; no manual `initialize()` calls needed |
| **Config location** | Initialization scattered in DCS trigger scripts or a separate Lua file | `mission.yaml` generates `veaf-config.lua` at build time; optional custom Lua in `mission-script.lua` |
| **Config migration** | Manual rewrite | `.\veaf-tools.exe convert v5` — one command converts `missionConfig.lua`, pipeline files (presets, waypoints, weather, aircraft groups), and generates `mission.yaml` + `mission-script.lua`. Use `migrate-config` only to migrate `missionConfig.lua` alone. |
| **Module log levels** | Set per-module by assigning `veafXxx.LogLevel` before init | `mission.yaml` → `modules: → MODULE_ID: logLevel:` or `--log-modules` CLI flag |
| **Skynet / CTLD / CSAR / QRA** | Separate `external_modules:` and `qra:` sections | All under the `modules:` block (`modules.SKYNET`, `modules.CSAR` with a `settings:` sub-block, `modules.QRA` with `silence_all` + `definitions:`). **`modules.CTLD` no longer takes a `settings:` block**: CTLD 2 is configured in a `ctld-config.yaml` next to `mission.yaml`, and a `settings:` block there is rejected by `validate` — you edit it with `ctld-tools`, a tool shipped with CTLD that you [download separately](GUIDE.en.md#getting-ctld-tools). The `external_modules:` and `qra:` sections no longer exist — see [ADR 0001](https://github.com/VEAF/VEAF-Mission-Creation-Tools/blob/develop/docs/adr/0001-modules-single-source-of-truth.md). `convert-v5` emits the new shape directly. |

### Step-by-step Migration

#### 1. Create a new mission folder and copy your v5 source files

Create a new empty folder for your v6 mission project, then copy the `src/` folder from your v5 mission into it. Starting fresh prevents old v5 artefacts from interfering and gives you a single clean copy of your source files:

```powershell
# Adapt these paths to your setup
New-Item -ItemType Directory "C:\path\to\my-new-v6-mission"
Copy-Item -Recurse "C:\path\to\your-v5-mission\src" "C:\path\to\my-new-v6-mission\"
Set-Location "C:\path\to\my-new-v6-mission"
```

> **Tip:** You can also do this in Windows Explorer — create a new folder, copy the `src/` folder from your v5 mission into it, then open a terminal there.

#### 2. Install VEAF MCT v6

Copy `veaf-tools-updater.exe` into the folder and run:

```powershell
.\veaf-tools-updater.exe
```

This creates the `published/` directory with all scripts and tools. Your existing `src/` files are not touched.

#### 3. Convert the mission folder to v6

Run the all-in-one converter:

```powershell
.\veaf-tools.exe convert v5 .
```

This single command handles everything in one pass:

- **`missionConfig.lua` migration** — comments out `doFile()` calls that load VEAF scripts (the builder injects them automatically), wraps bare `veafXxx.initialize()` calls in `if veafXxx then … end` guards.
- **Pipeline config conversion** — converts v5 config files (radio presets, waypoints, weather, aircraft groups) from Lua to v6 YAML format.
- **`mission.yaml` generation** — creates `mission.yaml` with the correct `modules:` and `pipeline:` sections.
- **`src/mission/` promotion to v6** — rewrites the exploded `.miz` (`src/mission/`) to v6: a base build migrates the legacy v5 triggers **on disk**, after backing up the original to `backup_v5/src/mission/`. On by default; all editor content (groups, routes, units) is preserved — only the legacy v5 trigger layer is purged. Use `--no-promote` to skip it.
- **Leftover v5 file triage** — obsolete v5 tooling (`*.cmd`, `*.ps1`, `package.json`, `yarn.lock`, `configuration.json`, …) is moved to `backup_v5/`; regenerable artifacts (`node_modules/`, `build/`, `cache/`) are deleted; any other unmanaged file is just **listed** in the report for you to decide. `configuration.json` is flagged because it may hold a v5 API key (unused in v6: real weather goes through `avwx-engine`, no key).
- **Conversion report** — saves `backup_v5/convert-v5-report.md` with all actions taken and any items requiring manual review.

> **The converted mission keeps its v5 behaviour.** The generated `mission.yaml` turns off what v6 adds and the v5 mission did not have.
> A `pipeline:` step with no file in the v5 mission is `false`: presets, waypoints, aircraft groups, weather.
> Dynamic slot templates and warehouses are `false`, unless the editor already granted dynamic slots.
> On a converted step, the presets' kneeboard pages and the BULLSEYE waypoint are `false`.
> REMOTE is enabled only when the v5 mission started it.
> `mission.language` is always written, and `silence_all` is kept even with no QRA in YAML.
> The report lists these lines under "Behaviour kept from v5": set one to `true` to get the v6 feature.

> **v6 no longer ships AIEN** (since 6.44.0).
> If the v5 mission used it, the report says so: the artillery no longer fires on its own, and a ground group that is hit no longer reacts.
> To keep it, put your own `AIEN.lua` in `src/scripts/` and list it under [`custom_scripts:`](concepts/custom-scripts.en.md).
> An `AIEN:` line left under `modules:` is ignored, and the build asks you to delete it.

> **Read the report's warnings before you delete `backup_v5/`.** They name, with its line or its name, what the converter recognises in the v5 mission and cannot translate: a QRA, a combat mission, a setting, a script.
> It does not recognise everything: a call or a function of `missionConfig.lua` it does not know is not converted, and the report says nothing of it.
> So compare your former `missionConfig.lua`, kept in `backup_v5/`, with the resulting `mission.yaml`.
> A community script (CTLD, CSAR, Skynet, STTS) is enabled only when the v5 mission loaded or used it; the report names the ones that stay off.
> Code that v5 never ran (`if false then … end`) is not converted, and the report gives its lines.
> A mission on The Channel, Normandy or Marianas WWII gets `mission.era: WW2`.
> On a WW2 mission, CARRIER, CTLD, CSAR and SKYNET stay off when the mission has no carrier, no helicopter and no radar; the report says so.
> `mission.name` takes the `MISSION_NAME` of `build.cmd`, because that is what named the `.miz`.
> A script that only the v5 triggers loaded and that v6 does not ship (`WeatherMark.lua`, for instance) is listed: declare it under `custom_scripts:` if the mission needs it.

If your pipeline contains `realweather` weather versions and the mission name in `build.cmd` carries an ICAO code (`…_ICAO_EGLL`), that code is used. Otherwise, or to set another one, supply the ICAO airport code via the `--icao` option to embed it in the generated config. If you omit it, the conversion still succeeds: the tool writes `airport_icao: TODO` into the generated config (`versions.yaml`) and prints a warning. Set it afterwards either by editing the `TODO` in `versions.yaml`, or by re-running `convert-v5 --icao UGGG --force`:

```powershell
.\veaf-tools.exe convert v5 . --icao UGGG
```

Old DCS `DO SCRIPT FILE` triggers are removed automatically by `veaf-tools mission build` in the next step — no manual action needed.

> **`src/mission/` promotion to v6 (on by default)**: `convert-v5` finishes by rewriting `src/mission/` to v6 (base build + extract), making the v6 switch definitive and avoiding a re-migration of the v5 triggers on every build. The original is backed up to `backup_v5/src/mission/`. If you'd rather review the generated configs and build yourself first, disable the step with `--no-promote`; you can re-run `convert-v5` later to promote.

> **If you only need to migrate `missionConfig.lua`** without converting pipeline files, use `.\veaf-tools.exe convert migrate-config src\scripts\missionConfig.lua` directly.

#### 4. Check removed v5 patterns

What each v5 construct becomes — some were renamed, others are unchanged and therefore need no migration at all:

| v5 | v6 |
|----|-----|
| `veaf.SecurityDisabled = true` | Still `veaf.SecurityDisabled` — unchanged. The old `veafSecurity.SecurityDisabled` still works, but it is deprecated and writes a warning to `dcs.log`: replace it with `veaf.SecurityDisabled`. In v6 the simplest is `security: disabled: true` in `mission.yaml` |
| `veafSpawn.SpawnKeyphrase` set at top-level | Still `veafSpawn.SpawnKeyphrase` — unchanged |
| `veafAssets.Assets` inline table | Same table format — unchanged |
| Loading individual `.lua` files via `DO SCRIPT FILE` | Automatic — do not add these triggers manually |
| `IADS` scripts loaded manually | Skynet ships with VEAF: enable `modules.SKYNET` in `mission.yaml`, without copying the script. Any other script of yours goes in `src/scripts/`, which is loaded automatically |

#### 5. Verify with a test build

```powershell
.\veaf-tools.exe mission build
```

Open the resulting `.miz` in DCS, load the mission, and confirm:
- No duplicate `DO SCRIPT FILE` triggers in the trigger editor
- The v6 VEAF MCT loading triggers are present: `VEAF scripts loading method`, `VEAF scripts loading - static`, `Mission scripts loading - static`…
- Radio menus and marker commands work as expected

#### 6. Set up version control

Create the `.gitignore` file first (see the [recommended .gitignore](#recommended-gitignore)): `published/`, `veaf-tools.exe` and `*.miz` are build artifacts, they do not go into Git.
Then:

```powershell
git init
git add src/ mission.yaml .gitignore
git commit -m "feat: migrate my-mission to VEAF MCT v6"
```

#### A mission with its own script layer {#own-script-layer}

When your v5 mission loads scripts of its own through the `scriptsToLoad` list of `veafDynamicConfig.lua`, `convert v5` also:

- writes that list into `custom_scripts:`, in the same order (`missionConfig.lua` excepted, since it is migrated);
- reads every script of `src/scripts`, not only `missionConfig.lua`: a module one of them calls into is enabled, and a module one of them **starts** (`veafXxx.initialize(…)`, or the carrier's `initializeCarrierGroups`) is enabled with `initialized_by_mission: true`, so the build does not start it a second time — CSAR and Skynet included (CTLD is only enabled: its v6 start stays with VEAF);
- tells apart, among the settings it cannot carry, those your script **computes** (read from data, a function call) rather than writes as a value.

The whole method is in [Porting a mission with its own script layer](custom-script-layer.en.md).

#### Your own steps after the build {#post-build-steps}

In v5, `build.cmd` was yours: you added your own steps to it. In v6, VEAF ships no build script any more, but nothing stops you from writing one that runs the build, then your own processing of the `.miz` it wrote — for instance injecting or changing your own triggers depending on whether you build for the server or for your tests.

Pick the variant with a [build profile](GUIDE.en.md#build-profiles) (`--profile TEST`, `--profile SERVER`): each profile writes its own `.miz`, suffixed with its name (`MyMission_20261109_TEST.miz`). A `build.ps1` in the mission folder:

```powershell
param([string]$BuildProfile = "TEST")

.\veaf-tools.exe mission build --profile $BuildProfile
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

# The .miz this build has just written
$miz = Get-ChildItem -Filter "*_$BuildProfile.miz" | Sort-Object LastWriteTime -Descending | Select-Object -First 1

# Your own steps, on that file
.\my-tool.exe $miz.FullName
```

Run it with `.\build.ps1 -BuildProfile SERVER`. If PowerShell refuses to run a script ("running scripts is disabled on this system"), run it with `powershell -ExecutionPolicy Bypass -File .\build.ps1`.

The `.miz`'s `mission` file is written in the Mission Editor's layout (`["coalition"] = `, tab indentation, `-- end of` comments): a tool that reads a mission saved by the editor reads VEAF's too. The key order is not the editor's, which changes it on every save anyway: do not rely on it.

---

## Integrating VEAF MCT into a Vanilla DCS Mission

A **vanilla** mission has no VEAF MCT scripts, no special triggers, and was built entirely with the DCS Mission Editor.

### Step-by-step Integration

#### 1. Create the mission folder

```powershell
mkdir my-mission
cd my-mission
```

#### 2. Install VEAF MCT v6

Copy `veaf-tools-updater.exe` into the folder and run:

```powershell
.\veaf-tools-updater.exe
```

#### 3. Extract the vanilla .miz, then build

Extract your vanilla `.miz` into the source folder, then run the build, which injects the VEAF scripts and rebuilds a new `.miz`:

```powershell
.\veaf-tools.exe mission extract "C:\path\to\vanilla.miz" .
.\veaf-tools.exe mission build
```

This:
1. `extract` extracts `vanilla.miz` into `src/mission/`
2. `build` creates the missing default files: `mission.yaml`, `src/scripts/mission-script.lua`…
3. `build` injects the v6 VEAF loading triggers
4. `build` writes the `.miz`: `mission.miz` in the current folder, because the `mission.yaml` created by default gives no `mission.name` (see step 7)

#### 4. Optionally: prepare the folder with defaults only

If you want to set up the folder structure without converting a mission yet, use `prepare`:

```powershell
.\veaf-tools.exe mission prepare .
```

Then copy your `.miz` as `mission.miz` and run:

> **Keep the original elsewhere.** With no `mission.name` in `mission.yaml`, the build writes its output into that same `mission.miz`, replacing your copy.

```powershell
.\veaf-tools.exe mission extract mission.miz .
.\veaf-tools.exe mission build
```

#### 5. Configure which modules to enable

Edit `mission.yaml` to enable the modules you want. A set of common modules is active by default — radio, spawn, shortcuts, CAS, transport, weather… — adjust to taste:

```yaml
mission:
  name: My Vanilla Mission

modules:
  RADIO:
    enabled: true
  SPAWN:
    enabled: true
  # CAS missions are on by default; to turn them off:
  # CASMISSION:
  #   enabled: false
  # Uncomment to enable carrier ops:
  # CARRIER:
  #   enabled: true
```

For custom Lua (advanced module calls, custom aliases, etc.), edit `src/scripts/mission-script.lua`.

See the [YAML reference](../MISSION_YAML_REFERENCE.en.md) and the individual script guides in [scripts/](scripts/README.en.md) for all options.

#### 6. Keep your existing mission content

Everything you built in the DCS Mission Editor (units, triggers, waypoints, zones) is preserved. VEAF does not remove or overwrite mission content — it only:
- Adds its loading triggers at mission start
- Adds F10 radio menu entries at runtime
- Responds to F10 map marker commands

Your custom triggers, statics, and groups are untouched.

#### 7. Test and iterate

```powershell
# Rebuild after every config change
.\veaf-tools.exe mission build
```

With a `mission.name` (`My Vanilla Mission` in the example above), each build produces a dated `.miz` file: `My Vanilla Mission_20260516.miz`.
With no `mission.name`, it rewrites `mission.miz` every time.
Open it in DCS and test.

---

## Mission Folder Reference

After migration, your folder should look like this:

```
my-mission/
├── src/
│   ├── mission/                ← extracted DCS mission data (commit this)
│   │   ├── mission             ← main mission Lua dictionary
│   │   ├── options
│   │   └── warehouses
│   ├── scripts/
│   │   ├── mission-script.lua  ← custom Lua code (commit this)
│   │   └── veafDynamicConfig.lua   ← optional dynamic script-loading config (dev)
│   ├── presets.yaml            ← radio presets config
│   ├── spawnables.yaml         ← custom spawnable groups
│   ├── waypoints.yaml          ← custom waypoints
│   └── …                       ← the other pipeline files (versions.yaml, warehouses.yaml…)
├── mission.yaml                ← module config and pipeline settings (commit this)
├── published/                  ← installed by veaf-tools-updater (do NOT commit)
│   ├── veaf-scripts.lua
│   └── ...
├── veaf-tools.exe              ← installed by veaf-tools-updater (do NOT commit)
├── veaf-tools-updater.exe      ← commit this
└── My-Mission_20260516.miz     ← build output (do NOT commit)
```

The build copies every missing pipeline file into `src/`, from `published/`.
Deleting one of these files therefore does not switch its step off: set the step to `false` under `pipeline:` in `mission.yaml`.

### Recommended .gitignore {#recommended-gitignore}

```gitignore
published/
veaf-tools.exe
*.miz
*.log
__pycache__/
```

---

## mission-script.lua Reference

`mission-script.lua` is an optional file for custom Lua code that runs after all VEAF modules are initialized. Use it for advanced configuration that cannot yet be expressed in `mission.yaml` — custom shortcuts, per-module parameter overrides, custom assets, etc.

A minimal example:

```lua
-- Optional: override a module parameter
veafSpawn.SpawnKeyphrase = "_spawn"

-- Custom alias
veafShortcuts.AddAlias(
  VeafAlias:new()
    :setName("-myalias")
    :setVeafCommand("_spawn group, name my-template")
)
```

Module enable/disable is configured in `mission.yaml` → `modules:` — not in this file. See the [YAML reference](../MISSION_YAML_REFERENCE.en.md) for the full `mission.yaml` syntax.

---

## Common Issues

### "cannot load the presets file" after a conversion

A `src/presets.yaml` already present before the conversion may be written against the **v5 schema**: same name, same file format, but a different inner layout (`presets_definition:` instead of `presets_collection:`, one extra `coalitions:` level, radios defined inline inside each preset).

`convert-v5` detects that case **by the file's structure** and rewrites it in place, keeping the original as `backup_v5/src/presets.yaml`.
The conversion report says so, with a warning for anything it could not settle on its own (a radio whose channels straddle two bands, for instance).

If you edit that file by hand, note that the loader refuses a section it does not recognise instead of ignoring it in silence, and names the offending key, what it found there and what it expected.

### The VEAF scripts load twice

An old manual `DO SCRIPT FILE` trigger coexists with the loading triggers v6 injects. `veaf-tools mission build` removes the old v5 triggers automatically (`--migrate-from-v5` option, on by default) — rebuilding is enough. Removing the trigger by hand in the DCS Mission Editor is only needed if you explicitly disabled that migration (`--no-migrate-from-v5`).

### Radio menus don't appear

Confirm `RADIO` is enabled in `mission.yaml`:

```yaml
modules:
  RADIO:
    enabled: true
```

Rebuild with `.\veaf-tools.exe mission build` after any `mission.yaml` change.

### Marker commands don't work

Confirm `SPAWN` is enabled in `mission.yaml`:

```yaml
modules:
  SPAWN:
    enabled: true
```

Then check the DCS log (`Saved Games\DCS\Logs\dcs.log`) for VEAF errors — filter on `VEAF` or `ERROR`.

### Reading the logs

All VEAF messages go to `Saved Games\DCS\Logs\dcs.log`. To find them quickly:

- **[Klogg](https://klogg.filimonov.dev/)** (recommended): open `dcs.log`, use the search bar to filter on `VEAF`. A VEAF highlight profile ships with the repository at `tools/klogg/veaf.conf` — load it via *File > Import highlights…*.
- **Notepad++**: open `dcs.log` → Search → Find (`Ctrl+F`) → search for `VEAF`.

### Build fails with "VEAF scripts file not found"

Run `.\veaf-tools-updater.exe` first — the `published/` folder is missing or outdated.

---

## See Also

- [Mission Maker Guide](GUIDE.en.md) — general mission making workflow
- [Scripts Reference](scripts/README.en.md) — all available modules
- [CLI Reference](../CLI_REFERENCE.en.md) — all 49 `veaf-tools` commands, arguments and options
