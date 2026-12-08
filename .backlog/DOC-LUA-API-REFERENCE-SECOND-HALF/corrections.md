# LUA_API_REFERENCE — seconde moitié (ligne 1392 à la fin) : corrections restantes

Worktree : `D:\dev\_VEAF\VEAF-Mission-Creation-Tools\.claude\worktrees\docs-review-6430\doc\`.
FR = `LUA_API_REFERENCE.md`, EN = `LUA_API_REFERENCE.en.md`.
Les numéros de ligne sont indicatifs (relevés le 2026-12-08, l'autre agent édite le début du fichier) : se fier aux textes.
Chaque bloc « ancien » est le texte exact à passer en `old_string` ; « nouveau » est le `new_string`.
Les blocs sont entourés de fences à quatre accents graves : ne copier que leur contenu.
Règles rappelées : ne renommer aucun titre `#####` ; ne pas toucher le pied « v6.5.25 » ni les lignes Version / Dernière mise à jour de l'en-tête.

---

## Partie 1 — corrections déjà faites en FR, à reporter en EN (19)

### 1.1 veafEventHandler — Event Types (EN ~1563)

Ancien :

````
veafEventHandler.EVENTS = {
  [0] = "S_EVENT_INVALID",
  [1] = "S_EVENT_SHOT",
  [2] = "S_EVENT_HIT",
  [3] = "S_EVENT_TAKEOFF",
  [4] = "S_EVENT_LAND",
  [5] = "S_EVENT_CRASH",
  [6] = "S_EVENT_EJECTION",
  [7] = "S_EVENT_REFUELING",
  [8] = "S_EVENT_DEAD",
  [9] = "S_EVENT_PILOT_DEAD",
  [10] = "S_EVENT_BASE_CAPTURED",
  [11] = "S_EVENT_MISSION_START",
  [12] = "S_EVENT_MISSION_END",
  [13] = "S_EVENT_TOOK_CONTROL",
  [14] = "S_EVENT_REFUELING_STOP",
  [15] = "S_EVENT_BIRTH",
  [16] = "S_EVENT_HUMAN_FAILURE",
  [17] = "S_EVENT_DETAILED_FAILURE",
  [18] = "S_EVENT_ENGINE_STARTUP",
  [19] = "S_EVENT_ENGINE_SHUTDOWN",
  [20] = "S_EVENT_PLAYER_ENTER_UNIT",
  [21] = "S_EVENT_PLAYER_LEAVE_UNIT",
  [22] = "S_EVENT_PLAYER_COMMENT",
  [23] = "S_EVENT_SHOOTING_START",
  [24] = "S_EVENT_SHOOTING_END",
  [25] = "S_EVENT_MARK_ADDED",
  [26] = "S_EVENT_MARK_CHANGE",
  [27] = "S_EVENT_MARK_REMOVED",
  [28] = "S_EVENT_KILL",
  [29] = "S_EVENT_SCORE",
  [30] = "S_EVENT_UNIT_LOST",
  [31] = "S_EVENT_LANDING_AFTER_EJECTION",
  [32] = "S_EVENT_PARATROOPER_LENDING",
  [33] = "S_EVENT_DISCARD_CHAIR_AFTER_EJECTION",
  [34] = "S_EVENT_WEAPON_ADD",
  [35] = "S_EVENT_TRIGGER_ZONE",
  -- ... up to event 61
}
```
````

Nouveau :

````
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
````

### 1.2 `veaf.logger` → `veaf.loggers.get("MYMODULE")` (11 lignes EN)

Remplacer `veaf.logger:` par `veaf.loggers.get("MYMODULE"):` sur ces lignes EN (toutes dans la plage ; `replace_all` sur `veaf.logger:` est sûr seulement si l'autre agent a déjà traité les lignes 534 et 684 du début du fichier) :

````
  veaf.logger:info("Event: %s", event.type.name)
      veaf.logger:info("Unit spawned: %s", event.initiator.unitName)
  veaf.logger:info("Unit %s is at %.0f%% health",
    veaf.logger:info("%s killed %s (total kills: %d)",
      veaf.logger:info("Spawn marker at %s", veaf.vecToString(pos))
    veaf.logger:warn("Unauthorized marker from coalition %d", event.coalition)
  veaf.logger:info("Command executed successfully")
  veaf.logger:info("Found: %s", f16.displayName)
  veaf.logger:info("Hello from %s!", params.unitName)
      veaf.logger:info("%s - %s", event.type.name, event.initiator.unitName)
  veaf.logger:info("Command executed!")
````

En plus, sur la ligne findDcsUnit (EN ~3044), `f16.displayName` devient `f16.description`.
Nouveau texte de cette ligne :

````
  veaf.loggers.get("MYMODULE"):info("Found: %s", f16.description)
````

### 1.3 completeUnit — `unitPilotUcid` (EN ~1675)

Ancien :

````
  unitPilotUcid = "abc123...",    -- if human with SRS
````

Nouveau :

````
  unitPilotUcid = "abc123...",    -- if a human known to veafRemote
````

### 1.4 Structure d'événement enrichie (EN ~1764)

Ancien :

````
  -- Original DCS event fields
  id = number,                    -- DCS event ID
  time = number,                  -- Mission time
  initiator = DCS_Unit,           -- Unit that triggered event
  target = DCS_Unit,              -- Target unit (if applicable)
  weapon = DCS_Weapon,            -- Weapon object (if applicable)
  place = DCS_Airbase,            -- Airbase (for takeoff/land)

  -- VEAF enhancements
  type = {                        -- Event type info
    id = number,
    name = "S_EVENT_XXX",
    definition = event_definition
  },
````

Nouveau :

````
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
````

### 1.5 Marker Event Structure (EN ~1927)

Ancien :

````
  id = number,              -- Marker ID
````

Nouveau :

````
  id = number,              -- DCS event ID (S_EVENT_MARK_*)
  idx = number,             -- Marker ID
````

### 1.6 Patron veafCommands (EN ~1951)

Ancien :

````
end, veafCommands.PRIORITY_SPAWN)
```

All handlers are called in priority order until one returns `true`.
The central dispatcher (`veafCommands.dispatchMarker`) handles the mark removal automatically.
````

Nouveau :

