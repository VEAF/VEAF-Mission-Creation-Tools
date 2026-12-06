------------------------------------------------------------------
-- VEAF mission database for DCS World
-- By Zip (2026)
--
-- Features:
-- ---------
-- * Allocate unit ids for the objects VEAF creates at runtime
--
-- This module is the home of what VEAF needs to know about the mission itself. It starts with the id
-- allocator (DROP-MIST ticket 04); the mission index, the spawned-name registry and the player roster
-- follow in ticket 05.
------------------------------------------------------------------

-------------------------------------------------------------------------------------------------------------------------------------------------------------
-- Global settings. Stores the script constants
-------------------------------------------------------------------------------------------------------------------------------------------------------------

--- Identifier. All output in DCS.log will start with this.
veafMissionDb = {}

--- Identifier. All output in the log will start with this.
veafMissionDb.Id = "MISSIONDB"

-- trace level, specific to this module (uncomment for debugging)
--veafMissionDb.LogLevel = "trace"

--- Where VEAF's own unit ids start.
---
--- Ids have to avoid three things: the ones the Mission Editor already assigned (three or four digits
--- in practice), the 6900–30000 band DCS reserves, and — for as long as MiST is still injected
--- alongside us — the ids MiST hands out itself.
---
--- MiST's counter starts at the highest id in the mission and, once past 6900, jumps to 30000 and
--- climbs from there. Starting at 200000 means MiST would have to allocate 170 000 units in a single
--- session before it could reach us. This is a quantitative guarantee, not a structural one; it stops
--- mattering when the injection is dropped and MiST no longer allocates anything.
veafMissionDb.FIRST_UNIT_ID = 200000

-------------------------------------------------------------------------------------------------------------------------------------------------------------
-- Do not change anything below unless you know what you are doing!
-------------------------------------------------------------------------------------------------------------------------------------------------------------

veaf.loggers.new(veafMissionDb.Id, veafMissionDb.LogLevel)

--- The last unit id handed out.
veafMissionDb.lastUnitId = veafMissionDb.FIRST_UNIT_ID - 1

--- A unit id no object in this mission is using.
---
--- @return number
function veafMissionDb.getNextUnitId()
  veafMissionDb.lastUnitId = veafMissionDb.lastUnitId + 1
  return veafMissionDb.lastUnitId
end

-------------------------------------------------------------------------------------------------------------------------------------------------------------
-- The editor snapshot
--
-- Every group and unit placed in the Mission Editor, read once from `env.mission` and never refreshed.
-- This is what a *mission record* is: it exists for a unit that has not spawned yet and for one
-- already destroyed, which is exactly why `Unit.getByName` is not a replacement for it — that answers
-- a live object or nothing.
-------------------------------------------------------------------------------------------------------------------------------------------------------------

--- Unit records by unit name. Built by `veafMissionDb.buildSnapshot`.
veafMissionDb.unitsByName = {}

--- Unit records by **editor** unit id.
---
--- Not interchangeable with the name index, and the difference bites: this holds what the Mission
--- Editor placed, so a unit VEAF spawned at runtime has an id and no entry here. MiST's
--- `DBs.unitsById` mixed both, being refreshed twenty times a second; this one is the editor snapshot,
--- like everything else in this module.
veafMissionDb.unitsById = {}

--- Group records by group name.
veafMissionDb.groupsByName = {}

--- Group records by group id.
veafMissionDb.groupsById = {}

--- Countries that have pre-placed units, by coalition name:
--- `{ blue = { usa = { countryId = 2, country = "usa" } } }`. Read by `veaf`'s country/coalition
--- tables, which want nothing more than the id and the name.
veafMissionDb.countriesByCoalition = {}

--- Mission-editor group categories that hold units, in `env.mission.coalition[side].country[i]`.
veafMissionDb.UNIT_CATEGORIES = { "plane", "helicopter", "vehicle", "ship", "static" }

--- Mission-file coalition keys to the `coalition.side` constant they name.
---
--- The two vocabularies disagree on one word: the mission table calls the third side **`neutrals`**
--- and the scripting API calls it **`NEUTRAL`**, so `coalition.side[string.upper(coalitionName)]`
--- answers nil for it and every neutral group was indexed with no `coalitionId` at all. `red` and
--- `blue` happen to match, which is why it went unnoticed.
veafMissionDb.COALITION_SIDE_BY_MISSION_KEY = {
  red = "RED",
  blue = "BLUE",
  neutrals = "NEUTRAL",
  neutral = "NEUTRAL",
}

