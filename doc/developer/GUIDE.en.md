# Developer Guide — VEAF Mission Creation Tools


This guide is for developers who want to contribute to the VEAF Mission Creation Tools source code, build new releases, or extend the framework.

---

## Table of Contents

1. [Architecture Overview](#architecture-overview)
2. [Repository Layout](#repository-layout)
3. [Development Environment](#development-environment)
4. [Lua Runtime Scripts](#lua-runtime-scripts)
5. [Python Tools](#python-tools)
6. [Build and Release](#build-and-release)
7. [Developer Mode](#developer-mode)
8. [Testing](#testing)
9. [Quality Gates](#quality-gates)
10. [Contributing](#contributing)

---

## Architecture Overview

The project has two completely separate layers:

```mermaid
flowchart TD
    subgraph DT["DESIGN-TIME — Python"]
        tools["veaf-tools.exe<br/>— .miz manipulation"]
        updater["veaf-tools-updater.exe<br/>— release management"]
        build["veaf-build<br/>— build pipeline"]
    end
    DT -->|produces| zip(["published.zip"])
    zip -->|consumed by| RT
    subgraph RT["RUNTIME — Lua inside DCS World"]
        scripts["veaf-scripts.lua<br/>— all modules concatenated"]
        config["veaf-config.lua<br/>— generated module config (from mission.yaml)"]
        custom["mission-script.lua<br/>— mission-specific custom Lua code"]
    end
```

- **Runtime** (`src/scripts/veaf/`) — Lua modules loaded inside DCS missions
- **Design-time** (`src/python/veaf-tools/`) — Python CLI tools for `.miz` file manipulation

---

## Repository Layout

```
VEAF-Mission-Creation-Tools/
├── veaf_build/                   # veaf-build CLI (build & publish orchestrator)
├── build-and-release.py          # Backward-compat shim (use veaf-build instead)
├── src/
│   ├── scripts/veaf/             # Lua runtime modules
│   ├── scripts/community/        # Vendored third-party scripts (MiST, CTLD, Skynet…)
│   ├── defaults/                 # Default mission folder (mission.yaml…)
│   └── python/veaf-tools/        # Python CLI source
│       ├── veaf-tools.py         # Entry point (delegates to veaf_tools.app)
│       ├── veaf_tools/           # CLI commands (thin adapters)
│       ├── veaf_libs/            # Shared utilities (logger, progress, miz)
│       ├── mission_tools/        # Core .miz read/write
│       ├── veaf_mission_mcp/     # Mission-editing MCP server
│       └── mission_builder/, campaign_manager/, *_injector/…  # The commands' logic
├── published/                    # Compiled Lua output
├── dist/                         # PyInstaller .exe output
├── build/                        # Temporary build workspace
├── test/
│   ├── lua/                      # Lua unit tests
│   └── python/                   # Python unit tests
├── doc/                          # Documentation
├── docs/                         # Agent notes, ADRs
├── services/support-bot/         # Discord support bot
├── vendored.yaml                 # Vendored third-party pins
├── .backlog/                     # Lot backlog (PRDs + tickets)
└── .github/
    └── workflows/                # CI/CD GitHub Actions
```

---

## Development Environment {#development-environment}

Two setup paths are available. The DevContainer is recommended for new contributors and ensures an environment identical to CI.

### Option A — DevContainer (recommended)

The repository ships a `.devcontainer/` configuration that provides a pre-configured, zero-install environment with Python 3.13, Lua 5.1, StyLua 2.4.0, Poetry, and all VS Code extensions already installed.

**VS Code Dev Containers** (local Docker):

1. Install [Docker Desktop](https://www.docker.com/products/docker-desktop/) and the [Dev Containers](https://marketplace.visualstudio.com/items?itemName=ms-vscode-remote.remote-containers) extension
2. Open the repository folder in VS Code
3. Press `Ctrl+Shift+P` → *Dev Containers: Reopen in Container*
4. Wait for the container to build and `poetry install` to complete — the environment is ready

**GitHub Codespaces** (browser, no local install):

1. On the repository page, click **Code** → **Codespaces** → **New codespace**
2. The environment builds automatically — open a terminal and start working

In both cases, `poetry install --without build --all-extras` runs automatically on first open.

### Option B — Manual setup (Windows)

#### 1. Python 3.11+

Download the installer from [python.org](https://www.python.org/downloads/) (**3.13** recommended) or via winget:

```powershell
winget install --id Python.Python.3.13
```

> **Important:** during the graphical installer, check **"Add Python to PATH"**. Without it, `python` and `pip` will not be found in the terminal.

Verify:

```powershell
python --version   # Python 3.11 or higher expected
```

#### 2. Poetry

Poetry manages Python virtual environments and project dependencies. The recommended installation method is via `pipx`, which isolates Poetry in its own environment:

```powershell
python -m pip install pipx
pipx ensurepath        # adds ~/.local/bin to PATH — restart the terminal afterwards
pipx install poetry
```

Verify:

```powershell
poetry --version
```

> `poetry install` automatically creates an isolated virtualenv inside the project. All project commands are then run with the `poetry run <command>` prefix.

#### 3. Git

```powershell
winget install --id Git.Git
```

Or download from [git-scm.com](https://git-scm.com/download/win).

#### 4. Lua 5.1 (for unit tests)

Lua 5.1 is required to run tests locally.
Version **5.1** is mandatory: DCS embeds Lua 5.1, and under 5.2+ the suite fails in dozens of places that are not regressions.

**If DCS World is installed on your machine, there is nothing to install.**
DCS ships a genuine Lua 5.1.5, `<DCS install folder>\bin\luae.exe`, and `poetry run test-lua` finds it on its own through the Windows registry (key `Eagle Dynamics\DCS World` or `DCS World OpenBeta`).

Otherwise, install a Lua 5.1:

- download a binary from [LuaBinaries](https://luabinaries.sourceforge.net/) (`lua-5.1.x_Win64_bin.zip`);
- extract it to `C:\Program Files (x86)\Lua\5.1\`: `poetry run test-lua` looks for `lua.exe` there even when it is not on PATH;
- or extract it elsewhere and add the folder to the system PATH.

The [LuaForWindows](https://github.com/rjpcomputing/luaforwindows/releases) installer also installs a Lua 5.1.

> **No Lua 5.1 in Scoop** (checked 2026-09-21): `scoop install lua` installs 5.5, which `test-lua` refuses, and the `lua-for-windows` package declares a `lua.exe` its own archive does not contain.
> There is no `lua51` package.

Verify:

```powershell
poetry run test-lua   # finds the interpreter, then runs the suite
```

`poetry run test-lua` tries, in order, `lua5.1`, `lua51` and `lua` on PATH, then `C:\Program Files (x86)\Lua\5.1\lua.exe`, then the DCS `luae.exe`.
It queries each one with `lua -v` and keeps only a 5.1.
If it finds none, it refuses to run and prints what it found, with install instructions.

#### 5. StyLua 2.4.0 (Lua code quality) {#stylua-setup}

StyLua formats Lua code. **Version 2.4.0 is enforced by CI** — any other version will fail the formatting job.

Download `stylua-windows-x86_64.zip` from the [v2.4.0 release page](https://github.com/JohnnyMorganz/StyLua/releases/tag/v2.4.0), then install:

```powershell
# Create target folder
New-Item -ItemType Directory -Force "$HOME\.local\bin"

# Extract and place the executable (adjust path to where the zip was extracted)
Copy-Item "path\to\stylua.exe" "$HOME\.local\bin\stylua.exe"

# Verify
~/.local/bin/stylua.exe --version   # stylua 2.4.0 expected
```

#### 6. GitHub CLI — optional, only needed to publish releases

```powershell
winget install --id GitHub.cli
gh auth login
```

#### Clone and initialise the project

Once all prerequisites are installed:

```powershell
git clone https://github.com/VEAF/VEAF-Mission-Creation-Tools.git
cd VEAF-Mission-Creation-Tools
git checkout develop

# Install all Python dependencies
poetry install

# Verify everything works
poetry run test-lua   # Lua tests (requires Lua 5.1)
poetry run pytest     # Python tests
```

> To compile the Windows executables (`veaf-tools.exe`, etc.), add the `build` group:
> ```powershell
> poetry install --with build
> ```

### Python Dependencies

| Package | Purpose |
|---------|---------|
| `typer` | CLI framework |
| `rich` | Terminal UI (progress bars, tables) |
| `pyyaml` | Config file loading |
| `pyinstaller` | Build Windows executables (`build` group) |
| `pillow` | Briefing and campaign map images (`mission_briefing/`, `campaign_manager/`) |
| `python-pptx`, `fpdf2` | PowerPoint briefing decks and their PDF |
| `pydantic` | Configuration models |
| `avwx-engine`, `astral` | Real METARs, sunrise and sunset times (weather) |
| `mcp` | Mission-editing MCP server |

The full list is `[tool.poetry.dependencies]` in `pyproject.toml`.
`luadata` (Lua serialisation) is not a dependency: it is a vendored copy, in `src/python/veaf-tools/luadata/`.

---

## Lua Runtime Scripts {#lua-runtime-scripts}

### Module Structure

Every Lua module follows this pattern:

```lua
moduleName = {}

moduleName.Id = "MODULE_ID"
-- moduleName.LogLevel = "trace"  -- capped at info outside a --dev build (see Logging)

veaf.loggers.new(moduleName.Id, moduleName.LogLevel)

function moduleName.initialize()
  -- register with markers, radio, event handler
end
```

`initialize()` is the rule, not an obligation: a library with nothing to register (`veafSpawn`, `veafI18n`…) has none.
Modules have no `start()` function: watchdogs and scheduled tasks are started from `initialize()`, with `veaf.scheduleFunction`.

### Dependency Order

`veaf.lua` always comes first.
The other modules follow the order of the `LUA_BUNDLE_SCRIPTS` list in `veaf_build/worker.py`, and **the order matters**: a module comes after any module whose table it extends.
The foundations open the list (`veafScheduler`, `veafMath`, `veafGeo`, `veafMissionDb`…), then `veafEventHandler`, `veafMarkers`, `veafRadio`, and the rest.
A new module is added to that list; a file absent from it (and from `LUA_BUNDLE_EXCLUDED`) would be missing from the bundle, and `test_lua_bundle_manifest` rejects it.
In dynamic mode, `src/scripts/VeafDynamicLoader.lua` carries its own list.

### Logging

```lua
veaf.loggers.get(moduleName.Id):info("Message")
veaf.loggers.get(moduleName.Id):debug("Debug: %s", variable)
veaf.loggers.get(moduleName.Id):trace("Trace: %s", veaf.lp(table))
```

Log levels: `error` (1) → `warning` (2) → `info` (3) → `debug` (4) → `trace` (5). Default is `info` (3).

That default is also a **cap**: `veaf.BaseLogLevel` is 3, and a logger created with a chattier level (`moduleName.LogLevel = "trace"`) is brought back to `info`.
Only `veaf-build build --dev` lifts the cap (`veaf.Development = true` raises `BaseLogLevel` to `trace`).
To raise the level of a normal mission, go through `mission.yaml` (below).

**`info` or `debug`?** `info` is read by someone who did not go looking for it: a module loading, a
version, a mission-wide setting, something refused, something that will not work. `debug` is the
running commentary of one action ("bearing 25 used at 1.054x", "found 3 candidates", "lead vehicle
in range"), read by someone who turned the level up because they are chasing something. The test:
*would a mission maker who is not debugging want this line?* If not, it is `debug`. A command run by
a pilot is already traced at `info` by `veafRemote`; the module carrying it out does not repeat it at
that level.

For expensive arguments, use `veaf.lp()` (lazy proxy — only stringified when the level is active).

To increase verbosity for a mission at **build time** (global, baked into the `.miz`), add `global_log_level` in `mission.yaml`:

```yaml
global_log_level: debug
```

For **per-module build-time** control, use the `modules` section:

```yaml
modules:
  SPAWN:
    logLevel: debug
  RADIO:
    logLevel: trace
```

This generates `veaf.setConfig("MODULE_ID", "logLevel", "...")` calls in `veaf-config.lua`. A module's level outranks `global_log_level`.
Or use `--log-modules SPAWN,RADIO` on the CLI: every other module drops to `error`.

For **per-module runtime** control (no rebuild), add the Lua call directly in `mission-script.lua`:

```lua
veaf.loggers.get("SPAWN"):setLevel("debug", true)  -- force=true bypasses BaseLogLevel cap
```

This call has no effect on a mission that sets `global_log_level`: the global level replaces the logger's own.
In that case, use `modules: SPAWN: logLevel` at build time.

### Scheduling a function

Do not call `timer.scheduleFunction` or `mist.scheduleFunction`. Use `veaf.scheduleFunction`, which
puts the task on the native DCS timer while keeping the conveniences the code expects: repetition, a
stop time, arguments as a table, and a task that fails without taking the others down with it.

```lua
-- once, in 30 seconds
local id = veaf.scheduleFunction(myFunction, { arg1, arg2 }, timer.getTime() + 30)

-- every 10 seconds, for an hour
veaf.scheduleFunction(myFunction, {}, timer.getTime() + 10, 10, timer.getTime() + 3600)

veaf.removeFunction(id) -- cancels; answers false if the task has already run
```

The implementation lives in `veafScheduler.lua`. There is **no** polling loop: every task is one
native scheduled call, re-armed by returning its next time, so nothing runs when nothing is due.

### Maths, vectors and conversions

Do not call `mist.utils.*` or `mist.vec.*`. The functions live in `veafMath.lua`, behind `veaf.*`
façades:

```lua
veaf.metersToNM(d)  veaf.NMToMeters(d)  veaf.metersToFeet(d)  veaf.feetToMeters(d)  veaf.mpsToKnots(v)
veaf.vecAdd(a, b)   veaf.vecScalarMult(v, k)   veaf.vecMag(v)   veaf.get2DDist(p1, p2)
veaf.makeVec3(p, alt)   veaf.makeVec2(p)   veaf.getDir(v, point)   veaf.getNorthCorrection(point)
veaf.deepCopy(t)
```

Three traps, in the order they bite:

- **`makeVec3` / `makeVec2` translate between DCS's two coordinate conventions** — read
  [`docs/agents/dcs-coordinates.md`](https://github.com/VEAF/VEAF-Mission-Creation-Tools/blob/develop/docs/agents/dcs-coordinates.md)
  before using them. Getting it wrong raises no error, only a position a hundred kilometres away.
- **There is no `veaf.toRadian` or `veaf.toDegree`**: they are `math.rad` and `math.deg`, from Lua's
  standard library.
- **There is no `round` in `veafMath`**: it has been `veaf.round` in `veaf.lua` all along, and it is
  identical to MiST's.

### Rendering a position as text

`veafGeo.lua` assembles coordinate strings, behind two façades:

```lua
veaf.toStringLL(lat, lon, acc)         -- "42 21.00'N⇥ 43 34.07'E"  (decimal minutes)
veaf.toStringLL(lat, lon, acc, true)   -- "42 21' 00\"N⇥ 43 34' 04\"E"  (degrees/minutes/seconds)
veaf.toStringMGRS(coord.LLtoMGRS(lat, lon), 3)  -- "38T KM 123 679"
```

The geodesy stays DCS's own (`coord.LOtoLL`, `coord.LLtoMGRS`); this module only does the text.

`veafGeo` also carries zones and polygons:

```lua
veaf.zoneToVec3("ZONE NAME")           -- the zone's centre, or nil when there is no such zone
veaf.getAvgPos({ "unit1", "unit2" })   -- average position, nil when none of them exists
veaf.getAvgGroupPos("group name")
veaf.pointInPolygon(point, corners)    -- accepts either coordinate shape
veaf.getUnitsInPolygon({ "u1", "u2" }, corners)
```

And unit id allocation lives in `veafMissionDb.lua`: `veaf.getNextUnitId()`.

**These strings go into F10 reports and briefings**, so they are pinned by literal-string tests. The
port reproduced MiST to the character, oddities included; correcting one of them changes what pilots
read and was therefore decided on its own. Both have been: `FIX-DMS-MINUTE-CARRY` (in DMS a minute
reaching 60 now carries into the degree, as the decimal layout already did) and `FIX-ZERO-HEMISPHERE`
(a position at exactly zero renders as `N`/`E`, the hemisphere test having moved from `> 0` to
`>= 0`).

### What the mission holds

`veafMissionDb.lua` first answers three questions: what the editor placed, who the players are, which names VEAF took.
It also holds unit id allocation (`veaf.getNextUnitId`) and the destroyed-scenery register (`veaf.getDestroyedSceneryInZones`, `veaf.isSceneryDestroyed`).

**The editor snapshot** — every group and unit placed in the Mission Editor, read once from
`env.mission`. A *mission record* is not a live object: it exists for a unit that has not spawned yet
and for one already destroyed. That is precisely what `Unit.getByName` cannot do, and why the index
exists at all.

```lua
veaf.getUnitRecord(unitName)      -- x, y, alt, type, groupName, coalition, coalitionId, category…
veaf.getGroupRecord(groupName)
veaf.getGroupRecordById(groupId)
veaf.getUnitRecordById(unitId)
veaf.getGroupRecordForObject(name) -- a group name, or the name of one of its units (statics)
veaf.getAllUnitRecords()          -- to iterate
veaf.getAllGroupRecords()
veaf.getBullseye("blue")          -- straight from env.mission
```

**The player roster** — the editor's slots, **plus DCS dynamic slots**, which appear in no
`env.mission`. It is the only one of the three that refreshes, and it does so when it is read rather
than on a clock:

```lua
veaf.isHumanUnit(unitName)
veaf.getAllHumanRecords()
```

**The name registry** — what VEAF has named, so a group can respawn under a name it used before:

```lua
veaf.takeSpawnedName(name)
veaf.releaseSpawnedName(name)
veaf.isNameTaken(name)
```

The old `veaf.mist.getGroupData`, `isHumanUnit`, `getAllUnitData`, `getAllGroupData`,
`getAllHumanUnitData` and `getGroupById` façades still exist and forward here; new code calls `veaf.*`
directly. `veaf.mist.getUnitData` was removed: it had no caller.

---

## Python Tools {#python-tools}

### CLI Architecture

Each `veaf-tools.exe` command is a thin adapter, in `veaf_tools/commands/`, over a package that holds the logic: a `*_injector/` (`weather_injector`, `presets_injector`…), or `mission_builder`, `mission_extractor`, `campaign_manager`, `mission_briefing`.
A package follows the Worker / Manager / data-model pattern:

```
waypoints_injector/
├── waypoints_injector_worker.py   # Entry point: a class that inherits BaseWorker and implements work()
├── waypoints_manager.py           # Data transformation logic
└── waypoints_injector_README.py   # Help/documentation strings
```

Data models go in a `models.py`, or in a `models/` package when there are many (`weather_injector/models/`).
`BaseWorker` lives in `veaf_libs/base_worker.py`.

### Logger Pattern

```python
from veaf_libs.logger import logger, console

logger.info("Processing mission...")
logger.debug("Detailed info")
logger.warning("Watch out")
logger.error("Failed", raise_exception=True)
```

### Adding a New Tool

1. Create `src/python/veaf-tools/new_feature_injector/`
2. Implement `new_feature_injector_worker.py`: a class that inherits `BaseWorker` and implements `work()`
3. Register the command with `typer` under `veaf_tools/commands/`, then file it in a group in
   `veaf_tools/command_tree.py` — an unplaced command fails the tests, because it would vanish from
   `--help`. Nothing goes into `veaf-tools.py`: that entry point delegates to
   `veaf_tools.app.main()` and knows no commands.
4. Add the YAML config schema in the package's `models.py`

### Shared Test Helpers {#shared-test-helpers}

`test/python/testlib/` holds the helpers several test files share. The folder is on pytest's
`pythonpath`, so its modules import by name:

```python
from mission_builder_factory import make_worker
```

`make_worker(**overrides)` builds a `MissionBuilderWorker` **without running `__init__`** — that
reads `mission.yaml`, resolves the scripts path and checks the loader exists on disk, all of which a
unit test of one method wants to avoid. Every attribute `__init__` assigns is present with a neutral
value, so the test only names what it actually cares about:

```python
worker = make_worker(mission_yaml={"dcs_bridge": {"enabled": True}}, dev_mode=True)
```

No filesystem access: `mission_folder` defaults to `None`. When a folder is given,
`output_mission` derives from it (`<mission_folder>/out.miz`). An unknown key is rejected
(`TypeError`) rather than silently creating an attribute nothing reads; **method** stubs are
assigned on the returned worker, not through `make_worker`.

Adding a field to `MissionBuilderWorker.__init__` requires adding an entry to
`init_field_defaults()`. That is not something to remember:
`test/python/mission_builder/test_mission_builder_factory_contract.py` reads the `self.<field>`
assignments out of `__init__` and fails naming the missing field and the file to fix.

---

## Build and Release

### Local Build

```powershell
# Build (compiles Lua + builds .exe)
poetry run veaf-build build --version <version>
```

What it does:
1. Validates prerequisites (Git, Python, PyInstaller)
2. Concatenates Lua modules → `published/veaf-scripts.lua`
3. Builds `veaf-tools.exe` and `veaf-tools-updater.exe` via PyInstaller, then starts each once with `--help`: an executable that does not start fails the build, with its error
4. Creates `published.zip` with all artifacts + SHA256 checksum

### Publishing a Release

Run the Claude Code `/release` command (`.claude/commands/release.md`) to prepare the release interactively.
It guides you through:
- **Step 0**: the pre-release checks (demo mission acceptance run, review of the whole documentation)
- **Step 1**: Extracting changes from `[Unreleased]` in `CHANGELOG.md`
- **Step 2**: Consolidation interview (theme, breaking changes, highlights)
- **Step 3**: Writing and validating `RELEASE_NOTES.md`
- **Step 4**: Administrative closure (CHANGELOG version bump, `pyproject.toml`, ROADMAP)
- **Step 5**: Git operations (the flow below)
- **Step 6**: Checking the publication, then the Discord announcement

> Do not use `.prompts/generate-release-notes.md`: that prompt is stale, it opens the release PR to `develop` and pushes a single tag.

#### Release flow (git flow) {#release-flow}

The AI assistant handles: creating `release/x.y.z` from `develop`, committing all release files, and
opening the PR **against `master`** — never against `develop`.

> **A release PR merges with a real merge commit, NOT a squash.** Squashing rewrites the release into
> a single new commit, so `master` and `develop` stop sharing history: `develop` then shows as
> permanently "N commits ahead", the tag becomes unreachable from `master`, and later merges raise
> artificial conflicts. This happened on 6.11.0 — repaired by a back-merge.

After the PR is merged, the developer runs:

```bash
# 1. BOTH tags, on master
git checkout master
git pull origin master
git tag published-vx.y.z          # → executables, published.zip, the capture kit
git tag vx.y.z                    # → versioned docs + the "latest" alias
git push origin published-vx.y.z vx.y.z

# 2. back-merge, so develop shares master's history again
git checkout develop
git pull origin develop
git merge origin/master -m "Merge branch 'master' into develop [skip ci]"
git push origin develop
```

> **`[skip ci]` on the back-merge:** it carries exactly the code the release pull request just tested, and running it again redid a dozen workflows for nothing.
> The `dev` docs and the bot's `develop` image catch up on the next merge into `develop`.
> For the same reason the checks no longer run on a push to `master`: only the workflows that publish something (the bot's `latest` image, the chatbot worker) still do.

> **Warning:** pushing the tag is irreversible — only run after the PR is merged.

> **Both tags, or the documentation stays on the previous version.** `published-v*` publishes the
> binaries; `vx.y.z` deploys the versioned documentation and moves the `latest` alias. Pushing only
> the first ships binaries whose documentation is not published — which is what happened to 6.11.0,
> whose site stayed on 6.10.0 for want of a `v6.11.0` tag.

> **Do not skip the back-merge:** without it `develop` and `master` drift apart, and every later
> release merge gets harder.

Pushing the tag triggers the `release` CI workflow, which will:
1. Build `veaf-tools.exe`, `veaf-tools-updater.exe`, and `published.zip`
2. Create the GitHub Release using **`RELEASE_NOTES.md` as-is** from the tagged commit
3. Upload all assets and move the `published-latest` floating tag
4. Attach the SBOM (`sbom.cyclonedx.json`), best effort: a failure there leaves the release and `published-latest` as they are: the job stays green, only the step marked failed in the log shows it, and the release has no SBOM

> **Important:** `RELEASE_NOTES.md` must be committed and up-to-date on the tagged commit — the CI takes it verbatim, without editing.

### Security Model

```
veaf-build computes SHA256 of published.zip
    ↓
SHA256 stored alongside ZIP in GitHub Release
    ↓
veaf-tools-updater.exe downloads both files
    ↓
Checksum verified before extraction
    ↓
✅ Integrity guaranteed
```

---

## Testing

### Run All Tests

```shell
poetry run test-lua
```

Exit code `0` = all pass, `1` = failures.

Works on Windows, Linux, and inside the DevContainer (auto-detects `lua5.1` / `lua51` / `lua` / Windows fallback path / the DCS `luae.exe`). Every candidate is **queried with `lua -v`**: a 5.2+ interpreter is refused, with install instructions, rather than used — otherwise 5.4's incompatibilities look like regressions in the VEAF code.

### Filtered Run

```shell
poetry run test-lua --filter spawn
poetry run test-lua --filter combat
```

### Coverage

```shell
poetry run test-lua --coverage
```

Prints a per-file line coverage table. Requires `luarocks install luacov` (pre-installed in the DevContainer). See [TESTING.md](../TESTING.en.md#coverage) for details.

### Single Suite

```shell
lua test/lua/test_veafSpawn.lua
```

### Infrastructure

- **Framework:** [luaunit](https://github.com/bluebird75/luaunit) (bundled in `test/lua/luaunit.lua`)
- **DCS stubs:** `test/lua/dcs_mocks.lua` — DCS API stubs; `poetry run audit-dcs-mocks` lists the calls VEAF makes that the stubs do not cover
- **Module loader:** `test/lua/veaf_loader.lua`
- No DCS installation required

Full testing reference: [Testing Guide](../TESTING.en.md)

---

## Quality Gates

### Before Every Commit to Lua Files

```powershell
# Check formatting (same as CI)
~/.local/bin/stylua.exe --check src/scripts/veaf/ test/lua/

# Auto-fix
~/.local/bin/stylua.exe src/scripts/veaf/ test/lua/

# Static analysis
luacheck src/scripts/veaf/ --config .luacheckrc
```

StyLua version: **2.4.0** (enforced by the `StyLua Formatting` CI job).
Luacheck is enforced by the `Luacheck` CI job.

### CI Jobs

The names in the first column are the ones GitHub shows under the PR and that branch protection requires.

| Job | What it checks |
|-----|---------------|
| `Lua Unit Tests` | Every test suite passes |
| `Luacheck` | No undeclared global in `src/scripts/veaf/` (DCS and VEAF globals are listed in `.luacheckrc`); unused variables and shadowing are ignored by the configuration |
| `StyLua Formatting` | No formatting violations in `src/scripts/veaf/` and `test/lua/` |
| `Lua Coverage` | Line coverage (luacov) above the ratchet floor (`--cov-fail-under`) — blocking |
| `python-quality` | ruff lint + format (`src/python/ test/python/ veaf_build/`), mypy (`src/python/veaf-tools`), pytest |
| `exe-smoke` | The packaged executable starts (`--help`) and runs a real command — the only job that can see a packaging defect, which is invisible from a checkout |
| `veaf-logs-exe-smoke` | The same check for the `veaf-logs` executable |
| `Links, anchors, translations, nav (+ repo-wide links)` | `Docs Check` workflow: documentation links and anchors, FR/EN pairing, pages missing from the menu |
| `Gitleaks` | No committed secret |
| `quality`, `container` | `Support Bot` workflow: support bot quality and image |
| `Go vet, tests and parity` | `Go CI` workflow |

The `Release` workflow is not a PR check: it is triggered by pushing a `published-v*` tag, and builds and publishes to GitHub.

All CI jobs must be green before a PR can be merged.
Three more checks run on the pull requests that touch their files, without being required by the branch protection: `dcs-data-consistency` (workflow `DCS Data Consistency`), `Goldens match the Python reference` (`Go CI`) and `Worker unit tests` (`Chatbot Worker`).
GitHub does not block on them: a red one is still fixed before merging.
The one exception: `dcs-mock-coverage` is `continue-on-error`, informative, it does not block the merge.

On `develop` these checks are **required** by a branch protection rule: that is what makes
auto-merge possible, since it then really waits for green. A required check whose workflow never
starts stays "Expected" for ever and blocks the PR. That is why `Python Quality`, `Docs Check` and
`Support Bot` start on **every** PR: their path filter lives in a `changes` job
(`veaf_build/ci_path_gate.py`), and a job it leaves out shows as "Skipped", which a required check
accepts. To change one of these workflows' path list, edit both `on.push.paths` and the `changes`
job's `GATE_PATHS` — `test_ci_trigger_paths.py` checks they stay identical.

### Before a commit touching the documentation {#docs-check}

```bash
poetry run docs-check
```

The `Docs Check` CI job runs exactly that command, which chains **three passes**: the main pass
over `doc/` (the table below), a relative-link pass over the rest of the repository (`.backlog/`,
`docs/`, the root pages), and a documentation-coverage pass (every capability the code defines
must be named by its reference page). The main pass refuses the kinds of rot that had quietly
accumulated before it existed (see the `DOC-AUDIT-PASS` lot):

| Check | Why |
|-------|-----|
| relative `.md` link to a file that does not exist | six links were returning 404 **in production** |
| cross-page anchor the target does not expose | a section renumbering had left links behind |
| cross-page anchor derived from a heading | it breaks on the first reword and **differs between FR and EN**; declare `{#anchor}` |
| English page linking to the French version of a translated page | 239 such links had piled up across 38 pages before anyone counted |
| FR page with no `.en.md`, or absent from the `nav` | one page went untranslated for months, serving French on its English URL |

**Anchor convention**: the anchor name is **English** and identical in both languages; the visible
heading stays in the page's own language.

```markdown
## Couverture {#coverage}      <!-- FR: French heading, English anchor -->
## Coverage {#coverage}        <!-- EN: same anchor -->
```

A cross-page link then always targets `#coverage`, whatever language the reader is in.

> The version shown in the big references' headers is **not** hand-written: the repository keeps a
> readable range (`6.11.x`) and the deploy workflow replaces it with the shipped version
> (`poetry run docs-stamp-version`).

### Republishing an already-released version's documentation

Re-running the tag build is not enough: it would rebuild from the **tagged commit**, so a fix that
landed after the tag would never reach the pages. Use the `Deploy Docs` workflow's manual trigger:

| Field | Value |
|-------|-------|
| branch | the one carrying the fix (`develop`) |
| `version` | the version to republish, e.g. `6.12.0` |
| `set_latest` | ticked if that version should remain the site's `latest` |

The version you enter is also the one stamped into the pages — otherwise republishing 6.12.0 from a
6.12.1 tree would stamp 6.12.1 onto them. Leaving `version` empty simply redeploys the `dev` alias.

### Releasing a new version

Push **both** tags from `master`, once the release pull request is merged — the `Release` CI workflow does the rest automatically:

```bash
git tag published-v<version>      # → executables, published.zip, capture kit
git tag v<version>                # → versioned documentation + "latest" alias
git push origin published-v<version> v<version>
```

The full process (release branch, PR target, merge method, back-merge) is described in [Release flow](#release-flow).

---

## Developer Mode {#developer-mode}

Developer mode lets you test local changes to `veaf-scripts.lua` without publishing a release.
When enabled, `veaf-tools mission build` reads scripts from a local VEAF-Mission-Creation-Tools clone
instead of the `published/` folder shipped with veaf-tools.

### Prerequisites

1. Clone VEAF-Mission-Creation-Tools locally
2. Build the Lua bundle: `poetry run veaf-build build --skip-python` → produces `build/veaf-scripts.lua` (without `--skip-python`, the build also rebuilds the executables, which takes several minutes)

### Activation (priority order — first match wins)

| Priority | Method | Effect |
|----------|--------|--------|
| 1 | `veaf-tools mission build --dev-mode` | CLI flag — sets `dev_mode: true`, persisted to `mission.yaml` |
| 2 | `mission.yaml build.dev_mode: true` | Persisted config — applies every build |
| 3 | *(default)* | `false` — uses published scripts |

`scripts_path` resolution order (where to find the local repo):

| Priority | Source |
|----------|--------|
| 1 | `--scripts-path <path>` CLI option |
| 2 | `mission.yaml build.scripts_path` |
| 3 | `~/veafmct.yaml scripts_path` |

When passed via CLI, both `dev_mode` and `scripts_path` are persisted in `mission.yaml`.

Persisting rewrites the `build:` section **only**: everything around it — comments, other
sections, including any placed **after** it — is preserved, and line endings stay LF. Before
6.15.2 that held only for content *before* the section: the build truncated the file at its
marker, so a block written after `build:` vanished on the next build, silently.

### Effect on the build

| Mode | Scripts source |
|------|---------------|
| `dev_mode: false` (default) | `<scripts_path>/src/scripts/veaf/veaf-scripts.lua`, or `<mission folder>/published/src/scripts/veaf/veaf-scripts.lua` without a `scripts_path` (released copy) |
| `dev_mode: true` | `<scripts_path>/build/veaf-scripts.lua` (local build output) |

### Example workflow

```powershell
# 1. Edit a Lua module
code src/scripts/veaf/veafSpawn.lua

# 2. Rebuild the Lua bundle
poetry run veaf-build build --skip-python

# 3. Build a test mission using the local scripts
cd path/to/my-mission
.\veaf-tools.exe mission build --dev-mode --scripts-path "path\to\VEAF-Mission-Creation-Tools"
```

---

## Contributing

### Git Flow

- **Feature work:** create `feature/xxx` from `develop`, open PR → `develop`
- **Bug fixes:** create `fix/xxx` from `develop`, open PR → `develop`
- **No hotfix branch:** an urgent fix also starts from `develop` and ships with the next release; nothing is ever committed directly to `master`
- **Releases:** `release/X.Y.Z` (no `v`) from `develop`, PR → `master`

### Commit Convention

```
type(scope): short description

feat(spawn): add convoy patrol mode
fix(qra): guard unit:isExist() before unit:inAir()
chore(deps): update luaunit to 3.4
docs(api): document veafMove tanker helpers
```

**Types:** `feat`, `fix`, `chore`, `docs`, `test`, `refactor`, `style`

### Pull Request Checklist

- [ ] All Lua changes pass `stylua --check`
- [ ] All unit tests pass (`poetry run test-lua`)
- [ ] New functionality has tests in `test/lua/`
- [ ] Public API changes documented in `doc/LUA_API_REFERENCE.md`
- [ ] `CHANGELOG.md` updated for user-visible changes

---

## Further Reading

- [Lua API Reference](../LUA_API_REFERENCE.en.md) — full public API for the modules
- [Testing Guide](../TESTING.en.md) — test infrastructure details
- [CLI Reference](../CLI_REFERENCE.en.md) — every `veaf-tools` command and every option
- [Roadmap](../ROADMAP.en.md) — planned work
