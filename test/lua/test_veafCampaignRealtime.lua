--- Tests for veafCampaign.lua's live feed (FEAT-CAMPAIGN-SITAC-REALTIME 01): while a lease the bot opened is running,
--- the mission sends the players' aircraft and the campaign's ground units to DCSServerBot; a capture asks the bot to
--- read the state again once a save holds it.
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
-- Helpers
-- ---------------------------------------------------------------------------

--- A recorded garrison of one group of three units.
local function garrison(name)
  return {
    {
      name = name .. " garrison",
      units = {
        { type = "T-72B", x = 10, z = 20, heading = 1, alive = true },
        { type = "BMP-2", x = 11, z = 21, heading = 2, alive = true },
        { type = "Ural-375", x = 12, z = 22, heading = 3, alive = true },
      },
    },
  }
end

local function zone(name, owner, x)
  return {
    name = name,
    x = x,
    z = 0,
    radius = 2000,
    owner = owner,
    size = { size = 1, defense = 1, armor = 1, long_range_sam = false },
    garrison = owner ~= "neutral" and garrison(name) or nil,
  }
end

--- A persistent campaign of three held zones (nine garrison units) and a neutral one.
local function persistentData()
  return {
    format_version = 1,
    campaign = "Bouclier de l'Oronte",
    mission = 1,
    persistent = true,
    player_side = "blue",
    dynamic = {},
    zones = {
      zone("Minakh", "blue", 0),
      zone("Kafr Naya", "red", 50000),
      zone("Tal Rifaat", "neutral", 100000),
      zone("Anadan", "red", 150000),
    },
    connections = { { "Minakh", "Kafr Naya" }, { "Kafr Naya", "Tal Rifaat" }, { "Tal Rifaat", "Anadan" } },
    sides = {},
  }
end

--- A file system in memory, so that a save goes through.
local function memoryFileSystem()
  local files = {}
  local fsIo = {
    open = function(path, mode)
      if mode == "r" then
        local content = files[path]
        if content == nil then
          return nil, "No such file"
        end
        return {
          read = function()
            return content
          end,
          close = function()
            return true
          end,
        }
      end
      local chunks, file = {}, {}
      file.write = function(_, text)
        table.insert(chunks, text)
        return file
      end
      file.close = function()
        files[path] = (mode == "a" and files[path] or "") .. table.concat(chunks)
        return true
      end
      return file
    end,
  }
  local fsLfs = {
    writedir = function()
      return "C:\\Saved Games\\DCS\\"
    end,
    mkdir = function()
      return true
    end,
  }
  veafCampaign.fileSystem = function()
    return fsIo, fsLfs, nil
  end
end

--- A player's aircraft `x` metres north, `y` metres high, flying east at `speed` m/s.
local function flying(unitName, typeName, x, y, speed, player)
  return {
    getName = function()
      return unitName
    end,
    getPlayerName = function()
      return player
    end,
    getTypeName = function()
      return typeName
    end,
    getPoint = function()
      return { x = x, y = y, z = 0 }
    end,
    -- facing east: DCS's forward vector along +z
    getPosition = function()
      return { p = { x = x, y = y, z = 0 }, x = { x = 0, y = 0, z = 1 } }
    end,
    getVelocity = function()
      return { x = 0, y = 0, z = speed }
    end,
  }
end

TestCampaignRealtime = {}

function TestCampaignRealtime:setUp()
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
  veafCampaignEconomy, veafCampaignLogistics = nil, nil
  coalition.getPlayers = function()
    return {}
  end
  self.sent = {}
  local sent = self.sent
  dcsbot = {
    sendBotTable = function(tbl)
      table.insert(sent, tbl)
    end,
  }
  memoryFileSystem()
  veafCampaign.listeners = {}
  veafCampaign.saveParts = {}
  veafCampaign.data = persistentData()
  veafCampaign.initialize()
  dcs_mocks.scheduledTasks = {} -- the module's own beat: these tests run the live feed alone
end

function TestCampaignRealtime:tearDown()
  veafCampaign.fileSystem = self.saved.fileSystem
  veafEventHandler.callbacks = self.saved.callbacks
  land.getSurfaceType = self.saved.surface
  coord.LOtoLL = self.saved.LOtoLL
  env.mission = self.saved.mission
  veafCampaignEconomy, veafCampaignLogistics = self.saved.economy, self.saved.logistics
  coalition.getPlayers = self.saved.getPlayers
  dcsbot = self.saved.dcsbot
  veafCampaign.data = nil
  veafCampaign.listeners = {}
  veafCampaign.saveParts = {}
  veafCampaign.convoys = {}
end

--- The messages sent with that command, in order.
function TestCampaignRealtime:sentOf(command)
  local list = {}
  for _, message in ipairs(self.sent) do
    if message.command == command then
      table.insert(list, message)
    end
  end
  return list
end

-- ---------------------------------------------------------------------------
-- The lease
-- ---------------------------------------------------------------------------

function TestCampaignRealtime:test_without_a_lease_nothing_is_sent()
  dcs_mocks.runScheduled(30)
  luaunit.assertEquals(self.sent, {})
