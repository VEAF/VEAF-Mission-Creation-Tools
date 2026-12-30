------------------------------------------------------------------
-- VEAF live feed
-- By Zip (2026)
--
-- Features:
-- ---------
-- * The real time of the website's map (the SITAC) for any VEAF mission, campaign or not
--   (FEAT-SITAC-LIVE-ANY-MISSION): while a lease the bot opened runs, the mission sends DCSServerBot
--   the players' aircraft, the AI aircraft in flight and the ground units, in batches.
-- * The lease is the only switch: a mission nobody watches does no work for the map.
-- * The missiles, bombs and rocket salvos in flight, and each side's bullseye (FEAT-SITAC-LIVE-GAPS).
-- * A campaign hands its own readings over (`veafLive.setProvider`): its zones' garrisons and convoys,
--   its players' side, its weapons in flight and its own website actions. Any other mission reads
--   the ground units from DCS itself.
-- * A website action outside a campaign: a VEAF marker command at a map point, at the user's level.
-- * The airfields' sides, at each lease and at each capture (FEAT-SITAC-LIVE-FEEDBACK).
-- * The controllers' tactical notes, read-only marks on their side's F10 map; the mission asks the bot for them when
--   it starts, so they outlive a restart (FEAT-SITAC-LIVE-FEEDBACK).
-- * What the players and the JTACs of a side detect of the other side's ground units, and where that side last saw each
--   one (FEAT-SITAC-GROUND-CONTACTS): one rule, shared with the campaign.
--
-- The messages keep the names the campaign gave them (`campaignLivePlayers`, `campaignLiveUnits`,
-- `campaignActionResult`): the bot's campaign plugin reads them by instance, whatever the mission.
--
-- See the documentation : https://veaf.github.io/documentation/
------------------------------------------------------------------
veafLive = {}

--- Identifier. All output in DCS.log will start with this.
veafLive.Id = "LIVE"

-- trace level, specific to this module
--veafLive.LogLevel = "trace"
veaf.loggers.new(veafLive.Id, veafLive.LogLevel)

--- The sides, by name, as DCS numbers them.
veafLive.SIDES = { blue = coalition.side.BLUE, red = coalition.side.RED }

-------------------------------------------------------------------------------------------------------------------------------------------------------------
-- Reading a unit (shared with the campaign's save)
-------------------------------------------------------------------------------------------------------------------------------------------------------------

--- The DCS attributes of a unit type, or an empty table.
local function attributesOf(typeName)
  local unit = dcsUnits and dcsUnits.DcsUnitsDatabase and dcsUnits.DcsUnitsDatabase[typeName]
  return unit and unit.attribute or {}
end

--- The family of each unit type already read, by type name (`unitRole`).
local unitRoles = {}

--- A unit type's family on the web map, read from its DCS attributes (FEAT-CAMPAIGN-SITAC-UNIT-ICONS 01): `sam`, `aaa`,
--- `heavy_armor`, `light_vehicle`, `infantry` or `other`. Missiles win over guns (a Tunguska is a `sam`, a Gepard an
--- `aaa`); a SAM's radar or command post is a `sam`, and so is a MANPADS soldier: the map shows the threat. An IFV, an
--- APC, an armed or unarmed vehicle is a `light_vehicle`; artillery, an early-warning radar, a train, a type the
--- database does not know are `other`. Read once per type: the live feed asks for every unit of a batch each tick.
--- @param typeName string|nil
--- @return string
function veafLive.unitRole(typeName)
  if typeName == nil then
    return "other"
  end
  local role = unitRoles[typeName]
  if role then
    return role
  end
  local a = attributesOf(typeName)
  if a["AA_missile"] then
    role = "sam"
  elseif a["AA_flak"] then
    role = "aaa"
  elseif a["SAM related"] or a["SAM elements"] or a["SAM SR"] or a["SAM TR"] or a["SAM CC"] or a["SAM LL"] then
    role = "sam"
  elseif a["AAA"] then
    role = "aaa"
  elseif a["Infantry"] then
    role = "infantry"
  elseif a["Tanks"] then
    role = "heavy_armor"
  elseif a["Artillery"] or a["Indirect fire"] then
    role = "other"
  elseif a["IFV"] or a["APC"] or a["Armed vehicles"] or a["Unarmed vehicles"] or a["Trucks"] or a["Cars"] then
    role = "light_vehicle"
  else
    role = "other"
  end
  unitRoles[typeName] = role
  return role
end

--- What a DCS object's method answers, or nil when it has none or raises (a dead object's may).
--- @param object table|nil
--- @param method string
--- @return any
local function ask(object, method)
  if type(object) ~= "table" then
    return nil
  end
  local ok, call = pcall(function()
    return object[method]
  end)
  if not ok or type(call) ~= "function" then
    return nil
  end
  local answered, value = pcall(call, object)
  if answered then
    return value
  end
  return nil
end

--- A coalition number as the sitac names it, `blue` or `red`; nil for neutral or unknown.
local function sideNameOf(coalitionId)
  for name, id in pairs(veafLive.SIDES) do
    if id == coalitionId then
      return name
    end
  end
  return nil
end

--- A DCS object's point, or nil when it cannot be read (gone, or not a unit).
local function pointOf(object)
  if not (object and object.getPoint) then
    return nil
  end
  local ok, point = pcall(object.getPoint, object)
  return ok and type(point) == "table" and point or nil
end

--- The terrain elevation at a point of the map, in whole metres above sea level (FEAT-CAMPAIGN-SITAC-ELEVATION 01): what
--- the F10 map gives under the cursor. `land.getHeight` takes a vec2, whose `y` is the easting (docs/agents/dcs-coordinates.md).
--- @param x number the northing
--- @param z number the easting
--- @return number
local function elevationAt(x, z)
  return math.floor(land.getHeight({ x = x, y = z }) + 0.5)
end

--- The pressure altitude at a point, in whole metres: what an altimeter set to 1013.25 hPa reads there, hence the flight
--- level (FEAT-CAMPAIGN-SITAC-WEAPONS 06). From the static pressure DCS gives at that very place, so the pressure and the
--- temperature of the day both count, in the standard atmosphere: its troposphere, then above 11,000 m (22,632 Pa) its
--- isothermal layer. Nil when DCS gives no pressure, or one no aircraft flies in (the bounds are 1,100 m below sea level
--- and some 45,000 m above it).
--- @param point table the aircraft's point, `y` its altitude above sea level
--- @return number|nil
local function pressureAltitude(point)
  local ok, _, pascals = pcall(function()
    return atmosphere.getTemperatureAndPressure({ x = point.x, y = point.y, z = point.z })
  end)
  if not ok or type(pascals) ~= "number" or not (pascals > 100 and pascals < 115000) then
    return nil
  end
  local metres
  if pascals >= 22632 then
    metres = 44330.8 * (1 - (pascals / 101325) ^ 0.190263)
  else
    metres = 11000 + 6341.6 * math.log(22632 / pascals)
  end
  return math.floor(metres + 0.5)
end

--- A position in the sitac's Foothold shape: `latitude`, `longitude`, `altitude` (metres above sea level).
local function placed(entry, point)
  local latitude, longitude = coord.LOtoLL(point)
  entry.latitude, entry.longitude, entry.altitude = latitude, longitude, point.y
  return entry
end

--- The true heading, in degrees from the true north (0 to 360), of a direction `{ x, z }` on the map at `point`: the
--- bearing from the point to another one a kilometre along it, both converted to lat/lon. The map's own north (`x`) is
--- off the true north by the projection's grid convergence, a degree or two over a theatre: a web map draws on true
--- bearings (FEAT-CAMPAIGN-SITAC-CONTROLLER 06). Nil for a direction of no length.
--- @param point table a point with `x` and `z`
--- @param x number the direction's northing component, on the map
--- @param z number its easting component
--- @return number|nil
local function trueHeading(point, x, z)
  local length = math.sqrt(x * x + z * z)
  if length == 0 then
    return nil
  end
  local lat1, lon1 = coord.LOtoLL({ x = point.x, y = 0, z = point.z })
  local lat2, lon2 = coord.LOtoLL({ x = point.x + x / length * 1000, y = 0, z = point.z + z / length * 1000 })
  local phi1, phi2 = math.rad(lat1), math.rad(lat2)
  local dLon = math.rad(lon2 - lon1)
  local y = math.sin(dLon) * math.cos(phi2)
  local east = math.cos(phi1) * math.sin(phi2) - math.sin(phi1) * math.cos(phi2) * math.cos(dLon)
  return math.deg(math.atan2(y, east)) % 360
end

--- A heading in degrees from the map's north, as a true heading at `point` (`trueHeading`); nil for a nil heading.
--- @param point table a point with `x` and `z`
--- @param mapHeading number|nil degrees from the map's north
--- @return number|nil
local function trueHeadingOf(point, mapHeading)
  if mapHeading == nil then
    return nil
  end
  local radians = math.rad(mapHeading)
  return trueHeading(point, math.cos(radians), math.sin(radians))
end

