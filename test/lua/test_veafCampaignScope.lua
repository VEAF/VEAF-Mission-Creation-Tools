--- Tests for veafCampaign.lua's data for the controller's scope (FEAT-CAMPAIGN-SITAC-CONTROLLER part B): the ground units
--- carry their heading and ground speed (06), the air defence units their engagement range (12), the players' side
--- aircraft of the live feed their fuel and weapons (13); every heading is a true one.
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
dofile(src .. "/veafCampaign.lua")

-- ---------------------------------------------------------------------------
-- Helpers
-- ---------------------------------------------------------------------------

--- A red zone whose garrison holds a T-72B (placed facing east: pi/2 rad), a Kub launcher, a Kub radar and a Shilka.
local function persistentData()
  local function zone(name, owner, x, units)
    return {
      name = name,
      x = x,
      z = 0,
      radius = 2000,
      owner = owner,
      size = { size = 1, defense = 1, armor = 1, long_range_sam = false },
      garrison = { { name = name .. " garrison", units = units } },
    }
  end
  return {
    format_version = 1,
    campaign = "Bouclier de l'Oronte",
    mission = 1,
    persistent = true,
    player_side = "blue",
    dynamic = {},
    zones = {
      zone("Minakh", "blue", 0, { { type = "T-72B", x = 0, z = 0, heading = 0, alive = true } }),
      zone("Anadan", "red", 150000, {
        { type = "T-72B", x = 150000, z = 0, heading = math.pi / 2, alive = true },
        { type = "Kub 2P25 ln", x = 150010, z = 0, heading = 0, alive = true },
        { type = "Kub 1S91 str", x = 150020, z = 0, heading = 0, alive = true },
        { type = "ZSU-23-4 Shilka", x = 150030, z = 0, heading = 0, alive = true },
      }),
    },
    connections = { { "Minakh", "Anadan" } },
    sides = {},
  }
end

--- A DCS unit at `x` north, `z` east, pointing along `forward` (`{ x, z }` on the map), moving at `velocity`; `ammo` what
--- `getAmmo` gives, `fuel` what `getFuel` gives, `player` its pilot.
local function unitOf(options)
  local unit = {}
  local x, z = options.x or 0, options.z or 0
  function unit.getName()
    return options.name or "unit"
  end
  function unit.getTypeName()
    return options.type or "T-72B"
  end
  function unit.getPlayerName()
    return options.player
  end
  function unit.isExist()
    return true
  end
  function unit.isActive()
    return true
  end
  function unit.getPoint()
    return { x = x, y = options.y or 0, z = z }
  end
  function unit.getPosition()
    local forward = options.forward or { x = 1, z = 0 }
    return { p = { x = x, y = options.y or 0, z = z }, x = { x = forward.x, y = 0, z = forward.z } }
  end
  function unit.getVelocity()
    return options.velocity or { x = 0, y = 0, z = 0 }
  end
  function unit.getAmmo()
    return options.ammo
  end
  function unit.getFuel()
    return options.fuel
  end
  function unit.getCallsign()
    return options.callsign
  end
  unit.id_ = options.objectId
  return unit
end

local function missile(name, count, range)
  return { count = count, desc = { category = Weapon.Category.MISSILE, displayName = name, rangeMaxAltMax = range } }
end

local function shells(count)
  return { count = count, desc = { category = Weapon.Category.SHELL, displayName = "23mm HE" } }
end

TestCampaignScope = {}

function TestCampaignScope:setUp()
  dcs_mocks.reset()
  self.saved = {
    fileSystem = veafCampaign.fileSystem,
    callbacks = veafEventHandler.callbacks,
    surface = land.getSurfaceType,
    LOtoLL = coord.LOtoLL,
    mission = env.mission,
    economy = veafCampaignEconomy,
    logistics = veafCampaignLogistics,
    getPlayers = coalition.getPlayers,
    getGroups = coalition.getGroups,
    getByName = Unit.getByName,
  }
  veafEventHandler.callbacks = {}
  land.getSurfaceType = function()
    return land.SurfaceType.LAND
  end
  -- a flat map where the map's north is the true north: 1e-5 degree a metre on both axes
  coord.LOtoLL = function(point)
    return 36 + point.x / 100000, 37 + point.z / 100000, 0
  end
  env.mission = { theatre = "Syria" }
  veafCampaignEconomy, veafCampaignLogistics = nil, nil
  coalition.getPlayers = function()
    return {}
  end
  coalition.getGroups = function()
    return {}
  end
  self.world = {}
  local world = self.world
  Unit.getByName = function(name)
    return world[name]
  end
  veafCampaign.fileSystem = function()
    return nil, nil, "no file system in these tests"
  end
  veafCampaign.listeners = {}
  veafCampaign.saveParts = {}
  veafCampaign.missileReach = {}
  veafCampaign.data = persistentData()
  veafCampaign.initialize()
  -- every zone awake: a garrison unit is read where it stands in the world when it is there
  for _, zone in ipairs(veafCampaign.zoneList) do
    zone.awake = true
  end
  dcs_mocks.scheduledTasks = {}
