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
dofile(src .. "/dcsUnits.lua")
dofile(src .. "/veafLive.lua")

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
  }
  coord.LOtoLL = function(point)
    return 42 + point.x / 100000, 41 + point.z / 100000, 0
  end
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
  dcs_mocks.scheduledTasks = {}
end

function TestLive:tearDown()
  coalition.getPlayers = self.saved.getPlayers
  coalition.getGroups = self.saved.getGroups
  coord.LOtoLL, coord.LLtoLO = self.saved.LOtoLL, self.saved.LLtoLO
  dcsbot = self.saved.dcsbot
  veafLive.setProvider(self.saved.provider)
  veafCommands, veafSecurity = self.saved.commands, self.saved.security
  veafLive.reset()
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

os.exit(luaunit.LuaUnit.run())