````
end, veafCommands.PRIORITY_SPAWN, veafCommands.SECURITY_HANDLED, "_mycommand")
```

All handlers are called in priority order until one returns `true`.
The third argument (security level) is mandatory: without it, the registration fails on an `assert`.
The central marker handler, set up by `veafCommands.initialize()`, removes the marker when `veafCommands.dispatchMarker` returns `true`.
````

### 1.7 Cleanup Pattern (EN ~1978)

Ancien :

````
    trigger.action.removeMark(event.id)
````

Nouveau :

````
    trigger.action.removeMark(event.idx)
````

### 1.8 Constantes de priorité (EN ~2001)

Ancien :

````
veafCommands.PRIORITY_MOVE         = 60
veafCommands.PRIORITY_RADIO        = 70
````

Nouveau :

````
veafCommands.PRIORITY_MOVE         = 60
veafCommands.PRIORITY_GROUNDAI     = 62
veafCommands.PRIORITY_RADIO        = 70
````

### 1.9 registerCommandHandler (EN ~2010)

Ancien :

````
Register a command handler function. Handlers are called in ascending priority order.

**Parameters:**

- `fn` (function) - Handler with signature `(pos, event, bypass, fromMarker, groups, route) → boolean`
- `priority` (number) - Execution order (lower = earlier); use the `PRIORITY_*` constants
````

Nouveau :

````
Register a command handler function. Handlers are called in ascending priority order.

**Full signature:** `veafCommands.registerCommandHandler(fn, priority, security, keyphrase)`

**Parameters:**

- `fn` (function) - Handler with signature `(pos, event, bypass, fromMarker, groups, route) → boolean`
- `priority` (number) - Execution order (lower = earlier); use the `PRIORITY_*` constants
- `security` (string) - **Mandatory.** `veafCommands.SECURITY_HANDLED` (the handler checks for itself) or a key of `veafCommands.SECURITY_CHECKS`: `"ADMIN"`, `"SENIOR_PILOT"`, `"KNOWN_PILOT"`, `"OPEN"`. Without a valid level, an `assert` refuses the registration.
- `keyphrase` (string, optional but advised) - Marker text the handler answers to (`"_move"`…); the dispatcher skips the handler for any other text, before any security check
````

### 1.10 dispatchMarker (EN ~2033)

Ancien :

````
Handle a marker change event. Inverts coalition (marker events report the placer's side, not the target's), calls all registered handlers in priority order, and removes the mark on success.
````

Nouveau :

````
Handle a marker change event.
Applies the mission's policy first (`veafCommands.markerPolicy`), then tries the handlers in priority order: a handler is called only if the text contains its keyphrase and security allows it.
Returns `true` if a handler consumed the event; the central handler set up by `veafCommands.initialize()` then removes the marker.
````

### 1.11 Constantes veafInterpreter (EN ~2051)

Ancien :

````
veafInterpreter.Starter = "#veafInterpreter[\""  -- Unit name command prefix
veafInterpreter.Trailer = "\"]"                   -- Unit name command suffix
````

Nouveau :

````
veafInterpreter.Starter = '#veafInterpreter%["'  -- Lua pattern of the command prefix in the unit name
veafInterpreter.Trailer = '"%]'                   -- Lua pattern of the command suffix
````

### 1.12 Exemples veafInterpreter (EN ~2070, 2072, 2094, 2120, 2122)

Cinq remplacements ligne à ligne.

````
local unitName = "#veafInterpreter[\"_spawn, name F-16C, group 2\"]"
````

→

````
local unitName = "#veafInterpreter[\"_spawn group, name sa6\"]"
````

````
-- Result: "_spawn, name F-16C, group 2"
````

→

````
-- Result: "_spawn group, name sa6"
````

````
local success = veafInterpreter.execute("_spawn, name F-16C, group 2", pos, coalition.side.BLUE)
````

→

````
local success = veafInterpreter.execute("_spawn group, name sa6", pos, coalition.side.BLUE)
````

````
-- In mission editor, create unit named: "#veafInterpreter[\"_spawn, name SA-6\"]"
````

→

````
-- In mission editor, create unit named: "#veafInterpreter[\"_spawn group, name sa6\"]"
````

````
veafInterpreter.executeCommandOnUnit("TriggerUnit1", "_spawn, name SA-6")
````

→

````
veafInterpreter.executeCommandOnUnit("TriggerUnit1", "_spawn group, name sa6")
````

### 1.13 executeCommandOnUnit (EN ~2102)

Ancien :

````
Execute command from unit's position.

**Parameters:**

- `unitName` (string) - Unit or static name
- `command` (string) - Command to execute

**Returns:** None

**Description:**

- Finds unit or static object by name
- Executes command at unit's position
- Destroys unit/static after successful execution
- Useful for pre-placed trigger units
````

Nouveau :

````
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
````

### 1.14 Command Execution Flow (EN ~2140)

Ancien :

````
3. Check veafShortcuts for shorthand
   ↓
4. Try module-specific handlers in order:
   - veafSpawn (spawn commands)
   - veafNamedPoints (named locations)
   - veafCasMission (CAS missions)
   - veafSecurity (security commands)
   - veafMove (movement)
   - veafRadio (radio/comms)
   - veafRemote (remote API)
   ↓
5. Return success/failure
````

Nouveau :

````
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
````

### 1.15 Unit Name Command Pattern (EN ~2163)

````
3. Unit will execute command on mission start and self-destruct
````

→

````
3. The unit will execute the command on mission start, then its group is destroyed
````

````
Unit name: #veafInterpreter["_spawn, name CAP-2, alt 25000, hdg 090, speed 450"]
````

→

````
Unit name: #veafInterpreter["_spawn cap, name CAP-2, alt 25000, hdg 090, speed 450"]
````

````
Unit name: #veafInterpreter["_spawn, convoy, name convoy1, dest marker1, speed 50"]
````

→

````
Unit name: #veafInterpreter["_spawn convoy, dest marker1, speed 50"]
````

### 1.16 convertLaserToFreq, section parser (EN ~2203)

Ancien :

````
- `laser` (number) - Laser code (1111–1788)

**Returns:** `string` — frequency label, or nil if not found
````

Nouveau :

````
- `laser` (number) - Laser code (1111–1688, each of the last three digits from 1 to 8)

**Returns:** `string` — Frequency in MHz, or nil if the code cannot be dialed
````

### 1.17 veafSpawn.executeCommand (EN ~2254)

Ancien :

````
- `requesterCoalition` (coalition, optional) - Requester coalition

**Returns:** `boolean` - Success flag
````

Nouveau :

````
- `requesterCoalition` (coalition, optional) - Requester coalition
- `scripted` (boolean, optional) - Call from a script (a combat zone, for instance): no message to the players

**Returns:** `boolean` - Success flag
````

Exemple, ancien :

````
veafSpawn.executeCommand(pos, "_spawn, name F-16C, group 2, hdg 270", coalition.side.BLUE)
````

Nouveau (attention : la même ligne existe dans l'annexe, EN ~4546 ; voir 2.27, le remplacement est identique) :

````
veafSpawn.executeCommand(pos, "_spawn group, name sa6, hdg 270", coalition.side.BLUE)
````

### 1.18 veafSpawn.markTextAnalysis (EN ~2274)

Ancien : tout le passage qui commence à la ligne `**Returned Table Fields:**` et finit à la fence ` ``` ` qui ferme ce bloc lua (juste après `  hidden = boolean         -- Hide from MFD` puis `}`), EN ~2274-2336.
Le contenu intermédiaire est identique à l'ancien bloc FR ; le lire avec Read avant l'Edit.

Nouveau :

````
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
````

### 1.19 Valeurs de retour des fonctions de spawn (EN)

Douze lignes ; la ligne « Group info » apparaît 5 fois en EN, toutes dans cette plage (spawnGroup, Infantry, Armored, AirDefense, Transport) : `replace_all` est sûr.

spawnUnit (~2362) :

````
**Returns:** `table` - Spawned group info
````

→

````
**Returns:** `string|nil` - Name of the spawned group, or nil on failure
````

spawnGroup, Infantry, Armored, AirDefense, Transport (×5) :

````
**Returns:** `table` - Group info
````

→

````
**Returns:** `string|nil` - Name of the spawned group, or nil on failure
````

FullCombatGroup (~2471) :

````
**Returns:** `table` - Multiple group info
````

→

````
**Returns:** `string|nil` - Name of the spawned group, or nil on failure
````

spawnConvoy (~2499) :

````
**Returns:** `table` - Convoy info
````

→

````
**Returns:** `string|false` - Name of the convoy group, or false on failure
````

spawnCombatAirPatrol (~2557) :

````
**Returns:** `table` - CAP flight info
````

→

````
**Returns:** `string|nil` - Name of the spawned CAP group, or nil on failure
````

spawnAFAC (~2592) :

````
**Returns:** `table` - AFAC info
````

→

````
**Returns:** `string|nil|false` - Name of the spawned AFAC group, or nil/false on failure
````

spawnCargo (~2647) :

````
**Returns:** `table` - Cargo info
````

→

````
**Returns:** `string|nil` - Name of the cargo unit, or nil on failure
````

spawnLogistic (~2659) :

````
**Returns:** `table` - Logistic unit info
````

→

````
**Returns:** `string|nil` - Name of the logistic unit, or nil on failure
````

---

## Partie 2 — corrections pas encore faites, FR et EN (31)

### 2.1 spawnUnit — paramètre `job` manquant

Preuve : `src/scripts/veaf/veafSpawnAircraft.lua:30-47` (signature, `job` en dernier) et `:28` (« helicopter only… `{ task, destination, altitude, speed }` »).
Le titre ne change pas ; ajouter la signature complète et le paramètre.

FR, ancien :

````
Spawne une unité individuelle.

**Paramètres :**
````

FR, nouveau :

````
Spawne une unité individuelle.

**Signature complète :** `veafSpawn.spawnUnit(spawnPosition, radius, name, czName, country, alt, hdg, unitName, role, static, code, freq, mod, silent, hiddenOnMFD, job)`

**Paramètres :**
````