--- Where a unit points and how fast it goes: its `heading` in degrees from the map's north (0 to 360; `trueHeadingOf`
--- turns it into a true one, a coordinate conversion the incremental save's snapshot must not make) and its ground
--- `speed` in m/s (the vertical part left out, as a controller's scope reads it), each nil when DCS cannot give it.
--- Shared by the players' aircraft of the live feed, the enemy aircraft and the ground units.
--- @param unit table a DCS unit
--- @return number|nil heading
--- @return number|nil speed
local function motionOf(unit)
  local heading, speed
  local okPosition, position = pcall(unit.getPosition, unit)
  if okPosition and type(position) == "table" and position.x then
    heading = math.deg(math.atan2(position.x.z, position.x.x)) % 360
  end
  local okVelocity, velocity = pcall(unit.getVelocity, unit)
  if okVelocity and type(velocity) == "table" and velocity.x then
    speed = math.sqrt(velocity.x ^ 2 + velocity.z ^ 2)
  end
  return heading, speed
end

--- How far a gun-only air defence unit reaches, in metres (FEAT-CAMPAIGN-SITAC-CONTROLLER 12): an estimation, not a
--- measure. DCS gives a shell no range (the `desc` of a shell in `getAmmo` has none), so every gun gets the same figure,
--- that of a light anti-aircraft gun (ZSU-23-4, ZU-23).
veafLive.GUN_THREAT = 3000

--- The longest missile range of each air defence type measured so far, in metres, by type name: read once on a live
--- unit of the type (`getAmmo`, `rangeMaxAltMax`). A type no unit of was ever read awake has none.
veafLive.missileReach = {}

--- An air defence unit's engagement range on the web map, in metres (FEAT-CAMPAIGN-SITAC-CONTROLLER 12): its type's
--- longest missile range (`missileReach`, measured on `unit` when the type has none yet), else `GUN_THREAT` for a gun;
--- nil for a unit that is no air defence (`unitRole` other than `sam` or `aaa`), and for a radar, a command post or a
--- launcher whose type was never read awake.
--- @param typeName string|nil
--- @param unit table|nil the live DCS unit, when there is one
--- @return number|nil
function veafLive.unitThreat(typeName, unit)
  local role = veafLive.unitRole(typeName)
  if role ~= "sam" and role ~= "aaa" then
    return nil
  end
  if veafLive.missileReach[typeName] == nil and unit and unit.getAmmo then
    local ok, ammo = pcall(unit.getAmmo, unit)
    for _, item in ipairs(ok and type(ammo) == "table" and ammo or {}) do
      local desc = item.desc
      if desc and desc.category == Weapon.Category.MISSILE and type(desc.rangeMaxAltMax) == "number" and desc.rangeMaxAltMax > 0 then
        veafLive.missileReach[typeName] = math.max(veafLive.missileReach[typeName] or 0, desc.rangeMaxAltMax)
      end
    end
  end
  return veafLive.missileReach[typeName] or (role == "aaa" and veafLive.GUN_THREAT or nil)
end

--- What DCS calls each weapon category, as the live feed names it (`weaponsOf`); shells are left out.
local WEAPON_KINDS = { [1] = "missile", [2] = "rocket", [3] = "bomb", [4] = "torpedo" }

--- A short summary of what a unit carries (FEAT-CAMPAIGN-SITAC-CONTROLLER 13): from `getAmmo`, one entry per weapon,
--- `{ name, count, kind }`, `kind` one of `WEAPON_KINDS`, sorted by name; guns and their shells left out. An empty list
--- for a unit that carries nothing (DCS's `getAmmo` then gives nil); nil when it cannot be read.
--- @param unit table a DCS unit
--- @return table|nil
local function weaponsOf(unit)
  local ok, ammo = pcall(unit.getAmmo, unit)
  if not ok then
    return nil
  end
  local byName, weapons = {}, {}
  for _, item in ipairs(type(ammo) == "table" and ammo or {}) do
    local desc = item.desc or {}
    local kind = WEAPON_KINDS[desc.category]
    local name = desc.displayName or desc.typeName
    if kind and name and (item.count or 0) > 0 then
      local entry = byName[name]
      if entry then
        entry.count = entry.count + item.count
      else
        entry = { name = name, count = item.count, kind = kind }
        byName[name] = entry
        table.insert(weapons, entry)
      end
    end
  end
  table.sort(weapons, function(a, b)
    return a.name < b.name
  end)
  return weapons
end

--- A unit's internal fuel, a fraction of a full internal tank (`Unit:getFuel`, above 1 with external tanks), to the
--- thousandth; nil when it cannot be read.
--- @param unit table a DCS unit
--- @return number|nil
local function fuelOf(unit)
  local ok, fuel = pcall(unit.getFuel, unit)
  if ok and type(fuel) == "number" then
    return math.floor(fuel * 1000 + 0.5) / 1000
  end
  return nil
end

--- Each player's spawn, by unit name: `{ player, at, objectId }`, `at` the mission time of his birth in that aircraft.
--- The contact card of the website belongs to the pair « player + spawn » (FEAT-CAMPAIGN-SITAC-CONTROLLER 16).
veafLive.playerSpawns = {}

--- Seconds within which a second event on the same unit, player and object is the same spawn: a slot raises a birth
--- and a player-enter event together.
veafLive.SAME_SPAWN_SECONDS = 10

--- The runtime object id of a unit (`id_`): the one SRS reports as the client's `unitId` (`LoGetPlayerPlaneId`), so the
--- bot can tie an SRS client to its aircraft. Not `Unit.getID`, the mission editor's unit id.
--- @return number|nil
local function objectIdOf(unit)
  return type(unit.id_) == "number" and unit.id_ or nil
end

--- Note that `player` spawned in `unit` at `now`, unless it is the same spawn as the one known (same player and object,
--- less than `SAME_SPAWN_SECONDS` ago).
--- @return table|nil the spawn, `{ player, at, objectId }`
local function noteSpawn(unit, player, now)
  local ok, name = pcall(unit.getName, unit)
  if not ok or not name then
    return nil
  end
  local objectId = objectIdOf(unit)
  local known = veafLive.playerSpawns[name]
  if known and known.player == player and known.objectId == objectId and now - known.at < veafLive.SAME_SPAWN_SECONDS then
    return known
  end
  local spawn = { player = player, at = now, objectId = objectId }
  veafLive.playerSpawns[name] = spawn
  return spawn
end

--- The mission time, in whole seconds, `player` spawned in `unit`: his birth event's, or now when no event was seen
--- for him in that unit (a script loaded after his birth, or a mission with no campaign to listen for births). A new
--- DCS object in the same slot is a respawn, seen or not.
--- @return number|nil
local function spawnedAtOf(unit, player)
  local ok, name = pcall(unit.getName, unit)
  local known = ok and name and veafLive.playerSpawns[name]
  local objectId = objectIdOf(unit)
  if not (known and known.player == player and (objectId == nil or known.objectId == objectId)) then
    known = noteSpawn(unit, player, timer.getTime())
  end
  return known and math.floor(known.at)
end

--- The callsign of a unit's slot as DCS gives it (`Unit.getCallsign`, « Enfield11 »), nil when it gives none.
--- @return string|nil
local function callsignOf(unit)
  local ok, callsign = pcall(unit.getCallsign, unit)
  if ok and type(callsign) == "string" and callsign ~= "" then
    return callsign
  end
  return nil
end

--- The MGRS string DCS computes for a point, to 1 m: grid zone, 100 km square, easting and northing, 5 + 5 digits.
--- @param lat number
--- @param lon number
--- @return string for example `37S BV 12345 67890`
local function mgrsOf(lat, lon)
  return veafGeo.toStringMGRS(coord.LLtoMGRS(lat, lon), 5)
end

--- The family of each aircraft type already read, by type name (`aircraftRole`).
local aircraftRoles = {}

--- An aircraft type's family on the web map, read from its DCS attributes (FEAT-CAMPAIGN-SITAC-ENEMY-AIRCRAFT 01):
--- `awacs`, `tanker`, `uav`, `helicopter`, `bomber`, `attack`, `fighter`, `transport` or `other`, first match in this
--- order (an MQ-9 is a `uav` though DCS also lists it a battle plane; a Tu-22M3 a `bomber`). Read once per type.
--- @param typeName string|nil
--- @return string
function veafLive.aircraftRole(typeName)
  if typeName == nil then
    return "other"
  end
  local role = aircraftRoles[typeName]
  if role then
    return role
  end
  local a = attributesOf(typeName)
  if a["AWACS"] then
    role = "awacs"
  elseif a["Tankers"] then
    role = "tanker"
  elseif a["UAVs"] then
    role = "uav"
  elseif a["Helicopters"] then
    role = "helicopter"
  elseif a["Bombers"] or a["Strategic bombers"] then
    role = "bomber"
  elseif a["Battleplanes"] then
    role = "attack"
  elseif a["Fighters"] or a["Interceptors"] or a["Multirole fighters"] then
    role = "fighter"
  elseif a["Transports"] then
    role = "transport"
  else
    role = "other"
  end
  aircraftRoles[typeName] = role
  return role
end

--- The attributes that tell a radar when DCS cannot say whether a type carries one (`Unit:hasSensors` missing).
veafLive.RADAR_ATTRIBUTES = { "AWACS", "EWR", "SAM SR", "SAM TR" }

--- Whether each unit type already read carries a radar, by type name (`carriesRadar`).
local radarTypes = {}

--- Whether a unit's type carries a radar: what DCS says of its sensors (`Unit:hasSensors(Unit.SensorType.RADAR)`), which
--- covers an AWACS, an EWR, a SAM's search and tracking radars, a warship and a fighter alike; failing that, its DCS
--- attributes (`RADAR_ATTRIBUTES`). Never a list of types. Read once per type.
--- @param unit table a DCS unit
--- @param typeName string its type
--- @return boolean
local function carriesRadar(unit, typeName)
  local known = radarTypes[typeName]
  if known == nil then
    local sensor = Unit.SensorType and Unit.SensorType.RADAR
    local ok, value = false, nil
    if sensor and unit.hasSensors then
      ok, value = pcall(unit.hasSensors, unit, sensor)
    end
    if ok and value ~= nil then
      known = value == true
    else
      known = false
      for _, attribute in ipairs(veafLive.RADAR_ATTRIBUTES) do
        local okAttribute, has = pcall(unit.hasAttribute, unit, attribute)
        if okAttribute and has == true then
          known = true
          break
        end
      end
    end
    radarTypes[typeName] = known
  end
  return known
end

--- Whether a group holds a radar that works now: a unit with a radar that exists and is active (a late-activated group
--- answers `isExist`, only `isActive` tells; `docs/agents/dcs-runtime-traps.md`), flown by the AI, and in the air for an
--- aircraft. A human pilot's radar does not count: DCS gives no access to what it sees.
--- @param group table a DCS group
--- @param airborne boolean true for an aircraft group
--- @return boolean
local function hasWorkingRadar(group, airborne)
  local okUnits, units = pcall(group.getUnits, group)
  for _, unit in ipairs(okUnits and type(units) == "table" and units or {}) do
    local okType, typeName = pcall(unit.getTypeName, unit)
    if okType and typeName and carriesRadar(unit, typeName) then
      local okAlive, alive = pcall(veaf.isUnitAlive, unit)
      local okAir, inAir, okPlayer, player = true, true, true, nil
      if airborne then
        okAir, inAir = pcall(unit.inAir, unit)
        okPlayer, player = pcall(unit.getPlayerName, unit)
      end
      if okAlive and alive and okAir and inAir and okPlayer and player == nil then
        return true
      end
    end
  end
  return false
end
veafLive.ask = ask
veafLive.sideNameOf = sideNameOf
veafLive.attributesOf = attributesOf
veafLive.pointOf = pointOf
veafLive.elevationAt = elevationAt
veafLive.placed = placed
veafLive.pressureAltitude = pressureAltitude
veafLive.trueHeadingOf = trueHeadingOf
veafLive.motionOf = motionOf
veafLive.weaponsOf = weaponsOf
veafLive.fuelOf = fuelOf
veafLive.objectIdOf = objectIdOf
veafLive.noteSpawn = noteSpawn
veafLive.spawnedAtOf = spawnedAtOf
veafLive.callsignOf = callsignOf
veafLive.mgrsOf = mgrsOf
veafLive.hasWorkingRadar = hasWorkingRadar

-------------------------------------------------------------------------------------------------------------------------------------------------------------
-- Radar detection, per side
-------------------------------------------------------------------------------------------------------------------------------------------------------------

--- Seconds a radar detection pass stands for: the live feed asks every second, the radars are asked at most this often.
veafLive.DETECTION_SECONDS = 10

--- The last radar detection pass of each side, by side name: `{ at, names, groups }`.
veafLive.radarDetection = {}

--- The names of the units a side's radars see now, and how many groups were asked (FEAT-CAMPAIGN-SITAC-ENEMY-AIRCRAFT 02):
--- `Controller:getDetectedTargets(RADAR, DLINK)` on the controller of each group of the side, aircraft, helicopters,
--- ground and ships, holding a working radar (`hasWorkingRadar`), each group asked once. Visual and optical detection do
--- not count: they are not on a controller's screen. Each target is read under `pcall`: it may be any object.
--- @param side string `blue` or `red`
--- @return table the set of unit names
--- @return number the groups asked
function veafLive.radarScan(side)
  local names, asked = {}, 0
  local detection = Controller and Controller.Detection or {}
  local own = veafLive.SIDES[side]
  if detection.RADAR and own then
    local categories = {
      { Group.Category.AIRPLANE, true },
      { Group.Category.HELICOPTER, true },
      { Group.Category.GROUND, false },
      { Group.Category.SHIP, false },
    }
    for _, category in ipairs(categories) do
      local okGroups, groups = pcall(coalition.getGroups, own, category[1])
      for _, group in ipairs(okGroups and type(groups) == "table" and groups or {}) do
        if hasWorkingRadar(group, category[2]) then
          asked = asked + 1
          local okTargets, targets = pcall(function()
            return group:getController():getDetectedTargets(detection.RADAR, detection.DLINK)
          end)
          for _, target in ipairs(okTargets and type(targets) == "table" and targets or {}) do
            local object = type(target) == "table" and target.object
            if object then
              local okName, name = pcall(object.getName, object)
              if okName and name then
                names[name] = true
              end
            end
          end
        end
      end
    end
  end
  return names, asked
end

--- The names of the units a side's radars see, from a pass at most `DETECTION_SECONDS` old (`radarScan`).
--- @param side string `blue` or `red`
--- @return table the set of unit names
function veafLive.radarDetectedNames(side)
  local now = timer.getTime()
  local last = veafLive.radarDetection[side]
  if last and now >= last.at and now - last.at < veafLive.DETECTION_SECONDS then
    return last.names
  end
  local names, asked = veafLive.radarScan(side)
  veafLive.radarDetection[side] = { at = now, names = names, groups = asked }
  return names
end

-------------------------------------------------------------------------------------------------------------------------------------------------------------
-- What a side's players and JTACs detect on the ground (FEAT-SITAC-GROUND-CONTACTS, shared with the campaign)
-------------------------------------------------------------------------------------------------------------------------------------------------------------

-- A target is what is detected whole: a zone, a convoy, a group. It is any table; a detection writes on it
-- `detectedUntil`, the mission time the side forgets it, and `watchedUntil`, the time until which it is held to be seen
-- now. A contact is where the side last saw one unit of a target. Terrain is not tested (David, 2026-12-22).

--- Outside a campaign, the figures of a campaign's `intel` settings: the height above the ground of a low pass, how far
--- from a vehicle it detects its group, and how long a combat zone and a group stay detected.
veafLive.INTEL = { overflight_altitude = 1500, seconds = 3600, convoy_range = 3000, convoy_seconds = 600 }

--- What a targeting pod detects (David, 2026-12-30): within `height_ratio` times the aircraft's height above the ground,
--- `max_range` metres at most, once in range for `seconds`. An estimate, to tune once it is used.
veafLive.POD = { height_ratio = 2, max_range = 15000, seconds = 60 }

--- The players' aircraft held to have a targeting pod, or a targeting sight of their own, by DCS type. Nothing measured
--- says that DCS tells a script what pod a player carries, so the pod is held to be there. The pods are those of the
--- default loadouts (`payloads.yaml`), plus the F-14's LANTIRN and the sights that are part of the aircraft.
veafLive.POD_AIRCRAFT = {
  ["A-10C"] = true,
  ["A-10C_2"] = true,
  ["AH-64D_BLK_II"] = true,
  ["AV8BNA"] = true,
  ["F-14A-135-GR"] = true,
  ["F-14B"] = true,
  ["F-14BU"] = true,
  ["F-15ESE"] = true,
  ["F-16C_50"] = true,
  ["F-4E-45MC"] = true,
  ["FA-18C_hornet"] = true,
  ["JF-17"] = true,
  ["Ka-50"] = true,
  ["Ka-50_3"] = true,
  ["Mi-24P"] = true,
  ["OH58D"] = true,
  ["SA342L"] = true,
  ["SA342M"] = true,
  ["Su-25T"] = true,
}

--- How far a JTAC detects when CTLD does not say (`JTAC_maxDistance`), metres.
veafLive.JTAC_RANGE = 10000

--- Seconds between two detection passes: a campaign's beat, and the live feed's own passes.
veafLive.WATCH_SECONDS = 10

--- Seconds a detection holds its target to be seen now: a pass and a half, so that a contact still watched is never
--- taken for a lost one between two passes.
veafLive.WATCHED_SECONDS = 15

--- Metres per second above which a unit did not fly from its last place: its slot was taken again somewhere else.
veafLive.MAX_PATH_SPEED = 1000

--- What each side's last detection pass left, by side name: `{ [unit name] = { x, y, z, at, inPod } }`, `inPod` the mission
--- time each target came in range of the unit's pod, by the target's key.
veafLive.lastWatch = {}

--- Where each side last saw each unit of the other one, by side name then unit name: `{ x, z, heading, at }`, `heading`
--- from the map's north.
veafLive.contacts = { blue = {}, red = {} }

--- The living JTACs of a side that CTLD follows, as `{ x, z, range }`: a drone, a vehicle or a soldier.
local function jtacsOf(side)
  local manager = CTLDJTACManager and CTLDJTACManager._instance
  local found = {}
  for name, jtac in pairs(manager and manager.jtacs or {}) do
    if jtac.coalitionId == veafLive.SIDES[side] then
      local unit = jtac.unitName and Unit.getByName(jtac.unitName) or nil
      if not jtac.unitName then
        unit = ask(Group.getByName(name), "getUnits")
        unit = type(unit) == "table" and unit[1] or nil
      end
      local okAlive, alive = pcall(veaf.isUnitAlive, unit)
      local point = okAlive and alive and pointOf(unit)
      if point then
        local okRange, range = pcall(function()
          return ctld.gs("JTAC_maxDistance")
        end)
        table.insert(found, { x = point.x, z = point.z, range = okRange and tonumber(range) or veafLive.JTAC_RANGE })
      end
    end
  end
  return found
end

--- What a side can detect with now, for one detection pass: its players, each with the path flown since the last pass
--- (an aircraft at 330 m/s is in and out of a convoy's circle 2.5 km abeam between two passes: its places alone would
--- miss it) and the range of its pod, and its JTACs.
--- @param side string `blue` or `red`
--- @param ceiling number metres above the ground under which a pass is low
--- @return table|nil `{ side, at, ceiling, players, jtacs }`, nil when the side has neither
function veafLive.watch(side, ceiling)
  local now, before, after = timer.getTime(), veafLive.lastWatch[side] or {}, {}
  local watch = { side = side, at = now, ceiling = ceiling, players = {}, jtacs = jtacsOf(side) }
  local ok, units = pcall(coalition.getPlayers, veafLive.SIDES[side])
  for _, unit in ipairs(ok and type(units) == "table" and units or {}) do
    local point = ask(unit, "isExist") and pointOf(unit)
    if point then
      local here = { x = point.x, y = point.y, z = point.z, at = now, inPod = {} }
      local name = ask(unit, "getName")
      local last = name and before[name] or nil
      if last then
        local elapsed = now - last.at
        local flown = math.sqrt((here.x - last.x) ^ 2 + (here.z - last.z) ^ 2)
        if elapsed <= 0 or elapsed > 2 * veafLive.WATCH_SECONDS or flown > elapsed * veafLive.MAX_PATH_SPEED then
          last = nil
        end
      end
      if name then
        after[name] = here
      end
      local podRange
      if veafLive.POD_AIRCRAFT[ask(unit, "getTypeName") or ""] then
        local height = point.y - land.getHeight({ x = point.x, y = point.z })
        podRange = math.min(veafLive.POD.max_range, height * veafLive.POD.height_ratio)
      end
      table.insert(watch.players, { from = last, to = here, podRange = podRange })
    end
  end
  veafLive.lastWatch[side] = after
  if #watch.players == 0 and #watch.jtacs == 0 then
    return nil
  end
  return watch
end

--- Whether two places are within `range` of each other, on the map.
local function within(a, b, range)
  return (a.x - b.x) ^ 2 + (a.z - b.z) ^ 2 <= range ^ 2
end

--- Whether a place is within `range` of a point and lower than `ceiling` above the ground under it.
local function lowOver(place, point, range, ceiling)
  return within(place, point, range) and place.y - land.getHeight({ x = place.x, y = place.z }) <= ceiling
end

--- Whether a player's path is a low pass over a point: from where it ends, or from its nearest place to the point.
local function passesOver(path, point, range, ceiling)
  local from, to = path.from, path.to
  if lowOver(to, point, range, ceiling) then
    return true
  end
  if not from then
    return false
  end
  local dx, dz = to.x - from.x, to.z - from.z
  local length2 = dx * dx + dz * dz
  local share = length2 > 0 and math.max(0, math.min(1, ((point.x - from.x) * dx + (point.z - from.z) * dz) / length2)) or 0
  local nearest = { x = from.x + share * dx, y = from.y + share * (to.y - from.y), z = from.z + share * dz }
  return lowOver(nearest, point, range, ceiling)
end

--- Whether a player's pod has had the point in range long enough; notes since when it has.
local function podSees(player, key, point, now)
  if not (player.podRange and player.podRange > 0 and within(player.to, point, player.podRange)) then
    return false
  end
  local since = player.to.inPod[key] or (player.from and player.from.inPod[key]) or now
  player.to.inPod[key] = since
  return now - since >= veafLive.POD.seconds
end

--- How a detection pass sees a point of a target: a player's low pass within `range` of it, a JTAC, or a player's pod.
--- A zone is asked at its centre with its radius, a convoy or a group at each of its vehicles. A player on the ground there
--- counts as a low pass.
--- @param watch table `veafLive.watch`
--- @param key string what names the target from a pass to the next
--- @param point table a point with `x` and `z`
--- @param range number metres
--- @return string|nil `overflight`, `jtac` or `pod`; nil when it does not see it
function veafLive.sees(watch, key, point, range)
  local how
  -- every pod is asked, even once a pass is found: its minute runs meanwhile
  for _, player in ipairs(watch.players) do
    if podSees(player, key, point, watch.at) then
      how = how or "pod"
    end
    if how ~= "overflight" and passesOver(player, point, range, watch.ceiling) then
      how = "overflight"
    end
  end
  if how == nil or how == "pod" then
    for _, jtac in ipairs(watch.jtacs) do
      if within(jtac, point, jtac.range) then
        return "jtac"
      end
    end
  end
  return how
end

--- A target is seen now: it stays detected for `seconds` from now, never less than what it had.
--- @param target table
--- @param seconds number
function veafLive.detect(target, seconds)
  local now = timer.getTime()
  target.detectedUntil = math.max(target.detectedUntil or 0, now + seconds)
  target.watchedUntil = now + veafLive.WATCHED_SECONDS
end

--- Whether a side holds a unit of a target as a contact now: the target is detected, and the side saw that unit, or
--- sees the target now.
--- @param side string the side that detects
--- @param name string|nil the unit's name
--- @param target table|nil its target
--- @return boolean
function veafLive.holds(side, name, target)
  local now = timer.getTime()
  if not (name and target and (target.detectedUntil or 0) > now) then
    return false
  end
  return (target.watchedUntil or 0) > now or veafLive.contacts[side][name] ~= nil
end

--- The contact a side holds on a unit (`holds`), where it last saw it. The place follows the unit while its target is
--- watched or a radar of the side sees it, and stays where it was otherwise. A contact out of time is forgotten.
--- @param side string the side that detects
--- @param name string|nil the unit's name
--- @param target table|nil its target
--- @param point table where the unit is, `x` and `z`
--- @param heading number|nil where it points, from the map's north
--- @param radar boolean|nil whether a radar of the side sees it now
--- @return table|nil `{ age, left }`, whole seconds since it was seen and before it leaves; and, once lost, its last known
---   `x`, `z` and `heading` (from the map's north)
function veafLive.contactOn(side, name, target, point, heading, radar)
  local held = veafLive.contacts[side]
  if not veafLive.holds(side, name, target) then
    if name then
      held[name] = nil
    end
    return nil
  end
  local now = timer.getTime()
  local left = math.ceil(target.detectedUntil - now)
  if radar or target.watchedUntil and target.watchedUntil > now then
    held[name] = { x = point.x, z = point.z, heading = heading, at = now }
    return { age = 0, left = left }
  end
  local contact = held[name]
  return { age = math.floor(now - contact.at), left = left, x = contact.x, z = contact.z, heading = contact.heading }
end

--- A contact as the bot gets it: `age` and `left`, and, once lost, its last known place in the shape of a unit's (`lat`,
--- `lon`, `mgrs`, `elevation`, `heading` in degrees true). A unit seen now needs no place: the unit's own is the one.
--- @param contact table|nil `contactOn`
--- @return table|nil
function veafLive.contactEntry(contact)
  if not (contact and contact.x) then
    return contact
  end
  local lat, lon = coord.LOtoLL({ x = contact.x, y = 0, z = contact.z })
  return {
    age = contact.age,
    left = contact.left,
    lat = lat,
    lon = lon,
    mgrs = mgrsOf(lat, lon),
    elevation = elevationAt(contact.x, contact.z),
    heading = trueHeadingOf(contact, contact.heading),
  }
end

-------------------------------------------------------------------------------------------------------------------------------------------------------------
-- The weapons in flight (shared with the campaign, which also records where they end)
-------------------------------------------------------------------------------------------------------------------------------------------------------------

--- Outside a campaign: seconds between two rockets of one salvo, and the most weapons followed at once, the figures of a
--- campaign's `shots` (the cost of a full hundred is measured in FEAT-SITAC-LIVE-GAPS 01).
veafLive.SHOTS = { salvo_seconds = 1, max_in_flight = 100 }

--- The weapon categories followed, by DCS's `Weapon.Category`: shells (and guns, which raise no S_EVENT_SHOT) and
--- torpedoes are left out.
local FOLLOWED_WEAPONS = { [1] = "missile", [2] = "rocket", [3] = "bomb" }

--- The weapons in flight outside a campaign, in `followWeapon`'s shape: those fired while a lease runs, forgotten with it.
veafLive.weaponsInFlight = {}

--- The last weapon id handed out.
veafLive.weaponSeq = 0

--- What identifies a DCS weapon from one event to the next: its object id, the object itself when DCS gives none.
function veafLive.weaponKey(weapon)
  if type(weapon) ~= "table" then
    return nil
  end
  return weapon.id_ or weapon
end

--- The DCS weapon of a followed one, if it still exists, and where it is now.
--- @param tracked table as `followWeapon` gives it
--- @return table|nil the point
function veafLive.weaponPoint(tracked)
  if not ask(tracked.object, "isExist") then
    return nil
  end
  return pointOf(tracked.object)
end

--- A rocket's salvo: the followed rocket the same shooter fired less than `window` seconds before it.
local function salvoOf(followed, shooterName, now, window)
  if shooterName == nil then
    return nil
  end
  for index = #followed, 1, -1 do
    local tracked = followed[index]
    if tracked.category == "rocket" and tracked.shooterName == shooterName and now - tracked.lastShotAt <= window then
      return tracked
    end
  end
  return nil
end

--- A weapon fired (S_EVENT_SHOT): add the missile, the bomb or the rocket salvo to a book's `weaponsInFlight`. A rocket the
--- same shooter fires within `salvo_seconds` of the previous one joins its salvo, one object for a whole pod. Beyond
--- `max_in_flight` weapons in the book, a new one is not followed: a burst costs no more than that.
--- @param book table what holds `weaponsInFlight` and `weaponSeq`: this module, or the campaign
--- @param event table as veafEventHandler hands it over: `weapon` the DCS weapon, `dcsInitiator` the shooter
--- @param setting function `setting(name)`, the figures of `SHOTS`
--- @return table|nil the followed weapon, or the salvo joined: `{ id, object, type, name, category, shooter, shooterName,
--- shooterType, side, count, firedAt, lastShotAt, point }`, `object` a salvo's first rocket; nil when it is not followed
function veafLive.followWeapon(book, event, setting)
  local weapon = event and event.weapon
  local desc = ask(weapon, "getDesc")
  local category = type(desc) == "table" and FOLLOWED_WEAPONS[desc.category] or nil
  if not category then
    return nil
  end
  local shooter = event.dcsInitiator
  local shooterName = ask(shooter, "getName")
  local now = timer.getTime()
  local salvo = category == "rocket" and salvoOf(book.weaponsInFlight, shooterName, now, setting("salvo_seconds")) or nil
  if salvo then
    salvo.count, salvo.lastShotAt = salvo.count + 1, now
    return salvo
  end
  if #book.weaponsInFlight >= setting("max_in_flight") then
    return nil
  end
  local point = pointOf(weapon)
  if not point then
    return nil
  end
  book.weaponSeq = book.weaponSeq + 1
  local tracked = {
    id = book.weaponSeq,
    object = weapon,
    type = ask(weapon, "getTypeName"),
    name = desc.displayName,
    category = category,
    shooter = ask(shooter, "getPlayerName") or shooterName,
    shooterName = shooterName,
    shooterType = ask(shooter, "getTypeName"),
    side = sideNameOf(ask(weapon, "getCoalition") or ask(shooter, "getCoalition")),
    count = 1,
    firedAt = now,
    lastShotAt = now,
    point = point,
  }
  table.insert(book.weaponsInFlight, tracked)
  return tracked
end

--- Followed weapons as the live feed sends them with the players' aircraft: the `players` position shape (`latitude`,
--- `longitude`, `altitude`), `heading` (degrees true) and `speed` (m/s), plus `id` (the same through the weapon's flight),
--- `type` (DCS's), `name` (its display name), `category` (`missile`, `rocket` or `bomb`), `shooter` (the player's name,
--- else the unit's), `shooterType`, `side` and `count` (a salvo's rockets). One gone is left out.
--- @param followed table a list, as `followWeapon` fills it
--- @return table a list
--- @return table the followed weapons still in flight
function veafLive.weaponEntries(followed)
  local weapons, flying = {}, {}
  for _, tracked in ipairs(followed) do
    local point = veafLive.weaponPoint(tracked)
    if point then
      local entry = placed({
        id = tracked.id,
        type = tracked.type,
        name = tracked.name,
        category = tracked.category,
        shooter = tracked.shooter,
        shooterType = tracked.shooterType,
        side = tracked.side,
        count = tracked.count,
      }, point)
      local heading
      heading, entry.speed = motionOf(tracked.object)
      entry.heading = trueHeadingOf(point, heading)
      table.insert(weapons, entry)
      table.insert(flying, tracked)
    end
  end
  return weapons, flying
end

--- The weapons in flight of a mission with no campaign, both sides', read now; those that ended are forgotten. The
--- players' message asks it once a second, and nothing else looks at a weapon.
--- @return table a list
function veafLive.liveWeapons()
  local weapons
  weapons, veafLive.weaponsInFlight = veafLive.weaponEntries(veafLive.weaponsInFlight)
  return weapons
end

-------------------------------------------------------------------------------------------------------------------------------------------------------------
-- The feed
-------------------------------------------------------------------------------------------------------------------------------------------------------------

--- The rates of the feed when no campaign sets them (FEAT-SITAC-LIVE-ANY-MISSION 01 measured them on the busiest Open
--- Training: 810 ground units and 60 players cost about 6 ms of Lua a second, in slices of 1 ms at most): the players'
--- aircraft every `players_seconds`, a pass over the ground units every `ground_seconds`, `batch_units` units a batch.
veafLive.DEFAULTS = { players_seconds = 1, ground_seconds = 3, batch_units = 50 }

--- Seconds a lease runs when the bot does not say, and the most it may ask. The website forwards a renewal at most every
--- 20 s: every 30 s while a map alone has its "Real-time" switch on, every 20 s while its SITAC records the flight. A
--- page closed or hidden, with nothing recorded, costs the server nothing after this.
veafLive.LEASE_SECONDS = 60
veafLive.MAX_LEASE_SECONDS = 300

--- Seconds between two batches of a ground pass: 800 units at 50 a batch go out in 1.6 s.
veafLive.BATCH_SECONDS = 0.1

--- Mission time the lease runs until; nil when none was opened or it ran out.
veafLive.leaseUntil = nil

--- The feed's loop: nil when it does not run; else `{ nextPlayers, nextGround, pass, passes }`, `pass` being the ground
--- pass under way, `{ number, refs, next }`.
veafLive.loop = nil

--- What a campaign hands over (`setProvider`); nil for any other mission.
veafLive.provider = nil

--- Hand the feed a mission's own readings, in place of DCS's. Every field is optional:
--- - `active()`: whether the provider is in use now (a campaign module loaded with no campaign running is not);
--- - `setting(name)`: a rate of `DEFAULTS`, nil for the default;
--- - `ownSide()`: the players' side, the only one whose fuel and weapons are sent (nil: every side's);
--- - `aircraft()`, `weapons()`: the lists sent with the players;
--- - `groundRefs()` and `groundUnits(refs, first, last)`: the ground units of a pass, read a batch at a time;
--- - `started()`: the real time the mission run started;
--- - `campaign()`: the campaign that runs, `{ name, folder, persistent }` (`folder` its save folder's name);
--- - `websiteAction(request)`: the website's action, answered by the provider.
--- @param provider table|nil
function veafLive.setProvider(provider)
  veafLive.provider = provider
end

--- The provider in use now, or nil.
--- @return table|nil
function veafLive.activeProvider()
  local provider = veafLive.provider
  if provider and (provider.active == nil or provider.active()) then
    return provider
  end
  return nil
end

--- A rate of the feed: the provider's, else `DEFAULTS`.
--- @param name string
--- @return number
function veafLive.setting(name)
  local provider = veafLive.activeProvider()
  local value = provider and provider.setting and provider.setting(name)
  if value == nil then
    value = veafLive.DEFAULTS[name]
  end
  return value
end

--- Hand a table to DCSServerBot, when it runs the server (`dcsbot.sendBotTable`, defined in the mission by the bot's
--- `Scripts/net/DCSServerBot/DCSServerBot.lua`; its plugins' listeners take it by its `command`).
--- @param message table
--- @return boolean true when it was handed over
function veafLive.sendToBot(message)
  if not (dcsbot and dcsbot.sendBotTable) then
    return false
  end
  local ok, problem = pcall(dcsbot.sendBotTable, message)
  if not ok then
    veaf.loggers.get(veafLive.Id):error("cannot send [%s] to DCSServerBot: %s", tostring(message.command), tostring(problem))
  end
  return ok
end

--- The real time, in seconds since 1970 (UTC), from `os.time`; nil when the scripting environment sanitized `os`.
--- @return number|nil
function veafLive.wallClock()
  local l_os = os
  if not l_os and SERVER_CONFIG and SERVER_CONFIG.getModule then
    l_os = SERVER_CONFIG.getModule("os")
  end
  if l_os and l_os.time then
    local ok, now = pcall(l_os.time)
    if ok and type(now) == "number" then
      return now
    end
  end
  return nil
end

--- The real time this mission run started, read when the scripts load: the website clears its contact cards when it
--- changes (FEAT-CAMPAIGN-SITAC-CONTROLLER 16). Nil without `os`: the bot then gives the mission's load time.
veafLive.startedAt = veafLive.wallClock()

--- The real time the mission run started: the provider's, else `startedAt`.
--- @return number|nil
function veafLive.started()
  local provider = veafLive.activeProvider()
  if provider and provider.started then
    return provider.started()
  end
  return veafLive.startedAt
end

--- The players' aircraft of both sides: the state file's `players` shape (`coalition`, `unitType`, `playerName`,
--- `latitude`, `longitude`, `altitude`), plus the unit's `name`, its `heading` (degrees true, 0 to 360) and its ground
--- `speed` (m/s), and its `pressure_altitude` (`pressureAltitude`); a player of `own` also his `fuel` (`fuelOf`) and `weapons` (`weaponsOf`), what LotATC calls datalink
--- data, and every player when `own` is nil; and, for the contact card (FEAT-CAMPAIGN-SITAC-CONTROLLER 16), the slot's
--- `callsign`, the player's `spawnedAt` and the unit's `objectId`.
--- @param own string|nil the players' side, nil for every side
--- @return table a list
function veafLive.livePlayers(own)
  local players = {}
  for _, side in ipairs({ "blue", "red" }) do
    local ok, units = pcall(coalition.getPlayers, veafLive.SIDES[side])
    for _, unit in ipairs(ok and type(units) == "table" and units or {}) do
      local okName, name = pcall(unit.getPlayerName, unit)
      local okType, typeName = pcall(unit.getTypeName, unit)
      local okUnit, unitName = pcall(unit.getName, unit)
      local point = pointOf(unit)
      if okName and name and okType and point then
        local entry = placed({ coalition = side, unitType = typeName, playerName = name, name = okUnit and unitName or nil }, point)
        local heading
        heading, entry.speed = motionOf(unit)
        entry.heading = trueHeadingOf(point, heading)
        entry.pressure_altitude = pressureAltitude(point)
        entry.callsign, entry.spawnedAt, entry.objectId = callsignOf(unit), spawnedAtOf(unit, name), objectIdOf(unit)
        if own == nil or side == own then
          entry.fuel, entry.weapons = fuelOf(unit), weaponsOf(unit)
        end
        table.insert(players, entry)
      end
    end
  end
  return players
end

--- The side opposed to `blue` or `red`.
local function enemyOf(side)
  return side == "blue" and "red" or "blue"
end

--- Which sides know of a unit, for a mission with no campaign: `{ blue = boolean, red = boolean }`, its own side always
--- true, the other when its radars see the unit or when it holds a contact on it. The bot turns it into the `detected`
--- of the side a controller watches.
--- @param side string the unit's side
--- @param radar boolean whether the other side's radars see it
--- @param contact table|nil the other side's contact
--- @return table
local function detectedBy(side, radar, contact)
  return { [side] = true, [enemyOf(side)] = radar or contact ~= nil }
end

--- A live DCS unit in the sitac's `units` shape (the campaign's `sitacUnitOf`): `side`, `kind`, `type`, `role`, `group`,
--- `name`, `lat`, `lon`, `mgrs`, `detected`, `heading` (degrees true) and `speed`; an aircraft its `altitude` and `pressure_altitude`, any other
--- unit its terrain `elevation` and, for an air defence unit, its `threat`; `contacts`, by side, the contact the other
--- side holds on it (`contactEntry`). Nil when the unit cannot be read.
--- @param unit table a DCS unit
--- @param side string `blue` or `red`
--- @param kind string `aircraft`, `ground` or `ship`
--- @param group string|nil the group's name
--- @param options table|nil `known` true when both sides know the unit without a radar, `inert` true for a static object,
---   which has no weapon and so no `threat`, `target` what the other side detects it with (`veafLive.targets`)
--- @return table|nil
function veafLive.unitEntry(unit, side, kind, group, options)
  options = options or {}
  local point = pointOf(unit)
  local okType, typeName = pcall(unit.getTypeName, unit)
  if not (point and okType) then
    return nil
  end
  local okName, name = pcall(unit.getName, unit)
  name = okName and name or nil
  local lat, lon = coord.LOtoLL({ x = point.x, y = 0, z = point.z })
  local heading, speed = motionOf(unit)
  local aircraft = kind == "aircraft"
  local detected, contacts = { blue = true, red = true }, nil
  if not options.known then
    local other = enemyOf(side)
    local radar = name ~= nil and veafLive.radarDetectedNames(other)[name] == true
    local contact = options.target and veafLive.contactOn(other, name, options.target, point, heading, radar)
    detected = detectedBy(side, radar, contact)
    contacts = contact and { [other] = veafLive.contactEntry(contact) } or nil
  end
  return {
    side = side,
    kind = kind,
    type = typeName,
    role = aircraft and veafLive.aircraftRole(typeName) or veafLive.unitRole(typeName),
    group = group,
    name = name,
    lat = lat,
    lon = lon,
    mgrs = mgrsOf(lat, lon),
    detected = detected,
    contacts = contacts,
    altitude = aircraft and point.y or nil,
    pressure_altitude = aircraft and pressureAltitude(point) or nil,
    elevation = not aircraft and elevationAt(point.x, point.z) or nil,
    heading = trueHeadingOf(point, heading),
    speed = speed,
    threat = not aircraft and not options.inert and veafLive.unitThreat(typeName, unit) or nil,
  }
end

--- Whether a group is in the world now: a late-activated group is listed by `coalition.getGroups` and answers `isExist`
--- before its activation; only `isActive` tells (`docs/agents/dcs-runtime-traps.md`).
--- @param group table a DCS group
--- @return boolean
local function groupActive(group)
  local ok, active = pcall(function()
    local unit = group:getUnit(1)
    return unit ~= nil and unit:isActive()
  end)
  return ok and active == true
end

--- The living units of the activated groups of a category, both sides, as `{ side, unit, group }`.
--- @param categories table DCS group categories
--- @param keep function|nil `keep(unit)` true to keep a unit
--- @return table a list
local function activeUnits(categories, keep)
  local found = {}
  for _, side in ipairs({ "blue", "red" }) do
    for _, category in ipairs(categories) do
      local okGroups, groups = pcall(coalition.getGroups, veafLive.SIDES[side], category)
      for _, group in ipairs(okGroups and type(groups) == "table" and groups or {}) do
        if groupActive(group) then
          local okGroupName, groupName = pcall(group.getName, group)
          local okUnits, units = pcall(group.getUnits, group)
          for _, unit in ipairs(okUnits and type(units) == "table" and units or {}) do
            local okAlive, alive = pcall(veaf.isUnitAlive, unit)
            if okAlive and alive and (keep == nil or keep(unit)) then
              table.insert(found, { side = side, unit = unit, group = okGroupName and groupName or nil, category = category })
            end
          end
        end
      end
    end
  end
  return found
end

--- The names of the groups and statics both sides know without a radar: those of the active training combat zones
--- (FIX-SITAC-LIVE-ZONE-STATICS 02). Empty in a mission with no combat zone.
--- @return table a set of names
local function knownNames()
  return veafCombatZone and veafCombatZone.activeTrainingNames() or {}
end

--- The AI aircraft in flight, both sides, for a mission with no campaign: the sitac's `units` shape (`unitEntry`,
--- `kind = "aircraft"`). A human's aircraft is in the players' list, one on the ground is left out.
--- @return table a list
function veafLive.liveAircraft()
  local aircraft, known = {}, knownNames()
  local inFlight = function(unit)
    local okAir, inAir = pcall(unit.inAir, unit)
    local okPlayer, player = pcall(unit.getPlayerName, unit)
    return okAir and inAir == true and okPlayer and player == nil
  end
  for _, found in ipairs(activeUnits({ Group.Category.AIRPLANE, Group.Category.HELICOPTER }, inFlight)) do
    local entry = veafLive.unitEntry(found.unit, found.side, "aircraft", found.group, { known = known[found.group] })
    if entry then
      table.insert(aircraft, entry)
    end
  end
  return aircraft
end

--- What the other side detects of the ground units outside a campaign, by key: `zone:` and the name of an active combat
--- zone and the side of its units, or `group:` and the name of any other group (FEAT-SITAC-GROUND-CONTACTS). Those of a
--- zone deactivated or of a group gone are forgotten at the next ground pass.
veafLive.targets = {}

--- The active combat zones the other side has to detect, by group name: `{ key, center, radius }`. A training zone is known
--- without that.
local function zoneTargets()
  local byGroup = {}
  for _, zone in ipairs(veafCombatZone and veafCombatZone.activeCircles() or {}) do
    for _, name in ipairs(zone.names) do
      byGroup[name] = byGroup[name] or zone
    end
  end
  return byGroup
end

--- The ground units and ships of a pass, for a mission with no campaign: references not read yet, `{ side, unit, group,
--- category, known, static, target, zone }`, of the activated groups of both sides, then the targets the active combat
--- zones placed as static objects (`static` true), which are in no group. `known` is true for a training zone's.
--- `target` is the key in `veafLive.targets`, `zone` the zone it stands for, nil for a group.
--- @return table a list
function veafLive.groundRefs()
  local refs = activeUnits({ Group.Category.GROUND, Group.Category.SHIP })
  for _, target in ipairs(veafCombatZone and veafCombatZone.activeZoneStatics() or {}) do
    local side = sideNameOf(ask(target.static, "getCoalition"))
    if side then
      local ship = attributesOf(ask(target.static, "getTypeName"))["Ships"]
      local category = ship and Group.Category.SHIP or Group.Category.GROUND
      table.insert(refs, { side = side, unit = target.static, group = target.name, category = category, static = true })
    end
  end
  local known, zones, targets = knownNames(), zoneTargets(), {}
  for _, ref in ipairs(refs) do
    ref.known = known[ref.group]
    if ref.group and not ref.known then
      ref.zone = zones[ref.group]
      ref.target = ref.zone and "zone:" .. ref.zone.name .. ":" .. ref.side or "group:" .. ref.group
      targets[ref.target] = targets[ref.target] or veafLive.targets[ref.target] or {}
    end
  end
  veafLive.targets = targets
  return refs
end

--- Whether the unit of a ground pass is still there. A destroyed static still has its object, and a static has no
--- `isActive`: `veafCombatZone.getStandingStatic` tells.
--- @param ref table one of `groundRefs`
--- @return boolean
local function stillThere(ref)
  if ref.static then
    return veafCombatZone.getStandingStatic(ref.group) ~= nil
  end
  local ok, alive = pcall(veaf.isUnitAlive, ref.unit)
  return ok and alive == true
end

--- Detect a target when this pass sees it by this unit: a zone by its circle, once a pass; a group by any of its vehicles.
--- @param watch table the `veafLive.watch` of the side that detects
--- @param ref table one of `groundRefs`
--- @param target table its target
local function watchTarget(watch, ref, target)
  if target.seenAt == watch.at or (ref.zone and target.askedAt == watch.at) then
    return
  end
  target.askedAt = watch.at
  local point = ref.zone and ref.zone.center or pointOf(ref.unit)
  local range = ref.zone and ref.zone.radius or veafLive.INTEL.convoy_range
  local how = point and veafLive.sees(watch, ref.target, point, range)
  if how then
    if (target.detectedUntil or 0) <= watch.at then
      veaf.loggers.get(veafLive.Id):info("[%s] detected by the %s side: %s", ref.target, watch.side, how)
    end
    target.seenAt = watch.at
    veafLive.detect(target, ref.zone and veafLive.INTEL.seconds or veafLive.INTEL.convoy_seconds)
  end
end

--- The units of `refs` from `first` to `last`, read now (`unitEntry`); one gone since the pass began is left out.
--- @param refs table `groundRefs`
--- @param first number
--- @param last number
--- @param watches table|nil what each side detects with in this pass, by side name (`veafLive.watch`): a unit it sees
---   detects its whole zone or group. The units of the group already read show it at the next pass.
--- @return table a list
function veafLive.groundUnits(refs, first, last, watches)
  local units = {}
  for index = first, last do
    local ref = refs[index]
    if stillThere(ref) then
      local kind = ref.category == Group.Category.SHIP and "ship" or "ground"
      local target = ref.target and veafLive.targets[ref.target]
      local watch = target and watches and watches[enemyOf(ref.side)]
      if watch then
        watchTarget(watch, ref, target)
      end
      local options = { known = ref.known, inert = ref.static, target = target }
      local entry = veafLive.unitEntry(ref.unit, ref.side, kind, ref.group, options)
      if entry then
        table.insert(units, entry)
      end
    end
  end
  return units
end

--- Forget what a side held on the units a whole pass did not read: a unit placed again under the same name is another one.
--- @param there table the names of the units read, as a set
local function forgetGone(there)
  for _, held in pairs(veafLive.contacts) do
    for name in pairs(held) do
      if not there[name] then
        held[name] = nil
      end
    end
  end
end

--- Send the next batch of a ground pass: up to `batch_units` of its units, read now. `first` is the rank of the batch's
--- first unit in the pass, `total` the units of the pass, `last` true on the batch that ends it, and `count` says how
--- many were sent.
--- @param pass table `{ number, refs, next, there, watches }`
--- @return boolean true when the pass is over
local function sendGroundBatch(pass)
  local provider = veafLive.activeProvider()
  local first = pass.next
  local stop = math.min(#pass.refs, first + veafLive.setting("batch_units") - 1)
  pass.next = stop + 1
  local units
  if provider and provider.groundUnits then
    units = provider.groundUnits(pass.refs, first, stop)
  else
    units = veafLive.groundUnits(pass.refs, first, stop, pass.watches)
    for _, unit in ipairs(units) do
      pass.there[unit.name or ""] = true
    end
    if pass.next > #pass.refs then
      forgetGone(pass.there)
    end
  end
  veafLive.sendToBot({
    command = "campaignLiveUnits",
    time = timer.getTime(),
    pass = pass.number,
    first = first,
    count = #units,
    total = #pass.refs,
    last = pass.next > #pass.refs,
    units = units,
  })
  return pass.next > #pass.refs
end

--- The airfields of the map (no FARP, no ship) with the side that holds them: `{ id, name, side }`, `id` DCS's airdrome
--- id, `side` `blue`, `red` or `neutral`.
--- @return table a list
function veafLive.airfields()
  local names = { [coalition.side.BLUE] = "blue", [coalition.side.RED] = "red" }
  local airfields = {}
  local ok, airbases = pcall(world.getAirbases)
  for _, airbase in ipairs(ok and type(airbases) == "table" and airbases or {}) do
    local read, entry = pcall(function()
      if airbase:getDesc().category ~= Airbase.Category.AIRDROME then
        return nil
      end
      return { id = airbase:getID(), name = airbase:getName(), side = names[airbase:getCoalition()] or "neutral" }
    end)
    if read and entry then
      table.insert(airfields, entry)
    end
  end
  return airfields
end

--- The bullseye of each side the mission declares one for, as `{ latitude, longitude }` (the mission table's vec2:
--- its `y` is the runtime `z`). A side with none is left out.
--- @return table `{ blue = ..., red = ... }`
function veafLive.bullseye()
  local bullseye = {}
  for side in pairs(veafLive.SIDES) do
    local vec2 = veaf.getBullseye and veaf.getBullseye(side)
    if type(vec2) == "table" and vec2.x and vec2.y then
      local latitude, longitude = coord.LOtoLL({ x = vec2.x, y = 0, z = vec2.y })
      bullseye[side] = { latitude = latitude, longitude = longitude }
    end
  end
  return bullseye
end

--- Send the airfields' sides (`campaignLiveAirfields`) when one changed since the last time, or when the lease was just
--- opened or renewed: a bot that restarted has forgotten them. Both sides' `bullseye` goes with them, the bot cuts it
--- for each reader; a campaign's is in its save (FEAT-SITAC-LIVE-GAPS).
local function sendAirfields(loop, now)
  local airfields = veafLive.airfields()
  local parts = {}
  for _, airfield in ipairs(airfields) do
    table.insert(parts, tostring(airfield.id) .. "=" .. airfield.side)
  end
  local signature = table.concat(parts, ";")
  if signature ~= loop.airfields then
    loop.airfields = signature
    local bullseye = veafLive.activeProvider() == nil and veafLive.bullseye() or nil
    veafLive.sendToBot({ command = "campaignLiveAirfields", time = now, airfields = airfields, bullseye = bullseye })
  end
end

-------------------------------------------------------------------------------------------------------------------------------------------------------------
-- The weather (FEAT-SITAC-LIVE-WEATHER)
-------------------------------------------------------------------------------------------------------------------------------------------------------------

--- The mission's weather for a sitac's weather panel, the ATIS at a sea-level point (`veafWeather.sitacMissionWeather`):
--- shared by the live feed and the campaign's `sitac` block, so both give the same figures.
--- @return table|nil the weather; nil without `veafWeather`, or when it failed
--- @return string|nil why it failed
function veafLive.sitacMissionWeather()
  if not (veafWeather and veafWeather.sitacMissionWeather) then
    return nil
  end
  local ok, weather = pcall(veafWeather.sitacMissionWeather, { x = 0, y = 0, z = 0 })
  if not ok then
    return nil, tostring(weather)
  end
  return weather
end

--- The weather the ATIS gives at an airbase (`veafWeather.sitacWeather` at its point, with its `veafAirbase` for the
--- runway in service): shared by the live feed and the campaign's `sitac` block.
--- @param airbaseName string the DCS airbase's name
--- @return table|nil the weather; nil without `veafWeather`, or when it failed
--- @return string|nil why it failed
function veafLive.sitacAirfieldWeather(airbaseName)
  if not (veafWeather and veafWeather.sitacWeather) then
    return nil
  end
  local ok, weather = pcall(function()
    local veafAirbase = veafAirbases and veafAirbases.getAirbaseByName(airbaseName) or nil
    return veafWeather.sitacWeather(Airbase.getByName(airbaseName):getPoint(), veafAirbase)
  end)
  if not ok then
    return nil, tostring(weather)
  end
  return weather
end

--- Airfields whose weather is read per tick: an ATIS reading makes several DCS calls, and a large theatre has some
--- seventy airfields. The reading is spread over the ticks as the ground units are.
veafLive.WEATHER_AIRFIELDS_PER_TICK = 5

--- The weather message once read (`campaignLiveWeather`), nil before: the mission's weather is static, it is read once
--- per mission and never again (DCS's dynamic weather is not followed: `known-limitations.yaml`).
veafLive.weatherMessage = nil

--- The reading under way, `{ airfields, next, records, weather }`, nil when none runs.
veafLive.weatherReading = nil

--- Whether the bot waits for the weather: set by a lease that asks for it, cleared once it is sent.
veafLive.weatherWanted = false

--- Read the weather of a few more airfields (`WEATHER_AIRFIELDS_PER_TICK`), the mission's weather first; the message
--- once every airfield is read. An airfield that fails is logged and left out.
--- @param now number the mission time
--- @return table|nil the message, once whole
local function readWeather(now)
  local reading = veafLive.weatherReading
  if not reading then
    local weather, problem = veafLive.sitacMissionWeather()
    if problem then
      veaf.loggers.get(veafLive.Id):warn("no mission weather for the live map: %s", problem)
    end
    reading = { airfields = veafLive.airfields(), next = 1, records = {}, weather = weather }
    veafLive.weatherReading = reading
    return nil
  end
  local stop = math.min(#reading.airfields, reading.next + veafLive.WEATHER_AIRFIELDS_PER_TICK - 1)
  for index = reading.next, stop do
    local airfield = reading.airfields[index]
    local weather, problem = veafLive.sitacAirfieldWeather(airfield.name)
    if weather then
      table.insert(reading.records, { id = airfield.id, weather = weather })
    elseif problem then
      veaf.loggers.get(veafLive.Id):warn("airfield [%s]: no weather for the live map: %s", tostring(airfield.name), problem)
    end
  end
  reading.next = stop + 1
  if reading.next <= #reading.airfields then
    return nil
  end
  veafLive.weatherReading = nil
  return { command = "campaignLiveWeather", time = now, weather = reading.weather, airfields = reading.records }
end

--- Send the weather (`campaignLiveWeather`) when the bot waits for it, outside a campaign (a campaign's map has its
--- weather in its `sitac` block): the message read before, else a few more airfields of the reading. A mission without
--- `veafWeather` sends nothing; a campaign that starts during a reading drops it. A message without the mission's
--- weather is sent but not kept, so the next bot that asks gets a new reading.
--- @param now number the mission time
local function sendWeather(now)
  if veafLive.activeProvider() ~= nil then
    veafLive.weatherWanted, veafLive.weatherReading = false, nil
    return
  end
  if not veafLive.weatherWanted or not (veafWeather and veafWeather.sitacWeather) then
    return
  end
  local message = veafLive.weatherMessage or readWeather(now)
  if message then
    veafLive.weatherWanted = false
    if message.weather ~= nil then
      veafLive.weatherMessage = message
    end
    veafLive.sendToBot(message)
  end
end

--- The players' message: the players, the AI aircraft and the weapons in flight, the mission run's start, and the
--- players' side when a campaign says it (`side`; absent when both sides play): the bot cuts a controller's view for
--- it, so a campaign's map asked by server shows the same as by its key.
--- @return table
local function playersMessage(now)
  local provider = veafLive.activeProvider()
  local own = provider and provider.ownSide and provider.ownSide() or nil
  return {
    command = "campaignLivePlayers",
    time = now,
    started = veafLive.started(),
    side = own,
    players = veafLive.livePlayers(own),
    aircraft = provider and provider.aircraft and provider.aircraft() or (provider == nil and veafLive.liveAircraft() or {}),
    weapons = provider and provider.weapons and provider.weapons() or (provider == nil and veafLive.liveWeapons() or {}),
  }
end

--- One tick of the feed: the players when due, a pass started when due, a batch of the pass under way, the weather
--- when the bot waits for it (a few airfields a tick); then the next tick, or the end of the loop once the lease ran out.
local function tick(loop)
  if veafLive.loop ~= loop then
    return
  end
  local now = timer.getTime()
  if not veafLive.leaseUntil or now >= veafLive.leaseUntil then
    veafLive.loop, veafLive.leaseUntil = nil, nil
    veafLive.weaponsInFlight = {}
    return
  end
  if now >= loop.nextPlayers then
    loop.nextPlayers = now + veafLive.setting("players_seconds")
    veafLive.sendToBot(playersMessage(now))
  end
  if not loop.pass and now >= loop.nextGround then
    loop.nextGround = now + veafLive.setting("ground_seconds")
    loop.passes = loop.passes + 1
    sendAirfields(loop, now)
    local provider = veafLive.activeProvider()
    local refs = provider and provider.groundRefs and provider.groundRefs() or veafLive.groundRefs()
    loop.pass = { number = loop.passes, refs = refs, next = 1, there = {} }
    -- a campaign detects on its own beat, watched or not
    if provider == nil and now >= (loop.nextWatch or now) then
      loop.nextWatch = now + veafLive.WATCH_SECONDS
      loop.pass.watches = {}
      for side in pairs(veafLive.SIDES) do
        loop.pass.watches[side] = veafLive.watch(side, veafLive.INTEL.overflight_altitude)
      end
    end
  end
  if loop.pass and sendGroundBatch(loop.pass) then
    loop.pass = nil
  end
  sendWeather(now)
  local busy = loop.pass or veafLive.weatherReading
  local wake = busy and now + veafLive.BATCH_SECONDS or math.min(loop.nextPlayers, loop.nextGround)
  veafScheduler.scheduleFunction(tick, { loop }, math.max(wake, now + veafLive.BATCH_SECONDS))
end

--- A weapon fired (S_EVENT_SHOT) outside a campaign: followed while the feed runs. A campaign follows its own
--- (`veafCampaign.onWeaponShot`), watched or not, for their impacts.
--- @param event table as veafEventHandler hands it over
function veafLive.onWeaponShot(event)
  if veafLive.loop and veafLive.activeProvider() == nil then
    veafLive.followWeapon(veafLive, event, function(name)
      return veafLive.SHOTS[name]
    end)
  end
end

--- Whether the shots are listened to: from the first lease on, so a mission nobody ever watches has no callback.
veafLive.shotsListened = nil

--- Open or renew the feed's lease: the mission sends the players' aircraft and the ground units to the bot until it
--- runs out. Called by DCSServerBot's campaign plugin, in the mission environment, while a website map has its
--- "Real-time" switch on.
--- The bot says whether it waits for the weather (FEAT-SITAC-LIVE-WEATHER): it asks while it has none, so at the first
--- lease of a mission and after its own restart, and the mission sends it once. A bot that does not say (an older hook)
--- gets it when a lease opens.
--- @param seconds number|nil how long, `LEASE_SECONDS` by default, `MAX_LEASE_SECONDS` at most
--- @param weatherWanted boolean|nil true when the bot has no weather, false when it has it, nil when it does not say
--- @return number the mission time the lease runs until
function veafLive.lease(seconds, weatherWanted)
  seconds = tonumber(seconds) or veafLive.LEASE_SECONDS
  seconds = math.max(1, math.min(seconds, veafLive.MAX_LEASE_SECONDS))
  local now = timer.getTime()
  veafLive.leaseUntil = now + seconds
  if weatherWanted == true or (weatherWanted == nil and not veafLive.loop) then
    veafLive.weatherWanted = true
  end
  if not veafLive.shotsListened and veafEventHandler then
    veafLive.shotsListened = veafEventHandler.addCallback("veafLive.onWeaponShot", { "S_EVENT_SHOT" }, veafLive.onWeaponShot)
  end
  if not veafLive.loop then
    local loop = { nextPlayers = now, nextGround = now, passes = 0 }
    veafLive.loop = loop
    tick(loop)
  else
    veafLive.loop.airfields = nil
  end
  return veafLive.leaseUntil
end

--- Forget the lease and the loop (a mission starting again); the spawns seen, the weapons followed, the weather read and
--- the contacts go with them.
function veafLive.reset()
  veafLive.loop, veafLive.leaseUntil = nil, nil
  veafLive.weatherMessage, veafLive.weatherReading, veafLive.weatherWanted = nil, nil, false
  veafLive.weaponsInFlight = {}
  veafLive.playerSpawns = {}
  veafLive.lastWatch, veafLive.targets, veafLive.contacts = {}, {}, { blue = {}, red = {} }
end

-------------------------------------------------------------------------------------------------------------------------------------------------------------
-- The tactical notes (FEAT-SITAC-LIVE-FEEDBACK)
-------------------------------------------------------------------------------------------------------------------------------------------------------------

--- The note types the website offers; any other reads as `free`.
veafLive.NOTE_KINDS = { attack = true, capture = true, resupply = true, defend = true, free = true }

--- Seconds after the scripts load before the mission asks the bot for its notes, between two asks while it does not
--- answer, and how many times it asks: a bot that is down or restarting gets ten minutes.
veafLive.NOTES_FIRST_ASK_SECONDS = 5
veafLive.NOTES_ASK_SECONDS = 60
veafLive.NOTES_ASKS = 10

--- The notes drawn on the F10 map, by the website's id: `{ markId, signature }`.
veafLive.notes = {}

--- The set being received, by id: the bot sends it in several messages.
local incomingNotes = {}

--- Whether the bot answered with this mission's notes, an empty set included.
local notesReceived = false

--- A note's mark text: « [Attack] text (author) ». It starts with a bracket: never read as a command.
local function noteText(note)
  local kind = veafLive.NOTE_KINDS[note.kind] and note.kind or "free"
  local text = string.format("[%s] %s", veaf.t("live.note." .. kind), tostring(note.text or ""))
  return note.author and string.format("%s (%s)", text, tostring(note.author)) or text
end

--- Draw a note for its side, read-only: it is written and deleted on the website.
local function drawNote(note)
  local lat, lon, side = tonumber(note.lat), tonumber(note.lon), veafLive.SIDES[note.side]
  if not (note.id and lat and lon and side) then
    return
  end
  local id, text = tostring(note.id), noteText(note)
  local signature = table.concat({ note.side, string.format("%.6f", lat), string.format("%.6f", lon), text }, "|")
  local drawn = veafLive.notes[id]
  if drawn and drawn.signature == signature then
    return
  end
  if drawn then
    trigger.action.removeMark(drawn.markId)
  end
  local pos = coord.LLtoLO(lat, lon, 0)
  pos.y = land.getHeight({ x = pos.x, y = pos.z })
  local markId = veaf.getUniqueIdentifier()
  veafLive.notes[id] = { markId = markId, signature = signature }
  trigger.action.markToCoalition(markId, text, pos, side, true)
end

--- The whole set of the notes of this server, from the bot: those not drawn yet are, those changed are drawn again, and
--- those missing from the set are erased. The bot sends it when the mission asks, and each time the website changes it,
--- in one message or more. A set of another map changes nothing here; while a campaign runs (it has its own tasks), every
--- note is left out. The last message of a set is answered (`campaignActionResult`) when it carries an `id`: the website
--- then says the note is on the F10 map only when it is.
--- @param request table `{ id, theatre, first, last, notes = { { id, side, kind, text, author, lat, lon } } }`
--- @return boolean true when the set is whole and drawn
function veafLive.setNotes(request)
  if type(request) ~= "table" then
    return false
  end
  local drawn = request.theatre == env.mission.theatre and veafLive.takeNotes(request)
  if request.last and request.id then
    veafLive.sendToBot({ command = "campaignActionResult", id = request.id, ok = drawn })
  end
  return drawn
end

--- Take a message of this map's notes, and draw the set once whole: see `setNotes`.
--- @param request table
--- @return boolean true when the set is whole and drawn
function veafLive.takeNotes(request)
  if request.first then
    incomingNotes = {}
  end
  local ours = veafLive.activeProvider() == nil
  for _, note in ipairs(ours and type(request.notes) == "table" and request.notes or {}) do
    if type(note) == "table" and note.id then
      table.insert(incomingNotes, note)
    end
  end
  if not request.last then
    return false
  end
  notesReceived = true
  local kept = {}
  for _, note in ipairs(incomingNotes) do
    kept[tostring(note.id)] = true
    local ok, problem = pcall(drawNote, note)
    if not ok then
      veaf.loggers.get(veafLive.Id):error("cannot draw the note [%s]: %s", tostring(note.id), tostring(problem))
    end
  end
  incomingNotes = {}
  for id, drawn in pairs(veafLive.notes) do
    if not kept[id] then
      trigger.action.removeMark(drawn.markId)
      veafLive.notes[id] = nil
    end
  end
  return ours
end

--- Tell the bot which mission runs (`campaignMissionStarted`): its map and `campaign`, the campaign that runs or false for
--- any other mission; the bot answers with this server's notes. The bot asks for it too (its `campaignMissionRequest`):
--- after its own restart, and on a server paused before the first ask below, whose mission time stands still.
--- @return boolean true when it was handed over
function veafLive.announceMission()
  local provider = veafLive.activeProvider()
  local campaign = provider and provider.campaign and provider.campaign() or false
  return veafLive.sendToBot({ command = "campaignMissionStarted", theatre = env.mission.theatre, campaign = campaign })
end

--- Ask the bot for this server's notes (`announceMission`), again until it answers or `NOTES_ASKS` is reached.
--- @param asked number|nil how many times it was asked already
function veafLive.askNotes(asked)
  asked = asked or 0
  if notesReceived or asked >= veafLive.NOTES_ASKS then
    return
  end
  veafLive.announceMission()
  veafScheduler.scheduleFunction(veafLive.askNotes, { asked + 1 }, timer.getTime() + veafLive.NOTES_ASK_SECONDS)
end

--- Forget the notes drawn and ask for them again: what a mission load does.
function veafLive.startNotes()
  veafLive.notes, incomingNotes, notesReceived = {}, {}, false
  veafScheduler.scheduleFunction(veafLive.askNotes, {}, timer.getTime() + veafLive.NOTES_FIRST_ASK_SECONDS)
end

-------------------------------------------------------------------------------------------------------------------------------------------------------------
-- The website's actions
-------------------------------------------------------------------------------------------------------------------------------------------------------------

--- Run a VEAF marker command at a map point for a website user (`lat`, `lon`, `text` of the request), at `level`, for
--- `side`, as a pilot of that side would from the F10 map; the side is told who ran it.
--- @param request table `{ lat, lon, text, ... }`
--- @param level number the user's VEAF level, 0 at least
--- @param author string who the side is told ran it
--- @param side number the DCS coalition
--- @return boolean ok
--- @return string|nil reason
--- @return string|nil message
function veafLive.runMarkerCommand(request, level, author, side)
  local lat, lon, text = tonumber(request.lat), tonumber(request.lon), request.text
  if not (lat and lon and type(text) == "string" and text ~= "") then
    return false, "bad_request", nil
  end
  local pos = coord.LLtoLO(lat, lon, 0)
  pos.y = land.getHeight({ x = pos.x, y = pos.z })
  local done, why, told = veafCommands.executeAs(pos, text, side, level, author)
  if done then
    trigger.action.outTextForCoalition(side, veaf.t("campaign.website.action", author, text), 15)
    return true, nil, told
  end
  return false, why, told or veaf.t("campaign.website.refused_" .. tostring(why))
end

--- Run an action a website user asked for, and answer the bot (`campaignActionResult`). A campaign answers it itself
--- (its provider's `websiteAction`). Any other mission runs a VEAF marker command (`kind = "marker"`, `lat`, `lon`,
--- `text`) for the request's `side` (`blue` by default), at the level the bot computed and never above the admin's; it
--- has no other kind. Logged with the user's name and role.
--- @param request table `{ id, user, role, level, kind, side, ... }`
--- @return table `{ id, ok, reason, message }`, reason one of "bad_request", "level", "policy", "unknown", "not_run",
--- "refused" (the command's parameters, named in `message`), "error"
function veafLive.websiteAction(request)
  request = type(request) == "table" and request or {}
  local provider = veafLive.activeProvider()
  if provider and provider.websiteAction then
    local answered = provider.websiteAction(request)
    if answered then
      return answered
    end
  end
  local level = math.min(tonumber(request.level) or -1, veafSecurity.LEVEL_ADMIN)
  local author = string.format("%s (site)", tostring(request.user or "?"))
  local side = veafLive.SIDES[request.side] or veafLive.SIDES.blue
  local ok, reason, message
  if level < 0 then
    ok, reason, message = false, "level", veaf.t("campaign.website.refused_level")
  elseif request.kind ~= "marker" then
    ok, reason = false, "bad_request"
  else
    local run, done, why, told = pcall(veafLive.runMarkerCommand, request, level, author, side)
    if run then
      ok, reason, message = done, why, told
    else
      veaf.loggers.get(veafLive.Id):error("website action [%s] raised: %s", tostring(request.text), tostring(done))
      ok, reason = false, "error"
    end
  end
  veaf.loggers.get(veafLive.Id):info(
    "website action [%s] by [%s] (%s, level %d): %s",
    tostring(request.text),
    tostring(request.user),
    tostring(request.role),
    level,
    ok and "done" or ("refused, " .. tostring(reason))
  )
  local result = { command = "campaignActionResult", id = request.id, ok = ok, reason = reason, message = message }
  veafLive.sendToBot(result)
  return result
end

-- No `initialize()`: the mission asks for its notes by itself, whatever its configuration turns on.
veafLive.startNotes()