--- Read one unit out of a mission-editor group.
---
--- The fields are the ones VEAF actually reads — `veafInterpreter` documents its own set as
--- *"x, y, alt, coalitionId, groupName"*, `veafGrass` and `veafMove` want `type`, `veafAirWaves` and
--- `veafQraCore` want `coalition` and `category`. Nothing else is carried: a field nobody reads is a
--- field that goes stale unnoticed.
---
--- `x` and `y` are the mission-table shape, `y` being the easting — see docs/agents/dcs-coordinates.md.
---
--- @param unitData table the unit as `env.mission` holds it
--- @param groupData table the group it belongs to
--- @param context table coalition, coalitionId, country, countryId, category
--- @return table the record
local function unitRecord(unitData, groupData, context)
  return {
    unitName = unitData.name,
    unitId = unitData.unitId,
    groupName = groupData.name,
    groupId = groupData.groupId,
    type = unitData.type,
    -- The DCS sub-type of a **static** object: `Ships`, `Fortifications`, `Heliports`, `Cargos`…
    --
    -- Not to be confused with `categoryStatic`, one letter-order away, which `veafDcsSpawner.addStatic`
    -- reads off the object it is about to *create* and hoists onto `category`. This one describes what
    -- the Mission Editor holds. Keeping them apart is deliberate: reusing that name here would make a
    -- respawned static submit `category = "Ships"` instead of `"static"`, which is a behaviour change
    -- nothing in this lot measured. Noted by the review of #933.
    -- Under its own key, never over `category`, which every caller reads as the mission-table section
    -- the group came from (`plane`, `vehicle`, `ship`, `static`).
    --
    -- FIX-SPAWN-ANCHOR-AND-STATIC-SHIPS ticket 03: a ship placed as a static object is in the
    -- `static` section, so it read as "static" everywhere and the spawn-point search looked for dry
    -- land — dragging a hull onto the quay, and the terrain check then accepted it because `static`
    -- resolves to "any surface". The group case failed loudly; this one was silent.
    staticCategory = unitData.category,
    x = unitData.x,
    y = unitData.y,
    alt = unitData.alt,
    heading = unitData.heading,
    skill = unitData.skill,
    -- The editor's COLD AT START. `veafDcsSpawner.addGroup` defaults a ground unit to warm, so a record
    -- that dropped this key turned every vehicle the mission maker ticked cold warm on respawn.
    coldAtStart = unitData.coldAtStart,
    -- The editor's callsign: a table for a western aircraft (`{ 1, 1, 1, name = "Magic11" }`), a number for an eastern
    -- one. A unit submitted without one is accepted, then every radio call of an AWACS or a tanker fails in DCS's
    -- speech, "Callname -1 not found" (Campagne server, 2026-11-22, FIX-CAMPAIGN-SIXTH-SERVER-FLIGHT ticket 05).
    callsign = unitData.callsign,
    coalition = context.coalition,
    coalitionId = context.coalitionId,
    category = context.category,
    country = context.country,
    countryId = context.countryId,
    -- The loadout, **by reference** into `env.mission` and never copied — which is what MiST did too:
    -- `mist.getPayload` ends with `return unitData.payload`. Holding the reference costs a pointer per
    -- unit, where a copy would cost 10% of the mission file (287 KB measured on a 435-unit mission).
    -- It is needed because `addGroup` fills in the loadout of an aircraft spawned without one, and
    -- `veafSpawnCore` builds AIRPLANE groups with no payload field at all.
    payload = unitData.payload,
  }
end

