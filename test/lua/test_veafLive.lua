--- Tests for veafLive.lua (FEAT-SITAC-LIVE-ANY-MISSION 02 and 05): the live feed of a mission with no campaign. While a
--- lease the bot opened runs, the mission sends the players' aircraft, the AI aircraft in flight and the ground units it
--- reads from DCS; with no lease it sends nothing; a website action runs a VEAF marker command for the side asked.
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
dofile(src .. "/veafEventHandler.lua")
dofile(src .. "/dcsUnits.lua")
dofile(src .. "/veafLive.lua")
dofile(src .. "/veafCombatZone.lua")

-- ---------------------------------------------------------------------------
-- Helpers
-- ---------------------------------------------------------------------------

--- A DCS unit double: what the feed reads of a unit.
local function unitOf(options)
  local unit = { id_ = options.objectId }
  local x, z = options.x or 0, options.z or 0
  function unit.getName()
    return options.name
  end
  function unit.getTypeName()
    return options.type or "T-72B"
  end
  function unit.getPlayerName()
    return options.player
  end
  function unit.isExist()
    return options.gone ~= true
  end
  function unit.isActive()
    return options.inactive ~= true
  end
  function unit.inAir()
    return options.inAir == true
  end
  function unit.getPoint()
    return { x = x, y = options.y or 0, z = z }
  end
  function unit.getPosition()
    return { p = { x = x, y = options.y or 0, z = z }, x = { x = 1, y = 0, z = 0 } }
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
  return unit
end

--- A DCS group double holding `units`.
local function groupOf(name, units)
  local group = {}
  function group.getName()
    return name
  end
  function group.getUnits()
    return units
  end
  function group.getUnit(_, index)
    return units[index]
  end
  function group.getController()
    return {
      getDetectedTargets = function()
        return {}
      end,
    }
  end
  return group
end

TestLive = {}

function TestLive:setUp()
  dcs_mocks.reset()
  self.saved = {
    getPlayers = coalition.getPlayers,
    getGroups = coalition.getGroups,
    LOtoLL = coord.LOtoLL,
    LLtoLO = coord.LLtoLO,
    dcsbot = dcsbot,
    provider = veafLive.provider,
    commands = veafCommands,
    security = veafSecurity,
    atmosphere = atmosphere,
    weather = veafWeather,
    airbases = veafAirbases,
    getByName = Airbase.getByName,
    combatZone = veafCombatZone,
    getStatic = StaticObject.getByName,
    getGroup = Group.getByName,
    radarScan = veafLive.radarScan,
  }
  veafCombatZone.zonesList = {}
  coord.LOtoLL = function(point)
    return 42 + point.x / 100000, 41 + point.z / 100000, 0
  end
  self.savedEvents = { callbacks = veafEventHandler.callbacks, mission = env.mission, remote = veafRemote }
  veafEventHandler.callbacks = {}
  veafLive.shotsListened = nil
  self.players = { [coalition.side.BLUE] = {}, [coalition.side.RED] = {} }
  self.groups = {}
  local players, groups = self.players, self.groups
  coalition.getPlayers = function(side)
    return players[side] or {}
  end
  coalition.getGroups = function(side, category)
    return (groups[side] or {})[category] or {}
  end
  self.sent = {}
  local sent = self.sent
  dcsbot = {
    sendBotTable = function(tbl)
      table.insert(sent, tbl)
    end,
  }
  veafLive.setProvider(nil)
  veafLive.reset()
  veafLive.radarDetection = {}
  veafLive.notes = {}
  dcs_mocks.scheduledTasks = {}
  self.marks, self.removed = {}, {}
  local marks, removed = self.marks, self.removed
  self.savedMap = { getAirbases = world.getAirbases, mark = trigger.action.markToCoalition, remove = trigger.action.removeMark }
  trigger.action.markToCoalition = function(id, text, pos, side, readOnly)
    table.insert(marks, { id = id, text = text, pos = pos, side = side, readOnly = readOnly })
  end
  trigger.action.removeMark = function(id)
    table.insert(removed, id)
  end
end

function TestLive:tearDown()
  veafEventHandler.callbacks = self.savedEvents.callbacks
  env.mission, veafRemote = self.savedEvents.mission, self.savedEvents.remote
  world.getAirbases = self.savedMap.getAirbases
  trigger.action.markToCoalition, trigger.action.removeMark = self.savedMap.mark, self.savedMap.remove
  coalition.getPlayers = self.saved.getPlayers
  coalition.getGroups = self.saved.getGroups
  coord.LOtoLL, coord.LLtoLO = self.saved.LOtoLL, self.saved.LLtoLO
  dcsbot = self.saved.dcsbot
  veafLive.setProvider(self.saved.provider)
  veafLive.radarScan = self.saved.radarScan
  veafCombatZone = self.saved.combatZone
  StaticObject.getByName, Group.getByName = self.saved.getStatic, self.saved.getGroup
  veafCommands, veafSecurity = self.saved.commands, self.saved.security
  atmosphere = self.saved.atmosphere
  veafWeather, veafAirbases, Airbase.getByName = self.saved.weather, self.saved.airbases, self.saved.getByName
  veafLive.reset()
end

--- A day whose sea level is at `qnh` hPa and `celsius` degrees, the air cooling by 6.5 degrees per 1,000 m, as DCS's
--- does up to 11,000 m. The points asked are returned.
local function dayOf(qnh, celsius)
  local kelvin, asked = 273.15 + celsius, {}
  atmosphere = {
    getTemperatureAndPressure = function(point)
      table.insert(asked, point)
      return kelvin - 0.0065 * point.y, qnh * 100 * (1 - 0.0065 * point.y / kelvin) ^ 5.25588
    end,
  }
  return asked
end

--- The pressure altitude where the static pressure is `pascals`.
local function altitudeAt(pascals)
  atmosphere = {
    getTemperatureAndPressure = function()
      return 250, pascals
    end,
  }
  return veafLive.pressureAltitude({ x = 1, y = 2, z = 3 })
end

--- Put `units` in a group of that side and category.
function TestLive:addGroup(side, category, name, units)
  self.groups[side] = self.groups[side] or {}
  self.groups[side][category] = self.groups[side][category] or {}
  table.insert(self.groups[side][category], groupOf(name, units))
end

--- The messages sent with that command, in order.
function TestLive:sentOf(command)
  local list = {}
  for _, message in ipairs(self.sent) do
    if message.command == command then
      table.insert(list, message)
    end
  end
  return list
end

--- The names of the units of every complete pass sent so far.
function TestLive:unitNames()
  local names = {}
  for _, batch in ipairs(self:sentOf("campaignLiveUnits")) do
    for _, unit in ipairs(batch.units) do
      table.insert(names, unit.name)
    end
  end
  table.sort(names)
  return names
end

-- ---------------------------------------------------------------------------
-- The lease
-- ---------------------------------------------------------------------------

function TestLive:test_without_a_lease_nothing_is_sent()
  self:addGroup(coalition.side.RED, Group.Category.GROUND, "Armor", { unitOf({ name = "Armor-1" }) })
  dcs_mocks.runScheduled(30)
  luaunit.assertEquals(self.sent, {})
end