end

function TestCampaignScope:tearDown()
  veafCampaign.fileSystem = self.saved.fileSystem
  veafEventHandler.callbacks = self.saved.callbacks
  land.getSurfaceType = self.saved.surface
  coord.LOtoLL = self.saved.LOtoLL
  env.mission = self.saved.mission
  veafCampaignEconomy, veafCampaignLogistics = self.saved.economy, self.saved.logistics
  coalition.getPlayers, coalition.getGroups = self.saved.getPlayers, self.saved.getGroups
  Unit.getByName = self.saved.getByName
  veafCampaign.data = nil
  veafCampaign.listeners = {}
  veafCampaign.saveParts = {}
  veafCampaign.convoys = {}
  veafCampaign.missileReach = {}
  veafCampaign.realtimeLoop, veafCampaign.realtimeLeaseUntil = nil, nil
  veafCampaign.playerSpawns = {}
  dcs_mocks.currentTime = 0
  dcsbot = nil
end

--- The name of a zone's garrison unit of type `typeName` (a SAM's pieces go to a group of their own, `separateSam`).
local function nameOf(zoneName, typeName)
  for _, group in ipairs(veafCampaign.zones[zoneName].entry.garrison) do
    for index, unit in ipairs(group.units) do
      if unit.type == typeName then
        return veafCampaign.unitName(group, index)
      end
    end
  end
  error("no " .. typeName .. " in " .. zoneName)
end

--- The sitac entry of a zone's garrison unit of type `typeName`.
local function sitacEntry(zoneName, typeName)
  local name = nameOf(zoneName, typeName)
  for _, record in ipairs(veafCampaign.sitacUnitRecords()) do
    if record.name == name then
      return veafCampaign.sitacUnitOf(record)
    end
  end
  return nil
end

-- ---------------------------------------------------------------------------
-- Ticket 06: the ground units carry heading and speed
-- ---------------------------------------------------------------------------

function TestCampaignScope:test_a_moving_ground_unit_carries_its_heading_and_ground_speed()
  -- driving north-east at 10 m/s, climbing a slope at 3 m/s: the climb is not ground speed
  self.world[nameOf("Anadan", "T-72B")] = unitOf({ x = 150000, forward = { x = 1, z = 1 }, velocity = { x = 6, y = 3, z = 8 } })
  local unit = sitacEntry("Anadan", "T-72B")
  luaunit.assertAlmostEquals(unit.speed, 10, 1e-9)
  -- the true bearing of (1, 1) on this map: a degree of longitude is shorter than one of latitude, by the cosine of the
  -- latitude (37.5 degrees), so the bearing is atan(cos 37.5) = 38.4 degrees, not 45
  luaunit.assertAlmostEquals(unit.heading, math.deg(math.atan(math.cos(math.rad(37.5)))), 0.1)
end

function TestCampaignScope:test_a_still_ground_unit_sends_speed_zero()
  self.world[nameOf("Anadan", "T-72B")] = unitOf({ x = 150000, forward = { x = 0, z = -1 } })
  local unit = sitacEntry("Anadan", "T-72B")
  luaunit.assertEquals(unit.speed, 0)
  luaunit.assertAlmostEquals(unit.heading, 270, 0.01)
end

function TestCampaignScope:test_a_unit_at_its_record_stands_still_facing_as_placed()
  -- no unit in the world: the record, placed at pi/2 radians from the map's north, east
  local unit = sitacEntry("Anadan", "T-72B")
  luaunit.assertEquals(unit.speed, 0)
  luaunit.assertAlmostEquals(unit.heading, 90, 0.01)
end