--- Walk `env.mission` and index every pre-placed group and unit.
---
--- Runs once. MiST refreshed its equivalent twenty times a second over every unit in the mission; the
--- tables that refresh fed are ones VEAF never read, and the ones it does read describe what the
--- Mission Editor holds, which does not change while the mission runs.
function veafMissionDb.buildSnapshot()
  veafMissionDb.unitsByName = {}
  veafMissionDb.unitsById = {}
  veafMissionDb.groupsByName = {}
  veafMissionDb.groupsById = {}
  veafMissionDb.countriesByCoalition = {}

  if not env.mission or not env.mission.coalition then
    veaf.loggers.get(veafMissionDb.Id):warn("no env.mission.coalition to index")
    return
  end

  for coalitionName, coalitionData in pairs(env.mission.coalition) do
    if type(coalitionData) == "table" and coalitionData.country then
      local sideName = veafMissionDb.COALITION_SIDE_BY_MISSION_KEY[string.lower(coalitionName)] or string.upper(coalitionName)
      local coalitionId = coalition.side[sideName]
      veafMissionDb.countriesByCoalition[coalitionName] = veafMissionDb.countriesByCoalition[coalitionName] or {}
      for _, countryData in pairs(coalitionData.country) do
        if countryData.name then
          veafMissionDb.countriesByCoalition[coalitionName][countryData.name] = { countryId = countryData.id, country = countryData.name }
        end
        for _, category in ipairs(veafMissionDb.UNIT_CATEGORIES) do
          local categoryData = countryData[category]
          if type(categoryData) == "table" and type(categoryData.group) == "table" then
            for _, groupData in pairs(categoryData.group) do
              if type(groupData) == "table" and groupData.name then
                local context = {
                  coalition = coalitionName,
                  coalitionId = coalitionId,
                  country = countryData.name,
                  countryId = countryData.id,
                  category = category,
                }
                local group = {
                  groupName = groupData.name,
                  groupId = groupData.groupId,
                  coalition = coalitionName,
                  coalitionId = coalitionId,
                  category = category,
                  country = countryData.name,
                  countryId = countryData.id,
                  units = {},
                  -- The route, by reference like the payload above. `veaf.getGroupRoute` projects it
                  -- into the ten fields a caller reads; MiST walked `env.mission` from scratch on every
                  -- call to reach the same table.
                  route = groupData.route,
                  -- FIX-TRIPACK-FIELD-REPORTS ticket 05: the group-level fields a clone or a respawn
                  -- needs to reproduce faithfully. This record carried none of them, so a cloned QRA
                  -- flight reached DCS with its per-waypoint engagement intact and no mission task at
                  -- all. `nil` when the editor never set one, so `addGroup`'s own default
                  -- (`hidden` -> false) still applies to a group with no editor record.
                  --
                  -- **Not a straight restoration, and the first version of this comment said it was.**
                  -- MiST's editor database carried seven of these — `task`, `hidden`, `radioSet`,
                  -- `uncontrolled`, `frequency`, `modulation`, `startTime` (mist.lua:264). It carried
                  -- neither `taskSelected` nor `communication`: both appear **zero** times in
                  -- `mist.lua`, so they are new design. And `startTime`, which MiST did carry, is
                  -- deliberately left out — a spawn decides its own timing. Corrected after the
                  -- post-merge review of #918.
                  --
                  -- The **teleport** is not in this list any more either: `getCurrentGroupData` reads
                  -- this record and then clears `uncontrolled` and `hidden`, which is where MiST drew
                  -- the same line (mist.lua:1040). See FIX-SPAWN-ANCHOR-AND-STATIC-SHIPS ticket 02.
                  task = groupData.task,
                  taskSelected = groupData.taskSelected,
                  uncontrolled = groupData.uncontrolled,
                  frequency = groupData.frequency,
                  modulation = groupData.modulation,
                  communication = groupData.communication,
                  radioSet = groupData.radioSet,
                  hidden = groupData.hidden,
                  -- The Mission Editor writes the three hide flags together, and this record carried
                  -- one of them — so everything VEAF put back on the map came back on every datalink
                  -- display and in the planner, whatever DCS does with `hidden` itself. Measured on
                  -- the mission attached to #953: 446 of its 469 groups carry all three.
                  hiddenOnMFD = groupData.hiddenOnMFD,
                  hiddenOnPlanner = groupData.hiddenOnPlanner,
                  -- The whole editor table for this group, by reference for the same reason as the
                  -- route. This is what `veaf.getGroupData` hands back: its callers read fields no
                  -- record projects and none of them the same ones — a unit's `callsign` for a
                  -- carrier's ATC, among others. Projecting that whole set would be a second copy of
                  -- the mission to keep in step, so the record carries the door rather than the rooms.
                  missionData = groupData,
                }
                -- **`ipairs`, and the order it preserves is load-bearing.** `pairs` walks a Lua table in
                -- hash order, so the units of every record came out shuffled — and a group respawned
                -- from a record is submitted to `coalition.addGroup` in that order.
                --
                -- Measured in game on 2026-09-09, against DCS itself through the bridge: a SAM group
                -- whose **first** unit is not its radar is created with **no sensors at all**, on every
                -- unit. `Unit.getSensors()` answers nil, so Skynet reads a detection range of zero,
                -- the site never considers a target in range, never goes live and never fires — and it
                -- is counted under `Raddest` on the status page, because `isRadarWorking()` goes
                -- through `getSensors()` too. Both of #946's symptoms, from this one word.
                --
                -- Proved in both directions rather than argued: five units in the record's shuffled
                -- order gave 0/5 units with sensors; the *same five* with the radar moved back to first
                -- gave 5/5; and a two-unit group that worked was broken by putting the launcher first.
                -- Eleven other probes cleared `coldAtStart`, `playerCanDrive`, `unitId`, `groupId`,
                -- `missionData`, `route`, `task`, the coordinates and `coalition.addGroup` itself.
                --
                -- It is not only the sensors: everything that anchors on "unit 1" of a respawned group
                -- — the spawn offset of FIX-TRIPACK-FIELD-REPORTS ticket 04 among them — was anchoring
                -- on whichever unit the hash order happened to put there.
                for _, unitData in ipairs(groupData.units or {}) do
                  if unitData.name then
                    local record = unitRecord(unitData, groupData, context)
                    veafMissionDb.unitsByName[record.unitName] = record
                    if record.unitId then
                      veafMissionDb.unitsById[record.unitId] = record
                    end
                    table.insert(group.units, record)
                  end
                end
                veafMissionDb.groupsByName[group.groupName] = group
                if group.groupId then
                  veafMissionDb.groupsById[group.groupId] = group
                end
              end
            end
          end
        end
      end
    end
  end

  veaf.loggers.get(veafMissionDb.Id):info(
    string.format(
      "indexed %d pre-placed groups and %d units",
      veaf.length(veafMissionDb.groupsByName),
      veaf.length(veafMissionDb.unitsByName)
    )
  )
