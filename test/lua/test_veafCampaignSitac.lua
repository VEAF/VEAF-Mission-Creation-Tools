--- Tests for veafCampaign.lua's `sitac` block (FEAT-CAMPAIGN-SITAC-STATE): what the state file carries for a web
--- map outside DCS, and that the reload ignores it.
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

--- A recorded garrison of one group of three units, `dead` of them destroyed.
local function garrison(name, dead)
  local units = {
    { type = "T-72B", x = 10, z = 20, heading = 1, alive = true },
    { type = "BMP-2", x = 11, z = 21, heading = 2, alive = true },
    { type = "Ural-375", x = 12, z = 22, heading = 3, alive = true },
  }
  for index = 1, dead or 0 do
    units[index].alive = false
  end
  return { { name = name .. " garrison", units = units } }
end

local function zone(name, owner, x, extra)
  local entry = {
    name = name,
    x = x,
    z = 0,
    radius = 2000,
    owner = owner,
    size = { size = 1, defense = 1, armor = 1, long_range_sam = false },
    garrison = owner ~= "neutral" and garrison(name) or nil,
  }
  for key, value in pairs(extra or {}) do
    entry[key] = value
  end
  return entry
end

--- A persistent campaign: an airfield, a factory, a neutral outpost and a depot, in a row.
local function persistentData()
  return {
    format_version = 1,
    campaign = "Bouclier de l'Oronte",
    mission = 1,
    persistent = true,
    player_side = "blue",
    dynamic = {},
    zones = {
      zone("Minakh", "blue", 0, { airbase = "Minakh", waypoint = 3 }),
      zone("Kafr Naya", "red", 50000, {
        kind = "factory",
        structures = {
          { type = "Workshop A", x = 50000, z = 0, heading = 0, alive = true },
          { type = "Workshop A", x = 50060, z = 0, heading = 0, alive = false },
        },
      }),
      zone("Tal Rifaat", "neutral", 100000, { capture = { side = "blue", seconds = 42 } }),
      zone("Anadan", "red", 150000, { kind = "depot" }),
    },
    connections = { { "Minakh", "Kafr Naya" }, { "Kafr Naya", "Tal Rifaat" }, { "Tal Rifaat", "Anadan" } },
    sides = {},
  }
end

--- A file system in memory that reads back what it was given.
local function memoryFileSystem(self)
  self.files = {}
  local files = self.files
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
        files[path] = table.concat(chunks)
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

-- the apostrophe is not a folder character: `stateFolder` makes it an underscore
local SAVE = "C:\\Saved Games\\DCS\\Missions\\Saves\\Bouclier de l_Oronte\\persistent.state"

--- The block's zone of that name.
local function sitacZone(sitac, name)
  for _, entry in ipairs(sitac.zones) do
    if entry.name == name then
      return entry
    end
  end
  return nil
end

TestCampaignSitac = {}

function TestCampaignSitac:setUp()
  dcs_mocks.reset()
  self.saved = {
    fileSystem = veafCampaign.fileSystem,
    callbacks = veafEventHandler.callbacks,
    surface = land.getSurfaceType,
    height = land.getHeight,
    LOtoLL = coord.LOtoLL,
    mission = env.mission,
    economy = veafCampaignEconomy,
    logistics = veafCampaignLogistics,
    support = veafSupport,
    csar = csar,
    getPlayers = coalition.getPlayers,
    getTankerData = veaf.getTankerData,
    getGroupData = veaf.getGroupData,
    getAirbase = Airbase.getByName,
    weather = veafWeather,
    move = veafMove,
  }
  veafMove = nil
  veafEventHandler.callbacks = {}
  land.getSurfaceType = function()
    return land.SurfaceType.LAND
  end
  -- one degree of latitude per 100 km north, of longitude per 100 km east, from 36N 37E
  coord.LOtoLL = function(point)
    return 36 + point.x / 100000, 37 + point.z / 100000, 0
  end
  env.mission = { theatre = "Syria" }
  veafCampaignEconomy, veafCampaignLogistics = nil, nil
  veafSupport, csar = nil, nil
  veaf.getGroupData = function()
    return nil
  end
  veafCampaign.supportRoutes = {}
  memoryFileSystem(self)
  veafCampaign.listeners = {}
  veafCampaign.saveParts = {}
  veafCampaign.data = persistentData()
  veafCampaign.initialize()
end

function TestCampaignSitac:tearDown()
  veafCampaign.fileSystem = self.saved.fileSystem
  veafEventHandler.callbacks = self.saved.callbacks
  land.getSurfaceType = self.saved.surface
  land.getHeight = self.saved.height
  coord.LOtoLL = self.saved.LOtoLL
  env.mission = self.saved.mission
  veafCampaignEconomy, veafCampaignLogistics = self.saved.economy, self.saved.logistics
  veafSupport, csar = self.saved.support, self.saved.csar
  coalition.getPlayers, veaf.getTankerData = self.saved.getPlayers, self.saved.getTankerData
  veaf.getGroupData = self.saved.getGroupData
  Airbase.getByName = self.saved.getAirbase
  veafWeather = self.saved.weather
  veafMove = self.saved.move
  veafCampaign.supportRoutes = {}
  veafCampaign.data = nil
  veafCampaign.listeners = {}
  veafCampaign.saveParts = {}
  veafCampaign.convoys = {}
end

function TestCampaignSitac:test_the_block_names_the_theatre_the_campaign_and_the_time()
  dcs_mocks.currentTime = 1234
  local sitac = veafCampaign.stateTable().sitac
  luaunit.assertEquals(sitac.theatre, "Syria")
  luaunit.assertEquals(sitac.campaign, "Bouclier de l'Oronte")
  luaunit.assertEquals(sitac.updated, 1234)
end

function TestCampaignSitac:test_the_zones_come_in_the_campaign_order_with_their_position()
  local sitac = veafCampaign.stateTable().sitac
  local names = {}
  for _, entry in ipairs(sitac.zones) do
    table.insert(names, entry.name)
  end
  luaunit.assertEquals(names, { "Minakh", "Kafr Naya", "Tal Rifaat", "Anadan" })
  local factory = sitacZone(sitac, "Kafr Naya")
  luaunit.assertAlmostEquals(factory.lat, 36.5, 1e-9)
  luaunit.assertAlmostEquals(factory.lon, 37, 1e-9)
end

function TestCampaignSitac:test_each_zone_has_its_kind()
  local sitac = veafCampaign.stateTable().sitac
  luaunit.assertEquals(sitacZone(sitac, "Minakh").kind, "airfield")
  luaunit.assertEquals(sitacZone(sitac, "Kafr Naya").kind, "factory")
  luaunit.assertEquals(sitacZone(sitac, "Tal Rifaat").kind, "outpost")
  luaunit.assertEquals(sitacZone(sitac, "Anadan").kind, "depot")
end

function TestCampaignSitac:test_a_zone_carries_its_waypoint_and_owner()
  local sitac = veafCampaign.stateTable().sitac
  luaunit.assertEquals(sitacZone(sitac, "Minakh").waypoint, 3)
  luaunit.assertNil(sitacZone(sitac, "Anadan").waypoint)
  luaunit.assertEquals(sitacZone(sitac, "Minakh").owner, "blue")
  luaunit.assertEquals(sitacZone(sitac, "Tal Rifaat").owner, "neutral")
end