FR, ancien (fin de la liste, avec la ligne qui précède pour l'unicité) :

````
- `mod` (string, optionnel) — Modulation radio
- `silent` (boolean, optionnel) — Masquer les messages
- `hiddenOnMFD` (boolean, optionnel) — Masquer du MFD

**Retourne :** `string|nil` — Nom du groupe spawné, ou nil en cas d'échec
````

FR, nouveau :

````
- `mod` (string, optionnel) — Modulation radio
- `silent` (boolean, optionnel) — Masquer les messages
- `hiddenOnMFD` (boolean, optionnel) — Masquer du MFD
- `job` (table, optionnel) — Hélicoptère seulement : ce qu'il fait une fois spawné, `{ task, destination, altitude, speed }`

**Retourne :** `string|nil` — Nom du groupe spawné, ou nil en cas d'échec
````

EN, ancien :

````
Spawn single unit.

**Parameters:**
````

EN, nouveau :

````
Spawn single unit.

**Full signature:** `veafSpawn.spawnUnit(spawnPosition, radius, name, czName, country, alt, hdg, unitName, role, static, code, freq, mod, silent, hiddenOnMFD, job)`

**Parameters:**
````

EN, ancien (texte après application de 1.19) :

````
- `mod` (string, optional) - Radio modulation
- `silent` (boolean, optional) - Suppress messages
- `hiddenOnMFD` (boolean, optional) - Hide from MFD

**Returns:** `string|nil` - Name of the spawned group, or nil on failure
````

EN, nouveau :

````
- `mod` (string, optional) - Radio modulation
- `silent` (boolean, optional) - Suppress messages
- `hiddenOnMFD` (boolean, optional) - Hide from MFD
- `job` (table, optional) - Helicopter only: what it does once spawned, `{ task, destination, altitude, speed }`

**Returns:** `string|nil` - Name of the spawned group, or nil on failure
````

Si `old_string` n'est pas unique (spawnAFAC a aussi `mod`), inclure la ligne `- `freq` …` qui précède.

### 2.2 spawnGroup — paramètre `job` manquant

Preuve : `src/scripts/veaf/veafSpawnGround.lua:318` (signature) ; `veafSpawnCore.lua:785-786` (« `job` (helicopter groups only) »).

FR, ancien :

````
Spawne un groupe prédéfini.

**Paramètres :**
````

FR, nouveau :

````
Spawne un groupe prédéfini.

**Signature complète :** `veafSpawn.spawnGroup(spawnSpot, radius, name, czName, country, alt, hdg, spacing, groupName, silent, hasDest, hiddenOnMFD, job)`

**Paramètres :**
````

FR, ancien :

````
- `hasDest` (vec3, optionnel) — Destination de déplacement
- `hiddenOnMFD` (boolean, optionnel) — Masquer du MFD
````

FR, nouveau :

````
- `hasDest` (vec3, optionnel) — Destination de déplacement
- `hiddenOnMFD` (boolean, optionnel) — Masquer du MFD
- `job` (table, optionnel) — Groupe d'hélicoptères seulement : ce qu'il fait une fois spawné, `{ task, destination, altitude, speed }`
````

EN, ancien :

````
Spawn predefined group.

**Parameters:**
````

EN, nouveau :

````
Spawn predefined group.

**Full signature:** `veafSpawn.spawnGroup(spawnSpot, radius, name, czName, country, alt, hdg, spacing, groupName, silent, hasDest, hiddenOnMFD, job)`

**Parameters:**
````

EN, ancien :

````
- `hasDest` (vec3, optional) - Destination for movement
- `hiddenOnMFD` (boolean, optional) - Hide from MFD
````

EN, nouveau :

````
- `hasDest` (vec3, optional) - Destination for movement
- `hiddenOnMFD` (boolean, optional) - Hide from MFD
- `job` (table, optional) - Helicopter groups only: what the group does once spawned, `{ task, destination, altitude, speed }`
````

Vérifier l'unicité de `hasDest` … `hiddenOnMFD` : si un autre bloc l'a aussi, ajouter la ligne `silent` qui précède et la ligne `groupName`.

### 2.3 spawnAirDefenseBattery — paramètre `longRange` manquant

Preuve : `src/scripts/veaf/veafSpawnGround.lua:522-535` (signature, `longRange` en dernier) et `:555-559` (`generateLongRangeAirDefenseGroup` au lieu de `generateAirDefenseGroup`).

FR, ancien :

````
Spawne une batterie SAM/AAA.

**Paramètres :** Similaires au peloton blindé
````

FR, nouveau :

````
Spawne une batterie SAM/AAA.

**Signature complète :** `veafSpawn.spawnAirDefenseBattery(spawnSpot, radius, czName, country, side, heading, spacing, defense, silent, hasDest, hiddenOnMFD, longRange)`

**Paramètres :** Similaires au peloton blindé, plus `longRange` (boolean, optionnel) : batterie longue portée (`_spawn longrangesam`) au lieu d'une batterie tirée selon `defense`
````

EN, ancien :

````
Spawn SAM/AAA battery.

**Parameters:** Similar to armor platoon
````

EN, nouveau :

````
Spawn SAM/AAA battery.

**Full signature:** `veafSpawn.spawnAirDefenseBattery(spawnSpot, radius, czName, country, side, heading, spacing, defense, silent, hasDest, hiddenOnMFD, longRange)`

**Parameters:** Similar to armor platoon, plus `longRange` (boolean, optional): a long-range battery (`_spawn longrangesam`) instead of one drawn from `defense`
````

### 2.4 spawnConvoy — paramètres `itinerary` et `armorTypes` manquants

Preuve : `src/scripts/veaf/veafSpawnGround.lua:692-712` (signature) ; `:688-691` (`armorTypes` = liste exacte des blindés, à la place du peloton tiré de `armor`) ; `:823` (`itinerary = itinerary or { destination }`).

FR, ancien :

````
Spawne un convoi de véhicules avec waypoints.

**Paramètres :**
````

FR, nouveau :

````
Spawne un convoi de véhicules avec waypoints.

**Signature complète :** `veafSpawn.spawnConvoy(spawnSpot, name, czName, radius, country, side, heading, spacing, speed, patrol, offroad, destination, defense, size, armor, silent, hiddenOnMFD, itinerary, armorTypes)`

**Paramètres :**
````

FR, ancien :

````
- `armor` (number) — Niveau de blindage 0-5
- `silent` (boolean, optionnel) — Masquer les messages
- `hiddenOnMFD` (boolean, optionnel) — Masquer du MFD
````

FR, nouveau :

````
- `armor` (number) — Niveau de blindage 0-5
- `silent` (boolean, optionnel) — Masquer les messages
- `hiddenOnMFD` (boolean, optionnel) — Masquer du MFD
- `itinerary` (table, optionnel) — Liste ordonnée de points (vec3) à suivre ; par défaut `{ destination }`
- `armorTypes` (table, optionnel) — Liste exacte des types de blindés à emmener, à la place du peloton tiré de `armor`
````

EN, ancien :

````
Spawn vehicle convoy with waypoints.

**Parameters:**
````

EN, nouveau :

````
Spawn vehicle convoy with waypoints.

**Full signature:** `veafSpawn.spawnConvoy(spawnSpot, name, czName, radius, country, side, heading, spacing, speed, patrol, offroad, destination, defense, size, armor, silent, hiddenOnMFD, itinerary, armorTypes)`

**Parameters:**
````

EN, ancien :

````
- `armor` (number) - Armor level 0-5
- `silent` (boolean, optional) - Suppress messages
- `hiddenOnMFD` (boolean, optional) - Hide from MFD
````

EN, nouveau :

````
- `armor` (number) - Armor level 0-5
- `silent` (boolean, optional) - Suppress messages
- `hiddenOnMFD` (boolean, optional) - Hide from MFD
- `itinerary` (table, optional) - Ordered list of points (vec3) to follow; defaults to `{ destination }`
- `armorTypes` (table, optional) - Exact list of armoured vehicle types to bring, instead of the platoon drawn from `armor`
````

### 2.5 spawnCombatAirPatrol — exemple en nautiques

Preuve : `src/scripts/veaf/veafSpawnAircraft.lua:946-947` (distance et capRadius en NM).
L'exemple actuel met 50 000 et 20 000, soit une CAP à 50 000 nautiques.

FR et EN, ancien (identique dans les deux fichiers) :

````
  90, 50000, 450, 20000, "Good", false)
````

FR et EN, nouveau :

````
  90, 20, 450, 60, "Good", false)
````

### 2.6 spawnCargo — type « fuel » inexistant

Preuve : `src/scripts/veaf/veafSpawnObjects.lua:75-78` et `dcsUnits.lua:4462` (le type est `fueltank`).

FR, ancien :

````
- `cargoType` (string) — Type de cargo : "container", "barrels", "ammo", "fuel"
````

FR, nouveau :