end

--- The mission record of a unit, or nil.
--- @param unitName string
--- @return table|nil
function veafMissionDb.getUnitRecord(unitName)
  return veafMissionDb.unitsByName[unitName]
end

--- The mission record of a unit, by its **editor** id, or nil.
---
--- Answers nothing for a unit spawned at runtime: those have ids but no editor record. A caller that
--- needs either must ask by name first — see the note on `unitsById`.
--- @param unitId number
--- @return table|nil
function veafMissionDb.getUnitRecordById(unitId)
  return veafMissionDb.unitsById[unitId]
end

--- The mission record of a group, or nil.
--- @param groupName string
--- @return table|nil
function veafMissionDb.getGroupRecord(groupName)
  return veafMissionDb.groupsByName[groupName]
end

--- The group record behind the name of a **live object**, or nil.
---
--- A static object answers, at runtime, to the name of its *unit*; the snapshot is keyed by *group*
--- name, and the two are only the same when nothing was ever duplicated in the Mission Editor — a
--- copy of `Sandbag 02-4` holds a unit called `Sandbag 02-4-1`. Every caller that starts from a live
--- object and needs its editor definition therefore has to try both, which is what this does: the
--- group of that name, else the group the unit of that name belongs to.
---
--- FIX-STATIC-RESPAWN-BY-UNIT-NAME: without it, `VeafGroupSpawn` answered `no group data` and a
--- combat zone's statics — destroyed on deactivation, since `StaticObject.getByName` *does* take the
--- unit name — were never put back. Twelve such lines in the log attached to #953.
---
--- `getGroupRecord` is deliberately left narrow: `veafMove` asks it whether a group of some name
--- exists, and a lookup that also answers for unit names would make that question lie.
--- @param objectName string a group name, or the name of one of its units
--- @return table|nil
function veafMissionDb.getGroupRecordForObject(objectName)
  if not objectName then
    return nil
  end
  local record = veafMissionDb.groupsByName[objectName]
  if record then
    return record
  end
  -- Named `unit`, not `unitRecord`: that one is the module-local builder above, and shadowing it here
  -- would work and would read as a mistake.
  local unit = veafMissionDb.unitsByName[objectName]
  return unit and veafMissionDb.groupsByName[unit.groupName] or nil
end

--- The mission record of a group, by its editor id, or nil.
--- @param groupId number
--- @return table|nil
function veafMissionDb.getGroupRecordById(groupId)
  return veafMissionDb.groupsById[groupId]
end

--- Every pre-placed unit record, keyed by unit name.
--- @return table
function veafMissionDb.getAllUnitRecords()
  return veafMissionDb.unitsByName
end

--- Every pre-placed group record, keyed by group name.
--- @return table
function veafMissionDb.getAllGroupRecords()
  return veafMissionDb.groupsByName
