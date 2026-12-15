--- Tests for veafCampaign.lua's enemy aircraft on the web map (FEAT-CAMPAIGN-SITAC-ENEMY-AIRCRAFT 01 and 02): the
--- `units` list of the `sitac` block and the live feed carry the enemy side's AI aircraft in flight, `detected` when an
--- AWACS or an early-warning radar of the players' side sees them on radar.
local _base = debug.getinfo(1, "S").source:match("^@(.+)[\\/]") or "."
luaunit = dofile(_base .. "/luaunit.lua")
dofile(_base .. "/dcs_mocks.lua")
local src = _base .. "/../../src/scripts/veaf"
dofile(src .. "/veaf.lua")
dofile(src .. "/veafI18n.lua")
dofile(src .. "/veafScheduler.lua")
dofile(src .. "/veafMath.lua")
dofile(src .. "/veafGeo.lua")
dofile(src .. "/veafMissionDb.lua")
dofile(src .. "/veafDcsSpawner.lua")
dofile(src .. "/dcsUnits.lua")
dofile(src .. "/veafUnits.lua")
dofile(src .. "/veafCasMission.lua")
dofile(src .. "/veafEventHandler.lua")
dofile(src .. "/veafRadio.lua")
dofile(src .. "/veafLive.lua")
dofile(src .. "/veafCampaign.lua")

-- ---------------------------------------------------------------------------
-- Helpers: a world of groups, by side and category
-- ---------------------------------------------------------------------------

local RADAR = 4 -- the value of `Controller.Detection.RADAR` in DCS
local DLINK = 32 -- and of `Controller.Detection.DLINK`

--- A persistent campaign of one blue and one red zone: blue flies, red is the enemy side.
local function persistentData()
  local function zone(name, owner, x)
    return {
      name = name,
      x = x,
      z = 0,
      radius = 2000,
      owner = owner,
      size = { size = 1, defense = 1, armor = 1, long_range_sam = false },
      garrison = { { name = name .. " garrison", units = { { type = "T-72B", x = x, z = 0, heading = 0, alive = true } } } },
    }
  end
  return {
    format_version = 1,
    campaign = "Bouclier de l'Oronte",
    mission = 1,
    persistent = true,
    player_side = "blue",
    dynamic = {},
    zones = { zone("Minakh", "blue", 0), zone("Anadan", "red", 150000) },
    connections = { { "Minakh", "Anadan" } },
    sides = {},
  }
end

--- A unit `x` metres north, `y` metres high, flying east at `speed` m/s. `options`: `active`, `inAir`, `exists`
--- (default true), `player`, `attributes` (a set of DCS attributes).
local function unitOf(name, typeName, x, y, speed, options)
  options = options or {}
  local unit = {}
  function unit.getName()
    return name
  end
  function unit.getTypeName()
    return typeName
  end
  function unit.getPlayerName()
    return options.player
  end
  function unit.isExist()
    return options.exists ~= false
  end
  function unit.isActive()
    return options.active ~= false
  end
  function unit.inAir()
    return options.inAir ~= false
  end
  function unit.hasAttribute(_, attribute)
    return (options.attributes or {})[attribute] == true
  end
  -- what DCS says of its sensors; left out (as on a mock of old), the module falls back on the attributes
  if options.radar ~= nil then
    function unit.hasSensors(_, sensor)
      return sensor == Unit.SensorType.RADAR and options.radar
    end
  end
  function unit.getPoint()
    return { x = x, y = y, z = 0 }
  end
  function unit.getPosition()
    return { p = { x = x, y = y, z = 0 }, x = { x = 0, y = 0, z = 1 } }
  end
  function unit.getVelocity()
    return { x = 0, y = 0, z = speed }
  end
  return unit
end

TestCampaignAircraft = {}

