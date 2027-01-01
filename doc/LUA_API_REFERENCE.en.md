# VEAF Lua Modules - Complete API Reference

**Version:** generated for 6.11.x

**Last Updated:** July 2026

**Project:** VEAF Mission Creation Tools

---

## Table of Contents

1. [Introduction](#introduction)
2. [Module Architecture](#module-architecture)
3. [Core Infrastructure](#core-infrastructure)
   - [veaf.lua](#veaflua) - Core utilities and logger
   - [veafEventHandler.lua](#veafeventhandlerlua) - Event management
   - [veafMarkers.lua](#veafmarkerslua) - Map marker system
   - [veafCommands.lua](#veafcommandslua) - Central command dispatcher
   - [veafInterpreter.lua](#veafinterpreterlua) - Command parsing
4. [Unit & Group Management](#unit--group-management)
   - [veafSpawnParser.lua](#veafspawnparserlua) - Spawn command text parser
   - [veafSpawn.lua](#veafspawnlua) - Dynamic spawning
   - [veafUnits.lua](#veafunitslua) - Unit definitions
   - [veafAssets.lua](#veafassetslua) - Asset tracking
5. [Mission Systems](#mission-systems)
   - [veafCombatMission.lua](#veafcombatmissionlua) - Combat missions
   - [veafCasMission.lua](#veafcasmissionlua) - CAS missions
6. [Infrastructure & Services](#infrastructure--services)
   - [veafAirbases.lua](#veafairbaseslua) - Airbase data
   - [veafCarrierOperations.lua](#veafcarrieroperationslua) - Carrier ops
7. [Communication & Control](#communication--control)
   - [veafRadio.lua](#veafradiolua) - Radio menus
   - [veafRadioPresets.lua](#veafradiopresetslua) - The mission's radio channels, for DCSServerBot
8. [Support Systems](#support-systems)
   - [veafWeather.lua](#veafweatherlua) - Weather system
   - [veafTime.lua](#veaftimelua) - Time management
9. [Data & Database](#data--database)
   - [dcsUnits.lua](#dcsunitslua) - DCS unit database
   - [dcsDataExport.lua](#dcsdataexportlua) - Data export
10. [Appendix](#appendix)

---

## Introduction

The VEAF (Virtual European Air Force) Lua modules provide a comprehensive framework for creating dynamic DCS World missions. This API reference documents all public functions, classes, and constants available to mission creators.

### Key Features

- **More than 60 Lua modules** providing runtime functionality
- **Event-driven architecture** using DCS World event system
- **Modular design** allowing selective module usage
- **Extensive logging** with configurable log levels
- **Security system** for controlled access
- **Radio menu integration** via F10 menu
- **Marker-based commands** using map markers

### Module Loading Order

Modules must be loaded in dependency order, and that order matters for every module:
1. `veaf.lua` (core - must be first)
2. The modules in the order of the `LUA_BUNDLE_SCRIPTS` list in `veaf_build/worker.py`

A module always comes after the modules whose table it extends.
So `veafScheduler`, `veafMath`, `veafGeo`, `veafMissionDb`, `veafDcsSpawner`, `veafI18n`, `dcsUnits` and `veafCacheManager` load before `veafEventHandler.lua` and `veafMarkers.lua`.
The build bundles the modules in that order: there is nothing to do by hand.

### Conventions Used

**Parameter Types:**

- `string` - Text string
- `number` - Numeric value
- `boolean` - true/false
- `table` - Lua table/array
- `vec3` - 3D vector: `{x=number, y=number, z=number}`
- `function` - Callback function
- `coalition` - Coalition ID: 0=neutral, **1=red, 2=blue** (`coalition.side.RED` is 1 — see the note below)

!!! danger "`coalition.side` is RED=1, BLUE=2"

    ```lua
    coalition.side = { NEUTRAL = 0, RED = 1, BLUE = 2 }
    ```

    An inversion of these values is caught by nothing: code written from a wrong mapping
    compiles, runs, and quietly targets **the other side**.


**Return Values:**

- Functions return `nil` on failure unless otherwise specified
- Boolean returns indicate success/failure

---

## Module Architecture

### Standard Module Structure

All VEAF modules follow this pattern:

```lua
-- Module declaration
veafModuleName = veafModuleName or {}

-- Module metadata
veafModuleName.Id = "MODULE_ID"
--veafModuleName.LogLevel = "trace"  -- left commented out: nil means "info"

-- Logger creation; the logger is fetched later with veaf.loggers.get
veaf.loggers.new(veafModuleName.Id, veafModuleName.LogLevel)

-- Initialization function
function veafModuleName.initialize()
  veaf.loggers.get(veafModuleName.Id):info("Initializing module")
  -- Initialization code
end

-- Registration with the framework (config defaults, initialization order)
veaf.registerModule(veafModuleName.Id, veafModuleName.initialize, { enable = true }, 100)
```

`veaf.loggers.new` is not used to keep a reference: modules call `veaf.loggers.get(Id)` each time they log.
In a built mission, the generated `veaf-config.lua` calls the `initialize()` of each enabled module, in its own order.

### Logging Levels

All modules use standardized logging:

| Level | Value | Usage |
|-------|-------|-------|
| `error` | 1 | Critical errors only |
| `warning` | 2 | Warnings and errors |
| `info` | 3 | Normal operations (default) |
| `debug` | 4 | Detailed debugging |
| `trace` | 5 | Very verbose tracing |

**Setting Log Levels:**
```lua
veaf.loggers.setBaseLevel(veaf.Logger.LEVEL["debug"])  -- global cap: a number, never a string
veaf.loggers.get(veafModuleName.Id):setModuleLevel("debug")  -- a level for one module
```

`veaf.BaseLogLevel` (3, that is `info`, by default) caps the level of every logger.
A `veafModuleName.LogLevel = "debug"` on its own therefore stays at `info`, unless the cap is raised or `setLevel(value, true)` forces the level.
`setModuleLevel` bypasses that cap: it is what a module's `logLevel` in `mission.yaml` applies.
`veaf.ForcedLogLevel` (the `global_log_level` of `mission.yaml`) imposes a level on every logger that has no level of its own.
`setBaseLevel` expects a number: a string such as `"info"` raises a Lua comparison error.

---

## Core Infrastructure

### veaf.lua

**Module ID:** `VEAF`

**Purpose:** Root library providing core utilities, constants, and logger system

#### Constants

```lua
veaf.BuildVersion = "6.7.x+<sha>"  -- build stamp (package version + git sha) injected at build time; "dev" when unbuilt
veaf.Development = false  -- Enable development features
veaf.HideNamesFromSpawnedGroups = true  -- hides the zone and the type in spawned group names; set per mission with `mission.hide_names_from_spawned_groups`
veaf.BaseLogLevel = 3  -- Default log level (info); acts as a cap for module log levels
veaf.DEFAULT_GROUND_SPEED_KPH = 30  -- default speed of veaf.generateVehiclesRoute, in km/h
veaf.Diagnostics = false  -- when true, veaf.diag writes its DIAG| lines at info level
```

#### Localization (i18n) & pilot feedback

In-game pilot-facing messages are localized (FR/EN). The active language is `veaf.config.language` (set from `mission.language`, else the tools' resolved language at build time, whose final fallback is `en`); logs always stay in English.

##### `veaf.t(key, ...)`

Returns the localized string for `key` from `veaf.i18nCatalog` (populated by `veafI18n.lua`), with `string.format` interpolation. Fallback: requested language → French → the key itself (a missing entry never crashes).

```lua
trigger.action.outText(veaf.t("spawn.group_spawned", group.description, country), 5)
```

##### `veaf.reportToPilot(message, duration, coalition)`

Shows `message` in-game. With a `coalition` it uses `outTextForCoalition`; otherwise (or `nil`) it shows it to everyone (`outText`). Use it for command feedback addressed to the requester.

##### `veaf.nearestMatch(word, candidates, maxDistance)`

Returns the closest string in `candidates` within `maxDistance` Levenshtein edits (or `nil`). Used for the "did you mean …?" spawn-parameter hint.

##### `veaf.getRequesterCoalition(event)`

The coalition that issued a command (marker placer / interpreter unit), normalized to `coalition.side.RED`/`.BLUE`, or `nil` when unknown/all. Use it for pilot feedback — **not** for deciding the side of spawned units.

##### `veaf.getOppositeCoalition(side)`

The opposing coalition — the default side of units spawned from a marker (RED↔BLUE; neutral/all → RED). Pass an explicit `side`/`country` parameter to override.

#### JSON Functions

##### `veaf.json.stringify(obj, as_key)`

Convert Lua object to JSON string.

**Parameters:**

- `obj` (any) - Lua object to serialize
- `as_key` (boolean, optional) - Format as JSON key

**Returns:** `string` - JSON representation

**Example:**
```lua
local data = {name = "Strike", type = "mission"}
local json = veaf.json.stringify(data)
-- Result: '{"name":"Strike", "type":"mission"}' (key order is not guaranteed)
```

##### `veaf.json.parse(str, pos, end_delim)`

Parse JSON string to Lua object.

**Parameters:**

- `str` (string) - JSON string
- `pos` (number, optional) - Starting position (default: 1)
- `end_delim` (string, optional) - End delimiter

**Returns:** `any, number` - The decoded Lua value, then the position after the value read

**Example:**
```lua
local json = '{"name":"Strike","type":"mission"}'
local data = veaf.json.parse(json)  -- the second return value (position) is ignored here
-- Result: {name = "Strike", type = "mission"}
```

#### String Utilities

##### `veaf.trim(s)`

Remove leading and trailing whitespace.

**Parameters:**

- `s` (string) - String to trim

**Returns:** `string` - Trimmed string

**Example:**
```lua
local trimmed = veaf.trim("  hello  ")
-- Result: "hello"
```

##### `veaf.split(str, sep)`

Split string by separator into array.

**Parameters:**

- `str` (string) - String to split
- `sep` (string) - Separator characters: each character of `sep` splits the string (`";,"` splits on `;` and on `,`)

**Returns:** `table` - Array of substrings

**Example:**
```lua
local parts = veaf.split("red,blue,green", ",")
-- Result: {"red", "blue", "green"}
```

##### `veaf.splitWithPattern(str, pat)`

Split string using regex pattern.

**Parameters:**

- `str` (string) - String to split
- `pat` (string) - Lua pattern

**Returns:** `table` - Array of substrings

##### `veaf.breakString(str, sep)`

Break string around separator (returns 2 parts).

**Parameters:**

- `str` (string) - String to break
- `sep` (string) - Separator

**Returns:** `table` - A table `{before, after}`; with no separator, `{str, nil}`

**Example:**
```lua
local parts = veaf.breakString("key=value", "=")
-- Result: parts[1]="key", parts[2]="value"
```

##### `veaf.escapeRegex(stringToEscape)`

Escape special regex characters.

**Parameters:**

- `stringToEscape` (string) - String to escape

**Returns:** `string` - Escaped string

#### Table/Array Utilities

##### `veaf.length(T)`

Get table length (handles non-sequential keys).

**Parameters:**

- `T` (table) - Table to measure

**Returns:** `number` - Number of elements

**Example:**
```lua
local t = {a=1, b=2, c=3}
local len = veaf.length(t)
-- Result: 3
```

##### `veaf.arrayRemoveWhen(t, fnKeep)`

Remove elements from an array in place, based on a condition.

**Parameters:**

- `t` (table) - Array to filter, modified in place
- `fnKeep` (function) - Keep function: `function(t, i, j) return boolean end`, where `t[i]` is the element examined; it returns `true` to keep it

**Returns:** `boolean` - `true` when at least one element was removed

**Example:**
```lua
local numbers = {1, 2, 3, 4, 5}
veaf.arrayRemoveWhen(numbers, function(t, i) return t[i] <= 3 end)
-- Result: numbers is {1, 2, 3}
```

##### `veaf.shuffle(tbl)`

Randomly shuffle array elements in place.

**Parameters:**

- `tbl` (table) - Array to shuffle

**Returns:** `table` - Shuffled array (same reference)

##### `veaf.tableContains(table, element)`

Check if table contains element.

**Parameters:**

- `table` (table) - Table to search
- `element` (any) - Element to find

**Returns:** `boolean` - True if found

##### `veaf.randomlyChooseFrom(aTable, bias)`

Choose a random element from an array, with an optional index offset.

**Parameters:**

- `aTable` (table) - Array to choose from
- `bias` (number, optional) - Offset added to the drawn index, clamped to `[1, #aTable]` (default: 0)

**Returns:** `any` - Random element, or `nil` when the array is empty

**Example:**
```lua
local colors = {"red", "blue", "green"}
local color = veaf.randomlyChooseFrom(colors)
```

#### Vector & Coordinate Functions

##### `veaf.vecToString(vec)`

Convert 3D vector to human-readable string.

**Parameters:**

- `vec` (vec3) - Vector `{x, y, z}`

**Returns:** `string` - Formatted string

**Example:**
```lua
local pos = {x=1000, y=50, z=2000}
local str = veaf.vecToString(pos)
-- Result: " x=1000.0 y=50.0 z=2000.0"
```

##### `veaf.findPointInZone(spawnSpot, dispersion, isShip)`

Find random spawn point within zone with dispersion.

**Parameters:**

- `spawnSpot` (vec3) - Center position
- `dispersion` (number) - Radius in meters; it grows after each rejected try
- `isShip` (boolean, optional) - Find water location

**Returns:** `vec2` - Point `{x, y}` where `y` is the east-west axis (a vec3's `z`), or `nil` after 1000 tries

##### `veaf.placePointOnLand(vec3)`

Place point on land surface (adjusts Y altitude).

**Parameters:**

- `vec3` (vec3) - Position to adjust

**Returns:** `vec3` - Position on land surface

##### `veaf.findSpawnPoint(vec3, radius, safeRadius)`

Searches for an acceptable ground spawn point near a centre. Where `placePointOnLand` moves a
point **vertically**, this one **searches** for one.

The search degrades in three bounded tiers:

1. **Every criterion, clearance from scenery included** - through the `Disposition` DCS
   singleton, which returns points clear of buildings and forests.
   When no point fits, the search retries with a smaller clearance, taken from `veaf.SPAWN_CLEARANCE_STEPS`.
   This tier is skipped when `radius` is 0: a zero radius means "exactly here".
2. **Every criterion except that clearance** - validated random draws within the radius.
3. **Failure** - returns `nil`; the caller reports it and aborts the spawn.

Full signature: `veaf.findSpawnPoint(vec3, radius, safeRadius, surfaces, noRandomFallback)`.

**Parameters:**

- `vec3` (vec3) - Centre of the search
- `radius` (number) - Search radius in metres; no tier returns a point farther away
- `safeRadius` (number, optional) - Required clearance (default `veaf.DEFAULT_SPAWN_CLEARANCE`)
- `surfaces` (table, optional) - Accepted surfaces, by name (default `veaf.DEFAULT_SPAWN_TERRAIN`: `LAND`, `SHALLOW_WATER`, `ROAD`, `RUNWAY`)
- `noRandomFallback` (boolean, optional) - When `true`, skips tier 2 and returns `nil` if tier 1 finds nothing

**Returns:** `vec3` placed on land, or `nil` when no acceptable point was found

**Settings:**

- `veaf.SPAWN_SEARCH_ATTEMPTS` (default 10) - candidates examined per tier
- `veaf.DEFAULT_SPAWN_CLEARANCE` (default 100) - requested clearance, in metres
- `veaf.SPAWN_CLEARANCE_STEPS` (default `{ 50, 25, 10 }`) - fallback clearances of tier 1, in metres; only those smaller than `safeRadius` are used
- `veaf.doNotAvoidScenery` (default `false`) - when `true`, skips tier 1

> **Note:** `Disposition` is a **native but undocumented** DCS API, absent from
> `dcs-world-schema`. The call is guarded and `pcall`-wrapped: if the singleton is missing on
> this DCS version or map, the search falls through to tier 2 instead of failing.

##### `veafUnits.settleGroup(units, honourDeclaredPosition)`

Moves **the whole group**, as one rigid body, into a clearing wide enough to hold it.
`veaf.findSpawnPoint` only places the group's **centre**; `veafUnits.placeGroup` then spreads the
vehicles around that centre without looking at the scenery, so a battery standing in the open can
still have half its pieces in the trees.

Every vehicle gets **the same offset**, so the distances between them do not change: the formation is
preserved. A vehicle-by-vehicle nudge cannot work — a battery's natural spacing is 20 to 27 m, while
the closest free point DCS can propose is 52 m away.

**How it searches:** it sweeps rings of growing radius around the group, closest first, and keeps the
first offset where every vehicle stands on drivable terrain **and** passes the small scenery probe
(`Disposition.getSimpleZones` asked about one point: 5 m free within 20 m). It never asks
`Disposition` to propose a clearing: that query is not deterministic and returns nothing where a
group most needs moving (measured 2026-09-26).

**Parameters:**

- `units` - the unit list, as `veafUnits.placeGroup` filled it in
- `honourDeclaredPosition` - when `true`, the caller states that it **owns the placement** and nothing
  moves. Same contract as `VeafGroupSpawn:honouringDeclaredPosition()`, and explicit for the same
  reason: a zero radius is this codebase's **default**, not a statement. Measured 2026-09-25 on
  GermanyCW-v6, 100 of the 118 spawn commands of one launch pass `radius 0` - that is to say every
  battery this lot has to move.

**Returns:** the distance the group was moved by, `0` when it stayed put.

**Never moves:** a group holding an air unit, a naval unit or a naval static; a convoy; a caller that
set `honourDeclaredPosition`; a mission that set `veaf.doNotAvoidScenery` to `true`; and Mission
Editor content, which goes through `VeafGroupSpawn:honouringDeclaredPosition()` and never reaches
here.

**Settings:**

- `veafUnits.SETTLE_MAX_TRANSLATION` (default 300) - acceptable translation distance, in metres, and
  how far the sweep looks. Beyond it the group stays where it is.
- `veafUnits.SETTLE_SWEEP_STEP` (default 20) - spacing between two rings of the sweep, and between two
  offsets on one ring, in metres.
- `veafUnits.SETTLE_SWEEP_PROBE_BUDGET` (default 1000) - most probes spent on one group. It all runs in
  the spawn's frame, so this is the hitch a group with no way out costs on every activation (one
  probe ≈ 0.38 ms, measured 2026-09-26).

##### `veaf.getLandHeight(vec3)`

Get terrain height at coordinates.

**Parameters:**

- `vec3` (vec3) - Position

**Returns:** `number` - Terrain altitude in meters

##### `veaf.headingBetweenPoints(point1, point2)`

Calculate heading from point1 to point2.

**Parameters:**

- `point1` (vec2) - Starting point `{x, y}`; the function reads `x` and `y`, not `z`
- `point2` (vec2) - Destination point `{x, y}`

**Returns:** `number` - Heading in **radians**, from 0 to 2π

##### `veaf.getBearingAndRangeFromTo(fromPoint, toPoint)`

Calculate bearing and range between two points.

**Parameters:**

- `fromPoint` (vec3) - Starting point
- `toPoint` (vec3) - Destination point

**Returns:** `number, number, number, number` - Bearing (degrees, rounded), range (meters), range (km, rounded), range (NM, rounded)

**Example:**
```lua
local bearing, range = veaf.getBearingAndRangeFromTo(pos1, pos2)
veaf.loggers.get(veaf.Id):info("Target at %d° for %.0f meters", bearing, range)
```

##### `veaf.computeLLFromString(value)`

Parse latitude/longitude from string.

**Parameters:**

- `value` (string) - Lat/Lon string (various formats supported)

**Returns:** `number, number` - Latitude then longitude, or `nil` when the string cannot be read

**Supported Formats:**

- DMS: `N 43°15'30" E 005°45'20"`, or `N43:15:30E005:45:20`
- Degrees and decimal minutes: `N43:15.5E005:45.33`
- Decimal degrees: `N43.258333E005.755556` (the hemisphere letters are mandatory)
- MGRS: `37T GG 12345 12345`, with or without spaces

##### `veaf.computeCoordinatesOffsetFromRoute(startingPoint, destinationPoint, distanceFromStartingPoint, offset)`

Calculate position offset from a route.

**Parameters:**

- `startingPoint` (vec3) - Route start
- `destinationPoint` (vec3) - Route end
- `distanceFromStartingPoint` (number) - Distance along route (meters)
- `offset` (number) - Perpendicular offset (meters, positive = right)

**Returns:** `vec3` - Offset position

#### Unit & Group Functions

##### `veaf.addUnit(group, spawnSpot, dispersion, unitType, unitName, skill)`

Add unit to group definition.

**Parameters:**

- `group` (table) - Group definition table
- `spawnSpot` (vec3) - Spawn position
- `dispersion` (number) - Dispersion radius (meters)
- `unitType` (string) - DCS unit type name
- `unitName` (string) - Unit name
- `skill` (string) - Skill level: "Average", "Good", "High", "Excellent", "Random"

**Returns:** None - the unit is added to `group`; when no point fits, nothing is added and a line is logged

##### `veaf.getAveragePosition(group)`

Get center position of group.

**Parameters:**

- `group` (DCS Group or string) - Group or group name

**Returns:** `vec3` - Average position, or `nil` when the group is missing or empty

##### `veaf.getAvgGroupPos(groupName)`

Get average position of group by name.

**Parameters:**

- `groupName` (string) - Group name

**Returns:** `vec3` - Average position or nil

##### `veaf.moveGroupAt(groupName, leadUnitName, heading, speed, timeInSeconds, endPosition, pMiddlePointDistance)`

Move group in specific direction and speed.

**Parameters:**

- `groupName` (string) - Group to move
- `leadUnitName` (string) - Lead unit name
- `heading` (number) - Direction in degrees
- `speed` (number) - Speed in m/s
- `timeInSeconds` (number) - Duration of movement
- `endPosition` (vec3, optional) - Final position
- `pMiddlePointDistance` (number, optional) - Intermediate waypoint distance

**Returns:** `boolean` - Success flag

##### `veaf.moveGroupTo(groupName, pos, speed, altitude)`

Move group to position.

**Parameters:**

- `groupName` (string) - Group name
- `pos` (vec3) - Destination
- `speed` (number) - Speed in m/s, mandatory
- `altitude` (number, optional) - Altitude override (default: 0)

**Returns:** `boolean` - Success

##### `veaf.readyForCombat(group, alarm, disperseTime)`

Prepare ground group for combat.

**Parameters:**

- `group` (DCS Group or string) - Group or group name
- `alarm` (number, optional) - DCS alarm state from 0 to 2 (default: `veaf.defaultAlarmState`, that is 2); an out-of-range value takes the default
- `disperseTime` (number, optional) - Time to disperse under attack, in seconds (default: 0)

**Returns:** None

**Description:** Turns the group's AI on, sets its alarm state and dispersal, and sets its ROE to `WEAPON_FREE`.

##### `veaf.getGroupsOfCoalition(coa)`

Get all groups of coalition.

**Parameters:**

- `coa` (coalition, optional) - Coalition filter (default: all)

**Returns:** `table` - Array of DCS Group objects

##### `veaf.getUnitsOfCoalition(includeStatics, coa)`

Get all units of coalition.

**Parameters:**

- `includeStatics` (boolean) - Include static objects
- `coa` (coalition, optional) - Coalition filter

**Returns:** `table` - Array of unit/static objects

##### `veaf.findUnitsInCircle(center, radius, includeStatics, onlyTheseUnits)`

Find units in circular area.

**Parameters:**

- `center` (vec3) - Circle center
- `radius` (number) - Radius in meters
- `includeStatics` (boolean, optional) - Include statics
- `onlyTheseUnits` (table, optional) - List of unit or static **names**, examined alone

**Returns:** `table` - Table keyed by unit name: `{ [name] = unit }`; the `#` operator returns 0 on it

**Example:**
```lua
local targetPos = {x=1000, y=0, z=2000}
local unitsNearby = veaf.findUnitsInCircle(targetPos, 500, false)
veaf.loggers.get(veaf.Id):info("Found %d units", veaf.length(unitsNearby))
```

##### `veaf.isUnitInZone(unitOrName, zoneOrName)`

Check if unit is inside trigger zone.

**Parameters:**

- `unitOrName` (DCS Unit or string) - Unit or unit name
- `zoneOrName` (DCS Zone or string) - Zone or zone name

**Returns:** `boolean` - True if inside zone

##### `veaf.isUnitAlive(unit)`

Check if unit exists and is active.

**Parameters:**

- `unit` (DCS Unit) - Unit object; a name does not work (see `veaf.fixUnitsTable`)

**Returns:** `boolean` - True if alive

##### `veaf.getUnitLifeRelative(unit)`

Get unit health relative to its initial life.

**Parameters:**

- `unit` (DCS Unit) - Unit object; a name does not work

**Returns:** `number` - Ratio from 0 to 1; 0 when the unit is not alive; the raw life for an object with no initial life (static)

##### `veaf.fixUnitsTable(unitsOrNames)`

Convert unit names to unit objects.

**Parameters:**

- `unitsOrNames` (table) - Array of units or unit names

**Returns:** `table` - Array of unit objects

#### Route Generation

##### `veaf.generateVehiclesRoute(startPoint, destination, onRoad, speed, groupName)`

Generate vehicle movement route.

Full signature: `veaf.generateVehiclesRoute(startPoint, destination, onRoad, speed, patrol, groupName)`.

**Parameters:**

- `startPoint` (vec3) - Starting position
- `destination` (string) - Name of a named point (`veafNamedPoints`) or a coordinate readable by `veaf.computeLLFromString`
- `onRoad` (boolean, optional) - Use roads (default: false)
- `speed` (number, optional) - Speed in **km/h** (default: `veaf.DEFAULT_GROUND_SPEED_KPH`, that is 30)
- `patrol` (boolean, optional) - When `true`, adds a return to the start and starts `veaf.PatrolWatchdog` to repeat the route (default: false)
- `groupName` (string, optional) - Group name, required when `patrol` is `true`

**Returns:** `table` - Route table, or `nil` when the destination is not found (the pilot gets a message)

**Route Table Structure:**
```lua
{
  [1] = {
    x = number,
    y = number,  -- east-west axis (a vec3's z)
    alt = number,
    action = "Off Road",  -- first point; then "On Road" on roads, "Diamond" off road
    speed = number,  -- in m/s (the km/h speed divided by 3.6)
    type = "Turning Point",
  },
  -- ... more waypoints
}
```

##### `veaf.PatrolWatchdog(groupName, patrolRoute, speed, firstPass)`

Monitor patrol route and repeat.

**Parameters:**

- `groupName` (string) - Group name
- `patrolRoute` (table) - Route table
- `speed` (number) - Speed in m/s
- `firstPass` (string or false) - Internal watch state: `"notSeen"` at start, then `"seenOnce"` or `false`

**Returns:** None (schedules itself)

#### Information Functions

##### `veaf.getTankerData(tankerGroupName)`

Get tanker information.

**Parameters:**

- `tankerGroupName` (string) - Tanker group name

**Returns:** `table` - Data read from the mission, or `nil` when the group is not placed in the editor; each field is missing when the mission does not set it

**Tanker Data Structure:**
```lua
{
  tankerCallsign = "Texaco11",  -- callsign.name of the first unit
  tankerFrequency = 251,  -- group frequency, when communication is on
  tankerTacanChannel = 61,  -- channel of the first TACAN task found in the route
  tankerTacanMode = "Y",  -- modeChannel of that task
  tankerTacanTask = {},  -- the TACAN task itself
}
```

##### `veaf.getCarrierATCdata(carrierGroupName, carrierUnitName)`

Get carrier ATC information.

**Parameters:**

- `carrierGroupName` (string) - Carrier group name
- `carrierUnitName` (string) - Name of the carrier unit in that group, mandatory

**Returns:** `table` - ATC data, or `nil` when the group is not placed in the editor; each field is missing when the mission does not program it

**ATC Data Structure:**
```lua
{
  tower = "127.50 AM (Check Freq. Plan)",  -- frequency and modulation of the unit
  tacan = "73X (TRU)",  -- ActivateBeacon task: channel, mode, callsign
  icls = 13,  -- ActivateICLS task: channel
  link4 = "336.00MHz",  -- ActivateLink4 task
  acls = true,  -- ActivateACLS task present
}
```

##### `veaf.getGroupData(groupIdent)`

Get raw DCS group data.

**Parameters:**

- `groupIdent` (string or number) - Group name or ID

**Returns:** `table` - DCS group data table

##### `veafWeatherData.getWeatherString(vec3, dcsElementName, unitSystem, iSurfaceAltitudeMeters)`

Generate a weather report string for a position. The unit system and LASTE inclusion are derived from the supplied DCS element (e.g. an A-10 enables LASTE automatically).

**Parameters:**

- `vec3` (vec3) - Position for report
- `dcsElementName` (string, optional) - Name of a DCS element (unit/airbase) used to derive the unit system and LASTE
- `unitSystem` (string, optional) - Unit system; defaults based on the element
- `iSurfaceAltitudeMeters` (number, optional) - Surface altitude in metres

**Returns:** `string` - Weather report text

**Example Output:**
```
Weather at position:
QNH: 29.92 inHg (1013 hPa)
Temperature: 15°C (59°F)
Wind: 270° at 10 kts
```

#### Output Functions

##### `veaf.outTextForUnit(unitName, message, duration, forAllGroup)`

Display text message to unit.

**Parameters:**

- `unitName` (string) - Target unit name
- `message` (string) - Message text
- `duration` (number) - Display duration in seconds, passed as is to DCS
- `forAllGroup` (boolean, optional) - Show to all group members

**Returns:** None

An empty message is refused.
When the named unit is gone, nothing is shown: the message was meant for it, not for the whole server.
With no `unitName`, the message is shown to everyone.

**Example:**
```lua
veaf.outTextForUnit("Viper 1-1", "Target destroyed!", 10, true)
```

##### `veaf.outTextForGroup(unitName, message, duration)`

Display text to entire group.

**Parameters:**

- `unitName` (string) - Any unit in group
- `message` (string) - Message text
- `duration` (number, optional) - Duration in seconds

**Returns:** None

#### Conversion Functions

##### `veaf.convertMachSpeed(mach, altitude, temperature)`

Convert Mach number to true (TAS) and indicated (IAS) airspeeds.

**Parameters:**

- `mach` (number) - Mach number
- `altitude` (number, optional) - Altitude in meters (default: 10000)
- `temperature` (number, optional) - Air temperature in °C (default: standard atmosphere at that altitude)

**Returns:** `table` - The table of `veaf.convertSpeeds`

##### `veaf.convertTrueAirSpeed(ktas, altitude, temperature)`

Convert true airspeed to Mach and indicated airspeed.

**Parameters:**

- `ktas` (number) - True airspeed in knots
- `altitude` (number, optional) - Altitude in meters (default: 10000)
- `temperature` (number, optional) - Air temperature in °C (default: standard atmosphere)

**Returns:** `table` - The table of `veaf.convertSpeeds`

##### `veaf.convertIndicatedAirSpeed(kias, altitude, temperature)`

Convert indicated airspeed to Mach and true airspeed.

**Parameters:**

- `kias` (number) - Indicated airspeed in knots
- `altitude` (number, optional) - Altitude in meters (default: 10000)
- `temperature` (number, optional) - Air temperature in °C (default: standard atmosphere)

**Returns:** `table` - The table of `veaf.convertSpeeds`

##### `veaf.convertSpeeds(mach, kias, ktas, altitude, temperature, pressure)`

Convert between speed formats.

**Parameters:**

- `mach` (number, optional) - Mach number
- `kias` (number, optional) - Indicated airspeed (knots)
- `ktas` (number, optional) - True airspeed (knots)
- `altitude` (number, optional) - Altitude in meters (default: 10000)
- `temperature` (number, optional) - Air temperature in °C (default: standard atmosphere)
- `pressure` (number, optional) - Static pressure in **Pa** (default: standard atmosphere)

**Returns:** `table` - `{Mach, KIAS, KTAS, IAS_ms, TAS_ms}` (knots and m/s)

**Example:**
```lua
local speeds = veaf.convertSpeeds(0.9, nil, nil, 10000)
-- Result: speeds.Mach = 0.9, speeds.KIAS and speeds.KTAS computed
```

##### `veaf.getMagneticDeclination()`

Get magnetic declination for current theater.

**Returns:** `number` - Declination in degrees

##### `veaf.getWind(point)`

Get wind at position.

**Parameters:**

- `point` (vec3) - Position

**Returns:** `number, number, vec3` - Direction the wind blows from (degrees), strength (m/s), raw DCS wind vector

#### Math & Utility Functions

##### `veaf.round(num, numDecimalPlaces)`

Round number to decimal places.

**Parameters:**

- `num` (number) - Number to round
- `numDecimalPlaces` (number, optional) - Decimal places (default: 0)

**Returns:** `number` - Rounded number

##### `veaf.getRandomizableNumeric(val)`

Parse randomizable numeric value.

**Parameters:**

- `val` (string or number) - Value like "2-6" or "5"

**Returns:** `number` - Random value in range

**Example:**
```lua
local size = veaf.getRandomizableNumeric("3-7")
-- Result: Random number between 3 and 7
```

##### `veaf.invertHeading(heading)`

Get opposite heading.

**Parameters:**

- `heading` (number) - Heading in degrees

**Returns:** `number` - Opposite heading (0-360)

##### `veaf.laserCodeToDigit(code)`

Split a laser code into its four digits.

**Parameters:**

- `code` (number) - Laser code (e.g., 1688)

**Returns:** `table` - `{thousands, hundreds, tens, units}`; for 1688: `{thousands=1, hundreds=6, tens=8, units=8}`

#### Country & Coalition Functions

##### `veaf.getCountryId(countryName)`

Get DCS country ID from name.

**Parameters:**

- `countryName` (string) - Country name, case-insensitive (e.g., "USA", "Russia")

**Returns:** `number` - Country ID, or **0** when the country is unknown; beware, 0 is also Russia's ID

##### `veaf.getCountryName(countryId)`

Get country name from ID.

**Parameters:**

- `countryId` (number) - DCS country ID

**Returns:** `string` - Country name

##### `veaf.getCountryForCoalition(coalition)`

Get default country for coalition.

**Parameters:**

- `coalition` (coalition or string) - Coalition ID (default: 1, red), or name `"red"`/`"blue"`/`"neutral"`

**Returns:** `string` - Lowercase country name: the first country of that coalition in the mission

The countries `usa` and `russia` come first when they belong to the coalition.
Otherwise the function takes the first country in alphabetical order.

##### `veaf.getCoalitionForCountry(countryName, asNumber)`

Get coalition for country.

**Parameters:**

- `countryName` (string) - Country name
- `asNumber` (boolean, optional) - Return a number (0, 1, 2) instead of a name

**Returns:** `string` or `number` - `"red"`, `"blue"` or `"neutral"`, or their value 1, 2, 0 with `asNumber`; `nil` when the country is unknown

##### `veaf.getAirbaseForCoalition(airbase_name, coa)`

Get airbase object for coalition.

**Parameters:**

- `airbase_name` (string) - Airbase name
- `coa` (coalition) - Coalition

**Returns:** `DCS Airbase` - Airbase object or nil

#### Airbase Functions

##### `veaf.findDcsAirbase(name)`

Find DCS airbase by name (case-insensitive).

**Parameters:**

- `name` (string) - Airbase name

**Returns:** `DCS Airbase` - Airbase object or nil

##### `veaf.silenceAtcOnAllAirbases()`

Disable ATC on all airbases.

**Returns:** None

**Description:** Useful for immersion or to prevent ATC conflicts.

##### `veaf.loadAirbasesLife0()`

Load airbase initial health data.

**Returns:** None

**Description:** `veaf.lua` already calls it at load time: a mission does not need to call it.

##### `veaf.getAirbaseLife(airbase_name, percentage, loading)`

Get airbase health/damage.

**Parameters:**

- `airbase_name` (string) - Airbase name
- `percentage` (boolean, optional) - Return a ratio instead of life points
- `loading` (boolean, optional) - Loading mode, used by `veaf.loadAirbasesLife0`

**Returns:** `number` - Raw life points, or a ratio from 0 to 1 with `percentage`; `-1` when the airbase has no measurable life

##### `veaf.getPolygonFromUnits(unitNames)`

Create polygon from the positions of marker units.

!!! warning "The marker units are destroyed"

    The function reads the position of each unit, then destroys it (`unit:destroy()`).
    Only pass units placed to serve as markers.

**Parameters:**

- `unitNames` (table) - Array of unit names; a group name takes the first unit of the group

**Returns:** `table` - Array of vec3 positions

#### Trigger Zone Functions

##### `veaf.getTriggerZone(zoneName)`

Get trigger zone by name.

**Parameters:**

- `zoneName` (string) - Zone name

**Returns:** `DCS Zone` - Zone object or nil

##### `veaf.getZoneProperty(zoneName, key)`

Reads a trigger-zone property, as typed by the mission maker in the editor.

DCS stores these as an **array of pairs** `{ key = "…", value = "…" }`, never a map, and **every
value is a string**. These three accessors replace the linear scan and the `tonumber` every
caller would otherwise write.

**Parameters:**

- `zoneName` (string) - Zone name
- `key` (string) - Property name

**Returns:** `string` - or `nil` when the zone, its properties or the key are missing

##### `veaf.getZonePropertyBoolean(zoneName, key, default)`

Reads a property as a boolean. Accepts `true`/`false` in any case; anything else is a failed
read and yields `default` - so a typo cannot silently read as `false`.

**Parameters:**

- `zoneName` (string) - Zone name
- `key` (string) - Property name
- `default` (boolean) - Value returned when absent or unparseable

**Returns:** `boolean`

##### `veaf.getZonePropertyNumber(zoneName, key, default, min, max)`

Reads a property as a number, **clamped** into an optional range. Clamps rather than rejects: a
mission maker who types an absurd value gets the bound, not a dead module.

**Parameters:**

- `zoneName` (string) - Zone name
- `key` (string) - Property name
- `default` (number) - Value returned when absent or not a number
- `min` (number, optional) - Lower bound
- `max` (number, optional) - Upper bound

**Returns:** `number`

#### Mission Control Functions

##### `veaf.endMissionAt(endTimeHour, endTimeMinute, checkIntervalInSeconds, checkMessage, ...)`

Schedule mission end at specific time.

**Parameters:**

- `endTimeHour` (number) - Hour (0-23)
- `endTimeMinute` (number) - Minute (0-59)
- `checkIntervalInSeconds` (number) - Check frequency
- `checkMessage` (string, optional) - Message shown as is at every check, with no formatting
- `delay1`, `message1`, `delay2`, `message2`, `delay3`, `message3` (optional) - Up to three warnings before the end: each message is shown, then the function waits for its delay, in seconds

**Returns:** None

At the set time, after the warnings, the function shows the end message and sets **flag 666** to 1.
A trigger of the mission, set in the editor, must end the mission on that flag.

**Example:**
```lua
-- End mission at 14:30, with a warning 10 minutes before the actual end
veaf.endMissionAt(14, 30, 60, nil, 600, "The mission ends in 10 minutes")
```

##### `veaf.getDcsTypeName(dcsElementName)`

Get DCS type name from element name.

**Parameters:**

- `dcsElementName` (string) - DCS element name

**Returns:** `string` - Type name

#### Serialization Functions

##### `veaf.p(o, level, skip, includeMeta, dontRecurse)`

Pretty-print/serialize object.

**Parameters:**

- `o` (any) - Object to serialize
- `level` (number, optional) - Indentation level
- `skip` (table, optional) - Keys to skip
- `includeMeta` (boolean, optional) - Include metatables
- `dontRecurse` (boolean, optional) - When `true`, does not walk into nested tables

**Returns:** `string` - Serialized representation

A vec3 is written on one line, `{x=…, z=…, y=…}`; `nil` is written `[nil]`, a boolean `[true]` or `[false]`.

**Example:**
```lua
local data = {name = "Strike", units = {1, 2, 3}}
veaf.loggers.get(veaf.Id):info("data=%s", veaf.p(data))
-- Output (one key per line, sorted):
--  .name=Strike
--  .units=
--   .1=1
--   .2=2
--   .3=3
```

##### `veaf.serialize(name, value, level)`

Serialize value to Lua code string.

**Parameters:**

- `name` (string) - Variable name
- `value` (any) - Value to serialize
- `level` (number, optional) - Indentation level

**Returns:** `string` - Lua code string

##### `veaf.exportAsJson(data, name, jsonify, filename, export_path)`

Export data to a JSON file shaped `{ "name": [ … ] }`.

**Parameters:**

- `data` (table) - Data to export, walked with `pairs`
- `name` (string) - Name of the file's root key
- `jsonify` (function) - Function `function(key, value) return string end` that writes one JSON entry
- `filename` (string, optional) - Output filename (default: `name .. ".json"`)
- `export_path` (string, optional) - Export directory, ending with a separator (default: `VEAF_EXPORT_DIR`, else `lfs.writedir()`, else `TEMP`)

**Returns:** None; with no usable directory or when the file cannot be opened, the function does nothing

**Example:**
```lua
local missions = {
  {name = "CAP Alpha", type = "air"},
  {name = "Strike Bravo", type = "ground"}
}
veaf.exportAsJson(missions, "missions", function(key, value)
  return "    " .. veaf.json.stringify(value)
end, "missions.json")
```

#### Other Public Functions

These `veaf.lua` functions also serve mission makers and module authors.

##### `veaf.registerModule(id, initFn, defaults, order)`

Register a module with the framework.

**Parameters:**

- `id` (string) - Module identifier (`veafX.Id`)
- `initFn` (function) - Zero-argument function that initializes the module
- `defaults` (table, optional) - Default values merged into `veaf.config[id]`, never overwriting a value already set
- `order` (number, optional) - Intended initialization order (default: 100)

**Returns:** None

##### `veaf.getConfig(moduleId)`, `veaf.setConfig(moduleId, key, value)`, `veaf.isEnabled(moduleId)`

Read and write a module's configuration, `veaf.config[moduleId]`.

- `getConfig` returns the module's configuration table, or an empty table.
- `setConfig` sets one key; a `logLevel` key sets the level of the module's logger at once.
- `isEnabled` returns `true` unless the configuration sets `enable = false`.

##### `veaf.safeNumber(value, options)`

Convert a marker parameter to a number, never raising an error.

**Parameters:**

- `value` (any) - Value as typed
- `options` (table, optional) - `default` when the value is not a number, `min` and `max` to clamp

**Returns:** `number` - The clamped value, or `options.default`

##### `veaf.safeNumberInRange(value, min, max)`

Convert a parameter to a number and **reject** it when it falls outside `[min, max]`.

**Returns:** `number` or `nil`

##### `veaf.reportUnknownParameters(options, moduleLabel, requesterCoalition)`

Tell the pilot, in a single message, about the marker keywords no rule recognises, with a suggestion.

**Parameters:**

- `options` (table) - Table produced by `veaf.parseMarkerText` with `reportUnknownKeys`
- `moduleLabel` (string) - `Id` of the calling module, the prefix of its log lines
- `requesterCoalition` (number, optional) - Side that placed the marker; `nil` for everyone

**Returns:** `boolean` - `true` when something was reported; the caller then aborts the command

##### `veaf.parseMarkerText(text, spec)`

Parse a marker's text following the specification a module declares (`commands`, `parameters`, `separator`, `validate`…).
Ready-made rules live in `veaf.markerRules` (`number`, `boundedNumber`, `text`, `flag`…).

**Returns:** `table` - The options read, or `nil` when the text is not a command of this module

##### `veaf.getUnitsInTriggerZone(zoneName, unitNames, moduleId)`

Return the units of the list that are inside a trigger zone, circular or quad-point.

**Parameters:**

- `zoneName` (string) - Zone name
- `unitNames` (table) - Names of the units to test
- `moduleId` (string, optional) - `Id` of the calling module, for the error log

**Returns:** `table` - The units inside the zone, or `nil` when the zone is missing or its shape cannot be read (not the same as an empty zone)

##### `veaf.isGroupCombatEffective(groupOrName)`

Tell whether a group can still fight: a SAM site with no tracking radar cannot, even with launchers left.

**Parameters:**

- `groupOrName` (DCS Group or string) - Group or group name

**Returns:** `boolean` - `false` when the group is gone, empty or no longer able to fight

Special groups are declared in `veaf.ImportantUnitsByGroupPattern`.

##### `veaf.findGroupByPartialName(name)`

Find a group from the name given to a spawn, which VEAF decorates (`arty-1` becomes `[b]-arty-1#7`).

**Returns:** `DCS Group` or `nil`; when ambiguous, `nil` then the list of candidate names

##### `veaf.isTerrainValid(point, surfaces)`

Tell whether a point stands on one of the given surfaces.

**Parameters:**

- `point` (vec2 or vec3) - Point to test
- `surfaces` (table or string) - Surface name or list of names (`veaf.DRIVABLE_TERRAIN`, `veaf.OPEN_WATER`, `veaf.WATER_TERRAIN`…)

**Returns:** `boolean`

##### `veaf.resolveSideAndCountry(countryName, carrierSide)`

Choose the side and the country of a `country X` spawn.
A country in no coalition of the mission takes the side of the command, with a country of that side and a warning in the log.

**Returns:** `number, string` - The side (0, 1 or 2) then the country to use

##### `veaf.getStaticsOfCoalition(coa)`, `veaf.getUnitsNamesOfCoalition(includeStatics, coa)`, `veaf.getUnitsOfAllCoalitions(includeStatics)`

Companions of `veaf.getUnitsOfCoalition`: the statics of a coalition, the unit **names**, or the units of every coalition.

##### `veaf.diag(loggerId, text, ...)`

Write a line prefixed `DIAG|` at info level, whatever the module's level, when `veaf.Diagnostics` is `true`.
It serves a watched session: turn it on through `module_settings` in `mission.yaml`, then turn it off.

##### `veafGeo` Aliases

`veafGeo.lua` also exposes these functions under `veaf.`:

- `veaf.getRandomPointInCircle(point, radius)` - Random point in a circle, as a vec2 `{x, y}`
- `veaf.toStringLL(lat, lon, acc, dms)` - Lat/lon coordinate as text
- `veaf.toStringMGRS(mgrs, acc)` - MGRS coordinate as text
- `veaf.toStringBR(reference, position, altitude, metric)` - Bearing and range as text
- `veaf.pointInPolygon(point, polygon, maxAltitude)` - Is the point inside the polygon?
- `veaf.getUnitsInPolygon(unitNames, polygon, maxAltitude)` - Units inside a polygon
- `veaf.getUnitsInCircularZone(unitNames, zoneName)` - Units inside a circular zone
- `veaf.getAvgGroupPos(groupName)` - Average position of a group

#### Logger Class

The `veaf.Logger` class provides structured logging with levels.

##### Creating Loggers

```lua
-- Global loggers
veaf.loggers.setBaseLevel(veaf.Logger.LEVEL["info"])  -- Global cap: a number
local logger = veaf.loggers.new("MYMODULE", "debug")  -- Create logger
local existingLogger = veaf.loggers.get("MYMODULE")  -- Get existing

-- Instance loggers
local myLogger = veaf.Logger:new("MYMODULE", "info")
```

##### Logger Methods

**`logger:setName(value)`**

Set logger name.

**`logger:setLevel(value, force)`**

Set logging level.

**Parameters:**

- `value` (string or number) - Level: "error", "warning", "info", "debug", "trace"
- `force` (boolean, optional) - Force override base level

**`logger:error(text, ...)`**

Log error message (level 1).

**Parameters:**

- `text` (string) - Message with format placeholders
- `...` - Format arguments

**Example:**
```lua
logger:error("Failed to spawn %s at position %s", groupName, veaf.vecToString(pos))
```

**`logger:warn(text, ...)`**

Log warning message (level 2).

**`logger:info(text, ...)`**

Log info message (level 3).

**`logger:debug(text, ...)`**

Log debug message (level 4).

**`logger:trace(text, ...)`**

Log trace message (level 5).

**`logger:wouldLogDebug()`**

Check if debug logging enabled.

**Returns:** `boolean`

**`logger:wouldLogTrace()`**

Check if trace logging enabled.

**Returns:** `boolean`

**Usage:**
```lua
if logger:wouldLogTrace() then
  -- Expensive trace logging
  logger:trace("Complex data: %s", veaf.p(largeTable))
end
```

##### Map Marker Logging

**`logger:marker(id, header, message, position, markersTable, radius, fillColor)`**

Add map marker for debugging.

**Parameters:**

- `id` (number) - Marker ID
- `header` (string) - Marker header text
- `message` (string) - Marker message
- `position` (vec3) - Marker position
- `markersTable` (table, optional) - Track markers in table
- `radius` (number, optional) - Circle radius
- `fillColor` (table, optional) - Fill color `{r, g, b, a}`

**Returns:** None

**`logger:markerArrow(id, header, message, positionStart, positionEnd, markersTable, lineType, fillColor)`**

Add arrow marker.

**Parameters:**

- `id` (number) - Marker ID
- `header` (string) - Header text
- `message` (string) - Message
- `positionStart` (vec3) - Arrow start
- `positionEnd` (vec3) - Arrow end
- `markersTable` (table, optional) - Track markers
- `lineType` (number, optional) - Line type
- `fillColor` (table, optional) - Color

**`logger:markerQuad(id, header, message, points, markersTable, lineType, fillColor)`**

Add quadrilateral marker.

**Parameters:**

- `id` (number) - Marker ID
- `header` (string) - Header
- `message` (string) - Message
- `points` (table) - Array of 4 vec3 points
- `markersTable` (table, optional) - Track markers
- `lineType` (number, optional) - Line type
- `fillColor` (table, optional) - Color

---

### veafEventHandler.lua

**Module ID:** `EVENTS`

**Purpose:** DCS World event handling and callback management

#### Constants

##### Event Types

```lua
veafEventHandler.EVENTS = {
  [0] = { name = "S_EVENT_INVALID", id = 0, enabled = false },
  [1] = { name = "S_EVENT_SHOT", id = 1, enabled = true },
  -- ...
  [15] = { name = "S_EVENT_BIRTH", id = 15, enabled = true, delaycallback = true },
  -- ...
  [20] = { name = "S_EVENT_PLAYER_ENTER_UNIT", id = 20, enabled = true, delaycallback = true },
  -- ...
  [61] = { name = "S_EVENT_MAX", id = 61, enabled = false },
}
```

Each entry is a table: `name` (DCS event name), `id`, `enabled` (handling active) and, for BIRTH and PLAYER_ENTER_UNIT, `delaycallback = true`.
Events run from 0 (`S_EVENT_INVALID`) to 61 (`S_EVENT_MAX`); only these two are disabled by default.

##### Callback Delay

```lua
veafEventHandler.CALLBACK_DELAY = 0.5  -- seconds
```

#### Functions

##### `veafEventHandler.addCallback(name, events, callback)`

Register event callback function.

**Parameters:**

- `name` (string) - Unique callback name
- `events` (table or nil) - Array of event IDs/names, or nil for all events
- `callback` (function) - Callback function

**Callback Signature:**
```lua
function callback(transformedEvent)
  -- transformedEvent is enhanced event table
end
```

**Returns:** `boolean` - True if registered successfully

**Example:**
```lua
-- Listen to all events
veafEventHandler.addCallback("myHandler", nil, function(event)
  veaf.loggers.get("MYMODULE"):info("Event: %s", event.type.name)
end)

-- Listen to specific events
veafEventHandler.addCallback("birthHandler",
  {"S_EVENT_BIRTH", "S_EVENT_PLAYER_ENTER_UNIT"},
  function(event)
    if event.initiator then
      veaf.loggers.get("MYMODULE"):info("Unit spawned: %s", event.initiator.unitName)
    end
  end
)

-- Listen by event ID
veafEventHandler.addCallback("shotHandler", {1, 23}, function(event)
  -- Handle S_EVENT_SHOT and S_EVENT_SHOOTING_START
end)
```

##### `veafEventHandler.completeUnit(unit)`

Get complete unit information from DCS unit.

**Parameters:**

- `unit` (DCS Unit) - Unit object

**Returns:** `table` - Unit info table

Returns `nil` if `unit` is nil or has no `getName`.

**Unit Info Structure:**
```lua
{
  unitName = "Viper 1-1",
  unitCallsign = "Viper11",
  unitType = "F-16C_50",
  unitGroupName = "Viper Flight",
  unitGroupId = 123,
  unitCoalition = coalition.side.BLUE,
  unitCategory = Unit.Category.AIRPLANE,
  unitPilotName = "Player Name",  -- if human
  unitPilotUcid = "abc123...",    -- if a human known to veafRemote
  unitLifePercent = 100.0
}
```

##### `veafEventHandler.completeUnitFromName(unitName)`

Get unit information from unit name.

**Parameters:**

- `unitName` (string) - Unit name

**Returns:** `table` - Unit info table (same as completeUnit)

**Example:**
```lua
local unitInfo = veafEventHandler.completeUnitFromName("Viper 1-1")
if unitInfo then
  veaf.loggers.get("MYMODULE"):info("Unit %s is at %.0f%% health",
    unitInfo.unitName, unitInfo.unitLifePercent)
end
```

##### `veafEventHandler.checkEventKnown(eventNameOrId, warnOnly)`

Validate event is recognized by DCS.

**Parameters:**

- `eventNameOrId` (string or number) - Event name or ID
- `warnOnly` (boolean, optional) - Only warn, don't error

**Returns:** `boolean` - True if event is known

##### `veafEventHandler.setEventEnabled(eventNameOrId, enabled)`

Enable or disable event processing.

**Parameters:**

- `eventNameOrId` (string or number) - Event to control
- `enabled` (boolean) - Enable flag

**Returns:** None

**Example:**
```lua
-- Disable shooting events for performance
veafEventHandler.setEventEnabled("S_EVENT_SHOOTING_START", false)
veafEventHandler.setEventEnabled("S_EVENT_SHOOTING_END", false)
```

##### `veafEventHandler.isEventEnabled(eventNameOrId)`

Check if event processing is enabled.

**Parameters:**

- `eventNameOrId` (string or number) - Event to check

**Returns:** `boolean` - True if enabled, `nil` if the event is unknown

##### `veafEventHandler.isEventDelayedCallback(eventNameOrId)`

Check if event uses delayed callback.

**Parameters:**

- `eventNameOrId` (string or number) - Event to check

**Returns:** `boolean` - True if delayed, `nil` if the event is unknown or not delayed

**Description:** Some events like BIRTH need delayed callbacks to allow DCS to fully initialize objects.

##### `veafEventHandler.initialize()`

Initialize event handler system.

**Returns:** None

**Description:** Called automatically by VEAF initialization. Registers DCS world event handler.

#### Transformed Event Structure

Events passed to callbacks are enhanced with additional fields:

```lua
{
  -- DCS event fields passed through unchanged
  time = number,                  -- Mission time
  weapon = DCS_Weapon,            -- Weapon object (if applicable)
  birthPlace = number,            -- DCS event.subPlace (for BIRTH)
  dcsInitiator = DCS_Object,      -- Triggering DCS object, untransformed
  dcsTarget = DCS_Object,         -- Target DCS object, untransformed

  -- VEAF enhancements
  type = {                        -- Entry of veafEventHandler.EVENTS
    id = number,                  -- DCS event ID (no `id` field at the root)
    name = "S_EVENT_XXX",
    enabled = boolean,
    delaycallback = boolean       -- present for BIRTH and PLAYER_ENTER_UNIT
  },
  place = table,                  -- Unit info from event.place (same structure as initiator)
  idx = number,                   -- Marker ID (for marker events)
  coordinates = vec3,             -- Event position
  text = string,                  -- Marker text (for marker events)
  coalition = coalition,          -- Coalition ID
  groupId = number,               -- Group ID

  -- Enhanced unit info (if initiator exists)
  initiator = {
    unitName = string,
    unitCallsign = string,
    unitType = string,
    unitGroupName = string,
    unitGroupId = number,
    unitCoalition = coalition,
    unitCategory = category,
    unitPilotName = string,       -- if human
    unitPilotUcid = string,       -- if a human known to veafRemote
    unitLifePercent = number
  },

  -- Enhanced target info (if target exists)
  target = {
    -- same structure as initiator
  },

  -- Weapon info (if weapon fired/hit)
  weaponName = string,            -- Weapon type name

  -- Marker event fields
  comment = string                -- Marker comment text
}
```

#### Event Handling Best Practices

**Performance:**

- Disable unused events to reduce overhead
- Use delayed callbacks for expensive operations
- Filter events by type when registering callbacks

**Event Timing:**

- BIRTH events fire before units fully initialized
- Use delayed callbacks for BIRTH if accessing unit properties
- PLAYER_ENTER_UNIT fires after player fully loaded

**Example: Complete Event Handler:**
```lua
-- Track player kills
local playerKills = {}

veafEventHandler.addCallback("killTracker", {"S_EVENT_KILL"}, function(event)
  if event.initiator and event.initiator.unitPilotName then
    -- Human player got a kill
    local playerName = event.initiator.unitPilotName
    playerKills[playerName] = (playerKills[playerName] or 0) + 1

    local targetName = "unknown"
    if event.target and event.target.unitName then
      targetName = event.target.unitName
    end

    veaf.outTextForUnit(event.initiator.unitName,
      string.format("Kill confirmed! Total: %d", playerKills[playerName]),
      10, false)

    veaf.loggers.get("MYMODULE"):info("%s killed %s (total kills: %d)",
      playerName, targetName, playerKills[playerName])
  end
end)
```

---

### veafMarkers.lua

**Module ID:** `MARKERS`

**Purpose:** Listen to map marker events and execute handlers

#### Constants

```lua
veafMarkers.MarkerAdd = 1       -- Marker added event
veafMarkers.MarkerChange = 2    -- Marker changed event
veafMarkers.MarkerRemove = 3    -- Marker removed event
veafMarkers.DCSbugfixed = true  -- DCS marker bug status
```

#### Functions

##### `veafMarkers.registerEventHandler(eventType, eventHandler)`

Register handler for marker events.

**Parameters:**

- `eventType` (number) - Event type: `MarkerAdd`, `MarkerChange`, or `MarkerRemove`
- `eventHandler` (function) - Handler function

**Handler Signature:**
```lua
function eventHandler(vec3_position, event)
  -- vec3_position: marker position
  -- event: DCS event table
end
```

**Returns:** `number` - Handler ID for unregistering

**Example:**
```lua
-- Listen for marker additions
local handlerId = veafMarkers.registerEventHandler(
  veafMarkers.MarkerAdd,
  function(pos, event)
    local text = event.text or ""
    if text:match("^_spawn") then
      -- Handle spawn command
      veaf.loggers.get("MYMODULE"):info("Spawn marker at %s", veaf.vecToString(pos))
    end
  end
)
```

##### `veafMarkers.unregisterEventHandler(id)`

Remove marker event handler.

**Parameters:**

- `id` (number) - Handler ID from registerEventHandler

**Returns:** `boolean` - True if unregistered successfully

**Example:**
```lua
local handlerId = veafMarkers.registerEventHandler(veafMarkers.MarkerAdd, myHandler)
-- Later...
veafMarkers.unregisterEventHandler(handlerId)
```

#### Marker Event Structure

Marker events received by handlers contain:

```lua
{
  id = number,              -- DCS event ID (S_EVENT_MARK_*)
  idx = number,             -- Marker ID
  time = number,            -- Mission time
  initiator = DCS_Unit,     -- Unit that created marker (if applicable)
  coalition = coalition,    -- Coalition (-1 for all, 0=neutral, 1=red, 2=blue)
  groupID = number,         -- Group ID
  text = string,            -- Marker text
  pos = vec3                -- Marker position
}
```

#### Usage Patterns

**Command Pattern:**

Modules register a handler with `veafCommands` which routes all F10 marker commands centrally:
```lua
-- In a module's initialize() function:
veafCommands.registerCommandHandler(function(pos, event, bypass, fromMarker, groups, route)
  local text = event.text or ""
  if not text:lower():match("^_mycommand") then
    return false  -- not our command
  end
  -- handle the command...
  return true   -- consumed
end, veafCommands.PRIORITY_SPAWN, veafCommands.SECURITY_HANDLED, "_mycommand")
```

All handlers are called in priority order until one returns `true`.
The third argument (security level) is mandatory: without it, the registration fails on an `assert`.
The central marker handler, set up by `veafCommands.initialize()`, removes the marker when `veafCommands.dispatchMarker` returns `true`.

**Security Pattern:**

Check coalition before executing:
```lua
veafMarkers.registerEventHandler(veafMarkers.MarkerAdd, function(pos, event)
  -- Only allow blue coalition markers
  if event.coalition == coalition.side.BLUE then
    processCommand(pos, event.text)
  else
    veaf.loggers.get("MYMODULE"):warn("Unauthorized marker from coalition %d", event.coalition)
  end
end)
```

**Cleanup Pattern:**

Remove markers after processing:
```lua
veafMarkers.registerEventHandler(veafMarkers.MarkerChange, function(pos, event)
  if processMarkerCommand(pos, event.text) then
    -- Remove marker after successful processing
    trigger.action.removeMark(event.idx)
  end
end)
```

---

### veafCommands.lua

**Module ID:** `COMMANDS`

**Init order:** 15 (after veafMarkers, before all command modules)

**Purpose:** Central registry and dispatcher for all text commands (F10 markers and interpreter)

#### Constants

```lua
veafCommands.PRIORITY_SHORTCUTS    = 10
veafCommands.PRIORITY_SPAWN        = 20
veafCommands.PRIORITY_NAMEDPOINTS  = 30
veafCommands.PRIORITY_CASMISSION   = 40
veafCommands.PRIORITY_SECURITY     = 50
veafCommands.PRIORITY_MOVE         = 60
veafCommands.PRIORITY_GROUNDAI     = 62
veafCommands.PRIORITY_RADIO        = 70
veafCommands.PRIORITY_REMOTE       = 80
```

#### Functions

##### `veafCommands.registerCommandHandler(fn, priority)`

Register a command handler function. Handlers are called in ascending priority order.

**Full signature:** `veafCommands.registerCommandHandler(fn, priority, security, keyphrase)`

**Parameters:**

- `fn` (function) - Handler with signature `(pos, event, bypass, fromMarker, groups, route) → boolean`
- `priority` (number) - Execution order (lower = earlier); use the `PRIORITY_*` constants
- `security` (string) - **Mandatory.** `veafCommands.SECURITY_HANDLED` (the handler checks for itself) or a key of `veafCommands.SECURITY_CHECKS`: `"ADMIN"`, `"SENIOR_PILOT"`, `"KNOWN_PILOT"`, `"OPEN"`. Without a valid level, an `assert` refuses the registration.
- `keyphrase` (string, optional but advised) - Marker text the handler answers to (`"_move"`…); the dispatcher skips the handler for any other text, before any security check

##### `veafCommands.execute(pos, text, coalition, groups, route)`

Execute a command from the interpreter path (unit names). The coalition is used as-is.

**Parameters:**

- `pos` (vec3) - Execution position
- `text` (string) - Command text
- `coalition` (number) - Coalition number
- `groups` (table, optional) - Table to receive spawned group names
- `route` (table, optional) - Route definition

**Returns:** `boolean` — true if a handler consumed the command

##### `veafCommands.dispatchMarker(eventPos, event)`

Handle a marker change event.
Applies the mission's policy first (`veafCommands.markerPolicy`), then tries the handlers in priority order: a handler is called only if the text contains its keyphrase and security allows it.
Returns `true` if a handler consumed the event; the central handler set up by `veafCommands.initialize()` then removes the marker.

**Parameters:**

- `eventPos` (vec3) - Marker position
- `event` (table) - Marker event object

---

### veafInterpreter.lua

**Module ID:** `INTERPRETER`

**Purpose:** Interpret and execute commands from unit names and markers

#### Constants

```lua
veafInterpreter.Starter = '#veafInterpreter%["'  -- Lua pattern of the command prefix in the unit name
veafInterpreter.Trailer = '"%]'                   -- Lua pattern of the command suffix
veafInterpreter.DelayForStartup = 1              -- Startup delay (seconds)
```

#### Functions

##### `veafInterpreter.interpret(text)`

Extract command from text string.

**Parameters:**

- `text` (string) - Text containing command (unit name or marker text)

**Returns:** `string` - Extracted command or nil

**Example:**
```lua
local unitName = "#veafInterpreter[\"_spawn group, name sa6\"]"
local command = veafInterpreter.interpret(unitName)
-- Result: "_spawn group, name sa6"
```

##### `veafInterpreter.execute(command, position, coalition, route, spawnedGroups)`

Execute VEAF command. Delegates to `veafCommands.execute()` — all registered handlers are tried in priority order.

**Parameters:**

- `command` (string) - Command string
- `position` (vec3) - Command execution position
- `coalition` (coalition, optional) - Coalition executing command
- `route` (table, optional) - Route definition for spawned groups
- `spawnedGroups` (table, optional) - Table to receive spawned group names

**Returns:** `boolean` - True if command executed successfully

**Note:** Command routing is handled by `veafCommands`. Modules register themselves via `veafCommands.registerCommandHandler()`.

**Example:**
```lua
local pos = {x=1000, y=50, z=2000}
local success = veafInterpreter.execute("_spawn group, name sa6", pos, coalition.side.BLUE)
if success then
  veaf.loggers.get("MYMODULE"):info("Command executed successfully")
end
```

##### `veafInterpreter.executeCommandOnUnit(unitName, command)`

Execute command from unit's position.

**Full signature:** `veafInterpreter.executeCommandOnUnit(unitName, command, missionUnit)`

**Parameters:**

- `unitName` (string) - Unit or static name
- `command` (string) - Command to execute
- `missionUnit` (table, optional) - The unit's `mist.DBs.units` record, used when the world does not return it (a late-activated unit, for instance)

**Returns:** None

**Description:**

- Finds unit or static object by name
- Executes command at unit's position
- After a successful execution, destroys **the whole group** of the unit, or the static
- With no unit or static in the world, executes the command at the `missionUnit` position, without destroying anything
- Useful for pre-placed trigger units

**Example:**
```lua
-- In mission editor, create unit named: "#veafInterpreter[\"_spawn group, name sa6\"]"
-- Or execute via script:
veafInterpreter.executeCommandOnUnit("TriggerUnit1", "_spawn group, name sa6")
```

##### `veafInterpreter.initialize()`

Initialize interpreter module.

**Returns:** None

**Description:**

- Called automatically during VEAF initialization
- Scans for units with interpreter commands in names
- Executes commands after delay

#### Command Execution Flow

```
1. Command received (unit name or marker)
   ↓
2. veafInterpreter.interpret() extracts command
   ↓
3. veafCommands tries the registered handlers by priority:
   - veafShortcuts (10, shorthand aliases)
   - veafSpawn (20, spawn commands)
   - veafNamedPoints (30, named locations)
   - veafCasMission (40, CAS missions)
   - veafSecurity (50, security commands)
   - veafMove (60, movement)
   - veafGroundAI (62, ground AI)
   - veafRadio (70, radio/comms)
   - veafRemote (80, remote API)
   ↓
4. Return success/failure
```

#### Unit Name Command Pattern

**Mission Editor Usage:**
1. Create unit (any type, even static)
2. Name unit: `#veafInterpreter["COMMAND HERE"]`
3. The unit will execute the command on mission start, then its group is destroyed

**Example Use Cases:**
```lua
-- Spawn CAP on mission start
Unit name: #veafInterpreter["_spawn cap, name CAP-2, alt 25000, hdg 090, speed 450"]

-- Create CAS target area
Unit name: #veafInterpreter["_cas, size 5, defense 3, armor 2"]

-- Spawn convoy on road
Unit name: #veafInterpreter["_spawn convoy, dest marker1, speed 50"]
```

---

## Unit & Group Management

### veafSpawnParser.lua

**Purpose:** Parse spawn command text into options tables. Extracted sub-module of `veafSpawn`.

#### Functions

##### `veafSpawn.markTextAnalysis(text)`

Parse marker text for spawn parameters. Defined in `veafSpawnParser.lua`, available on the `veafSpawn` table.

**Parameters:**

- `text` (string) - Marker text to parse

**Returns:** `table` — options table with parsed key/value pairs, or `nil` if the text is not a command of this module

##### `veafSpawn.convertLaserToFreq(laser)`

Convert a laser code to the frequency of the JTAC radio that announces it.

**Parameters:**

- `laser` (number) - Laser code (1111–1688, each of the last three digits from 1 to 8)

**Returns:** `string` — Frequency in MHz, or nil if the code cannot be dialed

---

### veafSpawn.lua

**Module ID:** `SPAWN`

**Purpose:** Dynamic spawning system for units, groups, convoys, and effects

#### Constants

##### Keyphrases

```lua
veafSpawn.SpawnKeyphrase = "_spawn"
veafSpawn.DestroyKeyphrase = "_destroy"
veafSpawn.TeleportKeyphrase = "_teleport"
veafSpawn.DrawingKeyphrase = "_drawing"
veafSpawn.MissionMasterKeyphrase = "_mm"
```

##### Configuration

```lua
veafSpawn.IlluminationFlareAglAltitude = 1000  -- meters
veafSpawn.LogisticUnitType = "FARP Ammo Dump Coating"
veafSpawn.CAP_WATCHDOG_DELAY = 10  -- seconds
veafSpawn.AFAC.maximumAmount = 8   -- max simultaneous AFACs
```

#### Main Functions

##### `veafSpawn.executeCommand(eventPos, eventText, coalition, markId, bypassSecurity, spawnedGroups, repeatCount, repeatDelay, route, allowStartDelay, requesterCoalition)`

Execute spawn command from marker or script.

**Full signature:** `veafSpawn.executeCommand(eventPos, eventText, coalition, markId, bypassSecurity, spawnedGroups, repeatCount, repeatDelay, route, allowStartDelay, requesterCoalition, scripted)`

**Parameters:**

- `eventPos` (vec3) - Spawn position
- `eventText` (string) - Command text
- `coalition` (coalition, optional) - Spawn side when the text sets neither `side` nor `country`
- `markId` (number, optional) - Marker ID; the security check reads the level of the marker's author from it (nothing removes the marker)
- `bypassSecurity` (boolean, optional) - Skip the central security check (password or pilot level)
- `spawnedGroups` (table, optional) - Receive spawned group names
- `repeatCount` (number, optional) - Number of extra spawns: the command spawns `repeatCount + 1` times
- `repeatDelay` (number, optional) - Delay between spawns (seconds)
- `route` (table, optional) - Route for spawned groups
- `allowStartDelay` (boolean, optional) - Allow delayed start
- `requesterCoalition` (coalition, optional) - Requester coalition
- `scripted` (boolean, optional) - Call from a script (a combat zone, for instance): no message to the players, and no check or charge against the campaign's spawn budget (`veafSpawn.spawnGate`, `veafSpawn.spawnPaid`)

**Returns:** `boolean|nil` - `false` if the text is not a spawn command or holds an unknown parameter, `nil` if security or the campaign's spawn budget refuses it, `true` otherwise

**Example:**
```lua
local pos = {x=1000, y=0, z=2000}
veafSpawn.executeCommand(pos, "_spawn group, name sa6, hdg 270, multiplier 2", coalition.side.RED, nil, true)
```

##### `veafSpawn.markTextAnalysis(text)`

Parse marker text for spawn parameters.

**Parameters:**

- `text` (string) - Marker text

**Returns:** `table` - Parsed options, or `nil` if the text is not a spawn command

The table is built by `veaf.parseMarkerText(text, veafSpawn.MarkerSpec)`, from `veafSpawn.CommandDescriptors` (the command) and `veafSpawn.ParameterRules` (the parameters), in `veafSpawnParser.lua`.

**Recognised command → field set to `true`:**
```lua
-- "_spawn unit"           → unit            "_spawn group"          → group
-- "_spawn afac"           → afac            "_spawn cap"            → cap
-- "_spawn awacs"          → awacs           "_spawn escort"         → escort
-- "_spawn farp"           → farp            "_spawn fob"            → fob
-- "_spawn beacon"         → beacon          "_spawn convoy"         → convoy
-- "_spawn infantrygroup"  → infantryGroup   "_spawn armorgroup"     → armoredPlatoon
-- "_spawn samgroup"       → airDefenseBattery
-- "_spawn longrangesam"   → airDefenseBattery + longRange
-- "_spawn transportgroup" → transportCompany
-- "_spawn combatgroup"    → fullCombatGroup
-- "_spawn smoke"          → smoke           "_spawn flare"          → flare
-- "_spawn signal"         → signal          "_spawn cargo"          → cargo
-- "_spawn logistic"       → logistic        "_spawn bomb"           → bomb
-- "_spawn jtac"           → unit, role = "jtac"
-- "_spawn tacan"          → unit, role = "tacan"
-- "_destroy" → destroy    "_teleport" → teleport
-- "_drawing add|erase|square|circle" → addDrawing | eraseDrawing | drawSquare | drawCircle
-- "_mm flagon|flagoff|getflag|run"   → mmFlagOn | mmFlagOff | mmGetFlag | mmRun
```

**Marker keyword → table field:**
```lua
{
  name = string,            -- name (for "_spawn cargo": cargoType)
  unitName = string,        -- unitname
  czName = string,          -- czname
  destination = string,     -- destination, dest (the first one; all of them in itinerary)
  itinerary = table,        -- destination, dest repeated
  task = string,            -- task
  convoy = boolean,         -- isconvoy
  patrol = boolean,         -- patrol
  offroad = boolean,        -- offroad
  skynet = boolean|string,  -- skynet
  forceEwr = boolean,       -- ewr
  pointDefense = boolean|string, -- pointdefense
  AlarmState = number,      -- alarm (0, 1 or 2; default 2)
  radius = number,          -- radius
  spacing = number,         -- spacing
  multiplier = number,      -- multiplier (default 1)
  altitude = number,        -- alt (default 0)
  altitudedelta = number,   -- altdelta (default 0)
  speed = number,           -- speed
  capradius = number,       -- capradius
  shells = number,          -- shells (default 1)
  heading = number,         -- hdg, heading (default 0)
  country = string,         -- country (uppercased)
  side = number,            -- side (blue or red)
  password = string,        -- password
  power = number,           -- power (default 100)
  laserCode = number,       -- laser (also sets freq)
  freq = string,            -- freq
  mod = string,             -- mod
  tacanBand = string,       -- band
  tacanCode = string,       -- code
  tacanChannel = number,    -- channel
  drawArrow = boolean,      -- arrow
  drawFillColor = string,   -- fill
  drawColor = string,       -- color
  colorName = string,       -- color (lowercased)
  smokeColor = number,      -- color (trigger.smokeColor.*)
  skill = string,           -- skill
  distance = number,        -- dist, distance
  cargoWeightBias = number, -- weight ("_spawn cargo", from 0 to 6)
  type = string,            -- type
  noFarpMarkers = boolean,  -- nofarpmarkers ("_spawn farp")
  cargoSmoke = boolean,     -- smoke ("_spawn cargo")
  size = number,            -- size
  defense = number,         -- defense
  armor = number,           -- armor
  repeatCount = number,     -- repeat
  repeatDelay = number,     -- delay
  forceStatic = boolean,    -- static
  immortal = boolean,       -- immortal
  delayedStart = number,    -- delayed (default 0)
  showMFD = boolean,        -- showmfd (default false)
  eplrs = boolean,          -- eplrs, datalink
  escortTemplate = string,  -- escort ("_spawn awacs")
  disperse = number,        -- disperse (default 15)
}
```

An unknown keyword is reported to the pilot.
`name` is mandatory for `_spawn unit`, `_spawn group` and the `_mm` commands.

#### Unit Spawning Functions

##### `veafSpawn.spawnUnit(spawnPosition, radius, name, czName, country, alt, hdg, unitName, role, static, code, freq, mod, silent, hiddenOnMFD)`

Spawn single unit.

**Full signature:** `veafSpawn.spawnUnit(spawnPosition, radius, name, czName, country, alt, hdg, unitName, role, static, code, freq, mod, silent, hiddenOnMFD, job, skill, immortal)`

**Parameters:**

- `spawnPosition` (vec3) - Spawn position
- `radius` (number) - Dispersion radius (meters)
- `name` (string) - Unit type name (DCS type or alias); an airplane is spawned only as a static (`static = true`), a helicopter normally
- `czName` (string, optional) - Combat zone name
- `country` (string, optional) - Country name (`"USA"`, `"RUSSIA"`…); a number fails; without it, a country of the red side
- `alt` (number, optional) - Altitude in metres, `0` (the default) on the ground; a helicopter starts on the ground and uses it for its job
- `hdg` (number, optional) - Heading (degrees)
- `unitName` (string, optional) - Override unit name (replaced by the role's name for a JTAC or a TACAN)
- `role` (string, optional) - `"jtac"` (lases with `code`) or `"tacan"` (TACAN beacon)
- `static` (boolean, optional) - Spawn as static object
- `code` (number|string, optional) - Laser code for a JTAC; callsign for a TACAN
- `freq` (string|number, optional) - JTAC radio frequency (MHz); TACAN channel for a TACAN
- `mod` (string, optional) - JTAC radio modulation (`"am"`, `"fm"`); TACAN band (`"X"`, `"Y"`) for a TACAN
- `silent` (boolean, optional) - Suppress messages
- `hiddenOnMFD` (boolean, optional) - Hide from MFD
- `job` (table, optional) - Helicopter only: what it does once spawned, `{ task, destination, altitude, speed }`
- `skill` (string, optional) - The AI's level as DCS names it (`"Average"`… `"Excellent"`), `"Random"` by default
- `immortal` (boolean, optional) - The unit takes no damage (not on a static)

**Returns:** `string|nil` - Name of the spawned group, or nil on failure

**Example:**
```lua
-- Spawn a T-90 tank at position
local pos = {x=1000, y=0, z=2000}
veafSpawn.spawnUnit(pos, 50, "T-90", nil, "RUSSIA", 0, 270)

-- Spawn a JTAC lasing on code 1688
veafSpawn.spawnUnit(pos, 0, "LUV HMMWV Jeep", nil, "USA", 0, 0, nil, "jtac", false, 1688, veafSpawn.convertLaserToFreq(1688), "fm")

-- Spawn a TACAN beacon on channel 61Y, callsign TKR
veafSpawn.spawnUnit(pos, 0, "TACAN_beacon", nil, "USA", 0, 0, nil, "tacan", false, "TKR", 61, "Y")
```

##### `veafSpawn.spawnGroup(spawnSpot, radius, name, czName, country, alt, hdg, spacing, groupName, silent, hasDest, hiddenOnMFD)`

Spawn predefined group.

**Full signature:** `veafSpawn.spawnGroup(spawnSpot, radius, name, czName, country, alt, hdg, spacing, groupName, silent, hasDest, hiddenOnMFD, job)`

**Parameters:**

- `spawnSpot` (vec3) - Spawn position
- `radius` (number) - Dispersion radius
- `name` (string) - Group alias from the VEAF units catalogue (`veaf-units.yaml`), `"sa6"` for instance
- `czName` (string, optional) - Combat zone
- `country` (string, optional) - Country name (`"USA"`, `"RUSSIA"`…); without it, a country of the red side
- `alt` (number, optional) - Altitude in metres, `0` (the default) on the ground
- `hdg` (number, optional) - Heading
- `spacing` (number, optional) - Unit spacing
- `groupName` (string, optional) - Override group name
- `silent` (boolean, optional) - Suppress messages
- `hasDest` (vec3, optional) - Destination for movement
- `hiddenOnMFD` (boolean, optional) - Hide from MFD
- `job` (table, optional) - Helicopter groups only: what the group does once spawned, `{ task, destination, altitude, speed }`

**Returns:** `string|nil` - Name of the spawned group, or nil on failure

**Example:**
```lua
-- Spawn an SA-6 site from the catalogue
veafSpawn.spawnGroup(pos, 100, "sa6", nil, "RUSSIA", 0, 180, 50)
```

#### Ground Force Spawning

##### `veafSpawn.spawnInfantryGroup(spawnSpot, radius, czName, country, side, heading, spacing, defense, armor, size, silent, hiddenOnMFD)`

Spawn infantry group with parameters.

**Parameters:**

- `spawnSpot` (vec3) - Spawn position
- `radius` (number) - Dispersion radius
- `czName` (string, optional) - Combat zone
- `country` (string, optional) - Country name (`"USA"`, `"RUSSIA"`…); without it, a country of `side`
- `side` (coalition) - Coalition
- `heading` (number, optional) - Formation heading
- `spacing` (number) - Unit spacing (meters)
- `defense` (number) - Defense level 0-5
- `armor` (number) - Armor level 0-5
- `size` (number) - Approximate number of soldiers (drawn between 80 % and 120 % of it), plus one vehicle
- `silent` (boolean, optional) - Suppress messages
- `hiddenOnMFD` (boolean, optional) - Hide from MFD

**Returns:** `string|nil` - Name of the spawned group, or nil on failure

**Example:**
```lua
-- Spawn an infantry section of about eight soldiers
veafSpawn.spawnInfantryGroup(pos, 50, nil, "RUSSIA", coalition.side.RED, 0, 10, 0, 0, 8, false)
```

##### `veafSpawn.spawnArmoredPlatoon(spawnSpot, radius, czName, country, side, heading, spacing, defense, armor, size, silent, hasDest, hiddenOnMFD)`

Spawn armored platoon.

**Parameters:** Same as infantry + `hasDest` for movement; here `size` is the approximate number of vehicles

**Returns:** `string|nil` - Name of the spawned group, or nil on failure

**Example:**
```lua
-- Spawn medium tank platoon
veafSpawn.spawnArmoredPlatoon(pos, 100, nil, "USA", coalition.side.BLUE, 90, 50, 2, 3, 3, false)
```

##### `veafSpawn.spawnAirDefenseBattery(spawnSpot, radius, czName, country, side, heading, spacing, defense, silent, hasDest, hiddenOnMFD)`

Spawn SAM/AAA battery.

**Full signature:** `veafSpawn.spawnAirDefenseBattery(spawnSpot, radius, czName, country, side, heading, spacing, defense, silent, hasDest, hiddenOnMFD, longRange)`

**Parameters:** Similar to armor platoon, plus `longRange` (boolean, optional): a long-range battery (`_spawn longrangesam`) instead of one drawn from `defense`.
Without `country`, the battery takes the country of `side`.

**Returns:** `string|nil` - Name of the spawned group, or nil on failure

**Example:**
```lua
-- Spawn SA-6 battery
veafSpawn.spawnAirDefenseBattery(pos, 200, nil, nil, coalition.side.RED, 0, 75, 4, false)
```

##### `veafSpawn.spawnTransportCompany(spawnSpot, radius, czName, country, side, heading, spacing, defense, size, silent, hasDest, hiddenOnMFD)`

Spawn transport company (trucks, with mobile air defence drawn from `defense`).

**Returns:** `string|nil` - Name of the spawned group, or nil on failure

##### `veafSpawn.spawnFullCombatGroup(spawnSpot, radius, czName, country, side, heading, spacing, defense, armor, size, silent, hiddenOnMFD)`

Spawn one combined arms group: the units of an infantry section, an armored platoon and a transport company, in a single DCS group.

**Returns:** `string|nil` - Name of the spawned group, or nil on failure

#### Convoy System

##### `veafSpawn.spawnConvoy(spawnSpot, name, czName, radius, country, side, heading, spacing, speed, patrol, offroad, destination, defense, size, armor, silent, hiddenOnMFD)`

Spawn vehicle convoy with waypoints.

**Full signature:** `veafSpawn.spawnConvoy(spawnSpot, name, czName, radius, country, side, heading, spacing, speed, patrol, offroad, destination, defense, size, armor, silent, hiddenOnMFD, itinerary, armorTypes)`

**Parameters:**

- `spawnSpot` (vec3) - Starting position
- `name` (string) - Convoy name
- `czName` (string, optional) - Combat zone
- `radius` (number) - Dispersion
- `country` (string, optional) - Country name (`"USA"`, `"RUSSIA"`…); without it, a country of `side`
- `side` (coalition) - Coalition
- `heading` (number, optional) - Initial heading
- `spacing` (number) - Vehicle spacing
- `speed` (number) - Speed (km/h)
- `patrol` (boolean) - Patrol mode (return to start)
- `offroad` (boolean) - Allow offroad movement
- `destination` (string) - Name of a named point (`veafNamedPoints`) or a coordinate string (MGRS, lat/long); a vec3 raises an error
- `defense` (number) - Defense level 0-5
- `size` (number) - Number of trucks
- `armor` (number) - Armor level 0-5
- `silent` (boolean, optional) - Suppress messages
- `hiddenOnMFD` (boolean, optional) - Hide from MFD
- `itinerary` (table, optional) - Ordered list of destinations (same form as `destination`) to follow; defaults to `{ destination }`
- `armorTypes` (table, optional) - Exact list of armoured vehicle types to bring, instead of the platoon drawn from `armor`

**Returns:** `string|false` - Name of the convoy group, or false on failure (no destination, or an unknown one)

**Example:**
```lua
local start = {x=1000, y=0, z=2000}
-- "MY POINT" is a point known to veafNamedPoints
veafSpawn.spawnConvoy(start, "Convoy1", nil, 50, "RUSSIA", coalition.side.RED,
  nil, 25, 40, false, false, "MY POINT", 2, 3, 2, false)
```

##### Convoy Control Functions

**`veafSpawn.stopClosestConvoy(unitName)`**

Stop the nearest convoy to the unit where it stands.

**`veafSpawn.moveClosestConvoy(unitName)`**

Resume the nearest convoy's route after a stop.

**`veafSpawn.markClosestConvoyWithSmoke(unitName)`**

Mark the nearest convoy with white smoke.

**`veafSpawn.markClosestConvoyRouteWithSmoke(unitName)`**

Mark the nearest convoy's route with smoke: green on its starting point, red on the point where it joins the road.

**`veafSpawn.infoOnAllConvoys(unitName)`**

Display info on all active convoys.

**`veafSpawn.cleanupAllConvoys()`**

Destroy all active convoys.

**`veafSpawn.advanceClosestConvoy(unitName)`** and **`veafSpawn.holdClosestConvoy(unitName)`**

Send the nearest convoy on to the next point of its itinerary, or have it wait at the next point.

#### Aircraft Spawning

##### `veafSpawn.spawnCombatAirPatrol(spawnSpot, radius, name, country, altitude, altitudeDelta, hdg, distance, speed, capRadius, skill, silent, hiddenOnMFD)`

Spawn CAP flight with patrol orbit.

**Parameters:**

- `spawnSpot` (vec3) - Spawn position
- `radius` (number) - Dispersion in metres (default 5000)
- `name` (string) - Lua pattern searched in the names of the mission's `veafSpawn-` template groups (own side first); one match is picked at random
- `country` (string, optional) - Country name (`"USA"`, `"RUSSIA"`…); without it, a country of the red side
- `altitude` (number) - Patrol altitude (feet, default 27000)
- `altitudeDelta` (number, optional) - Altitude randomization (feet, default 2000)
- `hdg` (number) - Orbit heading
- `distance` (number) - Length of the race-track leg (nautical miles, 20 by default)
- `speed` (number) - Indicated airspeed (knots)
- `capRadius` (number) - Radius of the defended zone, centred on the middle of the leg (nautical miles, 60 by default)
- `skill` (string) - Skill level
- `silent` (boolean, optional) - Suppress messages
- `hiddenOnMFD` (boolean, optional) - Hide from MFD

**Returns:** `string|nil` - Name of the spawned CAP group, or nil on failure

**Description:**

- Spawns aircraft at position
- Creates racetrack orbit at specified location
- Starts watchdog to monitor and engage targets

**Example:**
```lua
-- Spawn a CAP from a "veafSpawn-F-15C..." template group of the mission
local pos = {x=0, y=0, z=0}
veafSpawn.spawnCombatAirPatrol(pos, 5000, "F-15C", "USA", 25000, 2000,
  90, 20, 450, 60, "Good", false)
```

##### `veafSpawn.spawnAFAC(spawnSpot, name, country, altitude, speed, hdg, frequency, mod, code, immortal, silent, hiddenOnMFD)`

Spawn Airborne Forward Air Controller (AFAC).

**Parameters:**

- `spawnSpot` (vec3) - Spawn position
- `name` (string) - Lua pattern searched in the mission's `veafSpawn-` template groups, as for the CAP (`"mq-9"` by marker)
- `country` (string, optional) - Country name (`"USA"`, `"RUSSIA"`…); without it, a country of the red side
- `altitude` (number) - Orbit altitude (feet); 8000 or less becomes 15000
- `speed` (number) - Speed (knots, default 150)
- `hdg` (number) - Orbit heading
- `frequency` (number|string) - Frequency (MHz) announced for the JTAC by CTLD; the aircraft's own radio is set by the script
- `mod` (string) - `"AM"` or `"FM"` (any case; mandatory)
- `code` (number) - Laser code (e.g., 1688)
- `immortal` (boolean) - Invulnerable flag
- `silent` (boolean, optional) - Suppress messages
- `hiddenOnMFD` (boolean, optional) - Hide from MFD

**Returns:** `string|nil|false` - Name of the spawned AFAC group, or nil/false on failure

**Example:**
```lua
-- Spawn an MQ-9 AFAC from a "veafSpawn-...mq-9..." template group
veafSpawn.spawnAFAC(pos, "mq-9", "USA", 15000, 150, 0, veafSpawn.convertLaserToFreq(1688), "fm", 1688, true, false)
```

##### `veafSpawn.startCapWatchdog(capGroupName, capCoalition, capZone, pTargetsList, pEngagedTargetIds)`

Start CAP engagement watchdog.

**Parameters:**

- `capGroupName` (string) - CAP group name
- `capCoalition` (coalition) - Coalition
- `capZone` (table) - Defended zone `{x, z, radius}` (metres)
- `pTargetsList` (table, optional) - Targets tracked, from the previous pass
- `pEngagedTargetIds` (table, optional) - Targets that already have an `EngageUnit`, from the previous pass

**Returns:** None

**Description:** Monitors area and tasks CAP to engage enemy aircraft.
Targets are ranked by type, distance and aspect; a cold target past `veafSpawn.CAP_COLD_CUTOFF` (40,000 m) is not engaged.
Facing several targets, each aircraft is given its own on its own controller (`veafSpawn.spreadCapTargets`).

##### `veafSpawn.targetAspect(targetPosition, targetVelocity, capPosition)`

Returns `"hot"`, `"flanking"` or `"cold"` from the angle between the target's track and the target → CAP line, on the horizontal plane: up to `veafSpawn.CAP_ASPECT_HOT_MAX` (60°) hot, from `veafSpawn.CAP_ASPECT_COLD_MIN` (120°) cold.
With no readable velocity, `"flanking"`.
Also returns the angle in degrees (nil with no velocity).

##### `veafSpawn.spreadCapTargets(unitNames, targets)`

Spreads the targets (sorted, most important first) over the CAP's aircraft, round-robin.
Returns a table aircraft name → target id, empty with one target or one aircraft.

#### Cargo & Logistics

##### `veafSpawn.spawnCargo(spawnSpot, radius, cargoType, country, weightBias, cargoSmoke, unitName, silent, hiddenOnMFD)`

Spawn CTLD cargo.

**Parameters:**

- `spawnSpot` (vec3) - Spawn position
- `radius` (number) - Dispersion
- `cargoType` (string) - Cargo type: "container", "barrels", "ammo", "fueltank"
- `country` (string, optional) - Country name (`"USA"`, `"RUSSIA"`…); without it, a country of the red side
- `weightBias` (number, optional) - Weight preference, from 0 (lightest) to 6 (heaviest); default 2
- `cargoSmoke` (boolean) - Add smoke marker
- `unitName` (string, optional) - Cargo name
- `silent` (boolean, optional) - Suppress messages
- `hiddenOnMFD` (boolean, optional) - Hide from MFD

**Returns:** `string|nil` - Name of the cargo unit, or nil on failure

**Example:**
```lua
-- Spawn fuel containers
veafSpawn.spawnCargo(pos, 10, "fueltank", "USA", 2, true, "Fuel-1", false)
```

##### `veafSpawn.spawnLogistic(spawnSpot, radius, country, silent, hiddenOnMFD)`

Spawn CTLD logistic unit.

**Returns:** `string|nil` - Name of the logistic unit, or nil on failure

#### FARP & FOB

##### `veafSpawn.spawnFarp(spawnSpot, radius, name, country, farptype, side, hdg, spacing, silent, hiddenOnMFD, noFarpMarkers, code, freq, mod)`

Spawn Forward Arming and Refueling Point (FARP).

**Parameters:**

- `spawnSpot` (vec3) - Position
- `radius` (number) - Dispersion (default 0: the exact spot)
- `name` (string) - FARP name
- `country` (string, optional) - Country name (default `"usa"`)
- `farptype` (string, optional) - `"quad"`, `"single"`, `"pad"` or `"invisible"` (default)
- `side` (coalition) - Coalition (default red)
- `hdg` (number, optional) - Heading
- `spacing` (number) - Unit spacing
- `silent` (boolean, optional) - Suppress messages
- `hiddenOnMFD` (boolean, optional) - Hide from MFD
- `noFarpMarkers` (boolean, optional) - Don't create markers
- `code` (string, optional) - TACAN callsign of the escort
- `freq` (number, optional) - TACAN channel (1-126)
- `mod` (string, optional) - TACAN band (`"X"` or `"Y"`)

**Returns:** `string|nil` - the FARP name, or `nil` when it is refused for want of clear ground for its escort (nothing is created then). With `silent` it is never refused: nobody would read the message

**Example:**
```lua
-- Spawn basic FARP
veafSpawn.spawnFarp(pos, 0, "FARP Alpha", "USA", "invisible", coalition.side.BLUE,
  0, 50, false, false, false, "FRP", 71, "X")
```

##### `veafSpawn.spawnFob(spawnSpot, radius, name, country, fobtype, side, hdg, spacing, silent, hiddenOnMFD)`

Spawn Forward Operating Base (FOB).

**Parameters:** Similar to FARP; `spacing` multiplies the distances between the outpost, its watchtower (20 m) and its beacon (3 m) (default 1), `silent` mutes the message to the coalition, `hiddenOnMFD` hides the outpost and the watchtower from the MFDs

**Returns:** `string|nil` - Name of the FOB (with a unique ` #N` suffix), or nil when CTLD is not available

#### Effects & Markers

##### `veafSpawn.spawnBomb(spawnSpot, radius, shells, power, altitude, altitudedelta, password)`

Create explosion effect.

**Parameters:**

- `spawnSpot` (vec3) - Explosion position
- `radius` (number) - Dispersion
- `shells` (number) - Number of explosions
- `power` (number) - Explosion power (`trigger.action.explosion`), drawn between 31 % and 130 % of it for each shell; capped at 1000 without the right password
- `altitude` (number, optional) - Altitude above sea level (metres); 0 or nil on the ground
- `altitudedelta` (number, optional) - Altitude randomization (metres); mandatory when `altitude` is set
- `password` (string, optional) - Security password

**Returns:** None

**Example:**
```lua
-- Create 5 explosions of power 500 or so
veafSpawn.spawnBomb(pos, 50, 5, 500, 0, 0)
```

##### `veafSpawn.spawnSmoke(spawnSpot, color, radius, shells)`

Add smoke markers.

**Parameters:**

- `spawnSpot` (vec3) - Position
- `color` (number) - A `trigger.smokeColor` value: `Green`, `Red`, `White`, `Orange`, `Blue`
- `radius` (number) - Dispersion
- `shells` (number) - Number of smoke markers

**Returns:** None

**Example:**
```lua
-- Mark position with red smoke
veafSpawn.spawnSmoke(pos, trigger.smokeColor.Red, 0, 1)
```

##### `veafSpawn.spawnSignalFlare(spawnSpot, radius, shells, color)`

Fire signal flare(s).

**Parameters:**

- `spawnSpot` (vec3) - Position
- `radius` (number) - Dispersion
- `shells` (number) - Number of flares
- `color` (number) - A `trigger.flareColor` value: `Red`, `Green`, `White`, `Yellow`

**Returns:** None

##### `veafSpawn.spawnIlluminationFlare(spawnSpot, radius, steps, power, height, heading, distance, speed)`

Create illumination flare pattern.

**Parameters:**

- `spawnSpot` (vec3) - Position
- `radius` (number) - Dispersion
- `steps` (number) - Number of flares in line
- `power` (number) - Flare power
- `height` (number, optional) - Altitude AGL (metres, default 500)
- `heading` (number, optional) - Line heading
- `distance` (number, optional) - Total length of the line (nautical miles), split between the steps; with one step, the flares stay over the spot
- `speed` (number, optional) - Speed (knots), used only without `distance`

**Returns:** None

**Example:**
```lua
-- Create illumination line
veafSpawn.spawnIlluminationFlare(pos, 0, 5, 1000000, 1000, 90, 2)
```

#### Drawing Functions

##### `veafSpawn.drawCircle(point, name, radius, color, fillColor, lineType)`

Draw circle on map.

**Parameters:**

- `point` (vec3) - Center position
- `name` (string) - Drawing name
- `radius` (number) - Circle radius (meters)
- `color` (table|string, optional) - Line color `{r, g, b, a}` (0-1 range) or a color name (`"red"`, `"blue"`…)
- `fillColor` (table, optional) - Fill color
- `lineType` (number, optional) - Line type

**Returns:** None

**Example:**
```lua
-- Draw red circle
veafSpawn.drawCircle(pos, "Zone1", 5000, {1, 0, 0, 1}, {1, 0, 0, 0.3})
```

##### `veafSpawn.drawSquare(point, name, side, color, fillColor, lineType)`

Draw square on map.

**Parameters:**

- `point` (vec3) - Center
- `name` (string) - Drawing name
- `side` (number) - Side length (meters)
- `color` (table, optional) - Line color
- `fillColor` (table, optional) - Fill color
- `lineType` (number, optional) - Line type

**Returns:** None

##### `veafSpawn.eraseDrawing(name)`

Remove drawing from map.

**Parameters:**

- `name` (string) - Drawing name

**Returns:** None

#### Destruction & Teleport

##### `veafSpawn.destroy(spawnSpot, radius, unitName)`

Destroy units in area or specific unit.

**Parameters:**

- `spawnSpot` (vec3) - Position
- `radius` (number) - Search radius in metres (default 150)
- `unitName` (string, optional) - Name of a unit, static or group to destroy; position and radius are then ignored

**Returns:** None

**Example:**
```lua
-- Destroy all units in 500m radius
veafSpawn.destroy(pos, 500)

-- Destroy specific unit
veafSpawn.destroy(pos, 0, "Tank-1")
```

##### `veafSpawn.teleport(spawnSpot, name, silent)`

Teleport group to position.
Refuses a group with a player in it, and says so unless `silent`.

**Parameters:**

- `spawnSpot` (vec3) - Destination
- `name` (string) - Group name
- `silent` (boolean, optional) - Suppress messages

**Returns:** None

**Example:**
```lua
-- Teleport a group to position
veafSpawn.teleport(newPos, "Tank Platoon 1", false)
```

#### JTAC Functions

##### `veafSpawn.JTACAutoLase(groupName, laserCode, radioData)`

Setup auto-lasing JTAC.

**Parameters:**

- `groupName` (string) - JTAC group name
- `laserCode` (number) - Laser code (e.g., 1688)
- `radioData` (table, optional) - JTAC radio announced through CTLD: `freq`, `mod` (default `"FM"`), `name`

**Returns:** None

**Example:**
```lua
veafSpawn.JTACAutoLase("JTAC-1", 1688, {freq=133.0, mod="AM"})
```

##### `veafSpawn.convertLaserToFreq(laser)`

Convert laser code to radio frequency.

**Parameters:**

- `laser` (number) - Laser code (1111–1688, each of the last three digits from 1 to 8)

**Returns:** `string` - Frequency in MHz, or nil if the code cannot be dialed

#### Mission Master Functions

Mission Master provides scriptable mission control.

##### `veafSpawn.missionMasterSetMessagingMode(silent, toGroupId)`

Set message output mode (silent by default: nothing is shown until it is called with `false`).

**Parameters:**

- `silent` (boolean) - Silent mode
- `toGroupId` (number, optional) - Target group ID

**Returns:** None

##### `veafSpawn.missionMasterOutText(message)`

Output Mission Master message.

**Parameters:**

- `message` (string) - Message text

**Returns:** None

##### `veafSpawn.missionMasterAddRunnable(name, code, parameters)`

Add executable command.

**Parameters:**

- `name` (string) - Command name
- `code` (function) - Function to execute; called with `parameters`
- `parameters` (table, optional) - Parameters

**Returns:** None

##### `veafSpawn.missionMasterRun(name)`

Run Mission Master command.

**Parameters:**

- `name` (string) - Command name

**Returns:** None

##### `veafSpawn.missionMasterSetFlag(name, value)`

Set Mission Master flag.

**Parameters:**

- `name` (string) - Flag name
- `value` (number) - Flag value (`trigger.action.setUserFlag`)

**Returns:** None

##### `veafSpawn.missionMasterGetFlag(name)`

Get flag value.

**Parameters:**

- `name` (string) - Flag name

**Returns:** None (the value is shown to the Mission Master)

##### `veafSpawn.missionMasterAddValueToFlag(name, increment)`

Modify flag value.

**Parameters:**

- `name` (string) - Flag name
- `increment` (number) - Value to add

**Returns:** None

#### Utility Functions

##### `veafSpawn.listAllCAP(unitName)`

Display the list of aircraft templates available for CAP (the mission's `veafSpawn-` groups).

**Parameters:**

- `unitName` (string) - Requesting unit name

**Returns:** None

##### `veafSpawn.dumpSpawnablePlanesList(export_path)`

Export spawnable aircraft list to file.

**Parameters:**

- `export_path` (string, optional) - Export directory (default `veaf.config.MISSION_EXPORT_PATH`)

**Returns:** None

##### `veafSpawn.buildRadioMenu()`

Build spawn radio menu.

**Returns:** None

##### `veafSpawn.initialize()`

Initialize spawn module.

**Returns:** None

---

### veafUnits.lua

**Module ID:** `UNITS`

**Purpose:** Unit/group definitions and utilities

#### Constants

```lua
veafUnits.DefaultCellWidth = 10        -- meters
veafUnits.DefaultCellHeight = 10       -- meters
veafUnits.DefaultPathfindingUnitType = "TZ-22_KrAZ"
veafUnits.delayBeforePathfindingFix = 5  -- seconds
```

#### Functions

##### `veafUnits.findDcsUnit(unitType)`

Find DCS unit by type name (case-insensitive).

**Parameters:**

- `unitType` (string) - DCS unit type or name (e.g., "F-16C_50", "M-1 Abrams")

**Returns:** `table` - Unit definition or nil

**Example:**
```lua
local f16 = veafUnits.findDcsUnit("F-16C_50")
if f16 then
  veaf.loggers.get("MYMODULE"):info("Found: %s", f16.description)
end
```

##### `veafUnits.countInfantryAndVehicles(groupname)`

Count infantry and vehicle units in group.

**Parameters:**

- `groupname` (string) - Group name

**Returns:** `number, number` - Vehicle count, Infantry count

##### `veafUnits.processGroup(group)`

Process and validate group definition.

**Parameters:**

- `group` (table) - Group definition table

**Returns:** `table` - Processed group

**Description:** Handles unit positioning, spacing, formation.

---

### veafAssets.lua

**Module ID:** `ASSETS`

**Purpose:** Manage and track mission assets (tankers, AWACS, carriers)

#### Data Structures

##### Asset Definition

```lua
{
  name = "Tanker-1",              -- Group name
  description = "KC-135 Texaco",  -- Display name
  information = "TACAN 61X",      -- Optional info
  disposable = false,             -- Adds a "dispose" command to its menu
  jtac = 1688,                    -- Optional JTAC laser code
  linked = {"AWACS-1"}            -- Respawn these groups too
}
```

#### Functions

##### `veafAssets.respawn(name)`

Respawn asset group.

**Parameters:**

- `name` (string) - Asset name

**Returns:** None

**Description:**

- Respawns asset group
- Respawns all linked groups
- **Repairs its escort's `Escort` task** — the group named `<name> escort`, if there is one. DCS
  invalidates that task as soon as the escorted group is recreated, and the escort then leaves to
  land after about ten minutes. See
  [Escorting an asset](mission-maker/scripts/veafAssets.en.md#escorting-an-asset)
- Starts JTAC if configured

**Example:**
```lua
veafAssets.respawn("Tanker-1")
```

##### `veafAssets.dispose(name)`

Destroy asset.

**Parameters:**

- `name` (string) - Asset name

**Returns:** None

**Example:**
```lua
veafAssets.dispose("AWACS-1")
```

##### `veafAssets.info(parameters)`

Get asset information.

**Parameters:**

- `parameters` (table) - `{ name, unitName }`, positional: the asset name, then the unit that receives the message

**Returns:** None (the text is shown to the unit's group)

**Example:**
```lua
veafAssets.info({ "Tanker-1", "Viper 1-1" })
-- Displays tanker position, TACAN, frequency
```

##### `veafAssets.get(assetName)`

Get asset definition.

**Parameters:**

- `assetName` (string) - Asset name

**Returns:** `table` - Asset definition, or nil

##### `veafAssets.help(unitName)`

Display help text.

**Parameters:**

- `unitName` (string) - Unit to receive help

**Returns:** None

##### `veafAssets.buildRadioMenu()`

Build assets radio menu.

**Returns:** None

##### `veafAssets.buildAssetsDatabase()`

Build asset lookup tables.

**Returns:** None

##### `veafAssets.initialize()`

Initialize assets module.

**Returns:** None

**Description:**

- Builds asset database
- Creates radio menus
- Must be called after assets defined

---

## Mission Systems

### veafCombatMission.lua

**Module ID:** `COMBATMISSION`

**Purpose:** Create and manage combat missions with objectives

#### Constants

```lua
veafCombatMission.SecondsBetweenWatchdogChecks = 30
veafCombatMission.RadioMenuName = "menu.combatmission.root"  -- i18n key of the menu title
veafCombatMission.MinimumSpacingBetweenClones = 300  -- meters
```

#### Classes

##### VeafCombatMissionObjective

Mission objective definition.

**Fields:**

- `name` (string) - Objective name
- `description` (string) - Description text
- `message` (string) - Completion message
- `parameters` (table) - Objective parameters
- `onStartupFunction` (function) - Called when mission starts, with the objective's `parameters`
- `onCheckFunction` (function) - Called periodically with `(mission, parameters)`; returns one of the states below

**States:**
```lua
VeafCombatMissionObjective.FAILED = -1
VeafCombatMissionObjective.SUCCESS = 1
VeafCombatMissionObjective.NOTHING = 0
```

**Methods:**
```lua
obj = VeafCombatMissionObjective:new()
obj:setName(value)
obj:getName()
obj:setDescription(value)
obj:getDescription()
obj:setMessage(value)
obj:getMessage()
obj:setParameters(value)
obj:getParameters()
obj:setOnStartup(value)
obj:getOnStartup()
obj:setOnCheck(value)
obj:getOnCheck()
obj:onStartup(mission)
obj:onCheck(mission)
obj:configureAsTimedObjective(timeInSeconds)
obj:configureAsKillEnemiesObjective(nbKillsToWin, whatsInAKill)
obj:configureAsPreventDestructionOfSceneryObjectsInZone(zones, objects)
```

The first objective that returns `SUCCESS` or `FAILED` ends the whole mission.

**Example:**
```lua
local objective = VeafCombatMissionObjective:new()
objective:setName("Destroy Armor")
objective:setDescription("Destroy all enemy tanks")
objective:setOnStartup(function(parameters)
  -- Spawn enemy tanks
end)
objective:setOnCheck(function(mission)
  -- Check if tanks destroyed
  if allTanksDestroyed() then  -- a function of your own
    return VeafCombatMissionObjective.SUCCESS
  end
  return VeafCombatMissionObjective.NOTHING
end)
```

##### VeafCombatMission

Complete mission definition.

**Fields:**

- `name` (string) - Mission name (technical)
- `friendlyName` (string) - Human-friendly mission name
- `briefing` (string) - Full briefing text
- `secured` (boolean) - Requires security clearance
- `radioMenuEnabled` (boolean) - Show in F10 menu
- `objectives` (table) - Array of objectives
- `elements` (table) - Elements defined in the mission
- `spawnedGroups` (table) - Spawned DCS groups
- `active` (boolean) - Mission is active
- `training` (boolean) - Training mission
- `hidden` (boolean) - No message on activation/deactivation
- `silent` (boolean) - Same as `hidden`, but for a single activation

**Methods:**
```lua
mission = VeafCombatMission:new()
mission:setName(value)
mission:getName()
mission:setFriendlyName(value)
mission:getFriendlyName()
mission:setBriefing(value)
mission:getBriefing()
mission:setSecured(value)
mission:isSecured()
mission:setRadioMenuEnabled(value)
mission:isRadioMenuEnabled()
mission:setActive(value)
mission:isActive()
mission:setTraining(value)
mission:isTraining()
mission:setHidden(value)
mission:isHidden()
mission:setSilent(value)
mission:isSilent()
mission:addObjective(objective)
mission:getObjectives()
mission:addElement(value)
mission:addSpawnedGroup(group)
mission:getRemainingEnemies(whatsInAKill)
mission:getInformation()
mission:initialize()
mission:activate(silent)
mission:desactivate()
```

**Example:**
```lua
local mission = VeafCombatMission:new()
mission:setName("Strike Alpha")
mission:setFriendlyName("Strike Alpha")
mission:setBriefing("Enemy armor advancing on friendly position. Destroy all tanks.")
mission:setRadioMenuEnabled(true)   -- otherwise it is in no menu and no list
mission:addElement(VeafCombatMissionElement:new():setName("Enemy armor"):setGroups({"Enemy armor"}))  -- a group of the mission
mission:addObjective(destroyTanksObjective)

veafCombatMission.AddMission(mission)
```

#### Functions

##### `veafCombatMission.AddMission(mission)`

Register mission.

**Parameters:**

- `mission` (VeafCombatMission) - Mission object

**Returns:** `VeafCombatMission` - The mission, initialized

The groups a mission spawns are its elements, `VeafCombatMissionElement` objects (`setName`, `setGroups`, `setSkill`, `setScale`, `setSpawnRadius`, `setSpawnChance`), added with `mission:addElement`.

##### `veafCombatMission.AddMissionsWithSkillAndScale(mission, includeOriginal, skills, scales)`

Add mission variants with different skill/scale.

**Parameters:**

- `mission` (VeafCombatMission) - Base mission
- `includeOriginal` (boolean) - Include original
- `skills` (table, optional) - Skill levels; default `{"Average", "Good", "High", "Excellent", "Random"}`
- `scales` (table, optional) - Scales, whole numbers: each group is spawned that many times; default `{1, 2, 3, 4}`

**Returns:** `VeafCombatMission` - The base mission

**Description:** Creates one variant per skill × scale pair, named `name/skill/scale` (e.g., "Strike Alpha/Good/2")

**Example:**
```lua
veafCombatMission.AddMissionsWithSkillAndScale(
  baseMission,
  false,
  {"Average", "Good", "High", "Excellent"},
  {1, 2, 3, 4}
)
-- Creates 16 mission variants (4 skills × 4 scales)
```

##### `veafCombatMission.GetMission(name)`

Get mission by name.

**Parameters:**

- `name` (string) - Mission name (any case)

**Returns:** `VeafCombatMission` - Mission object or nil (and an error message to everyone)

##### `veafCombatMission.GetMissionNumber(number)`

Get mission by index.

**Parameters:**

- `number` (number) - Mission index (1-based)

**Returns:** `VeafCombatMission` - Mission object

##### `veafCombatMission.ActivateMission(name, silent, unitName)`

Activate mission.

**Parameters:**

- `name` (string) - Mission name
- `silent` (boolean, optional) - Suppress messages
- `unitName` (string, optional) - Unit to receive messages

**Returns:** None

**Description:**

- Spawns mission elements
- Executes all objective startup functions
- Starts watchdog timer
- Unless silent: tells `unitName` the mission is active, then shows its information (briefing, objectives) to everyone a second later

**Example:**
```lua
veafCombatMission.ActivateMission("Strike Alpha", false, "Viper 1-1")
```

##### `veafCombatMission.ActivateMissionNumber(number, silent)`

Activate mission by index.

**Parameters:**

- `number` (number) - Mission index
- `silent` (boolean, optional) - Suppress messages

**Returns:** None

##### `veafCombatMission.DesactivateMission(name, silent, unitName)`

Deactivate mission.

**Parameters:**

- `name` (string) - Mission name
- `silent` (boolean, optional) - Suppress messages
- `unitName` (string, optional) - Unit to receive messages

**Returns:** None

**Description:**

- Stops mission watchdog
- Destroys spawned groups

##### `veafCombatMission.DesactivateMissionNumber(number, silent)`

Deactivate mission by index.

**Returns:** None

##### `veafCombatMission.GetInformationOnMission(parameters)`

Get mission status.

**Parameters:**

- `parameters` (table) - `{ name, unitName }`, positional: the mission name, then the unit that receives the message (no unit: message to everyone)

**Returns:** None (the text is displayed)

**Example:**
```lua
veafCombatMission.GetInformationOnMission({ "Strike Alpha", "Viper 1-1" })
```

##### `veafCombatMission.CompletionCheck(name)`

Check mission completion status.

**Parameters:**

- `name` (string) - Mission name

**Returns:** None

**Description:** Calls the objective check functions; the first one that returns `FAILED` or `SUCCESS` ends the mission.

##### `veafCombatMission.addCapMission(missionName, missionDescription, missionBriefing, secured, radioMenuEnabled, skills, scales, spawnRadius)`

Create CAP mission helper.

**Parameters:**

- `missionName` (string) - Mission name
- `missionDescription` (string) - Description
- `missionBriefing` (string) - Briefing
- `secured` (boolean, optional) - Security required (default true)
- `radioMenuEnabled` (boolean, optional) - Show in menu (default false)
- `skills` (table, optional) - Skill levels (default `{"Good", "Excellent"}` with a menu)
- `scales` (table, optional) - Scales (default `{1, 2}` with a menu)
- `spawnRadius` (number, optional) - Spawn dispersion in metres (default 20000)

**Returns:** None

**Description:** Helper for creating CAP missions with standard objectives.
The aircraft come from the mission's group named `OnDemand-<missionName>`.

##### `veafCombatMission.listAvailableMissions(unitName)`

Display mission list to player.

**Parameters:**

- `unitName` (string) - Unit to receive list

**Returns:** None

##### `veafCombatMission.listActiveMissions()`

Show active missions.

**Returns:** None

##### `veafCombatMission.help(unitName)`

Display help text.

**Parameters:**

- `unitName` (string) - Unit to receive help

**Returns:** None

##### `veafCombatMission.buildRadioMenu()`

Build missions radio menu.

**Returns:** None

##### `veafCombatMission.executeCommandFromRemote(parameters)`

Execute command from remote API.

**Parameters:**

- `parameters` (table) - `{ pilot, pilotName, unitName, command }`, positional; `command` is `list`, `start <mission> [silent]` or `stop <mission> [silent]`

**Returns:** `boolean` - True if the command was understood

##### `veafCombatMission.dumpMissionsList(export_path)`

Export missions to file.

**Parameters:**

- `export_path` (string, optional) - Export directory

**Returns:** None

##### `veafCombatMission.initialize()`

Initialize module.

**Returns:** None

---

### veafCasMission.lua

**Module ID:** `CASMISSION`

**Purpose:** Create close air support training missions

#### Constants

```lua
veafCasMission.Keyphrase = "_cas"
veafCasMission.SecondsBetweenWatchdogChecks = 15
veafCasMission.SecondsBetweenSmokeRequests = 180
veafCasMission.SecondsBetweenFlareRequests = 120
veafCasMission.RedCasGroupName = "Red CAS Group"
veafCasMission.BlueCasGroupName = "Blue CAS Group"
veafCasMission.RadioMenuName = "menu.casmission.root"  -- i18n key of the menu title
```

#### Unit Type Tables

Units are categorized by coalition, era, and defense level:

```lua
veafCasMission.TRANSPORT_TYPES[side][era][level] = {unit_types}
veafCasMission.ARMOR_TYPES[side][era][level] = {unit_types}
veafCasMission.INFANTRY_IFV_TYPES[side][era][level] = {unit_types}
veafCasMission.INFANTRY_TYPES[side][era] = {unit_types}
```

**Coalition:** `coalition.side.BLUE`, `coalition.side.RED`

**Era:** `veaf.ERA.WW2`, `veaf.ERA.COLD_WAR`, `veaf.ERA.MODERN`

**Level:** `0-5` (0=none, 5=strongest)

#### Functions

##### `veafCasMission.executeCommand(eventPos, eventText, coalition, markId, bypassSecurity)`

Execute CAS mission command.

**Parameters:**

- `eventPos` (vec3) - Spawn position
- `eventText` (string) - Command text
- `coalition` (coalition, optional) - Coalition
- `markId` (number, optional) - Marker ID
- `bypassSecurity` (boolean, optional) - Skip security
- `spawnedGroups` (table, optional) - Receives the spawned group names

**Returns:** `boolean|nil` - Success flag; `false` for an unknown parameter, `nil` when security refuses the command

A marker spawns the mission for the side **opposite** to the one that placed it, unless the text sets `side`.

##### `veafCasMission.markTextAnalysis(text)`

Parse CAS marker text.

**Parameters:**

- `text` (string) - Marker text

**Returns:** `table` - Parsed options, or `nil` if the text is not a `_cas` command

**Options:**
```lua
{
  size = 1-5,              -- Force size (default 1)
  defense = 0-5,           -- Defense level (default 1)
  armor = 0-5,             -- Armor level (default 1)
  spacing = 1-5,           -- Spacing factor, 5 the widest (default 1)
  disperseOnAttack = false|number,  -- false, or the delay in seconds before dispersing (bare "disperse": 15)
  side = coalition         -- Coalition (nil: taken from the marker)
}
```

Marker keywords: `size`, `defense`, `armor`, `spacing`, `side`, `disperse`, `password`.

##### `veafCasMission.generateCasMission(spawnSpot, size, defense, armor, spacing, disperseOnAttack, side, country)`

Generate complete CAS mission.

**Parameters:**

- `spawnSpot` (vec3) - Spawn position
- `size` (number) - Size 1-5
- `defense` (number) - Defense 0-5
- `armor` (number) - Armor 0-5
- `spacing` (number) - Spacing factor, from 1 to 5
- `disperseOnAttack` (false|number) - false, or the delay in seconds before dispersing
- `side` (coalition) - Coalition
- `country` (string, optional) - Country of the targets; without it, a country of `side`

**Returns:** None

**Description:**

- Refuses if a CAS mission is already running: one at a time
- Spawns infantry, armor (if `armor` > 0), air defense (if `defense` > 0) and transport, as one DCS group
- Spawns an MQ-9 AFAC of the other side (laser 1688)
- The mission ends when no vehicle is left (infantry does not count); the smoke and flare marking is in the radio menu

**Example:**
```lua
-- Generate medium difficulty CAS mission
local pos = {x=1000, y=0, z=2000}
veafCasMission.generateCasMission(pos, 3, 3, 3, 1, 15, coalition.side.RED)
```

##### `veafCasMission.smokeCasTargetGroup()`

Add smoke to current CAS target.

**Returns:** None

**Description:** Limited by `SecondsBetweenSmokeRequests` timer.

##### `veafCasMission.flareCasTargetGroup()`

Add flare to current CAS target.

**Returns:** None

**Description:** Limited by `SecondsBetweenFlareRequests` timer.

##### `veafCasMission.smokeReset()`

Make the smoke request available again, and say so to everyone.

**Returns:** None

##### `veafCasMission.flareReset()`

Make the flare request available again, and say so to everyone.

**Returns:** None

##### `veafCasMission.skipCasTarget()`

Skip current target group: destroy it and its AFAC, and stop the mission (secured command in the menu).

**Returns:** None

##### `veafCasMission.reportTargetInformation(unitName)`

Get CAS target info.

**Parameters:**

- `unitName` (string) - Unit to receive report

**Returns:** None

##### `veafCasMission.help(unitName)`

Display CAS help text.

**Parameters:**

- `unitName` (string) - Unit to receive help

**Returns:** None

##### `veafCasMission.buildRadioMenu()`

Build CAS radio menu.

**Returns:** None

##### `veafCasMission.initialize()`

Initialize CAS module.

**Returns:** None

---

## Infrastructure & Services

### veafAirbases.lua

**Module ID:** `AIRBASES`

**Purpose:** Normalized airbase and runway information

#### Classes

##### veafAirbase

Airbase descriptor holding normalized information about a DCS airbase.

**Fields:**

- `Name` (string) - Airbase name
- `DisplayName` (string) - Normalized display name
- `Category` (number) - DCS category (`AIRDROME`, `HELIPAD`, `SHIP`)
- `DcsAirbase` (DCS Airbase) - Underlying DCS airbase object
- `Runways` (table) - Array of `veafAirbaseRunway` objects

**Methods:**
```lua
airbase = veafAirbase:create(dcsAirbase)
airbase:getRunwayInService(iWindDirectionTrue)        -- Best runway end facing the wind
airbase:getRunwayInServiceString(iWindDirectionTrue)  -- In-service runway number ("02")
airbase:toString()
```

##### veafAirbaseRunway

Runway descriptor holding normalized information about a DCS airbase runway.

Each object is an indexed table of the two runway ends (`[1]` and `[2]`), each having:

- `Number` (number) - Runway number (1-36)
- `Heading` (number) - True heading of the end (degrees)

**Methods:**
```lua
runway = veafAirbaseRunway:create(dcsAirbase, dcsRunway, sOwnName)  -- nil for a closed runway
runway:toString()
```

#### Functions

##### `veafAirbases.initialize(bReset)`

Initialize airbase database.

**Parameters:**

- `bReset` (boolean, optional) - Force rebuild database

**Returns:** None

##### `veafAirbases.getAirbaseByName(sAirbaseName)`

Get airbase by name.

**Parameters:**

- `sAirbaseName` (string) - Airbase name

**Returns:** `veafAirbase` - Airbase object or nil

**Example:**
```lua
local kutaisi = veafAirbases.getAirbaseByName("Kutaisi")
if kutaisi then
  veaf.loggers.get("AIRBASES"):info("Kutaisi has %d runways", #kutaisi.Runways)
  veaf.loggers.get("AIRBASES"):info("Airbase: %s", kutaisi:toString())
end
```

##### `veafAirbases.getAirbaseFromDcsAirbase(dcsAirbase)`

Convert DCS airbase to `veafAirbase` object.

**Parameters:**

- `dcsAirbase` (DCS Airbase) - DCS airbase object

**Returns:** `veafAirbase` - VEAF airbase object

##### `veafAirbases.getNearestAirbaseList(dcsUnit, iCount)`

Get nearest airbases to unit.

**Parameters:**

- `dcsUnit` (DCS Unit) - Unit object
- `iCount` (number, optional) - Number of results (default 1)

**Returns:** `table` - Array of `{veafAirbase, distance}` pairs sorted by ascending distance

**Example:**
```lua
local unit = Unit.getByName("Viper 1-1")
local nearestBases = veafAirbases.getNearestAirbaseList(unit, 3)
for i, pair in ipairs(nearestBases) do
  local airbase = pair[1]
  local distance = pair[2]
  veaf.loggers.get("AIRBASES"):info("%d. %s (%dm)", i, airbase.Name, distance)
end
```

##### `veafAirbases.getNearestAirbase(dcsUnit)`

Get single nearest airbase.

**Parameters:**

- `dcsUnit` (DCS Unit) - Unit object

**Returns:** `veafAirbase` - Nearest airbase, or nil

**Example:**
```lua
local unit = Unit.getByName("Viper 1-1")
local nearest = veafAirbases.getNearestAirbase(unit)
if nearest then
  veaf.outTextForUnit("Viper 1-1",
    string.format("Nearest airbase: %s", nearest.Name), 10)
end
```

##### `veafAirbases.getAtcFrequencies(veafAirbase)`

Tower frequencies (MHz) and TACAN DCS gives the airfield, read from `veafAirfieldFrequencies` (a table shipped with the scripts, since the mission scripts have no API to ask DCS for them).

**Parameters:**

- `veafAirbase` (veafAirbase) - Airbase

**Returns:** `table|nil` - `{ uhf?, vhf?, fm?, tacan? }`, or `nil` for a carrier, a FARP or an airfield the table lacks

##### `veafAirbases.getMissionChannel(veafAirbase)`

The channel the mission's radio plan gives the airfield (`bases` collection of `src/presets.yaml`), written by the build into `veaf-config.lua`.

**Parameters:**

- `veafAirbase` (veafAirbase) - Airbase

**Returns:** `table|nil` - `{ alias, title, uhf?, vhf?, fm? }`, or `nil` when the mission has none

---

### veafCarrierOperations.lua

**Module ID:** `CARRIER`

**Purpose:** Manage aircraft carrier operations

#### Functions

##### `veafCarrierOperations.startCarrierOperations(parameters)`

Start carrier recovery operations.

**Parameters:**

- `parameters` (table) - `{ {groupName, duration}, userUnitName }`, positional: the carrier group and the operations duration (minutes), then the unit that receives the message

**Returns:** None

**Description:**

- Turns carrier into wind
- Maintains position for recovery
- Reports wind direction and ATC info

**Example:**
```lua
veafCarrierOperations.startCarrierOperations({ { "CVN-73", 60 }, "Hornet 1-1" })
```

##### `veafCarrierOperations.continueCarrierOperations(groupName, userUnitName)`

Continue carrier operations.

**Parameters:**

- `groupName` (string) - Carrier group name
- `userUnitName` (string, optional) - User unit

**Returns:** None

##### `veafCarrierOperations.stopCarrierOperations(parameters)`

Stop carrier operations.

**Parameters:**

- `parameters` (table) - `{ groupName, userUnitName }`, positional

**Returns:** None

**Description:** Returns carrier to normal navigation.

##### `veafCarrierOperations.getAtcForCarrierOperations(groupName, skipNavigationData)`

Get carrier ATC data.

**Parameters:**

- `groupName` (string) - Carrier group name
- `skipNavigationData` (boolean, optional) - Skip nav info

**Returns:** `string` - ATC information text

**Content:** the operations status, then the `  - ATC : `, `  - TACAN : `, `  - ICLS : ` and `  - LINK 4 : ` lines when the carrier has them.
Then the BRC, the navigation (unless `skipNavigationData`) and the weather at deck level.
The sentences come from the `carrier.atc_*` i18n keys: the text follows the mission's language.

##### `veafCarrierOperations.atcForCarrierOperations(parameters)`

Get ATC for carrier (with output).

**Parameters:**

- `parameters` (table) - `{ groupName, unitName }`, positional: the carrier group, then the unit that receives the message

**Returns:** None

##### `veafCarrierOperations.listAvailableCarriers(forGroup)`

Display available carriers.

**Parameters:**

- `forGroup` (number, optional) - ID of the group receiving the list; without it, message to everyone

**Returns:** None

##### `veafCarrierOperations.executeCommandFromRemote(parameters)`

Execute from remote API (module name `carrier`).

**Parameters:**

- `parameters` (table) - `{ pilot, pilotName, unitName, command }`, positional; `command` is `list`, `start <carrier> [minutes]`, `stop <carrier>` or `atc <carrier>`; `start` without minutes runs air operations for 45 minutes

**Returns:** `boolean` - True if the command was understood

##### `veafCarrierOperations.initializeCarrierGroups()`

Initialize carrier groups.

**Returns:** None

##### `veafCarrierOperations.buildRadioMenu()`

Build carrier radio menu.

**Returns:** None

##### `veafCarrierOperations.initialize()`

Initialize carrier operations module.

**Full signature:** `veafCarrierOperations.initialize(includeRadioMenu, runOperationsScheduler)`

- `includeRadioMenu` (boolean, optional) - `false` does not build the radio menu
- `runOperationsScheduler` (boolean, optional) - `false` does not start the 60 s operations loop, for a mission that drives its carriers itself

**Returns:** None

---

## Communication & Control

### veafRadio.lua

**Module ID:** `RADIO`

**Purpose:** Manage F10 radio menus and communications

#### Constants

```lua
veafRadio.RadioMenuName = "menu.radio.root"  -- i18n key of the menu title
veafRadio.Keyphrase = "_radio"
veafRadio.BEACONS_SCHEDULE = 5  -- seconds
veafRadio.USAGE_ForAll = 0
veafRadio.USAGE_ForGroup = 1
veafRadio.USAGE_ForUnit = 2
```

#### Functions

##### `veafRadio.addSubMenu(title, parentMenu, coalitionSide)`

Add submenu to radio.

**Parameters:**

- `title` (string) - Submenu title
- `parentMenu` (menu, optional) - Parent menu (nil = root VEAF menu)
- `coalitionSide` (number, optional) - `coalition.side.RED` / `coalition.side.BLUE`: the submenu
  **and everything under it** is only shown to that coalition (`nil` = everyone). The side is
  inherited by child submenus, commands and pagination pages; a `USAGE_ForGroup` command is only
  attached for groups of that side.

**Returns:** `menu` - Submenu object

**Example:**
```lua
local assetsMenu = veafRadio.addSubMenu("Assets")
local tankersMenu = veafRadio.addSubMenu("Tankers", assetsMenu)
```

##### `veafRadio.addRootMenu(i18nKey, coalitionSide, rankKey)`

Adds a menu at the root of the VEAF menu, named after its i18n key and placed by `veafRadio.ROOT_MENU_ORDER`: the same order in every language (campaign, combat zones, weather, assets first; CAS MISSION last). A menu whose key the list does not name sorts after the ranked ones, alphabetically.

**Parameters:**

- `i18nKey` (string) — i18n key of the menu title (`"menu.weather.root"`…)
- `coalitionSide` (number, optional) — as for `addSubMenu`
- `rankKey` (string, optional) — Key that gives the menu its place when `i18nKey` is a name the mission chose (`radio_menu_name`): the renamed menu keeps its place

**Returns:** `menu` — Submenu object

**Example:**
```lua
veafWeather.rootPath = veafRadio.addRootMenu("menu.weather.root")
```

##### `veafRadio.addCommandToSubmenu(text, menu, callback, parameters, usage)`

Add command to submenu.

**Parameters:**

- `text` (string) - Command text
- `menu` (menu) - Target menu
- `callback` (function) - Callback function
- `parameters` (any, optional) - Parameters passed to callback
- `usage` (number, optional) - Usage type: `USAGE_ForAll`, `USAGE_ForGroup`, `USAGE_ForUnit`

**Returns:** None

**Callback Signature:**
```lua
function callback(parameters)
  -- parameters: value passed to addCommandToSubmenu
end
```

**Example:**
```lua
local menu = veafRadio.addSubMenu("Test")
veafRadio.addCommandToSubmenu("Say Hello", menu, function(params)
  veaf.loggers.get("MYMODULE"):info("Hello from %s!", params.unitName)
end, {unitName = "Player"}, veafRadio.USAGE_ForAll)
```

##### `veafRadio.addSecuredCommandToSubmenu(text, menu, callback, parameters, usage)`

Add security-protected command.

**Parameters:** Same as `addCommandToSubmenu`

**Returns:** None

**Description:** The command shows for everyone; on click, it is refused if the user lacks the required security level.

##### `veafRadio.executeCommand(eventPos, eventText, eventCoalition, bypassSecurity)`

Execute radio command from marker.

**Parameters:**

- `eventPos` (vec3) - Command position
- `eventText` (string) - Command text
- `eventCoalition` (coalition) - Coalition
- `bypassSecurity` (boolean, optional) - Skip security check

**Returns:** `boolean` - Success flag

**Supported Commands:**

- `_radio transmit` - Transmit via SRS
- `_radio play` - Play an MP3 via SRS

##### `veafRadio.markTextAnalysis(text)`

Parse radio marker text.

**Parameters:**

- `text` (string) - Marker text

**Returns:** `table` - Parsed options, or `nil` if the text is not a `_radio` command

**Options:**
```lua
{
  transmit = boolean,      -- Transmit message
  playmp3 = boolean,       -- Play MP3 file
  message = string,        -- Message text
  frequencies = string,    -- Comma-separated frequencies in MHz (default "251")
  modulations = string,    -- Comma-separated "AM"/"FM" (default "AM")
  name = string,           -- Transmission name (default "SRS")
  path = string,           -- MP3 file path
  quiet = boolean          -- Suppress confirmation
}
```

##### `veafRadio.transmitMessage(message, frequencies, modulations, name, coalition, position, quiet, voice)`

Transmit message via SRS.

**Parameters:**

- `message` (string) - Message text (TTS)
- `frequencies` (string) - Frequencies in MHz, comma-separated: `"251.0,305.0"`
- `modulations` (string) - Modulations, one per frequency or one for all: `"AM,FM"`
- `name` (string) - Transmission name/callsign
- `coalition` (coalition, optional) - Coalition
- `position` (vec3, optional) - Transmission origin
- `quiet` (boolean, optional) - Suppress confirmation
- `voice` (string, optional) - Name of a voice of the VEAF SRS gateway; no effect with `DCS-SR-ExternalAudio.exe`

**Returns:** None

**Description:** On a server run by DCSServerBot (`dcsbot.sendBotTable` exists), the message goes to the bot's `srsgateway` plugin, which hands it to the VEAF SRS gateway; `DCS-SR-ExternalAudio.exe` is not started.
Without the bot, or with `veafRadio.SRS_VIA_DCSSERVERBOT = false`, the mission starts the exe as before ([Make the mission speak](mission-maker/scripts/veafGroundAI.en.md#srs-voice)).

**Example:**
```lua
veafRadio.transmitMessage(
  "All aircraft, return to base",
  "251.0,305.0",
  "AM,AM",
  "Tower",
  coalition.side.BLUE,
  airbasePos,
  false
)
```

##### `veafRadio.playToRadio(path, frequencies, modulations, name, coalition, position, quiet)`

Play MP3 file via SRS.

**Parameters:**

- `path` (string) - MP3 or OGG file path; with DCSServerBot, the file must be in a folder the `srsgateway` plugin allows
- Other parameters same as `transmitMessage`, without `voice`

**Returns:** None

**Example:**
```lua
veafRadio.playToRadio(
  "D:\\Sounds\\airraid.mp3",
  "305.0",
  "AM",
  "Alert",
  coalition.side.BLUE,
  nil,
  false
)
```

##### `veafRadio.refreshRadioMenu()`

Rebuild radio menu (delayed).

**Full signature:** `veafRadio.refreshRadioMenu(dontDelay)` — with `dontDelay` set to `true`, the rebuild is immediate.

**Returns:** None

**Description:** Schedules menu rebuild after delay to prevent conflicts.
The rebuild only touches what changed in DCS: an unchanged entry keeps its place, a new entry is added at the end of its menu.
DCS gives a removed entry's id to the next one created, and a player whose F10 menu stayed open would fire that one (`f10-menu-entry-id-is-recycled` in the DCS runtime traps).

##### `veafRadio.addPaginatedRadioElements(menu, buildFunction, elements, sortKey, sortField)`

Add paginated elements to menu.

**Parameters:**

**Actual signature:** `veafRadio.addPaginatedRadioElements(radioMenu, addCommandToSubmenuMethod, elements, titleAttribute, sortAttribute)`

- `radioMenu` (menu) - Target menu
- `addCommandToSubmenuMethod` (function) - Mandatory: function called to add each element to the menu
- `elements` (table) - Elements, keyed by name
- `titleAttribute` (string, optional) - Field holding the element's title; default `"title"`
- `sortAttribute` (string, optional) - Sort field; default `"sort"`, falling back to the element's name

**Returns:** None

**Description:** A page holds 9 items and a "next page" entry; there is no "previous page" entry.

##### `veafRadio.onBirthEvent(event)`

Handle unit birth (add to radio menu).

**Parameters:**

- `event` (table) - Birth event

**Returns:** None

**Description:** Automatically adds human units to radio menu.

##### `veafRadio.initialize()`

Initialize radio module.

**Full signature:** `veafRadio.initialize(skipHelpMenus, dontCreateMenus)`

**Returns:** None

---

### veafRadioPresets.lua

Sends DCSServerBot the named channels of the mission's radio plan (Magic, Texaco, the flights, the airfields), for the VEAF website's radio.
The build writes the list into `veaf-config.lua` (`veafRadioPresets.Plan`) and starts the module; nothing to declare in `mission.yaml`.
Without DCSServerBot in the mission (no `dcsbot` table), nothing is sent and nothing breaks.

##### `veafRadioPresets.Plan`

The channels: `{ side, kind, name, title, freq, mod }` each (`freq` in MHz, `mod` `"AM"` or `"FM"`), written by the build from `src/presets.yaml` ([Radio presets](mission-maker/concepts/radio-presets.en.md#website)).

##### `veafRadioPresets.send()`

Sends the whole list to the bot (command `radioPresets`, with `seq`, the mission's counter, and `theatre`).
The bot also calls it when it reconnects to a running mission (`radioPresetsRequest`).

**Returns:** `true` when the list went out; `false` without a channel or without the bot

##### `veafRadioPresets.initialize()`

First send `FIRST_SEND_SECONDS` (1 s, in mission time: it stops while the server is paused) after the start, then every `RETRY_SECONDS` (30 s) while the bot is not there, `MAX_TRIES` (10) times at most.

**Returns:** None

---

## Support Systems

### veafWeather.lua

**Module ID:** `WEATHER`

**Purpose:** Dynamic weather system

#### Functions

##### `veafWeatherData.getWeatherString(vec3, dcsElementName, unitSystem, iSurfaceAltitudeMeters)`

Builds the full textual weather report at a given position.

**Parameters:**

- `vec3` (vec3) - Position
- `dcsElementName` (string) - DCS element name (used to infer the default unit system)
- `unitSystem` (optional) - Unit system (defaults to the one inferred from the element type)
- `iSurfaceAltitudeMeters` (number, optional) - Surface altitude in meters

**Returns:** `string` - The weather report

##### `veafWeather.getWind(vec3, iAltitudeMeters, bTurbulence)`

Computes the wind at a position and altitude.

**Parameters:**

- `vec3` (vec3) - Position
- `iAltitudeMeters` (number) - Altitude in meters
- `bTurbulence` (boolean, optional) - Include turbulence (defaults to `false`)

**Returns:** `number, number` - Direction (degrees, "where the wind comes from", `[1, 360]`) and speed (m/s)

##### `veafWeather.messageWeatherAtClosestPoint(unitName, forUnit)`

Displays the weather report for the named point closest to the unit.

**Parameters:**

- `unitName` (string) - Unit name
- `forUnit` (boolean) - If `true`, displays to the pilot only; otherwise to the group

##### `veafWeather.messageAtcClosestAirbase(unitName, forUnit)`

Displays the ATC (ATIS) report for the airbase closest to the unit.

**Parameters:**

- `unitName` (string) - Unit name
- `forUnit` (boolean) - If `true`, displays to the pilot only; otherwise to the group

##### `veafWeather.messageAtcAndWeather(unitName, forUnit)`

Displays the ATC report followed by the weather report.

**Parameters:**

- `unitName` (string) - Unit name
- `forUnit` (boolean) - If `true`, displays to the pilot only; otherwise to the group

##### `veafWeather.createStaticFog(name, thickness, visibility, density)`

Creates a static fog object.

**Parameters:**

- `name` (string) - Fog name
- `thickness` (number) - Thickness (meters)
- `visibility` (number) - Visibility (meters)
- `density` (string) - Density label: `"heavy"`, `"medium"`, `"medium_low"`, `"sparse"`, `"sparse_low"` or `"no"` (i18n key `weather.fog_density.*`, shown in the messages)

**Returns:** A fog object

##### `veafWeather.createDynamicFog(name, baseFactor, notAnimated, density)`

Creates a dynamic fog object.

**Parameters:**

- `name` (string) - Fog name
- `baseFactor` (number) - Dynamic fog base factor
- `notAnimated` (boolean, optional) - If `true`, the fog is not animated
- `density` (string) - Density label, as for `createStaticFog`

**Returns:** A fog object

##### `veafWeather.createAnimatedFog(name, minutes, thickness, visibility, density)`

Creates a fog object animated over a given duration.

**Parameters:**

- `name` (string) - Fog name
- `minutes` (number) - Animation duration (minutes)
- `thickness` (number) - Thickness (meters)
- `visibility` (number) - Visibility (meters)
- `density` (string) - Density label, as for `createStaticFog`

**Returns:** A fog object

##### `veafWeather.setAndActivateFog(fogObject)`

Disables the existing fog (if any) then activates the supplied fog object.

**Parameters:**

- `fogObject` - A fog object (created via the `create*Fog` functions or a `veafWeather.FOG_*` constant)

**Returns:** The activated fog object

**Predefined fog constants:** `veafWeather.FOG_DYNAMIC_HEAVY`, `FOG_DYNAMIC_MEDIUM`, `FOG_DYNAMIC_SPARSE`, `FOG_STATIC_HEAVY`, `FOG_STATIC_MEDIUM`, `FOG_STATIC_MEDIUM_LOW`, `FOG_STATIC_SPARSE`, `FOG_STATIC_SPARSE_LOW`, `FOG_STATIC_NO`.

---

### veafTime.lua

**Module ID:** `TIME`

**Purpose:** Mission time management

> Read-only module: it **computes** date and time information from the mission
> time, it never sets the mission time or date.

#### Functions

##### `veafTime.getMissionDateTime(iAbsTime)`

Computes the mission date and time matching an absolute time (handles day, month
and year rollover).

**Parameters:**

- `iAbsTime` (number, optional) - Absolute time (defaults to `timer.getAbsTime()`)

**Returns:** `table` - `{ year, month, day, yday, hour, min, sec }`

##### `veafTime.absTimeToStringTime(iAbsTime, bWithSeconds)`

Formats an absolute time into a time string.

**Parameters:**

- `iAbsTime` (number) - Absolute time
- `bWithSeconds` (boolean, optional) - Include seconds

**Returns:** `string`

##### `veafTime.toZulu(dateTime, nOffsetHours)`

Converts a local date/time to Zulu time (UTC).

**Parameters:**

- `dateTime` (table) - Date/time (format of `getMissionDateTime`)
- `nOffsetHours` (number, optional) - Timezone offset (defaults to the one inferred from `getTimezone`)

**Returns:** `table` - Date/time in Zulu

##### `veafTime.getSunTimesZulu(vec3, iAbsTime)`

Computes the sunrise and sunset times (in Zulu) for a position.

**Parameters:**

- `vec3` (vec3) - Position
- `iAbsTime` (number) - Absolute time

**Returns:** The sunrise and sunset times

##### `veafTime.determineSeason(month, latitude)`

Determines the season from the month and latitude (handles both hemispheres).

**Parameters:**

- `month` (number) - Month (1-12)
- `latitude` (number, optional) - Latitude (northern hemisphere if `nil` or `>= 0`)

**Returns:** `string` - Season ("spring", "summer", "autumn", "winter")

> Other available functions: `getMissionAbsTime`, `absTimeToDateTime`,
> `toStringDate` / `absTimeToStringDate`, `toStringTime`, `toStringDateTime` /
> `absTimeToStringDateTime`, `getTimezone`, `toLocal`, `getSunTimesLocal`,
> `isAeronauticalNight`.

---

## Data & Database

### dcsUnits.lua

**Module ID:** `DCSUNITS`

The data comes from a DCS datamine; its reference is in `dcsUnits.Version` (for example `datamine-583a4df0`).

**Purpose:** Complete DCS unit database

> This module exposes no functions: it only provides data tables.

#### Data Structures

##### `dcsUnits.DcsUnitsDatabase`

Raw DCS units database, keyed by DCS type id.

Schema of each entry:
```lua
{
  type = ".Ammunition depot",      -- DCS type id (table key)
  name = "Ammunition depot",       -- Human-readable name
  kind = "static",                 -- Kind: "air", "infantry", "naval", "static" or "vehicle"
  category = "Warehouse",          -- DCS category
  description = "Ammunition depot", -- Description
  attribute = {},                  -- DCS attributes table
}
```

##### `dcsUnits.NavalStatics`

Set (table of booleans) of static names considered naval:

```lua
dcsUnits.NavalStatics = {
  ["Gas platform"] = true,
  ["M1 barrage balloon"] = true,
  ["Oil platform"] = true,
  ["Oil rig"] = true,
  ["Orca"] = true,
  ["offshore WindTurbine"] = true,
  ["offshore WindTurbine2"] = true,
}
```

> See also [dcs-data.md](developer/dcs-data.en.md) for the detailed schema description.

---

### dcsDataExport.lua

**Module ID:** `DCSEXPORT`

**Purpose:** DCS data export script, to be run in the mission editor

#### Description

This is not a library: the script exposes **no public function**. It is meant to
be loaded (`dofile`) at the end of `DCS World\MissionEditor\modules\me_mission.lua`.
On load it defines the global `DcsDataExport` table (internal logging and
serialization helpers) then immediately runs the export: it writes the units
database (`db.Units.lua`) and calls `browseUnits(...)` for each unit category
(Animal, Cargo, Vehicle, Effect, Fortification, GrassAirfield, GroundObject,
Helicopter, Heliport, Personnel, Plane, Ship, Warehouse).

The output directory is set by the local `export_path` variable (defaults to `.\`,
the current directory).

**Returns:** None

---

## Appendix

### Common Patterns

#### Creating a Spawn Command

```lua
-- Via marker
local pos = {x=1000, y=0, z=2000}
veafSpawn.executeCommand(pos, "_spawn group, name sa6, hdg 270", coalition.side.BLUE)

-- Via interpreter (in unit name)
veafInterpreter.executeCommandOnUnit("SpawnTrigger1", "_spawn group, name sa6")

-- Programmatically
veafSpawn.spawnUnit(pos, 50, "T-90", nil, "RUSSIA", 0, 270)
```

#### Listening to Events

```lua
-- Register callback
veafEventHandler.addCallback("myHandler", {"S_EVENT_TAKEOFF", "S_EVENT_LAND"},
  function(event)
    if event.initiator then
      veaf.loggers.get("MYMODULE"):info("%s - %s", event.type.name, event.initiator.unitName)
    end
  end
)
```

#### Creating a Mission

```lua
-- Define objective
local objective = VeafCombatMissionObjective:new()
objective:setName("Destroy Tanks")
objective:setOnStartup(function(parameters)
  -- Spawn tanks
  local spawnPos = veafGeo.zoneToVec3("TargetZone")
  veafSpawn.spawnArmoredPlatoon(spawnPos, 100, nil, "RUSSIA",
    coalition.side.RED, 0, 50, 2, 3, 3, true)
end)
objective:setOnCheck(function(mission)
  -- Check completion
  if allTanksDestroyed() then  -- a function of your own
    return VeafCombatMissionObjective.SUCCESS
  end
  return VeafCombatMissionObjective.NOTHING
end)

-- Define mission
local mission = VeafCombatMission:new()
mission:setName("Tank Hunt")
mission:setFriendlyName("Tank Hunt")
mission:setBriefing("Destroy enemy armor")
mission:setRadioMenuEnabled(true)  -- activated from the radio menu
mission:addObjective(objective)

-- Register
veafCombatMission.AddMission(mission)
```

#### Building Radio Menus

```lua
-- Create submenu
local myMenu = veafRadio.addSubMenu("My Commands")

-- Add command
veafRadio.addCommandToSubmenu("Do Something", myMenu, function(params)
  veaf.loggers.get("MYMODULE"):info("Command executed!")
  veaf.outTextForUnit(params.unitName, "Done!", 5)
end, {unitName = "Viper 1-1"}, veafRadio.USAGE_ForAll)
```

### Security Best Practices

1. **Use veafSecurity for sensitive commands**
2. **Validate coalition before spawning**
3. **Use bypassSecurity only when necessary**
4. **Check user permissions via radio menus**

### Performance Optimization

1. **Disable unused events:** `veafEventHandler.setEventEnabled("S_EVENT_SHOOTING_START", false)`
2. **Use delayed callbacks for expensive operations**
3. **Limit spawn counts and areas**
4. **Clean up inactive groups regularly**

### Debugging Tips

1. **Enable trace logging:** `logLevel: trace` under the module in `mission.yaml`, or `veaf.loggers.get(veafSpawn.Id):setModuleLevel("trace")` at runtime
2. **Use logger markers:** `veaf.loggers.get("MYMODULE"):marker(id, "Debug", "Position", pos)` (drawn only at trace level)
3. **Export data for analysis:** `veaf.exportAsJson(data, "debug", true, "debug.json")`
4. **Check event handlers:** Verify callbacks registered correctly

---

## Version History

The changes are listed release by release in the [changelog](https://github.com/VEAF/VEAF-Mission-Creation-Tools/blob/develop/CHANGELOG.md).

---

## Credits

**VEAF Project:** https://www.veaf.org

**Repository:** https://github.com/VEAF/VEAF-Mission-Creation-Tools

**Documentation:** https://veaf.github.io/documentation/

**Lead Developer:** Zip (davidp57)

---

**Document Version:** 1.0

**Last Updated:** June 2026

**Generated for:** VEAF Mission Creation Tools v6.5.25