-- the name stays the key the connections and the orders use; the label is what a map shows
function TestCampaignSitac:test_a_zone_carries_its_label_when_it_has_one()
  veafCampaign.zones["Minakh"].entry.label = "Minakh air base"
  local sitac = veafCampaign.stateTable().sitac
  luaunit.assertEquals(sitacZone(sitac, "Minakh").label, "Minakh air base")
  luaunit.assertNil(sitacZone(sitac, "Anadan").label)
end

function TestCampaignSitac:test_the_garrison_is_counted_never_listed()
  veafCampaign.zones["Anadan"].entry.garrison = garrison("Anadan", 2)
  local entry = sitacZone(veafCampaign.stateTable().sitac, "Anadan")
  luaunit.assertEquals(entry.garrison, { alive = 1, total = 3 })
  -- the composition is what the intelligence rule hides: no unit type anywhere in the zone's entry
  luaunit.assertNotStrContains(veafCampaign.serialize(entry), "T-72B")
  luaunit.assertNil(sitacZone(veafCampaign.stateTable().sitac, "Tal Rifaat").garrison)
end

function TestCampaignSitac:test_a_capture_in_progress_gives_its_side_and_seconds()
  local sitac = veafCampaign.stateTable().sitac
  luaunit.assertEquals(sitacZone(sitac, "Tal Rifaat").capture, { side = "blue", seconds = 42 })
  luaunit.assertNil(sitacZone(sitac, "Minakh").capture)
end

function TestCampaignSitac:test_buildings_are_counted_standing_and_total()
  local sitac = veafCampaign.stateTable().sitac
  luaunit.assertEquals(sitacZone(sitac, "Kafr Naya").structures, { standing = 1, total = 2 })
  luaunit.assertNil(sitacZone(sitac, "Minakh").structures)
end

function TestCampaignSitac:test_a_zone_says_whether_it_is_awake()
  veafCampaign.zones["Anadan"].awake = true
  local sitac = veafCampaign.stateTable().sitac
  luaunit.assertTrue(sitacZone(sitac, "Anadan").awake)
  luaunit.assertFalse(sitacZone(sitac, "Kafr Naya").awake)
end

--- FEAT-CAMPAIGN-SITAC-WEATHER 01: an airfield zone carries the weather the ATIS gives at its airbase.
--- `veafWeather.sitacWeather` itself, and its agreement with the ATIS, are tested in test_veafWeather.lua.

--- Airbases by name, each of a category, at a point of its own; and a `veafWeather` that records the points it reads.
local function airbasesAndWeather(self, categories)
  Airbase.getByName = function(name)
    local category = categories[name]
    if category == nil then
      return nil
    end
    return {
      getDesc = function()
        return { category = category }
      end,
      getPoint = function()
        return { x = 1000, y = 350, z = 2000, name = name }
      end,
    }
  end
  self.weatherPoints = {}
  local points = self.weatherPoints
  veafWeather = {
    sitacWeather = function(vec3)
      table.insert(points, vec3.name)
      return { qnh_hpa = 1016, wind_from_mag = 85 }
    end,
  }
end

function TestCampaignSitac:test_an_airfield_zone_carries_the_weather_at_its_airbase()
  airbasesAndWeather(self, { Minakh = Airbase.Category.AIRDROME })
  local sitac = veafCampaign.stateTable().sitac
  luaunit.assertEquals(sitacZone(sitac, "Minakh").weather, { qnh_hpa = 1016, wind_from_mag = 85 })
  -- read at the airbase's own point, as the ATIS reads it, and once per write
  luaunit.assertEquals(self.weatherPoints, { "Minakh" })
end

function TestCampaignSitac:test_the_weather_is_asked_with_the_veaf_airbase_for_the_runway()
  airbasesAndWeather(self, { Minakh = Airbase.Category.AIRDROME })
  local savedAirbases = veafAirbases
  local veafAirbase = { Name = "Minakh" }
  veafAirbases = {
    getAirbaseByName = function(name)
      return name == "Minakh" and veafAirbase or nil
    end,
  }
  local given
  veafWeather.sitacWeather = function(_, airbase)
    given = airbase
    return {}
  end
  veafCampaign.stateTable()
  veafAirbases = savedAirbases
  luaunit.assertIs(given, veafAirbase)
end

function TestCampaignSitac:test_the_sitac_carries_the_mission_weather()
  airbasesAndWeather(self, {})
  local weather = { qnh_hpa = 1013, calm = true, visibility_m = 10000, clouds = { coverage = "BKN", base_ft = 7500 } }
  veafWeather.sitacMissionWeather = function()
    return weather
  end
  luaunit.assertEquals(veafCampaign.stateTable().sitac.weather, weather)
end

function TestCampaignSitac:test_a_failing_mission_weather_does_not_break_the_block()
  airbasesAndWeather(self, {})
  veafWeather.sitacMissionWeather = function()
    error("boom")
  end
  luaunit.assertNil(veafCampaign.stateTable().sitac.weather)
end

function TestCampaignSitac:test_a_town_zone_carries_no_weather()
  airbasesAndWeather(self, { Minakh = Airbase.Category.AIRDROME })
  local sitac = veafCampaign.stateTable().sitac
  luaunit.assertNil(sitacZone(sitac, "Kafr Naya").weather)
  luaunit.assertNil(sitacZone(sitac, "Tal Rifaat").weather)
end

function TestCampaignSitac:test_a_farp_zone_carries_no_weather()
  airbasesAndWeather(self, { Minakh = Airbase.Category.AIRDROME, ["FARP Anadan"] = Airbase.Category.HELIPAD })
  veafCampaign.zones["Anadan"].entry.airbase = "FARP Anadan"
  local sitac = veafCampaign.stateTable().sitac
  luaunit.assertNil(sitacZone(sitac, "Anadan").weather)
  luaunit.assertEquals(self.weatherPoints, { "Minakh" })
end

function TestCampaignSitac:test_an_airfield_missing_from_the_map_carries_no_weather()
  airbasesAndWeather(self, {})
  luaunit.assertNil(sitacZone(veafCampaign.stateTable().sitac, "Minakh").weather)
end

function TestCampaignSitac:test_without_the_weather_module_the_block_is_written_without_weather()
  airbasesAndWeather(self, { Minakh = Airbase.Category.AIRDROME })
  veafWeather = nil
  luaunit.assertNil(sitacZone(veafCampaign.stateTable().sitac, "Minakh").weather)
end

function TestCampaignSitac:test_a_weather_error_leaves_the_zone_without_weather_and_the_block_written()
  airbasesAndWeather(self, { Minakh = Airbase.Category.AIRDROME })
  veafWeather.sitacWeather = function()
    error("atmosphere unavailable")
  end
  local sitac = veafCampaign.stateTable().sitac
  luaunit.assertNil(sitacZone(sitac, "Minakh").weather)
  luaunit.assertEquals(sitacZone(sitac, "Minakh").owner, "blue")
end

--- FEAT-CAMPAIGN-SITAC-PARITY 05: the game master sees on the website why a zone is awake. The block carries what
--- the dormancy pass decided, nothing more: no reason when nothing keeps the zone awake.
function TestCampaignSitac:test_a_zone_says_why_it_is_awake()
  veafCampaign.zones["Anadan"].awake = true
  veafCampaign.zones["Anadan"].wakeReason = "player"
  veafCampaign.zones["Tal Rifaat"].wakeReason = "always"
  veafCampaign.zones["Kafr Naya"].wakeReason = nil
  local sitac = veafCampaign.stateTable().sitac
  luaunit.assertEquals(sitacZone(sitac, "Anadan").wake_reason, "player")
  luaunit.assertEquals(sitacZone(sitac, "Tal Rifaat").wake_reason, "always")
  luaunit.assertNil(sitacZone(sitac, "Kafr Naya").wake_reason)