````
- `cargoType` (string) — Type de cargo : "container", "barrels", "ammo", "fueltank"
````

EN, ancien :

````
- `cargoType` (string) - Cargo type: "container", "barrels", "ammo", "fuel"
````

EN, nouveau :

````
- `cargoType` (string) - Cargo type: "container", "barrels", "ammo", "fueltank"
````

FR et EN, exemple, ancien :

````
veafSpawn.spawnCargo(pos, 10, "fuel", nil, 0.5, true, "Fuel-1", false)
````

FR et EN, nouveau (le `weightBias` passe aussi à une valeur valide, voir 2.7) :

````
veafSpawn.spawnCargo(pos, 10, "fueltank", nil, 2, true, "Fuel-1", false)
````

### 2.7 spawnCargo — `weightBias` de 0 à 6

Preuve : `src/scripts/veaf/veafSpawnObjects.lua:53, 91-99` (plus le biais est haut, plus la masse tirée est lourde) ; `veafSpawnCore.lua:104`.

FR, ancien :

````
- `weightBias` (number, optionnel) — Préférence de poids (0-1)
````

FR, nouveau :

````
- `weightBias` (number, optionnel) — Préférence de poids, de 0 (le plus léger) à 6 (le plus lourd) ; défaut 2
````

EN, ancien :

````
- `weightBias` (number, optional) - Weight preference (0-1)
````

EN, nouveau :

````
- `weightBias` (number, optional) - Weight preference, from 0 (lightest) to 6 (heaviest); default 2
````

### 2.8 spawnFob — valeur de retour

Preuve : `src/scripts/veaf/veafSpawnGround.lua:160, 248` (nom du groupe, ou nil).

FR, ancien :

````
**Retourne :** `table` — Info du FOB
````

FR, nouveau :

````
**Retourne :** `string|nil` — Nom du groupe du FOB, ou nil en cas d'échec
````

EN, ancien :

````
**Returns:** `table` - FOB info
````

EN, nouveau :

````
**Returns:** `string|nil` - Name of the FOB group, or nil on failure
````

### 2.9 spawnSmoke — couleur numérique

Preuve : `src/scripts/veaf/veafSpawnEffects.lua:50-68` (passe `color` à `trigger.action.smoke`) ; `veafSpawnParser.lua:149-157` (le parser convertit le nom en `trigger.smokeColor.*`).

FR, ancien :

````
- `color` (string) — "Green", "Red", "White", "Orange", "Blue"
````

FR, nouveau :

````
- `color` (number) — Une valeur de `trigger.smokeColor` : `Green`, `Red`, `White`, `Orange`, `Blue`
````

EN, ancien :

````
- `color` (string) - "Green", "Red", "White", "Orange", "Blue"
````

EN, nouveau :

````
- `color` (number) - A `trigger.smokeColor` value: `Green`, `Red`, `White`, `Orange`, `Blue`
````

FR et EN, exemple, ancien :

````
veafSpawn.spawnSmoke(pos, "Red", 0, 1)
````

FR et EN, nouveau :

````
veafSpawn.spawnSmoke(pos, trigger.smokeColor.Red, 0, 1)
````

### 2.10 spawnSignalFlare — couleur numérique

Preuve : `src/scripts/veaf/veafSpawnEffects.lua:188-202` (`SIGNAL_FLARE_COLORS` → `trigger.flareColor.*`).

FR, ancien :

````
- `color` (string) — Couleur de la fusée
````

FR, nouveau :

````
- `color` (number) — Une valeur de `trigger.flareColor` : `Red`, `Green`, `White`, `Yellow`
````

EN, ancien :

````
- `color` (string) - Flare color
````

EN, nouveau :

````
- `color` (number) - A `trigger.flareColor` value: `Red`, `Green`, `White`, `Yellow`
````

### 2.11 convertLaserToFreq, seconde occurrence (section veafSpawn)

Preuve : `src/scripts/veaf/veafSpawnParser.lua:255-264` (`return nil` si un chiffre sort de 1..8, sinon `tostring(...)`).

FR, ancien :

````
**Retourne :** `number` — Fréquence en MHz
````

FR, nouveau :

````
**Retourne :** `string` — Fréquence en MHz, ou nil si le code n'est pas composable
````

EN, ancien :

````
**Returns:** `number` - Frequency in MHz
````

EN, nouveau :

````
**Returns:** `string` - Frequency in MHz, or nil if the code cannot be dialed
````

### 2.12 missionMasterAddRunnable — `code` est une fonction

Preuve : `src/scripts/veaf/veafSpawnCore.lua:995-998` (stockée telle quelle) et `:1010-1011` (`pcall(code, parameters)`).

FR, ancien :

````
- `code` (string) — Code Lua à exécuter
````

FR, nouveau :

````
- `code` (function) — Fonction à exécuter ; appelée avec `parameters`
````

EN, ancien :

````
- `code` (string) - Lua code to execute
````

EN, nouveau :

````
- `code` (function) - Function to execute; called with `parameters`
````

### 2.13 missionMasterGetFlag — ne retourne rien

Preuve : `src/scripts/veaf/veafSpawnCore.lua:1068-1080` (affiche la valeur, pas de `return`).

FR, ancien :

````
**Retourne :** `any` — Valeur du flag
````

FR, nouveau :

````
**Retourne :** Rien (la valeur est affichée au Mission Master)
````

EN, ancien :

````
**Returns:** `any` - Flag value
````

EN, nouveau :

````
**Returns:** None (the value is shown to the Mission Master)
````

### 2.14 veafSpawn.executeCommand — `scripted` saute aussi le budget de spawn

Preuve : `src/scripts/veaf/veafSpawnCore.lua:442` (`spawnGate` sauté si `scripted`) et `:451` (`spawnPaid` sauté si `scripted`).

FR, ancien :

````
- `scripted` (boolean, optionnel) — Appel venant d'un script (une combat zone, par exemple) : aucun message aux joueurs
````

FR, nouveau :

````
- `scripted` (boolean, optionnel) — Appel venant d'un script (une combat zone, par exemple) : aucun message aux joueurs, et ni contrôle ni débit du budget de spawn de la campagne (`veafSpawn.spawnGate`, `veafSpawn.spawnPaid`)
````

EN, ancien (ligne posée par 1.17) :

````
- `scripted` (boolean, optional) - Call from a script (a combat zone, for instance): no message to the players
````

EN, nouveau :

````
- `scripted` (boolean, optional) - Call from a script (a combat zone, for instance): no message to the players, and no check or charge against the campaign's spawn budget (`veafSpawn.spawnGate`, `veafSpawn.spawnPaid`)
````

### 2.15 veafAssets.info — paramètres positionnels, ne retourne rien

Preuve : `src/scripts/veaf/veafAssets.lua:102-104` (`local name, unitName = veaf.safeUnpack(parameters)`) et `:130-137` (`veaf.outTextForGroup`, pas de `return`).
L'exemple actuel passe une table à clés : `name` vaut nil et `"veafAssets.info " .. name` lève une erreur.

FR, ancien :

````
- `parameters` (table) — `{name=string, unitName=string}`

**Retourne :** `string` — Texte d'info de l'asset

**Exemple :**
```lua
local info = veafAssets.info({name="Tanker-1", unitName="Viper 1-1"})
````

FR, nouveau :

````
- `parameters` (table) — `{ name, unitName }`, positionnels : nom de l'asset, puis unité qui reçoit le message

**Retourne :** Rien (le texte est affiché au groupe de l'unité)

**Exemple :**
```lua
veafAssets.info({ "Tanker-1", "Viper 1-1" })
````

EN, ancien :

````
- `parameters` (table) - `{name=string, unitName=string}`

**Returns:** `string` - Asset info text

**Example:**
```lua
local info = veafAssets.info({name="Tanker-1", unitName="Viper 1-1"})
````

EN, nouveau :

````
- `parameters` (table) - `{ name, unitName }`, positional: the asset name, then the unit that receives the message

**Returns:** None (the text is shown to the unit's group)

**Example:**
```lua
veafAssets.info({ "Tanker-1", "Viper 1-1" })
````

### 2.16 veafCombatMission — RadioMenuName

Preuve : `src/scripts/veaf/veafCombatMission.lua:31`.

FR et EN, ancien :

````
veafCombatMission.RadioMenuName = "MISSIONS"
````

FR et EN, nouveau :

````
veafCombatMission.RadioMenuName = "menu.combatmission.root"  -- i18n key of the menu title
````