function TestCampaignAircraft:setUp()
  dcs_mocks.reset()
  self.saved = {
    fileSystem = veafCampaign.fileSystem,
    callbacks = veafEventHandler.callbacks,
    surface = land.getSurfaceType,
    LOtoLL = coord.LOtoLL,
    mission = env.mission,
    economy = veafCampaignEconomy,
    logistics = veafCampaignLogistics,
    support = veafSupport,
    getGroups = coalition.getGroups,
    getPlayers = coalition.getPlayers,
    detection = Controller.Detection,
    sensorType = Unit.SensorType,
    dcsbot = dcsbot,
  }
  veafEventHandler.callbacks = {}
  land.getSurfaceType = function()
    return land.SurfaceType.LAND
  end
  coord.LOtoLL = function(point)
    return 36 + point.x / 100000, 37 + point.z / 100000, 0
  end
  env.mission = { theatre = "Syria" }
  veafCampaignEconomy, veafCampaignLogistics, veafSupport = nil, nil, nil
  Controller.Detection = { VISUAL = 1, OPTIC = 2, RADAR = RADAR, IRST = 8, RWR = 16, DLINK = DLINK }
  Unit.SensorType = { OPTIC = 0, RADAR = 1, IRST = 2, RWR = 3 }
  -- the world: `self.world[side][category]` a list of groups
  self.world = {}
  self.asked = {} -- the detection filter each controller was asked with
  local world = self.world
  coalition.getGroups = function(side, category)
    return (world[side] or {})[category] or {}
  end
  coalition.getPlayers = function()
    return {}
  end
  veafCampaign.fileSystem = function()
    return nil, nil, "no file system in these tests"
  end
  veafCampaign.listeners = {}
  veafCampaign.saveParts = {}
  veafCampaign.data = persistentData()
  veafCampaign.initialize()
  veafCampaign.radarDetection = nil
  dcs_mocks.scheduledTasks = {}
end

function TestCampaignAircraft:tearDown()
  veafCampaign.fileSystem = self.saved.fileSystem
  veafEventHandler.callbacks = self.saved.callbacks
  land.getSurfaceType = self.saved.surface
  coord.LOtoLL = self.saved.LOtoLL
  env.mission = self.saved.mission
  veafCampaignEconomy, veafCampaignLogistics, veafSupport = self.saved.economy, self.saved.logistics, self.saved.support
  coalition.getGroups, coalition.getPlayers = self.saved.getGroups, self.saved.getPlayers
  Controller.Detection = self.saved.detection
  Unit.SensorType = self.saved.sensorType
  dcsbot = self.saved.dcsbot
  veafCampaign.data = nil
  veafCampaign.listeners = {}
  veafCampaign.saveParts = {}
  veafCampaign.convoys = {}
  veafCampaign.radarDetection = nil
end

--- Put a group in the world: `units` its units, `seen` the objects its controller detects on radar.
function TestCampaignAircraft:group(side, category, name, units, seen)
  local asked = self.asked
  local group = {}
  function group.getName()
    return name
  end
  function group.getUnits()
    return units
  end
  function group.getController()
    return {
      getDetectedTargets = function(_, ...)
        table.insert(asked, { group = name, filters = { ... } })
        local targets = {}
        for _, object in ipairs(seen or {}) do
          table.insert(targets, { object = object, visible = false, type = true, distance = true })
        end
        return targets
      end,
    }
  end
  self.world[side] = self.world[side] or {}
  self.world[side][category] = self.world[side][category] or {}
  table.insert(self.world[side][category], group)
  return group
end

--- A red CAP of one MiG-29A, 100 km north, 6000 m high, flying east at 250 m/s.
function TestCampaignAircraft:redCap(options)
  local unit = unitOf("Red CAP-1", "MiG-29A", 100000, 6000, 250, options)
  self:group(coalition.side.RED, Group.Category.AIRPLANE, "Red CAP", { unit })
  return unit
end

--- The block's aircraft, in the `units` list.
local function aircraftOf(units)
  local list = {}
  for _, unit in ipairs(units) do
    if unit.kind == "aircraft" then
      table.insert(list, unit)
    end
  end
  return list
end

-- ---------------------------------------------------------------------------
-- Ticket 01: the enemy aircraft in the `units` list
-- ---------------------------------------------------------------------------

