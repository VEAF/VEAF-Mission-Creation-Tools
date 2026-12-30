# Testing Guide

Documentation for the VEAF Lua unit test suite and CI/CD pipeline.

## Table of Contents

- [Overview](#overview)
- [Running Tests](#running-tests)
- [Coverage](#coverage)
- [Infrastructure](#infrastructure)
- [Test Suite](#test-suite)
- [Writing Tests](#writing-tests)
- [CI/CD Pipeline](#cicd-pipeline)

---

## Overview

The project covers the runtime modules with one Lua test suite per module — the "Test Suite" section lists them all, and ends with what is deliberately left uncovered. Tests run with plain **Lua 5.1** using the [luaunit](https://github.com/bluebird75/luaunit) framework. No DCS installation is required — the DCS API is stubbed out by `dcs_mocks.lua`.

---

## Running Tests

### All Tests

```shell
poetry run test-lua
```

Exit code `0` if all suites pass, `1` if any fail.

### Filtered Run

```shell
poetry run test-lua --filter spawn
poetry run test-lua --filter combat
```

### Single File

```shell
lua test/lua/test_veafSpawn.lua
```

### Requirements

- `poetry install` must have been run once
- Lua 5.1 on PATH (`lua5.1`, `lua51` or `lua`, or `C:\Program Files (x86)\Lua\5.1\lua.exe` on Windows)
- or, failing that, DCS installed: on Windows, `test-lua` reads its install folder in the registry (`HKCU\Software\Eagle Dynamics\DCS World`, then `DCS World OpenBeta`) and uses the Lua 5.1.5 it ships, `bin\luae.exe`.
  Coverage (`--coverage`) also needs luacov to be found by that interpreter (`LUA_PATH`).
- No other dependencies (luaunit is bundled in `test/lua/luaunit.lua`)

Version **5.1** is verified: every candidate is queried with `lua -v`, and a 5.2+ interpreter is
refused rather than used. That is deliberate — Lua 5.2 removed `unpack` and made
`string.format('%d', ...)` reject a fractional number, so a run under 5.4 produces dozens of
failures that look like regressions and are not.

On Windows, no Scoop package ships Lua 5.1 (checked 2026-09-21): `scoop install lua` installs 5.5, which `test-lua` refuses.
With DCS installed there is nothing to install (see above).
Otherwise, take a [LuaBinaries](https://luabinaries.sourceforge.net/) binary extracted to `C:\Program Files (x86)\Lua\5.1\`, or the LuaForWindows installer.

---

## Coverage {#coverage}

Generate a per-file line coverage report using [luacov](https://github.com/lunarmodules/luacov):

```shell
poetry run test-lua --coverage
# or short form:
poetry run test-lua -c
```

After the test run a rich table is printed showing hits, missed lines, and coverage percentage per module. The report file is also written to `luacov.report.out` in the repository root for manual inspection.

### Requirements (coverage)

luacov must be installed via luarocks:

```shell
# Linux / DevContainer (luarocks is pre-installed)
luarocks install luacov

# Windows (may need an elevated shell)
luarocks install luacov
```

In the DevContainer, luacov is installed automatically — no extra steps needed.

### Configuration

Coverage is collected only for modules under `src/scripts/veaf/` (test helpers and luaunit are excluded). The `.luacov` file at the repository root controls this.

---

## Infrastructure

### File Layout

```
test/lua/
├── luaunit.lua         # Test framework (bundled)
├── dcs_mocks.lua       # DCS API stubs
├── veaf_loader.lua     # Module loader for src/scripts/veaf/
└── test_*.lua          # One file per module
```

### dcs_mocks.lua

Provides minimal stubs for the DCS global API so modules can be `require`d without a running DCS instance. Stubbed namespaces include:

- `env`, `timer`, `world`
- `Unit`, `Group`, `StaticObject`, `Airbase`
- `coalition`, `country`, `radio`
- `trigger` (including `trigger.smokeColor`, `trigger.action.*`)
- Math helpers (`math.isnan`, `math.inf`)

If a new module fails to load because a DCS API call is missing, add the stub to `dcs_mocks.lua`.

### veaf_loader.lua

Patches `package.path` so that `require("veaf")`, `require("veafSpawn")`, etc. resolve to `src/scripts/veaf/`. Each test file starts with:

```lua
dofile("test/lua/dcs_mocks.lua")
dofile("test/lua/veaf_loader.lua")
local luaunit = require("luaunit")
-- load the module under test:
require("veafSpawn")
```

### luaunit

Standard luaunit API applies. Notable: `assertNoError` does not exist in this version; use `pcall` instead:

```lua
local ok, err = pcall(function() veafSpawn.someFunction() end)
luaunit.assertIsTrue(ok, err)
```

---

## Test Suite

| Suite | What it covers |
|-------|----------------|
| `test_veaf.lua` | Core utilities, string/table/vector helpers, logging |
| `test_veafCacheManager.lua` | Cache get/set/invalidate |
| `test_veafScheduler.lua` | Native-timer scheduler: repetition, stop time, a failing task |
| `test_skynetIadsUtils.lua` | Vendored Skynet's own scheduler: an overdue first run is armed for the next tick, and repetition, stop time and cancellation are unchanged |
| `test_veafLive.lua` | Live feed of a mission with no campaign: lease, players, AI aircraft, ground passes in batches, website action, airfields' sides, bullseye, weapons in flight and their cap, tactical notes drawn again at load |
| `test_veafLive_websiteCommands.lua` | Website commands in a mission with no campaign, through the real interpreter: every request answered, an unreadable parameter refused |
| `test_veafMath.lua` | Unit conversions, vectors, coordinate shapes, deep copy |
| `test_veafGeo.lua` | Coordinate text output, zones, average positions, polygons |
| `test_veafGeo_ported.lua` | Geometry ported off MiST: random point in a circle, units in a circular zone, heading, zone drawing |
| `test_veafMissionDb.lua` | Mission snapshot, player roster, name registry, unit ids |
| `test_veafMissionDb_scenery.lua` | Destroyed-scenery register: recording, zone lookup, event subscription |
| `test_veafDcsSpawner.lua` | Runtime static creation: country, ids, shapes, random heading |
| `test_csar_init.lua` | CSAR initialisation, in a real mission's load order (CSAR before VEAF): one event handler whatever happens |
| `test_community_scripts_load.lua` | Every vendored community script loads without raising, against the DCS mocks alone — the gate that was missing when CTLD rc8 shipped a file that did not load (#957). TUM is excluded and says so: it auto-initializes and requires territory zones |
| `test_stts.lua` | SRS text-to-speech validates its arguments before the system command |
| `test_veafInterpreter.lua` | Mark text tokenizer |
| `test_veafTime.lua` | Time parsing, formatting, DCS time helpers |
| `test_veafSecurity.lua` | Security levels, admin management |
| `test_veafServerHook.lua` | Server hook: chat-command parsing and dispatch |
| `test_veafNamedPoints.lua` | Point registration, lookup, ATC helpers |
| `test_veafOpposition.lua` | Opposition level: counted from the players connected or airborne, hysteresis (an immediate rise, a delayed drop), the `_opposition` marker and its security level |
| `test_veafShortcuts.lua` | Shortcut registration and resolution |
| `test_veafShortcuts_bypass.lua` | What a player may type after a security-bypassing shortcut |
| `test_veafShortcuts_delayed.lua` | A shortcut keeps its `delayed` option: the command it launches does not spawn at once |
| `test_veafShortcuts_handlerLevel.lua` | A shortcut runs at the level of the command it launches, or at the one it declares |
| `test_veafWeather.lua` | Weather parsing, QNH/wind calculations |
| `test_dcsDataExport.lua` | Unit data export utilities |
| `test_veafCombatMission.lua` | Base combat mission lifecycle |
| `test_veafCombatLog.lua` | Combat log: one JSON line per shot, hit, kill and burst (rounds counted), a vanished shooter breaks nothing, without `io` nothing is written |
| `test_veafCombatMission_menu.lua` | MISSIONS radio menu: missions declared after `initialize()`, deferred rebuild |
| `test_veafAirbases.lua` | Airbase data lookup |
| `test_veafCombatZone.lua` | Zone activation, scoring, state machine |
| `test_veafCombatZone_displacement.lua` | Spawn anchor of a widely spread group: it keeps its shape |
| `test_veafDiagnostics.lua` | The `veaf.Diagnostics` switch and the combat zones' diagnostic lines |
| `test_veafUnits.lua` | Unit template lookup, category filtering |
| `test_veafAssets.lua` | Asset registration, state tracking |
| `test_veafAssist.lua` | Pilot assistance: checklists, progression, menus |
| `test_veafRemote.lua` | Remote command parsing |
| `test_veafMarkers.lua` | Marker event handling |
| `test_veafEventHandler.lua` | Event dispatch, handler registration |
| `test_veafSkynetIadsHelper.lua` | Skynet IADS integration helpers |
| `test_veafSkynetSetupWarnings.lua` | Skynet set-up warnings: off screen by default, always in `dcs.log` |
| `test_veafSkynetIadsHelper_spotter.lua` | Spotter network: detection, radio graph, propagation, hand-over to Skynet |
| `test_veafSkynetIadsMonitor.lua` | Skynet monitor state |
| `test_veafGroundAI.lua` | Ground AI behavior flags |
| `test_veafGroundAI_convoy.lua` | Convoy under fire: the watch, the split, fight or fall back, the call for help, the `_gc` orders |
| `test_veafRadio.lua` | Radio menu tree construction |
| `test_veafRadio_pilots.lua` | F10 menu in multiplayer: commands bound to pilots present, group-reserved menus, per-pilot menus |
| `test_veafRadioPresets.lua` | Sending the mission's radio channels to DCSServerBot: list, counter, retries |
| `test_veafQraManager.lua` | QRA state machine, zone management |
| `test_veafAirWaves.lua` | Wave scheduling, group assignment |
| `test_veafReactiveZone.lua` | Base shared by QRA and AirWaves: zone, mobile zone, spawn, links, deferred spawns |
| `test_veafAircraftSpawn.lua` | Aircraft spawned with a role: the `-cap` contract, reading a route, zone defense (`zone_defense`) |
| `test_veafAwacsEscort.lua` | `-awacs` (race-track, Skynet, datalink) and `-escort` (the `Escort` task, the airplane nearest the marker, the F10 "Escort me" entry) |
| `test_veafSanctuary.lua` | Sanctuary zone detection |
| `test_veafSupport.lua` | AWACS and tankers held out of reach, without shuttling |
| `test_veafMissileGuardian.lua` | Missile intercept logic |
| `test_veafCampaign.lua` | Multi-mission campaign: garrisons drawn, recorded, and their losses |
| `test_veafCampaignDirected.lua` | What the campaign aims at: directed attacks and their rule (budget, reserve, back-off after losses, worst case over 6 h), declared groups, civilian site to defend, no-go area, humanitarian convoy, save |
| `test_veafCampaignEvents.lua` | The friendly assaults (budget, reserve, back-off after losses, worst case over 6 h) and their escort task, the convoy under attack that calls for support, the JTAC drone |
| `test_veafCampaignObjectives.lua` | Objectives of a persistent mission: factory destroyed, zone captured, convoys and raids intercepted, battery destroyed, zone to spare, victory when all are met, saved state |
| `test_veafCampaignPersistent.lua` | Persistent campaign: save read back, victory, defeat, reset, sleeping zones, reinforcement, counter-attacks, CTLD 2 deliveries, self-check |
| `test_veafCampaignLive.lua` | Persistent campaign: supply helicopters, enemy air, Hunter, credits, shop, tasks, intelligence, spy team, ranking figures |
| `test_veafCampaignV15.lua` | Persistent campaign V1.5: factories and depots, resources and production, supply network, paid spawns, sappers, weapon stocks, bombers, territory |
| `test_veafCampaignSitac.lua` | Persistent campaign: the state file's `sitac` block for the web map (positions, kinds, counts, connections, convoys, sides; players, ranking, ejected pilots, tasks, AWACS and tankers), ignored by the reload |
| `test_veafCampaignRealtime.lua` | Persistent campaign: real time to DCSServerBot (lease opened, renewed and run out, the players' aircraft every second with heading and speed, ground units in batches, each once per pass), the `campaignRefresh` push after the save that holds a capture |
| `test_veafCampaignGameMaster.lua` | Persistent campaign: the game master's tasks (`_task`: kinds, nearest zone, defence with or without a time limit, free task on a group or at a point, closing, restored after a restart), the `sitac` block of the tasks and of the campaign menu, the website's actions (marker command at the role's level, purchases, assault order, refusals and answer to the bot) |
| `test_veafCampaignAircraft.lua` | Persistent campaign: the enemy AI aircraft in flight in the `sitac` block's `units` and in real time (fields, left out: on the ground, not activated, human, support), the `detected` flag from any AI radar of the players' side: AWACS, EWR, SAM, ship, fighter, helicopter, radar and datalink (dead radar, no radar, human pilot, a 10 s pass that does not stick) |
| `test_veafCampaignScope.lua` | Persistent campaign: what a controller's scope reads (FEAT-CAMPAIGN-SITAC-CONTROLLER part B): a ground unit's true heading and ground speed (moving, still, at its record, live entry), an air defence unit's `threat` (launcher, gun, radar, type measured then asleep, never measured), a players' side aircraft's fuel and weapons (none for an enemy one); a player's slot callsign, spawn time (birth, birth and player-enter together, respawn, player seen with no birth, another player) and object id (ticket 16) |
| `test_veafCampaignLosses.lua` | Persistent campaign: the `sitac` block's `losses` list (a garrison unit destroyed with and without its wreck's place, a convoy vehicle, an enemy AI aircraft shot down, the ones left out, one loss for several events, a unit brought back dropping out, the wrecks of a zone turned neutral, `at` and `by`, the `detected` rule in its five cases, a list with no holes) |
| `test_veafCampaignWeapons.lua` | Persistent campaign: the missiles, bombs and rocket salvos in flight (followed with and without a lease, sent with the players' aircraft only during one, shells left out, a pod's rockets as one salvo with its count, the cap on weapons followed, the poll that stops when nothing flies) and the `sitac` block's `impacts` (the last place seen, the target and place an `S_EVENT_HIT` gives, the cap to the latest, cleared at a new mission) |
| `test_veafCampaignSaveSlots.lua` | Persistent campaign: the save written a little at a time (snapshot in memory, batches, closing keyword, two files in turn), the reload of the newest whole file after a stop in the middle of a write, the one-go write at the end of the campaign and of the mission, the garrison units' place |
| `test_veafCampaignSceneryFile.lua` | Persistent campaign: the destroyed scenery in its own file, written only when an object falls (a burst, one write), two files in turn with the closing keyword, the state no longer carrying it once the file is whole, the reload and the migration of an older state, the one-go write at the end of the campaign and of the mission |
| `test_campaignEconomySim.lua` | Persistent campaign: the economy simulator plays the Oronte campaign with the real code and keeps the average team's pacing (first CAP, Hawk) and red's (SEAD); see [Testing the balance](mission-maker/PERSISTENT_CAMPAIGN.en.md#economy-simulator) |
| `test_veafCasMission.lua` | CAS threat package generation |
| `test_veafCasMission_menu.lua` | Fixed CAS MISSION menu: no entry added or removed during a mission, answers with no mission running |
| `test_veafTransportMission.lua` | Transport mission setup |
| `test_veafTransportMission_menu.lua` | Fixed TRANSPORT MISSION menu: no entry added or removed during a mission, answers with no mission running |
| `test_veafCarrierOperations.lua` | Carrier recovery sequence |
| `test_veafMove.lua` | Move/teleport command parsing |
| `test_veafMove_escort.lua` | Escort-task recovery after the escorted group is recreated |
| `test_veafGrass.lua` | Grass runway initialization |
| `test_veafHelicopterSpawn.lua` | Helicopter spawned from a marker: landed by the ground path, `HELICOPTER` category, the alias's loadout, `orbit` and `transport` tasks |
| `test_veafSpawn.lua` | Spawn commands, mark text analysis, laser freq conversion |
| `test_veafSpawnOwnership.lua` | What each pilot's markers spawned, and the F10 menu that removes it |
| `test_veafSpawnParser.lua` | Deterministic spawn mark-text parsing (`markTextAnalysis`) |
| `test_veafCommands.lua` | Command registry: priority ordering and dispatch |
| `test_veafI18n.lua` | Lua runtime i18n layer (`veaf.t`, `veafI18n` catalog) |

**Module not covered**:

| Module | Reason |
|--------|--------|
| `dcsUnits.lua` | Pure data file; exercised indirectly through `test_veafUnits.lua` |

---

## Writing Tests

### Minimal Template

```lua
-- test_veafMyModule.lua
package.path = package.path .. ";test/lua/?.lua;src/scripts/veaf/?.lua"
dofile("test/lua/dcs_mocks.lua")
dofile("test/lua/veaf_loader.lua")
local luaunit = require("luaunit")
require("veafMyModule")

TestVeafMyModuleConstants = {}

function TestVeafMyModuleConstants:test_Id()
  luaunit.assertEquals(veafMyModule.Id, "MYMODULE")
end

TestVeafMyModuleLogic = {}

function TestVeafMyModuleLogic:test_someFunction()
  local result = veafMyModule.someFunction("input")
  luaunit.assertEquals(result, "expected")
end

-- Entry point
os.exit(luaunit.LuaUnit.run())
```

### Conventions

- One file per module: `test_veaf<ModuleName>.lua`
- Group tests into classes: `TestVeaf<ModuleName>Constants`, `TestVeaf<ModuleName>Logic`, etc.
- Always end with `os.exit(luaunit.LuaUnit.run())`
- Use `pcall` instead of `assertNoError` (not available in this luaunit version)
- Don't test internal/private functions — only what the Lua module exports on its global table

### Adding DCS API Stubs

If your test fails with a "nil value" or "attempt to call a nil value" on a DCS function, add the stub to `dcs_mocks.lua`:

```lua
-- In dcs_mocks.lua:
trigger.action.myNewFunction = function(...) end
trigger.myNewConstant = 42
```

---

## CI/CD Pipeline

The GitHub Actions workflow (`.github/workflows/lua-ci.yml`) runs on every push to `develop` and on every pull request:

### Jobs

**`lua-unit-tests`** — Ubuntu latest
1. Checkout repository
2. Install `lua5.1` via apt
3. Run all `test/lua/test_*.lua` files
4. Fail the job if any suite exits non-zero

**`luacheck`** — Ubuntu latest
1. Checkout repository
2. Install `lua5.1` + `luacheck` via LuaRocks
3. Run static analysis on `src/scripts/veaf/` with `luacheck --config .luacheckrc` (undeclared globals; unused variables and shadowing are ignored by `.luacheckrc`)
4. Fail if any violation is found

**`stylua-check`** — Ubuntu latest
1. Checkout repository
2. Run `JohnnyMorganz/stylua-action@v5` with version `2.4.0`
3. Check `src/scripts/veaf/` **and** `test/lua/` against `.stylua.toml`
4. Fail if any file is not formatted

**`lua-coverage`** — Ubuntu latest
1. Checkout repository
2. Install `lua5.1` + `luacov` via LuaRocks, then Poetry and dependencies
3. Run `poetry run test-lua --cov-fail-under <floor>` (luacov line coverage; the floor is written in `lua-ci.yml`)
4. Fail if coverage drops below the ratchet floor (the number only ever goes up)
5. Run the concatenated static bundle under Lua 5.1 (`test/python/veaf_build/test_lua_bundle_runs.py`): DCS refuses a chunk with more than 200 top-level locals, which the module-by-module tests do not see

### Running StyLua Locally

```powershell
# Check only (no writes)
stylua --check src/scripts/veaf/ test/lua/

# Auto-format
stylua src/scripts/veaf/ test/lua/
```

### Running Luacheck Locally

```powershell
luacheck --config .luacheckrc src/scripts/veaf/
```

StyLua configuration (`.stylua.toml`):

```toml
column_width = 140
line_endings = "Unix"
indent_type = "Spaces"
indent_width = 2
quote_style = "AutoPreferDouble"
call_parentheses = "Always"
collapse_simple_statement = "Never"
space_after_function_names = "Never"

[sort_requires]
enabled = false
```