### 2.17 AddMissionsWithSkillAndScale — retour, échelles, noms, exemple

Preuve : `src/scripts/veaf/veafCombatMission.lua:1167-1168` (défauts `{ "Average", "Good", "High", "Excellent", "Random" }` et `{ 1, 2, 3, 4 }`) ; `:1173` (nom `name/skill/scale`) ; `:1180` (`return mission`) ; `:895` (`for i = 1, missionElement:getScale()` : l'échelle est un nombre de copies, donc un entier).

FR, ancien :

````
- `skills` (table) — Niveaux de compétence : `{"Average", "Good", "High"}`
- `scales` (table) — Facteurs d'échelle : `{0.5, 1.0, 1.5}`

**Retourne :** Rien

**Description :** Crée plusieurs variantes (ex : "Strike Alpha - Good - 1.0x")
````

FR, nouveau :

````
- `skills` (table, optionnel) — Niveaux de compétence ; défaut `{"Average", "Good", "High", "Excellent", "Random"}`
- `scales` (table, optionnel) — Échelles, entières : chaque groupe est spawné autant de fois ; défaut `{1, 2, 3, 4}`

**Retourne :** `VeafCombatMission` — La mission de base

**Description :** Crée une variante par couple compétence × échelle, nommée `nom/compétence/échelle` (ex : "Strike Alpha/Good/2")
````

EN, ancien :

````
- `skills` (table) - Skill levels: `{"Average", "Good", "High"}`
- `scales` (table) - Scale factors: `{0.5, 1.0, 1.5}`

**Returns:** None

**Description:** Creates multiple variants (e.g., "Strike Alpha - Good - 1.0x")
````

EN, nouveau :

````
- `skills` (table, optional) - Skill levels; default `{"Average", "Good", "High", "Excellent", "Random"}`
- `scales` (table, optional) - Scales, whole numbers: each group is spawned that many times; default `{1, 2, 3, 4}`

**Returns:** `VeafCombatMission` - The base mission

**Description:** Creates one variant per skill × scale pair, named `name/skill/scale` (e.g., "Strike Alpha/Good/2")
````

FR et EN, exemple, ancien :

````
  {0.5, 1.0, 1.5, 2.0}
````

FR et EN, nouveau (le commentaire « 16 … (4 × 4) » reste juste) :

````
  {1, 2, 3, 4}
````

### 2.18 GetInformationOnMission — paramètres positionnels, ne retourne rien

Preuve : `src/scripts/veaf/veafCombatMission.lua:1281-1295` (`veaf.safeUnpack(parameters)`, affichage, pas de `return` de texte).

FR, ancien :

````
- `parameters` (table) — `{name=string, unitName=string}`

**Retourne :** `string` — Texte d'état de la mission

**Exemple :**
```lua
local status = veafCombatMission.GetInformationOnMission({
  name = "Strike Alpha",
  unitName = "Viper 1-1"
})
````

FR, nouveau :

````
- `parameters` (table) — `{ name, unitName }`, positionnels : nom de la mission, puis unité qui reçoit le message (sans unité, message à tous)

**Retourne :** Rien (le texte est affiché)

**Exemple :**
```lua
veafCombatMission.GetInformationOnMission({ "Strike Alpha", "Viper 1-1" })
````

EN, ancien :

````
- `parameters` (table) - `{name=string, unitName=string}`

**Returns:** `string` - Mission status text

**Example:**
```lua
local status = veafCombatMission.GetInformationOnMission({
  name = "Strike Alpha",
  unitName = "Viper 1-1"
})
````

EN, nouveau :

````
- `parameters` (table) - `{ name, unitName }`, positional: the mission name, then the unit that receives the message (no unit: message to everyone)

**Returns:** None (the text is displayed)

**Example:**
```lua
veafCombatMission.GetInformationOnMission({ "Strike Alpha", "Viper 1-1" })
````

### 2.19 CompletionCheck — ne retourne rien

Preuve : `src/scripts/veaf/veafCombatMission.lua:1297-1304` (appelle `mission:completionCheck()`, pas de `return`).

FR, ancien :

````
**Retourne :** `number` — État : FAILED (-1), SUCCESS (1), NOTHING (0)
````

FR, nouveau :

````
**Retourne :** Rien
````

EN, ancien :

````
**Returns:** `number` - Status: FAILED (-1), SUCCESS (1), NOTHING (0)
````

EN, nouveau :

````
**Returns:** None
````

### 2.20 addCapMission — ne retourne rien

Preuve : `src/scripts/veaf/veafCombatMission.lua:1594` (appelle `AddMissionsWithSkillAndScale` sans `return`).

FR, ancien :

````
**Retourne :** `VeafCombatMission` — Objet mission

**Description :** Assistant pour créer des missions CAP avec des objectifs standard.
````

FR, nouveau :

````
**Retourne :** Rien

**Description :** Assistant pour créer des missions CAP avec des objectifs standard.
````

EN, ancien :

````
**Returns:** `VeafCombatMission` - Mission object

**Description:** Helper for creating CAP missions with standard objectives.
````

EN, nouveau :

````
**Returns:** None

**Description:** Helper for creating CAP missions with standard objectives.
````

### 2.21 veafCasMission — RadioMenuName, tables de types

Preuve : `src/scripts/veaf/veafCasMission.lua:45` (RadioMenuName) ; `:47, 274, 329, 342` (les quatre tables, indexées par `coalition.side.*` puis `veaf.ERA.*`) ; `veaf.lua:159-163` (`veaf.ERA` = WW2, COLD_WAR, MODERN) ; aucune table `DEFENSE_TYPES` dans le module.

FR et EN, ancien :

````
veafCasMission.RadioMenuName = "CAS MISSION"
````

FR et EN, nouveau :

````
veafCasMission.RadioMenuName = "menu.casmission.root"  -- i18n key of the menu title
````

FR, ancien :

````
```lua
TRANSPORT_TYPES[coalition][era][defense] = {unit_types}
ARMOR_TYPES[coalition][era][defense] = {unit_types}
DEFENSE_TYPES[coalition][era][defense] = {unit_types}
```

**Coalition :** `"blue"`, `"red"`

**Époque :** `"cold"`, `"modern"`

**Défense :** `0-5` (0=aucune, 5=lourde)
````

FR, nouveau :

````
```lua
veafCasMission.TRANSPORT_TYPES[side][era][level] = {unit_types}
veafCasMission.ARMOR_TYPES[side][era][level] = {unit_types}
veafCasMission.INFANTRY_IFV_TYPES[side][era][level] = {unit_types}
veafCasMission.INFANTRY_TYPES[side][era] = {unit_types}
```

**Coalition :** `coalition.side.BLUE`, `coalition.side.RED`

**Époque :** `veaf.ERA.WW2`, `veaf.ERA.COLD_WAR`, `veaf.ERA.MODERN`

**Niveau :** `0-5` (0=aucun, 5=le plus fort)
````

EN, ancien :

````
```lua
TRANSPORT_TYPES[coalition][era][defense] = {unit_types}
ARMOR_TYPES[coalition][era][defense] = {unit_types}
DEFENSE_TYPES[coalition][era][defense] = {unit_types}
```

**Coalition:** `"blue"`, `"red"`

**Era:** `"cold"`, `"modern"`

**Defense:** `0-5` (0=none, 5=heavy)
````

EN, nouveau :

````
```lua
veafCasMission.TRANSPORT_TYPES[side][era][level] = {unit_types}
veafCasMission.ARMOR_TYPES[side][era][level] = {unit_types}
veafCasMission.INFANTRY_IFV_TYPES[side][era][level] = {unit_types}
veafCasMission.INFANTRY_TYPES[side][era] = {unit_types}
```

**Coalition:** `coalition.side.BLUE`, `coalition.side.RED`

**Era:** `veaf.ERA.WW2`, `veaf.ERA.COLD_WAR`, `veaf.ERA.MODERN`

**Level:** `0-5` (0=none, 5=strongest)
````

La phrase d'introduction (« Les unités sont catégorisées par coalition, époque et niveau de défense ») reste juste ; elle peut rester telle quelle.

### 2.22 veafCasMission.executeCommand — paramètre `spawnedGroups`

Preuve : `src/scripts/veaf/veafCasMission.lua:435`.
Le titre ne change pas.

FR, ancien :

````
- `bypassSecurity` (boolean, optionnel) — Ignorer la sécurité

**Retourne :** `boolean` — Indicateur de succès
````

FR, nouveau :

````
- `bypassSecurity` (boolean, optionnel) — Ignorer la sécurité
- `spawnedGroups` (table, optionnel) — Reçoit les noms des groupes spawnés

**Retourne :** `boolean` — Indicateur de succès
````

EN, ancien :

````
- `bypassSecurity` (boolean, optional) - Skip security

**Returns:** `boolean` - Success flag
````

EN, nouveau :

````
- `bypassSecurity` (boolean, optional) - Skip security
- `spawnedGroups` (table, optional) - Receives the spawned group names

**Returns:** `boolean` - Success flag
````

### 2.23 veafCasMission.markTextAnalysis — bornes et défauts

Preuve : `src/scripts/veaf/veafCasMission.lua:508-533` (défauts à 1, bornes size 1-5, defense 0-5, armor 0-5, spacing 1-5) ; `:555-563` et `:423` (`disperse` seul = 15 s, sinon le nombre donné).

FR et EN, ancien (bloc identique dans les deux fichiers) :

````
  size = 0-5,              -- Force size
  defense = 0-5,           -- Defense level
  armor = 0-5,             -- Armor level
  spacing = number,        -- Unit spacing (meters)
  disperseOnAttack = boolean,  -- Units disperse when attacked
  side = coalition         -- Coalition
````

FR et EN, nouveau :

````
  size = 1-5,              -- Force size (default 1)
  defense = 0-5,           -- Defense level (default 1)
  armor = 0-5,             -- Armor level (default 1)
  spacing = 1-5,           -- Spacing factor, 5 the widest (default 1)
  disperseOnAttack = false|number,  -- false, or the delay in seconds before dispersing (bare "disperse": 15)
  side = coalition         -- Coalition (nil: taken from the marker)
````

### 2.24 generateCasMission — `spacing` et retour

Preuve : `src/scripts/veaf/veafCasMission.lua:1163-1167` (`zoneRadius = (size + spacing) * 350` : un facteur, pas des mètres) ; `:1233-1330` (pas de `return` de valeur).

FR, ancien :

````
- `spacing` (number) — Espacement des unités (mètres)
- `disperseOnAttack` (boolean) — Disperser lors d'une attaque
- `side` (coalition) — Coalition

**Retourne :** `table` — Info du groupe généré
````

FR, nouveau :

````
- `spacing` (number) — Facteur d'espacement, de 1 à 5
- `disperseOnAttack` (false|number) — false, ou délai en secondes avant dispersion
- `side` (coalition) — Coalition

**Retourne :** Rien
````

EN, ancien :

````
- `spacing` (number) - Unit spacing (meters)
- `disperseOnAttack` (boolean) - Disperse on attack
- `side` (coalition) - Coalition

**Returns:** `table` - Generated group info
````

EN, nouveau :

````
- `spacing` (number) - Spacing factor, from 1 to 5
- `disperseOnAttack` (false|number) - false, or the delay in seconds before dispersing
- `side` (coalition) - Coalition

**Returns:** None
````

### 2.25 veafCarrierOperations — paramètres positionnels, sortie ATC, forGroup, initialize

Preuves : `src/scripts/veaf/veafCarrierOperations.lua:128-132` (start : `{ {groupName, duration}, userUnitName }`) et `:179` (`duration * 60` : des minutes) ; `:803-804` (atc : `{groupName, unitName}`) ; `:811-812` (stop : `{groupName, userUnitName}`) ; `:738-800` (texte construit par `veaf.t("carrier.atc_*")`) ; `:1125-1128` (`trigger.action.outTextForGroup(forGroup, …)` : un groupId) ; `:1224` (`initialize(includeRadioMenu, runOperationsScheduler)`).

a) startCarrierOperations.