end

function TestCampaignSitac:test_a_zone_woken_by_a_friendly_player_says_so()
  -- FIX-CAMPAIGN-FRIENDLY-BASE-LOGISTICS 01: a player of its own side landed on it
  veafCampaign.zones["Anadan"].awake = true
  veafCampaign.zones["Anadan"].wakeReason = "friendly"
  luaunit.assertEquals(sitacZone(veafCampaign.stateTable().sitac, "Anadan").wake_reason, "friendly")
end

function TestCampaignSitac:test_the_connections_are_pairs_of_zone_names()
  local sitac = veafCampaign.stateTable().sitac
  luaunit.assertEquals(sitac.connections, { { "Minakh", "Kafr Naya" }, { "Kafr Naya", "Tal Rifaat" }, { "Tal Rifaat", "Anadan" } })
end

function TestCampaignSitac:test_a_convoy_under_way_gives_its_side_route_and_units_alive()
  local saved = veafCampaign.refreshConvoy
  veafCampaign.refreshConvoy = function() end
  veafCampaign.convoys = {
    { name = "convoy 1", side = "blue", from = "Minakh", to = "Kafr Naya", alive = { "M-1 Abrams", "M-2 Bradley" }, absorbed = {} },
    { name = "convoy 2", side = "red", from = "Anadan", to = "Tal Rifaat", alive = {}, absorbed = {}, ended = true },
  }
  local sitac = veafCampaign.stateTable().sitac
  veafCampaign.refreshConvoy = saved
  -- the players' side knows its own convoy: informed (no axis recorded here, so no route)
  luaunit.assertEquals(
    sitac.convoys,
    { { side = "blue", from = "Minakh", to = "Kafr Naya", units = 2, group = "convoy 1", informed = true } }
  )
end

--- FEAT-CAMPAIGN-SITAC-PARITY: the website places a convoy's truck at its lead vehicle, and reads its vehicles in the
--- `units` block by `group`. Without the group in the convoy entry, two convoys of one side to the same zone could
--- not be told apart.
function TestCampaignSitac:test_two_convoys_to_the_same_zone_name_their_own_group()
  local saved = veafCampaign.refreshConvoy
  veafCampaign.refreshConvoy = function() end
  veafCampaign.convoys = {
    { name = "convoy 1", side = "blue", from = "Minakh", to = "Kafr Naya", alive = { "M-1 Abrams" }, absorbed = {} },
    { name = "convoy 2", side = "blue", from = "Tal Rifaat", to = "Kafr Naya", alive = { "M-2 Bradley" }, absorbed = {} },
  }
  local sitac = veafCampaign.stateTable().sitac
  veafCampaign.refreshConvoy = saved
  luaunit.assertEquals(sitac.convoys[1].group, "convoy 1")
  luaunit.assertEquals(sitac.convoys[2].group, "convoy 2")
end

-- ---------------------------------------------------------------------------
-- The `units` block (FEAT-CAMPAIGN-SITAC-UNITS 01)
-- ---------------------------------------------------------------------------

--- The block's units of that kind, in order.
local function sitacUnits(sitac, kind)
  local list = {}
  for _, unit in ipairs(sitac.units) do
    if unit.kind == kind then
      table.insert(list, unit)
    end
  end
  return list
end

function TestCampaignSitac:test_every_zone_carries_the_mgrs_dcs_computes()
  local sitac = veafCampaign.stateTable().sitac
  for _, entry in ipairs(sitac.zones) do
    luaunit.assertEquals(entry.mgrs, "37S BV 12345 67890")
  end
end