end

--- Countries that have pre-placed units, by coalition name.
--- @return table
function veafMissionDb.getCountriesByCoalitionFromMission()
  return veafMissionDb.countriesByCoalition
end

--- A coalition's bullseye, as the mission-table vec2 the Mission Editor stores.
---
--- Straight out of `env.mission`; MiST copied the same two numbers into a table of its own at startup
--- and never touched them again.
---
--- A keyed read rather than a walk, so it has no coalition filter to get wrong — but the key is the
--- **mission-file** name, and the third side is spelled `neutrals` there, not `neutral`.
---
--- @param coalitionName string "blue", "red" or "neutrals" — as `env.mission.coalition` keys them
--- @return table|nil `{ x, y }`, or nil when the mission declares no bullseye for that side
function veafMissionDb.getBullseye(coalitionName)
  local coalitionData = env.mission and env.mission.coalition and env.mission.coalition[coalitionName]
  return coalitionData and coalitionData.bullseye
end

-------------------------------------------------------------------------------------------------------------------------------------------------------------
-- The player roster
--
-- Who is a human slot. Unlike the snapshot this one is refreshed, because DCS **dynamic slots** create
-- player units that were never in `env.mission` — a walk over skill `Client` / `Player` alone would
-- lose them, silently, in exactly the missions that use the feature.
-------------------------------------------------------------------------------------------------------------------------------------------------------------

--- Human unit records by unit name: the editor's slots plus any dynamic ones seen since.
veafMissionDb.humansByName = {}

--- Mission-editor skills that mark a slot as playable.
veafMissionDb.PLAYER_SKILLS = { Client = true, Player = true }

--- Group categories a player can occupy. Ground and naval slots exist, and every consumer of this
--- roster filters on `category` itself.
veafMissionDb.PLAYER_GROUP_CATEGORIES = {
  [Group.Category.AIRPLANE] = "plane",
  [Group.Category.HELICOPTER] = "helicopter",
  [Group.Category.GROUND] = "vehicle",
  [Group.Category.SHIP] = "ship",
}

--- Is this a real pilot's name?
---
--- Written out rather than `if unit:getPlayerName() then`: DCS is not documented on whether an AI unit
--- answers nil or an empty string, and **an empty string is truthy in Lua**. This form is right either
--- way. (`veafAirWaves` had the short form; DCS-SESSION-TODO item 22 is about measuring which it is.)
---
--- @param unit table a DCS unit
--- @return boolean
local function hasPlayerName(unit)
  local name = unit.getPlayerName and unit:getPlayerName()
  return name ~= nil and name ~= ""
end

--- Index the human slots the Mission Editor declares.
local function indexEditorSlots()
  for unitName, record in pairs(veafMissionDb.unitsByName) do
    if record.skill and veafMissionDb.PLAYER_SKILLS[record.skill] then
      veafMissionDb.humansByName[unitName] = record
    end
  end
end

--- Add the players DCS created outside the Mission Editor — dynamic slots.
---
--- This is the sweep `veafAirWaves` used to run by hand, under the comment *"Dynamic slot players via
--- DCS coalition API (not tracked by mist)"*. It belongs here, once, rather than in each consumer.
---
--- Red and blue only, on purpose: a dynamic slot comes from an airfield's warehouse linking an aircraft
--- type to a dynamic-spawn template, and the shipped template catalogue holds none for the neutral side,
--- so no mission the tools build can offer one. Whether DCS would offer a neutral dynamic slot at all is
--- not established: the 2026-10-03 try had no neutral aircraft to offer. A mission that adds neutral
--- templates by hand would need NEUTRAL here, and the coalition
--- label below, which reads anything not red as blue, corrected with it.
function veafMissionDb.refreshDynamicSlots()
  for _, coalitionId in pairs({ coalition.side.RED, coalition.side.BLUE }) do
    for categoryId, categoryName in pairs(veafMissionDb.PLAYER_GROUP_CATEGORIES) do
      local groups = coalition.getGroups(coalitionId, categoryId) or {}
      for _, group in pairs(groups) do
        for _, unit in pairs(group:getUnits() or {}) do
          local unitName = unit:getName()
          if unitName and not veafMissionDb.humansByName[unitName] and hasPlayerName(unit) then
            veafMissionDb.humansByName[unitName] = {
              unitName = unitName,
              groupName = group:getName(),
              groupId = group:getID(),
              coalition = coalitionId == coalition.side.RED and "red" or "blue",
              coalitionId = coalitionId,
              category = categoryName,
              dynamicSlot = true,
            }
            veaf.loggers.get(veafMissionDb.Id):debug("dynamic slot player in [%s]", veaf.p(unitName))
          end
        end
      end
    end
  end