FR, ancien :

````
- `parameters` (table) — `{carrierGroupName=string, userUnitName=string}`

**Retourne :** Rien

**Description :**

- Tourne le porte-avions face au vent
````

FR, nouveau :

````
- `parameters` (table) — `{ {groupName, duration}, userUnitName }`, positionnels : le groupe du porte-avions et la durée des opérations (minutes), puis l'unité qui reçoit le message

**Retourne :** Rien

**Description :**

- Tourne le porte-avions face au vent
````

EN, ancien :

````
- `parameters` (table) - `{carrierGroupName=string, userUnitName=string}`

**Returns:** None

**Description:**

- Turns carrier into wind
````

EN, nouveau :

````
- `parameters` (table) - `{ {groupName, duration}, userUnitName }`, positional: the carrier group and the operations duration (minutes), then the unit that receives the message

**Returns:** None

**Description:**

- Turns carrier into wind
````

FR et EN, exemple, ancien :

````
veafCarrierOperations.startCarrierOperations({
  carrierGroupName = "CVN-73",
  userUnitName = "Hornet 1-1"
})
````

FR et EN, nouveau :

````
veafCarrierOperations.startCarrierOperations({ { "CVN-73", 60 }, "Hornet 1-1" })
````

b) stopCarrierOperations.

FR, ancien :

````
- `parameters` (table) — `{carrierGroupName=string}`
````

FR, nouveau :

````
- `parameters` (table) — `{ groupName, userUnitName }`, positionnels
````

EN, ancien :

````
- `parameters` (table) - `{carrierGroupName=string}`
````

EN, nouveau :

````
- `parameters` (table) - `{ groupName, userUnitName }`, positional
````

c) atcForCarrierOperations : la ligne `{carrierGroupName=string, userUnitName=string}` restante (après a) est la sienne.

FR, ancien :

````
- `parameters` (table) — `{carrierGroupName=string, userUnitName=string}`
````

FR, nouveau :

````
- `parameters` (table) — `{ groupName, unitName }`, positionnels : le groupe du porte-avions, puis l'unité qui reçoit le message
````

EN, ancien :

````
- `parameters` (table) - `{carrierGroupName=string, userUnitName=string}`
````

EN, nouveau :

````
- `parameters` (table) - `{ groupName, unitName }`, positional: the carrier group, then the unit that receives the message
````

d) getAtcForCarrierOperations, sortie inventée.

FR, ancien :

````
**Exemple de sortie :**
```
CVN-73 Washington
Callsign: Mother
Position: N 42°15' E 041°45'
Heading: 270°
Wind: 285° at 25 kts
Radio: 127.5 MHz AM
TACAN: 73X (1205 MHz)
ICLS: 13
```
````

FR, nouveau :

````
**Contenu :** l'état des opérations, puis les lignes `  - ATC : `, `  - TACAN : `, `  - ICLS : ` et `  - LINK 4 : ` quand le porte-avions les a.
Suivent le BRC, la navigation (sauf avec `skipNavigationData`) et la météo au pont.
Les phrases viennent des clés i18n `carrier.atc_*` : le texte suit la langue de la mission.
````

EN, ancien :

````
**Example Output:**
```
CVN-73 Washington
Callsign: Mother
Position: N 42°15' E 041°45'
Heading: 270°
Wind: 285° at 25 kts
Radio: 127.5 MHz AM
TACAN: 73X (1205 MHz)
ICLS: 13
```
````

EN, nouveau :

````
**Content:** the operations status, then the `  - ATC : `, `  - TACAN : `, `  - ICLS : ` and `  - LINK 4 : ` lines when the carrier has them.
Then the BRC, the navigation (unless `skipNavigationData`) and the weather at deck level.
The sentences come from the `carrier.atc_*` i18n keys: the text follows the mission's language.
````

e) listAvailableCarriers.

FR, ancien :

````
- `forGroup` (string, optionnel) — Nom du groupe recevant la liste
````

FR, nouveau :

````
- `forGroup` (number, optionnel) — ID du groupe recevant la liste ; sans lui, message à tous
````

EN, ancien :

````
- `forGroup` (string, optional) - Group name to receive list
````

EN, nouveau :

````
- `forGroup` (number, optional) - ID of the group receiving the list; without it, message to everyone
````

f) initialize (titre inchangé).

FR, ancien :

````
Initialise le module opérations porte-avions.
````

FR, nouveau :

````
Initialise le module opérations porte-avions.

**Signature complète :** `veafCarrierOperations.initialize(includeRadioMenu, runOperationsScheduler)`

- `includeRadioMenu` (boolean, optionnel) — `false` ne construit pas le menu radio
- `runOperationsScheduler` (boolean, optionnel) — `false` ne lance pas la boucle d'opérations de 60 s, pour une mission qui pilote elle-même ses porte-avions
````