function TestCampaignScope:test_the_heading_is_true_where_the_map_north_is_not()
  -- a map whose grid north turns: every metre north moves the longitude east, as a projection's convergence does
  coord.LOtoLL = function(point)
    return 36 + point.x / 100000, 37 + point.z / 100000 + point.x / 1000000, 0
  end
  self.world[nameOf("Anadan", "T-72B")] = unitOf({ x = 150000, forward = { x = 1, z = 0 }, velocity = { x = 5, y = 0, z = 0 } })
  local unit = sitacEntry("Anadan", "T-72B")
  -- due north on the map is east of the true north here
  luaunit.assertTrue(unit.heading > 1 and unit.heading < 10, "got " .. tostring(unit.heading))
end

function TestCampaignScope:test_the_live_ground_entry_carries_heading_and_speed()
  self.world[nameOf("Anadan", "T-72B")] = unitOf({ x = 150000, forward = { x = 0, z = 1 }, velocity = { x = 0, y = 0, z = 4 } })
  local sent = {}
  dcsbot = {
    sendBotTable = function(tbl)
      table.insert(sent, tbl)
    end,
  }
  veafCampaign.realtimeLease(60)
  dcsbot = nil
  local found
  for _, message in ipairs(sent) do
    for _, unit in ipairs(message.command == "campaignLiveUnits" and message.units or {}) do
      if unit.name == nameOf("Anadan", "T-72B") then
        found = unit
      end
    end
  end
  luaunit.assertNotNil(found)
  luaunit.assertAlmostEquals(found.heading, 90, 0.01)
  luaunit.assertAlmostEquals(found.speed, 4, 1e-9)
end

-- ---------------------------------------------------------------------------
-- Ticket 12: the air defence units carry their engagement range
-- ---------------------------------------------------------------------------

function TestCampaignScope:test_a_launcher_carries_its_longest_missile_range()
  self.world[nameOf("Anadan", "Kub 2P25 ln")] = unitOf({
    type = "Kub 2P25 ln",
    x = 150010,
    ammo = { missile("3M9M3", 2, 24000), missile("3M9M", 1, 22000) },
  })
  luaunit.assertEquals(sitacEntry("Anadan", "Kub 2P25 ln").threat, 24000)
end

function TestCampaignScope:test_a_gun_carries_the_gun_range()
  self.world[nameOf("Anadan", "ZSU-23-4 Shilka")] = unitOf({ type = "ZSU-23-4 Shilka", x = 150030, ammo = { shells(2000) } })
  luaunit.assertEquals(sitacEntry("Anadan", "ZSU-23-4 Shilka").threat, veafCampaign.GUN_THREAT)
end

function TestCampaignScope:test_a_unit_that_is_no_air_defence_carries_none()
  self.world[nameOf("Anadan", "T-72B")] = unitOf({ x = 150000, ammo = { shells(40) } })
  luaunit.assertNil(sitacEntry("Anadan", "T-72B").threat)
end

function TestCampaignScope:test_a_radar_carries_none()
  self.world[nameOf("Anadan", "Kub 1S91 str")] = unitOf({ type = "Kub 1S91 str", x = 150020 })
  luaunit.assertNil(sitacEntry("Anadan", "Kub 1S91 str").threat)
end

function TestCampaignScope:test_a_launcher_at_its_record_keeps_its_types_measured_range()
  -- measured once awake, then the zone sleeps: the unit is read at its record, with no world unit to ask
  self.world[nameOf("Anadan", "Kub 2P25 ln")] = unitOf({ type = "Kub 2P25 ln", x = 150010, ammo = { missile("3M9M3", 2, 24000) } })
  luaunit.assertEquals(sitacEntry("Anadan", "Kub 2P25 ln").threat, 24000)
  self.world[nameOf("Anadan", "Kub 2P25 ln")] = nil
  veafCampaign.zones["Anadan"].awake = false
  luaunit.assertEquals(sitacEntry("Anadan", "Kub 2P25 ln").threat, 24000)
end

function TestCampaignScope:test_a_launcher_whose_type_was_never_read_awake_carries_none()
  luaunit.assertNil(sitacEntry("Anadan", "Kub 2P25 ln").threat)
end