end

--- Is this unit name a human slot?
---
--- The roster answers first. When it does not know the name, DCS is asked about that one unit rather
--- than sweeping every group: a dynamic-slot player is a human the moment he is in the seat, and the
--- callers of this are event handlers that run at exactly that moment — waiting for the next full
--- sweep would mean not recognising him until something else asked who was flying.
---
--- @param unitName string
--- @return boolean
function veafMissionDb.isHumanUnit(unitName)
  if veafMissionDb.humansByName[unitName] ~= nil then
    return true
  end
  local unit = unitName and Unit.getByName(unitName)
  return unit ~= nil and hasPlayerName(unit)
end

--- Every human unit record, keyed by unit name, dynamic slots included.
---
--- The dynamic sweep runs here rather than on a timer: the roster is read when something needs to know
--- who is flying, and that is the moment the answer has to be current.
---
--- @return table
function veafMissionDb.getAllHumanRecords()
  veafMissionDb.refreshDynamicSlots()
  return veafMissionDb.humansByName
end

-------------------------------------------------------------------------------------------------------------------------------------------------------------
-- The spawned-name registry
--
-- Not an index of what exists — a record of the names VEAF has taken, so a group can be spawned again
-- under a name it used before. `veafSpawnAircraft` used to reach into `mist.DBs` and delete two
-- entries by hand for exactly this.
-------------------------------------------------------------------------------------------------------------------------------------------------------------

--- Names currently taken by something VEAF spawned.
---
--- `takeSpawnedName` and `isNameTaken` have no caller yet: the thing that decides whether a spawn's
--- name is free is `dynAdd`, which is still MiST's until ticket 07 ports it. They are here because the
--- registry is one of this ticket's three bricks and ticket 07 is written against it.
veafMissionDb.spawnedNames = {}

--- Remember that we have taken a name.
--- @param name string
function veafMissionDb.takeSpawnedName(name)
  if name then
    veafMissionDb.spawnedNames[name] = true
  end
end

--- Give a name back, so the next spawn may use it again.
---
--- This replaces `veafSpawnAircraft`'s hand-deletion of `mist.DBs.unitsByName[x]` and
--- `groupsByName[x]`, which existed so a dead AFAC's callsign could be reused.
---
--- It used to clear MiST's tables as well, because MiST was still the thing that refused a name it
--- had seen: `clone` reached DCS through `mist.teleportToPoint`. Ticket 07 replaced that path with
--- `veafDcsSpawner`, so the only authority on whether a name is free is now `isNameTaken`, which
--- reads this module's own tables. Those two lines went with the teleport port, as the comment they
--- carried said they would.
---
--- @param name string
--- @return boolean true when the name was released somewhere
function veafMissionDb.releaseSpawnedName(name)
  if not name then
    return false
  end
  local released = veafMissionDb.spawnedNames[name] == true
  veafMissionDb.spawnedNames[name] = nil

  if released then
    veaf.loggers.get(veafMissionDb.Id):trace("released spawned name [%s]", veaf.p(name))
  end
  return released
end

--- Is a name already in use — by the Mission Editor, or by something we spawned?
--- @param name string
--- @return boolean
function veafMissionDb.isNameTaken(name)
  if not name then
    return false
  end
  return veafMissionDb.spawnedNames[name] == true or veafMissionDb.unitsByName[name] ~= nil or veafMissionDb.groupsByName[name] ~= nil
end

-------------------------------------------------------------------------------------------------------------------------------------------------------------
-- Destroyed scenery register (DROP-MIST ticket 09)
-------------------------------------------------------------------------------------------------------------------------------------------------------------