EN, ancien :

````
Initialize carrier operations module.
````

EN, nouveau :

````
Initialize carrier operations module.

**Full signature:** `veafCarrierOperations.initialize(includeRadioMenu, runOperationsScheduler)`

- `includeRadioMenu` (boolean, optional) - `false` does not build the radio menu
- `runOperationsScheduler` (boolean, optional) - `false` does not start the 60 s operations loop, for a mission that drives its carriers itself
````

### 2.26 veafRadio — RadioMenuName, ordre racine, commandes sécurisées, markTextAnalysis, refresh, pagination, initialize

Preuves : `src/scripts/veaf/veafRadio.lua:27` ; `:42-57` (`ROOT_MENU_ORDER` commence par `menu.campaign.root`) ; `:364-382` (`_proxyMethod` vérifie le niveau au clic) ; `:298-310, 330-336` (défauts et mots-clés du marqueur) ; `:1229` ; `:36, 1052-1061` (pages de 9 éléments + « page suivante ») ; `:1402-1414` ; `:1886`.

a) FR et EN, ancien :

````
veafRadio.RadioMenuName = "VEAF"
````

FR et EN, nouveau :

````
veafRadio.RadioMenuName = "menu.radio.root"  -- i18n key of the menu title
````

b) Ordre racine.

FR, ancien :

````
(zones de combat, météo, moyens en premier ; MISSION CAS en dernier)
````

FR, nouveau :

````
(campagne, zones de combat, météo, moyens en premier ; MISSION CAS en dernier)
````

EN, ancien :

````
(combat zones, weather, assets first; CAS MISSION last)
````

EN, nouveau :

````
(campaign, combat zones, weather, assets first; CAS MISSION last)
````

c) addSecuredCommandToSubmenu.

FR, ancien :

````
**Description :** La commande n'apparaît que si l'utilisateur a l'habilitation de sécurité.
````

FR, nouveau :

````
**Description :** La commande apparaît pour tous ; au clic, elle est refusée si l'utilisateur n'a pas le niveau de sécurité requis.
````

EN, ancien :

````
**Description:** Command only appears if user has security clearance.
````

EN, nouveau :

````
**Description:** The command shows for everyone; on click, it is refused if the user lacks the required security level.
````

d) markTextAnalysis (FR et EN, bloc identique).

Ancien :

````
  frequencies = table,     -- Array of frequencies (MHz)
  modulations = table,     -- Array of "AM"/"FM"
  name = string,           -- Transmission name
````

Nouveau :

````
  frequencies = string,    -- Comma-separated frequencies in MHz (default "251")
  modulations = string,    -- Comma-separated "AM"/"FM" (default "AM")
  name = string,           -- Transmission name (default "SRS")
````

e) refreshRadioMenu (titre inchangé).

FR, ancien :

````
Reconstruit le menu radio (différé).
````

FR, nouveau :

````
Reconstruit le menu radio (différé).

**Signature complète :** `veafRadio.refreshRadioMenu(dontDelay)` — avec `dontDelay` à `true`, la reconstruction est immédiate.
````

EN, ancien :

````
Rebuild radio menu (delayed).
````

EN, nouveau :

````
Rebuild radio menu (delayed).

**Full signature:** `veafRadio.refreshRadioMenu(dontDelay)` — with `dontDelay` set to `true`, the rebuild is immediate.
````

f) addPaginatedRadioElements (titre inchangé).

FR, ancien :

````
- `menu` (menu) — Menu cible
- `buildFunction` (function) — Fonction de construction de chaque élément
- `elements` (table) — Tableau d'éléments
- `sortKey` (string, optionnel) — Clé de tri
- `sortField` (string, optionnel) — Champ de tri

**Retourne :** Rien

**Description :** Crée des pages de 10 éléments avec navigation suivant/précédent.
````

FR, nouveau :

````
**Signature réelle :** `veafRadio.addPaginatedRadioElements(radioMenu, addCommandToSubmenuMethod, elements, titleAttribute, sortAttribute)`

- `radioMenu` (menu) — Menu cible
- `addCommandToSubmenuMethod` (function) — Obligatoire : fonction appelée pour ajouter chaque élément au menu
- `elements` (table) — Éléments, indexés par nom
- `titleAttribute` (string, optionnel) — Champ du titre de l'élément ; défaut `"title"`
- `sortAttribute` (string, optionnel) — Champ de tri ; défaut `"sort"`, à défaut le nom de l'élément

**Retourne :** Rien

**Description :** Une page contient 9 éléments et une entrée « page suivante » ; il n'y a pas d'entrée « page précédente ».
````

EN, ancien :

````
- `menu` (menu) - Target menu
- `buildFunction` (function) - Function to build each element
- `elements` (table) - Array of elements
- `sortKey` (string, optional) - Sort key
- `sortField` (string, optional) - Sort field

**Returns:** None

**Description:** Creates pages of 10 items with next/previous navigation.
````

EN, nouveau :

````
**Actual signature:** `veafRadio.addPaginatedRadioElements(radioMenu, addCommandToSubmenuMethod, elements, titleAttribute, sortAttribute)`

- `radioMenu` (menu) - Target menu
- `addCommandToSubmenuMethod` (function) - Mandatory: function called to add each element to the menu
- `elements` (table) - Elements, keyed by name
- `titleAttribute` (string, optional) - Field holding the element's title; default `"title"`
- `sortAttribute` (string, optional) - Sort field; default `"sort"`, falling back to the element's name

**Returns:** None

**Description:** A page holds 9 items and a "next page" entry; there is no "previous page" entry.
````

Note : l'ancien bloc commence après la ligne `**Paramètres :**` / `**Parameters:**`, qu'on garde.
Le nouveau texte met la signature sous ce titre de paramètres ; si l'on préfère, déplacer la ligne de signature au-dessus de `**Paramètres :**`.

g) initialize (titre inchangé).

FR, ancien :

````
Initialise le module radio.
````

FR, nouveau :

````
Initialise le module radio.

**Signature complète :** `veafRadio.initialize(skipHelpMenus, dontCreateMenus)`
````

EN, ancien :

````
Initialize radio module.
````

EN, nouveau :

````
Initialize radio module.

**Full signature:** `veafRadio.initialize(skipHelpMenus, dontCreateMenus)`
````

### 2.27 veafWeather — paramètre `density` des trois brouillards

Preuve : `src/scripts/veaf/veafWeather.lua:1742, 1751, 1761` (dernier paramètre `density`) ; `:1792-1800` (valeurs `"heavy"`, `"medium"`, `"medium_low"`, `"sparse"`) ; `veafI18n.lua:1990-2002` (clés `weather.fog_density.*`).
Les titres ne changent pas ; ajouter le paramètre en fin de liste.

FR, ancien (static) :

````
- `thickness` (number) — Épaisseur (mètres)
- `visibility` (number) — Visibilité (mètres)

**Retourne :** Un objet brouillard

##### `veafWeather.createDynamicFog(name, baseFactor, notAnimated)`
````

FR, nouveau :

````
- `thickness` (number) — Épaisseur (mètres)
- `visibility` (number) — Visibilité (mètres)
- `density` (string) — Libellé de densité : `"heavy"`, `"medium"`, `"medium_low"` ou `"sparse"` (clé i18n `weather.fog_density.*`)

**Retourne :** Un objet brouillard

##### `veafWeather.createDynamicFog(name, baseFactor, notAnimated)`
````

FR, ancien (dynamic) :

````
- `notAnimated` (boolean, optionnel) — Si `true`, le brouillard n'est pas animé
````

FR, nouveau :

````
- `notAnimated` (boolean, optionnel) — Si `true`, le brouillard n'est pas animé
- `density` (string) — Libellé de densité, comme pour `createStaticFog`
````

FR, ancien (animated) :

````
- `minutes` (number) — Durée de l'animation (minutes)
- `thickness` (number) — Épaisseur (mètres)
- `visibility` (number) — Visibilité (mètres)
````

FR, nouveau :

````
- `minutes` (number) — Durée de l'animation (minutes)
- `thickness` (number) — Épaisseur (mètres)
- `visibility` (number) — Visibilité (mètres)
- `density` (string) — Libellé de densité, comme pour `createStaticFog`
````

EN, ancien (static) :

````
- `thickness` (number) - Thickness (meters)
- `visibility` (number) - Visibility (meters)

**Returns:** A fog object