function TestCampaignScope:test_the_state_file_carries_the_new_fields()
  self.world[nameOf("Anadan", "Kub 2P25 ln")] = unitOf({ type = "Kub 2P25 ln", x = 150010, ammo = { missile("3M9M3", 2, 24000) } })
  local found
  for _, unit in ipairs(veafCampaign.stateTable().sitac.units) do
    if unit.type == "Kub 2P25 ln" then
      found = unit
    end
  end
  luaunit.assertEquals(found.threat, 24000)
  luaunit.assertEquals(found.speed, 0)
  luaunit.assertNotNil(found.heading)
end

-- ---------------------------------------------------------------------------
-- Ticket 13: the players' side aircraft carry fuel and weapons
-- ---------------------------------------------------------------------------

function TestCampaignScope:playersOn(blue, red)
  coalition.getPlayers = function(side)
    if side == coalition.side.BLUE then
      return blue
    end
    return side == coalition.side.RED and red or {}
  end
end

function TestCampaignScope:test_a_players_side_aircraft_carries_fuel_and_weapons()
  self:playersOn({
    unitOf({
      name = "Viper-1",
      type = "F-16C_50",
      player = "Zip",
      y = 6000,
      fuel = 0.73456,
      ammo = {
        shells(510),
        missile("AIM-120C", 2, 50000),
        missile("AIM-9X", 2, 10000),
        missile("AIM-120C", 2, 50000),
        { count = 2, desc = { category = Weapon.Category.BOMB, displayName = "GBU-12" } },
      },
    }),
  }, {})
  local player = veafCampaign.livePlayers()[1]
  luaunit.assertEquals(player.fuel, 0.735)
  luaunit.assertEquals(player.weapons, {
    { name = "AIM-120C", count = 4, kind = "missile" },
    { name = "AIM-9X", count = 2, kind = "missile" },
    { name = "GBU-12", count = 2, kind = "bomb" },
  })
end

function TestCampaignScope:test_an_aircraft_with_nothing_left_carries_an_empty_list()
  -- DCS's getAmmo gives nil for a unit that carries nothing
  self:playersOn({ unitOf({ name = "Hog-1", type = "A-10C_2", player = "Zip", fuel = 0.1 }) }, {})
  luaunit.assertEquals(veafCampaign.livePlayers()[1].weapons, {})
end

function TestCampaignScope:test_an_enemy_player_never_carries_them()
  self:playersOn({}, { unitOf({ name = "Flanker-1", type = "Su-27", player = "Red", fuel = 0.5, ammo = { missile("R-27ER", 2, 60000) } }) })
  local player = veafCampaign.livePlayers()[1]
  luaunit.assertEquals(player.coalition, "red")
  luaunit.assertNil(player.fuel)
  luaunit.assertNil(player.weapons)
end

function TestCampaignScope:test_a_players_heading_is_true_and_speed_is_ground_speed()
  self:playersOn({
    unitOf({
      name = "Viper-1",
      type = "F-16C_50",
      player = "Zip",
      y = 6000,
      forward = { x = -1, z = 0 },
      velocity = { x = -200, y = -50, z = 0 },
    }),
  }, {})
  local player = veafCampaign.livePlayers()[1]
  luaunit.assertAlmostEquals(player.heading, 180, 1e-6)
  luaunit.assertAlmostEquals(player.speed, 200, 1e-9)
end

-- ---------------------------------------------------------------------------
-- FEAT-CAMPAIGN-SITAC-CONTROLLER 16: the slot callsign and the spawn time
-- ---------------------------------------------------------------------------

--- The birth of `unit`, as veafEventHandler hands it over.
local function birthOf(unit)
  return { id = world.event.S_EVENT_BIRTH, initiator = unit }
end

function TestCampaignScope:test_a_player_carries_his_slot_callsign_in_both_tables()
  self:playersOn({ unitOf({ name = "Hog-1", type = "A-10C_2", player = "Zip", callsign = "Enfield11" }) }, {})
  luaunit.assertEquals(veafCampaign.livePlayers()[1].callsign, "Enfield11")
  luaunit.assertEquals(veafCampaign.sitacPlayers()[1].callsign, "Enfield11")
end

function TestCampaignScope:test_a_slot_with_no_callsign_carries_none()
  self:playersOn({ unitOf({ name = "Hog-1", type = "A-10C_2", player = "Zip", callsign = "" }) }, {})
  luaunit.assertNil(veafCampaign.livePlayers()[1].callsign)
  luaunit.assertNil(veafCampaign.sitacPlayers()[1].callsign)
end