function TestCampaignSitac:test_blue_garrison_units_are_listed_and_always_detected()
  local sitac = veafCampaign.stateTable().sitac
  local units = {}
  for _, unit in ipairs(sitacUnits(sitac, "garrison")) do
    if unit.zone == "Minakh" then
      table.insert(units, unit)
    end
  end
  luaunit.assertEquals(#units, 3)
  luaunit.assertEquals(units[1].side, "blue")
  luaunit.assertEquals(units[1].type, "T-72B")
  luaunit.assertEquals(units[1].group, "Minakh garrison")
  luaunit.assertEquals(units[1].mgrs, "37S BV 12345 67890")
  luaunit.assertTrue(units[1].detected)
  luaunit.assertNil(units[1].route)
  -- the unit's own record (x = 10, z = 20), not its zone's centre
  luaunit.assertAlmostEquals(units[1].lat, 36.0001, 1e-9)
  luaunit.assertAlmostEquals(units[1].lon, 37.0002, 1e-9)
end

function TestCampaignSitac:test_a_dead_garrison_unit_is_left_out()
  veafCampaign.zones["Kafr Naya"].entry.garrison = garrison("Kafr Naya", 2)
  local count = 0
  for _, unit in ipairs(sitacUnits(veafCampaign.stateTable().sitac, "garrison")) do
    if unit.zone == "Kafr Naya" then
      count = count + 1
      luaunit.assertEquals(unit.type, "Ural-375")
    end
  end
  luaunit.assertEquals(count, 1)
end

function TestCampaignSitac:test_red_garrison_units_are_tagged_with_the_detection_of_their_zone()
  dcs_mocks.currentTime = 100
  veafCampaign.zones["Kafr Naya"].revealedUntil = 500
  veafLive.detect(veafCampaign.zones["Kafr Naya"], 400)
  -- informed only: the garrison is known, not its units one by one
  veafCampaign.zones["Anadan"].revealedUntil = 500
  local units = sitacUnits(veafCampaign.stateTable().sitac, "garrison")
  local seen = {}
  for _, unit in ipairs(units) do
    if unit.side == "red" then
      seen[unit.zone] = unit.detected
    end
  end
  luaunit.assertEquals(seen, { ["Kafr Naya"] = true, Anadan = false })
  -- the reveal ends: the same units read false at the next save
  dcs_mocks.currentTime = 600
  for _, unit in ipairs(sitacUnits(veafCampaign.stateTable().sitac, "garrison")) do
    if unit.zone == "Kafr Naya" then
      luaunit.assertFalse(unit.detected)
    end
  end
end

function TestCampaignSitac:test_a_neutral_zone_has_no_unit_in_the_block()
  veafCampaign.zones["Tal Rifaat"].entry.garrison = garrison("Tal Rifaat")
  for _, unit in ipairs(veafCampaign.stateTable().sitac.units) do
    luaunit.assertNotEquals(unit.zone, "Tal Rifaat")
  end
end

function TestCampaignSitac:test_a_convoy_lists_its_vehicles_and_its_route_on_the_first_one()
  local saved = veafCampaign.convoyUnits
  veafCampaign.convoyUnits = function()
    local function vehicle(typeName, x)
      return {
        getTypeName = function()
          return typeName
        end,
        getPoint = function()
          return { x = x, y = 0, z = 10000 }
        end,
      }
    end
    return { vehicle("M-1 Abrams", 20000), vehicle("M-2 Bradley", 20100) }
  end
  veafCampaign.convoys = {
    {
      name = "convoy 1",
      side = "blue",
      from = "Minakh",
      to = "Kafr Naya",
      alive = { "M-1 Abrams", "M-2 Bradley" },
      absorbed = {},
      axisFrom = { x = 0, y = 0, z = 0 },
      axisTo = { x = 50000, y = 0, z = 0 },
    },
  }
  local convoy = sitacUnits(veafCampaign.stateTable().sitac, "convoy")
  veafCampaign.convoyUnits = saved
  luaunit.assertEquals(#convoy, 2)
  luaunit.assertEquals(convoy[1].side, "blue")
  luaunit.assertEquals(convoy[1].type, "M-1 Abrams")
  luaunit.assertEquals(convoy[1].group, "convoy 1")
  luaunit.assertEquals(convoy[1].zone, "Kafr Naya")
  luaunit.assertTrue(convoy[1].detected)
  luaunit.assertEquals(convoy[1].mgrs, "37S BV 12345 67890")
  luaunit.assertAlmostEquals(convoy[1].lat, 36.2, 1e-9)
  luaunit.assertEquals(convoy[1].route, { { 36, 37 }, { 36.5, 37 } })
  luaunit.assertNil(convoy[2].route)
end

function TestCampaignSitac:test_a_red_convoy_is_informed_once_the_players_were_told()
  local saved = veafCampaign.convoyUnits
  veafCampaign.convoyUnits = function()
    return {
      {
        getTypeName = function()
          return "T-72B"
        end,
        getPoint = function()
          return { x = 1, y = 0, z = 1 }
        end,
      },
    }
  end
  local record = {
    name = "convoy 2",
    side = "red",
    from = "Anadan",
    to = "Tal Rifaat",
    alive = { "T-72B" },
    absorbed = {},
    axisFrom = { x = 0, y = 0, z = 0 },
    axisTo = { x = 1, y = 0, z = 1 },
  }
  veafCampaign.convoys = { record }
  local sitac = veafCampaign.stateTable().sitac
  luaunit.assertFalse(sitacUnits(sitac, "convoy")[1].detected)
  luaunit.assertNil(sitac.convoys[1].informed)
  luaunit.assertNil(sitac.convoys[1].route)
  -- reported: informed, its axis known, its vehicles still not detected
  record.reported = true
  sitac = veafCampaign.stateTable().sitac
  luaunit.assertFalse(sitacUnits(sitac, "convoy")[1].detected)
  luaunit.assertTrue(sitac.convoys[1].informed)
  luaunit.assertEquals(sitac.convoys[1].route, { { 36, 37 }, { 36.00001, 37.00001 } })
  veafCampaign.convoyUnits = saved
end

function TestCampaignSitac:test_an_enemy_zone_carries_its_intelligence_level_and_composition()
  dcs_mocks.currentTime = 100
  local sitac = veafCampaign.stateTable().sitac
  luaunit.assertNil(sitacZone(sitac, "Kafr Naya").intel)
  luaunit.assertNil(sitacZone(sitac, "Kafr Naya").composition)
  veafCampaign.zones["Kafr Naya"].revealedUntil = 700
  sitac = veafCampaign.stateTable().sitac
  luaunit.assertEquals(sitacZone(sitac, "Kafr Naya").intel, { level = "informed", seconds = 600 })
  luaunit.assertEquals(sitacZone(sitac, "Kafr Naya").composition, {
    { type = "BMP-2", count = 1 },
    { type = "T-72B", count = 1 },
    { type = "Ural-375", count = 1 },
  })
  veafCampaign.zones["Kafr Naya"].detectedUntil = 400
  luaunit.assertEquals(sitacZone(veafCampaign.stateTable().sitac, "Kafr Naya").intel, { level = "detected", seconds = 300 })
end

function TestCampaignSitac:test_a_zone_of_the_players_side_carries_its_composition_and_no_intel()
  local entry = sitacZone(veafCampaign.stateTable().sitac, "Minakh")
  luaunit.assertNil(entry.intel)
  luaunit.assertEquals(#entry.composition, 3)
end

function TestCampaignSitac:test_a_blue_convoy_is_informed_with_its_route()
  local saved, savedRefresh = veafCampaign.convoyUnits, veafCampaign.refreshConvoy
  veafCampaign.refreshConvoy = function() end
  veafCampaign.convoyUnits = function()
    return {}
  end
  veafCampaign.convoys = {
    {
      name = "convoy 1",
      side = "blue",
      from = "Minakh",
      to = "Kafr Naya",
      alive = {},
      absorbed = {},
      axisFrom = { x = 0, y = 0, z = 0 },
      axisTo = { x = 50000, y = 0, z = 0 },
    },
  }
  local convoy = veafCampaign.stateTable().sitac.convoys[1]
  veafCampaign.convoyUnits, veafCampaign.refreshConvoy = saved, savedRefresh
  luaunit.assertTrue(convoy.informed)
  luaunit.assertEquals(convoy.route, { { 36, 37 }, { 36.5, 37 } })
end

function TestCampaignSitac:test_an_ended_convoy_is_not_listed()
  local saved = veafCampaign.convoyUnits
  veafCampaign.convoyUnits = function()
    error("an ended convoy must not be read")
  end
  veafCampaign.convoys =
    { { name = "convoy 3", side = "blue", from = "Minakh", to = "Kafr Naya", alive = {}, absorbed = {}, ended = true } }
  luaunit.assertEquals(sitacUnits(veafCampaign.stateTable().sitac, "convoy"), {})
  veafCampaign.convoyUnits = saved
end

function TestCampaignSitac:test_each_side_has_its_credits_and_stock()
  veafCampaignEconomy = { credits = 1915 }
  veafCampaignLogistics = {
    active = true,
    stock = function(side, pool)
      if pool == "air" then
        return ({ blue = 300, red = 120 })[side]
      end
      return ({ blue = 600, red = 250 })[side]
    end,
  }
  local sitac = veafCampaign.stateTable().sitac
  -- `resources` the ground stock, `air` the air stock (FEAT-CAMPAIGN-AIR-ECONOMY)
  luaunit.assertEquals(sitac.sides.blue, { credits = 1915, resources = 600, air = 300 })
  luaunit.assertEquals(sitac.sides.red, { resources = 250, air = 120 })
end

function TestCampaignSitac:test_without_economy_nor_resources_the_sides_are_empty()
  local sitac = veafCampaign.stateTable().sitac
  luaunit.assertEquals(sitac.sides, { blue = {}, red = {} })
end

function TestCampaignSitac:test_the_block_is_written_in_the_state_file()
  luaunit.assertTrue(veafCampaign.writeState())
  local state = assert(loadstring(self.files[SAVE]))()
  luaunit.assertEquals(state.sitac.campaign, "Bouclier de l'Oronte")
  luaunit.assertEquals(#state.sitac.zones, 4)
end

function TestCampaignSitac:test_the_reload_ignores_the_block()
  veafCampaign.zones["Kafr Naya"].entry.owner = "neutral"
  veafCampaign.zones["Kafr Naya"].entry.garrison = nil
  luaunit.assertTrue(veafCampaign.writeState())
  -- a block that says otherwise is not read back: the zones' own state is
  local content = self.files[SAVE]
  luaunit.assertStrContains(content, '["sitac"]=')
  veafCampaign.data = persistentData()
  veafCampaign.initialize()
  luaunit.assertEquals(veafCampaign.loadResult, "loaded")
  luaunit.assertEquals(veafCampaign.zones["Kafr Naya"].entry.owner, "neutral")
  luaunit.assertNil(veafCampaign.data.sitac)
  luaunit.assertNil(veafCampaign.zones["Kafr Naya"].entry.sitac)
end

-- ---------------------------------------------------------------------------
-- What Foothold's sitac shows (FIX-CAMPAIGN-THIRD-SERVER-FLIGHT 02 to 06)
-- ---------------------------------------------------------------------------

--- A unit in the air at `x` metres north, `y` metres high, as coalition.getPlayers and Group:getUnit hand it.
local function flying(typeName, x, y, options)
  options = options or {}
  return {
    getPlayerName = function()
      return options.player
    end,
    getTypeName = function()
      return typeName
    end,
    getPoint = function()
      return { x = x, y = y, z = 0 }
    end,
    getCoalition = function()
      return options.side or coalition.side.BLUE
    end,
    isExist = function()
      return true
    end,
    hasAttribute = function(_, attribute)
      return (options.attributes or {})[attribute] == true
    end,
  }
end

--- A group whose first unit is `unit`.
local function groupOf(name, unit)
  dcs_mocks.addGroup(name, {
    getUnit = function()
      return unit
    end,
    getCoalition = function()
      return unit:getCoalition()
    end,
  })
end

function TestCampaignSitac:test_with_nothing_to_show_the_lists_are_empty()
  local sitac = veafCampaign.stateTable().sitac
  luaunit.assertEquals(sitac.players, {})
  luaunit.assertEquals(sitac.playerStats, {})
  luaunit.assertEquals(sitac.ejectedPilots, {})
  luaunit.assertEquals(sitac.missions, {})
  luaunit.assertEquals(sitac.support, {})
end

function TestCampaignSitac:test_each_player_in_a_slot_is_placed_with_his_side_and_aircraft()
  coalition.getPlayers = function(side)
    if side == coalition.side.BLUE then
      return { flying("A-10C_2", 50000, 3000, { player = "Zip" }) }
    end
    return { flying("MiG-29A", 100000, 6000, { player = "Paluche", side = coalition.side.RED }) }
  end
  local players = veafCampaign.stateTable().sitac.players
  luaunit.assertEquals(#players, 2)
  luaunit.assertEquals(players[1].coalition, "blue")
  luaunit.assertEquals(players[1].unitType, "A-10C_2")
  luaunit.assertEquals(players[1].playerName, "Zip")
  luaunit.assertAlmostEquals(players[1].latitude, 36.5, 1e-9)
  luaunit.assertAlmostEquals(players[1].longitude, 37, 1e-9)
  luaunit.assertEquals(players[1].altitude, 3000)
  luaunit.assertEquals({ players[2].coalition, players[2].playerName }, { "red", "Paluche" })
end

function TestCampaignSitac:test_a_unit_that_cannot_be_read_is_left_out()
  coalition.getPlayers = function(side)
    if side == coalition.side.BLUE then
      local gone = flying("A-10C_2", 0, 0, { player = "Zip" })
      gone.getPoint = function()
        error("the unit no longer exists")
      end
      return { gone, flying("F-16C_50", 0, 0, {}) } -- the second: an AI, with no player name
    end
    return {}
  end
  luaunit.assertEquals(veafCampaign.stateTable().sitac.players, {})
end

function TestCampaignSitac:test_the_ranking_and_the_board_come_from_the_economy()
  veafCampaignEconomy = {
    credits = 10,
    sitacStats = function()
      return { Zip = { Points = 120, Air = 2 } }
    end,
    sitacTasks = function()
      return { { title = "Capture Poti (300 cr.)", description = "", isRunning = true, isEscortMission = false } }
    end,
  }
  local sitac = veafCampaign.stateTable().sitac
  luaunit.assertEquals(sitac.playerStats, { Zip = { Points = 120, Air = 2 } })
  luaunit.assertEquals(sitac.missions[1].title, "Capture Poti (300 cr.)")
end

function TestCampaignSitac:test_a_pilot_on_the_ground_of_the_players_side_is_placed_with_his_lost_credits()
  csar = {
    woundedGroups = {
      ["Downed Pilot #2"] = { side = coalition.side.BLUE, originalUnit = "Zip's Hog", player = "Zip" },
      ["Downed Pilot #1"] = { side = coalition.side.BLUE, originalUnit = "Viper 1-1", desc = "AI Pilot of Viper 1-1 - F-16C_50" },
      ["Downed Pilot #3"] = { side = coalition.side.RED, originalUnit = "MiG", player = "Paluche" },
    },
  }
  groupOf("Downed Pilot #2", flying("Soldier M4", 50000, 120, {}))
  groupOf("Downed Pilot #1", flying("Soldier M4", 0, 80, {}))
  groupOf("Downed Pilot #3", flying("Soldier M4", 100000, 80, { side = coalition.side.RED }))
  veafCampaignEconomy = { credits = 10, lostAtEjection = { ["Zip's Hog"] = 15 } }
  local pilots = veafCampaign.stateTable().sitac.ejectedPilots
  -- the enemy's pilots are not ours to rescue; in the order of the CSAR groups' names
  luaunit.assertEquals(#pilots, 2)
  luaunit.assertEquals(pilots[1].playerName, "AI Pilot of Viper 1-1 - F-16C_50")
  luaunit.assertEquals(pilots[1].lostCredits, 0)
  luaunit.assertEquals(pilots[2].playerName, "Zip")
  luaunit.assertAlmostEquals(pilots[2].latitude, 36.5, 1e-9)
  luaunit.assertEquals(pilots[2].altitude, 120)
  luaunit.assertEquals(pilots[2].lostCredits, 15)
end

function TestCampaignSitac:test_a_rescued_pilot_leaves_the_list()
  csar = { woundedGroups = { ["Downed Pilot #1"] = { side = coalition.side.BLUE, originalUnit = "Zip's Hog", player = "Zip" } } }
  groupOf("Downed Pilot #1", flying("Soldier M4", 0, 0, {}))
  luaunit.assertEquals(#veafCampaign.stateTable().sitac.ejectedPilots, 1)
  -- picked up: CSAR forgets the group
  csar.woundedGroups = {}
  luaunit.assertEquals(veafCampaign.stateTable().sitac.ejectedPilots, {})
end

function TestCampaignSitac:test_the_support_aircraft_are_placed_with_their_kind_and_frequency()
  veafSupport = {
    setting = function(key)
      return key == "assets" and { "Overlord", "Arco", "Texaco", "Shell", "Magic" } or nil
    end,
  }
  veafCampaignEconomy = { credits = 10, BOOM_TANKERS = { ["KC-135"] = true }, BASKET_TANKERS = { ["KC135MPRS"] = true } }
  groupOf("Overlord", flying("E-3A", 50000, 9000, { attributes = { AWACS = true } }))
  groupOf("Arco", flying("KC-135", 0, 7000, { attributes = { Tankers = true } }))
  groupOf("Texaco", flying("KC135MPRS", 0, 6000, { attributes = { Tankers = true } }))
  groupOf("Magic", flying("A-50", 0, 9000, { side = coalition.side.RED, attributes = { AWACS = true } }))
  veaf.getTankerData = function(name)
    return ({
      Overlord = { tankerFrequency = 251 },
      Arco = { tankerFrequency = 252.5, tankerTacanChannel = 51, tankerTacanMode = "Y" },
    })[name] or {}
  end
  local support = veafCampaign.stateTable().sitac.support
  -- Shell is dead, and the enemy's AWACS is no business of the players' map
  luaunit.assertEquals(#support, 4)
  luaunit.assertEquals(support[1].name, "Overlord")
  luaunit.assertEquals(support[1].kind, "awacs")
  luaunit.assertEquals(support[1].side, "blue")
  luaunit.assertAlmostEquals(support[1].latitude, 36.5, 1e-9)
  luaunit.assertEquals(support[1].altitude, 9000)
  luaunit.assertEquals(support[1].frequency, 251)
  luaunit.assertNil(support[1].tacan)
  luaunit.assertTrue(support[1].alive)
  luaunit.assertEquals({ support[2].name, support[2].kind, support[2].tacan }, { "Arco", "tanker_boom", "51Y" })
  luaunit.assertEquals({ support[3].name, support[3].kind }, { "Texaco", "tanker_basket" })
  luaunit.assertEquals(support[4], { name = "Shell", alive = false })
end

--- The sorted latitudes of a front segment's two ends: with the test's projection, a vertical bisector is a latitude.
local function segmentLatitudes(segment)
  local lats = { segment[1][1], segment[2][1] }
  table.sort(lats)
  return lats
end

function TestCampaignSitac:test_the_front_is_the_edges_between_cells_of_different_owners()
  local sitac = veafCampaign.stateTable().sitac
  -- blue | red | neutral | red, a zone every 50 km: three borders, midway between the zones
  luaunit.assertEquals(#sitac.front, 3)
  local latitudes = {}
  for _, segment in ipairs(sitac.front) do
    local lats = segmentLatitudes(segment)
    -- a border is a straight line: both ends on the same bisector
    luaunit.assertAlmostEquals(lats[1], lats[2], 1e-9)
    table.insert(latitudes, lats[1])
  end
  table.sort(latitudes)
  luaunit.assertAlmostEquals(latitudes[1], 36.25, 1e-9)
  luaunit.assertAlmostEquals(latitudes[2], 36.75, 1e-9)
  luaunit.assertAlmostEquals(latitudes[3], 37.25, 1e-9)
end

function TestCampaignSitac:test_a_front_end_is_a_latitude_longitude_pair()
  local segment = veafCampaign.stateTable().sitac.front[1]
  luaunit.assertEquals(#segment, 2)
  for _, point in ipairs(segment) do
    luaunit.assertEquals(#point, 2)
    luaunit.assertIsNumber(point[1])
    luaunit.assertIsNumber(point[2])
  end
end

function TestCampaignSitac:test_there_is_no_front_when_one_owner_holds_every_zone()
  for _, name in ipairs({ "Minakh", "Kafr Naya", "Tal Rifaat", "Anadan" }) do
    veafCampaign.zones[name].entry.owner = "blue"
  end
  luaunit.assertEquals(veafCampaign.stateTable().sitac.front, {})
end

function TestCampaignSitac:test_the_front_follows_a_change_of_owner()
  luaunit.assertEquals(#veafCampaign.stateTable().sitac.front, 3)
  veafCampaign.zones["Kafr Naya"].entry.owner = "blue"
  -- blue blue | neutral | red
  luaunit.assertEquals(#veafCampaign.stateTable().sitac.front, 2)
end

function TestCampaignSitac:test_each_zone_has_its_cell_with_its_owner()
  local territory = veafCampaign.stateTable().sitac.territory
  local owners, names = {}, {}
  for _, cell in ipairs(territory) do
    table.insert(names, cell.zone)
    table.insert(owners, cell.owner)
    luaunit.assertTrue(#cell.polygon >= 3)
    for _, point in ipairs(cell.polygon) do
      luaunit.assertEquals(#point, 2)
    end
  end
  luaunit.assertEquals(names, { "Minakh", "Kafr Naya", "Tal Rifaat", "Anadan" })
  luaunit.assertEquals(owners, { "blue", "red", "neutral", "red" })
end

function TestCampaignSitac:test_a_cell_holds_its_zone_centre()
  local territory = veafCampaign.stateTable().sitac.territory
  local cell = territory[2] -- Kafr Naya, at x = 50 km: from 25 km to 75 km, so 36.25 to 36.75
  local minLat, maxLat = math.huge, -math.huge
  for _, point in ipairs(cell.polygon) do
    minLat, maxLat = math.min(minLat, point[1]), math.max(maxLat, point[1])
  end
  luaunit.assertAlmostEquals(minLat, 36.25, 1e-9)
  luaunit.assertAlmostEquals(maxLat, 36.75, 1e-9)
end

function TestCampaignSitac:test_the_front_and_the_cells_come_from_one_computation()
  veafCampaign.stateTable()
  local calls = 0
  local voronoi = veafCampaign.voronoiCells
  veafCampaign.voronoiCells = function(...)
    calls = calls + 1
    return voronoi(...)
  end
  local ok, err = pcall(veafCampaign.stateTable)
  veafCampaign.voronoiCells = voronoi
  luaunit.assertTrue(ok, tostring(err))
  -- nothing changed since the first call: the cache answers both
  luaunit.assertEquals(calls, 0)
end

function TestCampaignSitac:test_the_borders_say_nothing_of_the_garrisons()
  local sitac = veafCampaign.stateTable().sitac
  local text = veafCampaign.serialize({ front = sitac.front, territory = sitac.territory })
  luaunit.assertNotStrContains(text, "T-72B")
  luaunit.assertNotStrContains(text, "garrison")
end

-- ---------------------------------------------------------------------------
-- FEAT-CAMPAIGN-SITAC-ROUTES: the bullseye and the support aircraft's planned routes
-- ---------------------------------------------------------------------------

--- A Mission Editor waypoint (`y` is the runtime `z`), carrying an Orbit task when `orbit` is given.
local function waypoint(x, y, alt, speed, orbit)
  local point = { x = x, y = y, alt = alt, speed = speed }
  if orbit then
    point.task = { id = "ComboTask", params = { tasks = { { id = "Orbit", params = orbit } } } }
  end
  return point
end

--- Hands the SUPPORT module `names` as its assets, and each of them a group record with these route points.
local function supportWithRoutes(routes)
  local names = {}
  for name in pairs(routes) do
    table.insert(names, name)
  end
  table.sort(names)
  veafSupport = {
    setting = function(key)
      return key == "assets" and names or nil
    end,
  }
  veaf.getGroupData = function(name)
    return routes[name] and { route = { points = routes[name] } } or nil
  end
end

function TestCampaignSitac:test_the_bullseye_of_each_side_the_mission_declares_is_written_as_lat_lon()
  env.mission = {
    theatre = "Syria",
    coalition = { blue = { bullseye = { x = 50000, y = 20000 } }, red = { bullseye = { x = -10000, y = 30000 } } },
  }
  local bullseye = veafCampaign.stateTable().sitac.bullseye
  -- the mission table's `y` is the runtime `z`: it is the longitude's axis
  luaunit.assertAlmostEquals(bullseye.blue.latitude, 36.5, 1e-9)
  luaunit.assertAlmostEquals(bullseye.blue.longitude, 37.2, 1e-9)
  luaunit.assertAlmostEquals(bullseye.red.latitude, 35.9, 1e-9)
  luaunit.assertAlmostEquals(bullseye.red.longitude, 37.3, 1e-9)
end

function TestCampaignSitac:test_a_side_with_no_bullseye_is_left_out()
  luaunit.assertEquals(veafCampaign.stateTable().sitac.bullseye, {})
  env.mission = { theatre = "Syria", coalition = { blue = { bullseye = { x = 0, y = 0 } }, red = {} } }
  local bullseye = veafCampaign.stateTable().sitac.bullseye
  luaunit.assertNotNil(bullseye.blue)
  luaunit.assertNil(bullseye.red)
end

function TestCampaignSitac:test_a_tanker_carries_its_route_and_its_race_track()
  supportWithRoutes({
    Arco = {
      waypoint(0, 0, 3000, 150),
      waypoint(10000, 20000, 7000, 200, { pattern = "Race-Track", altitude = 7620, speed = 210 }),
      waypoint(10000, 60000, 7000, 200),
      waypoint(0, 80000, 3000, 150),
    },
  })
  veafCampaignEconomy = { BOOM_TANKERS = { ["KC-135"] = true }, BASKET_TANKERS = {} }
  groupOf("Arco", flying("KC-135", 0, 7000, { attributes = { Tankers = true } }))
  local arco = veafCampaign.stateTable().sitac.support[1]
  luaunit.assertEquals(#arco.route, 4)
  luaunit.assertAlmostEquals(arco.route[2].latitude, 36.1, 1e-9)
  luaunit.assertAlmostEquals(arco.route[2].longitude, 37.2, 1e-9)
  luaunit.assertEquals({ arco.route[2].altitude, arco.route[2].speed }, { 7000, 200 })
  luaunit.assertEquals(arco.orbit.pattern, "Race-Track")
  luaunit.assertEquals({ arco.orbit.altitude, arco.orbit.speed }, { 7620, 210 })
  -- a race-track flies from the waypoint carrying the task to the next one
  luaunit.assertEquals(#arco.orbit.points, 2)
  luaunit.assertAlmostEquals(arco.orbit.points[1].longitude, 37.2, 1e-9)
  luaunit.assertAlmostEquals(arco.orbit.points[2].longitude, 37.6, 1e-9)
end

function TestCampaignSitac:test_an_awacs_circle_is_one_point()
  supportWithRoutes({
    Overlord = {
      waypoint(0, 0, 5000, 150),
      waypoint(10000, 20000, 9000, 180, { pattern = "Circle", altitude = 9000, speed = 180 }),
      waypoint(0, 80000, 5000, 150),
    },
  })
  groupOf("Overlord", flying("E-3A", 50000, 9000, { attributes = { AWACS = true } }))
  local overlord = veafCampaign.stateTable().sitac.support[1]
  luaunit.assertEquals(overlord.orbit.pattern, "Circle")
  luaunit.assertEquals(#overlord.orbit.points, 1)
  luaunit.assertAlmostEquals(overlord.orbit.points[1].latitude, 36.1, 1e-9)
  luaunit.assertEquals(#overlord.route, 3)
end

function TestCampaignSitac:test_a_route_with_no_orbit_has_no_orbit_block()
  supportWithRoutes({ Arco = { waypoint(0, 0, 3000, 150), waypoint(10000, 20000, 3000, 150) } })
  groupOf("Arco", flying("KC-135", 0, 7000, { attributes = { Tankers = true } }))
  local arco = veafCampaign.stateTable().sitac.support[1]
  luaunit.assertEquals(#arco.route, 2)
  luaunit.assertNil(arco.orbit)
end

function TestCampaignSitac:test_a_mission_with_no_route_for_the_asset_writes_neither()
  supportWithRoutes({})
  veafSupport.setting = function(key)
    return key == "assets" and { "Arco" } or nil
  end
  groupOf("Arco", flying("KC-135", 0, 7000, { attributes = { Tankers = true } }))
  local arco = veafCampaign.stateTable().sitac.support[1]
  luaunit.assertEquals(arco.name, "Arco")
  luaunit.assertNil(arco.route)
  luaunit.assertNil(arco.orbit)
end

--- FIX-CAMPAIGN-SITAC-SUPPORT-ORBIT: a tanker moved by the SUPPORT module or by a player's marker flies the orbit
--- `veafMove.moveTanker` recorded, not its Mission Editor one; the route leading to the old orbit is left out.
local function arcoMovedTo(orbits)
  supportWithRoutes({
    Arco = {
      waypoint(0, 0, 3000, 150),
      waypoint(10000, 20000, 7000, 200, { pattern = "Race-Track", altitude = 7620, speed = 210 }),
      waypoint(10000, 60000, 7000, 200),
    },
  })
  veafMove = { orbits = orbits }
  groupOf("Arco", flying("KC-135", 0, 7000, { attributes = { Tankers = true } }))
  return veafCampaign.stateTable().sitac.support[1]
end

function TestCampaignSitac:test_a_moved_tanker_carries_the_orbit_it_was_given_and_no_route()
  local arco = arcoMovedTo({
    Arco = {
      pattern = "Race-Track",
      altitude = 6000,
      speed = 190,
      points = { { x = 50000, y = 10000, alt = 6000, speed = 190 }, { x = 50000, y = 40000, alt = 6000, speed = 190 } },
    },
  })
  luaunit.assertNil(arco.route)
  luaunit.assertEquals({ arco.orbit.pattern, arco.orbit.altitude, arco.orbit.speed }, { "Race-Track", 6000, 190 })
  luaunit.assertEquals(#arco.orbit.points, 2)
  luaunit.assertAlmostEquals(arco.orbit.points[1].latitude, 36.5, 1e-9)
  luaunit.assertAlmostEquals(arco.orbit.points[1].longitude, 37.1, 1e-9)
  luaunit.assertAlmostEquals(arco.orbit.points[2].longitude, 37.4, 1e-9)
  luaunit.assertEquals({ arco.orbit.points[2].altitude, arco.orbit.points[2].speed }, { 6000, 190 })
end

function TestCampaignSitac:test_a_tanker_never_moved_keeps_its_mission_editor_orbit_and_route()
  local arco = arcoMovedTo({ Somebody = { pattern = "Circle", points = { { x = 0, y = 0 } } } })
  luaunit.assertEquals(#arco.route, 3)
  luaunit.assertEquals({ arco.orbit.altitude, arco.orbit.speed }, { 7620, 210 })
  luaunit.assertAlmostEquals(arco.orbit.points[1].longitude, 37.2, 1e-9)
end

function TestCampaignSitac:test_a_tanker_whose_record_was_cleared_is_back_on_its_mission_editor_orbit()
  local orbits = { Arco = { pattern = "Circle", altitude = 6000, speed = 190, points = { { x = 0, y = 0 } } } }
  luaunit.assertNil(arcoMovedTo(orbits).route)
  -- respawned: `veafSupport.onBirth` clears the record
  orbits.Arco = nil
  local arco = veafCampaign.stateTable().sitac.support[1]
  luaunit.assertEquals(#arco.route, 3)
  luaunit.assertEquals(arco.orbit.pattern, "Race-Track")
  luaunit.assertAlmostEquals(arco.orbit.points[1].longitude, 37.2, 1e-9)
end

function TestCampaignSitac:test_a_support_that_is_gone_carries_no_route()
  supportWithRoutes({ Shell = { waypoint(0, 0, 3000, 150), waypoint(10000, 20000, 3000, 150) } })
  luaunit.assertEquals(veafCampaign.stateTable().sitac.support, { { name = "Shell", alive = false } })
end

function TestCampaignSitac:test_the_route_is_read_once_and_capped()
  local points = {}
  for i = 1, 100 do
    table.insert(points, waypoint(i * 1000, 0, 3000, 150))
  end
  supportWithRoutes({ Arco = points })
  -- the tanker's radio is read from its group data on every save too: only the route's reads are counted
  veaf.getTankerData = function()
    return {}
  end
  local reads = 0
  local read = veaf.getGroupData
  veaf.getGroupData = function(name)
    reads = reads + 1
    return read(name)
  end
  groupOf("Arco", flying("KC-135", 0, 7000, { attributes = { Tankers = true } }))
  luaunit.assertEquals(#veafCampaign.stateTable().sitac.support[1].route, veafCampaign.SITAC_MAX_ROUTE_POINTS)
  veafCampaign.stateTable()
  luaunit.assertEquals(reads, 1)
end

-- ---------------------------------------------------------------------------
-- A unit's family on the map (FEAT-CAMPAIGN-SITAC-UNIT-ICONS 01)
-- ---------------------------------------------------------------------------

--- One type of each family, read from the DCS unit database the mission ships (measured 2026-12-08).
function TestCampaignSitac:test_every_family_is_read_from_the_dcs_attributes()
  local expected = {
    -- missiles: a launcher, a radar, a command post, a missile-and-gun vehicle, a MANPADS soldier
    ["Hawk ln"] = "sam",
    ["Hawk sr"] = "sam",
    ["S-300PS 54K6 cp"] = "sam",
    ["2S6 Tunguska"] = "sam",
    ["Soldier stinger"] = "sam",
    -- guns: a towed gun, a self-propelled gun that carries a radar
    ["ZU-23 Emplacement"] = "aaa",
    ["ZSU-23-4 Shilka"] = "aaa",
    ["Gepard"] = "aaa",
    ["T-72B"] = "heavy_armor",
    ["Merkava_Mk4"] = "heavy_armor",
    -- an IFV, an APC, an armed light vehicle, a truck
    ["BMP-2"] = "light_vehicle",
    ["BTR-80"] = "light_vehicle",
    ["M1043 HMMWV Armament"] = "light_vehicle",
    ["Ural-375"] = "light_vehicle",
    ["Soldier M4"] = "infantry",
    -- artillery, an early-warning radar, a locomotive, a type the database does not know
    ["M-109"] = "other",
    ["1L13 EWR"] = "other",
    ["Locomotive"] = "other",
    ["no such type"] = "other",
  }
  for typeName, role in pairs(expected) do
    luaunit.assertEquals(veafCampaign.unitRole(typeName), role, typeName)
  end
  -- a record with no type must not stop the save
  luaunit.assertEquals(veafCampaign.unitRole(nil), "other")
end

function TestCampaignSitac:test_a_type_s_family_is_read_once()
  luaunit.assertEquals(veafCampaign.unitRole("BMP-1"), "light_vehicle")
  local saved = dcsUnits.DcsUnitsDatabase["BMP-1"]
  dcsUnits.DcsUnitsDatabase["BMP-1"] = nil
  local role = veafCampaign.unitRole("BMP-1")
  dcsUnits.DcsUnitsDatabase["BMP-1"] = saved
  luaunit.assertEquals(role, "light_vehicle")
end

function TestCampaignSitac:test_a_sitac_unit_carries_its_family()
  for _, unit in ipairs(veafCampaign.stateTable().sitac.units) do
    luaunit.assertEquals(unit.role, veafCampaign.unitRole(unit.type), unit.type)
  end
  luaunit.assertEquals(veafCampaign.sitacUnitOf({ x = 10, z = 20, type = "T-72B" }).role, "heavy_armor")
end

-- FEAT-CAMPAIGN-SITAC-ELEVATION 01: the terrain elevation, in metres, of every place on the ground

--- A terrain that tells the northing from the easting: `x + 2 * y` metres above sea level, plus 0.4 m that the block
--- rounds off. Records each vec2 it is asked for.
local function slopedTerrain()
  local asked = {}
  land.getHeight = function(vec2)
    table.insert(asked, vec2)
    return vec2.x + 2 * vec2.y + 0.4
  end
  return asked
end

function TestCampaignSitac:test_a_ground_unit_carries_the_terrain_elevation_at_its_place()
  slopedTerrain()
  -- x = 10 north, z = 20 east: land.getHeight takes the easting as y
  luaunit.assertEquals(veafCampaign.sitacUnitOf({ x = 10, z = 20, kind = "garrison", type = "T-72B" }).elevation, 50)
  for _, unit in ipairs(sitacUnits(veafCampaign.stateTable().sitac, "garrison")) do
    luaunit.assertNotNil(unit.elevation, unit.type)
  end
end

function TestCampaignSitac:test_an_aircraft_carries_its_altitude_and_no_elevation()
  slopedTerrain()
  local unit = veafCampaign.sitacUnitOf({ x = 10, z = 20, kind = "aircraft", type = "MiG-29A", altitude = 3000 })
  luaunit.assertEquals(unit.altitude, 3000)
  luaunit.assertNil(unit.elevation)
end

function TestCampaignSitac:test_every_aircraft_of_the_save_carries_its_pressure_altitude()
  -- FEAT-CAMPAIGN-SITAC-WEAPONS 06: the pressure where it flies, each at its own point
  local saved, asked = atmosphere, {}
  atmosphere = {
    getTemperatureAndPressure = function(point)
      asked[point.y] = point
      return 268, 69682 -- 10,000 ft in the standard atmosphere
    end,
  }
  coalition.getPlayers = function(side)
    return side == coalition.side.BLUE and { flying("A-10C_2", 50000, 3000, { player = "Zip" }) } or {}
  end
  veafSupport = {
    setting = function(key)
      return key == "assets" and { "Overlord" } or nil
    end,
  }
  groupOf("Overlord", flying("E-3A", 50000, 9000, { attributes = { AWACS = true } }))
  groupOf("Downed Pilot #1", flying("Soldier M4", 50000, 120, {}))
  csar = { woundedGroups = { ["Downed Pilot #1"] = { side = coalition.side.BLUE, originalUnit = "Zip's Hog", player = "Zip" } } }
  local sitac = veafCampaign.stateTable().sitac
  local enemy = veafCampaign.sitacUnitOf({ x = 10, z = 20, kind = "aircraft", type = "MiG-29A", altitude = 3100 })
  local truck = veafCampaign.sitacUnitOf({ x = 10, z = 20, kind = "garrison", type = "T-72B" })
  atmosphere = saved
  for _, entry in ipairs({ sitac.players[1], sitac.support[1], enemy }) do
    luaunit.assertAlmostEquals(entry.pressure_altitude, 3048, 10)
  end
  luaunit.assertEquals({ asked[3100].x, asked[3100].z, asked[9000].x }, { 10, 20, 50000 })
  luaunit.assertNil(sitac.ejectedPilots[1].pressure_altitude)
  luaunit.assertNil(truck.pressure_altitude)
end

function TestCampaignSitac:test_a_zone_carries_the_terrain_elevation_at_its_centre_read_once()
  local asked = slopedTerrain()
  local zone = sitacZone(veafCampaign.stateTable().sitac, "Kafr Naya")
  local centre = veafCampaign.zones["Kafr Naya"]:getCenter()
  luaunit.assertEquals(zone.elevation, math.floor(centre.x + 2 * centre.z + 0.5))
  local first = #asked
  veafCampaign.stateTable()
  -- a zone does not move: the second block asks the terrain for the units only, never the zones again
  local again = 0
  for index = first + 1, #asked do
    if asked[index].x == centre.x and asked[index].y == centre.z then
      again = again + 1
    end
  end
  luaunit.assertEquals(again, 0)
end

function TestCampaignSitac:test_an_ejected_pilot_carries_the_elevation_under_him_and_his_altitude()
  slopedTerrain()
  csar = { woundedGroups = { ["Downed Pilot #1"] = { side = coalition.side.BLUE, originalUnit = "Zip's Hog", player = "Zip" } } }
  groupOf("Downed Pilot #1", flying("Soldier M4", 50000, 120, {}))
  local pilot = veafCampaign.stateTable().sitac.ejectedPilots[1]
  luaunit.assertEquals(pilot.altitude, 120)
  luaunit.assertEquals(pilot.elevation, 50000)
end

os.exit(luaunit.LuaUnit.run())