function TestLive:test_a_lease_sends_the_players_every_second_and_stops_when_it_runs_out()
  veafLive.lease(5)
  dcs_mocks.runScheduled(20)
  local players = self:sentOf("campaignLivePlayers")
  luaunit.assertTrue(#players >= 5 and #players <= 6, tostring(#players))
  luaunit.assertNil(veafLive.loop)
  local count = #self.sent
  dcs_mocks.runScheduled(60)
  luaunit.assertEquals(#self.sent, count)
end

function TestLive:test_the_lease_defaults_to_a_minute_and_is_capped()
  dcs_mocks.advanceTime(100)
  luaunit.assertEquals(veafLive.lease(), 160)
  luaunit.assertEquals(veafLive.lease(100000), 100 + veafLive.MAX_LEASE_SECONDS)
end

function TestLive:test_without_the_bot_the_feed_runs_quietly()
  dcsbot = nil
  veafLive.lease(5)
  dcs_mocks.runScheduled(10)
  luaunit.assertNil(veafLive.loop)
end

-- ---------------------------------------------------------------------------
-- The players and the AI aircraft
-- ---------------------------------------------------------------------------

function TestLive:test_with_no_campaign_every_players_fuel_and_weapons_are_sent()
  table.insert(self.players[coalition.side.BLUE], unitOf({ name = "Viper-1", type = "F-16C_50", player = "Zip", fuel = 0.5, objectId = 7 }))
  table.insert(self.players[coalition.side.RED], unitOf({ name = "Flanker-1", type = "Su-27", player = "Bob", fuel = 0.25 }))
  veafLive.lease(5)
  local message = self:sentOf("campaignLivePlayers")[1]
  luaunit.assertEquals(#message.players, 2)
  local blue, red = message.players[1], message.players[2]
  luaunit.assertEquals({ blue.coalition, blue.playerName, blue.name, blue.fuel, blue.objectId }, { "blue", "Zip", "Viper-1", 0.5, 7 })
  luaunit.assertEquals({ red.coalition, red.playerName, red.fuel }, { "red", "Bob", 0.25 })
  luaunit.assertEquals(red.weapons, {})
  luaunit.assertNil(message.side) -- no side plays: the website asks for one
end

function TestLive:test_a_respawn_in_the_same_slot_is_a_new_spawn_with_no_campaign_to_see_its_birth()
  -- GIVEN Zip in Viper-1, no birth event seen (outside a campaign nothing listens for one)
  local slot = self.players[coalition.side.BLUE]
  table.insert(slot, unitOf({ name = "Viper-1", type = "F-16C_50", player = "Zip", objectId = 7 }))
  dcs_mocks.advanceTime(100)
  veafLive.lease(600)
  luaunit.assertEquals(self:sentOf("campaignLivePlayers")[1].players[1].spawnedAt, 100)

  -- WHEN he crashes and takes the same slot again: a new DCS object
  slot[1] = unitOf({ name = "Viper-1", type = "F-16C_50", player = "Zip", objectId = 8 })
  dcs_mocks.runScheduled(200)

  -- THEN the contact card's spawn is the new one
  local sent = self:sentOf("campaignLivePlayers")
  luaunit.assertTrue(sent[#sent].players[1].spawnedAt > 100)
end

function TestLive:test_on_a_standard_day_the_pressure_altitude_is_the_altitude()
  local asked = dayOf(1013.25, 15)
  for _, altitude in ipairs({ 0, 73, 3048, 10000, 10999 }) do
    luaunit.assertAlmostEquals(veafLive.pressureAltitude({ x = 10, y = altitude, z = 20 }), altitude, 10)
  end
  luaunit.assertEquals(asked[3], { x = 10, y = 3048, z = 20 }) -- the pressure where the aircraft is
end

function TestLive:test_the_pressure_altitude_is_the_one_of_the_standard_atmospheres_table()
  luaunit.assertAlmostEquals(altitudeAt(69682), 3048, 10) -- 10,000 ft
  luaunit.assertAlmostEquals(altitudeAt(26436), 10000, 10)
  luaunit.assertAlmostEquals(altitudeAt(22632), 11000, 10)
  luaunit.assertAlmostEquals(altitudeAt(18754), 12192, 10) -- 40,000 ft: the isothermal layer
  luaunit.assertAlmostEquals(altitudeAt(11597), 15240, 10) -- 50,000 ft
end

function TestLive:test_the_pressure_of_the_day_moves_the_pressure_altitude()
  -- a low: the altimeter on 1013 reads higher than the aircraft is, by about 280 ft for 10 hPa; a high, lower
  dayOf(1003, 15)
  luaunit.assertAlmostEquals(veafLive.pressureAltitude({ x = 0, y = 3000, z = 0 }), 3080, 10)
  dayOf(1023, 15)
  luaunit.assertAlmostEquals(veafLive.pressureAltitude({ x = 0, y = 3000, z = 0 }), 2925, 10)
end

function TestLive:test_the_temperature_of_the_day_moves_the_pressure_altitude()
  -- 20 degrees above and below the standard at sea level, the same QNH: warm air is thicker
  dayOf(1013.25, 35)
  luaunit.assertAlmostEquals(veafLive.pressureAltitude({ x = 0, y = 10000, z = 0 }), 9351, 10)
  dayOf(1013.25, -5)
  luaunit.assertAlmostEquals(veafLive.pressureAltitude({ x = 0, y = 10000, z = 0 }), 10746, 10)
end

function TestLive:test_a_pressure_that_cannot_be_read_leaves_the_field_out_and_nothing_else()
  table.insert(self.players[coalition.side.BLUE], unitOf({ name = "Viper-1", type = "F-16C_50", player = "Zip", y = 3000 }))
  for _, reading in ipairs({ "nothing", 0, -5, 1 / 0, 0 / 0, 5000000 }) do
    luaunit.assertNil(altitudeAt(reading))
  end
  atmosphere = {
    getTemperatureAndPressure = function()
      error("no weather")
    end,
  }
  local broken = veafLive.livePlayers()[1]
  atmosphere = nil
  local missing = veafLive.livePlayers()[1]
  for _, player in ipairs({ broken, missing }) do
    luaunit.assertEquals({ player.playerName, player.altitude }, { "Zip", 3000 })
    luaunit.assertNil(player.pressure_altitude)
  end
end

function TestLive:test_the_aircraft_of_the_feed_carry_their_pressure_altitude_and_nothing_on_the_ground_does()
  dayOf(1003, 15)
  table.insert(self.players[coalition.side.BLUE], unitOf({ name = "Viper-1", type = "F-16C_50", player = "Zip", y = 3000 }))
  self:addGroup(coalition.side.RED, Group.Category.AIRPLANE, "Bandits", {
    unitOf({ name = "Bandit-1", type = "MiG-29A", inAir = true, y = 3000 }),
  })
  veafLive.lease(5)
  local message = self:sentOf("campaignLivePlayers")[1]
  luaunit.assertAlmostEquals(message.players[1].pressure_altitude, 3080, 10)
  luaunit.assertAlmostEquals(message.aircraft[1].pressure_altitude, 3080, 10)
  luaunit.assertEquals({ message.players[1].altitude, message.aircraft[1].altitude }, { 3000, 3000 })
  luaunit.assertNil(veafLive.unitEntry(unitOf({ name = "Tank", y = 100 }), "red", "ground", "Tanks").pressure_altitude)
end

function TestLive:test_the_ai_aircraft_in_flight_of_both_sides_are_sent()
  self:addGroup(coalition.side.RED, Group.Category.AIRPLANE, "Bandits", {
    unitOf({ name = "Bandit-1", type = "MiG-29A", inAir = true, y = 7000 }),
    unitOf({ name = "Bandit-2", type = "MiG-29A", inAir = false }),
  })
  self:addGroup(coalition.side.BLUE, Group.Category.AIRPLANE, "Texaco", { unitOf({ name = "Texaco-1", type = "KC-135", inAir = true }) })
  self:addGroup(
    coalition.side.BLUE,
    Group.Category.AIRPLANE,
    "Hog",
    { unitOf({ name = "Hog-1", type = "A-10C_2", inAir = true, player = "Zip" }) }
  )
  veafLive.lease(5)
  local aircraft = self:sentOf("campaignLivePlayers")[1].aircraft
  local names = {}
  for _, entry in ipairs(aircraft) do
    names[entry.name] = entry
  end
  luaunit.assertNotNil(names["Bandit-1"])
  luaunit.assertNotNil(names["Texaco-1"])
  luaunit.assertNil(names["Bandit-2"]) -- on the ground
  luaunit.assertNil(names["Hog-1"]) -- a human's: in the players' list
  luaunit.assertEquals({ names["Bandit-1"].kind, names["Bandit-1"].side, names["Bandit-1"].altitude }, { "aircraft", "red", 7000 })
end

function TestLive:test_a_unit_is_detected_by_its_own_side_and_by_the_radars_that_see_it()
  self:addGroup(coalition.side.RED, Group.Category.GROUND, "Armor", { unitOf({ name = "Armor-1" }) })
  veafLive.radarDetection = {
    blue = { at = 0, names = { ["Armor-1"] = true }, groups = 1 },
    red = { at = 0, names = {}, groups = 0 },
  }
  veafLive.lease(5)
  luaunit.assertEquals(self:sentOf("campaignLiveUnits")[1].units[1].detected, { blue = true, red = true })
end

-- ---------------------------------------------------------------------------
-- The ground units
-- ---------------------------------------------------------------------------

function TestLive:test_a_pass_reads_the_activated_ground_units_and_ships_of_both_sides_in_batches()
  local armor = {}
  for index = 1, 120 do
    table.insert(armor, unitOf({ name = "Armor-" .. index, x = index }))
  end
  self:addGroup(coalition.side.RED, Group.Category.GROUND, "Armor", armor)
  self:addGroup(coalition.side.BLUE, Group.Category.SHIP, "Carrier", { unitOf({ name = "CVN-1", type = "CVN_71" }) })
  self:addGroup(coalition.side.RED, Group.Category.GROUND, "Late", { unitOf({ name = "Late-1", inactive = true }) })
  veafLive.lease(60)
  dcs_mocks.runScheduled(1)
  local batches = self:sentOf("campaignLiveUnits")
  luaunit.assertEquals(#batches, 3)
  luaunit.assertEquals({ batches[1].first, batches[1].count, batches[1].total, batches[1].last }, { 1, 50, 121, false })
  luaunit.assertEquals({ batches[3].first, batches[3].count, batches[3].last }, { 101, 21, true })
  luaunit.assertEquals(#self:unitNames(), 121)
  local ship
  for _, batch in ipairs(batches) do
    for _, unit in ipairs(batch.units) do
      ship = unit.name == "CVN-1" and unit or ship
    end
  end
  luaunit.assertEquals({ ship.name, ship.kind, ship.side, ship.type }, { "CVN-1", "ship", "blue", "CVN_71" })
end

function TestLive:test_a_ground_unit_has_the_sitac_units_shape()
  self:addGroup(
    coalition.side.RED,
    Group.Category.GROUND,
    "Armor",
    { unitOf({ name = "Armor-1", type = "T-72B", x = 1000, z = 2000, velocity = { x = 3, y = 0, z = 4 } }) }
  )
  veafLive.lease(5)
  local unit = self:sentOf("campaignLiveUnits")[1].units[1]
  luaunit.assertEquals({ unit.side, unit.kind, unit.type, unit.group, unit.name }, { "red", "ground", "T-72B", "Armor", "Armor-1" })
  luaunit.assertAlmostEquals(unit.lat, 42.01, 1e-9)
  luaunit.assertAlmostEquals(unit.lon, 41.02, 1e-9)
  luaunit.assertEquals(unit.speed, 5)
  luaunit.assertNotNil(unit.heading)
  luaunit.assertNotNil(unit.elevation)
  luaunit.assertNil(unit.altitude)
end

function TestLive:test_a_unit_gone_during_a_pass_is_left_out()
  local units = {}
  for index = 1, 60 do
    table.insert(units, unitOf({ name = "Armor-" .. index }))
  end
  self:addGroup(coalition.side.RED, Group.Category.GROUND, "Armor", units)
  veafLive.lease(60)
  units[55].isExist = function()
    return false
  end
  dcs_mocks.runScheduled(1)
  local batches = self:sentOf("campaignLiveUnits")
  luaunit.assertEquals({ batches[2].count, batches[2].total }, { 9, 60 })
end

-- ---------------------------------------------------------------------------
-- The targets of the combat zones (FIX-SITAC-LIVE-ZONE-STATICS)
-- ---------------------------------------------------------------------------

--- A DCS static double: like the real one, it has no `getGroup`, `isActive`, `getAmmo` nor `getPlayerName`.
local function staticOf(name, options)
  options = options or {}
  local static = unitOf({ name = name, type = options.type or "Shelter", x = options.x })
  static.isActive, static.getAmmo, static.getPlayerName, static.getFuel, static.inAir, static.getCallsign = nil, nil, nil, nil, nil, nil
  static.life = 10
  function static.getLife()
    return static.life
  end
  function static.getCoalition()
    return options.side or coalition.side.RED
  end
  return static
end

--- Put `statics` in the world, and return a zone that spawned them and the groups named in `groups`.
function TestLive:addZone(name, statics, groups)
  local zone = VeafCombatZone:new():setMissionEditorZoneName(name):setActive(true)
  self.statics = self.statics or {}
  for _, static in ipairs(statics) do
    self.statics[static.getName()] = static
    zone:addSpawnedGroup(static.getName())
  end
  for _, group in ipairs(groups or {}) do
    zone:addSpawnedGroup(group)
  end
  local world = self.statics
  StaticObject.getByName = function(asked)
    return world[asked]
  end
  table.insert(veafCombatZone.zonesList, zone)
  return zone
end

--- The units of a whole ground pass read now, by name.
local function groundPass()
  local refs, byName = veafLive.groundRefs(), {}
  for _, unit in ipairs(veafLive.groundUnits(refs, 1, #refs)) do
    byName[unit.name] = unit
  end
  return byName
end

function TestLive:test_the_statics_of_an_active_zone_are_sent_in_the_units_shape()
  self:addZone("Kobuleti", { staticOf("Shelter-1", { x = 1000 }) })
  self.statics["Base decoration"] = staticOf("Base decoration")
  veafLive.lease(5)
  local batch = self:sentOf("campaignLiveUnits")[1]
  luaunit.assertEquals({ batch.count, batch.total, batch.last }, { 1, 1, true })
  local unit = batch.units[1]
  luaunit.assertEquals({ unit.side, unit.kind, unit.type, unit.role, unit.group }, { "red", "ground", "Shelter", "other", "Shelter-1" })
  luaunit.assertAlmostEquals(unit.lat, 42.01, 1e-9)
  luaunit.assertEquals(unit.speed, 0)
  luaunit.assertNotNil(unit.elevation)
  -- not a training zone: the radar rule holds
  luaunit.assertEquals(unit.detected, { blue = false, red = true })
end

function TestLive:test_a_destroyed_static_and_a_deactivated_zone_leave_the_map()
  local zone = self:addZone("Kobuleti", { staticOf("Shelter-1"), staticOf("Shelter-2") })
  local refs = veafLive.groundRefs()
  self.statics["Shelter-1"].life = 0
  luaunit.assertEquals(#veafLive.groundUnits(refs, 1, 2), 1) -- destroyed during the pass
  local names = groundPass()
  luaunit.assertNil(names["Shelter-1"])
  luaunit.assertNotNil(names["Shelter-2"])
  zone:setActive(false)
  luaunit.assertEquals(groundPass(), {})
end

function TestLive:test_a_static_two_active_levels_share_is_sent_once()
  local shared = staticOf("Shelter-1")
  self:addZone("Kobuleti easy", { shared }):setTraining(true)
  self:addZone("Kobuleti medium", { shared })
  luaunit.assertEquals(#veafLive.groundRefs(), 1)
end

function TestLive:test_a_static_air_defence_has_no_threat_and_a_static_hull_is_a_ship()
  self:addZone("Kobuleti", {
    staticOf("Gun", { type = "ZU-23 Emplacement" }),
    staticOf("Hull", { type = "CVN_71", side = coalition.side.BLUE }),
    staticOf("Neutral", { side = coalition.side.NEUTRAL }),
  })
  local names = groundPass()
  luaunit.assertEquals(names["Gun"].role, "aaa")
  luaunit.assertNil(names["Gun"].threat)
  luaunit.assertEquals({ names["Hull"].kind, names["Hull"].side }, { "ship", "blue" })
  luaunit.assertNil(names["Neutral"])
end

function TestLive:test_both_sides_know_the_targets_of_an_active_training_zone_only()
  self:addGroup(coalition.side.RED, Group.Category.GROUND, "Range armor", { unitOf({ name = "Range-1" }) })
  self:addGroup(coalition.side.RED, Group.Category.GROUND, "Beslan armor", { unitOf({ name = "Beslan-1" }) })
  self:addGroup(coalition.side.RED, Group.Category.HELICOPTER, "Range helo", { unitOf({ name = "Helo-1", type = "Mi-8MT", inAir = true }) })
  Group.getByName = function(name)
    return (name == "Range armor" or name == "Beslan armor" or name == "Range helo") and {} or nil
  end
  local range = self:addZone("Kobuleti", { staticOf("Range shelter") }, { "Range armor", "Range helo" }):setTraining(true)
  self:addZone("Beslan", { staticOf("Beslan shelter") }, { "Beslan armor" })
  local both, radar = { blue = true, red = true }, { blue = false, red = true }
  local names = groundPass()
  luaunit.assertEquals(names["Range-1"].detected, both)
  luaunit.assertEquals(names["Range shelter"].detected, both)
  luaunit.assertEquals(names["Beslan-1"].detected, radar)
  luaunit.assertEquals(names["Beslan shelter"].detected, radar)
  luaunit.assertEquals(veafLive.liveAircraft()[1].detected, both)
  range:setActive(false)
  luaunit.assertEquals(groundPass()["Range-1"].detected, radar)
end

function TestLive:test_a_mission_without_combat_zones_is_unchanged()
  veafCombatZone = nil
  self:addGroup(coalition.side.RED, Group.Category.GROUND, "Armor", { unitOf({ name = "Armor-1" }) })
  luaunit.assertEquals(groundPass()["Armor-1"].detected, { blue = false, red = true })
  luaunit.assertEquals(veafLive.liveAircraft(), {})
end

-- ---------------------------------------------------------------------------
-- What the pilots detect, and the last known positions (FEAT-SITAC-GROUND-CONTACTS)
-- ---------------------------------------------------------------------------

--- A unit whose place, heading and life the test changes.
local function movingUnit(name, x, options)
  local unit = unitOf(options or { name = name })
  unit.x, unit.y, unit.z = x, 0, 0
  function unit.getName()
    return name
  end
  function unit.getPoint()
    return { x = unit.x, y = unit.y, z = unit.z }
  end
  return unit
end

--- A pilot of `side` in a `typeName`, at `x` and `y` metres above the ground, moved by the test.
function TestLive:addPilot(name, typeName, x, y, side)
  local pilot = movingUnit(name, x, { name = name, type = typeName, player = name, inAir = true })
  pilot.y = y
  table.insert(self.players[side or coalition.side.BLUE], pilot)
  return pilot
end

--- Let the feed run to `time`, its lease renewed, and give what the last whole pass said of each unit, by name.
function TestLive:unitsAt(time)
  while timer.getTime() < time do
    veafLive.lease(60)
    dcs_mocks.runScheduled(math.min(time, timer.getTime() + 1))
  end
  local byName = {}
  local batches = self:sentOf("campaignLiveUnits")
  local pass = batches[#batches].pass
  for _, batch in ipairs(batches) do
    if batch.pass == pass then
      for _, unit in ipairs(batch.units) do
        byName[unit.name] = unit
      end
    end
  end
  return byName
end

--- Two red tanks of one group, 2 km apart, and the feed opened.
function TestLive:startWithArmor()
  local tanks = { movingUnit("Armor-1", 50000), movingUnit("Armor-2", 52000) }
  self:addGroup(coalition.side.RED, Group.Category.GROUND, "Armor", tanks)
  veafLive.lease(60)
  return tanks
end

function TestLive:test_a_low_pass_near_one_vehicle_detects_its_whole_group()
  self:startWithArmor()
  self:addPilot("Zip", "Mirage-F1CE", 47500, 1000)
  local units = self:unitsAt(16)
  for _, name in ipairs({ "Armor-1", "Armor-2" }) do
    luaunit.assertEquals(units[name].detected, { blue = true, red = true })
    luaunit.assertEquals(units[name].contacts.blue.age, 0)
    luaunit.assertNil(units[name].contacts.blue.lat)
    luaunit.assertNil(units[name].contacts.red)
  end
end

function TestLive:test_a_pass_too_high_or_too_far_detects_nothing()
  self:startWithArmor()
  local pilot = self:addPilot("Zip", "Mirage-F1CE", 50000, 1600)
  luaunit.assertEquals(self:unitsAt(16)["Armor-1"].detected, { blue = false, red = true })
  pilot.x, pilot.y = 46000, 300
  local unit = self:unitsAt(45)["Armor-1"]
  luaunit.assertEquals(unit.detected, { blue = false, red = true })
  luaunit.assertNil(unit.contacts)
end

function TestLive:test_a_contact_stays_where_it_was_last_seen_then_moves_when_seen_again_and_leaves_at_the_end()
  local tanks = self:startWithArmor()
  local pilot = self:addPilot("Zip", "Mirage-F1CE", 50000, 300)
  self:unitsAt(16)
  pilot.x = 0
  self:unitsAt(40) -- lost
  tanks[1].x = 60000 -- drives off unseen
  local unit = self:unitsAt(60)["Armor-1"]
  luaunit.assertEquals(unit.detected.blue, true)
  luaunit.assertAlmostEquals(unit.lat, 42.6, 1e-9) -- the game master's: its true place
  luaunit.assertAlmostEquals(unit.contacts.blue.lat, 42.5, 1e-9)
  luaunit.assertNotNil(unit.contacts.blue.mgrs)
  luaunit.assertNotNil(unit.contacts.blue.elevation)
  local age, left = unit.contacts.blue.age, unit.contacts.blue.left
  luaunit.assertTrue(age > 15 and age < 60)
  luaunit.assertTrue(left > 500 and left < 600)
  -- seen again: it moves, and gets its whole time back
  pilot.x = 60000
  unit = self:unitsAt(75)["Armor-1"]
  luaunit.assertEquals(unit.contacts.blue.age, 0)
  luaunit.assertTrue(unit.contacts.blue.left > left)
  -- then nobody
  pilot.x = 0
  unit = self:unitsAt(120)["Armor-1"]
  luaunit.assertAlmostEquals(unit.contacts.blue.lat, 42.6, 1e-9)
  unit = self:unitsAt(700)["Armor-1"]
  luaunit.assertEquals(unit.detected, { blue = false, red = true })
  luaunit.assertNil(unit.contacts)
  luaunit.assertEquals(veafLive.contacts.blue, {})
end

function TestLive:test_a_radar_moves_a_contact_but_leaves_none_behind()
  local tanks = self:startWithArmor()
  veafLive.radarScan = function(side)
    return side == "blue" and self.radar or {}, 1
  end
  self.radar = { ["Armor-1"] = true }
  local unit = self:unitsAt(16)["Armor-1"]
  luaunit.assertEquals({ unit.detected.blue, unit.contacts }, { true, nil })
  self.radar = {}
  luaunit.assertFalse(self:unitsAt(40)["Armor-1"].detected.blue)
  -- a contact the radar sees follows the unit, its time unchanged
  local pilot = self:addPilot("Zip", "Mirage-F1CE", 50000, 300)
  self:unitsAt(55)
  pilot.x = 0
  self:unitsAt(80)
  tanks[1].x, tanks[2].x = 60000, 60000
  self.radar = { ["Armor-1"] = true }
  local units = self:unitsAt(100)
  luaunit.assertEquals(units["Armor-1"].contacts.blue.age, 0)
  luaunit.assertAlmostEquals(units["Armor-2"].contacts.blue.lat, 42.52, 1e-9)
  luaunit.assertEquals(units["Armor-1"].contacts.blue.left, units["Armor-2"].contacts.blue.left)
end

function TestLive:test_a_pod_detects_from_high_after_a_minute_in_range()
  self:startWithArmor()
  -- 5000 m high: 10 km of range
  local pilot = self:addPilot("Zip", "F-16C_50", 41000, 5000)
  luaunit.assertFalse(self:unitsAt(50)["Armor-1"].detected.blue)
  luaunit.assertTrue(self:unitsAt(80)["Armor-1"].detected.blue)
  luaunit.assertEquals(pilot.x, 41000)
end

function TestLive:test_a_pod_out_of_range_starts_its_minute_again()
  self:startWithArmor()
  local pilot = self:addPilot("Zip", "F-16C_50", 41000, 5000)
  self:unitsAt(40)
  pilot.x = 39000 -- 11 km
  self:unitsAt(55)
  pilot.x = 41000
  luaunit.assertFalse(self:unitsAt(100)["Armor-1"].detected.blue)
  luaunit.assertTrue(self:unitsAt(135)["Armor-1"].detected.blue)
end

function TestLive:test_a_pod_reaches_fifteen_kilometres_at_most_and_needs_the_aircraft_for_it()
  self:startWithArmor()
  self:addPilot("Zip", "F-16C_50", 34000, 12000) -- 16 km
  self:addPilot("Rex", "Mirage-F1CE", 45000, 8000) -- no pod
  luaunit.assertFalse(self:unitsAt(100)["Armor-1"].detected.blue)
end

function TestLive:test_a_combat_zone_is_detected_whole_by_its_circle_statics_included()
  local tank = movingUnit("Beslan-1", 50000)
  self:addGroup(coalition.side.RED, Group.Category.GROUND, "Beslan armor", { tank })
  Group.getByName = function(name)
    return name == "Beslan armor" and {} or nil
  end
  local zone = self:addZone("Beslan", { staticOf("Shelter-1", { x = 53000 }) }, { "Beslan armor" })
  zone.zoneCenter, zone.triggerZone = { x = 54000, y = 0, z = 0 }, { type = 0, radius = 5000 }
  -- near a vehicle, but out of the circle: a zone is not a group
  local pilot = self:addPilot("Zip", "Mirage-F1CE", 48500, 300)
  veafLive.lease(60)
  luaunit.assertFalse(self:unitsAt(16)["Beslan-1"].detected.blue)
  pilot.x = 58000
  local units = self:unitsAt(35)
  luaunit.assertTrue(units["Beslan-1"].detected.blue)
  luaunit.assertTrue(units["Shelter-1"].detected.blue)
  luaunit.assertTrue(units["Shelter-1"].contacts.blue.left > 3500)
  -- deactivated then activated again: nothing is known of the new targets
  pilot.x = 0
  self:unitsAt(60)
  zone:setActive(false)
  self:unitsAt(70)
  zone:setActive(true)
  luaunit.assertFalse(self:unitsAt(80)["Shelter-1"].detected.blue)
end

function TestLive:test_a_polygonal_zone_has_the_circle_around_its_corners()
  local zone = self:addZone("Beslan", {})
  zone.zoneCenter = { x = 1000, y = 0, z = 2000 }
  zone.triggerZone = { type = 2, radius = 10, verticies = { { x = 1000, y = 2500 }, { x = 4000, y = 6000 } } }
  luaunit.assertEquals(veafCombatZone.activeCircles()[1].radius, 5000)
  zone:setTraining(true)
  luaunit.assertEquals(veafCombatZone.activeCircles(), {})
end

function TestLive:test_a_jtac_detects_in_its_range_for_its_own_side()
  self:startWithArmor()
  local drone = movingUnit("Pontiac-1", 41000)
  Group.getByName = function(name)
    return name == "Pontiac" and groupOf("Pontiac", { drone }) or nil
  end
  local saved = CTLDJTACManager
  CTLDJTACManager = { _instance = { jtacs = { Pontiac = { coalitionId = coalition.side.RED } } } }
  luaunit.assertFalse(self:unitsAt(16)["Armor-1"].detected.blue)
  CTLDJTACManager._instance.jtacs.Pontiac.coalitionId = coalition.side.BLUE
  local units = self:unitsAt(35)
  CTLDJTACManager = saved
  luaunit.assertTrue(units["Armor-1"].detected.blue)
end

function TestLive:test_each_side_detects_the_other_and_a_side_with_nobody_nothing()
  self:addGroup(coalition.side.BLUE, Group.Category.GROUND, "Abrams", { movingUnit("Abrams-1", 50000) })
  self:startWithArmor()
  self:addPilot("Ivan", "Mirage-F1CE", 50000, 300, coalition.side.RED)
  local units = self:unitsAt(16)
  luaunit.assertEquals(units["Abrams-1"].detected, { blue = true, red = true })
  luaunit.assertEquals(units["Abrams-1"].contacts.red.age, 0)
  luaunit.assertEquals(units["Armor-1"].detected, { blue = false, red = true })
end

function TestLive:test_a_unit_placed_again_under_the_same_name_is_another_one()
  local tanks = self:startWithArmor()
  local pilot = self:addPilot("Zip", "Mirage-F1CE", 50000, 300)
  self:unitsAt(16)
  pilot.x = 0
  self:unitsAt(40)
  tanks[1].isExist = function()
    return false
  end
  self:unitsAt(50)
  luaunit.assertNil(veafLive.contacts.blue["Armor-1"])
  luaunit.assertNotNil(veafLive.contacts.blue["Armor-2"])
  veafLive.reset()
  luaunit.assertEquals(veafLive.contacts, { blue = {}, red = {} })
end

function TestLive:test_a_pass_starts_every_three_seconds()
  self:addGroup(coalition.side.RED, Group.Category.GROUND, "Armor", { unitOf({ name = "Armor-1" }) })
  veafLive.lease(60)
  dcs_mocks.runScheduled(10)
  local passes = {}
  for _, batch in ipairs(self:sentOf("campaignLiveUnits")) do
    passes[batch.pass] = true
  end
  luaunit.assertEquals(#passes, 4) -- at 0, 3, 6 and 9 s
end

-- ---------------------------------------------------------------------------
-- A campaign's provider
-- ---------------------------------------------------------------------------

function TestLive:test_an_active_provider_gives_the_rates_the_side_and_the_ground_units()
  table.insert(self.players[coalition.side.RED], unitOf({ name = "Flanker-1", type = "Su-27", player = "Bob", fuel = 0.25 }))
  self:addGroup(coalition.side.RED, Group.Category.GROUND, "Armor", { unitOf({ name = "Armor-1" }) })
  veafLive.setProvider({
    setting = function(name)
      return name == "batch_units" and 1 or nil
    end,
    ownSide = function()
      return "blue"
    end,
    groundRefs = function()
      return { "a", "b" }
    end,
    groundUnits = function(refs, first, last)
      local units = {}
      for index = first, last do
        table.insert(units, { name = refs[index] })
      end
      return units
    end,
    started = function()
      return 1234
    end,
  })
  veafLive.lease(5)
  local players = self:sentOf("campaignLivePlayers")[1]
  luaunit.assertNil(players.players[1].fuel) -- the enemy's datalink is not sent
  luaunit.assertEquals(players.started, 1234)
  luaunit.assertEquals(players.side, "blue") -- the bot cuts a controller's view for it, whatever the website asks
  luaunit.assertEquals(players.aircraft, {})
  dcs_mocks.runScheduled(1)
  luaunit.assertEquals(self:unitNames(), { "a", "b" })
  luaunit.assertEquals(#self:sentOf("campaignLiveUnits"), 2) -- a batch of one each
end

function TestLive:test_an_inactive_provider_is_ignored()
  self:addGroup(coalition.side.RED, Group.Category.GROUND, "Armor", { unitOf({ name = "Armor-1" }) })
  veafLive.setProvider({
    active = function()
      return false
    end,
    groundRefs = function()
      return {}
    end,
  })
  veafLive.lease(5)
  luaunit.assertEquals(self:unitNames(), { "Armor-1" })
end

-- ---------------------------------------------------------------------------
-- The website's actions
-- ---------------------------------------------------------------------------

function TestLive:actionStubs()
  local ran = {}
  veafSecurity = { LEVEL_ADMIN = 90 }
  veafCommands = {
    executeAs = function(pos, text, side, level, author)
      table.insert(ran, { pos = pos, text = text, side = side, level = level, author = author })
      return true, nil, "done"
    end,
  }
  coord.LLtoLO = function(lat, lon)
    return { x = lat, y = 0, z = lon }
  end
  return ran
end

function TestLive:test_a_marker_command_runs_for_the_side_asked_and_is_answered()
  local ran = self:actionStubs()
  local result = veafLive.websiteAction({
    id = "a1",
    user = "Zip",
    role = "game_master",
    level = 90,
    kind = "marker",
    lat = 42,
    lon = 41,
    text = "_spawn group, name sa6",
    side = "red",
  })
  luaunit.assertEquals({ result.ok, result.message }, { true, "done" })
  luaunit.assertEquals(
    { ran[1].text, ran[1].side, ran[1].level, ran[1].author },
    { "_spawn group, name sa6", coalition.side.RED, 90, "Zip (site)" }
  )
  local answer = self:sentOf("campaignActionResult")[1]
  luaunit.assertEquals({ answer.id, answer.ok }, { "a1", true })
end

function TestLive:test_a_marker_command_defaults_to_blue_and_never_above_the_admin()
  local ran = self:actionStubs()
  veafLive.websiteAction({ id = "a2", user = "Zip", role = "game_master", level = 200, kind = "marker", lat = 1, lon = 2, text = "_mark" })
  luaunit.assertEquals({ ran[1].side, ran[1].level }, { coalition.side.BLUE, 90 })
end

function TestLive:test_no_level_and_a_campaign_action_are_refused()
  local ran = self:actionStubs()
  local noLevel = veafLive.websiteAction({ id = "a3", kind = "marker", lat = 1, lon = 2, text = "_mark" })
  local shop = veafLive.websiteAction({ id = "a4", level = 90, kind = "campaign", action = "buy" })
  luaunit.assertEquals({ noLevel.ok, noLevel.reason }, { false, "level" })
  luaunit.assertEquals({ shop.ok, shop.reason }, { false, "bad_request" })
  luaunit.assertEquals(#ran, 0)
  luaunit.assertEquals(#self:sentOf("campaignActionResult"), 2)
end

function TestLive:test_a_campaign_answers_its_own_actions()
  self:actionStubs()
  veafLive.setProvider({
    websiteAction = function(request)
      return { command = "campaignActionResult", id = request.id, ok = true, reason = "campaign" }
    end,
  })
  luaunit.assertEquals(veafLive.websiteAction({ id = "a5", kind = "campaign" }).reason, "campaign")
end

-- ---------------------------------------------------------------------------
-- The airfields' sides (FEAT-SITAC-LIVE-FEEDBACK)
-- ---------------------------------------------------------------------------

local function airbaseOf(options)
  return {
    getDesc = function()
      return { category = options.category or Airbase.Category.AIRDROME }
    end,
    getID = function()
      return options.id
    end,
    getName = function()
      return options.name
    end,
    getCoalition = function()
      return options.side
    end,
  }
end

function TestLive:test_the_airfields_sides_are_sent_at_the_lease_and_at_each_capture()
  local incirlik = { id = 16, name = "Incirlik", side = coalition.side.BLUE }
  local farp = { id = 900, name = "FARP", side = coalition.side.RED, category = Airbase.Category.HELIPAD }
  world.getAirbases = function()
    return { airbaseOf(incirlik), airbaseOf({ id = 21, name = "Hatay", side = coalition.side.NEUTRAL }), airbaseOf(farp) }
  end
  veafLive.lease(100)
  dcs_mocks.runScheduled(30)
  local sent = self:sentOf("campaignLiveAirfields")
  luaunit.assertEquals(#sent, 1)
  luaunit.assertEquals(sent[1].airfields, { { id = 16, name = "Incirlik", side = "blue" }, { id = 21, name = "Hatay", side = "neutral" } })
  incirlik.side = coalition.side.RED
  dcs_mocks.runScheduled(60)
  sent = self:sentOf("campaignLiveAirfields")
  luaunit.assertEquals({ #sent, sent[2].airfields[1].side }, { 2, "red" })
end

function TestLive:test_a_renewed_lease_sends_the_airfields_again()
  world.getAirbases = function()
    return { airbaseOf({ id = 16, name = "Incirlik", side = coalition.side.BLUE }) }
  end
  veafLive.lease(100)
  dcs_mocks.runScheduled(20)
  veafLive.lease(100)
  dcs_mocks.runScheduled(40)
  luaunit.assertEquals(#self:sentOf("campaignLiveAirfields"), 2)
end

-- ---------------------------------------------------------------------------
-- The tactical notes (FEAT-SITAC-LIVE-FEEDBACK)
-- ---------------------------------------------------------------------------

local function noteOf(id, changes)
  local note = { id = id, side = "blue", kind = "attack", text = "SA-6 to the north", author = "Zip", lat = 36, lon = 37 }
  for field, value in pairs(changes or {}) do
    note[field] = value
  end
  return note
end

function TestLive:setNotes(notes, theatre)
  return veafLive.setNotes({ theatre = theatre or env.mission.theatre, first = true, last = true, notes = notes })
end

function TestLive:test_a_mission_that_loads_asks_for_its_notes_and_draws_them()
  coord.LLtoLO = function(lat, lon)
    return { x = lat, y = 0, z = lon }
  end
  veafLive.startNotes()
  dcs_mocks.runScheduled(veafLive.NOTES_FIRST_ASK_SECONDS + 1)
  local asks = self:sentOf("campaignMissionStarted")
  luaunit.assertEquals({ #asks, asks[1].theatre }, { 1, env.mission.theatre })
  luaunit.assertTrue(self:setNotes({ noteOf("7"), noteOf("8", { side = "red", kind = "free" }) }))
  luaunit.assertEquals(#self.marks, 2)
  local mark = self.marks[1]
  luaunit.assertEquals({ mark.side, mark.readOnly, mark.pos.x, mark.pos.z }, { coalition.side.BLUE, true, 36, 37 })
  luaunit.assertStrContains(mark.text, "SA-6 to the north (Zip)")
  luaunit.assertEquals(mark.text:sub(1, 1), "[")
  luaunit.assertEquals(self.marks[2].side, coalition.side.RED)
  -- answered: it does not ask again
  dcs_mocks.runScheduled(10 * veafLive.NOTES_ASK_SECONDS)
  luaunit.assertEquals(#self:sentOf("campaignMissionStarted"), 1)
  -- the mission is loaded again: nothing is drawn any more, it asks, and the same notes come back
  veafLive.startNotes()
  dcs_mocks.runScheduled(timer.getTime() + veafLive.NOTES_FIRST_ASK_SECONDS + 1)
  luaunit.assertEquals(#self:sentOf("campaignMissionStarted"), 2)
  self:setNotes({ noteOf("7"), noteOf("8", { side = "red", kind = "free" }) })
  luaunit.assertEquals(#self.marks, 4)
end

function TestLive:test_the_scripts_ask_for_the_notes_by_themselves()
  dcs_mocks.scheduledTasks = {}
  dofile(src .. "/veafLive.lua")
  dcs_mocks.runScheduled(veafLive.NOTES_FIRST_ASK_SECONDS + 1)
  luaunit.assertEquals(#self:sentOf("campaignMissionStarted"), 1)
end

function TestLive:test_a_mission_with_no_campaign_says_so()
  -- false and not nil: the bot tells it from an older mission, which says nothing
  luaunit.assertTrue(veafLive.announceMission())
  veafLive.setProvider({
    active = function()
      return false
    end,
    campaign = function()
      return { name = "Old", folder = "Old", persistent = true }
    end,
  })
  veafLive.announceMission()
  local said = self:sentOf("campaignMissionStarted")
  luaunit.assertEquals({ said[1].campaign, said[2].campaign, said[2].theatre }, { false, false, env.mission.theatre })
end

function TestLive:test_a_campaign_says_its_name_when_it_loads()
  local campaign = { name = "Bouclier de l'Oronte", folder = "Bouclier de l_Oronte", persistent = true }
  veafLive.setProvider({
    campaign = function()
      return campaign
    end,
  })
  veafLive.startNotes()
  dcs_mocks.runScheduled(veafLive.NOTES_FIRST_ASK_SECONDS + 1)
  luaunit.assertEquals(self:sentOf("campaignMissionStarted")[1].campaign, campaign)
end

function TestLive:test_a_bot_that_never_answers_is_asked_a_bounded_number_of_times()
  veafLive.startNotes()
  dcs_mocks.runScheduled(100 * veafLive.NOTES_ASK_SECONDS)
  luaunit.assertEquals(#self:sentOf("campaignMissionStarted"), veafLive.NOTES_ASKS)
end

function TestLive:test_a_new_set_draws_only_what_changed_and_erases_what_is_gone()
  self:setNotes({ noteOf("1"), noteOf("2"), noteOf("3") })
  local first = { self.marks[1].id, self.marks[2].id, self.marks[3].id }
  self:setNotes({ noteOf("1"), noteOf("2", { text = "moved" }) })
  luaunit.assertEquals(#self.marks, 4)
  luaunit.assertStrContains(self.marks[4].text, "moved")
  table.sort(self.removed)
  luaunit.assertEquals(self.removed, { first[2], first[3] })
  self:setNotes({})
  luaunit.assertEquals(#self.removed, 4)
end

function TestLive:test_a_set_in_two_messages_waits_for_the_last()
  local theatre = env.mission.theatre
  luaunit.assertFalse(veafLive.setNotes({ theatre = theatre, first = true, last = false, notes = { noteOf("1") } }))
  luaunit.assertEquals(#self.marks, 0)
  luaunit.assertTrue(veafLive.setNotes({ theatre = theatre, first = false, last = true, notes = { noteOf("2") } }))
  luaunit.assertEquals(#self.marks, 2)
end

function TestLive:test_the_notes_of_another_map_are_not_drawn()
  self:setNotes({ noteOf("1") }, "Nowhere")
  luaunit.assertEquals(#self.marks, 0)
  -- nor do they erase this map's, nor stop the mission from asking for them
  self:setNotes({ noteOf("2") })
  luaunit.assertFalse(self:setNotes({ noteOf("1") }, "Nowhere"))
  luaunit.assertEquals({ #self.marks, #self.removed }, { 1, 0 })
end

function TestLive:test_a_set_is_answered_by_what_became_of_it()
  local theatre = env.mission.theatre
  local function answerTo(changes)
    local request = { id = "n1", theatre = theatre, first = true, last = true, notes = { noteOf("1") } }
    for field, value in pairs(changes) do
      request[field] = value
    end
    veafLive.setNotes(request)
    local answers = self:sentOf("campaignActionResult")
    return answers[#answers]
  end
  luaunit.assertNil(answerTo({ last = false }))
  luaunit.assertEquals({ answerTo({}).id, answerTo({}).ok }, { "n1", true })
  luaunit.assertFalse(answerTo({ theatre = "Nowhere" }).ok)
  veafLive.setProvider({})
  luaunit.assertFalse(answerTo({}).ok)
end

function TestLive:test_a_campaign_draws_no_note()
  veafLive.setProvider({})
  self:setNotes({ noteOf("1") })
  luaunit.assertEquals(#self.marks, 0)
end

-- ---------------------------------------------------------------------------
-- The bullseye (FEAT-SITAC-LIVE-GAPS)
-- ---------------------------------------------------------------------------

--- A mission whose sides have a bullseye, in the mission table's own axes: `y` is the easting.
local function missionWithBullseye()
  return {
    theatre = "Caucasus",
    coalition = { blue = { bullseye = { x = 50000, y = 20000 } }, red = { bullseye = { x = -10000, y = 30000 } } },
  }
end

function TestLive:test_each_sides_bullseye_goes_with_the_airfields_at_the_lease()
  env.mission = missionWithBullseye()
  veafLive.lease(60)
  local sent = self:sentOf("campaignLiveAirfields")[1]
  luaunit.assertAlmostEquals(sent.bullseye.blue.latitude, 42.5, 1e-9)
  luaunit.assertAlmostEquals(sent.bullseye.blue.longitude, 41.2, 1e-9)
  luaunit.assertAlmostEquals(sent.bullseye.red.latitude, 41.9, 1e-9)
  luaunit.assertAlmostEquals(sent.bullseye.red.longitude, 41.3, 1e-9)
end

function TestLive:test_a_side_with_no_bullseye_is_left_out()
  env.mission = { theatre = "Caucasus", coalition = { blue = { bullseye = { x = 0, y = 0 } }, red = {} } }
  veafLive.lease(60)
  local bullseye = self:sentOf("campaignLiveAirfields")[1].bullseye
  luaunit.assertNotNil(bullseye.blue)
  luaunit.assertNil(bullseye.red)
end

function TestLive:test_a_campaigns_live_feed_carries_no_bullseye()
  env.mission = missionWithBullseye()
  veafLive.setProvider({})
  veafLive.lease(60)
  luaunit.assertNil(self:sentOf("campaignLiveAirfields")[1].bullseye)
end

-- ---------------------------------------------------------------------------
-- The weather (FEAT-SITAC-LIVE-WEATHER)
-- ---------------------------------------------------------------------------

--- `count` airfields on the map, ids 1 to `count`, named `Field-<id>`; a `veafWeather` whose airfield weather records
--- the names it reads and fails for `failing`.
function TestLive:weatherOf(count, failing)
  local airbases = {}
  for id = 1, count do
    table.insert(airbases, airbaseOf({ id = id, name = "Field-" .. id, side = coalition.side.BLUE }))
  end
  world.getAirbases = function()
    return airbases
  end
  Airbase.getByName = function(name)
    return {
      getPoint = function()
        return { x = 0, y = 0, z = 0, name = name }
      end,
    }
  end
  veafAirbases = nil
  self.weatherRead = {}
  local read = self.weatherRead
  veafWeather = {
    sitacMissionWeather = function()
      return { qnh_hpa = 1013, clouds = { coverage = "BKN", base_ft = 7500 } }
    end,
    sitacWeather = function(vec3)
      table.insert(read, vec3.name)
      if vec3.name == failing then
        error("atmosphere unavailable")
      end
      return { qnh_hpa = 1013, runway = "09" }
    end,
  }
end

function TestLive:test_the_weather_goes_once_with_the_mission_weather_and_each_airfields()
  self:weatherOf(12)
  veafLive.lease(100, true)
  dcs_mocks.runScheduled(30)
  local sent = self:sentOf("campaignLiveWeather")
  luaunit.assertEquals(#sent, 1)
  luaunit.assertEquals(sent[1].weather, { qnh_hpa = 1013, clouds = { coverage = "BKN", base_ft = 7500 } })
  luaunit.assertEquals(#sent[1].airfields, 12)
  luaunit.assertEquals(sent[1].airfields[3], { id = 3, weather = { qnh_hpa = 1013, runway = "09" } })
end

function TestLive:test_the_airfields_weather_is_read_a_few_at_a_tick()
  self:weatherOf(12)
  veafLive.lease(100, true)
  -- the first tick reads the mission's weather only
  luaunit.assertEquals(#self.weatherRead, 0)
  dcs_mocks.runScheduled(0.1)
  luaunit.assertEquals(#self.weatherRead, veafLive.WEATHER_AIRFIELDS_PER_TICK)
  luaunit.assertEquals(#self:sentOf("campaignLiveWeather"), 0)
end

function TestLive:test_the_weather_is_never_read_again_nor_sent_while_the_lease_runs()
  self:weatherOf(3)
  veafLive.lease(300, true)
  dcs_mocks.runScheduled(30)
  veafLive.lease(300, false)
  dcs_mocks.runScheduled(60)
  luaunit.assertEquals(#self:sentOf("campaignLiveWeather"), 1)
  luaunit.assertEquals(#self.weatherRead, 3)
end

function TestLive:test_a_bot_that_restarted_gets_the_weather_read_before_again()
  self:weatherOf(3)
  veafLive.lease(300, true)
  dcs_mocks.runScheduled(30)
  -- the restarted bot renews the lease and has no weather
  veafLive.lease(300, true)
  dcs_mocks.runScheduled(60)
  local sent = self:sentOf("campaignLiveWeather")
  luaunit.assertEquals(#sent, 2)
  luaunit.assertEquals(sent[2].airfields, sent[1].airfields)
  luaunit.assertEquals(#self.weatherRead, 3)
end

function TestLive:test_a_bot_that_does_not_say_gets_the_weather_when_the_lease_opens_only()
  self:weatherOf(3)
  veafLive.lease(100)
  dcs_mocks.runScheduled(20)
  veafLive.lease(100)
  dcs_mocks.runScheduled(40)
  luaunit.assertEquals(#self:sentOf("campaignLiveWeather"), 1)
end

function TestLive:test_a_bot_that_has_the_weather_is_not_sent_it()
  self:weatherOf(3)
  veafLive.lease(100, false)
  dcs_mocks.runScheduled(30)
  luaunit.assertEquals(#self:sentOf("campaignLiveWeather"), 0)
  luaunit.assertEquals(#self.weatherRead, 0)
end

function TestLive:test_a_failing_airfield_is_left_out_and_the_others_go()
  self:weatherOf(3, "Field-2")
  veafLive.lease(100, true)
  dcs_mocks.runScheduled(30)
  local airfields = self:sentOf("campaignLiveWeather")[1].airfields
  luaunit.assertEquals({ #airfields, airfields[1].id, airfields[2].id }, { 2, 1, 3 })
end

function TestLive:test_without_the_weather_module_no_weather_is_sent()
  self:weatherOf(3)
  veafWeather = nil
  veafLive.lease(100, true)
  dcs_mocks.runScheduled(30)
  luaunit.assertEquals(#self:sentOf("campaignLiveWeather"), 0)
  luaunit.assertTrue(#self:sentOf("campaignLivePlayers") > 0)
end

function TestLive:test_a_campaign_sends_no_live_weather()
  self:weatherOf(3)
  veafLive.setProvider({})
  veafLive.lease(100, true)
  dcs_mocks.runScheduled(30)
  luaunit.assertEquals(#self:sentOf("campaignLiveWeather"), 0)
  luaunit.assertEquals(#self.weatherRead, 0)
end

function TestLive:test_a_campaign_that_starts_during_the_reading_drops_it()
  self:weatherOf(100)
  veafLive.lease(300, true)
  dcs_mocks.runScheduled(0.1)
  veafLive.setProvider({})
  dcs_mocks.runScheduled(30)
  luaunit.assertEquals(#self:sentOf("campaignLiveWeather"), 0)
  luaunit.assertNil(veafLive.weatherReading)
  luaunit.assertEquals(#self.weatherRead, veafLive.WEATHER_AIRFIELDS_PER_TICK)
end

function TestLive:test_a_reading_without_the_mission_weather_is_read_again_for_the_next_bot()
  self:weatherOf(3)
  veafWeather.sitacMissionWeather = function()
    error("no atmosphere")
  end
  veafLive.lease(300, true)
  dcs_mocks.runScheduled(30)
  local sent = self:sentOf("campaignLiveWeather")
  luaunit.assertEquals(#sent, 1)
  luaunit.assertNil(sent[1].weather)
  luaunit.assertEquals(#sent[1].airfields, 3)
  veafLive.lease(300, true)
  dcs_mocks.runScheduled(60)
  luaunit.assertEquals(#self:sentOf("campaignLiveWeather"), 2)
  luaunit.assertEquals(#self.weatherRead, 6)
end

function TestLive:test_with_no_lease_no_weather_is_read()
  self:weatherOf(100)
  veafLive.lease(1, true)
  dcs_mocks.runScheduled(30)
  -- the lease ran out before the reading ended; nothing more is read afterwards
  local read = #self.weatherRead
  luaunit.assertTrue(read < 100)
  luaunit.assertEquals(#self:sentOf("campaignLiveWeather"), 0)
  dcs_mocks.runScheduled(60)
  luaunit.assertEquals(#self.weatherRead, read)
end

function TestLive:test_a_reading_the_lease_cut_resumes_at_the_next_lease()
  self:weatherOf(100)
  veafLive.lease(1, true)
  dcs_mocks.runScheduled(30)
  luaunit.assertTrue(#self.weatherRead < 100)
  veafLive.lease(100, true)
  dcs_mocks.runScheduled(60)
  luaunit.assertEquals(#self:sentOf("campaignLiveWeather")[1].airfields, 100)
  luaunit.assertEquals(#self.weatherRead, 100)
end

-- ---------------------------------------------------------------------------
-- The weapons in flight (FEAT-SITAC-LIVE-GAPS)
-- ---------------------------------------------------------------------------

--- A DCS weapon in flight, going east at 300 m/s; `reads` counts how many times its place was asked.
local function weaponOf(id, category, side)
  local weapon = { id_ = id, alive = true, x = 50000, y = 6000, z = 0, reads = 0 }
  function weapon:isExist()
    return self.alive
  end
  function weapon:getPoint()
    self.reads = self.reads + 1
    return { x = self.x, y = self.y, z = self.z }
  end
  function weapon:getPosition()
    return { p = { x = self.x, y = self.y, z = self.z }, x = { x = 0, y = 0, z = 1 } }
  end
  function weapon.getVelocity()
    return { x = 0, y = 0, z = 300 }
  end
  function weapon.getDesc()
    return { category = category or Weapon.Category.MISSILE, displayName = "AIM-120C" }
  end
  function weapon.getTypeName()
    return "AIM_120C"
  end
  function weapon.getCoalition()
    return side or coalition.side.BLUE
  end
  return weapon
end

local function fire(weapon, unitName, player)
  local shooter = unitOf({ name = unitName or "Viper-1", type = "F-16C_50", player = player })
  veafLive.onWeaponShot({ weapon = weapon, dcsInitiator = shooter })
end

--- The weapons of the last players' message.
function TestLive:lastWeapons()
  local sent = self:sentOf("campaignLivePlayers")
  return sent[#sent].weapons
end

function TestLive:test_a_weapon_fired_while_the_map_is_watched_is_sent_until_it_ends()
  veafLive.lease(60)
  luaunit.assertEquals(self:lastWeapons(), {})
  local missile = weaponOf(7)
  fire(missile, "Viper-1", "Zip")
  dcs_mocks.runScheduled(1)
  local sent = self:lastWeapons()
  luaunit.assertEquals(#sent, 1)
  local first = sent[1]
  luaunit.assertEquals(
    { first.type, first.name, first.category, first.shooter, first.shooterType, first.side, first.count, first.altitude },
    { "AIM_120C", "AIM-120C", "missile", "Zip", "F-16C_50", "blue", 1, 6000 }
  )
  luaunit.assertAlmostEquals(first.latitude, 42.5, 1e-9)
  luaunit.assertAlmostEquals(first.heading, 90, 0.5)
  luaunit.assertAlmostEquals(first.speed, 300, 1e-9)
  missile.x = 60000
  dcs_mocks.runScheduled(2)
  luaunit.assertEquals(self:lastWeapons()[1].id, first.id)
  luaunit.assertAlmostEquals(self:lastWeapons()[1].latitude, 42.6, 1e-9)
  missile.alive = false
  dcs_mocks.runScheduled(3)
  luaunit.assertEquals(self:lastWeapons(), {})
  luaunit.assertEquals(veafLive.weaponsInFlight, {})
end

function TestLive:test_both_sides_weapons_are_sent_the_bot_cuts_them()
  veafLive.lease(60)
  fire(weaponOf(7), "Viper-1", "Zip")
  fire(weaponOf(8, nil, coalition.side.RED), "SA-6-1")
  dcs_mocks.runScheduled(1)
  local sent = self:lastWeapons()
  luaunit.assertEquals({ sent[1].side, sent[2].side, sent[2].shooter }, { "blue", "red", "SA-6-1" })
end

function TestLive:test_nothing_is_followed_nor_polled_while_nobody_watches()
  local before = weaponOf(7)
  fire(before)
  dcs_mocks.runScheduled(60)
  luaunit.assertEquals({ #veafLive.weaponsInFlight, before.reads, #self.sent }, { 0, 0, 0 })
  luaunit.assertNil(next(dcs_mocks.scheduledTasks))
end

function TestLive:test_the_weapons_are_forgotten_when_the_lease_runs_out()
  veafLive.lease(5)
  local missile = weaponOf(7)
  fire(missile)
  dcs_mocks.runScheduled(10)
  luaunit.assertNil(veafLive.loop)
  luaunit.assertEquals(veafLive.weaponsInFlight, {})
  local reads = missile.reads
  dcs_mocks.runScheduled(60)
  luaunit.assertEquals(missile.reads, reads)
  luaunit.assertNil(next(dcs_mocks.scheduledTasks))
end

function TestLive:test_the_weapons_followed_are_capped_and_one_that_ends_leaves_its_place()
  veafLive.lease(60)
  local fired = {}
  for id = 1, veafLive.SHOTS.max_in_flight + 50 do
    fired[id] = weaponOf(id)
    fire(fired[id])
  end
  dcs_mocks.runScheduled(1)
  luaunit.assertEquals(#self:lastWeapons(), veafLive.SHOTS.max_in_flight)
  luaunit.assertEquals(fired[veafLive.SHOTS.max_in_flight + 1].reads, 0)
  fired[1].alive = false
  dcs_mocks.runScheduled(2)
  fire(weaponOf(1000))
  dcs_mocks.runScheduled(3)
  luaunit.assertEquals(#self:lastWeapons(), veafLive.SHOTS.max_in_flight)
end

function TestLive:test_a_rocket_salvo_is_one_weapon_and_shells_are_none()
  veafLive.lease(60)
  for id = 1, 19 do
    fire(weaponOf(id, Weapon.Category.ROCKET))
  end
  fire(weaponOf(20, Weapon.Category.SHELL))
  fire(nil)
  dcs_mocks.runScheduled(1)
  local sent = self:lastWeapons()
  luaunit.assertEquals({ #sent, sent[1].count, sent[1].category }, { 1, 19, "rocket" })
end

function TestLive:test_a_campaign_follows_its_own_weapons()
  veafLive.setProvider({
    weapons = function()
      return { { id = 1, name = "the campaign's" } }
    end,
  })
  veafLive.lease(60)
  fire(weaponOf(7))
  dcs_mocks.runScheduled(1)
  luaunit.assertEquals(veafLive.weaponsInFlight, {})
  luaunit.assertEquals(self:lastWeapons(), { { id = 1, name = "the campaign's" } })
end

function TestLive:test_a_shot_reaches_the_feed_through_the_event_handler_from_the_first_lease_once()
  veafRemote = {
    getRemoteUserFromUnit = function()
      return nil
    end,
  }
  luaunit.assertEquals(veafEventHandler.callbacks, {})
  veafLive.lease(60)
  veafLive.lease(60) -- renewed: not listened to twice
  luaunit.assertEquals(#veafEventHandler.callbacks, 1)
  veafEventHandler.eventHandler:onEvent({
    id = world.event.S_EVENT_SHOT,
    time = 0,
    initiator = unitOf({ name = "Viper-1", type = "F-16C_50", player = "Zip" }),
    weapon = weaponOf(7),
  })
  dcs_mocks.runScheduled(1)
  luaunit.assertEquals({ #self:lastWeapons(), self:lastWeapons()[1].shooter }, { 1, "Zip" })
end

os.exit(luaunit.LuaUnit.run())