function TestCampaignAircraft:test_an_enemy_ai_flight_in_the_air_is_listed_with_its_fields()
  self:redCap()
  local aircraft = aircraftOf(veafCampaign.sitacUnits())
  luaunit.assertEquals(#aircraft, 1)
  local unit = aircraft[1]
  luaunit.assertEquals(unit.side, "red")
  luaunit.assertEquals(unit.kind, "aircraft")
  luaunit.assertEquals(unit.type, "MiG-29A")
  luaunit.assertEquals(unit.role, "fighter")
  luaunit.assertEquals(unit.group, "Red CAP")
  luaunit.assertAlmostEquals(unit.lat, 37, 1e-9)
  luaunit.assertAlmostEquals(unit.lon, 37, 1e-9)
  luaunit.assertEquals(unit.mgrs, "37S BV 12345 67890")
  luaunit.assertEquals(unit.altitude, 6000)
  luaunit.assertAlmostEquals(unit.heading, 90, 0.01) -- a true bearing, a great circle's: 0.003 degree off due east
  luaunit.assertAlmostEquals(unit.speed, 250, 1e-9)
  luaunit.assertFalse(unit.detected)
  luaunit.assertNil(unit.zone)
  luaunit.assertNil(unit.route)
end

function TestCampaignAircraft:test_a_helicopter_is_listed_too()
  self:group(coalition.side.RED, Group.Category.HELICOPTER, "Red helos", { unitOf("Red helos-1", "Mi-24P", 1000, 300, 60) })
  local aircraft = aircraftOf(veafCampaign.sitacUnits())
  luaunit.assertEquals(#aircraft, 1)
  luaunit.assertEquals(aircraft[1].role, "helicopter")
end

function TestCampaignAircraft:test_the_aircraft_left_out()
  self:group(coalition.side.RED, Group.Category.AIRPLANE, "Red flight", {
    unitOf("On the ground", "MiG-29A", 0, 0, 0, { inAir = false }),
    unitOf("Not activated", "MiG-29A", 0, 0, 0, { active = false }),
    unitOf("Dead", "MiG-29A", 0, 0, 0, { exists = false }),
    unitOf("Human", "MiG-29A", 0, 0, 0, { player = "Paluche" }),
    unitOf("Listed", "MiG-29A", 0, 0, 0),
  })
  self:group(coalition.side.BLUE, Group.Category.AIRPLANE, "Blue CAP", { unitOf("Friendly", "F-16C_50", 0, 0, 0) })
  local aircraft = aircraftOf(veafCampaign.sitacUnitRecords())
  luaunit.assertEquals(#aircraft, 1)
  luaunit.assertEquals(aircraft[1].name, "Listed")
end

function TestCampaignAircraft:test_a_support_aircraft_of_the_support_module_is_left_out()
  veafSupport = {
    setting = function(key)
      return key == "assets" and { "Magic" } or nil
    end,
  }
  self:group(coalition.side.RED, Group.Category.AIRPLANE, "Magic", { unitOf("Magic-1", "A-50", 0, 9000, 150) })
  self:redCap()
  local aircraft = aircraftOf(veafCampaign.sitacUnits())
  luaunit.assertEquals(#aircraft, 1)
  luaunit.assertEquals(aircraft[1].group, "Red CAP")
end

function TestCampaignAircraft:test_with_red_players_the_blue_aircraft_are_the_enemy()
  veafCampaign.data.player_side = "red"
  self:redCap()
  self:group(coalition.side.BLUE, Group.Category.AIRPLANE, "Blue CAP", { unitOf("Blue CAP-1", "F-16C_50", 0, 0, 0) })
  local aircraft = aircraftOf(veafCampaign.sitacUnits())
  luaunit.assertEquals(#aircraft, 1)
  luaunit.assertEquals(aircraft[1].side, "blue")
  luaunit.assertEquals(aircraft[1].group, "Blue CAP")
end

function TestCampaignAircraft:test_a_unit_that_cannot_be_read_is_left_out()
  local broken = unitOf("Broken", "MiG-29A", 0, 0, 0)
  broken.inAir = function()
    error("Unit doesn't exist")
  end
  self:group(coalition.side.RED, Group.Category.AIRPLANE, "Red flight", { broken })
  luaunit.assertEquals(aircraftOf(veafCampaign.sitacUnits()), {})
end

function TestCampaignAircraft:test_the_list_has_no_holes()
  self:redCap()
  self:group(coalition.side.RED, Group.Category.AIRPLANE, "Red flight", {
    unitOf("On the ground", "MiG-29A", 0, 0, 0, { inAir = false }),
    unitOf("Second", "Su-25T", 0, 0, 0),
  })
  local units = veafCampaign.sitacUnits()
  local count = 0
  for _ in pairs(units) do
    count = count + 1
  end
  luaunit.assertEquals(count, #units)
end

function TestCampaignAircraft:test_the_state_file_carries_the_aircraft()
  self:redCap()
  local aircraft = aircraftOf(veafCampaign.stateTable().sitac.units)
  luaunit.assertEquals(#aircraft, 1)
  luaunit.assertEquals(aircraft[1].altitude, 6000)
end

function TestCampaignAircraft:test_the_families_of_aircraft()
  luaunit.assertEquals(veafCampaign.aircraftRole("A-50"), "awacs")
  luaunit.assertEquals(veafCampaign.aircraftRole("IL-78M"), "tanker")
  luaunit.assertEquals(veafCampaign.aircraftRole("MQ-9 Reaper"), "uav")
  luaunit.assertEquals(veafCampaign.aircraftRole("Mi-8MT"), "helicopter")
  luaunit.assertEquals(veafCampaign.aircraftRole("Tu-22M3"), "bomber")
  luaunit.assertEquals(veafCampaign.aircraftRole("Su-25T"), "attack")
  luaunit.assertEquals(veafCampaign.aircraftRole("Su-27"), "fighter")
  luaunit.assertEquals(veafCampaign.aircraftRole("An-26B"), "transport")
  luaunit.assertEquals(veafCampaign.aircraftRole("no such type"), "other")
  luaunit.assertEquals(veafCampaign.aircraftRole(nil), "other")
end

-- ---------------------------------------------------------------------------
-- Ticket 02: `detected` by the players' side radars
-- ---------------------------------------------------------------------------

function TestCampaignAircraft:awacs(seen, options)
  local unit = unitOf("Overlord-1", "E-3A", 0, 9000, 150, options or { attributes = { AWACS = true } })
  self:group(coalition.side.BLUE, Group.Category.AIRPLANE, "Overlord", { unit }, seen)
  return unit
end

function TestCampaignAircraft:ewr(seen, options)
  local unit = unitOf("EWR-1", "1L13 EWR", 0, 0, 0, options or { inAir = false, attributes = { EWR = true } })
  self:group(coalition.side.BLUE, Group.Category.GROUND, "EWR", { unit }, seen)
  return unit
end

function TestCampaignAircraft:test_seen_by_an_awacs_is_detected()
  local cap = self:redCap()
  self:awacs({ cap })
  luaunit.assertTrue(aircraftOf(veafCampaign.sitacUnits())[1].detected)
  luaunit.assertEquals(self.asked, { { group = "Overlord", filters = { RADAR, DLINK } } })
end

function TestCampaignAircraft:test_seen_by_an_ewr_is_detected()
  local cap = self:redCap()
  self:ewr({ cap })
  luaunit.assertTrue(aircraftOf(veafCampaign.sitacUnits())[1].detected)
end

function TestCampaignAircraft:test_seen_by_no_radar_is_not_detected()
  self:redCap()
  self:awacs({})
  self:ewr({})
  luaunit.assertFalse(aircraftOf(veafCampaign.sitacUnits())[1].detected)
end

function TestCampaignAircraft:test_a_dead_radar_detects_nothing()
  local cap = self:redCap()
  self:awacs({ cap }, { exists = false, attributes = { AWACS = true } })
  self:ewr({ cap }, { exists = false, inAir = false, attributes = { EWR = true } })
  luaunit.assertFalse(aircraftOf(veafCampaign.sitacUnits())[1].detected)
  luaunit.assertEquals(self.asked, {})
end

function TestCampaignAircraft:test_an_awacs_on_the_ground_or_not_activated_detects_nothing()
  local cap = self:redCap()
  self:awacs({ cap }, { inAir = false, attributes = { AWACS = true } })
  self:group(
    coalition.side.BLUE,
    Group.Category.AIRPLANE,
    "Late",
    { unitOf("Late-1", "E-3A", 0, 9000, 150, { active = false, attributes = { AWACS = true } }) },
    { cap }
  )
  luaunit.assertFalse(aircraftOf(veafCampaign.sitacUnits())[1].detected)
end

function TestCampaignAircraft:test_a_group_with_no_radar_is_not_asked()
  local cap = self:redCap()
  self:group(
    coalition.side.BLUE,
    Group.Category.AIRPLANE,
    "Blue CAS",
    { unitOf("Blue CAS-1", "A-10A", 0, 0, 0, { radar = false }) },
    { cap }
  )
  self:group(
    coalition.side.BLUE,
    Group.Category.GROUND,
    "Trucks",
    { unitOf("Truck", "Ural-375", 0, 0, 0, { inAir = false, radar = false }) },
    { cap }
  )
  luaunit.assertFalse(aircraftOf(veafCampaign.sitacUnits())[1].detected)
  luaunit.assertEquals(self.asked, {})
end

-- every radar of the players' side counts (David, 2026-12-12, option a), not only AWACS and EWR

function TestCampaignAircraft:test_a_sam_radar_alone_sees_the_cap()
  local cap = self:redCap()
  self:group(coalition.side.BLUE, Group.Category.GROUND, "Hawk", {
    unitOf("Hawk sr", "Hawk sr", 0, 0, 0, { inAir = false, radar = true }),
    unitOf("Hawk ln", "Hawk ln", 0, 0, 0, { inAir = false, radar = false }),
  }, { cap })
  luaunit.assertTrue(aircraftOf(veafCampaign.sitacUnits())[1].detected)
  luaunit.assertEquals(self.asked, { { group = "Hawk", filters = { RADAR, DLINK } } }) -- the group once
end

function TestCampaignAircraft:test_a_warship_sees_the_cap()
  local cap = self:redCap()
  self:group(coalition.side.BLUE, Group.Category.SHIP, "Ticonderoga", {
    unitOf("CG-1", "TICONDEROG", 0, 0, 0, { inAir = false, radar = true }),
  }, { cap })
  luaunit.assertTrue(aircraftOf(veafCampaign.sitacUnits())[1].detected)
end

function TestCampaignAircraft:test_an_ai_fighter_in_the_air_sees_the_cap()
  local cap = self:redCap()
  self:group(coalition.side.BLUE, Group.Category.AIRPLANE, "Blue CAP", {
    unitOf("Blue CAP-1", "F-15C", 0, 8000, 250, { radar = true }),
  }, { cap })
  luaunit.assertTrue(aircraftOf(veafCampaign.sitacUnits())[1].detected)
end

function TestCampaignAircraft:test_a_helicopter_with_a_radar_sees_the_cap()
  local cap = self:redCap()
  self:group(coalition.side.BLUE, Group.Category.HELICOPTER, "Longbow", {
    unitOf("Longbow-1", "AH-64D_BLK_II", 0, 300, 60, { radar = true }),
  }, { cap })
  luaunit.assertTrue(aircraftOf(veafCampaign.sitacUnits())[1].detected)
end

function TestCampaignAircraft:test_a_human_fighter_or_one_on_the_ground_does_not_count()
  local cap = self:redCap()
  self:group(coalition.side.BLUE, Group.Category.AIRPLANE, "Viper", {
    unitOf("Viper-1", "F-15C", 0, 8000, 250, { radar = true, player = "Zip" }),
  }, { cap })
  self:group(coalition.side.BLUE, Group.Category.AIRPLANE, "Parked", {
    unitOf("Parked-1", "F-15C", 0, 0, 0, { radar = true, inAir = false }),
  }, { cap })
  luaunit.assertFalse(aircraftOf(veafCampaign.sitacUnits())[1].detected)
  luaunit.assertEquals(self.asked, {})
end

function TestCampaignAircraft:test_without_sensor_data_the_attributes_decide()
  local cap = self:redCap()
  -- no `hasSensors` on the unit: its `SAM SR` attribute tells
  self:group(coalition.side.BLUE, Group.Category.GROUND, "SA-6", {
    unitOf("Kub", "Kub 1S91 str", 0, 0, 0, { inAir = false, attributes = { ["SAM SR"] = true } }),
  }, { cap })
  luaunit.assertTrue(aircraftOf(veafCampaign.sitacUnits())[1].detected)
end

function TestCampaignAircraft:test_the_pass_counts_the_groups_it_asked()
  self:redCap()
  self:awacs({})
  self:ewr({})
  veafCampaign.sitacUnits()
  luaunit.assertEquals(veafCampaign.radarDetection.groups, 2)
end

function TestCampaignAircraft:test_an_enemy_radar_does_not_count()
  local cap = self:redCap()
  self:group(
    coalition.side.RED,
    Group.Category.AIRPLANE,
    "Red AWACS",
    { unitOf("Red AWACS-1", "A-50", 0, 9000, 150, { attributes = { AWACS = true } }) },
    { cap }
  )
  for _, unit in ipairs(aircraftOf(veafCampaign.sitacUnits())) do
    luaunit.assertFalse(unit.detected)
  end
end

function TestCampaignAircraft:test_a_detected_object_that_cannot_be_read_is_skipped()
  local cap = self:redCap()
  local static = {
    getName = function()
      error("Static doesn't exist")
    end,
  }
  self:awacs({ static, cap })
  luaunit.assertTrue(aircraftOf(veafCampaign.sitacUnits())[1].detected)
end

function TestCampaignAircraft:test_a_pass_stands_for_ten_seconds_and_nothing_sticks()
  local cap = self:redCap()
  local seen = { cap }
  self:awacs(seen)
  luaunit.assertTrue(aircraftOf(veafCampaign.sitacUnits())[1].detected)
  table.remove(seen) -- the CAP leaves the AWACS's radar
  dcs_mocks.currentTime = 9
  luaunit.assertTrue(aircraftOf(veafCampaign.sitacUnits())[1].detected) -- the same pass
  luaunit.assertEquals(#self.asked, 1)
  dcs_mocks.currentTime = 10
  luaunit.assertFalse(aircraftOf(veafCampaign.sitacUnits())[1].detected) -- a new pass
  luaunit.assertEquals(#self.asked, 2)
end

function TestCampaignAircraft:test_no_enemy_unit_no_radar_asked()
  self:awacs({})
  for _, zone in ipairs(veafCampaign.zoneList) do
    if zone.entry.owner == "red" then
      zone.entry.garrison[1].units[1].alive = false
    end
  end
  veafCampaign.sitacUnits()
  luaunit.assertEquals(self.asked, {})
end

-- ---------------------------------------------------------------------------
-- The live feed (FEAT-CAMPAIGN-SITAC-CONTROLLER-ROLE 01)
-- ---------------------------------------------------------------------------

function TestCampaignAircraft:sentOf(command)
  local list = {}
  for _, message in ipairs(self.sent) do
    if message.command == command then
      table.insert(list, message)
    end
  end
  return list
end

function TestCampaignAircraft:startFeed()
  self.sent = {}
  local sent = self.sent
  dcsbot = {
    sendBotTable = function(message)
      table.insert(sent, message)
    end,
  }
  veafCampaign.realtimeLease(60)
end

function TestCampaignAircraft:test_the_live_feed_sends_the_aircraft_with_the_players_every_second()
  local cap = self:redCap()
  self:awacs({ cap })
  self:startFeed()
  dcs_mocks.runScheduled(2)
  local messages = self:sentOf("campaignLivePlayers")
  luaunit.assertEquals(#messages, 3)
  local aircraft = messages[1].aircraft
  luaunit.assertEquals(#aircraft, 1)
  luaunit.assertEquals(aircraft[1].name, "Red CAP-1")
  luaunit.assertEquals(aircraft[1].side, "red")
  luaunit.assertEquals(aircraft[1].kind, "aircraft")
  luaunit.assertTrue(aircraft[1].detected)
  luaunit.assertEquals(aircraft[1].altitude, 6000)
  luaunit.assertAlmostEquals(aircraft[1].heading, 90, 0.01)
  luaunit.assertAlmostEquals(aircraft[1].speed, 250, 1e-9)
  -- one radar pass for the three sends
  luaunit.assertEquals(#self.asked, 1)
end

function TestCampaignAircraft:test_the_live_feed_says_undetected_too()
  self:redCap()
  self:startFeed()
  dcs_mocks.runScheduled(0)
  local aircraft = self:sentOf("campaignLivePlayers")[1].aircraft
  luaunit.assertEquals(#aircraft, 1)
  luaunit.assertFalse(aircraft[1].detected)
end

function TestCampaignAircraft:test_the_ground_pass_carries_no_aircraft()
  self:redCap()
  self:startFeed()
  dcs_mocks.runScheduled(2)
  for _, batch in ipairs(self:sentOf("campaignLiveUnits")) do
    luaunit.assertEquals(batch.total, 2) -- the two garrison units
    for _, unit in ipairs(batch.units) do
      luaunit.assertNotEquals(unit.kind, "aircraft")
    end
  end
end

-- ---------------------------------------------------------------------------
-- FEAT-CAMPAIGN-SITAC-ENEMY-VISIBILITY 04: enemy ground units a players' side radar sees are detected
-- ---------------------------------------------------------------------------

--- The block's units of a kind.
local function unitsOfKind(units, kind)
  local list = {}
  for _, unit in ipairs(units) do
    if unit.kind == kind then
      table.insert(list, unit)
    end
  end
  return list
end

function TestCampaignAircraft:test_a_garrison_unit_seen_by_a_radar_is_detected()
  self:ewr({ unitOf("Anadan garrison #1", "T-72B", 150000, 0, 0, { inAir = false }) })
  local garrison = unitsOfKind(veafCampaign.sitacUnits(), "garrison")
  luaunit.assertEquals(#garrison, 2)
  for _, unit in ipairs(garrison) do
    luaunit.assertTrue(unit.detected, unit.name)
  end
end

function TestCampaignAircraft:test_a_garrison_unit_no_radar_sees_is_not_detected()
  self:ewr({})
  for _, unit in ipairs(unitsOfKind(veafCampaign.sitacUnits(), "garrison")) do
    luaunit.assertEquals(unit.detected, unit.side == "blue", unit.name)
  end
end

function TestCampaignAircraft:test_a_convoy_vehicle_seen_by_a_radar_is_detected()
  local truck = unitOf("Red convoy-1", "Ural-375", 120000, 0, 10, { inAir = false })
  local tank = unitOf("Red convoy-2", "T-72B", 121000, 0, 10, { inAir = false })
  self.saved.convoyUnits = veafCampaign.convoyUnits
  veafCampaign.convoyUnits = function()
    return { truck, tank }
  end
  veafCampaign.convoys = { { side = "red", name = "Red convoy", to = "Minakh" } }
  self:awacs({ truck })
  local ok, units = pcall(veafCampaign.sitacUnits)
  veafCampaign.convoyUnits = self.saved.convoyUnits
  luaunit.assertTrue(ok, units)
  local convoy = unitsOfKind(units, "convoy")
  luaunit.assertEquals(#convoy, 2)
  luaunit.assertTrue(convoy[1].detected)
  luaunit.assertFalse(convoy[2].detected)
end

function TestCampaignAircraft:test_the_ground_units_and_the_aircraft_share_one_radar_pass()
  self:redCap()
  self:ewr({})
  veafCampaign.sitacUnits()
  luaunit.assertEquals(#self.asked, 1)
end

os.exit(luaunit.LuaUnit.run())