##### `veafWeather.createDynamicFog(name, baseFactor, notAnimated)`
````

EN, nouveau :

````
- `thickness` (number) - Thickness (meters)
- `visibility` (number) - Visibility (meters)
- `density` (string) - Density label: `"heavy"`, `"medium"`, `"medium_low"` or `"sparse"` (i18n key `weather.fog_density.*`)

**Returns:** A fog object

##### `veafWeather.createDynamicFog(name, baseFactor, notAnimated)`
````

EN, ancien (dynamic) :

````
- `notAnimated` (boolean, optional) - If `true`, the fog is not animated
````

EN, nouveau :

````
- `notAnimated` (boolean, optional) - If `true`, the fog is not animated
- `density` (string) - Density label, as for `createStaticFog`
````

EN, ancien (animated) :

````
- `minutes` (number) - Animation duration (minutes)
- `thickness` (number) - Thickness (meters)
- `visibility` (number) - Visibility (meters)
````

EN, nouveau :

````
- `minutes` (number) - Animation duration (minutes)
- `thickness` (number) - Thickness (meters)
- `visibility` (number) - Visibility (meters)
- `density` (string) - Density label, as for `createStaticFog`
````

### 2.28 dcsUnits — ligne Version et valeurs de `kind`

Preuve : `src/scripts/veaf/dcsUnits.lua:20-21` (`dcsUnits.Version = "datamine-c2e958cb"`, provenance du datamine) ; valeurs de `kind` relevées dans le fichier : `air`, `infantry`, `naval`, `static`, `vehicle`.
La ligne ne doit plus commencer par `**Version` : sinon le tampon de déploiement (`^(\*\*Version\s*:?\*\*)`) la réécrit avec la version de VMCT.

FR, ancien :

````
**Version :** datamine-dc7d15e8
````

FR, nouveau :

````
Les données viennent d'un datamine de DCS ; sa référence est dans `dcsUnits.Version` (par exemple `datamine-c2e958cb`).
````

EN, ancien :

````
**Version:** datamine-dc7d15e8
````

EN, nouveau :

````
The data comes from a DCS datamine; its reference is in `dcsUnits.Version` (for example `datamine-c2e958cb`).
````

FR, ancien :

````
  kind = "static",                 -- Genre ("static", "vehicle", "plane", etc.)
````

FR, nouveau :

````
  kind = "static",                 -- Genre : "air", "infantry", "naval", "static" ou "vehicle"
````

EN, ancien :

````
  kind = "static",                 -- Kind ("static", "vehicle", "plane", etc.)
````

EN, nouveau :

````
  kind = "static",                 -- Kind: "air", "infantry", "naval", "static" or "vehicle"
````

### 2.29 Historique des versions — section inventée, à supprimer

Preuve : aucune version par module dans le code ; `src/scripts/veaf/veaf.lua:25` ne porte que `BuildVersion`.
Le pied « v6.5.25 » reste.
Aucune entrée de table des matières ne pointe vers cette section (vérifié par grep).

FR, ancien :

````
## Historique des versions

- **v1.57.0** (veaf.lua) — Dernière version de la bibliothèque racine
- **v1.59.3** (veafSpawn.lua) — Dernière version du système de spawn
- **v2.2.1** (veafCombatMission.lua) — Dernière version du système de mission
- **v1.15.3** (veafCasMission.lua) — Dernière version du système CAS

---

## Crédits
````

FR, nouveau :

````
## Crédits
````

EN, ancien :

````
## Version History

- **v1.57.0** (veaf.lua) - Latest core utilities
- **v1.59.3** (veafSpawn.lua) - Latest spawn system
- **v2.2.1** (veafCombatMission.lua) - Latest mission system
- **v1.15.3** (veafCasMission.lua) - Latest CAS system

---

## Credits
````

EN, nouveau :

````
## Credits
````

### 2.30 Annexe « Patrons courants » — commandes de spawn sans genre

Preuve : `src/scripts/veaf/veafSpawnParser.lua` (`veafSpawn.CommandDescriptors` : `_spawn` exige un genre, `group`, `unit`… ; `sa6` est un alias de groupe).
`_spawn, name F-16C, group 2` ne correspond à aucune commande.

FR et EN, ancien (même ligne dans les deux fichiers ; en EN, elle existe aussi en section executeCommand, traitée en 1.17) :

````
veafSpawn.executeCommand(pos, "_spawn, name F-16C, group 2, hdg 270", coalition.side.BLUE)
````

FR et EN, nouveau :

````
veafSpawn.executeCommand(pos, "_spawn group, name sa6, hdg 270", coalition.side.BLUE)
````

FR et EN, ancien :

````
veafInterpreter.executeCommandOnUnit("SpawnTrigger1", "_spawn, name F-16C, group 2")
````

FR et EN, nouveau :

````
veafInterpreter.executeCommandOnUnit("SpawnTrigger1", "_spawn group, name sa6")
````

### 2.31 EN seulement — lignes `**Version:** (varies)` de veafWeather et veafTime

Preuve : aucune version par module dans le code ; la ligne n'existe pas en FR ; le tampon de déploiement réécrirait toute ligne qui commence par `**Version`.
Deux occurrences, sous `**Module ID:** `WEATHER`` (EN ~4280) et `**Module ID:** `TIME`` (EN ~4393).

EN, ancien (première) :

````
**Module ID:** `WEATHER`

**Version:** (varies)

````

EN, nouveau :

````
**Module ID:** `WEATHER`

````

EN, ancien (seconde) :

````
**Module ID:** `TIME`

**Version:** (varies)

````

EN, nouveau :

````
**Module ID:** `TIME`

````

---

## Hors liste — les deux sections nouvelles (à rédiger, pas de texte prêt)

La demande initiale ajoutait deux sections, FR et EN, avec leur entrée de table des matières.
Je n'ai pas de texte prêt : ce sont des rédactions, pas des corrections, et le code est gros (`veafTransportMission.lua` : 1 507 lignes ; `veafSkynetIadsHelper.lua` : 4 680 lignes).

Entrées de table des matières, prêtes (la table est dans la moitié de l'autre agent, lignes ~26-31) :

FR, après `   - [veafCasMission.lua](#veafcasmissionlua) — Missions CAS` :

````
   - [veafTransportMission.lua](#veaftransportmissionlua) — Missions de transport
````

FR, après `   - [veafCarrierOperations.lua](#veafcarrieroperationslua) — Opérations porte-avions` :

````
   - [veafSkynetIadsHelper.lua](#veafskynetiadshelperlua) — Réseaux de défense aérienne Skynet
````

EN, après `   - [veafCasMission.lua](#veafcasmissionlua) - CAS missions` :

````
   - [veafTransportMission.lua](#veaftransportmissionlua) - Transport missions
````

EN, après `   - [veafCarrierOperations.lua](#veafcarrieroperationslua) - Carrier ops` :

````
   - [veafSkynetIadsHelper.lua](#veafskynetiadshelperlua) - Skynet air defence networks
````

Matière pour la rédaction, relevée dans le code :

- `veafTransportMission` : `Id = "TRANSPORTMISSION"` (:21), `Keyphrase = "_transport"` (:29), `RadioMenuName = "menu.transportmission.root"` (:57), ADF 550 kHz (:61), fonctions publiques `markTextAnalysis` (:193), `generateTransportMission(targetSpot, size, defense, blocade, from)` (:314), `followCampaignOwner(airbaseName, side, announce)` (:1134), `followCampaignObjective(name, point, radius, side, atLoad, displayName)` (:1241), `initializeAllHelosInCTLD` (:688), `initializeAllLogisticInCTLD` (:1342), `initialize()` (:1497).
- `veafSkynetIadsHelper` : la table est `veafSkynet` (`Id = "SKYNET"`, :19) ; points d'entrée probables pour un mission maker : `getNetwork` (:784), `getIADS` (:793), `declareSpawn(groupName, skynetOption)` (:1121), `setDynamicSpawn(networkName, bEnabled)` (:1353), et les réglages `GroupIntegrationMode` (:76), `PointDefenceMode` (:89), `LastLineOfDefence*` (:112-121).
  Les fonctions de création de réseau sont plus bas dans le fichier, non relevées.

Le titre `### veafTransportMission.lua` donne l'ancre `#veaftransportmissionlua` ; `### veafSkynetIadsHelper.lua` donne `#veafskynetiadshelperlua` : même forme que les entrées existantes.