--- Scenery objects destroyed since the mission started, keyed by their DCS object id.
---
--- Each entry is `{ id = <number>, position = { x, y, z }, typeName = <string|nil> }`.
---
--- This replaces `mist.DBs.deadObjects`, which MiST filled from its own event handler and which
--- `mist.getDeadMapObjsInZones` queried. Only scenery is kept: the one caller
--- (`veafCombatMission`'s *prevent destruction* objective) matches ids the mission maker listed, and
--- MiST filtered its own answer down to `objectType == "building"` for the same reason.
veafMissionDb.destroyedScenery = {}

--- Guard against registering the callback twice.
---
--- `initialize` runs at load time *and* again on the module init pass, and a handler registered twice
--- means every destruction recorded twice. That is not hypothetical: the DCS event handler itself was
--- registered twice until 6.17.0, and every event ran twice for it (#824).
veafMissionDb.sceneryCallbackRegistered = false

--- Who is told when a destruction is recorded, by name (a name is registered once): `fn(record)`.
veafMissionDb.sceneryListeners = {}

--- Be told of every destruction recorded from now on (the campaign writes its save file when something falls).
--- @param name string the listener's name; registering it again replaces it
--- @param fn function called with the record `{ id, position, typeName }`
function veafMissionDb.addSceneryListener(name, fn)
  veafMissionDb.sceneryListeners[name] = fn
end

--- Record a scenery object's destruction. Public so a test can drive it without an event bus.
--- @param event table the event a `veafEventHandler` callback receives
function veafMissionDb.recordDestroyedScenery(event)
  local object = event and event.dcsInitiator
  if not object then
    return false
  end

  -- Scenery only. `getCategory` is the Object.Category form here (SCENERY == 5), not the Unit one --
  -- confusing the two is what FIX-EVENTHANDLER-GETCATEGORY cost us, so it is asked in a pcall and a
  -- non-scenery answer simply means "not ours".
  local ok, category = pcall(function()
    return object:getCategory()
  end)
  if not ok or category ~= Object.Category.SCENERY then
    return false
  end

  -- A scenery object's name *is* its id, as a number. Verified in game 2026-08-28 on live objects:
  -- `getName()` and `id_` return the same number, and that number is what a mission maker writes in
  -- `configureAsPreventDestructionOfSceneryObjectsInZone`.
  local id = object.id_
  if id == nil then
    local gotName, name = pcall(function()
      return object:getName()
    end)
    id = gotName and name or nil
  end
  if type(id) ~= "number" then
    return false
  end

  -- No `Object.isExist` guard, deliberately. MiST had one, and it is why MiST recorded nothing for a
  -- scripted destruction: measured in game 2026-08-28, `isExist` is already false on the DEAD event
  -- while `getPosition` still answers correctly. Asking for the position is the test that matters.
  local gotPosition, position = pcall(function()
    return Object.getPosition(object)
  end)
  local point = gotPosition and position and position.p or nil
  if not point then
    veaf.loggers.get(veafMissionDb.Id):debug("recordDestroyedScenery: no position for scenery id %s", veaf.p(id))
    return false
  end

  veafMissionDb.destroyedScenery[id] = {
    id = id,
    position = { x = point.x, y = point.y, z = point.z },
    typeName = event.initiator and event.initiator.unitType or nil,
  }
  veaf.loggers
    .get(veafMissionDb.Id)
    :trace("recordDestroyedScenery: scenery %s destroyed at x=%s z=%s", veaf.p(id), veaf.p(point.x), veaf.p(point.z))
  for name, listener in pairs(veafMissionDb.sceneryListeners) do
    local told, problem = pcall(listener, veafMissionDb.destroyedScenery[id])
    if not told then
      veaf.loggers.get(veafMissionDb.Id):error("scenery listener [%s] failed: %s", tostring(name), tostring(problem))
    end
  end
  return true
end

--- Every destroyed scenery object standing inside any of the named trigger zones.
---
--- @param zoneNames table list of trigger zone names; an unknown name is skipped, as it was in MiST
--- @return table a list of `{ id, position, typeName }`, in no particular order
function veafMissionDb.getDestroyedSceneryInZones(zoneNames)
  local found = {}
  if type(zoneNames) ~= "table" then
    return found
  end

  -- Zones are read from DCS, not from an index: `trigger.misc.getZone` is native and gives centre and
  -- radius, which is all MiST's `zonesByName` was used for here. Ticket 05 decided not to port it.
  local zones = {}
  for _, name in pairs(zoneNames) do
    local zone = trigger.misc.getZone(name)
    if zone and zone.point and zone.radius then
      zones[#zones + 1] = zone
    else
      veaf.loggers.get(veafMissionDb.Id):debug("getDestroyedSceneryInZones: no such trigger zone [%s]", veaf.p(name))
    end
  end

  for _, record in pairs(veafMissionDb.destroyedScenery) do
    for _, zone in ipairs(zones) do
      -- Planar distance: a trigger zone is a cylinder, and scenery altitude is irrelevant to it.
      local dx = record.position.x - zone.point.x
      local dz = record.position.z - zone.point.z
      if math.sqrt(dx * dx + dz * dz) <= zone.radius then
        found[#found + 1] = record
        break
      end
    end
  end

  return found
end

--- Whether the scenery object with this id has been destroyed since the mission started.
---
--- What a combat zone asks for each of its scenery targets: the id is the one a mission maker writes,
--- and the object stands wherever it stands, so no trigger zone is involved.
---
--- @param id number the scenery object's id
--- @return boolean
function veafMissionDb.isSceneryDestroyed(id)
  return veafMissionDb.destroyedScenery[id] ~= nil
end

-------------------------------------------------------------------------------------------------------------------------------------------------------------
-- Framework façades. Callers use `veaf.*` and never name the implementation.
-------------------------------------------------------------------------------------------------------------------------------------------------------------

veaf.getNextUnitId = veafMissionDb.getNextUnitId
veaf.getUnitRecord = veafMissionDb.getUnitRecord
veaf.getUnitRecordById = veafMissionDb.getUnitRecordById
veaf.getGroupRecord = veafMissionDb.getGroupRecord
veaf.getGroupRecordForObject = veafMissionDb.getGroupRecordForObject
veaf.getGroupRecordById = veafMissionDb.getGroupRecordById
veaf.getAllUnitRecords = veafMissionDb.getAllUnitRecords
veaf.getAllGroupRecords = veafMissionDb.getAllGroupRecords
veaf.getAllHumanRecords = veafMissionDb.getAllHumanRecords
veaf.isHumanUnit = veafMissionDb.isHumanUnit
veaf.getBullseye = veafMissionDb.getBullseye
veaf.getCountriesByCoalitionFromMission = veafMissionDb.getCountriesByCoalitionFromMission
veaf.takeSpawnedName = veafMissionDb.takeSpawnedName
veaf.releaseSpawnedName = veafMissionDb.releaseSpawnedName
veaf.isNameTaken = veafMissionDb.isNameTaken
veaf.getDestroyedSceneryInZones = veafMissionDb.getDestroyedSceneryInZones
veaf.isSceneryDestroyed = veafMissionDb.isSceneryDestroyed

--- Subscribe the destroyed-scenery register to the event bus, once.
---
--- Not possible at load time: `veaf_build/worker.py` loads this module *before* `veafEventHandler`, so
--- there is no bus to subscribe to yet. It used to count on `initialize` running a second time on the
--- module init pass; that pass is only generated for a mission listing MISSIONDB, and none does —
--- measured in game on 2026-10-01 (FIX-OBJECTIVE-COMPLETION): one "Initializing module" in dcs.log, and
--- a register that never recorded a destruction. So `veafEventHandler.initialize`, which runs on every
--- mission, calls this once the bus exists. The guard keeps the two callers from recording every
--- destruction twice.
--- @return boolean true when this call subscribed it
function veafMissionDb.registerSceneryCallback()
  if veafMissionDb.sceneryCallbackRegistered then
    return false
  end
  if not (veafEventHandler and veafEventHandler.addCallback) then
    return false
  end
  -- flagged only on success: a refused subscription must leave the next caller free to try again
  if not veafEventHandler.addCallback("veafMissionDb.destroyedScenery", { "S_EVENT_DEAD" }, veafMissionDb.recordDestroyedScenery) then
    return false
  end
  veafMissionDb.sceneryCallbackRegistered = true
  return true
end

function veafMissionDb.initialize()
  veaf.loggers.get(veafMissionDb.Id):info("Initializing module")
  veafMissionDb.buildSnapshot()
  veafMissionDb.humansByName = {}
  indexEditorSlots()
  veafMissionDb.registerSceneryCallback()
end

-- Built at load time, not on the module init pass: other modules read the snapshot from their own
-- `initialize`, and several read it from the top level of their file. This is the same shape
-- `veafEventHandler` uses, and for the same reason.
veafMissionDb.initialize()

-- Order 5 says "first", and the load-time call above already makes that true. The generated
-- `veaf-config.lua` has no declared place for this module, so when a mission lists it the call lands
-- in the unordered bucket, near-last — a second snapshot rebuild. See
-- docs/agents/module-initialisation.md.
veaf.registerModule(veafMissionDb.Id, veafMissionDb.initialize, { enable = true }, 5)

veaf.loggers.get(veafMissionDb.Id):info(veaf.loggers.get(veafMissionDb.Id):getVersionInfo())