end

function TestCampaignRealtime:test_a_lease_sends_the_players_every_second()
  veafCampaign.realtimeLease(60)
  dcs_mocks.runScheduled(5)
  -- at 0, 1, 2, 3, 4 and 5
  luaunit.assertEquals(#self:sentOf("campaignLivePlayers"), 6)
end

function TestCampaignRealtime:test_the_send_stops_when_the_lease_runs_out()
  veafCampaign.realtimeLease(5)
  dcs_mocks.runScheduled(30)
  for _, message in ipairs(self.sent) do
    luaunit.assertTrue(message.time < 5)
  end
  luaunit.assertEquals(#self:sentOf("campaignLivePlayers"), 5)
  luaunit.assertEquals(next(dcs_mocks.scheduledTasks), nil) -- the loop is gone, not idling
end

function TestCampaignRealtime:test_a_renewal_extends_the_lease_and_starts_no_second_loop()
  veafCampaign.realtimeLease(5)
  dcs_mocks.runScheduled(3)
  veafCampaign.realtimeLease(5) -- until 8
  dcs_mocks.runScheduled(30)
  -- 0 to 7, once each: a second loop would send twice a second
  luaunit.assertEquals(#self:sentOf("campaignLivePlayers"), 8)
end

function TestCampaignRealtime:test_a_lease_opens_again_after_it_ran_out()
  veafCampaign.realtimeLease(2)
  dcs_mocks.runScheduled(10)
  veafCampaign.realtimeLease(2)
  dcs_mocks.runScheduled(20)
  luaunit.assertEquals(#self:sentOf("campaignLivePlayers"), 4)
end

function TestCampaignRealtime:test_the_lease_defaults_to_a_minute_and_is_capped()
  dcs_mocks.currentTime = 100
  luaunit.assertEquals(veafCampaign.realtimeLease(), 160)
  luaunit.assertEquals(veafCampaign.realtimeLease("junk"), 160)
  luaunit.assertEquals(veafCampaign.realtimeLease(100000), 100 + veafCampaign.REALTIME_MAX_LEASE_SECONDS)
end

function TestCampaignRealtime:test_without_the_bot_the_feed_runs_quietly()
  dcsbot = nil
  veafCampaign.realtimeLease(5)
  dcs_mocks.runScheduled(10)
  luaunit.assertEquals(self.sent, {})
end

-- ---------------------------------------------------------------------------
-- The players' aircraft
-- ---------------------------------------------------------------------------

function TestCampaignRealtime:test_a_player_carries_position_heading_altitude_and_speed()
  coalition.getPlayers = function(side)
    if side == coalition.side.BLUE then
      return { flying("Viper 1-1", "F-16C_50", 50000, 3000, 200, "Zip") }
    end
    return {}
  end
  veafCampaign.realtimeLease(60)
  dcs_mocks.runScheduled(0)
  local players = self:sentOf("campaignLivePlayers")[1].players
  luaunit.assertEquals(#players, 1)
  local player = players[1]
  luaunit.assertEquals(player.name, "Viper 1-1")
  luaunit.assertEquals(player.playerName, "Zip")
  luaunit.assertEquals(player.coalition, "blue")
  luaunit.assertEquals(player.unitType, "F-16C_50")
  luaunit.assertAlmostEquals(player.latitude, 36.5, 1e-9)
  luaunit.assertAlmostEquals(player.longitude, 37, 1e-9)
  luaunit.assertEquals(player.altitude, 3000)
  luaunit.assertAlmostEquals(player.heading, 90, 0.01) -- a true bearing, a great circle's: 0.003 degree off due east
  luaunit.assertAlmostEquals(player.speed, 200, 1e-9)
end

function TestCampaignRealtime:test_a_player_that_cannot_be_read_is_left_out()
  coalition.getPlayers = function(side)
    if side == coalition.side.RED then
      local gone = flying("Gone", "MiG-29A", 0, 0, 0, "Paluche")
      gone.getPoint = function()
        error("the unit no longer exists")
      end
      return { gone }
    end
    return {}
  end
  veafCampaign.realtimeLease(60)
  dcs_mocks.runScheduled(0)
  luaunit.assertEquals(self:sentOf("campaignLivePlayers")[1].players, {})
end

-- ---------------------------------------------------------------------------
-- The ground units, in batches
-- ---------------------------------------------------------------------------

function TestCampaignRealtime:test_a_pass_covers_every_unit_once_in_batches()
  veafCampaign.data.dynamic.realtime = { batch_units = 2 }
  veafCampaign.realtimeLease(60)
  dcs_mocks.runScheduled(2)
  local batches = self:sentOf("campaignLiveUnits")
  luaunit.assertEquals(#batches, 5) -- 9 units, 2 a batch
  local names, firsts = {}, {}
  for _, batch in ipairs(batches) do
    luaunit.assertEquals(batch.pass, 1)
    luaunit.assertEquals(batch.total, 9)
    luaunit.assertEquals(batch.count, #batch.units)
    luaunit.assertTrue(batch.count <= 2)
    table.insert(firsts, batch.first)
    for _, unit in ipairs(batch.units) do
      luaunit.assertNil(names[unit.name], "unit sent twice in a pass: " .. tostring(unit.name))
      names[unit.name] = true
    end
  end
  luaunit.assertEquals(firsts, { 1, 3, 5, 7, 9 })
  for index, batch in ipairs(batches) do
    luaunit.assertEquals(batch.last, index == #batches)
  end
  local count = 0
  for _ in pairs(names) do
    count = count + 1
  end
  luaunit.assertEquals(count, 9)
end

function TestCampaignRealtime:test_a_ground_unit_has_the_state_files_shape_and_its_name()
  veafCampaign.realtimeLease(60)
  dcs_mocks.runScheduled(0)
  local unit = self:sentOf("campaignLiveUnits")[1].units[1]
  luaunit.assertEquals(unit.name, veafCampaign.unitName(veafCampaign.zones["Minakh"].entry.garrison[1], 1))
  luaunit.assertEquals(unit.side, "blue")
  luaunit.assertEquals(unit.kind, "garrison")
  luaunit.assertEquals(unit.type, "T-72B")
  luaunit.assertEquals(unit.group, "Minakh garrison")
  luaunit.assertEquals(unit.zone, "Minakh")
  luaunit.assertTrue(unit.detected)
  luaunit.assertAlmostEquals(unit.lat, 36.0001, 1e-9)
  luaunit.assertAlmostEquals(unit.lon, 37.0002, 1e-9)
  luaunit.assertEquals(unit.mgrs, "37S BV 12345 67890")
end

function TestCampaignRealtime:test_a_pass_starts_every_three_seconds()
  veafCampaign.realtimeLease(60)
  dcs_mocks.runScheduled(6.5)
  local passes = {}
  for _, batch in ipairs(self:sentOf("campaignLiveUnits")) do
    passes[batch.pass] = batch.time
  end
  luaunit.assertEquals(passes, { [1] = 0, [2] = 3, [3] = 6 })
end

function TestCampaignRealtime:test_the_rates_are_settings()
  veafCampaign.data.dynamic.realtime = { players_seconds = 2, ground_seconds = 5 }
  veafCampaign.realtimeLease(60)
  dcs_mocks.runScheduled(9)
  luaunit.assertEquals(#self:sentOf("campaignLivePlayers"), 5) -- 0, 2, 4, 6, 8
  local passes = 0
  for _, batch in ipairs(self:sentOf("campaignLiveUnits")) do
    passes = math.max(passes, batch.pass)
  end
  luaunit.assertEquals(passes, 2) -- 0 and 5
end

function TestCampaignRealtime:test_a_unit_gone_during_a_pass_is_skipped()
  veafCampaign.data.dynamic.realtime = { batch_units = 2 }
  veafCampaign.realtimeLease(60)
  dcs_mocks.runScheduled(0) -- the first batch only
  veafCampaign.zones["Anadan"].entry.garrison[1].units[3].alive = false
  dcs_mocks.runScheduled(2)
  local names = {}
  for _, batch in ipairs(self:sentOf("campaignLiveUnits")) do
    for _, unit in ipairs(batch.units) do
      names[unit.name] = true
    end
  end
  luaunit.assertNil(names[veafCampaign.unitName(veafCampaign.zones["Anadan"].entry.garrison[1], 3)])
end

-- ---------------------------------------------------------------------------
-- The push at a capture
-- ---------------------------------------------------------------------------

function TestCampaignRealtime:test_a_capture_asks_the_bot_to_read_again_once_saved()
  veafCampaign.zones["Tal Rifaat"]:capturedBy("blue")
  -- the save holding the capture is still being written
  luaunit.assertEquals(self:sentOf("campaignRefresh"), {})
  dcs_mocks.runScheduled(5)
  local pushes = self:sentOf("campaignRefresh")
  luaunit.assertEquals(#pushes, 1)
  luaunit.assertEquals(pushes[1].captures, { { zone = "Tal Rifaat", side = "blue" } })
end

function TestCampaignRealtime:test_a_capture_during_an_older_save_waits_for_the_next_one()
  luaunit.assertTrue(veafCampaign.startSave()) -- its snapshot predates the capture
  veafCampaign.zones["Tal Rifaat"]:capturedBy("blue")
  dcs_mocks.runScheduled(30)
  local pushes = self:sentOf("campaignRefresh")
  luaunit.assertEquals(#pushes, 1)
  luaunit.assertEquals(pushes[1].captures, { { zone = "Tal Rifaat", side = "blue" } })
  -- the push follows a second save, the one whose snapshot holds the capture
  luaunit.assertEquals(veafCampaign.counters.stateWrites, 2)
end

function TestCampaignRealtime:test_a_capture_pushes_without_a_lease()
  luaunit.assertNil(veafLive.leaseUntil)
  veafCampaign.zones["Tal Rifaat"]:capturedBy("red")
  dcs_mocks.runScheduled(5)
  luaunit.assertEquals(#self:sentOf("campaignRefresh"), 1)
  luaunit.assertEquals(self:sentOf("campaignLivePlayers"), {})
end

os.exit(luaunit.LuaUnit.run())