function TestCampaignScope:test_the_spawn_time_is_the_birth_events()
  local hog = unitOf({ name = "Hog-1", type = "A-10C_2", player = "Zip", objectId = 16777472 })
  dcs_mocks.currentTime = 120.6
  veafCampaign.onPlayerSpawn(birthOf(hog))
  dcs_mocks.currentTime = 300
  self:playersOn({ hog }, {})
  luaunit.assertEquals(veafCampaign.livePlayers()[1].spawnedAt, 120)
  luaunit.assertEquals(veafCampaign.sitacPlayers()[1].spawnedAt, 120)
end

function TestCampaignScope:test_the_birth_and_the_player_enter_of_one_spawn_give_one_time()
  local hog = unitOf({ name = "Hog-1", type = "A-10C_2", player = "Zip", objectId = 16777472 })
  dcs_mocks.currentTime = 120
  veafCampaign.onPlayerSpawn(birthOf(hog))
  dcs_mocks.currentTime = 121.5
  veafCampaign.onPlayerSpawn({ id = world.event.S_EVENT_PLAYER_ENTER_UNIT, initiator = hog })
  self:playersOn({ hog }, {})
  luaunit.assertEquals(veafCampaign.livePlayers()[1].spawnedAt, 120)
end

function TestCampaignScope:test_a_respawn_in_the_same_slot_gives_a_new_time_with_the_same_unit_id()
  local hog = unitOf({ name = "Hog-1", type = "A-10C_2", player = "Zip", objectId = 16777472 })
  dcs_mocks.currentTime = 120
  veafCampaign.onPlayerSpawn(birthOf(hog))
  dcs_mocks.currentTime = 900
  veafCampaign.onPlayerSpawn(birthOf(hog))
  self:playersOn({ hog }, {})
  luaunit.assertEquals(veafCampaign.livePlayers()[1].spawnedAt, 900)
end

function TestCampaignScope:test_a_player_seen_without_a_birth_is_born_when_first_seen()
  self:playersOn({ unitOf({ name = "Hog-1", type = "A-10C_2", player = "Zip" }) }, {})
  dcs_mocks.currentTime = 450.2
  luaunit.assertEquals(veafCampaign.sitacPlayers()[1].spawnedAt, 450)
  dcs_mocks.currentTime = 500
  luaunit.assertEquals(veafCampaign.livePlayers()[1].spawnedAt, 450)
end

function TestCampaignScope:test_another_player_in_the_slot_is_a_new_spawn()
  local hog = unitOf({ name = "Hog-1", type = "A-10C_2", player = "Zip" })
  dcs_mocks.currentTime = 120
  veafCampaign.onPlayerSpawn(birthOf(hog))
  self:playersOn({ unitOf({ name = "Hog-1", type = "A-10C_2", player = "Bob" }) }, {})
  dcs_mocks.currentTime = 125
  luaunit.assertEquals(veafCampaign.livePlayers()[1].spawnedAt, 125)
end

function TestCampaignScope:test_a_live_player_carries_his_object_id_for_srs()
  self:playersOn({ unitOf({ name = "Hog-1", type = "A-10C_2", player = "Zip", objectId = 16777472 }) }, {})
  luaunit.assertEquals(veafCampaign.livePlayers()[1].objectId, 16777472)
end

function TestCampaignScope:test_the_block_says_when_the_mission_run_started()
  local wallClock = veafCampaign.wallClock
  veafCampaign.wallClock = function()
    return 1765648800
  end
  veafCampaign.initialize()
  veafCampaign.wallClock = wallClock
  luaunit.assertEquals(veafCampaign.stateTable().sitac.started, 1765648800)
end

function TestCampaignScope:test_an_ai_birth_records_nothing()
  veafCampaign.onPlayerSpawn(birthOf(unitOf({ name = "Bandit-1", type = "Su-27" })))
  luaunit.assertNil(veafCampaign.playerSpawns["Bandit-1"])
end

function TestCampaignScope:test_the_spawn_callback_is_registered_on_both_events()
  local found
  for _, callback in pairs(veafEventHandler.callbacks) do
    if callback.name == "veafCampaign.onPlayerSpawn" then
      found = callback
    end
  end
  luaunit.assertNotNil(found)
  luaunit.assertEquals(found.events, { "S_EVENT_BIRTH", "S_EVENT_PLAYER_ENTER_UNIT" })
end

os.exit(luaunit.LuaUnit.run())
