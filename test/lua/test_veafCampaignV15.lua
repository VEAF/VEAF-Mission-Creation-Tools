--- Tests for the V1.5 of the persistent campaign (FEAT-DYNAMIC-CAMPAIGN tickets 11 to 18): factories and
--- depots, resources and production, the supply network, paid spawns, sappers, warehouse stocks, strategic
--- bombers and territory cells.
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
dofile(src .. "/veafNamedPoints.lua")
veafAircraftSpawn = { roles = {} }
dofile(src .. "/veafLive.lua")
dofile(src .. "/veafCampaign.lua")
dofile(src .. "/veafCampaignOps.lua")
dofile(src .. "/veafCampaignEconomy.lua")
dofile(src .. "/veafCampaignLogistics.lua")

local BLUE, RED = coalition.side.BLUE, coalition.side.RED

-- ---------------------------------------------------------------------------
-- Helpers
-- ---------------------------------------------------------------------------

local function garrison(name, dead)
  local units = {}
  for index, typeName in ipairs({ "T-72B", "BMP-2", "Ural-375" }) do
    table.insert(units, { type = typeName, x = 10 * index, z = 20, heading = 0, alive = true })
  end
  for _, index in ipairs(dead or {}) do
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

local AIRCRAFT = { type = "MiG-29A", count = 2, payload = { pylons = {} } }
local BOMBER = { type = "Tu-22M3", count = 1, payload = { pylons = {} } }

--- Kobuleti (blue airfield) — Poti (blue) — Senaki (red airfield) — Zugdidi (red) — Tkvarcheli (red factory),
--- 50 km apart along x; Gali (red depot) between Zugdidi and Tkvarcheli is added by the network tests.
local function data(dynamic)
  dynamic = dynamic or {}
  dynamic.air = dynamic.air or {}
  dynamic.air.red = dynamic.air.red or { cap = AIRCRAFT, cas = AIRCRAFT, sead = AIRCRAFT, bomber = BOMBER }
  dynamic.air.blue = dynamic.air.blue or { cap = AIRCRAFT, bomber = BOMBER }
  return {
    format_version = 1,
    campaign = "V15",
    mission = 1,
    persistent = true,
    player_side = "blue",
    dynamic = dynamic,
    zones = {
      zone("Kobuleti", "blue", 0, { airbase = "Kobuleti" }),
      zone("Poti", "blue", 50000),
      zone("Senaki", "red", 100000, { airbase = "Senaki-Kolkhi" }),
      zone("Zugdidi", "red", 150000),
      zone("Tkvarcheli", "red", 200000, { kind = "factory" }),
    },
    connections = {
      { "Kobuleti", "Poti" },
      { "Poti", "Senaki" },
      { "Senaki", "Zugdidi" },
      { "Zugdidi", "Tkvarcheli" },
    },
    sides = {},
  }
end

--- A file system in memory, as test_veafCampaignPersistent has it.
local function memoryFileSystem(self)
  self.files = {}
  local files = self.files
  local fsIo = {
    open = function(path, mode)
      if mode == "r" then
        local content = files[path]
        if content == nil then
          return nil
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

local function unitAt(point, options)
  options = options or {}
  return {
    isExist = function()
      return true
    end,
    getLife = function()
      return 1
    end,
    getPoint = function()
      return { x = point.x, y = point.y or 0, z = point.z or 0 }
    end,
    inAir = function()
      return options.inAir == true
    end,
    getTypeName = function()
      return options.type or "T-72B"
    end,
    getDesc = function()
      return { category = options.category or Unit.Category.GROUND_UNIT, attributes = options.attributes or {} }
    end,
    getAmmo = function()
      return options.ammo or {}
    end,
    getGroup = function()
      return {
        getID = function()
          return 77
        end,
      }
    end,
  }
end

local function setUpSuite(self)
  dcs_mocks.reset()
  self.saved = {
    fileSystem = veafCampaign.fileSystem,
    getPlayers = coalition.getPlayers,
    callbacks = veafEventHandler.callbacks,
    spawnAirplaneGroup = veafAircraftSpawn.spawnAirplaneGroup,
    spawnHelicopterGroup = veafAircraftSpawn.spawnHelicopterGroup,
    language = veaf.config.language,
    airbase = Airbase.getByName,
    staticByName = StaticObject.getByName,
    troopManager = CTLDTroopManager,
    surface = land.getSurfaceType,
    spawn = veafSpawn,
  }
  veaf.config.language = "en"
  veafEventHandler.callbacks = {}
  land.getSurfaceType = function()
    return land.SurfaceType.LAND
  end
  veafCampaign.fileSystem = function()
    return nil, nil, nil
  end
  coalition.getPlayers = function()
    return {}
  end
  Airbase.getByName = function(name)
    return {
      getID = function()
        return name == "Kobuleti" and 24 or 23
      end,
      getPoint = function()
        return { x = 0, y = 0, z = 0 }
      end,
    }
  end
  self.flights = {}
  local this = self
  veafAircraftSpawn.spawnAirplaneGroup = function(groupData, role, params)
    table.insert(this.flights, { group = groupData, role = role, params = params })
    dcs_mocks.addGroup(groupData.name, {
      getUnits = function()
        return { unitAt({ x = 0 }, { inAir = true }) }
      end,
    })
    return groupData.name
  end
  veafAircraftSpawn.spawnHelicopterGroup = function(groupData)
    return groupData.name
  end
  veafSpawn = {}
  veafCampaign.listeners = {}
  veafCampaign.saveParts = {}
end

local function tearDownSuite(self)
  veafCampaign.fileSystem = self.saved.fileSystem
  coalition.getPlayers = self.saved.getPlayers
  veafEventHandler.callbacks = self.saved.callbacks
  veafAircraftSpawn.spawnAirplaneGroup = self.saved.spawnAirplaneGroup
  veafAircraftSpawn.spawnHelicopterGroup = self.saved.spawnHelicopterGroup
  veaf.config.language = self.saved.language
  Airbase.getByName = self.saved.airbase
  StaticObject.getByName = self.saved.staticByName
  CTLDTroopManager = self.saved.troopManager
  land.getSurfaceType = self.saved.surface
  veafSpawn = self.saved.spawn
  veafCampaign.data = nil
  veafCampaign.listeners = {}
  veafCampaign.saveParts = {}
end

local function start(dynamic, mutate)
  veafCampaign.data = data(dynamic)
  if mutate then
    mutate(veafCampaign.data)
  end
  veafCampaign.initialize()
end

local function staticsNamed(name)
  local found = {}
  for _, call in ipairs(dcs_mocks.staticsAdded) do
    if call.object.name == name then
      table.insert(found, call)
    end
  end
  return found
end

local function messagesContaining(text)
  local found = {}
  for _, message in ipairs(dcs_mocks.messages or {}) do
    for _, value in pairs(message) do
      if type(value) == "string" and string.find(value, text, 1, true) then
        table.insert(found, value)
      end
    end
  end
  return found
end

-- ---------------------------------------------------------------------------
-- Factories (ticket 11)
-- ---------------------------------------------------------------------------
TestCampaignFactory = { setUp = setUpSuite, tearDown = tearDownSuite }

function TestCampaignFactory:test_its_buildings_are_drawn_once_recorded_and_spawned_with_their_shape()
  start()
  local factory = veafCampaign.zones["Tkvarcheli"]
  luaunit.assertEquals(#factory.entry.structures, 3)
  local first = staticsNamed("Tkvarcheli building #1")[1]
  luaunit.assertNotNil(first)
  luaunit.assertEquals(first.object.type, "Workshop A")
  luaunit.assertEquals(first.object.shape_name, "tec_a")
  luaunit.assertEquals(first.countryId, country.id.RUSSIA)
  luaunit.assertEquals(factory.entry.structures[2].x - factory.entry.structures[1].x, veafCampaign.STRUCTURE_SPACING)
  luaunit.assertEquals(factory.entry.structures_side, "red")
  -- a zone of another kind has none
  luaunit.assertNil(veafCampaign.zones["Zugdidi"].entry.structures)
end

function TestCampaignFactory:test_a_building_destroyed_is_recorded_and_counted_on_the_map()
  start()
  local factory = veafCampaign.zones["Tkvarcheli"]
  veafCampaign.onUnitDead({ initiator = { unitName = "Tkvarcheli building #2" } })
  luaunit.assertFalse(factory.entry.structures[2].alive)
  luaunit.assertEquals({ factory:structuresStanding() }, { 2, 3 })
  luaunit.assertStrContains(factory:labelFor("red"), "factory 2/3")
  luaunit.assertTrue(factory:isDamaged())
  luaunit.assertFalse(factory:garrisonDamaged())
  -- the second event DCS sends for the same object changes nothing
  veafCampaign.onUnitDead({ initiator = { unitName = "Tkvarcheli building #2" } })
  luaunit.assertEquals(veafCampaign.counters.structuresLost, 1)
end

function TestCampaignFactory:test_a_captured_factory_works_for_its_new_owner()
  start({ resources = { enabled = false } })
  local factory = veafCampaign.zones["Tkvarcheli"]
  factory.entry.structures[3].alive = false
  factory:becomeNeutral()
  dcs_mocks.staticsAdded = {}
  factory:capturedBy("blue")
  luaunit.assertEquals(factory.entry.structures_side, "blue")
  local standing = staticsNamed("Tkvarcheli building #1")[1]
  luaunit.assertEquals(standing.countryId, country.id.USA)
  luaunit.assertFalse(standing.object.dead)
  luaunit.assertTrue(staticsNamed("Tkvarcheli building #3")[1].object.dead) -- the wreck stays a wreck
end

function TestCampaignFactory:test_a_delivery_rebuilds_a_building_once_the_garrison_is_whole()
  start()
  local factory = veafCampaign.zones["Tkvarcheli"]
  factory.entry.structures[1].alive = false
  factory.entry.structures[1].down_seconds = veafCampaign.setting("factory", "rebuild_seconds")
  factory.entry.garrison = garrison("Tkvarcheli", { 1 })
  luaunit.assertTrue(veafCampaign.deliver(factory, "red", "helicopter"))
  luaunit.assertFalse(factory.entry.structures[1].alive) -- the garrison first
  luaunit.assertTrue(veafCampaign.deliver(factory, "red", "helicopter"))
  luaunit.assertTrue(factory.entry.structures[1].alive)
  luaunit.assertFalse(veafCampaign.deliver(factory, "red", "helicopter")) -- nothing left to bring
end

-- FIX-CAMPAIGN-REBUILD-ANNOUNCE: the enemy hears of a rebuilt factory building, not of a garrison mended
function TestCampaignFactory:test_a_rebuilt_factory_building_is_announced_to_the_enemy_as_intelligence()
  start()
  local factory = veafCampaign.zones["Tkvarcheli"]
  factory.entry.structures[1].alive = false
  factory.entry.structures[1].down_seconds = veafCampaign.setting("factory", "rebuild_seconds")
  dcs_mocks.messages = {}
  luaunit.assertTrue(veafCampaign.deliver(factory, "red", "helicopter"))
  local toEnemy, toRed = {}, {}
  for _, message in ipairs(dcs_mocks.messages) do
    if message.target == BLUE then
      table.insert(toEnemy, message.text)
    elseif message.target == RED then
      table.insert(toRed, message.text)
    end
  end
  luaunit.assertEquals(#toRed, 1, "the side that delivers keeps its own announcement")
  luaunit.assertEquals(#toEnemy, 1)
  luaunit.assertStrContains(toEnemy[1], veaf.t("campaign.speaker.intel"))
  luaunit.assertStrContains(toEnemy[1], veaf.t("campaign.factory_rebuilt_enemy", veafCampaign.zoneTitle("Tkvarcheli"), 3, 3))
end

function TestCampaignFactory:test_a_garrison_mended_alone_tells_the_enemy_nothing()
  start()
  local factory = veafCampaign.zones["Tkvarcheli"]
  factory.entry.garrison = garrison("Tkvarcheli", { 1 })
  dcs_mocks.messages = {}
  luaunit.assertTrue(veafCampaign.deliver(factory, "red", "helicopter"))
  for _, message in ipairs(dcs_mocks.messages) do
    luaunit.assertNotEquals(message.target, BLUE)
  end
  luaunit.assertEquals(#dcs_mocks.messagesContaining(veafCampaign.zoneTitle("Tkvarcheli")), 1)
end

-- FEAT-CAMPAIGN-SUPPLY-STAGING 03: a destroyed building stays destroyed at least `factory.rebuild_seconds`
function TestCampaignFactory:test_a_building_destroyed_starts_its_count_and_the_setting_defaults_to_30_minutes()
  start()
  local factory = veafCampaign.zones["Tkvarcheli"]
  luaunit.assertEquals(veafCampaign.setting("factory", "rebuild_seconds"), 1800)
  factory:onStructureLost(2)
  luaunit.assertEquals(factory.entry.structures[2].down_seconds, 0)
  factory:followFactory(600)
  factory:followFactory(600)
  luaunit.assertEquals(factory.entry.structures[2].down_seconds, 1200)
  luaunit.assertNil(factory.entry.structures[1].down_seconds, "a standing building counts nothing")
end

function TestCampaignFactory:test_a_helicopter_that_lands_early_supplies_the_garrison_and_rebuilds_nothing()
  start()
  local factory = veafCampaign.zones["Tkvarcheli"]
  factory:onStructureLost(1)
  factory.lastLossAt = nil -- the quiet period is another rule
  factory:followFactory(1799)
  luaunit.assertFalse(veafCampaign.deliver(factory, "red", "helicopter"), "nothing to bring back, no building ready")
  luaunit.assertFalse(factory.entry.structures[1].alive)
  factory.entry.garrison = garrison("Tkvarcheli", { 1 })
  luaunit.assertTrue(veafCampaign.deliver(factory, "red", "helicopter"), "the garrison comes back")
  luaunit.assertFalse(factory.entry.structures[1].alive)
end

function TestCampaignFactory:test_after_the_delay_one_building_is_rebuilt_per_delivery()
  start()
  local factory = veafCampaign.zones["Tkvarcheli"]
  factory:onStructureLost(1)
  factory:onStructureLost(3)
  factory.lastLossAt = nil -- the quiet period is another rule
  factory:followFactory(1800)
  luaunit.assertTrue(veafCampaign.deliver(factory, "red", "helicopter"))
  luaunit.assertTrue(factory.entry.structures[1].alive)
  luaunit.assertFalse(factory.entry.structures[3].alive, "one building per delivery")
  luaunit.assertNil(factory.entry.structures[1].down_seconds)
  luaunit.assertTrue(veafCampaign.deliver(factory, "red", "helicopter"))
  luaunit.assertTrue(factory.entry.structures[3].alive)
end

function TestCampaignFactory:test_the_count_survives_the_save_and_does_not_run_while_the_mission_does_not()
  memoryFileSystem(self)
  start()
  local factory = veafCampaign.zones["Tkvarcheli"]
  factory:onStructureLost(2)
  factory:followFactory(1700)
  luaunit.assertTrue(veafCampaign.writeState())
  start()
  luaunit.assertEquals(veafCampaign.zones["Tkvarcheli"].entry.structures[2].down_seconds, 1700)
  luaunit.assertFalse(veafCampaign.zones["Tkvarcheli"]:hasBuildingToRebuild())
  veafCampaign.zones["Tkvarcheli"]:followFactory(100)
  luaunit.assertTrue(veafCampaign.zones["Tkvarcheli"]:hasBuildingToRebuild())
end

function TestCampaignFactory:test_the_zone_s_buildings_still_in_their_delay_are_no_repair_to_fly()
  start()
  local factory = veafCampaign.zones["Tkvarcheli"]
  factory:onStructureLost(1)
  luaunit.assertTrue(factory:isDamaged())
  luaunit.assertFalse(factory:isRepairable(), "only buildings in their delay")
  factory:followFactory(1800)
  luaunit.assertTrue(factory:isRepairable())
  factory.entry.structures[1].alive = true
  factory.entry.garrison = garrison("Tkvarcheli", { 1 })
  luaunit.assertTrue(factory:isRepairable(), "a garrison unit is always one")
end

function TestCampaignFactory:test_a_capture_restarts_the_counters()
  start({ resources = { enabled = false } })
  local factory = veafCampaign.zones["Tkvarcheli"]
  factory:onStructureLost(3)
  factory:followFactory(1800)
  factory:becomeNeutral()
  factory:capturedBy("blue")
  luaunit.assertEquals(factory.entry.structures[3].down_seconds, 0)
  luaunit.assertFalse(factory:hasBuildingToRebuild(), "a captor does not rebuild at once a factory taken in ruins")
end

function TestCampaignFactory:test_its_buildings_survive_the_save()
  memoryFileSystem(self)
  start()
  veafCampaign.zones["Tkvarcheli"].entry.structures[2].alive = false
  local x = veafCampaign.zones["Tkvarcheli"].entry.structures[1].x
  luaunit.assertTrue(veafCampaign.writeState())
  start()
  local factory = veafCampaign.zones["Tkvarcheli"]
  luaunit.assertEquals(factory.entry.structures[1].x, x)
  luaunit.assertFalse(factory.entry.structures[2].alive)
end

-- ---------------------------------------------------------------------------
-- Resources and production (ticket 12)
-- ---------------------------------------------------------------------------
TestCampaignResources = { setUp = setUpSuite, tearDown = tearDownSuite }

function TestCampaignResources:test_a_unit_is_priced_by_what_it_is()
  start()
  luaunit.assertEquals(veafCampaign.unitPrice("Soldier AK"), 1)
  luaunit.assertEquals(veafCampaign.unitPrice("Ural-375"), 2)
  luaunit.assertEquals(veafCampaign.unitPrice("BMP-2"), 4)
  luaunit.assertEquals(veafCampaign.unitPrice("T-72B"), 6)
  luaunit.assertEquals(veafCampaign.unitPrice("ZSU-23-4 Shilka"), 8)
  luaunit.assertEquals(veafCampaign.unitPrice("Strela-10M3"), 25)
  luaunit.assertEquals(veafCampaign.unitPrice("SA-11 Buk LN 9A310M1"), 40)
  -- FIX-CAMPAIGN-THIRD-SERVER-FLIGHT 10: a lost Tor was worth about a BMP, and one SEAD sortie 25 of them
  luaunit.assertEquals(veafCampaign.unitPrice("Tor 9A331"), 25)
  luaunit.assertEquals(veafCampaign.unitPrice("Mi-8MT"), 15)
  luaunit.assertEquals(veafCampaign.unitPrice("MiG-29A"), 30)
  luaunit.assertEquals(veafCampaign.unitPrice("Tu-22M3"), 100)
  luaunit.assertEquals(veafCampaign.unitPrice("not a unit"), 5)
end

-- FIX-CAMPAIGN-ECONOMY-BALANCE 05: a SAM launcher (`SAM LL`) and a command post (`SAM CC`) priced as guns made a
-- Patriot battery cost less than a Hawk
function TestCampaignResources:test_a_sam_launcher_and_a_command_post_are_not_guns()
  start()
  luaunit.assertEquals(veafCampaign.unitPrice("Kub 2P25 ln"), veafCampaign.UNIT_PRICES.sam_launcher)
  luaunit.assertEquals(veafCampaign.unitPrice("S-300PS 54K6 cp"), veafCampaign.UNIT_PRICES.sam_command)
  luaunit.assertEquals(veafCampaign.unitPrice("Patriot ECS"), veafCampaign.UNIT_PRICES.sam_command)
  -- red's short-range air defence and its guns keep their price
  luaunit.assertEquals(veafCampaign.unitPrice("Strela-10M3"), 25)
  luaunit.assertEquals(veafCampaign.unitPrice("Tor 9A331"), 25)
  luaunit.assertEquals(veafCampaign.unitPrice("ZSU-23-4 Shilka"), 8)
end

function TestCampaignResources:test_the_sam_system_elements_have_a_price_of_their_type()
  start()
  for typeName, price in pairs(veafCampaign.TYPE_PRICES) do
    luaunit.assertEquals(veafCampaign.unitPrice(typeName), price, typeName)
    luaunit.assertNotNil(veafUnits.findDcsUnit(typeName), typeName .. " is a DCS type")
  end
  luaunit.assertEquals(veafCampaign.unitPrice("Patriot ln"), veafCampaign.TYPE_PRICES["Patriot ln"])
  -- a campaign's resources.prices still wins
  veafCampaign.data.dynamic.resources = { prices = { ["Patriot ln"] = 3 } }
  luaunit.assertEquals(veafCampaign.unitPrice("Patriot ln"), 3)
end

function TestCampaignResources:test_a_price_set_by_type_wins()
  start({ resources = { prices = { ["T-72B"] = 9 } } })
  luaunit.assertEquals(veafCampaign.unitPrice("T-72B"), 9)
  luaunit.assertEquals(veafCampaign.unitsPrice({ "T-72B", { type = "Ural-375" } }), 11)
end

function TestCampaignResources:test_the_production_is_the_background_plus_the_factories_by_their_buildings_standing()
  start()
  luaunit.assertEquals(veafCampaignLogistics.productionPerHour("blue"), 60)
  luaunit.assertEquals(veafCampaignLogistics.productionPerHour("red"), 240)
  veafCampaign.zones["Tkvarcheli"].entry.structures[1].alive = false
  luaunit.assertEquals(veafCampaignLogistics.productionPerHour("red"), 180)
  local before = veafCampaignLogistics.stock("red")
  veafCampaignLogistics.produce(1800)
  luaunit.assertAlmostEquals(veafCampaignLogistics.stock("red") - before, 90, 0.001)
end

-- FEAT-CAMPAIGN-CHAINED-MISSIONS 04: the national economy gives each side its own start and background
function TestCampaignResources:test_a_side_can_start_with_its_own_stock_and_background()
  start({ resources = { start = { blue = 800, red = 300 }, background_per_hour = { blue = 50, red = 20 } } })
  luaunit.assertEquals(veafCampaignLogistics.stock("blue"), 800)
  luaunit.assertEquals(veafCampaignLogistics.stock("red"), 300)
  luaunit.assertEquals(veafCampaignLogistics.productionPerHour("blue"), 50)
  luaunit.assertEquals(veafCampaignLogistics.productionPerHour("red"), 200)
end

function TestCampaignResources:test_a_side_the_table_leaves_out_has_the_default()
  start({ resources = { start = { red = 300 }, background_per_hour = { red = 20 } } })
  luaunit.assertEquals(veafCampaignLogistics.stock("blue"), 1000)
  luaunit.assertEquals(veafCampaignLogistics.productionPerHour("blue"), 60)
end

function TestCampaignResources:test_a_number_still_serves_both_sides()
  start({ resources = { start = 400, background_per_hour = 10 } })
  luaunit.assertEquals(veafCampaignLogistics.stock("blue"), 400)
  luaunit.assertEquals(veafCampaignLogistics.stock("red"), 400)
  luaunit.assertEquals(veafCampaignLogistics.productionPerHour("blue"), 10)
end

function TestCampaignResources:test_a_sortie_keeps_the_reserve_an_essential_spending_goes_to_zero()
  start()
  veafCampaignLogistics.stocks.red = 160
  luaunit.assertTrue(veafCampaignLogistics.canPay("red", 60))
  luaunit.assertFalse(veafCampaignLogistics.canPay("red", 61))
  luaunit.assertTrue(veafCampaignLogistics.canPay("red", 160, "essential"))
  luaunit.assertFalse(veafCampaignLogistics.pay("red", 161, "essential"))
  luaunit.assertEquals(veafCampaignLogistics.stock("red"), 160) -- refused, nothing taken
  luaunit.assertTrue(veafCampaignLogistics.pay("red", 500, "partial"))
  luaunit.assertEquals(veafCampaignLogistics.stock("red"), 0)
end

function TestCampaignResources:test_the_enemy_cap_is_paid_and_grounded_when_it_cannot_be()
  start()
  veafCampaignLogistics.airStocks.red = 159
  veafCampaignOps.maintainCaps("red")
  luaunit.assertEquals(#self.flights, 0)
  luaunit.assertEquals(veafCampaignOps.counters.unpaid, 1)
  veafCampaignLogistics.airStocks.red = 200
  veafCampaignOps.maintainCaps("red")
  luaunit.assertEquals(#self.flights, 1)
  luaunit.assertEquals(veafCampaignLogistics.stock("red", "air"), 140) -- two MiG-29 at 30
end

--- Airbases as DCS gives them, with runways of `length` metres and no free stand: a flight starts on the runway.
local function airfieldsWithRunway(length)
  veafCampaignOps.runwayLengths = {} -- measured once per airfield: other runways, another measurement
  Airbase.getByName = function(name)
    return {
      getID = function()
        return name == "Kobuleti" and 24 or 23
      end,
      getPoint = function()
        return { x = 0, y = 0, z = 0 }
      end,
      getRunways = function()
        return { { length = length } }
      end,
      getParking = function()
        return {}
      end,
    }
  end
end

-- FIX-CAMPAIGN-SECOND-SERVER-FLIGHT 01: no red aeroplane sent from Taftanaz took off all evening
function TestCampaignResources:test_no_aeroplane_leaves_a_field_whose_runway_is_too_short()
  start({ min_runway_length = 1500 })
  local senaki = veafCampaign.zones["Senaki"]
  airfieldsWithRunway(2400)
  local allowed = veafCampaignOps.canTakeOffFrom("red", senaki)
  luaunit.assertTrue(allowed)
  airfieldsWithRunway(1000)
  luaunit.assertFalse(veafCampaignOps.canTakeOffFrom("red", senaki))
end

-- CHORE-CAMPAIGN-FOLLOWUPS-2026-12-14 01: at a field with several runways, getRunways() gives element k the length
-- of runway ceil(k / 2), so the longest runway's may never be given. Ben Gurion (Syria) as DCS gives it, captured
-- 2026-12-14: its elements say 2588, 2588 and 2696 m; the spawn points at the ends of its 08/26 are 2973 m apart.
function TestCampaignResources:test_the_longest_runway_is_measured_between_its_spawn_points()
  start()
  local senaki = veafCampaign.zones["Senaki"]
  local function element(course, length, x, z)
    return { course = course, length = length, position = { x = x, y = 26, z = z } }
  end
  local runways = {
    element(-2.1608216762543, 2588.0436399044, -331339.375, -106248.296875),
    element(2.6016709804535, 2588.0436399044, -331262.1875, -105231.921875),
    element(1.7093578577042, 2696.3460020007, -330234.09375, -106307.4921875),
  }
  local spawns = {
    { -332418.59375, -105924.96875 },
    { -330439.40625, -107779.734375 },
    { -332059.34375, -105173.0625 },
    { -330028.78125, -104835.25 },
    { -330105.8125, -104538.8671875 },
    { -330619.40625, -107323.53125 },
  }
  local parking = {}
  for _, spawn in ipairs(spawns) do
    table.insert(parking, { Term_Type = 16, vTerminalPos = { x = spawn[1], y = 26, z = spawn[2] } })
  end
  table.insert(parking, { Term_Type = 72, vTerminalPos = { x = -331000, y = 26, z = -106000 } })
  local parkingCalls = 0
  Airbase.getByName = function()
    return {
      getRunways = function()
        return runways
      end,
      getParking = function()
        parkingCalls = parkingCalls + 1
        return parking
      end,
    }
  end
  luaunit.assertAlmostEquals(veafCampaignOps.runwayLength(senaki), 2973, 2)
  luaunit.assertAlmostEquals(veafCampaignOps.runwayLength(senaki), 2973, 2)
  luaunit.assertEquals(parkingCalls, 1, "a runway never changes: measured once")
  veafCampaignOps.runwayLengths = {}
  parking = {}
  luaunit.assertAlmostEquals(veafCampaignOps.runwayLength(senaki), 2696, 1, "no spawn point: each runway's own element")
end

-- FEAT-CAMPAIGN-REX-FEEDBACK-2026-12-12 02: MiG-29 spawned under Rex's nose, over the field he was attacking
function TestCampaignResources:test_no_aeroplane_leaves_a_field_a_player_of_the_other_side_flies_over()
  start()
  local senaki = veafCampaign.zones["Senaki"]
  local blue = {}
  coalition.getPlayers = function(side)
    return side == coalition.side.BLUE and blue or {}
  end
  luaunit.assertTrue(veafCampaignOps.canTakeOffFrom("red", senaki))
  blue[1] = unitAt({ x = 100000, z = 9000 }, { inAir = false })
  luaunit.assertTrue(veafCampaignOps.canTakeOffFrom("red", senaki), "a player on the ground stops nothing")
  blue[1] = unitAt({ x = 100000, z = 9000 }, { inAir = true })
  luaunit.assertFalse(veafCampaignOps.canTakeOffFrom("red", senaki), "9 km over the field")
  luaunit.assertTrue(veafCampaignOps.canTakeOffFrom("blue", veafCampaign.zones["Kobuleti"]), "the player's own side flies")
  blue[1] = unitAt({ x = 100000, z = 11000 }, { inAir = true })
  luaunit.assertTrue(veafCampaignOps.canTakeOffFrom("red", senaki), "11 km away")
end

function TestCampaignResources:test_the_hunter_leaves_from_another_field_than_the_one_the_player_flies_over()
  start()
  veafCampaign.zones["Zugdidi"].entry.airbase = "Zugdidi"
  local player = unitAt({ x = 100000, z = 5000 }, { inAir = true })
  coalition.getPlayers = function(side)
    return side == coalition.side.BLUE and { player } or {}
  end
  veafCampaignLogistics.airStocks.red = 200
  luaunit.assertNotNil(veafCampaignOps.launchHunter(player, "Rex"))
  luaunit.assertEquals(veafCampaignOps.flights[#veafCampaignOps.flights].origin, "Zugdidi")
end

function TestCampaignResources:test_a_flight_that_never_takes_off_is_taken_away_refunded_and_its_field_grounded()
  start({ takeoff_timeout = 600, grounded_seconds = 3600 })
  airfieldsWithRunway(2400)
  local this = self
  veafAircraftSpawn.spawnAirplaneGroup = function(groupData, role, params)
    table.insert(this.flights, { group = groupData, role = role, params = params })
    dcs_mocks.addGroup(groupData.name, {
      getUnits = function()
        return { unitAt({ x = 0 }, { inAir = false }) }
      end,
    })
    return groupData.name
  end
  veafCampaignLogistics.airStocks.red = 200
  veafCampaignOps.maintainCaps("red")
  luaunit.assertEquals(#self.flights, 1)
  local flight = veafCampaignOps.flights[1]
  luaunit.assertTrue(flight.runway)
  luaunit.assertEquals(veafCampaignLogistics.stock("red", "air"), 140)
  -- a second flight from the same field would spawn onto the first, still on the runway
  luaunit.assertNil(
    veafCampaignOps.spawnFlight("red", "cap", veafCampaign.zones[flight.origin], "campaign_cap", { zone = { x = 0, y = 0 } }, 6000)
  )
  veafCampaignOps.followFlights(flight.spawnedAt + 599)
  luaunit.assertNil(flight.done)
  veafCampaignOps.followFlights(flight.spawnedAt + 600)
  luaunit.assertEquals(flight.outcome, "grounded")
  luaunit.assertEquals(veafCampaignLogistics.stock("red", "air"), 200, "its price back")
  luaunit.assertEquals(veafCampaignOps.counters.grounded, 1)
  luaunit.assertFalse(veafCampaignOps.canTakeOffFrom("red", veafCampaign.zones[flight.origin]))
end

-- review of #1310: the flights of one raid leave one field together; FIX-CAMPAIGN-BOUGHT-FLIGHT-STUCK 01: a players'
-- flight stuck on the ground is taken away too, and one the shop did not sell gives nothing back
function TestCampaignResources:test_a_raid_s_flights_leave_together_and_a_players_flight_stuck_is_taken_away()
  start({ takeoff_timeout = 600 })
  airfieldsWithRunway(2400)
  local this = self
  veafAircraftSpawn.spawnAirplaneGroup = function(groupData, role, params)
    table.insert(this.flights, { group = groupData, role = role, params = params })
    dcs_mocks.addGroup(groupData.name, {
      getUnits = function()
        return { unitAt({ x = 0 }, { inAir = false }) }
      end,
    })
    return groupData.name
  end
  local senaki = veafCampaign.zones["Senaki"]
  local first = veafCampaignOps.spawnFlight("red", "cap", senaki, "zone_defense", { zone = { x = 0, y = 0 }, package = "raid 1" }, 6000)
  local second = veafCampaignOps.spawnFlight("red", "cap", senaki, "zone_defense", { zone = { x = 0, y = 0 }, package = "raid 1" }, 6000)
  luaunit.assertNotNil(first)
  luaunit.assertNotNil(second, "one package")
  local kobuleti = veafCampaign.zones["Kobuleti"]
  veafCampaignOps.spawnFlight("blue", "cap", kobuleti, "zone_defense", { zone = { x = 0, y = 0 } }, 6000)
  local players = veafCampaignOps.flights[#veafCampaignOps.flights]
  local credits, stock = veafCampaignEconomy.credits, veafCampaignLogistics.stock("blue", "air")
  veafCampaignOps.followFlights(players.spawnedAt + 5000)
  luaunit.assertEquals(players.outcome, "grounded")
  luaunit.assertEquals(veafCampaignEconomy.credits, credits, "not bought: no credit back")
  luaunit.assertEquals(veafCampaignLogistics.stock("blue", "air"), stock, "the players' side pays in credits, not resources")
end

-- FIX-CAMPAIGN-BOUGHT-FLIGHT-STUCK 01: a flight the players bought that took off is theirs, whatever the time
function TestCampaignResources:test_a_bought_flight_that_took_off_is_never_taken_away()
  start({ takeoff_timeout = 600 })
  airfieldsWithRunway(2400)
  veafCampaignEconomy.credits = 1000
  luaunit.assertTrue(veafCampaignEconomy.buy({ "cap", "Kobuleti" }))
  local credits = veafCampaignEconomy.credits
  local flight = veafCampaignOps.flights[#veafCampaignOps.flights]
  luaunit.assertTrue(flight.onGround)
  luaunit.assertNotNil(flight.purchase)
  veafCampaignOps.followFlights(flight.spawnedAt + 10)
  luaunit.assertTrue(flight.airborne)
  veafCampaignOps.followFlights(flight.spawnedAt + 5000)
  luaunit.assertNil(flight.outcome)
  luaunit.assertEquals(veafCampaignEconomy.credits, credits)
end

function TestCampaignResources:test_a_flight_in_the_air_is_never_taken_away()
  start({ takeoff_timeout = 600 })
  airfieldsWithRunway(2400)
  veafCampaignLogistics.airStocks.red = 200
  veafCampaignOps.maintainCaps("red")
  local flight = veafCampaignOps.flights[1]
  veafCampaignOps.followFlights(flight.spawnedAt + 10)
  luaunit.assertTrue(flight.airborne)
  veafCampaignOps.followFlights(flight.spawnedAt + 5000)
  luaunit.assertNil(flight.outcome)
end

function TestCampaignResources:test_a_bought_cap_costs_credits_not_resources()
  start()
  local before = veafCampaignLogistics.stock("blue")
  luaunit.assertTrue(veafCampaignEconomy.buy({ "cap", "Kobuleti" }))
  luaunit.assertEquals(veafCampaignLogistics.stock("blue"), before)
end

function TestCampaignResources:test_a_captured_zone_the_side_cannot_pay_gets_a_token_garrison()
  start()
  local poti = veafCampaign.zones["Poti"]
  poti:becomeNeutral()
  veafCampaignLogistics.stocks.red = 3
  poti:capturedBy("red")
  luaunit.assertNotNil(poti.entry.garrison)
  luaunit.assertEquals(veafCampaignLogistics.stock("red"), 0)
end

function TestCampaignResources:test_a_zone_taken_by_a_helicopter_gets_a_token_garrison()
  -- 2026-11-16: the garrisons of Menagh and Afrin, taken by helicopter, cost red 128 of its 225 points
  start()
  local poti = veafCampaign.zones["Poti"]
  poti:becomeNeutral()
  local drawnFrom = "not drawn"
  local draw = poti.drawGarrison
  poti.drawGarrison = function(zone, reserve)
    drawnFrom = reserve
    return draw(zone, reserve)
  end
  poti:capturedBy("red", "helicopter")
  poti.drawGarrison = nil
  luaunit.assertEquals(type(drawnFrom), "table")
  for category, count in pairs(drawnFrom) do
    luaunit.assertEquals(count, 0, "an empty reserve draws the token garrison: " .. category)
  end
end

-- FIX-CAMPAIGN-SECOND-SERVER-FLIGHT 08: Menagh (an airfield outpost) got 14 units, Afrin 24, on 2026-11-17
function TestCampaignResources:test_a_helicopter_capture_leaves_a_few_soldiers_whatever_the_size_class()
  start()
  for _, name in ipairs({ "Poti", "Senaki" }) do
    local zone = veafCampaign.zones[name]
    zone.entry.size = { size = 3, defense = 5, armor = 3, long_range_sam = true }
    zone:becomeNeutral()
    zone:capturedBy("red", "helicopter")
    luaunit.assertEquals(#zone.entry.garrison, 1, name)
    local units = zone.entry.garrison[1].units
    luaunit.assertTrue(#units > 0 and #units <= 6, name .. ": " .. #units .. " units")
    for _, unit in ipairs(units) do
      local known = false
      for _, infantry in ipairs(veafCasMission.INFANTRY_TYPES[coalition.side.RED][veaf.config.era]) do
        known = known or unit.type == infantry
      end
      luaunit.assertTrue(known, name .. ": no vehicle, " .. tostring(unit.type))
    end
  end
end

-- review of #1310: a side that could not pay its soldiers fell back on the smallest size class, vehicles included
function TestCampaignResources:test_a_helicopter_capture_the_side_cannot_pay_still_leaves_soldiers_only()
  start()
  veafCampaignLogistics.stocks.red = 0
  local poti = veafCampaign.zones["Poti"]
  poti:becomeNeutral()
  poti:capturedBy("red", "helicopter")
  for _, unit in ipairs(poti.entry.garrison[1].units) do
    local known = false
    for _, infantry in ipairs(veafCasMission.INFANTRY_TYPES[coalition.side.RED][veaf.config.era]) do
      known = known or unit.type == infantry
    end
    luaunit.assertTrue(known, "no vehicle: " .. tostring(unit.type))
  end
end

function TestCampaignResources:test_landed_helicopters_alone_take_a_zone_slower()
  start()
  luaunit.assertEquals(veafCampaign.captureSeconds(true), 600)
  luaunit.assertEquals(veafCampaign.captureSeconds(false), veafCampaign.data.capture_seconds or veafCampaign.CAPTURE_SECONDS)
end

function TestCampaignResources:test_a_helicopter_capture_counts_down_from_its_own_delay()
  -- FIX-CAMPAIGN-SIXTH-SERVER-FLIGHT ticket 01
  start()
  veaf.config.language = "en"
  local poti = veafCampaign.zones["Poti"]
  poti:becomeNeutral()
  poti.sidesPresent = function()
    return { [coalition.side.BLUE] = "a landed helicopter" }, {}
  end
  poti:checkCapture(120)
  luaunit.assertTrue(poti.entry.capture.byHelicopter)
  luaunit.assertStrContains(poti:mapLabel(), "taken in 8 min")
  luaunit.assertStrContains(veafCampaign.situationText(), "taken in 8 min")
end

-- FEAT-CAMPAIGN-REX-FEEDBACK-2026-12-12 08: the time left on every campaign timer
function TestCampaignResources:test_a_capture_ends_when_its_delay_is_held()
  start()
  timer.setTime(1000)
  local poti = veafCampaign.zones["Poti"]
  poti:becomeNeutral()
  poti.sidesPresent = function()
    return { [coalition.side.BLUE] = "a tank" }, { [coalition.side.BLUE] = true }
  end
  poti:checkCapture(20)
  local timers = veafCampaign.zoneTimers(poti, 1000)
  luaunit.assertEquals(timers.capture_side, "blue")
  luaunit.assertEquals(timers.capture_ends, 1000 + veafCampaign.captureSeconds(false) - 20)
  local sitac
  for _, zone in ipairs(veafCampaign.sitacTable(true).zones) do
    sitac = zone.name == "Poti" and zone or sitac
  end
  luaunit.assertEquals(sitac.capture_ends, timers.capture_ends)
end

function TestCampaignResources:test_a_factory_s_first_building_rebuildable_is_told_to_both_sides()
  start()
  local factory = veafCampaign.zones["Tkvarcheli"]
  factory.entry.structures[1].alive, factory.entry.structures[1].down_seconds = false, 600
  factory.entry.structures[2].alive, factory.entry.structures[2].down_seconds = false, 1000
  factory.entry.structures[3].alive, factory.entry.structures[3].down_seconds = false, 1900 -- rebuildable already
  local timers = veafCampaign.zoneTimers(factory, 0)
  luaunit.assertEquals(timers.rebuild_kind, "factory")
  luaunit.assertEquals(timers.rebuilt_at, veafCampaign.setting("factory", "rebuild_seconds") - 1000)
  timer.setTime(0)
  luaunit.assertStrContains(veafCampaign.situationText("blue"), "a factory building can be rebuilt in 13 min 20 s")
end

function TestCampaignResources:test_a_depot_down_is_rebuilt_in_its_delay_and_waits_for_an_owner_after()
  start()
  local zugdidi = veafCampaign.zones["Zugdidi"]
  zugdidi.entry.kind = "depot"
  zugdidi.entry.structures = { { alive = false } }
  zugdidi.entry.depot_down_seconds = 700
  local timers = veafCampaign.zoneTimers(zugdidi, 50)
  luaunit.assertEquals(timers.rebuild_kind, "depot")
  luaunit.assertEquals(timers.rebuilt_at, 50 + veafCampaign.setting("network", "depot_rebuild_seconds") - 700)
  zugdidi.entry.depot_down_seconds = veafCampaign.setting("network", "depot_rebuild_seconds") + 10
  luaunit.assertNil(veafCampaign.zoneTimers(zugdidi, 50).rebuilt_at)
end

function TestCampaignResources:test_an_assault_announced_is_told_to_its_own_side_only()
  start()
  timer.setTime(100)
  local poti = veafCampaign.zones["Poti"]
  veafCampaign.pendingAssaults["Poti|red"] = { side = "red", from = "Senaki", to = "Poti", at = 460 }
  luaunit.assertEquals(veafCampaign.zoneTimers(poti, 100).assaults, { { side = "red", from = "Senaki", at = 460 } })
  luaunit.assertStrContains(veafCampaign.situationText("red"), "red assault convoy leaves Senaki in 6 min")
  luaunit.assertNotStrContains(veafCampaign.situationText("blue"), "assault convoy")
  luaunit.assertNotStrContains(veafCampaign.situationText(), "assault convoy")
end

-- « colonne » is feminine: « colonne d'assaut rouge », not « rouge » read as the side's masculine name (REX 2026-12-12)
function TestCampaignResources:test_the_french_assault_line_names_the_side_s_camp()
  start()
  timer.setTime(100)
  veaf.config.language = "fr"
  veafCampaign.pendingAssaults["Poti|red"] = { side = "red", from = "Senaki", to = "Poti", at = 460 }
  luaunit.assertStrContains(veafCampaign.situationText("red"), "colonne d'assaut du camp rouge au départ de Senaki")
end

function TestCampaignResources:test_a_ban_is_carried_for_the_game_master_and_never_told()
  start()
  timer.setTime(100)
  veafCampaign.failures["convoy red Poti"] = { count = 0, bannedUntil = 600 }
  veafCampaign.failures["helicopter red Senaki"] = { count = 1 } -- one failure is no ban
  local poti = veafCampaign.zoneTimers(veafCampaign.zones["Poti"], 100)
  luaunit.assertEquals(poti.bans, { { kind = "convoy", side = "red", ends = 600 } })
  luaunit.assertNil(veafCampaign.zoneTimers(veafCampaign.zones["Senaki"], 100).bans)
  luaunit.assertNil(veafCampaign.zoneTimers(veafCampaign.zones["Poti"], 600).bans, "over")
  luaunit.assertNotStrContains(veafCampaign.situationText("red"), "convoy")
end

function TestCampaignResources:test_the_ai_starts_with_enough_to_last_an_evening()
  -- 2026-11-16: red ran dry after 1 h 20 with 500 points, 30 an hour and 120 a factory
  luaunit.assertEquals(veafCampaign.DYNAMIC_DEFAULTS.resources.start, 1000)
  luaunit.assertEquals(veafCampaign.DYNAMIC_DEFAULTS.resources.background_per_hour, 60)
  luaunit.assertEquals(veafCampaign.DYNAMIC_DEFAULTS.factory.per_hour, 180)
end

function TestCampaignResources:test_a_captured_zone_s_garrison_is_paid()
  start()
  local poti = veafCampaign.zones["Poti"]
  poti:becomeNeutral()
  veafCampaignLogistics.stocks.red = 1000
  poti:capturedBy("red")
  luaunit.assertEquals(veafCampaignLogistics.stock("red"), 1000 - veafCampaign.garrisonPrice(poti.entry.garrison))
end

function TestCampaignResources:test_off_the_ai_is_free()
  start({ resources = { enabled = false } })
  luaunit.assertFalse(veafCampaignLogistics.active)
  luaunit.assertTrue(veafCampaign.canPay("red", 1000000))
  veafCampaignOps.maintainCaps("red")
  luaunit.assertEquals(#self.flights, 1)
end

function TestCampaignResources:test_stocks_and_what_comes_home_survive_a_restart()
  memoryFileSystem(self)
  start()
  veafCampaignLogistics.stocks.red = 321
  table.insert(veafCampaign.convoys, { name = "c", side = "red", from = "Senaki", to = "Poti", sent = {}, absorbed = {} })
  dcs_mocks.addGroup("c", {
    getUnits = function()
      return { unitAt({ x = 70000 }, { type = "T-72B" }), unitAt({ x = 70010 }, { type = "T-72B" }) }
    end,
  })
  table.insert(veafCampaignLogistics.deliveries, { side = "red", zone = "Zugdidi", at = 999, cost = 10 })
  veafCampaign.writeState()
  start()
  luaunit.assertEquals(veafCampaignLogistics.stock("red"), 321 + 12 + 10)
end

-- ---------------------------------------------------------------------------
-- The supply network (ticket 13)
-- ---------------------------------------------------------------------------
TestCampaignNetwork = { setUp = setUpSuite, tearDown = tearDownSuite }

--- The red chain Senaki — Zugdidi — Tkvarcheli (factory), and a depot Gali made of Zugdidi when asked.
local function network(dynamic, depot)
  start(dynamic, function(d)
    if depot then
      d.zones[4].kind = "depot"
    end
  end)
end

function TestCampaignNetwork:test_each_hop_takes_its_time()
  network()
  local delays = veafCampaignLogistics.supplyDelays("red")
  luaunit.assertEquals(delays["Tkvarcheli"].delay, 0)
  luaunit.assertEquals(delays["Zugdidi"].delay, 600)
  luaunit.assertEquals(delays["Senaki"].delay, 1200)
  luaunit.assertEquals(delays["Senaki"].source, "Tkvarcheli")
end

function TestCampaignNetwork:test_a_segment_touching_a_depot_takes_half()
  network(nil, true)
  local delays = veafCampaignLogistics.supplyDelays("red")
  luaunit.assertEquals(delays["Zugdidi"].delay, 0) -- a depot with something in store is a source itself
  luaunit.assertEquals(delays["Senaki"].delay, 300)
  luaunit.assertEquals(
    veafCampaignLogistics.shortestDelays("red", {
      { zone = veafCampaign.zones["Tkvarcheli"], kind = "factory" },
    })["Senaki"].delay,
    600
  ) -- factory > depot > base: T/2 + T/2
end

-- FIX-CAMPAIGN-SECOND-SERVER-FLIGHT 02: Saraqib supplied itself "in 0 s" while a factory reached it, invulnerable
function TestCampaignNetwork:test_a_depot_has_buildings_to_destroy()
  network(nil, true)
  local zugdidi = veafCampaign.zones["Zugdidi"]
  luaunit.assertEquals(#zugdidi.entry.structures, veafCampaign.setting("network", "depot_buildings"))
  luaunit.assertEquals(zugdidi.entry.structures[1].type, "Warehouse")
  luaunit.assertEquals(veafCampaign.staticCategory("Warehouse"), "Warehouses")
  luaunit.assertEquals(veafCampaign.staticCategory("Workshop A"), "Fortifications")
  luaunit.assertTrue(zugdidi:isWorkingDepot())
end

function TestCampaignNetwork:test_a_depot_with_its_buildings_down_is_an_ordinary_node()
  network(nil, true)
  local zugdidi = veafCampaign.zones["Zugdidi"]
  veafCampaignLogistics.supplyDelays("red") -- reached by the factory: its store full
  for index in ipairs(zugdidi.entry.structures) do
    zugdidi:onStructureLost(index)
  end
  luaunit.assertFalse(zugdidi:isWorkingDepot())
  luaunit.assertEquals(veafCampaignLogistics.depotStores["Zugdidi"], 0, "its store burnt with it")
  local delays = veafCampaignLogistics.supplyDelays("red")
  luaunit.assertEquals(delays["Zugdidi"].delay, 600, "no longer a source of its own")
  luaunit.assertEquals(delays["Senaki"].delay, 1200, "no shorter hop")
  luaunit.assertEquals(veafCampaignLogistics.depotStores["Zugdidi"], 0, "a factory reaching it does not refill it")
  luaunit.assertFalse(zugdidi:repairStructure(), "a delivery rebuilds no depot building")
end

-- review of #1310: a depot at 2/3 read as damaged for ever, and the shop sold a resupply nothing could do
function TestCampaignNetwork:test_a_depot_s_lost_building_is_no_damage_a_delivery_repairs()
  network(nil, true)
  local zugdidi = veafCampaign.zones["Zugdidi"]
  zugdidi:onStructureLost(1)
  luaunit.assertFalse(zugdidi:isDamaged())
end

function TestCampaignNetwork:test_a_depot_is_rebuilt_only_after_its_long_delay()
  network({ network = { depot_rebuild_seconds = 2700 } }, true)
  local zugdidi = veafCampaign.zones["Zugdidi"]
  for index in ipairs(zugdidi.entry.structures) do
    zugdidi:onStructureLost(index)
  end
  luaunit.assertFalse(zugdidi:followDepot(2690))
  luaunit.assertFalse(zugdidi:isWorkingDepot())
  -- the delay is saved: a restart does not rebuild it, nor start the count again
  luaunit.assertEquals(veafCampaign.stateTable().zones["Zugdidi"].depot_down_seconds, 2690)
  luaunit.assertTrue(zugdidi:followDepot(10))
  luaunit.assertTrue(zugdidi:isWorkingDepot())
  luaunit.assertEquals(zugdidi:structuresStanding(), veafCampaign.setting("network", "depot_buildings"))
  luaunit.assertNil(zugdidi.entry.depot_down_seconds)
end

function TestCampaignNetwork:test_an_enemy_zone_cuts_the_path()
  network()
  veafCampaign.zones["Zugdidi"].entry.owner = "blue"
  local delays = veafCampaignLogistics.supplyDelays("red")
  luaunit.assertNil(delays["Senaki"])
  luaunit.assertNil(delays["Zugdidi"])
end

function TestCampaignNetwork:test_the_detour_is_taken()
  start(nil, function(d)
    table.insert(d.zones, zone("Mestia", "red", 175000, { z = 40000 }))
    table.insert(d.connections, { "Senaki", "Mestia" })
    table.insert(d.connections, { "Mestia", "Tkvarcheli" })
  end)
  veafCampaign.zones["Zugdidi"].entry.owner = "blue"
  luaunit.assertEquals(veafCampaignLogistics.supplyDelays("red")["Senaki"].delay, 1200)
end

function TestCampaignNetwork:test_a_destroyed_factory_feeds_nothing()
  network()
  for _, structure in ipairs(veafCampaign.zones["Tkvarcheli"].entry.structures) do
    structure.alive = false
  end
  luaunit.assertNil(veafCampaignLogistics.supplyDelays("red")["Senaki"])
end

function TestCampaignNetwork:test_a_depot_cut_from_its_factories_feeds_from_its_store_then_runs_dry()
  network({ network = { depot_store = 1 } }, true)
  veafCampaignLogistics.supplyDelays("red") -- reached by the factory: full
  for _, structure in ipairs(veafCampaign.zones["Tkvarcheli"].entry.structures) do
    structure.alive = false
  end
  veafCampaign.zones["Senaki"].entry.garrison = garrison("Senaki", { 1 })
  veafCampaignLogistics.dispatchDeliveries(0)
  luaunit.assertEquals(veafCampaignLogistics.deliveries[1].source, "Zugdidi")
  luaunit.assertEquals(veafCampaignLogistics.deliveries[1].at, 300)
  luaunit.assertEquals(veafCampaignLogistics.depotStores["Zugdidi"], 0)
  luaunit.assertNil(veafCampaignLogistics.supplyDelays("red")["Senaki"])
end

function TestCampaignNetwork:test_a_delivery_is_paid_at_the_order_and_reinforces_after_its_delay()
  network()
  local senaki = veafCampaign.zones["Senaki"]
  senaki.entry.garrison = garrison("Senaki", { 1 })
  local before = veafCampaignLogistics.stock("red")
  veafCampaignLogistics.dispatchDeliveries(0)
  luaunit.assertEquals(veafCampaignLogistics.stock("red"), before - 6) -- the T-72B
  veafCampaignLogistics.dispatchDeliveries(10) -- one on its way per zone
  luaunit.assertEquals(#veafCampaignLogistics.deliveries, 1)
  veafCampaignLogistics.arriveDeliveries(1199)
  luaunit.assertTrue(senaki:garrisonDamaged())
  veafCampaignLogistics.arriveDeliveries(1200)
  luaunit.assertFalse(senaki:garrisonDamaged())
  luaunit.assertEquals(veafCampaignLogistics.counters.arrived, 1)
end

function TestCampaignNetwork:test_a_zone_lost_meanwhile_receives_nothing()
  network()
  local senaki = veafCampaign.zones["Senaki"]
  senaki.entry.garrison = garrison("Senaki", { 1 })
  veafCampaignLogistics.dispatchDeliveries(0)
  senaki.entry.owner = "blue"
  veafCampaignLogistics.arriveDeliveries(1200)
  luaunit.assertTrue(senaki:garrisonDamaged())
  luaunit.assertEquals(veafCampaignLogistics.counters.lost, 1)
end

-- FIX-CAMPAIGN-SECOND-SERVER-FLIGHT 03: Aleppo, under a player's fire, was reinforced every 5 minutes
function TestCampaignNetwork:test_a_delivery_waits_while_the_zone_is_under_fire()
  network()
  local senaki = veafCampaign.zones["Senaki"]
  senaki.entry.garrison = garrison("Senaki", { 1 })
  veafCampaignLogistics.dispatchDeliveries(0)
  senaki.lastLossAt = 1000
  veafCampaignLogistics.arriveDeliveries(1200)
  luaunit.assertTrue(senaki:garrisonDamaged())
  luaunit.assertEquals(#veafCampaignLogistics.deliveries, 1, "kept, not lost")
  -- model B: the zone's delay (1200 s) starts once it has been quiet for `under_fire_seconds` (300 s)
  veafCampaignLogistics.arriveDeliveries(2499)
  luaunit.assertTrue(senaki:garrisonDamaged())
  veafCampaignLogistics.arriveDeliveries(2500)
  luaunit.assertFalse(senaki:garrisonDamaged())
  luaunit.assertEquals(#veafCampaignLogistics.deliveries, 0)
end

-- FEAT-CAMPAIGN-SUPPLY-STAGING 02: the delay starts after the quiet period, and grows with the buildings destroyed
local function destroyBuildings(zone, count)
  for index = 1, count do
    zone.entry.structures[index].alive = false
  end
end

--- Tkvarcheli, the factory that supplies itself, loses `destroyed` buildings and a unit at t = 1000; the delivery's due time.
local function selfSuppliedDue(destroyed)
  local tkvarcheli = veafCampaign.zones["Tkvarcheli"]
  tkvarcheli.entry.garrison = garrison("Tkvarcheli", { 1 })
  destroyBuildings(tkvarcheli, destroyed)
  tkvarcheli.lastLossAt = 1000
  veafCampaignLogistics.dispatchDeliveries(1000)
  local delivery = veafCampaignLogistics.deliveries[1]
  luaunit.assertEquals(delivery.zone, "Tkvarcheli")
  return veafCampaignLogistics.dueAt(delivery) - 1000
end

function TestCampaignNetwork:test_a_factory_that_supplies_itself_waits_7_12_or_17_minutes_after_its_last_loss()
  network()
  luaunit.assertEquals(selfSuppliedDue(0), 7 * 60, "3 of 3 standing")
  network()
  luaunit.assertEquals(selfSuppliedDue(1), 12 * 60, "2 of 3 standing")
  network()
  luaunit.assertEquals(selfSuppliedDue(2), 17 * 60, "1 of 3 standing")
end

function TestCampaignNetwork:test_the_quiet_period_and_the_delay_add_up_they_do_not_overlap()
  network({ network = { under_fire_seconds = 300, staging_seconds = 120 } })
  luaunit.assertEquals(selfSuppliedDue(0), 420)
  network({ network = { under_fire_seconds = 600, staging_seconds = 120 } })
  luaunit.assertEquals(selfSuppliedDue(0), 720)
end

function TestCampaignNetwork:test_the_slope_is_a_setting()
  network({ network = { damaged_factory_seconds = 60 } })
  luaunit.assertEquals(selfSuppliedDue(2), 300 + 120 + 2 * 60)
end

function TestCampaignNetwork:test_the_slope_is_added_to_every_route_from_a_damaged_factory()
  network()
  destroyBuildings(veafCampaign.zones["Tkvarcheli"], 1)
  local delays = veafCampaignLogistics.supplyDelays("red")
  luaunit.assertEquals(delays["Tkvarcheli"].delay, 300)
  luaunit.assertEquals(delays["Zugdidi"].delay, 300 + 600)
  luaunit.assertEquals(delays["Senaki"].delay, 300 + 1200)
end

function TestCampaignNetwork:test_a_damaged_factory_sends_nothing_to_its_neighbours_before_the_slope_has_elapsed()
  network()
  local tkvarcheli = veafCampaign.zones["Tkvarcheli"]
  destroyBuildings(tkvarcheli, 1)
  tkvarcheli.lastLossAt = 1000
  veafCampaign.zones["Zugdidi"].entry.garrison = garrison("Zugdidi", { 1 })
  veafCampaignLogistics.dispatchDeliveries(1200)
  luaunit.assertEquals(#veafCampaignLogistics.deliveries, 0, "the factory's departure is held by the slope")
  veafCampaignLogistics.dispatchDeliveries(1300)
  luaunit.assertEquals(#veafCampaignLogistics.deliveries, 1)
end

function TestCampaignNetwork:test_a_timer_delivery_does_not_count_the_slope_twice()
  network({ network = { convoy_units = 0 } })
  local tkvarcheli = veafCampaign.zones["Tkvarcheli"]
  destroyBuildings(tkvarcheli, 1)
  tkvarcheli.lastLossAt = 1000
  veafCampaign.zones["Zugdidi"].entry.garrison = garrison("Zugdidi", { 1 })
  veafCampaignLogistics.dispatchDeliveries(1300)
  luaunit.assertEquals(veafCampaignLogistics.deliveries[1].at, 1300 + 600, "the hop only: the slope was waited before the order")
end

function TestCampaignNetwork:test_a_factory_with_no_building_is_still_no_source()
  network()
  destroyBuildings(veafCampaign.zones["Tkvarcheli"], 3)
  luaunit.assertNil(veafCampaignLogistics.supplyDelays("red")["Senaki"])
end

function TestCampaignNetwork:test_the_network_text_shows_the_slope()
  network()
  destroyBuildings(veafCampaign.zones["Tkvarcheli"], 1)
  luaunit.assertStrContains(veafCampaignLogistics.networkText("red"), "Zugdidi")
  luaunit.assertStrContains(veafCampaignLogistics.networkText("red"), "15 min")
end

-- FEAT-CAMPAIGN-SUPPLY-STAGING 04: one rule decides whether a zone can be supplied
local function enemyOnTheGround(side, options)
  options = options or {}
  return {
    isExist = function()
      return true
    end,
    getLife = function()
      return 10
    end,
    isActive = function()
      return true
    end,
    inAir = function()
      return options.inAir == true
    end,
    getName = function()
      return options.name or "an enemy"
    end,
    getCoalition = function()
      return side
    end,
    getDesc = function()
      return { category = options.category or Unit.Category.GROUND_UNIT }
    end,
  }
end

function TestCampaignNetwork:test_a_building_lost_holds_the_supply_like_a_unit()
  network()
  local tkvarcheli = veafCampaign.zones["Tkvarcheli"]
  luaunit.assertTrue(veafCampaign.canBeSupplied(tkvarcheli, "red"))
  timer.setTime(1000)
  tkvarcheli:onStructureLost(1)
  luaunit.assertEquals(tkvarcheli.lastLossAt, 1000)
  timer.setTime(1100)
  local ok, reason = veafCampaign.canBeSupplied(tkvarcheli, "red")
  luaunit.assertFalse(ok)
  luaunit.assertEquals(reason, "under_fire")
  timer.setTime(1700)
  luaunit.assertTrue(veafCampaign.canBeSupplied(tkvarcheli, "red"))
end

function TestCampaignNetwork:test_an_enemy_ground_unit_in_the_zone_holds_the_supply()
  network()
  local senaki = veafCampaign.zones["Senaki"]
  dcs_mocks.searchObjectsObjects = { enemyOnTheGround(coalition.side.BLUE) }
  local ok, reason = veafCampaign.canBeSupplied(senaki, "red")
  luaunit.assertFalse(ok)
  luaunit.assertEquals(reason, "enemy_on_ground")
end

function TestCampaignNetwork:test_an_enemy_crate_in_the_zone_holds_nothing()
  network()
  local crate = enemyOnTheGround(coalition.side.BLUE)
  crate.getName = function()
    return "a crate"
  end
  CTLDCrateManager = {
    getInstance = function()
      return { crates = { ["a crate"] = {} } }
    end,
  }
  local searchObjects = world.searchObjects
  world.searchObjects = function(category, _, visit)
    if category == Object.Category.STATIC then
      visit(crate)
    end
  end
  local ok = veafCampaign.canBeSupplied(veafCampaign.zones["Senaki"], "red")
  world.searchObjects = searchObjects
  CTLDCrateManager = nil
  luaunit.assertTrue(ok)
end

function TestCampaignNetwork:test_aircraft_overhead_and_friends_hold_nothing()
  network()
  local senaki = veafCampaign.zones["Senaki"]
  dcs_mocks.searchObjectsObjects = {
    enemyOnTheGround(coalition.side.BLUE, { category = Unit.Category.AIRPLANE, inAir = true }),
    enemyOnTheGround(coalition.side.BLUE, { category = Unit.Category.HELICOPTER, inAir = true }),
    enemyOnTheGround(coalition.side.RED),
  }
  luaunit.assertTrue(veafCampaign.canBeSupplied(senaki, "red"))
end

function TestCampaignNetwork:test_a_delivery_waits_while_an_enemy_stands_on_the_ground_said_once()
  network()
  local senaki = veafCampaign.zones["Senaki"]
  senaki.entry.garrison = garrison("Senaki", { 1 })
  veafCampaignLogistics.dispatchDeliveries(0)
  dcs_mocks.searchObjectsObjects = { enemyOnTheGround(coalition.side.BLUE) }
  dcs_mocks.logs = {}
  veafCampaignLogistics.arriveDeliveries(1200)
  veafCampaignLogistics.arriveDeliveries(1300)
  luaunit.assertTrue(senaki:garrisonDamaged())
  luaunit.assertEquals(#veafCampaignLogistics.deliveries, 1)
  luaunit.assertEquals(#dcs_mocks.findLog("the red supply for %[Senaki%] waits: an enemy unit stands in the zone"), 1, "said once")
  dcs_mocks.searchObjectsObjects = {}
  veafCampaignLogistics.arriveDeliveries(1400)
  luaunit.assertFalse(senaki:garrisonDamaged())
end

-- FIX-CAMPAIGN-SIXTH-SERVER-FLIGHT 02: on 2026-11-22 Menagh was repaired in a lull of its losses while the red assault
-- convoy stood 1.1 to 4.3 km out, and destroyed again at once
local function enemyConvoyAt(name, side, point)
  table.insert(veafCampaign.convoys, { name = name, side = side, from = "Poti", to = "Senaki", sent = {}, absorbed = {} })
  dcs_mocks.addGroup(name, {
    getUnits = function()
      return { unitAt(point, { type = "M-2 Bradley" }) }
    end,
  })
end

function TestCampaignNetwork:test_a_delivery_waits_while_an_enemy_convoy_stands_at_the_gates()
  network()
  local senaki = veafCampaign.zones["Senaki"]
  senaki.entry.garrison = garrison("Senaki", { 1 })
  veafCampaignLogistics.dispatchDeliveries(0)
  local center = senaki:getCenter()
  enemyConvoyAt("assault", "blue", { x = center.x + 2200, z = center.z })
  dcs_mocks.logs = {}
  veafCampaignLogistics.arriveDeliveries(1200)
  veafCampaignLogistics.arriveDeliveries(1300)
  luaunit.assertTrue(senaki:garrisonDamaged(), "no repair under the enemy's guns, though nothing was lost lately")
  luaunit.assertEquals(#veafCampaignLogistics.deliveries, 1, "kept, not lost")
  luaunit.assertEquals(#dcs_mocks.findLog("the red supply for %[Senaki%] waits: an enemy convoy 2.2 km away"), 1, "said once")
  -- the convoy gone, the repair arrives
  veafCampaign.convoys[#veafCampaign.convoys].ended = true
  veafCampaignLogistics.arriveDeliveries(1400)
  luaunit.assertFalse(senaki:garrisonDamaged())
end

function TestCampaignNetwork:test_an_enemy_convoy_beyond_the_threat_radius_holds_nothing()
  network()
  local senaki = veafCampaign.zones["Senaki"]
  senaki.entry.garrison = garrison("Senaki", { 1 })
  veafCampaignLogistics.dispatchDeliveries(0)
  local center = senaki:getCenter()
  enemyConvoyAt("far", "blue", { x = center.x + veafCampaign.setting("network", "threat_radius") + 500, z = center.z })
  enemyConvoyAt("friend", "red", { x = center.x + 500, z = center.z })
  veafCampaignLogistics.arriveDeliveries(1200)
  luaunit.assertFalse(senaki:garrisonDamaged())
end

-- FIX-CAMPAIGN-SECOND-SERVER-FLIGHT 09: "lost: the zone is no longer theirs" said of Aleppo, still red, whole again
function TestCampaignNetwork:test_a_delivery_with_nothing_to_repair_goes_back_to_the_stock()
  network()
  local senaki = veafCampaign.zones["Senaki"]
  senaki.entry.garrison = garrison("Senaki", { 1 })
  veafCampaignLogistics.dispatchDeliveries(0)
  local paid = veafCampaignLogistics.stock("red")
  senaki:reinforce() -- a supply helicopter made it whole meanwhile
  veafCampaignLogistics.arriveDeliveries(1200)
  luaunit.assertEquals(veafCampaignLogistics.stock("red"), paid + 6)
  luaunit.assertEquals(veafCampaignLogistics.counters.lost, 0)
  luaunit.assertEquals(veafCampaignLogistics.counters.unneeded, 1)
end

-- FEAT-CAMPAIGN-SUPPLY-CONVOYS 02 (Rex, 2026-11-29): a cluster with no factory stays damaged
function TestCampaignNetwork:test_a_zone_no_source_reaches_is_not_repaired_by_the_network()
  network()
  for _, structure in ipairs(veafCampaign.zones["Tkvarcheli"].entry.structures) do
    structure.alive = false
  end
  local senaki = veafCampaign.zones["Senaki"]
  senaki.entry.garrison = garrison("Senaki", { 1 })
  local before = veafCampaignLogistics.stock("red")
  veafCampaignLogistics.dispatchDeliveries(0)
  veafCampaignLogistics.dispatchDeliveries(5000)
  luaunit.assertEquals(#veafCampaignLogistics.deliveries, 0)
  luaunit.assertEquals(veafCampaignLogistics.stock("red"), before, "nothing was paid")
  luaunit.assertTrue(senaki:garrisonDamaged())
end

function TestCampaignNetwork:test_a_zone_fed_by_a_factory_is_still_repaired()
  network()
  veafCampaign.zones["Senaki"].entry.garrison = garrison("Senaki", { 1 })
  veafCampaignLogistics.dispatchDeliveries(0)
  luaunit.assertEquals(veafCampaignLogistics.deliveries[1].source, "Tkvarcheli")
end

function TestCampaignNetwork:test_a_zone_cut_off_waits_the_isolated_delay_when_the_setting_turns_the_rule_off()
  network({ network = { isolated_seconds = 3600 } })
  for _, structure in ipairs(veafCampaign.zones["Tkvarcheli"].entry.structures) do
    structure.alive = false
  end
  veafCampaign.zones["Senaki"].entry.garrison = garrison("Senaki", { 1 })
  veafCampaignLogistics.dispatchDeliveries(0)
  luaunit.assertEquals(veafCampaignLogistics.deliveries[1].at, 3600 + 120, "the isolated delay, then the staging")
end

function TestCampaignNetwork:test_the_players_zones_are_reinforced_too()
  network({ network = { isolated_seconds = 3600 } })
  veafCampaign.zones["Poti"].entry.garrison = garrison("Poti", { 1 })
  veafCampaignLogistics.dispatchDeliveries(0)
  luaunit.assertEquals(veafCampaignLogistics.deliveries[1].zone, "Poti")
  luaunit.assertEquals(veafCampaignLogistics.deliveries[1].at, 3600 + 120) -- blue has no factory: cut off
end

function TestCampaignNetwork:test_the_players_zones_are_cut_off_like_the_others()
  network()
  veafCampaign.zones["Poti"].entry.garrison = garrison("Poti", { 1 })
  veafCampaignLogistics.dispatchDeliveries(0)
  luaunit.assertEquals(#veafCampaignLogistics.deliveries, 0, "blue has no factory: the network repairs nothing")
end

function TestCampaignNetwork:test_no_more_deliveries_than_the_cap()
  network({ network = { max_deliveries = 1 } })
  veafCampaign.zones["Senaki"].entry.garrison = garrison("Senaki", { 1 })
  veafCampaign.zones["Zugdidi"].entry.garrison = garrison("Zugdidi", { 1 })
  veafCampaignLogistics.dispatchDeliveries(0)
  luaunit.assertEquals(#veafCampaignLogistics.deliveries, 1)
end

function TestCampaignNetwork:test_the_text_says_which_factory_feeds_a_zone_and_what_a_factory_feeds()
  network()
  local text = veafCampaignLogistics.networkText("red")
  luaunit.assertStrContains(text, "- Tkvarcheli: factory, feeds Zugdidi, Senaki")
  luaunit.assertStrContains(text, "- Zugdidi: 10 min from the Tkvarcheli factory")
  luaunit.assertStrContains(text, "- Senaki: 20 min from the Tkvarcheli factory")
end

function TestCampaignNetwork:test_the_text_says_a_destroyed_factory_feeds_nothing_and_a_cut_off_zone_stays_damaged()
  network()
  for _, structure in ipairs(veafCampaign.zones["Tkvarcheli"].entry.structures) do
    structure.alive = false
  end
  local text = veafCampaignLogistics.networkText("red")
  luaunit.assertStrContains(text, "- Tkvarcheli: factory down")
  luaunit.assertStrContains(text, "- Senaki: cut off, stays damaged until a factory reaches it")
end

function TestCampaignNetwork:test_a_cut_off_zone_is_not_said_to_stay_damaged_when_the_setting_repairs_it_anyway()
  network({ network = { isolated_seconds = 3600 } })
  for _, structure in ipairs(veafCampaign.zones["Tkvarcheli"].entry.structures) do
    structure.alive = false
  end
  luaunit.assertStrContains(veafCampaignLogistics.networkText("red"), "- Senaki: cut off\n")
end

function TestCampaignNetwork:test_the_map_label_of_a_factory_names_the_zones_it_feeds()
  network()
  luaunit.assertStrContains(veafCampaign.zones["Tkvarcheli"]:labelFor("red"), "feeds Zugdidi, Senaki")
  luaunit.assertNotStrContains(veafCampaign.zones["Zugdidi"]:labelFor("red"), "feeds")
end

--- The runs of the shortest-path search while `body` runs.
local function searchesDuring(body)
  local count, search = 0, veafCampaignLogistics.shortestDelays
  veafCampaignLogistics.shortestDelays = function(...)
    count = count + 1
    return search(...)
  end
  local ok, problem = pcall(body)
  veafCampaignLogistics.shortestDelays = search
  assert(ok, problem)
  return count
end

-- #1569: the label of a factory ran the whole search twice at every beat, before "nothing changed" was tested
function TestCampaignNetwork:test_the_map_does_not_search_the_network_again_while_nothing_changed()
  network(nil, true)
  local factory = veafCampaign.zones["Tkvarcheli"]
  factory:draw()
  luaunit.assertEquals(
    searchesDuring(function()
      factory:draw()
      veafCampaignLogistics.networkText("red")
      veafCampaignLogistics.sitacSupply("red")
    end),
    0
  )
end

function TestCampaignNetwork:test_one_change_costs_one_computation_even_when_it_fills_a_depot()
  network(nil, true)
  veafCampaignLogistics.supplyDelays("red")
  veafCampaignLogistics.depotStores["Zugdidi"] = 0
  luaunit.assertEquals(
    searchesDuring(function()
      veafCampaignLogistics.supplyDelays("red")
      veafCampaignLogistics.supplyDelays("red")
    end),
    2 -- one computation: from the factories, then with the depots
  )
end

function TestCampaignNetwork:test_the_kept_delays_follow_a_capture_a_loss_and_a_repair()
  network()
  local structures = veafCampaign.zones["Tkvarcheli"].entry.structures
  luaunit.assertEquals(veafCampaignLogistics.supplyDelays("red")["Senaki"].delay, 1200)
  structures[1].alive = false
  local slope = veafCampaign.setting("network", "damaged_factory_seconds")
  luaunit.assertEquals(veafCampaignLogistics.supplyDelays("red")["Senaki"].delay, 1200 + slope)
  structures[1].alive = true
  luaunit.assertEquals(veafCampaignLogistics.supplyDelays("red")["Senaki"].delay, 1200)
  veafCampaign.zones["Zugdidi"].entry.owner = "blue"
  luaunit.assertNil(veafCampaignLogistics.supplyDelays("red")["Senaki"])
end

function TestCampaignNetwork:test_a_depot_a_factory_reaches_is_filled_again_from_the_kept_delays()
  network({ network = { depot_store = 3 } }, true)
  veafCampaignLogistics.supplyDelays("red")
  veafCampaignLogistics.depotStores["Zugdidi"] = 1
  veafCampaignLogistics.supplyDelays("red")
  luaunit.assertEquals(veafCampaignLogistics.depotStores["Zugdidi"], 3)
end

function TestCampaignNetwork:test_the_players_read_their_network()
  network()
  local text = veafCampaignLogistics.networkText("blue")
  luaunit.assertStrContains(text, "Ground resources: 1000 points, making 60 an hour. Air resources: 220 points, making 120 an hour")
  luaunit.assertStrContains(text, "- Kobuleti: cut off")
end

-- ---------------------------------------------------------------------------
-- Supply convoys (FEAT-CAMPAIGN-SUPPLY-CONVOYS 03): a delivery drives from its source zone
-- ---------------------------------------------------------------------------
local function destroyAllBuildingsOf(name)
  for _, structure in ipairs(veafCampaign.zones[name].entry.structures) do
    structure.alive = false
  end
end

-- ---------------------------------------------------------------------------
-- FEAT-CAMPAIGN-SUPPLY-STAGING 01: the staged convoy replaces the timer of a zone that supplies itself
-- ---------------------------------------------------------------------------
TestCampaignStaging = {
  setUp = function(self)
    setUpSuite(self)
    self.addGroup = veaf.addGroup
    self.staged = {}
    local this = self
    veaf.addGroup = function(group)
      local alive = {}
      for index, unit in ipairs(group.units) do
        alive[index] = unitAt({ x = unit.x, z = unit.y }, { type = unit.type })
      end
      local record = { group = group, alive = alive, destroyed = false }
      table.insert(this.staged, record)
      dcs_mocks.addGroup(group.name, {
        getUnits = function()
          return record.alive
        end,
        destroy = function()
          record.destroyed = true
          dcs_mocks.removeGroup(group.name)
        end,
      })
    end
  end,
  tearDown = function(self)
    veaf.addGroup = self.addGroup
    tearDownSuite(self)
  end,
}

--- Tkvarcheli (a factory that supplies itself) lost a unit and all its quiet time starts at t = 1000: the convoy is due at 1300
--- (300 s of quiet), its units at 1420 (120 s of staging).
local function factoryUnderStaging(dead)
  start()
  local tkvarcheli = veafCampaign.zones["Tkvarcheli"]
  tkvarcheli.entry.garrison = garrison("Tkvarcheli", dead or { 1 })
  tkvarcheli.lastLossAt = 1000
  veafCampaignLogistics.dispatchDeliveries(1000)
  return tkvarcheli
end

function TestCampaignStaging:test_nothing_is_spawned_before_the_quiet_period_and_the_delay_are_over()
  factoryUnderStaging()
  luaunit.assertEquals(veafCampaignLogistics.deliveries[1].staged, true)
  veafCampaignLogistics.arriveDeliveries(1299)
  luaunit.assertEquals(#self.staged, 0)
end

function TestCampaignStaging:test_a_static_convoy_of_trucks_stands_next_to_the_buildings_and_the_players_are_told()
  local tkvarcheli = factoryUnderStaging()
  local convoysBefore = #veafCampaign.convoys
  veafCampaignLogistics.arriveDeliveries(1300)
  luaunit.assertEquals(#self.staged, 1)
  local group = self.staged[1].group
  luaunit.assertEquals(group.category, "GROUND_UNIT")
  luaunit.assertEquals(group.country, veaf.getCountryForCoalition(coalition.side.RED))
  local trucks = veafCasMission.TRANSPORT_TYPES[coalition.side.RED][veaf.config.era][0]
  for _, unit in ipairs(group.units) do
    luaunit.assertTrue(table.concat(trucks, "|"):find(unit.type, 1, true) ~= nil, unit.type .. " is a truck")
    luaunit.assertEquals(unit.speed, 0)
  end
  luaunit.assertEquals(#group.units, 1, "one vehicle for the one unit missing")
  local center = tkvarcheli:structuresCenter()
  local unit = group.units[1]
  luaunit.assertTrue(math.sqrt((unit.x - center.x) ^ 2 + (unit.y - center.z) ^ 2) <= 300, "next to the buildings")
  luaunit.assertEquals(#veafCampaign.convoys, convoysBefore, "no convoy record: nothing watches it, nothing marks it")
  local told = dcs_mocks.messagesContaining("Supply of Tkvarcheli in 2 minutes, convoy spotted")
  luaunit.assertEquals(#told, 1)
  luaunit.assertEquals(told[1].target, coalition.side.BLUE, "the players' side hears it")
  luaunit.assertNil(string.find(told[1].text, "T%-72B"), "no composition of the garrison")
  luaunit.assertTrue(tkvarcheli:garrisonDamaged())
  veafCampaignLogistics.arriveDeliveries(1310)
  luaunit.assertEquals(#self.staged, 1, "spawned once")
end

function TestCampaignStaging:test_after_the_staging_the_convoy_is_removed_and_the_zone_reinforced()
  local tkvarcheli = factoryUnderStaging()
  veafCampaignLogistics.arriveDeliveries(1300)
  veafCampaignLogistics.arriveDeliveries(1419)
  luaunit.assertTrue(tkvarcheli:garrisonDamaged())
  luaunit.assertFalse(self.staged[1].destroyed)
  veafCampaignLogistics.arriveDeliveries(1420)
  luaunit.assertFalse(tkvarcheli:garrisonDamaged())
  luaunit.assertTrue(self.staged[1].destroyed, "taken away")
  luaunit.assertEquals(#veafCampaignLogistics.deliveries, 0)
  luaunit.assertEquals(veafCampaignLogistics.counters.arrived, 1)
  luaunit.assertEquals(veafCampaignLogistics.counters.lost, 0, "its removal is no loss")
end

function TestCampaignStaging:test_a_convoy_destroyed_in_its_staging_loses_the_delivery()
  local tkvarcheli = factoryUnderStaging()
  veafCampaignLogistics.arriveDeliveries(1300)
  self.staged[1].alive = {}
  veafCampaignLogistics.arriveDeliveries(1350)
  luaunit.assertTrue(tkvarcheli:garrisonDamaged())
  luaunit.assertEquals(#veafCampaignLogistics.deliveries, 0)
  luaunit.assertEquals(veafCampaignLogistics.counters.lost, 1)
  luaunit.assertEquals(veafCampaignLogistics.retryAt["Tkvarcheli"], 1350 + veafCampaign.setting("network", "hop_seconds"))
  veafCampaignLogistics.dispatchDeliveries(1400)
  luaunit.assertEquals(#veafCampaignLogistics.deliveries, 0, "not ordered again at once")
end

function TestCampaignStaging:test_the_zone_gets_back_what_the_surviving_vehicles_are_worth()
  local tkvarcheli = factoryUnderStaging({ 1, 2 }) -- a T-72B (6 points) and a BMP-2 (4 points)
  veafCampaignLogistics.arriveDeliveries(1300)
  luaunit.assertEquals(#self.staged[1].group.units, 2)
  table.remove(self.staged[1].alive, 2) -- one truck of two destroyed
  veafCampaignLogistics.arriveDeliveries(1420)
  local alive, total = tkvarcheli:countUnits()
  luaunit.assertEquals({ alive, total }, { 2, 3 }, "half of 10 points: the BMP-2 only, the T-72B stays dead")
end

function TestCampaignStaging:test_a_loss_during_the_staging_holds_the_units_back_the_convoy_stays()
  local tkvarcheli = factoryUnderStaging()
  veafCampaignLogistics.arriveDeliveries(1300)
  tkvarcheli.lastLossAt = 1350 -- the zone is attacked meanwhile
  veafCampaignLogistics.arriveDeliveries(1420)
  luaunit.assertTrue(tkvarcheli:garrisonDamaged())
  luaunit.assertFalse(self.staged[1].destroyed, "still there, still a target")
  veafCampaignLogistics.arriveDeliveries(1649)
  luaunit.assertTrue(tkvarcheli:garrisonDamaged())
  veafCampaignLogistics.arriveDeliveries(1650)
  luaunit.assertFalse(tkvarcheli:garrisonDamaged())
  luaunit.assertTrue(self.staged[1].destroyed)
end

function TestCampaignStaging:test_a_zone_lost_meanwhile_takes_the_convoy_away_and_gets_nothing()
  local tkvarcheli = factoryUnderStaging()
  veafCampaignLogistics.arriveDeliveries(1300)
  tkvarcheli.entry.owner = "blue"
  veafCampaignLogistics.arriveDeliveries(1350)
  luaunit.assertTrue(self.staged[1].destroyed)
  luaunit.assertEquals(veafCampaignLogistics.counters.lost, 1)
  luaunit.assertEquals(#veafCampaignLogistics.deliveries, 0)
end

function TestCampaignStaging:test_a_zone_cut_off_that_is_repaired_anyway_is_staged_too()
  start({ network = { isolated_seconds = 600 } })
  destroyAllBuildingsOf("Tkvarcheli")
  local senaki = veafCampaign.zones["Senaki"]
  senaki.entry.garrison = garrison("Senaki", { 1 })
  veafCampaignLogistics.dispatchDeliveries(0)
  luaunit.assertEquals(veafCampaignLogistics.deliveries[1].staged, true)
  veafCampaignLogistics.arriveDeliveries(599)
  luaunit.assertEquals(#self.staged, 0)
  veafCampaignLogistics.arriveDeliveries(600)
  luaunit.assertEquals(#self.staged, 1)
  veafCampaignLogistics.arriveDeliveries(600 + 120)
  luaunit.assertFalse(senaki:garrisonDamaged())
end

function TestCampaignStaging:test_a_zone_that_a_convoy_reaches_by_road_is_not_staged()
  start()
  veafCampaign.zones["Zugdidi"].entry.garrison = garrison("Zugdidi", { 1 })
  veafCampaignLogistics.dispatchDeliveries(0)
  luaunit.assertNil(veafCampaignLogistics.deliveries[1].staged)
end

TestCampaignSupplyConvoys = { setUp = setUpSuite, tearDown = tearDownSuite }

function TestCampaignSupplyConvoys:test_a_convoy_carries_the_cheapest_dead_up_to_its_cap()
  luaunit.assertEquals(veafCampaign.convoyLoad({ "T-72B", "BMP-2", "Ural-375" }, 2), { "Ural-375", "BMP-2" })
  luaunit.assertEquals(veafCampaign.convoyLoad({ "T-72B", "BMP-2", "Ural-375" }, 6), { "Ural-375", "BMP-2", "T-72B" })
  luaunit.assertEquals(veafCampaign.convoyLoad({ "T-72B", "BMP-2" }, 0), { "BMP-2", "T-72B" }, "no cap: all of it")
end

function TestCampaignSupplyConvoys:test_a_group_with_an_air_defence_unit_comes_whole_whatever_the_cap()
  local dead = { "Gepard", "ZSU-23-4 Shilka", "Ural-375", "Ural-375" }
  luaunit.assertEquals(#veafCampaign.convoyLoad(dead, 2), 4)
end

function TestCampaignSupplyConvoys:test_infantry_rides_in_a_truck_for_four()
  veaf.config.era = veaf.ERA.MODERN
  local vehicles = veafCampaign.convoyVehicles({ "BMP-2", "Infantry AK", "Infantry AK", "Infantry AK", "Infantry AK", "Infantry AK" }, RED)
  luaunit.assertEquals(#vehicles, 3, "a BMP-2 and two trucks for five soldiers")
  luaunit.assertEquals(vehicles[1], "BMP-2")
  luaunit.assertNotEquals(vehicles[2], "Infantry AK")
  luaunit.assertEquals(veafCampaign.convoyVehicles({ "BMP-2" }, RED), { "BMP-2" })
end

function TestCampaignSupplyConvoys:test_what_arrives_is_the_share_of_the_vehicles_still_there()
  luaunit.assertEquals(veafCampaign.convoyWorth(24, 6, 6), 24)
  luaunit.assertEquals(veafCampaign.convoyWorth(24, 6, 3), 12)
  luaunit.assertEquals(veafCampaign.convoyWorth(24, 6, 0), 0)
  luaunit.assertEquals(veafCampaign.convoyWorth(10, 3, 2), 6, "rounded down")
  luaunit.assertEquals(veafCampaign.convoyWorth(10, 0, 0), 0)
end

--- Stand in for `veafSpawn.spawnConvoy`: records the call, puts a group of the vehicles asked for at the departure point.
local function convoyStub(self, options)
  options = options or {}
  self.spawns, self.convoyUnits, self.destroyedGroups = {}, {}, {}
  local this = self
  veafSpawn = {
    spawnedConvoys = {},
    spawnConvoy = function(spot, name, _, _, _, side, _, _, speed, _, _, destination, _, size, armor, _, _, _, armorTypes)
      table.insert(this.spawns, {
        spot = spot,
        name = name,
        side = side,
        speed = speed,
        destination = destination,
        size = size,
        armor = armor,
        types = armorTypes,
      })
      if options.fail then
        return nil
      end
      local units = {}
      for index, typeName in ipairs(armorTypes) do
        local unit = unitAt({ x = spot.x, z = spot.z }, { type = typeName })
        unit.getName = function()
          return name .. " #" .. index
        end
        table.insert(units, unit)
      end
      this.convoyUnits[name] = units
      dcs_mocks.addGroup(name, {
        getUnits = function()
          return this.convoyUnits[name]
        end,
        destroy = function()
          table.insert(this.destroyedGroups, name)
          this.convoyUnits[name] = {}
        end,
      })
      return name
    end,
  }
end

--- The convoy on the road, and its units moved to a point.
local function convoyTo(self, point)
  local record = veafCampaign.convoys[#veafCampaign.convoys]
  local moved = {}
  for index, unit in ipairs(self.convoyUnits[record.name]) do
    local moving = unitAt(point, { type = unit:getTypeName() })
    moving.getName = function()
      return record.name .. " #" .. index
    end
    table.insert(moved, moving)
  end
  self.convoyUnits[record.name] = moved
  return record
end

--- Senaki (red) with its three vehicles dead, fed by the Tkvarcheli factory, 100 km away.
local function senakiNeedsConvoys(self, dynamic, options)
  network(dynamic)
  convoyStub(self, options)
  local senaki = veafCampaign.zones["Senaki"]
  senaki.entry.garrison = garrison("Senaki", { 1, 2, 3 })
  return senaki
end

function TestCampaignSupplyConvoys:test_a_delivery_leaves_its_source_as_a_convoy_paid_at_the_order()
  local senaki = senakiNeedsConvoys(self, { network = { convoy_units = 2 } })
  local before = veafCampaignLogistics.stock("red")
  veafCampaignLogistics.dispatchDeliveries(0)
  luaunit.assertEquals(#self.spawns, 1)
  local spawn = self.spawns[1]
  luaunit.assertEquals(spawn.types, { "Ural-375", "BMP-2" }, "the cheapest two of the dead")
  local factory = veafCampaign.zones["Tkvarcheli"]:getCenter()
  luaunit.assertEquals({ spawn.spot.x, spawn.spot.z }, { factory.x, factory.z })
  luaunit.assertEquals(spawn.destination, "CAMPAIGN Senaki")
  luaunit.assertEquals(spawn.side, RED)
  luaunit.assertNil(spawn.size, "no transport company: what drives is what is paid for")
  luaunit.assertEquals(veafCampaignLogistics.stock("red"), before - 6)
  luaunit.assertNotNil(veafCampaignLogistics.deliveries[1].convoy)
  luaunit.assertEquals(veafCampaignLogistics.deliveries[1].cost, 6)
  luaunit.assertTrue(senaki:garrisonDamaged(), "nothing is brought back before it arrives")
end

-- FIX-CAMPAIGN-CONVOY-SPEED: a supply convoy drives at `supply_speed`, not at the assault's
function TestCampaignSupplyConvoys:test_a_supply_convoy_drives_at_supply_speed()
  senakiNeedsConvoys(self, { assault_speed = 30, supply_speed = 80 })
  veafCampaignLogistics.dispatchDeliveries(0)
  luaunit.assertEquals(self.spawns[1].speed, 80)
end

function TestCampaignSupplyConvoys:test_the_convoy_is_a_supply_record_and_no_assault()
  senakiNeedsConvoys(self)
  veafCampaignLogistics.dispatchDeliveries(0)
  local record = veafCampaign.convoys[1]
  luaunit.assertEquals({ record.kind, record.side, record.from, record.to }, { "supply", "red", "Tkvarcheli", "Senaki" })
  luaunit.assertEquals(veafCampaign.convoysUnderway("red"), 0, "it takes no place under the assault cap")
  luaunit.assertNotNil(record.timeout, "it has a time to arrive")
end

function TestCampaignSupplyConvoys:test_a_convoy_on_the_road_brings_nothing()
  local senaki = senakiNeedsConvoys(self)
  veafCampaignLogistics.dispatchDeliveries(0)
  convoyTo(self, { x = 150000, z = 0 })
  veafCampaignLogistics.arriveDeliveries(5000)
  luaunit.assertTrue(senaki:garrisonDamaged())
  luaunit.assertEquals(#veafCampaignLogistics.deliveries, 1)
end

function TestCampaignSupplyConvoys:test_the_convoy_that_arrives_repairs_the_zone_and_leaves_the_world()
  local senaki = senakiNeedsConvoys(self)
  veafCampaignLogistics.dispatchDeliveries(0)
  local record = convoyTo(self, senaki:getCenter())
  veafCampaignLogistics.arriveDeliveries(5000)
  luaunit.assertFalse(senaki:garrisonDamaged())
  luaunit.assertEquals(#veafCampaignLogistics.deliveries, 0)
  luaunit.assertEquals(veafCampaignLogistics.counters.arrived, 1)
  luaunit.assertEquals(self.destroyedGroups, { record.name })
  luaunit.assertTrue(record.ended)
end

function TestCampaignSupplyConvoys:test_a_convoy_halted_just_outside_the_radius_has_arrived()
  local senaki = senakiNeedsConvoys(self)
  veafCampaignLogistics.dispatchDeliveries(0)
  local center = senaki:getCenter()
  convoyTo(self, { x = center.x + 2080, z = center.z }) -- the 2.04 to 2.08 km the assaults halted at
  veafCampaignLogistics.arriveDeliveries(5000)
  luaunit.assertFalse(senaki:garrisonDamaged())
end

function TestCampaignSupplyConvoys:test_a_destroyed_convoy_brings_nothing_and_its_points_are_lost()
  local senaki = senakiNeedsConvoys(self)
  veafCampaignLogistics.dispatchDeliveries(0)
  local paid = veafCampaignLogistics.stock("red")
  local record = veafCampaign.convoys[1]
  self.convoyUnits[record.name] = {}
  veafCampaign.refreshConvoy(record)
  dcs_mocks.logs = {}
  veafCampaignLogistics.arriveDeliveries(5000)
  luaunit.assertTrue(senaki:garrisonDamaged())
  luaunit.assertEquals(#veafCampaignLogistics.deliveries, 0)
  luaunit.assertEquals(veafCampaignLogistics.stock("red"), paid, "nothing comes back")
  luaunit.assertEquals(veafCampaignLogistics.counters.lost, 1)
  luaunit.assertEquals(#dcs_mocks.findLog("the red supply convoy for %[Senaki%] was destroyed on the way: 12 point%(s%) lost"), 1)
end

function TestCampaignSupplyConvoys:test_a_destroyed_convoy_is_not_sent_again_at_once()
  local senaki = senakiNeedsConvoys(self)
  veafCampaignLogistics.dispatchDeliveries(0)
  local record = veafCampaign.convoys[1]
  self.convoyUnits[record.name] = {}
  veafCampaign.refreshConvoy(record)
  veafCampaignLogistics.arriveDeliveries(5000)
  veafCampaignLogistics.dispatchDeliveries(5010)
  luaunit.assertEquals(#self.spawns, 1, "the zone waits for a later round")
  veafCampaignLogistics.dispatchDeliveries(5000 + veafCampaign.setting("network", "hop_seconds"))
  luaunit.assertEquals(#self.spawns, 2)
  luaunit.assertTrue(senaki:garrisonDamaged())
end

function TestCampaignSupplyConvoys:test_a_convoy_that_lost_a_vehicle_brings_the_share_that_is_left()
  local senaki = senakiNeedsConvoys(self)
  veafCampaignLogistics.dispatchDeliveries(0)
  local record = convoyTo(self, senaki:getCenter())
  table.remove(self.convoyUnits[record.name], 1) -- the Ural: 1 vehicle of 3 gone
  local paid = veafCampaignLogistics.stock("red")
  veafCampaignLogistics.arriveDeliveries(5000)
  -- 12 points for 3 vehicles, 2 arrive: 8 points, the Ural (2) and the BMP-2 (4) come back, 2 go to the stock
  local units = senaki.entry.garrison[1].units
  luaunit.assertEquals({ units[1].alive, units[2].alive, units[3].alive }, { false, true, true })
  luaunit.assertEquals(veafCampaignLogistics.stock("red"), paid + 2)
end

function TestCampaignSupplyConvoys:test_the_convoy_waits_at_the_door_while_the_zone_is_under_fire()
  local senaki = senakiNeedsConvoys(self)
  veafCampaignLogistics.dispatchDeliveries(0)
  local record = convoyTo(self, senaki:getCenter())
  senaki.lastLossAt = 4900
  veafCampaignLogistics.arriveDeliveries(5000)
  luaunit.assertTrue(senaki:garrisonDamaged())
  luaunit.assertEquals(#veafCampaignLogistics.deliveries, 1, "kept")
  luaunit.assertNotEquals(record.ended, true)
  veafCampaignLogistics.arriveDeliveries(5700)
  luaunit.assertFalse(senaki:garrisonDamaged())
end

function TestCampaignSupplyConvoys:test_the_convoy_waits_while_an_enemy_convoy_stands_at_the_gates()
  local senaki = senakiNeedsConvoys(self)
  veafCampaignLogistics.dispatchDeliveries(0)
  convoyTo(self, senaki:getCenter())
  local center = senaki:getCenter()
  enemyConvoyAt("assault", "blue", { x = center.x + 2200, z = center.z })
  veafCampaignLogistics.arriveDeliveries(5000)
  luaunit.assertTrue(senaki:garrisonDamaged())
  luaunit.assertEquals(#veafCampaignLogistics.deliveries, 1)
end

function TestCampaignSupplyConvoys:test_an_enemy_supply_convoy_is_no_threat_at_the_gates()
  local senaki = senakiNeedsConvoys(self)
  veafCampaignLogistics.dispatchDeliveries(0)
  local center = senaki:getCenter()
  enemyConvoyAt("blue supply", "blue", { x = center.x + 1000, z = center.z })
  veafCampaign.convoys[#veafCampaign.convoys].kind = "supply"
  luaunit.assertNil(veafCampaignLogistics.enemyAtTheGates(senaki, "red"))
end

function TestCampaignSupplyConvoys:test_a_zone_lost_meanwhile_turns_the_convoy_back()
  local senaki = senakiNeedsConvoys(self)
  veafCampaignLogistics.dispatchDeliveries(0)
  local record = convoyTo(self, { x = 120000, z = 0 })
  senaki.entry.owner = "blue"
  local paid = veafCampaignLogistics.stock("red")
  veafCampaignLogistics.arriveDeliveries(5000)
  luaunit.assertEquals(#veafCampaignLogistics.deliveries, 0)
  luaunit.assertTrue(record.ended)
  luaunit.assertEquals(self.destroyedGroups, { record.name })
  luaunit.assertEquals(veafCampaignLogistics.stock("red"), paid + 12, "its survivors' points go back to the stock")
  luaunit.assertEquals(veafCampaignLogistics.counters.lost, 1)
end

function TestCampaignSupplyConvoys:test_a_convoy_that_does_not_arrive_in_time_is_retired_and_refunded()
  senakiNeedsConvoys(self)
  timer.setTime(0)
  veafCampaignLogistics.dispatchDeliveries(0)
  local record = convoyTo(self, { x = 150000, z = 0 })
  local paid = veafCampaignLogistics.stock("red")
  timer.setTime(record.timeout + 10)
  veafCampaign.checkConvoyGoal(record, record.timeout + 10)
  luaunit.assertTrue(record.ended, "a supply convoy is retired on its timeout, its target being its side's is no reason")
  luaunit.assertEquals(veafCampaignLogistics.stock("red"), paid + 12)
  luaunit.assertNil(veafCampaign.failures["convoy red Senaki"], "no failure is recorded against the target")
  veafCampaignLogistics.arriveDeliveries(record.timeout + 20)
  luaunit.assertEquals(#veafCampaignLogistics.deliveries, 0)
end

function TestCampaignSupplyConvoys:test_a_supply_convoy_is_not_a_garrison_when_its_side_takes_a_zone()
  local senaki = senakiNeedsConvoys(self)
  veafCampaignLogistics.dispatchDeliveries(0)
  local record = convoyTo(self, senaki:getCenter())
  senaki.groundHolders = function() -- the search the capture ran found the convoy in the zone
    local holders = {}
    for _, unit in ipairs(self.convoyUnits[record.name]) do
      table.insert(holders, { name = unit:getName() })
    end
    return holders
  end
  local garrisonBefore = senaki.entry.garrison
  luaunit.assertFalse(veafCampaign.absorbConvoy(senaki, "red"))
  luaunit.assertEquals(senaki.entry.garrison, garrisonBefore)
end

function TestCampaignSupplyConvoys:test_a_factory_repairing_itself_has_nothing_to_drive()
  network()
  convoyStub(self)
  local factory = veafCampaign.zones["Tkvarcheli"]
  factory.entry.garrison = garrison("Tkvarcheli", { 1 })
  veafCampaignLogistics.dispatchDeliveries(0)
  luaunit.assertEquals(#self.spawns, 0)
  luaunit.assertNil(veafCampaignLogistics.deliveries[1].convoy)
  luaunit.assertEquals(veafCampaignLogistics.deliveries[1].at, veafCampaign.setting("network", "staging_seconds"), "the floor")
end

function TestCampaignSupplyConvoys:test_a_cap_of_zero_keeps_the_timed_delivery()
  local senaki = senakiNeedsConvoys(self, { network = { convoy_units = 0 } })
  veafCampaignLogistics.dispatchDeliveries(0)
  luaunit.assertEquals(#self.spawns, 0)
  luaunit.assertEquals(veafCampaignLogistics.deliveries[1].at, 1200)
  luaunit.assertEquals(veafCampaignLogistics.deliveries[1].cost, 12, "the whole group, as before")
  veafCampaignLogistics.arriveDeliveries(1200)
  luaunit.assertFalse(senaki:garrisonDamaged())
end

function TestCampaignSupplyConvoys:test_a_convoy_that_cannot_be_spawned_falls_back_to_the_timed_delivery()
  local senaki = senakiNeedsConvoys(self, { network = { convoy_units = 2 } }, { fail = true })
  veafCampaignLogistics.dispatchDeliveries(0)
  luaunit.assertEquals(#self.spawns, 1)
  luaunit.assertNil(veafCampaignLogistics.deliveries[1].convoy)
  luaunit.assertEquals(veafCampaignLogistics.deliveries[1].at, 1200)
  veafCampaignLogistics.arriveDeliveries(1200)
  luaunit.assertEquals({ senaki:countUnits() }, { 2, 3 }, "what the convoy would have carried")
end

function TestCampaignSupplyConvoys:test_a_big_need_makes_several_convoys_one_after_the_other()
  local senaki = senakiNeedsConvoys(self, { network = { convoy_units = 2 } })
  veafCampaignLogistics.dispatchDeliveries(0)
  veafCampaignLogistics.dispatchDeliveries(10)
  luaunit.assertEquals(#self.spawns, 1, "one convoy at a time for a zone")
  convoyTo(self, senaki:getCenter())
  veafCampaignLogistics.arriveDeliveries(5000)
  luaunit.assertEquals({ senaki:countUnits() }, { 2, 3 })
  veafCampaignLogistics.dispatchDeliveries(5010)
  luaunit.assertEquals(#self.spawns, 2)
  luaunit.assertEquals(self.spawns[2].types, { "T-72B" })
end

function TestCampaignSupplyConvoys:test_the_players_zones_are_supplied_by_convoy_too()
  network()
  convoyStub(self)
  veafCampaign.zones["Kobuleti"].entry.kind = "factory"
  veafCampaign.zones["Kobuleti"].entry.structures =
    { { alive = true, x = 0, z = 0 }, { alive = true, x = 0, z = 0 }, { alive = true, x = 0, z = 0 } }
  veafCampaign.zones["Poti"].entry.garrison = garrison("Poti", { 1 })
  veafCampaignLogistics.dispatchDeliveries(0)
  luaunit.assertEquals(#self.spawns, 1)
  luaunit.assertEquals(self.spawns[1].side, BLUE)
  luaunit.assertEquals(veafCampaign.convoys[1].side, "blue")
end

-- FIX-CAMPAIGN-RESTART-STOCKS 01: a restart paid a supply convoy back twice, and gave its vehicles to the reserve

--- Restart the campaign from its save, `change` applied to the saved text first.
local function restart(self, change)
  luaunit.assertTrue(veafCampaign.writeState())
  if change then
    for path, content in pairs(self.files) do
      self.files[path] = change(content)
    end
  end
  start({ resources = { per_hour = 0 } })
end

--- A supply convoy of Senaki on the road, and what red held before it was paid.
local function supplyOnTheRoad(self)
  memoryFileSystem(self)
  senakiNeedsConvoys(self)
  veafCampaign.data.sides = { red = { reserve = { armor = 1 } } }
  local before = veafCampaignLogistics.stock("red")
  veafCampaignLogistics.dispatchDeliveries(0)
  luaunit.assertEquals(veafCampaignLogistics.stock("red"), before - 12)
  return veafCampaign.convoys[1], before
end

function TestCampaignSupplyConvoys:test_a_restart_pays_a_supply_convoy_back_once_and_leaves_the_reserve()
  local _, before = supplyOnTheRoad(self)
  restart(self)
  luaunit.assertEquals(veafCampaignLogistics.stock("red"), before)
  luaunit.assertEquals(veafCampaign.reserveOf("red"), { armor = 1 })
end

function TestCampaignSupplyConvoys:test_a_save_of_before_the_kind_knows_a_supply_convoy_by_its_name()
  local record, before = supplyOnTheRoad(self)
  record.name = record.name .. " 2" -- a second convoy on the same axis
  self.convoyUnits[record.name] = self.convoyUnits["Tkvarcheli - Senaki supply"]
  dcs_mocks.addGroup(record.name, {
    getUnits = function()
      return self.convoyUnits[record.name]
    end,
  })
  local removed = 0
  restart(self, function(content)
    local text, count = string.gsub(content, '%["kind"%]="supply",?', "")
    removed = removed + count
    return text
  end)
  luaunit.assertTrue(removed > 0, "the save says the kind")
  luaunit.assertEquals(veafCampaignLogistics.stock("red"), before)
  luaunit.assertEquals(veafCampaign.reserveOf("red"), { armor = 1 })
end

function TestCampaignSupplyConvoys:test_a_restart_still_brings_an_assault_convoy_home()
  memoryFileSystem(self)
  senakiNeedsConvoys(self)
  veafCampaign.data.sides = { blue = { reserve = { armor = 1 } } }
  local before = veafCampaignLogistics.stock("blue")
  enemyConvoyAt("Poti - Senaki assault", "blue", { x = 70000, z = 0 })
  restart(self)
  luaunit.assertEquals(veafCampaignLogistics.stock("blue"), before + veafCampaign.unitsPrice({ "M-2 Bradley" }))
  luaunit.assertEquals(veafCampaign.reserveOf("blue").armor, 2)
end

function TestCampaignSupplyConvoys:test_a_last_save_that_finds_no_unit_in_the_world_still_pays_the_delivery_back()
  local record, before = supplyOnTheRoad(self)
  self.convoyUnits[record.name] = {}
  restart(self)
  luaunit.assertEquals(veafCampaignLogistics.stock("red"), before)
end

function TestCampaignSupplyConvoys:test_a_convoy_ended_before_the_network_looks_is_not_paid_back_by_the_save()
  local record, before = supplyOnTheRoad(self)
  veafCampaign.retireConvoy(record, "not arrived") -- refunds its survivors at once
  luaunit.assertEquals(veafCampaignLogistics.stock("red"), before)
  luaunit.assertEquals(#veafCampaignLogistics.deliveries, 1, "the network has not looked yet")
  restart(self)
  luaunit.assertEquals(veafCampaignLogistics.stock("red"), before)
end

-- ---------------------------------------------------------------------------
-- Paid spawns (ticket 14)
-- ---------------------------------------------------------------------------
TestCampaignPaidSpawns = { setUp = setUpSuite, tearDown = tearDownSuite }

function TestCampaignPaidSpawns:test_the_campaign_sets_the_gate()
  start()
  luaunit.assertEquals(veafSpawn.spawnGate, veafCampaignLogistics.spawnGate)
  luaunit.assertEquals(veafSpawn.spawnPaid, veafCampaignLogistics.spawnPaid)
end

--- A group spawned, with units of those types; `self.destroyed` lists what is taken away.
local function spawned(self, name, types)
  self.destroyed = self.destroyed or {}
  local this = self
  dcs_mocks.addGroup(name, {
    getUnits = function()
      local units = {}
      for index, typeName in ipairs(types) do
        table.insert(units, unitAt({ x = 10 * index }, { type = typeName }))
      end
      return units
    end,
    destroy = function()
      table.insert(this.destroyed, name)
    end,
  })
end

function TestCampaignPaidSpawns:test_a_blue_spawn_pays_its_units_in_credits()
  start()
  veafCampaignEconomy.credits = 500
  luaunit.assertTrue(veafCampaignLogistics.spawnGate("armoredPlatoon", { side = BLUE }, BLUE))
  -- a random platoon: what it drew is what it costs, 6 + 6 + 4 points, 6 credits a point
  spawned(self, "armor 1", { "T-72B", "T-72B", "BMP-2" })
  veafCampaignLogistics.spawnPaid("armoredPlatoon", { side = BLUE }, "armor 1", BLUE)
  luaunit.assertEquals(veafCampaignEconomy.credits, 500 - 16 * 6)
  luaunit.assertEquals(veafCampaignLogistics.counters.spawnsCharged, 1)
  luaunit.assertEquals(#messagesContaining("armoredPlatoon: 3 unit(s), 96 credits charged, balance 404"), 1)
end

function TestCampaignPaidSpawns:test_short_of_credits_the_spawn_stands_whole_and_the_side_goes_into_debt()
  start()
  veafCampaignEconomy.credits = 100
  self.destroyed = {} -- luaunit keeps the suite's table from one test to the next
  spawned(self, "armor 2", { "T-72B", "T-72B", "T-72B" })
  veafCampaignLogistics.spawnPaid("armoredPlatoon", { side = BLUE }, "armor 2", BLUE)
  luaunit.assertEquals(self.destroyed, {}) -- never cut in part
  luaunit.assertEquals(veafCampaignEconomy.credits, -8)
  luaunit.assertEquals(#messagesContaining("is in debt: -8 credits"), 1)
  -- in debt, nothing more
  luaunit.assertFalse(veafCampaignLogistics.spawnGate("armoredPlatoon", { side = BLUE }, BLUE))
  luaunit.assertEquals(#messagesContaining("armoredPlatoon refused: the coalition (blue) has -8 credits"), 1)
  -- a gain pays the debt off first
  veafCampaignEconomy.earn(10)
  luaunit.assertEquals(veafCampaignEconomy.credits, 2)
  luaunit.assertTrue(veafCampaignLogistics.spawnGate("armoredPlatoon", { side = BLUE }, BLUE))
end

function TestCampaignPaidSpawns:test_with_nothing_at_all_it_is_refused_before_anything_spawns()
  start()
  veafCampaignEconomy.credits = 0
  luaunit.assertFalse(veafCampaignLogistics.spawnGate("cap", { side = BLUE }, BLUE))
  luaunit.assertEquals(#messagesContaining("cap refused: the coalition (blue) has 0 credits"), 1)
end

function TestCampaignPaidSpawns:test_a_red_spawn_pays_its_units_from_red_resources_into_debt_if_need_be()
  start()
  veafCampaignLogistics.stocks.red = 20
  spawned(self, "armor 3", { "T-72B", "BMP-2" })
  veafCampaignLogistics.spawnPaid("armoredPlatoon", { side = RED }, "armor 3", BLUE)
  luaunit.assertEquals(veafCampaignLogistics.stock("red"), 10)
  spawned(self, "armor 4", { "T-72B", "T-72B" })
  veafCampaignLogistics.spawnPaid("armoredPlatoon", { side = RED }, "armor 4", BLUE)
  luaunit.assertEquals(veafCampaignLogistics.stock("red"), -2)
  luaunit.assertFalse(veafCampaignLogistics.spawnGate("armoredPlatoon", { side = RED }, BLUE))
  luaunit.assertEquals(#messagesContaining("armoredPlatoon refused: red has -2 resource points"), 1)
end

function TestCampaignPaidSpawns:test_a_side_in_debt_pays_nothing_else()
  start()
  veafCampaignLogistics.stocks.red = -2
  luaunit.assertFalse(veafCampaignLogistics.canPay("red", 1))
  luaunit.assertFalse(veafCampaignLogistics.canPay("red", 1, "essential"))
  -- what "partial" pays when there is nothing is nothing: a debt never grows by it, nor shrinks
  luaunit.assertTrue(veafCampaignLogistics.pay("red", 30, "partial"))
  luaunit.assertEquals(veafCampaignLogistics.stock("red"), -2)
  -- a CAP is paid from the air stock (FEAT-CAMPAIGN-AIR-ECONOMY): in debt too, it pays nothing else
  veafCampaignLogistics.airStocks.red = -2
  veafCampaignOps.maintainCaps("red")
  luaunit.assertEquals(#self.flights, 0)
end

function TestCampaignPaidSpawns:test_a_command_that_puts_no_unit_into_play_is_free()
  start()
  veafCampaignEconomy.credits = 0
  luaunit.assertTrue(veafCampaignLogistics.spawnGate("smoke", { side = BLUE }, BLUE))
  luaunit.assertTrue(veafCampaignLogistics.spawnGate("teleport", { side = BLUE }, BLUE))
  veafCampaignLogistics.spawnPaid("teleport", { side = BLUE }, "anything", BLUE)
  luaunit.assertEquals(veafCampaignEconomy.credits, 0)
end

function TestCampaignPaidSpawns:test_what_a_paid_spawn_left_standing_comes_home_at_the_next_load()
  memoryFileSystem(self)
  start()
  veafCampaignEconomy.credits = 1000
  spawned(self, "armor 5", { "T-72B", "BMP-2" })
  veafCampaignLogistics.spawnPaid("armoredPlatoon", { side = BLUE }, "armor 5", BLUE)
  veafCampaignLogistics.stocks.blue = 100
  veafCampaign.writeState()
  start()
  luaunit.assertEquals(veafCampaignLogistics.stock("blue"), 110)
end

-- ---------------------------------------------------------------------------
-- Demolition team (ticket 15)
-- ---------------------------------------------------------------------------
TestCampaignSappers = { setUp = setUpSuite, tearDown = tearDownSuite }

--- A CTLD 2 troop manager with one blue group dropped, of that template, its unit where `self.position` says.
local function dropTroops(self, groupName, template)
  self.position = { x = 0, z = 0 }
  self.routes = {}
  local this = self
  CTLDTroopManager = {
    getInstance = function()
      return {
        _droppedGroups = { [BLUE] = { groupName } },
        _droppedTemplates = { [groupName] = { key = template, name = template, weight = 200, total = 2 } },
      }
    end,
  }
  dcs_mocks.addGroup(groupName, {
    getUnits = function()
      return { unitAt(this.position) }
    end,
    getController = function()
      return {
        setTask = function(_, task)
          table.insert(this.routes, task)
        end,
      }
    end,
  })
end

function TestCampaignSappers:test_they_blow_up_the_factory_in_range()
  start()
  local factory = veafCampaign.zones["Tkvarcheli"]
  local row = factory:structuresCenter()
  dropTroops(self, "Sappers #1", "Sappers")
  self.position = { x = row.x - 3000, z = row.z }
  veafCampaignLogistics.followSappers(0)
  luaunit.assertEquals(veafCampaignLogistics.sappers["Sappers #1"].zone, "Tkvarcheli")
  luaunit.assertEquals(#self.routes, 1)
  self.position = { x = row.x - 100, z = row.z }
  veafCampaignLogistics.followSappers(600)
  luaunit.assertEquals(veafCampaignLogistics.sappers["Sappers #1"].plantedAt, 600)
  luaunit.assertEquals(#self.routes, 2) -- walking back to where they were dropped
  veafCampaignLogistics.followSappers(719)
  luaunit.assertEquals(#dcs_mocks.effects, 0)
  dcs_mocks.currentTime = 720
  veafCampaignLogistics.followSappers(720)
  luaunit.assertEquals(#dcs_mocks.effects, 3)
  luaunit.assertEquals(dcs_mocks.effects[1].kind, "explosion")
  local credits = veafCampaignEconomy.credits
  veafCampaign.onUnitDead({ initiator = { unitName = "Tkvarcheli building #1" } })
  luaunit.assertEquals(veafCampaignEconomy.credits, credits + 100)
  luaunit.assertEquals(veafCampaignLogistics.counters.demolished, 1)
end

function TestCampaignSappers:test_no_factory_in_range_they_stay()
  start({ demolition = { range = 1000 } })
  dropTroops(self, "Sappers #2", "Sappers")
  veafCampaignLogistics.followSappers(0)
  luaunit.assertNil(veafCampaignLogistics.sappers["Sappers #2"].zone)
  luaunit.assertEquals(#self.routes, 0)
  luaunit.assertEquals(#messagesContaining("no enemy factory within 1 km"), 1)
end

function TestCampaignSappers:test_other_troops_are_left_alone()
  start()
  dropTroops(self, "Squad #3", "Standard Group")
  veafCampaignLogistics.followSappers(0)
  luaunit.assertNil(veafCampaignLogistics.sappers["Squad #3"])
end

-- ---------------------------------------------------------------------------
-- Warehouse stocks (ticket 16)
-- ---------------------------------------------------------------------------
TestCampaignWarehouse = { setUp = setUpSuite, tearDown = tearDownSuite }

--- Airfields whose warehouses hold what `self.stocks[airbase]` says, and record what they are told.
local function warehouses(self)
  self.stocks = { ["Kobuleti"] = { ["weapons.missiles.AIM_9"] = 30, ["weapons.bombs.Mk_82"] = 4 }, ["Senaki-Kolkhi"] = {} }
  self.set = {}
  local this = self
  Airbase.getByName = function(name)
    return {
      getID = function()
        return 1
      end,
      getPoint = function()
        return { x = 0, y = 0, z = 0 }
      end,
      getWarehouse = function()
        local stock = this.stocks[name] or {}
        this.stocks[name] = stock
        return {
          getInventory = function()
            return { weapon = stock, aircraft = {}, liquids = {} }
          end,
          removeItem = function(_, item, count)
            stock[item] = stock[item] - count
          end,
          addItem = function(_, item, count)
            stock[item] = (stock[item] or 0) + count
          end,
          setItem = function(_, item, count)
            table.insert(this.set, { name, item, count })
            stock[item] = count
          end,
        }
      end,
    }
  end
end

local function pilot(name, point, options)
  dcs_mocks.addUnit(name, unitAt(point, options))
end

function TestCampaignWarehouse:test_a_helicopter_carries_weapons_from_one_airfield_to_another()
  start()
  warehouses(self)
  self.stocks["Poti"] = nil
  veafCampaign.zones["Poti"].entry.airbase = "Poti"
  pilot("Huey", { x = 100 }, { category = Unit.Category.HELICOPTER })
  veafCampaignLogistics.loadWeapons("Huey")
  luaunit.assertEquals(self.stocks["Kobuleti"]["weapons.missiles.AIM_9"], 20)
  luaunit.assertEquals(self.stocks["Kobuleti"]["weapons.bombs.Mk_82"], 0)
  luaunit.assertEquals(veafCampaignLogistics.cargo["Huey"].total, 14)
  -- not at the airfield it loaded at
  veafCampaignLogistics.unloadWeapons("Huey")
  luaunit.assertNotNil(veafCampaignLogistics.cargo["Huey"])
  pilot("Huey", { x = 50000 }, { category = Unit.Category.HELICOPTER })
  local credits = veafCampaignEconomy.credits
  veafCampaignLogistics.unloadWeapons("Huey")
  luaunit.assertEquals(self.stocks["Poti"]["weapons.missiles.AIM_9"], 10)
  luaunit.assertEquals(self.stocks["Poti"]["weapons.bombs.Mk_82"], 4)
  luaunit.assertNil(veafCampaignLogistics.cargo["Huey"])
  luaunit.assertEquals(veafCampaignEconomy.credits, credits + 50)
end

function TestCampaignWarehouse:test_weapons_carried_back_and_forth_pay_once_per_new_airfield()
  start()
  warehouses(self)
  self.stocks["Poti"] = { ["weapons.missiles.AIM_9"] = 30 }
  veafCampaign.zones["Poti"].entry.airbase = "Poti"
  local credits = veafCampaignEconomy.credits
  local function trip(fromX, toX)
    pilot("Huey", { x = fromX }, { category = Unit.Category.HELICOPTER })
    veafCampaignLogistics.loadWeapons("Huey")
    pilot("Huey", { x = toX }, { category = Unit.Category.HELICOPTER })
    veafCampaignLogistics.unloadWeapons("Huey")
  end
  trip(100, 50000)
  trip(50000, 100)
  trip(100, 50000)
  -- Poti, Kobuleti, then Poti again: the last one is a delivery already paid
  luaunit.assertEquals(veafCampaignEconomy.credits, credits + 100)
  -- a new life starts afresh
  veafCampaignLogistics.onAircraftGone({ initiator = { unitName = "Huey" } })
  trip(100, 50000)
  luaunit.assertEquals(veafCampaignEconomy.credits, credits + 150)
end

function TestCampaignWarehouse:test_a_fighter_or_an_aircraft_in_flight_carries_nothing()
  start()
  warehouses(self)
  pilot("Viper", { x = 100 }, { category = Unit.Category.AIRPLANE })
  veafCampaignLogistics.loadWeapons("Viper")
  luaunit.assertNil(veafCampaignLogistics.cargo["Viper"])
  pilot("Huey", { x = 100 }, { category = Unit.Category.HELICOPTER, inAir = true })
  veafCampaignLogistics.loadWeapons("Huey")
  luaunit.assertNil(veafCampaignLogistics.cargo["Huey"])
  pilot("Herc", { x = 100 }, { category = Unit.Category.AIRPLANE, attributes = { Transports = true } })
  veafCampaignLogistics.loadWeapons("Herc")
  luaunit.assertNotNil(veafCampaignLogistics.cargo["Herc"])
end

function TestCampaignWarehouse:test_the_cargo_is_lost_with_the_aircraft()
  start()
  warehouses(self)
  pilot("Huey", { x = 100 }, { category = Unit.Category.HELICOPTER })
  veafCampaignLogistics.loadWeapons("Huey")
  veafCampaignLogistics.onAircraftGone({ initiator = { unitName = "Huey" } })
  luaunit.assertNil(veafCampaignLogistics.cargo["Huey"])
end

-- FIX-CAMPAIGN-RESTART-STOCKS 02: the weapons aboard an aircraft were in no part of the save
function TestCampaignWarehouse:test_the_weapons_aboard_are_saved_at_the_airfield_they_come_from()
  memoryFileSystem(self)
  start()
  warehouses(self)
  pilot("Huey", { x = 100 }, { category = Unit.Category.HELICOPTER })
  veafCampaignLogistics.loadWeapons("Huey")
  local kobuleti = self.stocks["Kobuleti"]
  kobuleti["weapons.bombs.Mk_82"] = nil -- the last ones are aboard, and the warehouse lists the weapon no more
  luaunit.assertTrue(veafCampaign.writeState())
  luaunit.assertEquals(kobuleti, { ["weapons.missiles.AIM_9"] = 20 }, "the save changes nothing in the warehouse")
  luaunit.assertEquals(veafCampaignLogistics.cargo["Huey"].total, 14, "nor aboard")
  start()
  luaunit.assertEquals(kobuleti, { ["weapons.missiles.AIM_9"] = 30, ["weapons.bombs.Mk_82"] = 4 })
  luaunit.assertEquals(veafCampaignLogistics.cargo, {})
end

function TestCampaignWarehouse:test_the_weapons_aboard_do_not_go_to_the_enemy_that_took_their_airfield()
  start()
  warehouses(self)
  veafCampaign.zones["Poti"].entry.airbase = "Poti"
  pilot("Huey", { x = 100 }, { category = Unit.Category.HELICOPTER })
  veafCampaignLogistics.loadWeapons("Huey")
  veafCampaign.zones["Kobuleti"].entry.owner = "red"
  local zones = veafCampaign.stateTable().zones
  luaunit.assertEquals(zones["Kobuleti"].warehouse.weapon["weapons.missiles.AIM_9"], 20)
  luaunit.assertEquals(zones["Poti"].warehouse.weapon, { ["weapons.missiles.AIM_9"] = 10, ["weapons.bombs.Mk_82"] = 4 })
end

function TestCampaignWarehouse:test_weapons_unloaded_or_lost_do_not_come_back_with_the_save()
  start()
  warehouses(self)
  pilot("Huey", { x = 100 }, { category = Unit.Category.HELICOPTER })
  veafCampaignLogistics.loadWeapons("Huey")
  veafCampaignLogistics.onAircraftGone({ initiator = { unitName = "Huey" } })
  local saved = veafCampaign.stateTable().zones["Kobuleti"].warehouse
  luaunit.assertEquals(saved.weapon, { ["weapons.missiles.AIM_9"] = 20, ["weapons.bombs.Mk_82"] = 0 })
end

function TestCampaignWarehouse:test_the_counts_are_restored_at_the_load_an_unlimited_one_left()
  warehouses(self)
  veafCampaign.data = data()
  veafCampaign.data.zones[1].saved_warehouse = { weapon = { ["weapons.missiles.AIM_9"] = 12, ["weapons.bombs.Mk_82"] = 1073741823 } }
  veafCampaign.initialize()
  luaunit.assertEquals(self.set, { { "Kobuleti", "weapons.missiles.AIM_9", 12 } })
  luaunit.assertEquals(veafCampaignLogistics.counters.warehousesRestored, 1)
end

-- ---------------------------------------------------------------------------
-- Strategic bombers (ticket 17)
-- ---------------------------------------------------------------------------
TestCampaignBombers = { setUp = setUpSuite, tearDown = tearDownSuite }

function TestCampaignBombers:test_a_raid_aims_at_a_factory_first()
  start({ bombers = { min_distance = 40000 } }, function(d)
    d.zones[2].kind = "factory"
  end)
  luaunit.assertEquals(veafCampaignOps.raidTarget("red").name, "Poti")
  luaunit.assertEquals(veafCampaignOps.raidTarget("blue").name, "Tkvarcheli")
end

function TestCampaignBombers:test_a_raid_never_aims_at_a_civilian_site()
  -- FIX-CAMPAIGN-DIRECTED-FOLLOWUPS 01: the Israel campaign's raid went for the refugee camp, its buildings standing
  start({ bombers = { min_distance = 40000 } }, function(d)
    d.zones[2].kind = "civilian"
  end)
  luaunit.assertTrue(veafCampaign.zones["Poti"]:structuresStanding() > 0)
  luaunit.assertNotNil(veafCampaignOps.raidTarget("red"))
  luaunit.assertNotEquals(veafCampaignOps.raidTarget("red").name, "Poti")
end

function TestCampaignBombers:test_a_target_no_airfield_can_reach_is_passed_over()
  start({ bombers = { min_distance = 90000 } }, function(d)
    d.zones[2].kind = "factory" -- Poti, 50 km from Senaki, red's only airfield: too near; Kobuleti, 100 km, is not
  end)
  luaunit.assertEquals(veafCampaignOps.raidTarget("red").name, "Kobuleti")
  start({ bombers = { min_distance = 500000 } })
  luaunit.assertNil(veafCampaignOps.raidTarget("red"))
end

function TestCampaignBombers:test_it_leaves_from_the_nearest_airfield_far_enough()
  start()
  luaunit.assertEquals(veafCampaignOps.raidOrigin("red", veafCampaign.zones["Poti"]), nil) -- Senaki is 50 km away
  luaunit.assertEquals(veafCampaignOps.raidOrigin("red", veafCampaign.zones["Kobuleti"]).name, "Senaki")
end

local function rolesFlown(self)
  local roles = {}
  for _, flight in ipairs(self.flights) do
    table.insert(roles, flight.role)
  end
  return roles
end

--- Let a raid's later flights take off: they leave `RAID_STAGGER` apart after the bomber. The zones the raid keeps
--- awake are in the world, as the beat would have put them.
local function launchPackage()
  local now = dcs_mocks.currentTime
  for _, zone in pairs(veafCampaign.zones) do
    if (zone.keepAwakeUntil or 0) > now then
      zone.awake = true
    end
  end
  dcs_mocks.runScheduled(now + 10 * veafCampaignOps.RAID_STAGGER)
  dcs_mocks.currentTime = now
end

function TestCampaignBombers:test_the_red_raid_is_a_paid_package_announced_and_posted_on_the_board()
  start({ bombers = { seconds = 60, min_distance = 50000 } })
  veafCampaignLogistics.airStocks.red = 1000
  veafCampaignOps.launchRaids("red", 0)
  veafCampaignOps.launchRaids("red", 60)
  launchPackage()
  -- nothing covers Kobuleti: no SEAD, the bomber leaves with its BARCAP; no escort by default
  luaunit.assertEquals(rolesFlown(self), { "campaign_bomber", "zone_defense" })
  luaunit.assertEquals(self.flights[1].group.units[1].type, "Tu-22M3")
  luaunit.assertEquals(veafCampaignLogistics.stock("red", "air"), 1000 - 100 - 60)
  -- Kobuleti and Poti hold as many units; Kobuleti, declared first, is the target, Senaki 100 km off the origin
  luaunit.assertEquals(#messagesContaining("Intelligence: enemy bombers are heading for Kobuleti, from Senaki"), 1)
  veafCampaignEconomy.refreshTasks()
  luaunit.assertEquals(veafCampaignEconomy.tasks[1].kind, "intercept")
  -- one out at a time
  veafCampaignOps.launchRaids("red", 120)
  luaunit.assertEquals(#self.flights, 2)
end

function TestCampaignBombers:test_a_full_stock_whose_ceiling_is_the_package_and_the_reserve_pays_the_raid()
  -- FIX-CAMPAIGN-DIRECTED-FOLLOWUPS 02: the package (100 + 60) and the reserve make the ceiling, to the point
  start({ bombers = { seconds = 60, min_distance = 50000 } }, function(d)
    d.dynamic.air = d.dynamic.air or {}
    d.dynamic.air.stock_max = 100 + 60 + 100
  end)
  local ceiling = veafCampaignLogistics.airCeiling("red")
  luaunit.assertEquals(ceiling, veafCampaignOps.raidPrice("red", false) + veafCampaign.setting("resources", "reserve"))
  veafCampaignLogistics.airStocks.red = ceiling
  veafCampaignOps.launchRaids("red", 0)
  veafCampaignOps.launchRaids("red", 60)
  launchPackage()
  luaunit.assertEquals(rolesFlown(self), { "campaign_bomber", "zone_defense" })
  luaunit.assertEquals(veafCampaignLogistics.stock("red", "air"), veafCampaign.setting("resources", "reserve"))
end

function TestCampaignBombers:test_a_raid_it_could_not_pay_is_tried_again_after_retry_seconds_not_an_hour_later()
  -- FIX-CAMPAIGN-DIRECTED-FOLLOWUPS 02: a stock that touches its ceiling between two CAP was short at the raid's one
  -- look of the hour, and the Israel campaign's raid almost never left
  start({ bombers = { seconds = 3600, retry_seconds = 300, min_distance = 50000 } })
  veafCampaignLogistics.airStocks.red = 150
  veafCampaignOps.launchRaids("red", 0)
  veafCampaignOps.launchRaids("red", 3600)
  luaunit.assertEquals(#self.flights, 0)
  veafCampaignLogistics.airStocks.red = 1000
  veafCampaignOps.launchRaids("red", 3660) -- not before its retry
  luaunit.assertEquals(#self.flights, 0)
  veafCampaignOps.launchRaids("red", 3900)
  launchPackage()
  luaunit.assertEquals(#self.flights, 2)
  -- the raid that left keeps its cadence: the next one is an hour after it, not a retry after it
  luaunit.assertEquals(veafCampaignOps.nextRaid.red, 3900 + 3600)
end

function TestCampaignBombers:test_a_raid_short_of_points_is_counted_unpaid_once_however_often_it_is_tried()
  start({ bombers = { seconds = 3600, retry_seconds = 300, min_distance = 50000 } })
  veafCampaignLogistics.airStocks.red = 150
  veafCampaignOps.launchRaids("red", 0)
  for now = 3600, 3600 + 5 * 300, 300 do
    veafCampaignOps.launchRaids("red", now)
  end
  luaunit.assertEquals(veafCampaignOps.counters.unpaid, 1)
end

--- Put a raid's flight at a point, in the air or not.
local function flightAt(name, point, inAir)
  dcs_mocks.addGroup(name, {
    getUnits = function()
      return { unitAt(point, { inAir = inAir }) }
    end,
    getID = function()
      return 77
    end,
  })
end

function TestCampaignBombers:test_the_whole_package_takes_off_from_the_ground()
  start({ bombers = { min_distance = 50000, escort = true } }, function(d)
    d.zones[1].garrison[1].units[1].type = "SA-11 Buk LN 9A310M1"
  end)
  veafCampaignLogistics.airStocks.red = 1000
  local airStarts = {}
  local spawnFlight = veafCampaignOps.spawnFlight
  veafCampaignOps.spawnFlight = function(side, aircraftRole, origin, roleName, params, altitude, airStart)
    table.insert(airStarts, airStart == true)
    return spawnFlight(side, aircraftRole, origin, roleName, params, altitude, airStart)
  end
  veafCampaignOps.sendRaid("red", veafCampaign.zones["Kobuleti"])
  launchPackage()
  veafCampaignOps.spawnFlight = spawnFlight
  -- BARCAP, SEAD, bomber and escort: none of them starts in the air (David, 2026-11-16)
  luaunit.assertEquals(airStarts, { false, false, false, false })
end

function TestCampaignBombers:test_a_raid_keeps_the_sead_zone_awake_as_well_as_its_target()
  -- measured 2026-11-16: Kobuleti, the SEAD's zone, slept while the raid on Ozurgeti flew at it
  start({ bombers = { min_distance = 50000 } })
  veafCampaignLogistics.airStocks.red = 1000
  local covering, keepAwake = veafCampaignOps.coveringAirDefence, veafCampaign.keepAwake
  veafCampaignOps.coveringAirDefence = function()
    return veafCampaign.zones["Poti"]
  end
  local kept = {}
  veafCampaign.keepAwake = function(zone, seconds)
    kept[zone.name] = seconds
  end
  local raid = veafCampaignOps.sendRaid("red", veafCampaign.zones["Kobuleti"])
  veafCampaignOps.coveringAirDefence, veafCampaign.keepAwake = covering, keepAwake
  luaunit.assertEquals(raid.seadOn, "Poti")
  luaunit.assertEquals(kept, { Kobuleti = veafCampaignOps.RAID_TIMEOUT, Poti = veafCampaignOps.RAID_TIMEOUT })
end

function TestCampaignBombers:test_the_sead_and_the_bomber_hold_together_then_push_the_bomber_behind()
  start({ bombers = { min_distance = 50000 } }, function(d)
    d.zones[1].garrison[1].units[1].type = "SA-11 Buk LN 9A310M1"
  end)
  veafCampaignLogistics.airStocks.red = 1000
  local flags = {}
  local setUserFlag = trigger.action.setUserFlag
  trigger.action.setUserFlag = function(flag, value)
    flags[flag] = value
  end
  dcs_mocks.currentTime = 1000
  local raid = veafCampaignOps.sendRaid("red", veafCampaign.zones["Kobuleti"])
  launchPackage()
  -- all of it, the bomber first, and paid at once
  luaunit.assertEquals(rolesFlown(self), { "campaign_bomber", "campaign_strike", "zone_defense" })
  luaunit.assertEquals(self.flights[2].params.task, "SEAD")
  luaunit.assertEquals(raid.seadOn, "Kobuleti")
  luaunit.assertEquals(veafCampaignLogistics.stock("red", "air"), 1000 - 100 - 60 - 60)
  -- both hold at the same point on the axis, out of Kobuleti's and Poti's reach (20 km assumed, 15 km margin)
  local seadHold, bomberHold = self.flights[2].params.hold, self.flights[1].params.hold
  luaunit.assertEquals({ seadHold.x, seadHold.z }, { 85000, 0 })
  luaunit.assertEquals({ bomberHold.x, bomberHold.z }, { 85000, 0 })
  luaunit.assertNotEquals(seadHold.flag, bomberHold.flag)
  -- in a package, the bomber flies at the SEAD's speed: it does not catch it up
  luaunit.assertEquals(self.flights[1].params.speed, veafCampaignOps.STRIKE_SPEED)
  -- the bomber is on the ground, the SEAD on its way: nobody pushes
  flightAt(raid.name, { x = 100000 }, false)
  flightAt(raid.sead, { x = 110000, y = 2500 }, true)
  veafCampaignOps.followRaid(raid, 1100)
  luaunit.assertEquals(flags, {})
  luaunit.assertNil(raid.outcome)
  -- the bomber over the hold but still climbing: not holding yet (2026-11-16: both pushed straight after take-off)
  flightAt(raid.name, { x = 86000, y = 3000 }, true)
  flightAt(raid.sead, { x = 84000, y = 2500 }, true)
  veafCampaignOps.followRaid(raid, 1150)
  luaunit.assertEquals(flags, {})
  -- the bomber holds, the SEAD not yet: still nobody, and the log says where each stands
  -- (2026-11-16: circling at 200 m/s, a flight stays some 7 km from the point; it held 10 min unseen at 5 km)
  flightAt(raid.name, { x = 93000, y = 7000 }, true)
  flightAt(raid.sead, { x = 110000, y = 2500 }, true)
  veafCampaignOps.followRaid(raid, 1200)
  luaunit.assertEquals(flags, {})
  local waiting = "waits at its hold: bomber 8 km away at 7000 m (holds), SEAD 25 km away at 2500 m"
  local seen = false
  for _, entry in ipairs(dcs_mocks.logs) do
    seen = seen or string.find(entry.text, waiting, 1, true) ~= nil
  end
  luaunit.assertTrue(seen, waiting)
  -- both hold, each on its circle 7-8 km from the point: the SEAD pushes, the bomber `package_delay` after it
  flightAt(raid.sead, { x = 78000, y = 2500 }, true)
  veafCampaignOps.followRaid(raid, 1300)
  luaunit.assertEquals(flags, { [seadHold.flag] = 1 })
  veafCampaignOps.followRaid(raid, 1329)
  luaunit.assertNil(flags[bomberHold.flag])
  veafCampaignOps.followRaid(raid, 1330)
  luaunit.assertEquals(flags[bomberHold.flag], 1)
  trigger.action.setUserFlag = setUserFlag
end

function TestCampaignBombers:test_with_its_sead_shot_down_the_bomber_pushes_alone()
  start({ bombers = { min_distance = 50000 } }, function(d)
    d.zones[1].garrison[1].units[1].type = "SA-11 Buk LN 9A310M1"
  end)
  veafCampaignLogistics.airStocks.red = 1000
  local flags = {}
  local setUserFlag = trigger.action.setUserFlag
  trigger.action.setUserFlag = function(flag, value)
    flags[flag] = value
  end
  local raid = veafCampaignOps.sendRaid("red", veafCampaign.zones["Kobuleti"])
  launchPackage()
  flightAt(raid.name, { x = 85000, y = 7000 }, true)
  dcs_mocks.addGroup(raid.sead, {
    getUnits = function()
      return {}
    end,
  })
  veafCampaignOps.followRaid(raid, 100)
  luaunit.assertEquals(flags[self.flights[1].params.hold.flag], 1)
  trigger.action.setUserFlag = setUserFlag
end

function TestCampaignBombers:test_a_raid_on_the_ground_is_not_over_until_it_has_flown()
  start({ bombers = { min_distance = 50000 } })
  veafCampaignLogistics.airStocks.red = 1000 -- a raid package is paid from the air stock
  local raid = veafCampaignOps.sendRaid("red", veafCampaign.zones["Kobuleti"])
  flightAt(raid.name, { x = 100000 }, false)
  veafCampaignOps.followRaid(raid, 1000)
  luaunit.assertNil(raid.outcome)
  flightAt(raid.name, { x = 50000 }, true)
  veafCampaignOps.followRaid(raid, 1100)
  flightAt(raid.name, { x = 100000 }, false)
  veafCampaignOps.followRaid(raid, 3000)
  luaunit.assertEquals(raid.outcome, "home")
end

function TestCampaignBombers:test_the_barcap_holds_out_of_every_enemy_air_defence()
  start(nil, function(d)
    d.zones[3].x = 200000 -- Senaki
  end)
  -- Kobuleti's own reach would put it at 50 km, over Poti; Poti's puts it 50 km beyond
  local station, origin = veafCampaignOps.barcapStation("red", veafCampaign.zones["Kobuleti"])
  luaunit.assertEquals(origin.name, "Senaki")
  luaunit.assertEquals({ station.x, station.y }, { 100000, 0 })
  -- no point of the axis is out of reach — a long-range battery at Poti covers Senaki: it holds over its own field
  start(nil, function(d)
    d.zones[2].size.long_range_sam = true
  end)
  station = veafCampaignOps.barcapStation("red", veafCampaign.zones["Kobuleti"])
  luaunit.assertEquals({ station.x, station.y }, { 100000, 0 })
end

function TestCampaignBombers:test_the_escort_flies_only_when_asked_and_starts_beside_its_bomber()
  start({ bombers = { min_distance = 50000, escort = true } })
  veafCampaignLogistics.airStocks.red = 1000
  veafCampaignOps.sendRaid("red", veafCampaign.zones["Poti"])
  launchPackage()
  luaunit.assertEquals(rolesFlown(self), { "campaign_bomber", "campaign_escort", "zone_defense" })
  local bomber, escort = self.flights[1].group.units[1], self.flights[2].group.units[1]
  luaunit.assertNotEquals({ bomber.x, bomber.y }, { escort.x, escort.y })
  luaunit.assertEquals(escort.alt - bomber.alt, veafCampaignOps.ESCORT_START_OFFSET.alt)
  luaunit.assertEquals(veafCampaignLogistics.stock("red", "air"), 1000 - 100 - 60 - 60)
end

function TestCampaignBombers:test_the_intercept_task_is_posted_at_once_even_on_a_full_board()
  start({ bombers = { min_distance = 50000 }, tasks = { count = 1 } })
  veafCampaignEconomy.refreshTasks()
  luaunit.assertEquals(#veafCampaignEconomy.tasks, 1)
  veafCampaignLogistics.airStocks.red = 1000 -- a raid package is paid from the air stock
  veafCampaignOps.sendRaid("red", veafCampaign.zones["Poti"])
  luaunit.assertEquals(#veafCampaignEconomy.tasks, 2)
  luaunit.assertEquals(veafCampaignEconomy.tasks[2].kind, "intercept")
end

function TestCampaignBombers:test_shot_down_the_intercept_task_pays()
  start({ bombers = { min_distance = 50000 } })
  veafCampaignLogistics.airStocks.red = 1000 -- a raid package is paid from the air stock
  local raid = veafCampaignOps.sendRaid("red", veafCampaign.zones["Poti"])
  veafCampaignEconomy.refreshTasks()
  local credits = veafCampaignEconomy.credits
  dcs_mocks.clearUnitsAndGroups() -- the bomber is gone
  veafCampaignOps.onFlightEvent({ id = world.event.S_EVENT_KILL, target = { unitName = raid.name .. " #1" } })
  veafCampaignOps.followRaid(raid, 100)
  luaunit.assertEquals(raid.outcome, "destroyed")
  veafCampaignEconomy.checkTasks()
  luaunit.assertEquals(veafCampaignEconomy.credits, credits + 400)
end

-- FIX-CAMPAIGN-SECOND-SERVER-FLIGHT 09: the Tu-22M3 of 2026-11-17 aborted on the ground and vanished, no death seen
function TestCampaignBombers:test_a_bomber_gone_without_a_death_is_not_a_raid_shot_down()
  start({ bombers = { min_distance = 50000 } })
  veafCampaignLogistics.airStocks.red = 1000 -- a raid package is paid from the air stock
  local raid = veafCampaignOps.sendRaid("red", veafCampaign.zones["Poti"])
  veafCampaignEconomy.refreshTasks()
  local credits = veafCampaignEconomy.credits
  dcs_mocks.clearUnitsAndGroups()
  veafCampaignOps.followRaid(raid, 100)
  luaunit.assertEquals(raid.outcome, "gone")
  luaunit.assertEquals(veafCampaignOps.counters.raidsDestroyed, 0)
  veafCampaignEconomy.checkTasks()
  luaunit.assertEquals(veafCampaignEconomy.credits, credits, "nobody shot it down")
end

function TestCampaignBombers:test_the_escort_keeps_fighting_when_its_bomber_falls_and_goes_with_it_home()
  start({ bombers = { min_distance = 50000 } })
  local destroyed = {}
  local function flight(name, alive)
    dcs_mocks.addGroup(name, {
      getUnits = function()
        return alive and { unitAt({ x = 0 }, { inAir = true }) } or {}
      end,
      destroy = function()
        table.insert(destroyed, name)
      end,
    })
  end
  local shot = { name = "bomber A", escort = "escort A", side = "red", target = "Poti", startedAt = 0 }
  flight("bomber A", false)
  flight("escort A", true)
  veafCampaignOps.onFlightEvent({ id = world.event.S_EVENT_DEAD, initiator = { unitName = "bomber A #1" } })
  veafCampaignOps.followRaid(shot, 100)
  luaunit.assertEquals(shot.outcome, "destroyed")
  luaunit.assertEquals(destroyed, {})
  local back = { name = "bomber B", escort = "escort B", side = "red", target = "Poti", startedAt = 0 }
  flight("bomber B", true)
  flight("escort B", true)
  veafCampaignOps.followRaid(back, veafCampaignOps.RAID_TIMEOUT + 1)
  luaunit.assertEquals(back.outcome, "home")
  luaunit.assertEquals(destroyed, { "bomber B", "escort B" })
end

function TestCampaignBombers:test_no_raid_when_red_cannot_pay()
  start({ bombers = { min_distance = 50000 } })
  veafCampaignLogistics.airStocks.red = 150
  luaunit.assertNil(veafCampaignOps.sendRaid("red", veafCampaign.zones["Poti"]))
  luaunit.assertEquals(#self.flights, 0)
end

function TestCampaignBombers:test_the_players_buy_a_raid()
  start({ bombers = { min_distance = 50000 } })
  veafCampaignEconomy.credits = 2000
  local stock = veafCampaignLogistics.stock("blue", "air")
  luaunit.assertTrue(veafCampaignEconomy.buy({ "bomber", "Zugdidi" }))
  launchPackage()
  luaunit.assertEquals(veafCampaignEconomy.credits, 700)
  luaunit.assertEquals(veafCampaignLogistics.stock("blue", "air"), stock)
  -- the same package as the enemy's: the bomber on the target, then a BARCAP
  luaunit.assertEquals(rolesFlown(self), { "campaign_bomber", "zone_defense" })
  -- on the garrison's cluster (its fixture stands at x 10 to 30), not on the middle of the zone
  luaunit.assertAlmostEquals(self.flights[1].params.target.x, 20, 0.01)
end

function TestCampaignBombers:test_the_package_takes_off_from_the_runway_one_flight_at_a_time()
  -- FIX-CAMPAIGN-RAID-EFFECTIVENESS 02 (David, 2026-12-08): from the runway, `RAID_STAGGER` apart, the bomber first
  start({ bombers = { min_distance = 50000, escort = true } }, function(d)
    d.zones[1].garrison[1].units[1].type = "SA-11 Buk LN 9A310M1"
  end)
  veafCampaignLogistics.airStocks.red = 1000
  dcs_mocks.currentTime = 1000
  veafCampaign.zones["Kobuleti"].awake = true
  local raid = veafCampaignOps.sendRaid("red", veafCampaign.zones["Kobuleti"])
  luaunit.assertEquals(rolesFlown(self), { "campaign_bomber" })
  -- paid at once, all of it
  luaunit.assertEquals(veafCampaignLogistics.stock("red", "air"), 1000 - 100 - 60 - 60 - 60)
  -- its SEAD is on its way: the bomber does not push alone meanwhile
  luaunit.assertTrue(raid.seadPending)
  dcs_mocks.runScheduled(1000 + veafCampaignOps.RAID_STAGGER - 1)
  luaunit.assertEquals(#self.flights, 1)
  dcs_mocks.runScheduled(1000 + 3 * veafCampaignOps.RAID_STAGGER)
  luaunit.assertEquals(rolesFlown(self), { "campaign_bomber", "campaign_escort", "campaign_strike", "zone_defense" })
  for _, flight in ipairs(self.flights) do
    luaunit.assertTrue(flight.params.runway)
  end
  luaunit.assertNil(raid.seadPending)
  luaunit.assertEquals(raid.sead, self.flights[3].group.name)
  luaunit.assertEquals(raid.barcap, self.flights[4].group.name)
  luaunit.assertEquals(raid.escort, self.flights[2].group.name)
end

function TestCampaignBombers:test_the_bomber_waits_at_its_hold_for_a_sead_not_yet_spawned()
  start({ bombers = { min_distance = 50000 } }, function(d)
    d.zones[1].garrison[1].units[1].type = "SA-11 Buk LN 9A310M1"
  end)
  veafCampaignLogistics.airStocks.red = 1000
  local flags = {}
  local setUserFlag = trigger.action.setUserFlag
  trigger.action.setUserFlag = function(flag, value)
    flags[flag] = value
  end
  local raid = veafCampaignOps.sendRaid("red", veafCampaign.zones["Kobuleti"])
  flightAt(raid.name, { x = 85000, y = 7000 }, true)
  veafCampaignOps.followRaid(raid, 10)
  trigger.action.setUserFlag = setUserFlag
  luaunit.assertEquals(flags, {})
end

function TestCampaignBombers:test_the_radars_of_a_zone_are_its_live_search_and_track_radars()
  start()
  local poti = veafCampaign.zones["Poti"]
  poti.entry.garrison = {
    {
      name = "sam",
      units = { { type = "a", alive = true }, { type = "b", alive = true }, { type = "c", alive = true }, { type = "d", alive = false } },
    },
  }
  local attributes = { ["sam #1"] = "SAM SR", ["sam #2"] = "SAM LL", ["sam #3"] = "SAM TR", ["sam #4"] = "SAM SR" }
  local ids = { ["sam #1"] = 11, ["sam #2"] = 12, ["sam #3"] = 13, ["sam #4"] = 14 }
  local unitByName = Unit.getByName
  Unit.getByName = function(name)
    return attributes[name]
      and {
        isExist = function()
          return true
        end,
        hasAttribute = function(_, attribute)
          return attribute == attributes[name]
        end,
        getID = function()
          return ids[name]
        end,
      }
  end
  local radars = veafCampaignOps.radarsOf(poti)
  Unit.getByName = unitByName
  -- the launcher is no radar, the dead search radar is not there
  luaunit.assertEquals(radars, { 11, 13 })
end

function TestCampaignBombers:test_a_sead_with_radars_attacks_each_with_all_its_arms_then_goes_home()
  -- FIX-CAMPAIGN-RAID-EFFECTIVENESS 03 (David, 2026-12-08): a salvo, then home
  local route = veafAircraftSpawn.roles.campaign_strike.buildRoute({
    spot = { x = 0, y = 2500, z = 0 },
    params = {
      target = { x = 50000, z = 0 },
      radius = 2000,
      targetTypes = { "Air Defence" },
      home = { x = -10000, z = 0 },
      airdromeId = 23,
      hold = { x = 20000, z = 0, flag = "f" },
      radars = { 11, 13 },
    },
  })
  local rtb = nil
  for _, task in ipairs(route[1].task.params.tasks) do
    luaunit.assertNotEquals(task.id, "EngageTargetsInZone")
    -- a main task under the weapons held of the hold: dropped at the first point without a shot (2026-12-08)
    luaunit.assertNotEquals(task.id, "AttackUnit")
    if task.id == "WrappedAction" and task.params.action.params.name == 10 then
      rtb = task.params.action.params.value
    end
  end
  luaunit.assertEquals(rtb, veafCampaignOps.ARM)
  -- at the push, after open fire (ROE 2)
  local pushTasks = route[3].task.params.tasks
  luaunit.assertEquals(pushTasks[1].params.action.params, { name = 0, value = 2 })
  local attacks = {}
  for _, task in ipairs(pushTasks) do
    if task.id == "AttackUnit" then
      table.insert(attacks, task.params)
    end
  end
  luaunit.assertEquals(#attacks, 2)
  for index, attack in ipairs(attacks) do
    luaunit.assertEquals(attack.unitId, ({ 11, 13 })[index])
    luaunit.assertEquals(attack.weaponType, veafCampaignOps.ARM)
    luaunit.assertEquals(attack.expend, veafCampaignOps.SEAD_EXPEND[2])
    luaunit.assertTrue(attack.groupAttack)
  end
  -- start, hold, push, then home: no orbit over the target
  luaunit.assertEquals(#route, 4)
  luaunit.assertEquals(route[4].type, "Land")
end

function TestCampaignBombers:test_the_raid_sead_is_given_the_radars_of_its_zone_when_it_spawns()
  start({ bombers = { min_distance = 50000 } }, function(d)
    d.zones[1].garrison[1].units[1].type = "SA-11 Buk LN 9A310M1"
  end)
  veafCampaignLogistics.airStocks.red = 1000
  local radarsOf = veafCampaignOps.radarsOf
  veafCampaignOps.radarsOf = function(zone)
    return zone.name == "Kobuleti" and { 42 } or {}
  end
  veafCampaignOps.sendRaid("red", veafCampaign.zones["Kobuleti"])
  launchPackage()
  veafCampaignOps.radarsOf = radarsOf
  luaunit.assertEquals(self.flights[2].params.radars, { 42 })
end

function TestCampaignBombers:test_the_raid_sead_waits_for_its_zone_to_be_in_the_world()
  -- a waking zone puts its SAM groups in the world last: read before, the SEAD had no radar to attack
  start({ bombers = { min_distance = 50000 } }, function(d)
    d.zones[1].garrison[1].units[1].type = "SA-11 Buk LN 9A310M1"
  end)
  veafCampaignLogistics.airStocks.red = 1000
  local kobuleti = veafCampaign.zones["Kobuleti"]
  local radarsOf = veafCampaignOps.radarsOf
  veafCampaignOps.radarsOf = function(zone)
    return zone.name == "Kobuleti" and { 42 } or {}
  end
  local raid = veafCampaignOps.sendRaid("red", kobuleti)
  kobuleti.wakeQueue = { 1 }
  launchPackage()
  luaunit.assertNil(raid.sead)
  luaunit.assertTrue(raid.seadPending)
  kobuleti.wakeQueue = nil
  dcs_mocks.runScheduled(dcs_mocks.currentTime + 20 * veafCampaignOps.RAID_STAGGER)
  veafCampaignOps.radarsOf = radarsOf
  luaunit.assertNotNil(raid.sead)
  luaunit.assertEquals(self.flights[#self.flights].params.radars, { 42 })
end

function TestCampaignBombers:test_the_players_buy_a_raid_without_escort()
  -- FIX-CAMPAIGN-RAID-EFFECTIVENESS 01 (David, 2026-12-08): the bomber alone, cheaper; no escort even when
  -- `bombers.escort` is on, no SEAD even when an air defence covers the target
  start({ bombers = { min_distance = 50000, escort = true } }, function(d)
    d.zones[1].garrison[1].units[1].type = "SA-11 Buk LN 9A310M1"
  end)
  veafCampaignEconomy.credits = 2000
  luaunit.assertEquals(veafCampaignEconomy.price("bomber_alone"), 600)
  luaunit.assertTrue(veafCampaignEconomy.buy({ "bomber_alone", "Zugdidi" }))
  luaunit.assertEquals(veafCampaignEconomy.credits, 1400)
  luaunit.assertEquals(rolesFlown(self), { "campaign_bomber" })
  luaunit.assertNil(self.flights[1].params.hold)
end

-- FIX-CAMPAIGN-BOUGHT-FLIGHT-STUCK 01: on 2026-12-10 a bought B-1B sat on Hatay's ground for good (DCS found no
-- taxi path), and its 600 credits were lost
function TestCampaignBombers:test_a_bought_raid_stuck_on_the_ground_is_taken_away_refunded_and_ended()
  start({ bombers = { min_distance = 50000 }, takeoff_timeout = 600, grounded_seconds = 3600 })
  airfieldsWithRunway(2400)
  veafAircraftSpawn.spawnAirplaneGroup = function(groupData, role, params)
    table.insert(self.flights, { group = groupData, role = role, params = params })
    dcs_mocks.addGroup(groupData.name, {
      getUnits = function()
        return { unitAt({ x = 0 }, { inAir = false }) }
      end,
    })
    return groupData.name
  end
  veafCampaignEconomy.credits = 2000
  local stock = veafCampaignLogistics.stock("blue", "air")
  luaunit.assertTrue(veafCampaignEconomy.buy({ "bomber_alone", "Zugdidi" }))
  luaunit.assertEquals(veafCampaignEconomy.credits, 1400)
  local raid = veafCampaignOps.raids[#veafCampaignOps.raids]
  local flight = veafCampaignOps.flights[#veafCampaignOps.flights]
  luaunit.assertEquals(flight.name, raid.name)
  luaunit.assertTrue(flight.runway)
  veafCampaignOps.followFlights(flight.spawnedAt + 599)
  luaunit.assertNil(flight.done)
  luaunit.assertEquals(veafCampaignEconomy.credits, 1400)
  veafCampaignOps.followFlights(flight.spawnedAt + 600)
  luaunit.assertEquals(flight.outcome, "grounded")
  luaunit.assertEquals(veafCampaignEconomy.credits, 2000, "the shop's price back")
  luaunit.assertEquals(veafCampaignLogistics.stock("blue", "air"), stock, "no resource given for credits")
  luaunit.assertTrue(raid.done)
  luaunit.assertEquals(raid.outcome, "grounded")
  luaunit.assertNil(veafCampaignOps.raidUnderway("blue"))
  luaunit.assertFalse(veafCampaignOps.canTakeOffFrom("blue", veafCampaign.zones[flight.origin]))
  luaunit.assertEquals(#messagesContaining("could not take off from Kobuleti"), 1)
  -- once only
  veafCampaignOps.followFlights(flight.spawnedAt + 5000)
  luaunit.assertEquals(veafCampaignEconomy.credits, 2000)
end

-- review of #1481: a bought package whose bomber stays on the ground ends whole, even with its SEAD not left yet
function TestCampaignBombers:test_a_grounded_bought_raid_takes_its_package_away_before_its_sead_leaves()
  start({ takeoff_timeout = 600 })
  local destroyed = {}
  local function group(name, inAir)
    dcs_mocks.addGroup(name, {
      getUnits = function()
        return { unitAt({ x = 0 }, { inAir = inAir }) }
      end,
      destroy = function()
        table.insert(destroyed, name)
      end,
    })
  end
  group("bomber C", false)
  group("escort C", false)
  group("barcap C", true)
  veafCampaignEconomy.credits = 0
  table.insert(veafCampaignOps.flights, {
    name = "bomber C",
    side = "blue",
    role = "bomber",
    origin = "Kobuleti",
    spawnedAt = 0,
    onGround = true,
    purchase = { item = "bomber", price = 1300 },
  })
  local raid =
    { name = "bomber C", escort = "escort C", barcap = "barcap C", seadPending = true, side = "blue", target = "Zugdidi", startedAt = 0 }
  table.insert(veafCampaignOps.raids, raid)
  veafCampaignOps.followFlights(600)
  luaunit.assertEquals(raid.outcome, "grounded")
  luaunit.assertEquals(destroyed, { "bomber C", "escort C", "barcap C" })
  luaunit.assertEquals(veafCampaignEconomy.credits, 1300)
end

--- FIX-CAMPAIGN-BOUGHT-FLIGHT-STUCK 02: blue holds Kobuleti and a second airfield, Batumi, `x` metres along the line.
local function withBatumi(x, fields)
  start({ bombers = { min_distance = 50000 } }, function(d)
    table.insert(d.zones, zone("Batumi", "blue", x, { airbase = "Batumi" }))
  end)
  airfieldsWithRunway(2400)
  veafCampaignOps.BOMBER_RUNWAY_FIELDS = { Caucasus = { ["Tu-22M3"] = fields } }
end

function TestCampaignBombers:test_the_bomber_leaves_from_the_nearest_field_it_can_taxi_on()
  local fields = veafCampaignOps.BOMBER_RUNWAY_FIELDS
  -- Zugdidi is 150 km from Kobuleti, 210 km from Batumi: only Batumi is known to take the bomber
  withBatumi(-60000, { "Batumi" })
  local origin, airStart = veafCampaignOps.raidOrigin("blue", veafCampaign.zones["Zugdidi"])
  luaunit.assertEquals(origin.name, "Batumi")
  luaunit.assertFalse(airStart)
  -- a type no field is listed for leaves from the nearest field, on its runway, as before
  veafCampaignOps.BOMBER_RUNWAY_FIELDS = { Caucasus = {} }
  origin, airStart = veafCampaignOps.raidOrigin("blue", veafCampaign.zones["Zugdidi"])
  luaunit.assertEquals(origin.name, "Kobuleti")
  luaunit.assertFalse(airStart)
  -- and so does any bomber on a theatre with no field listed: it starts in the air only where a field fails
  veafCampaignOps.BOMBER_RUNWAY_FIELDS = { Syria = { ["Tu-22M3"] = { "Batumi" } } }
  origin, airStart = veafCampaignOps.raidOrigin("blue", veafCampaign.zones["Zugdidi"])
  luaunit.assertEquals(origin.name, "Kobuleti")
  luaunit.assertFalse(airStart)
  veafCampaignOps.BOMBER_RUNWAY_FIELDS = fields
end

function TestCampaignBombers:test_the_nearest_field_it_can_taxi_on_is_kept_beyond_reach()
  local fields = veafCampaignOps.BOMBER_RUNWAY_FIELDS
  -- Kobuleti is listed and the nearest field: farther than `BOMBER_FIELD_REACH`, still left from on its runway
  withBatumi(-300000, { "Kobuleti" })
  local reach = veafCampaignOps.BOMBER_FIELD_REACH
  veafCampaignOps.BOMBER_FIELD_REACH = 100000
  local origin, airStart = veafCampaignOps.raidOrigin("blue", veafCampaign.zones["Zugdidi"])
  veafCampaignOps.BOMBER_FIELD_REACH = reach
  luaunit.assertEquals(origin.name, "Kobuleti")
  luaunit.assertFalse(airStart)
  veafCampaignOps.BOMBER_RUNWAY_FIELDS = fields
end

function TestCampaignBombers:test_with_no_field_it_can_taxi_on_in_reach_the_bomber_starts_in_the_air()
  local fields = veafCampaignOps.BOMBER_RUNWAY_FIELDS
  -- Batumi is known to take it, but 450 km from Zugdidi: beyond `BOMBER_FIELD_REACH`
  withBatumi(-300000, { "Batumi" })
  luaunit.assertTrue(450000 > veafCampaignOps.BOMBER_FIELD_REACH)
  local origin, airStart = veafCampaignOps.raidOrigin("blue", veafCampaign.zones["Zugdidi"])
  luaunit.assertEquals(origin.name, "Kobuleti")
  luaunit.assertTrue(airStart)
  -- bought: the bomber starts in the air over Kobuleti, never on its runway, and nothing waits for it to take off
  veafCampaignEconomy.credits = 2000
  luaunit.assertTrue(veafCampaignEconomy.buy({ "bomber_alone", "Zugdidi" }))
  local flight = veafCampaignOps.flights[#veafCampaignOps.flights]
  luaunit.assertEquals(flight.origin, "Kobuleti")
  luaunit.assertFalse(flight.onGround)
  luaunit.assertFalse(flight.runway)
  luaunit.assertNil(self.flights[#self.flights].params.takeoffPoint)
  luaunit.assertTrue(self.flights[#self.flights].group.units[1].alt > 6000, "at its altitude over the field")
  veafCampaignOps.BOMBER_RUNWAY_FIELDS = fields
end

function TestCampaignBombers:test_the_ai_raid_and_the_escorted_purchase_keep_the_whole_package()
  start({ bombers = { min_distance = 50000, escort = true } }, function(d)
    d.zones[1].garrison[1].units[1].type = "SA-11 Buk LN 9A310M1"
  end)
  veafCampaignLogistics.airStocks.red = 1000
  veafCampaignOps.sendRaid("red", veafCampaign.zones["Kobuleti"])
  launchPackage()
  luaunit.assertEquals(rolesFlown(self), { "campaign_bomber", "campaign_escort", "campaign_strike", "zone_defense" })
end

function TestCampaignBombers:test_the_garrison_aim_is_the_densest_cluster_of_live_units()
  start()
  local poti = veafCampaign.zones["Poti"]
  local function unit(x, z, alive)
    return { type = "T-72B", x = x, z = z, heading = 0, alive = alive ~= false }
  end
  poti.entry.garrison = {
    { name = "a", units = { unit(1000, 0), unit(1100, 0), unit(1050, 100), unit(9999, 9999, false) } },
    { name = "b", units = { unit(-1500, 0) } },
  }
  local aim = poti:garrisonAim(300)
  luaunit.assertAlmostEquals(aim.x, 1050, 0.01)
  luaunit.assertAlmostEquals(aim.z, 100 / 3, 0.01)
  -- no live unit: nothing to aim at
  poti.entry.garrison = { { name = "a", units = { unit(1, 1, false) } } }
  luaunit.assertNil(poti:garrisonAim(300))
  poti.entry.garrison = nil
  luaunit.assertNil(poti:garrisonAim(300))
end

--- Poti held by one tank that has driven `east` metres from its record; the wake state is the caller's.
local function tankDrivenAway(east)
  start()
  local poti = veafCampaign.zones["Poti"]
  local x = poti.entry.x
  poti.entry.garrison = { { name = "g", units = { { type = "T-72B", x = x, z = 0, heading = 0, alive = true } } } }
  poti.awake = true
  dcs_mocks.addUnit("g #1", {
    getPoint = function()
      return { x = x, y = 0, z = east }
    end,
  })
  return poti, x
end

-- #1568: the platoons drive about, their record does not follow them
function TestCampaignBombers:test_the_garrison_aim_is_where_the_vehicles_are_not_where_they_were_drawn()
  local poti, x = tankDrivenAway(400)
  local aim = poti:garrisonAim(300)
  luaunit.assertAlmostEquals(aim.x, x, 0.01)
  luaunit.assertAlmostEquals(aim.z, 400, 0.01)
  poti.awake = false -- asleep, it comes back at its record
  luaunit.assertAlmostEquals(poti:garrisonAim(300).z, 0, 0.01)
end

function TestCampaignBombers:test_the_impact_log_reads_where_the_vehicles_are()
  local _, x = tankDrivenAway(400)
  local onIt, onItsRecord = { x = x, z = 400 }, { x = x, z = 0 }
  luaunit.assertStrContains(veafCampaignOps.describeImpact(onIt, onIt), "0 m from the nearest T-72B of [Poti]")
  luaunit.assertStrContains(veafCampaignOps.describeImpact(onItsRecord, onIt), "400 m from the nearest T-72B of [Poti]")
  luaunit.assertEquals(veafCampaignOps.nearestTarget(onIt).distance, 0)
  luaunit.assertEquals(#veafCampaignOps.targetsNear(onIt, 300), 1)
  luaunit.assertEquals(#veafCampaignOps.targetsNear(onItsRecord, 300), 0)
end

function TestCampaignBombers:test_a_vehicle_just_killed_is_logged_at_its_wreck()
  local poti, x = tankDrivenAway(400)
  dcs_mocks.addUnit("g #1", {
    getPoint = function()
      error("the unit is gone")
    end,
  })
  local unit = poti.entry.garrison[1].units[1]
  unit.alive, unit.diedX, unit.diedZ = false, x, 390
  veafCampaignOps.lastDeath["g #1"] = timer.getTime()
  luaunit.assertEquals(veafCampaignOps.targetsNear({ x = x, z = 400 }, 300)[1].distance, 10)
end

function TestCampaignBombers:test_a_raid_aims_at_the_garrison_not_the_middle_of_the_zone()
  start({ bombers = { min_distance = 50000 } })
  local poti = veafCampaign.zones["Poti"]
  poti.entry.garrison = { { name = "g", units = { { type = "T-72B", x = poti.entry.x + 700, z = 400, heading = 0, alive = true } } } }
  veafCampaignLogistics.airStocks.red = 1000 -- a raid package is paid from the air stock
  luaunit.assertNil(veafCampaignOps.raidOn(poti))
  local record = veafCampaignOps.sendRaid("red", poti)
  luaunit.assertNotNil(record)
  luaunit.assertEquals(veafCampaignOps.raidOn(poti), record)
  luaunit.assertNil(veafCampaignOps.raidOn(veafCampaign.zones["Kobuleti"]))
  local bomber
  for _, flight in ipairs(self.flights) do
    if flight.role == "campaign_bomber" then
      bomber = flight
    end
  end
  luaunit.assertAlmostEquals(bomber.params.target.x, poti.entry.x + 700, 0.01)
  luaunit.assertAlmostEquals(bomber.params.target.z, 400, 0.01)
end

function TestCampaignBombers:test_an_impact_is_told_against_the_aim_and_the_nearest_garrison_unit()
  start()
  local poti = veafCampaign.zones["Poti"]
  local x = poti.entry.x
  poti.entry.garrison = { { name = "g", units = { { type = "T-72B", x = x, z = 0, heading = 0, alive = true } } } }
  local text = veafCampaignOps.describeImpact({ x = x + 30, z = 40 }, { x = x, z = 0 })
  luaunit.assertStrContains(text, "50 m from its aim")
  luaunit.assertStrContains(text, "50 m from the nearest T-72B of [Poti]")
  poti.entry.garrison[1].units[1].alive = false
  luaunit.assertStrContains(veafCampaignOps.describeImpact({ x = 0, z = 0 }, { x = x, z = 0 }), "no live garrison unit near")
end

--- A raid's bomber in the air at `point`, carrying `bomb` (guided when `guidance` is given).
local function bomberAt(name, point, guidance, rounds)
  local unit = unitAt(point, { inAir = true })
  unit.getAmmo = function()
    return { { count = rounds or 84, desc = { typeName = "weapons.bombs.GBU_38", category = Weapon.Category.BOMB, guidance = guidance } } }
  end
  dcs_mocks.addGroup(name, {
    getUnits = function()
      return { unit }
    end,
  })
end

--- The live garrison units of a zone in the world, their ids 101, 102…
local function garrisonInTheWorld(zone)
  local ids = {}
  for _, group in ipairs(zone.entry.garrison) do
    for index, record in ipairs(group.units) do
      local id = 100 + #ids + 1
      dcs_mocks.addUnit(veafCampaign.unitName(group, index), { _id = id, getPoint = unitAt(record).getPoint })
      table.insert(ids, id)
    end
  end
  return ids
end

--- The Mission tasks set on a group, newest last.
local function missionsSet(groupName)
  local missions = {}
  for _, call in ipairs(dcs_mocks.tasksSet) do
    if call.group == groupName and call.task.id == "Mission" then
      table.insert(missions, call.task)
    end
  end
  return missions
end

function TestCampaignBombers:test_a_guided_bomber_is_given_its_targets_once_it_flies_at_its_altitude()
  -- given them at 873 m just after its take-off, a B-1B with its targets 134 km out spiralled over its field for more
  -- than two minutes to climb (2026-12-08); armed at its altitude, after its hold, it had flown straight
  start({ bombers = { min_distance = 50000 } })
  local kobuleti = veafCampaign.zones["Kobuleti"]
  veafCampaignLogistics.airStocks.red = 1000 -- a raid package is paid from the air stock
  local raid = veafCampaignOps.sendRaid("red", kobuleti, true, true)
  raid.bomberAltitude = 7000
  garrisonInTheWorld(kobuleti)
  kobuleti.awake = true
  bomberAt(raid.name, { x = 60000, y = 900, z = 0 }, Weapon.GuidanceType.INS)
  veafCampaignOps.followRaid(raid, 100)
  luaunit.assertEquals(#missionsSet(raid.name), 0)
  luaunit.assertNil(raid.armed)
  bomberAt(raid.name, { x = 60000, y = 6500, z = 0 }, Weapon.GuidanceType.INS)
  veafCampaignOps.followRaid(raid, 110)
  luaunit.assertEquals(#missionsSet(raid.name), 1)
  luaunit.assertEquals(raid.armed, "guided")
end

function TestCampaignBombers:test_a_guided_bomber_is_given_each_unit_of_the_cluster_once_its_zone_is_in_the_world()
  -- FIX-CAMPAIGN-RAID-EFFECTIVENESS 04 (David, 2026-12-08): one GBU-38 per vehicle, not a carpet, and no overflight
  start({ bombers = { min_distance = 50000 } })
  local kobuleti = veafCampaign.zones["Kobuleti"]
  veafCampaignLogistics.airStocks.red = 1000 -- a raid package is paid from the air stock
  local raid = veafCampaignOps.sendRaid("red", kobuleti)
  local ids = garrisonInTheWorld(kobuleti)
  -- one unit far from the cluster the bomber aims at: not its target
  table.insert(kobuleti.entry.garrison, { name = "far", units = { { type = "T-72B", x = 5000, z = 0, heading = 0, alive = true } } })
  dcs_mocks.addUnit("far #1", { _id = 999, getPoint = unitAt({ x = 5000, z = 0 }).getPoint })
  bomberAt(raid.name, { x = 60000, y = 7000, z = 0 }, Weapon.GuidanceType.INS)
  -- asleep, then still coming into the world: the bomber waits for all of it
  veafCampaignOps.followRaid(raid, 90)
  luaunit.assertEquals(#missionsSet(raid.name), 0)
  kobuleti.awake, kobuleti.wakeQueue = true, { 2 }
  veafCampaignOps.followRaid(raid, 100)
  luaunit.assertEquals(#missionsSet(raid.name), 0)
  kobuleti.wakeQueue = nil
  veafCampaignOps.followRaid(raid, 110)
  local missions = missionsSet(raid.name)
  luaunit.assertEquals(#missions, 1)
  local points = missions[1].params.route.points
  local attacked, roe = {}, nil
  for _, task in ipairs(points[1].task.params.tasks) do
    if task.id == "AttackUnit" then
      luaunit.assertEquals(task.params.weaponType, veafCampaignOps.GUIDED_BOMB)
      luaunit.assertEquals(task.params.expend, "One")
      table.insert(attacked, task.params.unitId)
    elseif task.params.action and task.params.action.params.name == 0 then
      roe = task.params.action.params.value
    end
  end
  luaunit.assertEquals(attacked, ids)
  -- its targets only: on 2026-12-08, weapons free, two B-1B bombed a Kub they flew past
  luaunit.assertEquals(roe, veafCampaignOps.ROE_OPEN_FIRE)
  -- from where it is, then back toward it `EGRESS_DISTANCE` out of the target, then home: never over the target
  luaunit.assertEquals({ points[1].x, points[1].y }, { 60000, 0 })
  luaunit.assertAlmostEquals(points[2].x - raid.aim.x, veafCampaignOps.EGRESS_DISTANCE, 0.01)
  luaunit.assertEquals(points[3].type, "Land")
  -- given once
  veafCampaignOps.followRaid(raid, 120)
  luaunit.assertEquals(#missionsSet(raid.name), 1)
end

function TestCampaignBombers:test_a_guided_bomber_whose_targets_came_back_into_the_world_is_given_them_again()
  -- its garrison reinforced while it flew, the group spawned again: new unit ids, and a B-1B armed on the old ones
  -- flew to its egress with its 84 GBU-38 (2026-12-08)
  start({ bombers = { min_distance = 50000 } })
  local kobuleti = veafCampaign.zones["Kobuleti"]
  veafCampaignLogistics.airStocks.red = 1000 -- a raid package is paid from the air stock
  local raid = veafCampaignOps.sendRaid("red", kobuleti, true, true)
  raid.bomberAltitude = 7000
  local ids = garrisonInTheWorld(kobuleti)
  kobuleti.awake = true
  bomberAt(raid.name, { x = 60000, y = 7000, z = 0 }, Weapon.GuidanceType.INS)
  veafCampaignOps.followRaid(raid, 100)
  luaunit.assertEquals(#missionsSet(raid.name), 1)
  -- nothing replaced: given once
  veafCampaignOps.followRaid(raid, 110)
  luaunit.assertEquals(#missionsSet(raid.name), 1)
  -- the first unit spawned again, under its name, with another id
  local group = kobuleti.entry.garrison[1]
  dcs_mocks.addUnit(veafCampaign.unitName(group, 1), { _id = 500, getPoint = unitAt(group.units[1]).getPoint })
  veafCampaignOps.followRaid(raid, 120)
  local missions = missionsSet(raid.name)
  luaunit.assertEquals(#missions, 2)
  local attacked = {}
  for _, task in ipairs(missions[2].params.route.points[1].task.params.tasks) do
    if task.id == "AttackUnit" then
      table.insert(attacked, task.params.unitId)
    end
  end
  luaunit.assertEquals(attacked[1], 500)
  luaunit.assertEquals(#attacked, #ids)
end

function TestCampaignBombers:test_a_guided_bomber_that_released_keeps_its_targets()
  start({ bombers = { min_distance = 50000 } })
  local kobuleti = veafCampaign.zones["Kobuleti"]
  veafCampaignLogistics.airStocks.red = 1000 -- a raid package is paid from the air stock
  local raid = veafCampaignOps.sendRaid("red", kobuleti, true, true)
  raid.bomberAltitude = 7000
  garrisonInTheWorld(kobuleti)
  kobuleti.awake = true
  bomberAt(raid.name, { x = 60000, y = 7000, z = 0 }, Weapon.GuidanceType.INS)
  veafCampaignOps.followRaid(raid, 100)
  -- its bombs on their way: a target that changes now is not worth turning back for
  bomberAt(raid.name, { x = 40000, y = 7000, z = 0 }, Weapon.GuidanceType.INS, 80)
  local group = kobuleti.entry.garrison[1]
  dcs_mocks.addUnit(veafCampaign.unitName(group, 1), { _id = 500, getPoint = unitAt(group.units[1]).getPoint })
  veafCampaignOps.followRaid(raid, 110)
  luaunit.assertEquals(#missionsSet(raid.name), 1)
end

function TestCampaignBombers:test_a_bomber_with_iron_bombs_keeps_its_carpet()
  start({ bombers = { min_distance = 50000 } })
  local kobuleti = veafCampaign.zones["Kobuleti"]
  veafCampaignLogistics.airStocks.red = 1000 -- a raid package is paid from the air stock
  local raid = veafCampaignOps.sendRaid("red", kobuleti)
  garrisonInTheWorld(kobuleti)
  kobuleti.awake = true
  bomberAt(raid.name, { x = 60000, y = 7000, z = 0 }, nil)
  veafCampaignOps.followRaid(raid, 100)
  luaunit.assertEquals(#missionsSet(raid.name), 0)
end

function TestCampaignBombers:test_a_guided_bomber_gives_each_standing_building_several_bombs_after_its_push()
  start({ bombers = { min_distance = 50000 } }, function(d)
    d.zones[1].garrison[1].units[1].type = "SA-11 Buk LN 9A310M1"
    d.zones[1].kind = "factory"
  end)
  veafCampaignLogistics.airStocks.red = 1000
  local kobuleti = veafCampaign.zones["Kobuleti"]
  kobuleti.entry.structures = { { type = "Workshop A", x = 0, z = 0, alive = true }, { type = "Workshop A", x = 60, z = 0, alive = false } }
  local getStatic = StaticObject.getByName
  StaticObject.getByName = function(name)
    if name == veafCampaign.structureName(kobuleti, 1) then
      return {
        isExist = function()
          return true
        end,
        getID = function()
          return 501
        end,
      }
    end
    return nil
  end
  local raid = veafCampaignOps.sendRaid("red", kobuleti)
  launchPackage()
  kobuleti.awake = true
  bomberAt(raid.name, { x = 85000, y = 7000, z = 0 }, Weapon.GuidanceType.INS)
  -- holding for its SEAD: not yet
  veafCampaignOps.followRaid(raid, 100)
  luaunit.assertEquals(#missionsSet(raid.name), 0)
  raid.bomberPushed = true
  veafCampaignOps.followRaid(raid, 110)
  StaticObject.getByName = getStatic
  local buildings = {}
  for _, task in ipairs(missionsSet(raid.name)[1].params.route.points[1].task.params.tasks) do
    if task.id == "AttackUnit" and task.params.unitId == 501 then
      table.insert(buildings, task.params.expend)
    end
  end
  -- two GBU-38 left two of three buildings standing (2026-12-08)
  luaunit.assertEquals(buildings, { veafCampaignOps.STRUCTURE_BOMBS })
end

function TestCampaignBombers:test_the_bomber_route_bombs_then_lands_at_home()
  start()
  local route = veafAircraftSpawn.roles.campaign_bomber.buildRoute({
    spot = { x = 0, y = 7000, z = 0 },
    params = { target = { x = 100000, z = 0 }, airdromeId = 5, home = { x = 0, z = 0 } },
  })
  local tasks = route[2].task.params.tasks
  -- weapons free, no reaction to a threat, no jettison, then the bombing
  luaunit.assertEquals(tasks[2].params.action.params, { name = 1, value = 0 })
  luaunit.assertEquals(tasks[3].params.action.params, { name = 15, value = true })
  -- a carpet: the `Bombing` task let a Tu-22M3 drop its 33 bombs one or two a pass (2026-11-16)
  luaunit.assertEquals(tasks[4].id, "CarpetBombing")
  luaunit.assertEquals({ tasks[4].params.x, tasks[4].params.y }, { 100000, 0 })
  luaunit.assertEquals(tasks[4].params.expend, "All")
  luaunit.assertEquals(tasks[4].params.carpetLength, veafCampaignOps.CARPET_LENGTH)
  -- over the target, then back the way it came before it turns home (David, 2026-11-16: it went on over
  -- Kobuleti and was shot down)
  luaunit.assertEquals({ route[3].x, route[3].y }, { 100000, 0 })
  luaunit.assertEquals({ route[4].x, route[4].y }, { 100000 - veafCampaignOps.EGRESS_DISTANCE, 0 })
  luaunit.assertEquals(route[5].type, "Land")
  luaunit.assertEquals(route[5].airdromeId, 5)
end

function TestCampaignBombers:test_the_bomber_alone_climbs_before_it_is_given_its_target()
  -- its bombing on the take-off point, a B-1B flew its whole raid at ~930 m and never climbed: carpet-released its
  -- 84 GBU-38 25 km out, nothing hit (2026-12-08). Its target comes at a climb point, as at the push for a package
  start()
  local takeoffPoint = { x = 0, y = 0, alt = 0, type = "TakeOffParkingHot", action = "From Parking Area Hot", airdromeId = 5 }
  local route = veafAircraftSpawn.roles.campaign_bomber.buildRoute({
    spot = { x = 0, y = 7000, z = 0 },
    takeoffPoint = takeoffPoint,
    params = { target = { x = 0, z = -120000 }, airdromeId = 5, home = { x = 0, z = 0 } },
  })
  luaunit.assertEquals(route[1].type, "TakeOffParkingHot")
  -- no reaction to a threat and no jettison from the take-off on, and nothing else
  for _, task in ipairs(route[1].task.params.tasks) do
    luaunit.assertEquals(task.id, "WrappedAction")
    luaunit.assertNotEquals(task.params.action.params.name, 0)
  end
  -- the climb point, at its altitude, `CLIMB_DISTANCE` toward the target, carries the bombing
  luaunit.assertEquals({ route[2].x, route[2].y }, { 0, -veafCampaignOps.CLIMB_DISTANCE })
  luaunit.assertEquals(route[2].alt, 7000)
  local tasks = route[2].task.params.tasks
  luaunit.assertEquals(tasks[1].params.action.params, { name = 0, value = 0 })
  luaunit.assertEquals(tasks[#tasks].id, "CarpetBombing")
  luaunit.assertEquals({ route[3].x, route[3].y }, { 0, -120000 })
  luaunit.assertEquals({ route[4].x, route[4].y }, { 0, -120000 + veafCampaignOps.EGRESS_DISTANCE })
  luaunit.assertEquals(route[5].type, "Land")
end

function TestCampaignBombers:test_the_climb_point_of_a_near_target_is_halfway()
  start()
  local route = veafAircraftSpawn.roles.campaign_bomber.buildRoute({
    spot = { x = 0, y = 7000, z = 0 },
    params = { target = { x = 30000, z = 0 }, airdromeId = 5, home = { x = 0, z = 0 } },
  })
  luaunit.assertEquals({ route[2].x, route[2].y }, { 15000, 0 })
end

function TestCampaignBombers:test_the_bomber_takes_off_holds_then_bombs_from_its_push_point()
  start()
  local takeoffPoint = { x = 0, y = 0, alt = 0, type = "TakeOffParkingHot", action = "From Parking Area Hot", airdromeId = 5 }
  local route = veafAircraftSpawn.roles.campaign_bomber.buildRoute({
    spot = { x = 0, y = 7000, z = 0 },
    takeoffPoint = takeoffPoint,
    params = {
      target = { x = -40000, z = 0 },
      airdromeId = 5,
      home = { x = 0, z = 0 },
      hold = { x = -10000, z = 0, flag = "raid 1 bomber" },
    },
  })
  luaunit.assertEquals(route[1].type, "TakeOffParkingHot")
  -- no reaction to a threat and no jettison from the take-off on (2026-11-16: fired at before its push point,
  -- a Tu-22M3 jettisoned its 33 bombs 50 km short of the target)
  local options = {}
  for _, task in ipairs(route[1].task.params.tasks) do
    local action = task.params and task.params.action
    if action and action.id == "Option" then
      options[action.params.name] = action.params.value
    end
  end
  luaunit.assertEquals(options, { [1] = 0, [15] = true })
  -- it orbits at the hold until its flag is raised
  local hold = route[2].task.params.tasks[1]
  luaunit.assertEquals({ route[2].x, route[2].y }, { -10000, 0 })
  luaunit.assertEquals(hold.id, "ControlledTask")
  luaunit.assertEquals(hold.params.stopCondition.userFlag, "raid 1 bomber")
  -- then bombs, from its push point on the axis
  local tasks = route[3].task.params.tasks
  luaunit.assertEquals({ route[3].x, route[3].y }, { -12000, 0 })
  luaunit.assertEquals(tasks[4].id, "CarpetBombing")
  -- over the target, then back along the axis it came in on, which its SEAD cleared, before it turns home
  luaunit.assertEquals({ route[4].x, route[4].y }, { -40000, 0 })
  luaunit.assertEquals({ route[5].x, route[5].y }, { -40000 + veafCampaignOps.EGRESS_DISTANCE, 0 })
  luaunit.assertEquals(route[#route].type, "Land")
end

function TestCampaignBombers:test_the_sead_holds_then_engages_from_its_push_point()
  start()
  local route = veafAircraftSpawn.roles.campaign_strike.buildRoute({
    spot = { x = 0, y = 2500, z = 0 },
    params = {
      target = { x = -40000, z = 0 },
      radius = 2000,
      targetTypes = { "Air Defence" },
      airdromeId = 5,
      home = { x = 0, z = 0 },
      hold = { x = -10000, z = 0, flag = "raid 1 sead" },
    },
  })
  -- its targets given from the start, weapons held (2026-11-16: given only at the push point, the SEAD flew over
  -- Kobuleti without a shot; sent straight, with its targets from the start, it had fired)
  local first = route[1].task.params.tasks
  luaunit.assertEquals(first[1].params.action.params, { name = 0, value = 4 })
  luaunit.assertEquals(first[2].id, "EngageTargetsInZone")
  -- it orbits at the hold until its flag is raised, then opens fire on its targets from its push point
  luaunit.assertEquals(route[2].task.params.tasks[1].params.stopCondition.userFlag, "raid 1 sead")
  luaunit.assertEquals(route[3].task.params.tasks[1].params.action.params, { name = 0, value = 2 })
  luaunit.assertEquals(#route[3].task.params.tasks, 1)
  luaunit.assertEquals({ route[4].x, route[4].y }, { -40000, 0 })
end

-- ---------------------------------------------------------------------------
-- Territory cells (ticket 18)
-- ---------------------------------------------------------------------------
TestCampaignTerritory = { setUp = setUpSuite, tearDown = tearDownSuite }

local function area(polygon)
  local sum = 0
  for index, p in ipairs(polygon) do
    local q = polygon[index % #polygon + 1]
    sum = sum + p.x * q.z - q.x * p.z
  end
  return math.abs(sum) / 2
end

local function contains(polygon, point)
  -- convex, either orientation: the point is on the same side of every edge
  local sign = nil
  for index, p in ipairs(polygon) do
    local q = polygon[index % #polygon + 1]
    local cross = (q.x - p.x) * (point.z - p.z) - (q.z - p.z) * (point.x - p.x)
    if cross ~= 0 then
      local s = cross > 0
      if sign == nil then
        sign = s
      elseif sign ~= s then
        return false
      end
    end
  end
  return true
end

function TestCampaignTerritory:test_two_sites_split_the_box_in_half()
  local cells = veafCampaign.voronoiCells({ { x = 0, z = 0 }, { x = 100, z = 0 } }, 50)
  luaunit.assertAlmostEquals(area(cells[1]), 100 * 100, 0.001)
  luaunit.assertAlmostEquals(area(cells[2]), 100 * 100, 0.001)
end

function TestCampaignTerritory:test_the_cells_cover_the_box_and_each_holds_its_site()
  local sites = { { x = 0, z = 0 }, { x = 100, z = 30 }, { x = 40, z = 120 }, { x = 160, z = 160 } }
  local cells = veafCampaign.voronoiCells(sites, 50)
  local total = 0
  for index, cell in ipairs(cells) do
    total = total + area(cell)
    luaunit.assertTrue(contains(cell, sites[index]), "site " .. index)
  end
  luaunit.assertAlmostEquals(total, 260 * 260, 0.001)
end

function TestCampaignTerritory:test_an_edge_knows_the_cell_on_its_other_side()
  local cells = veafCampaign.voronoiCells({ { x = 0, z = 0 }, { x = 100, z = 0 } }, 50)
  local labels = {}
  for _, vertex in ipairs(cells[1]) do
    if vertex.edge then
      table.insert(labels, vertex.edge)
    end
  end
  luaunit.assertEquals(labels, { 2 })
end

function TestCampaignTerritory:test_the_map_is_tinted_and_the_front_drawn_once_per_change()
  start()
  local markups = #dcs_mocks.markups
  luaunit.assertTrue(markups >= 5) -- a triangle at least per cell
  luaunit.assertEquals(dcs_mocks.markups[1].shape, 7)
  luaunit.assertFalse(veafCampaign.drawTerritory()) -- nothing changed
  luaunit.assertEquals(#dcs_mocks.markups, markups)
  veafCampaign.zones["Senaki"]:becomeNeutral()
  luaunit.assertTrue(#dcs_mocks.markups > markups)
  luaunit.assertTrue(#dcs_mocks.marksRemoved >= markups) -- the former tint taken away
end

function TestCampaignTerritory:test_the_hatches_run_along_the_front_into_their_own_cell()
  start()
  -- a front 10 km long along z, between a site west of it and one east of it
  local from, to = { x = 0, z = 0 }, { x = 0, z = 10000 }
  local west = veafCampaign.frontHatches(from, to, { x = -5000, z = 5000 })
  luaunit.assertEquals(#west, 3) -- every 3000 m from 1500 m on
  for _, stroke in ipairs(west) do
    luaunit.assertEquals(stroke.from.x, 0) -- on the front
    luaunit.assertTrue(stroke.to.x < 0) -- into the western cell
    -- slanted at 45 degrees, hatch_length long
    luaunit.assertAlmostEquals(math.abs(stroke.to.x - stroke.from.x), math.abs(stroke.to.z - stroke.from.z), 0.001)
    luaunit.assertAlmostEquals(math.sqrt((stroke.to.x - stroke.from.x) ^ 2 + (stroke.to.z - stroke.from.z) ^ 2), 2500, 0.001)
  end
  luaunit.assertTrue(veafCampaign.frontHatches(from, to, { x = 5000, z = 5000 })[1].to.x > 0)
end

function TestCampaignTerritory:test_the_hatches_are_drawn_with_the_tint()
  start({ territory = { hatch_spacing = 1000 } })
  local fine = #veafCampaign.territoryMarks
  start({ territory = { hatch_spacing = 100000 } })
  luaunit.assertTrue(fine > #veafCampaign.territoryMarks + 20)
end

function TestCampaignTerritory:test_off_nothing_is_drawn()
  start({ territory = { enabled = false } })
  luaunit.assertEquals(#dcs_mocks.markups, 0)
end

-- ---------------------------------------------------------------------------
-- The players' markers in a persistent campaign (David, 2026-11-16)
-- ---------------------------------------------------------------------------
TestCampaignMarkerPolicy = { setUp = setUpSuite, tearDown = tearDownSuite }

function TestCampaignMarkerPolicy:test_cheats_are_for_admins_cas_is_off_the_rest_untouched()
  local expected = {
    ["-shell"] = "ADMIN",
    ["-cesar, radius 50"] = "ADMIN",
    ["-flak"] = "ADMIN",
    ["-destroy"] = "ADMIN",
    ["-tanker"] = "ADMIN",
    ["-tankerhere Texaco"] = "ADMIN",
    ["-zonestart, name x"] = "ADMIN",
    ["-airstop"] = "ADMIN",
    ["-send hello"] = "ADMIN",
    ["-light"] = "ADMIN",
    ["_spawn bomb, power 500"] = "ADMIN",
    ["_SPAWN FLARE"] = "ADMIN",
    ["_destroy, radius 100"] = "ADMIN",
    ["_teleport, name x"] = "ADMIN",
    ["_move tanker, teleport, name x"] = "ADMIN",
    ["_radio transmit, message x"] = "ADMIN",
    ["-cas"] = "disabled",
    ["-cas!30"] = "disabled",
    ["_cas, disperse"] = "disabled",
    -- a command is found anywhere in the text, as its module finds it (review of #1282)
    ["_x _spawn bomb"] = "ADMIN",
    ["radius 50, _spawn bomb"] = "ADMIN",
    ["_x _destroy"] = "ADMIN",
    ["_x _move tanker, teleport"] = "ADMIN",
    ["_x _cas"] = "disabled",
  }
  for text, policy in pairs(expected) do
    luaunit.assertEquals(veafCampaignLogistics.markerPolicy(text), policy, text)
  end
  for _, text in ipairs({
    "-smoke",
    "-signal",
    "-tankerlow",
    "-tankerhigh",
    "-armor, side blue",
    "_spawn group, name x",
    "_move tanker, alt 6000",
    "RDV ici",
    "-point here",
  }) do
    luaunit.assertNil(veafCampaignLogistics.markerPolicy(text), text)
  end
end

function TestCampaignMarkerPolicy:test_the_campaign_sets_it()
  veafCommands = { SECURITY_CHECKS = {} }
  start()
  luaunit.assertEquals(veafCommands.markerPolicy, veafCampaignLogistics.markerPolicy)
  veafCommands = nil
end

-- ---------------------------------------------------------------------------
-- The testing period's log (dynamic.debug, David 2026-11-16)
-- ---------------------------------------------------------------------------
TestCampaignDebugLog = { setUp = setUpSuite, tearDown = tearDownSuite }

local function logged(text)
  local found = {}
  for _, entry in ipairs(dcs_mocks.logs) do
    if string.find(entry.text, text, 1, true) then
      table.insert(found, entry.text)
    end
  end
  return found
end

function TestCampaignDebugLog:test_on_by_default_a_decision_and_its_reason_are_told()
  start()
  veafCampaignLogistics.airStocks.red = 10
  veafCampaignOps.maintainCaps("red")
  luaunit.assertEquals(#logged("[CAMPAIGN DECISION] red does not send a CAP: costs 60, air stock 10"), 1)
end

function TestCampaignDebugLog:test_an_unpaid_sortie_is_told_once_until_it_is_paid()
  -- 2026-11-16: the unpaid CAP, three lines every 10 s, 50 times in 9 minutes
  start()
  veafCampaignLogistics.airStocks.red = 10
  for _ = 1, 5 do
    veafCampaignOps.maintainCaps("red")
    veafCampaignLogistics.airStocks.red = veafCampaignLogistics.airStocks.red + 1
  end
  luaunit.assertEquals(#logged("red does not send a CAP"), 1)
  luaunit.assertEquals(#logged("red cannot pay a CAP"), 1)
  luaunit.assertEquals(#logged("red CAP over"), 1)
  veafCampaignLogistics.airStocks.red = 1000
  veafCampaignOps.maintainCaps("red")
  luaunit.assertEquals(#logged("red sends a CAP"), 1)
end

function TestCampaignDebugLog:test_a_wreck_crushing_the_scenery_is_no_kill()
  start({ bombers = { min_distance = 50000 } })
  veafCampaignLogistics.airStocks.red = 1000 -- a raid package is paid from the air stock
  local raid = veafCampaignOps.sendRaid("red", veafCampaign.zones["Poti"])
  veafCampaignOps.onFlightEvent({
    type = { id = world.event.S_EVENT_KILL },
    initiator = { unitName = raid.name .. " #1" },
    target = { unitName = "509796368" },
  })
  luaunit.assertEquals(#logged("kills 509796368"), 0)
end

function TestCampaignDebugLog:test_a_lost_aircraft_and_a_landing_in_the_open_say_no_nil()
  -- 2026-11-16: "red cas Aleppo #1 (nil) is lost", "lands at nil"
  start({ bombers = { min_distance = 50000 } })
  veafCampaignLogistics.airStocks.red = 1000 -- a raid package is paid from the air stock
  local raid = veafCampaignOps.sendRaid("red", veafCampaign.zones["Poti"])
  veafCampaignOps.onFlightEvent({ type = { id = world.event.S_EVENT_CRASH }, initiator = { unitName = raid.name .. " #1" } })
  luaunit.assertEquals(#logged(raid.name .. " #1 (Tu-22M3) is lost"), 1)
  veafCampaignOps.onFlightEvent({
    type = { id = world.event.S_EVENT_LAND },
    initiator = { unitName = raid.name .. " #1" },
    dcsInitiator = unitAt({ x = 51000, z = 0 }, { type = "Tu-22M3" }),
  })
  luaunit.assertEquals(#logged("(nil)"), 0)
  luaunit.assertEquals(#logged("lands at nil"), 0)
  luaunit.assertEquals(#logged("lands in the open, 1 km from [Poti]"), 1)
end

function TestCampaignDebugLog:test_off_nothing_is_told()
  start({ debug = false })
  veafCampaignLogistics.airStocks.red = 10
  veafCampaignOps.maintainCaps("red")
  luaunit.assertEquals(#logged("[CAMPAIGN"), 0)
end

function TestCampaignDebugLog:test_a_status_every_period()
  start({ debug_status_seconds = 300 })
  veafCampaignLogistics.beat(10)
  veafCampaignLogistics.beat(20)
  veafCampaignLogistics.beat(310)
  local status = logged("[CAMPAIGN STATUS]")
  luaunit.assertEquals(#status, 2)
  luaunit.assertStrContains(status[1], "red: 3 zones, ground 1000 (+240/h), air 220 (+120/h)")
  luaunit.assertStrContains(status[1], "players' credits 500")
end

function TestCampaignDebugLog:test_a_campaign_aircraft_releasing_a_weapon_is_told_with_its_distance_to_its_aim()
  start({ bombers = { min_distance = 50000 } })
  veafCampaignLogistics.airStocks.red = 1000 -- a raid package is paid from the air stock
  local raid = veafCampaignOps.sendRaid("red", veafCampaign.zones["Poti"])
  local shooter = unitAt(
    { x = veafCampaignOps.flightOf(raid.name).aim.x + 2000, z = veafCampaignOps.flightOf(raid.name).aim.z },
    { type = "Tu-22M3" }
  )
  veafCampaignOps.onFlightEvent({
    type = { id = world.event.S_EVENT_SHOT },
    initiator = { unitName = raid.name .. " #1", unitType = "Tu-22M3" },
    dcsInitiator = shooter,
    weaponName = "FAB-250",
  })
  luaunit.assertEquals(#logged("releases FAB-250, 2000 m from its aim"), 1)
end

-- FEAT-CAMPAIGN-IMPACT-LOG: where each bomb or missile ends, and how far from the nearest target (David, 2026-12-04)

--- A weapon in flight: it exists until `gone` is set, and answers its last point.
local function weaponAt(point, options)
  options = options or {}
  local weapon = { gone = false, point = point }
  weapon.isExist = function()
    return not weapon.gone
  end
  weapon.getPoint = function()
    if weapon.point == nil then
      error("no point")
    end
    return { x = weapon.point.x, y = 0, z = weapon.point.z }
  end
  weapon.getTypeName = function()
    return options.name or "GBU-31(V)3/B"
  end
  weapon.getDesc = function()
    return { category = options.category or Weapon.Category.BOMB }
  end
  return weapon
end

--- A player's release of `weapon`, followed until it falls at `point`.
local function shotBy(weapon, point, shooterName)
  dcs_mocks.currentTime = 1000
  veafCampaignOps.onFlightEvent({
    type = { id = world.event.S_EVENT_SHOT },
    initiator = { unitName = shooterName or "Viper #1", unitType = "F-16C_50" },
    dcsInitiator = {
      getPoint = function()
        return { x = 0, y = 5000, z = 0 }
      end,
      getPlayerName = function()
        return not shooterName and "Zip" or nil
      end,
    },
    weapon = weapon,
    weaponName = weapon.getTypeName(),
  })
  dcs_mocks.runScheduled(1000.5)
  weapon.point = point or weapon.point
  weapon.gone = true
  dcs_mocks.runScheduled(1002)
end

function TestCampaignDebugLog:test_a_players_bomb_is_told_with_the_nearest_building_and_its_distance()
  start()
  local factory = veafCampaign.zones["Tkvarcheli"]
  local building = factory.entry.structures[1]
  local bomb = weaponAt({ x = building.x - 12, z = building.z })
  shotBy(bomb)
  luaunit.assertEquals(#logged("GBU-31(V)3/B fired by Viper #1 (player) ends 12 m from Workshop A"), 1)
  luaunit.assertEquals(#logged("in [Tkvarcheli]"), 1)
end

function TestCampaignDebugLog:test_a_destroyed_building_is_no_target()
  start()
  local factory = veafCampaign.zones["Tkvarcheli"]
  for _, building in ipairs(factory.entry.structures) do
    building.alive = false
  end
  local first = factory.entry.structures[1]
  shotBy(weaponAt({ x = first.x, z = first.z }))
  luaunit.assertEquals(#logged("Workshop A"), 0)
  luaunit.assertEquals(#logged("no target within"), 1)
end

function TestCampaignDebugLog:test_a_garrison_unit_nearer_than_any_building_is_the_target()
  start()
  local poti = veafCampaign.zones["Poti"]
  poti.entry.garrison = { { name = "g", units = { { type = "T-72B", x = poti.entry.x, z = 0, heading = 0, alive = true } } } }
  shotBy(weaponAt({ x = poti.entry.x + 30, z = 40 }, { name = "AGM-65D", category = Weapon.Category.MISSILE }))
  luaunit.assertEquals(#logged("AGM-65D fired by Viper #1 (player) ends 50 m from T-72B in [Poti]"), 1)
end

function TestCampaignDebugLog:test_a_convoy_unit_is_a_target()
  start()
  local convoyUnit = unitAt({ x = 70000, z = 70000 }, { type = "BMP-2" })
  veafCampaign.convoys = { { name = "red convoy", to = "Poti", side = "red" } }
  local convoyUnits = veafCampaign.convoyUnits
  veafCampaign.convoyUnits = function()
    return { convoyUnit }
  end
  shotBy(weaponAt({ x = 70000, z = 70100 }))
  veafCampaign.convoyUnits = convoyUnits
  luaunit.assertEquals(#logged("ends 100 m from BMP-2 of the convoy to [Poti]"), 1)
end

-- FEAT-CAMPAIGN-IMPACT-LOG ticket 03: every unit within 300 m of an impact, with its life after the blast

--- A garrison of Poti: one T-72B per distance (metres east of the zone's centre), named `g #n`.
local function garrisonAt(distances)
  local poti = veafCampaign.zones["Poti"]
  local units = {}
  for _, d in ipairs(distances) do
    table.insert(units, { type = "T-72B", x = poti.entry.x + d, z = 0, heading = 0, alive = true })
  end
  poti.entry.garrison = { { name = "g", units = units } }
  return poti
end

--- Make DCS answer for the garrison unit `name` of `garrisonAt`, standing at its record: `life` of `life0` (life0 nil:
--- it cannot be read).
local function liveUnitNamed(name, life, life0)
  dcs_mocks.addUnit(name, {
    getPoint = function()
      local record = veafCampaign.zones["Poti"].entry.garrison[1].units[tonumber(name:match("#(%d+)$"))]
      return { x = record.x, y = 0, z = record.z }
    end,
    getLife = function()
      return life
    end,
    getLife0 = life0 and function()
      return life0
    end or nil,
  })
end

--- The weapon falls on Poti's centre; the clock is moved past the delayed life read.
local function bombFallsAtPoti(poti)
  shotBy(weaponAt({ x = poti.entry.x, z = 0 }))
  dcs_mocks.runScheduled(1001 + veafCampaignOps.IMPACT_LIFE_DELAY + 1)
end

function TestCampaignDebugLog:test_every_unit_within_the_radius_is_listed_nearest_first_with_its_life_percent()
  start()
  local poti = garrisonAt({ 80, 30 })
  liveUnitNamed("g #1", 40, 100)
  liveUnitNamed("g #2", 73, 100)
  bombFallsAtPoti(poti)
  local lines = logged("GBU-31(V)3/B fired by Viper #1 (player), life after the blast: ")
  luaunit.assertEquals(#lines, 1)
  luaunit.assertStrContains(lines[1], "T-72B in [Poti] 30 m 73%, T-72B in [Poti] 80 m 40%")
end

function TestCampaignDebugLog:test_the_radius_edge_is_in_and_beyond_it_is_out()
  start()
  local poti = garrisonAt({ 300, 301 })
  liveUnitNamed("g #1", 100, 100)
  liveUnitNamed("g #2", 100, 100)
  bombFallsAtPoti(poti)
  local lines = logged("life after the blast: ")
  luaunit.assertEquals(#lines, 1)
  luaunit.assertStrContains(lines[1], "300 m 100%")
  luaunit.assertNil(string.find(lines[1], "301 m", 1, true))
end

function TestCampaignDebugLog:test_the_list_is_capped_and_says_how_many_more()
  start()
  local distances = {}
  for i = 1, 15 do
    distances[i] = i * 10
    liveUnitNamed("g #" .. i, 100, 100)
  end
  local poti = garrisonAt(distances)
  bombFallsAtPoti(poti)
  local lines = logged("life after the blast: ")
  luaunit.assertEquals(#lines, 1)
  luaunit.assertStrContains(lines[1], "120 m 100%")
  luaunit.assertNil(string.find(lines[1], "130 m", 1, true))
  luaunit.assertStrContains(lines[1], "… and 3 more")
end

function TestCampaignDebugLog:test_a_unit_that_is_gone_or_dead_at_the_read_says_dead()
  start()
  local poti = garrisonAt({ 10, 20 })
  -- `g #1` is not in the world any more; `g #2` is there with no life left
  liveUnitNamed("g #2", 0, 100)
  bombFallsAtPoti(poti)
  local lines = logged("life after the blast: ")
  luaunit.assertStrContains(lines[1], "10 m dead, T-72B in [Poti] 20 m dead")
end

function TestCampaignDebugLog:test_a_life_that_cannot_be_read_is_not_guessed()
  start()
  local poti = garrisonAt({ 10 })
  liveUnitNamed("g #1", 55, nil)
  bombFallsAtPoti(poti)
  local lines = logged("life after the blast: ")
  luaunit.assertStrContains(lines[1], "10 m life ?")
  luaunit.assertNil(string.find(lines[1], "%%"))
end

function TestCampaignDebugLog:test_a_building_life_is_read_against_the_measured_table()
  start()
  local factory = veafCampaign.zones["Tkvarcheli"]
  local building = factory.entry.structures[1]
  local unknown = factory.entry.structures[2]
  building.type, unknown.type = "Tech hangar A", "Some Other Shape"
  local saved = StaticObject.getByName
  StaticObject.getByName = function(name)
    local life = (name == veafCampaign.structureName(factory, 1)) and 150 or 90
    return {
      isExist = function()
        return true
      end,
      getLife = function()
        return life
      end,
    }
  end
  shotBy(weaponAt({ x = building.x, z = building.z }))
  dcs_mocks.runScheduled(1001 + veafCampaignOps.IMPACT_LIFE_DELAY + 1)
  StaticObject.getByName = saved
  local lines = logged("life after the blast: ")
  luaunit.assertEquals(#lines, 1)
  luaunit.assertStrContains(lines[1], "Tech hangar A in [Tkvarcheli] 0 m 30% of 500 (table)")
  if math.sqrt((unknown.x - building.x) ^ 2 + (unknown.z - building.z) ^ 2) <= veafCampaignOps.IMPACT_TARGET_RADIUS then
    luaunit.assertStrContains(lines[1], "Some Other Shape in [Tkvarcheli]")
    luaunit.assertStrContains(lines[1], "life ? (90 left)")
  end
end

function TestCampaignDebugLog:test_the_life_is_read_once_after_the_end_not_at_the_end()
  start()
  local poti = garrisonAt({ 10 })
  liveUnitNamed("g #1", 100, 100)
  local before = 0
  for _ in pairs(dcs_mocks.scheduledTasks) do
    before = before + 1
  end
  shotBy(weaponAt({ x = poti.entry.x, z = 0 }))
  luaunit.assertEquals(#logged("ends 10 m from T-72B in [Poti]"), 1)
  luaunit.assertEquals(#logged("life after the blast"), 0)
  local pending, lifeRead = {}, nil
  for _, task in pairs(dcs_mocks.scheduledTasks) do
    table.insert(pending, task)
  end
  for _, task in ipairs(pending) do
    if not task.done and task.time >= timer.getTime() + veafCampaignOps.IMPACT_LIFE_DELAY - 0.01 then
      lifeRead = (lifeRead or 0) + 1
    end
  end
  luaunit.assertEquals(lifeRead, 1)
  dcs_mocks.runScheduled(1001 + veafCampaignOps.IMPACT_LIFE_DELAY + 1)
  luaunit.assertEquals(#logged("life after the blast"), 1)
  dcs_mocks.runScheduled(1100)
  luaunit.assertEquals(#logged("life after the blast"), 1)
end

function TestCampaignDebugLog:test_a_unit_killed_by_the_blast_is_listed_dead_but_an_old_wreck_is_not()
  start()
  local poti = garrisonAt({ 10, 20 })
  -- g #1 was killed earlier in the session, g #2 by this very bomb (the death is processed at the blast)
  poti.entry.garrison[1].units[1].alive = false
  poti.entry.garrison[1].units[2].alive = false
  veafCampaignOps.lastDeath["g #1"] = 1000 - 600
  veafCampaignOps.lastDeath["g #2"] = 1000.9
  bombFallsAtPoti(poti)
  local lines = logged("life after the blast: ")
  luaunit.assertEquals(#lines, 1)
  luaunit.assertStrContains(lines[1], "T-72B in [Poti] 20 m dead")
  luaunit.assertNil(string.find(lines[1], "10 m", 1, true))
end

function TestCampaignDebugLog:test_no_life_line_when_nothing_stands_within_the_radius()
  start()
  shotBy(weaponAt({ x = -90000, z = -90000 }))
  luaunit.assertEquals(#logged("life after the blast"), 0)
  luaunit.assertEquals(#logged("no target within 300 m"), 1)
end

function TestCampaignDebugLog:test_the_life_line_is_silent_when_debugging_is_off()
  start({ debug = false })
  local poti = garrisonAt({ 10 })
  bombFallsAtPoti(poti)
  luaunit.assertEquals(#logged("life after the blast"), 0)
end

function TestCampaignDebugLog:test_beyond_the_radius_no_target_is_named_and_the_nearest_zone_is()
  start()
  shotBy(weaponAt({ x = -90000, z = -90000 }))
  local lines = logged("fired by Viper #1 (player) ends ")
  luaunit.assertEquals(#lines, 1)
  luaunit.assertStrContains(lines[1], " m from [")
  luaunit.assertStrContains(lines[1], "no target within 300 m")
end

function TestCampaignDebugLog:test_a_gun_shell_and_a_rocket_are_not_followed()
  start()
  shotBy(weaponAt({ x = 0, z = 0 }, { category = Weapon.Category.SHELL }))
  shotBy(weaponAt({ x = 0, z = 0 }, { category = Weapon.Category.ROCKET }))
  luaunit.assertEquals(#logged("fired by"), 0)
end

function TestCampaignDebugLog:test_a_weapon_with_no_readable_point_is_told_not_raised()
  start()
  local bomb = weaponAt(nil)
  shotBy(bomb)
  luaunit.assertEquals(#logged("GBU-31(V)3/B fired by Viper #1 (player) ends at a place that cannot be read"), 1)
end

function TestCampaignDebugLog:test_a_weapon_still_flying_when_the_tracking_stops_says_so()
  start()
  dcs_mocks.currentTime = 1000
  local missile = weaponAt({ x = -90000, z = -90000 }, { name = "AGM-84E", category = Weapon.Category.MISSILE })
  veafCampaignOps.onFlightEvent({
    type = { id = world.event.S_EVENT_SHOT },
    initiator = { unitName = "Viper #1", unitType = "F-16C_50" },
    weapon = missile,
    weaponName = "AGM-84E",
  })
  dcs_mocks.runScheduled(1000 + veafCampaignOps.BOMB_TRACK_MAX + 1)
  luaunit.assertEquals(#logged("AGM-84E fired by Viper #1 is still flying after"), 1)
end

function TestCampaignDebugLog:test_the_impact_is_silent_when_debugging_is_off()
  start({ debug = false })
  shotBy(weaponAt({ x = 0, z = 0 }))
  luaunit.assertEquals(#logged("fired by"), 0)
end

function TestCampaignDebugLog:test_a_campaign_bomber_keeps_its_own_line_and_gets_the_impact_line_too()
  start({ bombers = { min_distance = 50000 } })
  veafCampaignLogistics.airStocks.red = 1000 -- a raid package is paid from the air stock
  local raid = veafCampaignOps.sendRaid("red", veafCampaign.zones["Poti"])
  local aim = veafCampaignOps.flightOf(raid.name).aim
  shotBy(weaponAt({ x = aim.x + 30, z = aim.z + 40 }, { name = "FAB-250" }), nil, raid.name .. " #1")
  luaunit.assertEquals(#logged("a bomb falls x="), 1)
  luaunit.assertEquals(#logged("FAB-250 fired by " .. raid.name .. " #1 ends"), 1)
end

-- FIX-CAMPAIGN-BOMBER-OWN-BOMB: a B-1B hit by its own GBU-38 6 s after its first releases (2026-12-08). What the
-- bomber and its bombs do in the seconds after a release is logged, so the next raid tells which lead holds.

function TestCampaignDebugLog:test_a_bomb_is_placed_against_the_bombers_heading()
  local bomber = { point = { x = 0, y = 8000, z = 0 }, velocity = { x = 220, y = 0, z = 0 } }
  luaunit.assertEquals(veafCampaignOps.describeClearance(bomber, { x = 50, y = 7990, z = -10 }), "50 m ahead, 10 m left, 10 m below")
  -- flying east, a point to the south is on its right and one to the east ahead
  bomber.velocity = { x = 0, y = 0, z = 220 }
  luaunit.assertEquals(veafCampaignOps.describeClearance(bomber, { x = -30, y = 8020, z = -40 }), "40 m behind, 30 m right, 20 m above")
end

--- A campaign bomber in flight at `point`, flying north at 220 m/s and climbing at `climb`; `alive` false removes it.
local function bomberAt(point, climb)
  local bomber = { alive = true, point = point }
  bomber.isExist = function()
    return bomber.alive
  end
  bomber.getPoint = function()
    return { x = bomber.point.x, y = bomber.point.y, z = bomber.point.z }
  end
  bomber.getVelocity = function()
    return { x = 220, y = climb or 0, z = 0 }
  end
  bomber.getAmmo = function()
    return {}
  end
  return bomber
end

--- A bomb in the air at `point` (a vec3), as long as `gone` is not set.
local function bombAt(point)
  local bomb = { gone = false, point = point }
  bomb.isExist = function()
    return not bomb.gone
  end
  bomb.getPoint = function()
    return { x = bomb.point.x, y = bomb.point.y, z = bomb.point.z }
  end
  bomb.getTypeName = function()
    return "GBU-38"
  end
  bomb.getDesc = function()
    return { category = Weapon.Category.BOMB }
  end
  return bomb
end

local function releaseFrom(raid, bomber, bomb, at)
  dcs_mocks.currentTime = at
  veafCampaignOps.onFlightEvent({
    type = { id = world.event.S_EVENT_SHOT },
    initiator = { unitName = raid.name .. " #1", unitType = "B-1B" },
    dcsInitiator = bomber,
    weapon = bomb,
    weaponName = "GBU-38",
  })
end

function TestCampaignDebugLog:test_after_a_release_the_bomber_and_its_nearest_bomb_are_told_every_second()
  start({ bombers = { min_distance = 50000 } })
  veafCampaignLogistics.airStocks.red = 1000 -- a raid package is paid from the air stock
  local raid = veafCampaignOps.sendRaid("red", veafCampaign.zones["Poti"])
  local bomber = bomberAt({ x = 0, y = 8147, z = 0 }, 1.5)
  releaseFrom(raid, bomber, bombAt({ x = 120, y = 8100, z = 0 }), 1000)
  dcs_mocks.runScheduled(1002)
  local lines = logged("after its release")
  luaunit.assertEquals(#lines, 2)
  luaunit.assertStrContains(lines[1], raid.name .. " #1, 1 s after its release: 8147 m, heading 0, climbing 1.5 m/s, 220 m/s")
  luaunit.assertStrContains(lines[1], "nearest of 1 bomb(s): 120 m ahead, 0 m right, 47 m below")
end

function TestCampaignDebugLog:test_the_release_track_stops_after_its_seconds_and_a_new_release_extends_it()
  start({ bombers = { min_distance = 50000 } })
  veafCampaignLogistics.airStocks.red = 1000 -- a raid package is paid from the air stock
  local raid = veafCampaignOps.sendRaid("red", veafCampaign.zones["Poti"])
  local bomber = bomberAt({ x = 0, y = 8000, z = 0 })
  local first = bombAt({ x = 500, y = 7000, z = 0 })
  releaseFrom(raid, bomber, first, 1000)
  dcs_mocks.runScheduled(1005)
  releaseFrom(raid, bomber, bombAt({ x = 30, y = 7990, z = 0 }), 1005)
  dcs_mocks.runScheduled(1006)
  luaunit.assertStrContains(logged("6 s after its release")[1], "nearest of 2 bomb(s): 30 m ahead")
  -- a bomb that ended is no longer counted
  first.gone = true
  dcs_mocks.runScheduled(1007)
  luaunit.assertStrContains(logged("7 s after its release")[1], "nearest of 1 bomb(s)")
  dcs_mocks.runScheduled(1005 + veafCampaignOps.RELEASE_TRACK_SECONDS + 5)
  luaunit.assertEquals(#logged("after its release"), 5 + veafCampaignOps.RELEASE_TRACK_SECONDS)
end

function TestCampaignDebugLog:test_the_release_track_stops_with_the_bomber()
  start({ bombers = { min_distance = 50000 } })
  veafCampaignLogistics.airStocks.red = 1000 -- a raid package is paid from the air stock
  local raid = veafCampaignOps.sendRaid("red", veafCampaign.zones["Poti"])
  local bomber = bomberAt({ x = 0, y = 8000, z = 0 })
  releaseFrom(raid, bomber, bombAt({ x = 50, y = 7990, z = 0 }), 1000)
  dcs_mocks.runScheduled(1001)
  bomber.alive = false
  dcs_mocks.runScheduled(1010)
  luaunit.assertEquals(#logged("after its release"), 1)
end

function TestCampaignDebugLog:test_each_aircraft_of_a_bomber_group_has_its_own_track()
  start({ bombers = { min_distance = 50000 } })
  veafCampaignLogistics.airStocks.red = 1000 -- a raid package is paid from the air stock
  local raid = veafCampaignOps.sendRaid("red", veafCampaign.zones["Poti"])
  releaseFrom(raid, bomberAt({ x = 0, y = 8000, z = 0 }), bombAt({ x = 50, y = 7990, z = 0 }), 1000)
  dcs_mocks.currentTime = 1000
  veafCampaignOps.onFlightEvent({
    type = { id = world.event.S_EVENT_SHOT },
    initiator = { unitName = raid.name .. " #2", unitType = "B-1B" },
    dcsInitiator = bomberAt({ x = 0, y = 9000, z = 500 }),
    weapon = bombAt({ x = 80, y = 8990, z = 500 }),
    weaponName = "GBU-38",
  })
  dcs_mocks.runScheduled(1001)
  luaunit.assertStrContains(logged(raid.name .. " #1, 1 s after its release")[1], "8000 m")
  luaunit.assertStrContains(logged(raid.name .. " #2, 1 s after its release")[1], "nearest of 1 bomb(s): 80 m ahead")
end

function TestCampaignDebugLog:test_a_players_release_is_not_tracked_this_way()
  start()
  releaseFrom({ name = "Viper" }, bomberAt({ x = 0, y = 5000, z = 0 }), bombAt({ x = 50, y = 4990, z = 0 }), 1000)
  dcs_mocks.runScheduled(1005)
  luaunit.assertEquals(#logged("after its release"), 0)
end

function TestCampaignDebugLog:test_a_campaign_aircraft_shot_down_is_told_with_its_killer()
  start({ bombers = { min_distance = 50000 } })
  veafCampaignLogistics.airStocks.red = 1000 -- a raid package is paid from the air stock
  local raid = veafCampaignOps.sendRaid("red", veafCampaign.zones["Poti"])
  veafCampaignOps.onFlightEvent({
    type = { id = world.event.S_EVENT_KILL },
    initiator = { unitName = "Viper #1", unitType = "F-16C_50" },
    target = { unitName = raid.name .. " #1", unitType = "Tu-22M3" },
  })
  luaunit.assertEquals(#logged("Viper #1 (F-16C_50) kills " .. raid.name .. " #1 (Tu-22M3)"), 1)
end

-- ---------------------------------------------------------------------------
-- The enemy's CAP stays out of the players' air defence (David, 2026-11-16)
-- ---------------------------------------------------------------------------
TestCampaignCapReach = { setUp = setUpSuite, tearDown = tearDownSuite }

function TestCampaignCapReach:test_the_cap_stops_short_of_the_enemy_air_defence()
  start()
  -- Senaki is 50 km from Poti, whose garrison is assumed to reach 20 km: 50 - 20 - 15 = 15 km
  local radius, limit = veafCampaignOps.capRadius("red", veafCampaign.zones["Senaki"])
  luaunit.assertEquals({ radius, limit }, { 15000, "Poti" })
end

function TestCampaignCapReach:test_never_below_its_floor()
  start(nil, function(d)
    d.zones[2].x = 90000 -- Poti 10 km from Senaki
  end)
  luaunit.assertEquals(veafCampaignOps.capRadius("red", veafCampaign.zones["Senaki"]), veafCampaignOps.CAP_MIN_RADIUS)
end

function TestCampaignCapReach:test_far_from_any_defence_it_keeps_its_full_reach()
  start(nil, function(d)
    d.zones[1].owner, d.zones[1].garrison = "neutral", nil
    d.zones[2].owner, d.zones[2].garrison = "neutral", nil
  end)
  luaunit.assertEquals(veafCampaignOps.capRadius("red", veafCampaign.zones["Senaki"]), veafCampaignOps.CAP_RADIUS)
end

-- ---------------------------------------------------------------------------
-- AWACS and tankers: the campaign feeds the SUPPORT module (ticket 20, point 14)
-- ---------------------------------------------------------------------------
TestCampaignSupport = { setUp = setUpSuite, tearDown = tearDownSuite }

function TestCampaignSupport:test_the_threats_are_the_enemy_zones_at_their_reach_asleep_or_awake()
  start()
  veafCampaign.zones["Senaki"].entry.reach = 120000
  local threats = {}
  for _, threat in ipairs(veafCampaignOps.supportThreats(coalition.side.BLUE)) do
    threats[threat.name] = threat.reach
  end
  luaunit.assertEquals(threats["Senaki"], 120000)
  luaunit.assertNil(threats["Poti"], "a zone of ours is no threat")
end

function TestCampaignSupport:test_the_front_is_our_zone_nearest_the_threat()
  start()
  -- Poti (ours) stands 50 km from Senaki
  luaunit.assertEquals(veafCampaignOps.supportFront(coalition.side.BLUE, nil, { center = { x = 100000, z = 0 } }), 50000)
end

function TestCampaignSupport:test_the_campaign_hands_its_hooks_to_the_module()
  veafSupport = {}
  start()
  luaunit.assertEquals(veafSupport.threatSource, veafCampaignOps.supportThreats)
  luaunit.assertEquals(veafSupport.frontLimit, veafCampaignOps.supportFront)
  veafSupport.tell(coalition.side.BLUE, "Magic moves")
  luaunit.assertEquals(#messagesContaining(veaf.t("campaign.speaker.blue") .. "Magic moves"), 1)
  veafSupport = nil
end

-- ---------------------------------------------------------------------------
-- Self-check
-- ---------------------------------------------------------------------------
TestCampaignV15SelfCheck = { setUp = setUpSuite, tearDown = tearDownSuite }

function TestCampaignV15SelfCheck:test_every_mechanism_has_its_line()
  start()
  local text = veafCampaign.selfCheckText()
  luaunit.assertStrContains(text, "OK  factories: 1, buildings standing 3 of 3, 0 destroyed")
  luaunit.assertStrContains(text, "OK  territory: drawn 1 time(s)")
  luaunit.assertStrContains(text, "OK  resources: blue ground 1000 (+60/h), air 220 (+120/h), red ground 1000 (+240/h), air 220 (+120/h)")
  luaunit.assertStrContains(text, "OK  network: 0 delivery(ies) on the way")
  luaunit.assertStrContains(text, "OK  paid spawns: 0 charged, 0 refused")
  luaunit.assertStrContains(text, "OK  sappers: 0 team(s)")
  luaunit.assertStrContains(text, "OK  warehouses: 0 restored")
  luaunit.assertStrContains(text, "OK  bombers: 0 raid(s)")
end

-- ---------------------------------------------------------------------------
-- What the second raid in game showed (David, 2026-11-16)
-- ---------------------------------------------------------------------------
TestCampaignSecondRaid = {
  setUp = function(self)
    setUpSuite(self)
    self.unitByName = Unit.getByName
  end,
  tearDown = function(self)
    Unit.getByName = self.unitByName
    tearDownSuite(self)
  end,
}

--- A garrison unit of a zone, alive in DCS, carrying `missiles`.
local function airDefenceUnit(missiles)
  return {
    hasAttribute = function(_, attribute)
      return attribute == "Air Defence"
    end,
    getAmmo = function()
      return missiles > 0 and { { count = missiles, desc = { category = Weapon.Category.MISSILE } } } or nil
    end,
  }
end

function TestCampaignSecondRaid:test_the_missiles_left_in_each_zone_s_air_defence_are_logged()
  start()
  Unit.getByName = function(name)
    if name == "Kobuleti garrison #1" then
      return airDefenceUnit(3)
    elseif name == "Kobuleti garrison #2" then
      return airDefenceUnit(0)
    end
    return nil
  end
  veafCampaignOps.reportAirDefences()
  -- an empty launcher still counts: that is the point
  luaunit.assertEquals(#logged("[CAMPAIGN AIRDEF] [Kobuleti] blue: 3 missiles left on 2 air defence units (T-72B 3, BMP-2 0)"), 1)
  luaunit.assertEquals(#logged("[Poti]"), 0)
end

function TestCampaignSecondRaid:test_a_release_tells_what_the_aircraft_has_left()
  start()
  veafCampaignOps.flights = { { name = "red bomber Senaki", side = "red", role = "bomber", aim = { x = 0, z = 0 } } }
  veafCampaignOps.onFlightEvent({
    type = { id = world.event.S_EVENT_SHOT },
    initiator = { unitName = "red bomber Senaki #1", unitType = "Tu-22M3" },
    weaponName = "FAB_250",
    dcsInitiator = {
      getPoint = function()
        return { x = 7000, y = 7000, z = 0 }
      end,
      getAmmo = function()
        return { { count = 31, desc = { category = Weapon.Category.BOMB } } }
      end,
    },
  })
  -- the count also keeps DCS from folding two identical lines into one
  -- and where it fires from (2026-11-16: 33 releases logged 50 km from the aim where David saw them on the target)
  luaunit.assertEquals(#logged("releases FAB_250, 7000 m from its aim, near [Kobuleti] 7 km, 31 left"), 1)
end

function TestCampaignSecondRaid:test_a_flight_just_spawned_is_not_lost_while_dcs_has_not_registered_it()
  start()
  dcs_mocks.currentTime = 1000
  table.insert(veafCampaignOps.flights, { name = "red cap Senaki", side = "red", role = "cap", spawnedAt = 1000 })
  dcs_mocks.currentTime = 1030
  luaunit.assertEquals(veafCampaignOps.flightsUp("red", "cap"), 1)
  dcs_mocks.currentTime = 1000 + veafCampaignOps.FLIGHT_GRACE + 1
  luaunit.assertEquals(veafCampaignOps.flightsUp("red", "cap"), 0)
end

function TestCampaignSecondRaid:test_a_flight_never_takes_the_name_of_one_dcs_has_not_registered_yet()
  start()
  veafAircraftSpawn.spawnAirplaneGroup = function(groupData)
    table.insert(self.flights, { group = groupData })
    return groupData.name -- DCS does not answer it by name yet
  end
  local first =
    veafCampaignOps.spawnFlight("red", "cap", veafCampaign.zones["Senaki"], "zone_defense", { zone = { x = 0, y = 0, radius = 1 } }, 6000)
  local second =
    veafCampaignOps.spawnFlight("red", "cap", veafCampaign.zones["Senaki"], "zone_defense", { zone = { x = 0, y = 0, radius = 1 } }, 6000)
  luaunit.assertNotEquals(first, second)
end

function TestCampaignSecondRaid:test_no_cap_where_even_its_smallest_circle_is_under_the_enemy_sams()
  start(nil, function(d)
    d.zones[2].x = 90000 -- Poti 10 km from Senaki
  end)
  veafCampaignLogistics.airStocks.red = 1000
  veafCampaignOps.maintainCaps("red")
  luaunit.assertEquals(#self.flights, 0)
  luaunit.assertEquals(veafCampaignLogistics.stock("red", "air"), 1000)
  luaunit.assertEquals(
    #logged(
      "red sends no CAP: even 5 km over every front zone is under the enemy's air defence, or has no airfield (first: [Senaki], under [Poti])"
    ),
    1
  )
end

-- ---------------------------------------------------------------------------
-- An evening's balance (FIX-CAMPAIGN-ECONOMY-BALANCE 03)
-- ---------------------------------------------------------------------------
TestCampaignEconomySummary = { setUp = setUpSuite, tearDown = tearDownSuite }

--- The dcs.log lines holding `text`.
local function summaryLines(text)
  local found = {}
  for _, entry in ipairs(dcs_mocks.logs) do
    if string.find(entry.text, text, 1, true) then
      table.insert(found, entry.text)
    end
  end
  return found
end

function TestCampaignEconomySummary:test_both_sides_resources_and_the_players_spawns_are_booked_by_kind()
  start()
  veafCampaignEconomy.credits = 500
  veafCampaignLogistics.stocks.red, veafCampaignLogistics.stocks.blue = 1000, 300
  veafCampaignEconomy.openLedger()
  -- the players' paid spawn, in credits
  spawned(self, "armor 9", { "T-72B", "T-72B", "BMP-2" })
  veafCampaignLogistics.spawnPaid("armoredPlatoon", { side = BLUE }, "armor 9", BLUE)
  -- the enemy: half an hour of production, a CAP, a convoy, a supply, a refund
  veafCampaignLogistics.produce(1800)
  veafCampaign.pay("red", 60, "partial", "a CAP", "flight")
  veafCampaign.pay("red", 40, "partial", "convoy", "convoy")
  veafCampaignLogistics.pay("red", 16, "essential", "the supply of Tkvarcheli", "reinforcement")
  veafCampaignLogistics.credit("red", 10, "refund")
  veafCampaignEconomy.summarizeSession("the mission ends")
  luaunit.assertEquals(#summaryLines("ECONOMY SUMMARY blue credits: 500 at the start, 404 at the end"), 1)
  luaunit.assertEquals(#summaryLines("ECONOMY SUMMARY blue credits spent 96: spawn 96 (x1)"), 1)
  -- red makes 240 points an hour: 120 in half an hour
  luaunit.assertEquals(#summaryLines("ECONOMY SUMMARY red resources: 1000 at the start, 1014 at the end"), 1)
  luaunit.assertEquals(#summaryLines("ECONOMY SUMMARY red resources earned 130: production 120, refund 10 (x1)"), 1)
  luaunit.assertEquals(#summaryLines("ECONOMY SUMMARY red resources spent 116: flight 60 (x1), convoy 40 (x1), reinforcement 16 (x1)"), 1)
  -- the players' side's resources too: 60 points an hour
  luaunit.assertEquals(#summaryLines("ECONOMY SUMMARY blue resources earned 30: production 30"), 1)
end

function TestCampaignEconomySummary:test_the_enemy_flights_and_helicopters_book_their_kind()
  start()
  veafCampaignEconomy.openLedger()
  veafCampaignLogistics.airStocks.red = 1000
  veafCampaignOps.paidSortie("red", 60, "a CAP", function()
    return "cap"
  end)
  veafCampaignOps.paidSortie("red", 15, "a supply helicopter", function()
    return "helo"
  end, "helicopter")
  local spent = veafCampaignEconomy.ledger["red air"].spent
  luaunit.assertEquals(spent.flight.amount, 60)
  luaunit.assertEquals(spent.helicopter.amount, 15)
end

-- ---------------------------------------------------------------------------
-- The `supply` block of the sitac block (FEAT-CAMPAIGN-SITAC-UNITS 05)
-- ---------------------------------------------------------------------------
TestCampaignSitacSupply = {
  setUp = function(self)
    TestCampaignStaging.setUp(self)
    self.LOtoLL = coord.LOtoLL
    -- one degree of latitude per 100 km north, of longitude per 100 km east, from 36N 37E
    coord.LOtoLL = function(point)
      return 36 + point.x / 100000, 37 + point.z / 100000, 0
    end
  end,
  tearDown = function(self)
    coord.LOtoLL = self.LOtoLL
    dcs_mocks.currentTime = 0
    veafCampaignOps.helicopters = {}
    TestCampaignStaging.tearDown(self)
  end,
}

local function supplyOf(side)
  return veafCampaign.stateTable().sitac.supply[side]
end

--- A point of the map as the block writes it.
local function pair(x, z)
  return { 36 + x / 100000, 37 + (z or 0) / 100000 }
end

--- Whether a table is a sequence with no hole: the keys are 1..n and nothing else.
local function isSequence(list)
  local count = 0
  for _ in pairs(list) do
    count = count + 1
  end
  return count == #list
end

function TestCampaignSitacSupply:test_both_sides_are_present_with_their_stock_and_production()
  start()
  veafCampaignLogistics.stocks.blue, veafCampaignLogistics.stocks.red = 700, 250
  local supply = veafCampaign.stateTable().sitac.supply
  luaunit.assertEquals(supply.blue.stock, 700)
  luaunit.assertEquals(supply.red.stock, 250)
  luaunit.assertEquals(supply.red.per_hour, math.floor(veafCampaignLogistics.productionPerHour("red")))
  luaunit.assertTrue(supply.red.per_hour > supply.blue.per_hour, "red owns the factory")
  luaunit.assertEquals(supply.blue.deliveries, {})
  luaunit.assertEquals(supply.red.deliveries, {})
end

function TestCampaignSitacSupply:test_a_factory_is_listed_with_its_buildings_standing()
  start()
  local structures = veafCampaign.zones["Tkvarcheli"].entry.structures
  structures[1].alive = false
  luaunit.assertEquals(supplyOf("red").factories, { { zone = "Tkvarcheli", standing = #structures - 1, total = #structures } })
  luaunit.assertEquals(supplyOf("blue").factories, {})
end

function TestCampaignSitacSupply:test_a_route_gives_its_source_kind_and_delay_in_seconds()
  start()
  local routes = supplyOf("red").routes
  luaunit.assertEquals(routes[1], { zone = "Senaki", source = "Tkvarcheli", kind = "factory", delay = 1200 })
  luaunit.assertEquals(routes[2], { zone = "Zugdidi", source = "Tkvarcheli", kind = "factory", delay = 600 })
  luaunit.assertEquals(routes[3], { zone = "Tkvarcheli", source = "Tkvarcheli", kind = "factory", delay = 0 })
end

function TestCampaignSitacSupply:test_a_zone_no_source_reaches_is_listed_as_cut_off()
  start()
  destroyAllBuildingsOf("Tkvarcheli")
  for _, side in ipairs({ "red", "blue" }) do
    for _, route in ipairs(supplyOf(side).routes) do
      luaunit.assertEquals(route, { zone = route.zone, cut_off = true })
    end
  end
  luaunit.assertEquals(#supplyOf("blue").routes, 2, "Kobuleti and Poti, the zones of the side only")
end

function TestCampaignSitacSupply:test_a_delivery_still_waiting_for_its_delay_runs_from_its_source_to_its_zone()
  start()
  veafCampaign.zones["Zugdidi"].entry.garrison = garrison("Zugdidi", { 1 })
  veafCampaignLogistics.dispatchDeliveries(0)
  dcs_mocks.currentTime = 100
  local delivery = supplyOf("red").deliveries[1]
  luaunit.assertEquals(delivery.zone, "Zugdidi")
  luaunit.assertEquals(delivery.source, "Tkvarcheli")
  luaunit.assertEquals(delivery.how, "timer")
  luaunit.assertEquals(delivery.phase, "waiting_delay")
  luaunit.assertEquals(delivery.eta, 500)
  luaunit.assertEquals(delivery.cost, veafCampaignLogistics.deliveries[1].cost)
  luaunit.assertEquals(delivery.route, { pair(200000), pair(150000) })
  luaunit.assertEquals(#supplyOf("blue").deliveries, 0, "the other side's list is its own")
end

function TestCampaignSitacSupply:test_a_delivery_waiting_for_calm_says_so_with_the_time_left()
  factoryUnderStaging()
  dcs_mocks.currentTime = 1100 -- the zone lost a unit at 1000: calm at 1300, due at 1300 + 120 s of staging
  local delivery = supplyOf("red").deliveries[1]
  luaunit.assertEquals(delivery.phase, "waiting_calm")
  luaunit.assertEquals(delivery.eta, 320)
  luaunit.assertEquals(delivery.how, "timer", "nothing stands yet: only the delay")
  luaunit.assertEquals(delivery.cost, 6)
  luaunit.assertEquals(delivery.route, { pair(200000) }, "a zone that supplies itself: one point")
end

function TestCampaignSitacSupply:test_a_staged_convoy_is_the_point_where_it_stands()
  factoryUnderStaging()
  veafCampaignLogistics.arriveDeliveries(1300)
  dcs_mocks.currentTime = 1350
  local delivery = supplyOf("red").deliveries[1]
  luaunit.assertEquals(delivery.how, "staged")
  luaunit.assertEquals(delivery.phase, "staged")
  luaunit.assertEquals(delivery.eta, 70)
  luaunit.assertEquals(#delivery.route, 1)
  local unit = self.staged[1].group.units[1]
  luaunit.assertEquals(delivery.route[1], pair(unit.x, unit.y))
end

function TestCampaignSitacSupply:test_a_zone_that_supplies_itself_is_a_timer_until_its_convoy_stands()
  factoryUnderStaging()
  luaunit.assertEquals(supplyOf("red").deliveries[1].how, "timer")
  veafCampaignLogistics.arriveDeliveries(1300)
  luaunit.assertEquals(supplyOf("red").deliveries[1].how, "staged")
end

function TestCampaignSitacSupply:test_a_cut_off_zone_repaired_anyway_is_a_timer_with_the_real_record_shape()
  start({ network = { convoy_units = 0 } })
  veafCampaign.zones["Zugdidi"].entry.garrison = garrison("Zugdidi", { 1 })
  veafCampaignLogistics.dispatchDeliveries(0)
  local record = veafCampaignLogistics.deliveries[1]
  luaunit.assertNil(record.convoy)
  luaunit.assertNil(record.stage)
  local delivery = supplyOf("red").deliveries[1]
  luaunit.assertEquals(delivery.how, "timer")
  luaunit.assertEquals(delivery.phase, "waiting_delay")
end

function TestCampaignSitacSupply:test_a_staged_convoy_held_for_lack_of_calm_reads_waiting_calm()
  local tkvarcheli = factoryUnderStaging()
  veafCampaignLogistics.arriveDeliveries(1300)
  dcs_mocks.currentTime = 1419
  luaunit.assertEquals(supplyOf("red").deliveries[1].phase, "staged")
  tkvarcheli.lastLossAt = 1350 -- attacked meanwhile: the units wait, the convoy stays
  dcs_mocks.currentTime = 1420
  local delivery = supplyOf("red").deliveries[1]
  luaunit.assertEquals(delivery.phase, "waiting_calm")
  luaunit.assertNil(delivery.eta)
  luaunit.assertEquals(delivery.how, "staged", "the convoy is still there")
  luaunit.assertEquals(#delivery.route, 1)
end

function TestCampaignSitacSupply:test_a_convoy_that_arrived_but_is_held_reads_waiting_calm()
  local senaki = senakiNeedsConvoys(self)
  veafCampaignLogistics.dispatchDeliveries(0)
  convoyTo(self, senaki:getCenter())
  luaunit.assertEquals(supplyOf("red").deliveries[1].phase, "on_road", "arrived, nothing holds it: next beat")
  luaunit.assertEquals(supplyOf("red").deliveries[1].eta, 0)
  senaki.lastLossAt = 0
  dcs_mocks.currentTime = 100
  local delivery = supplyOf("red").deliveries[1]
  luaunit.assertEquals(delivery.phase, "waiting_calm")
  luaunit.assertNil(delivery.eta)
  luaunit.assertEquals(delivery.how, "convoy")
end

function TestCampaignSitacSupply:test_a_road_convoy_takes_the_axis_of_its_entry_in_units()
  local senaki = senakiNeedsConvoys(self)
  veafCampaignLogistics.dispatchDeliveries(0)
  convoyTo(self, { x = 150000, z = 0 }) -- 50 km from Senaki, at the 70 km/h of `supply_speed`
  local sitac = veafCampaign.stateTable().sitac
  local delivery = sitac.supply.red.deliveries[1]
  luaunit.assertEquals(delivery.phase, "on_road")
  luaunit.assertEquals(delivery.how, "convoy")
  luaunit.assertEquals(delivery.eta, 2571)
  luaunit.assertEquals(delivery.cost, veafCampaignLogistics.deliveries[1].cost)
  luaunit.assertEquals(delivery.route, { pair(200000), pair(senaki:getCenter().x) })
  local fromUnits
  for _, unit in ipairs(sitac.units) do
    if unit.kind == "convoy" and unit.route then
      fromUnits = unit.route
    end
  end
  luaunit.assertEquals(delivery.route, fromUnits)
end

--- A supply helicopter's record as `sendHelicopter` writes it, its group flying at x = 20000.
local function helicopterRecord(fields)
  local record = {
    name = "blue supply Poti",
    side = "blue",
    from = "Kobuleti",
    to = "Poti",
    kind = "resupply",
    startedAt = 0,
    cost = 15,
    start = { x = 10, z = 5 },
    landing = { x = 50000, z = 0 },
    speed = 40,
  }
  for key, value in pairs(fields or {}) do
    record[key] = value
  end
  dcs_mocks.addGroup(record.name, {
    getUnits = function()
      return { unitAt({ x = 20000, z = 0 }, { inAir = true }) }
    end,
  })
  return record
end

function TestCampaignSitacSupply:test_a_supply_helicopter_flies_from_its_takeoff_point_to_the_zone_it_supplies()
  start()
  local record = helicopterRecord()
  veafCampaignOps.helicopters =
    { record, { name = "red supply", side = "red", from = "Senaki", to = "Zugdidi", kind = "resupply", done = true } }
  local delivery = supplyOf("blue").deliveries[1]
  luaunit.assertEquals(delivery.how, "helicopter")
  luaunit.assertEquals(delivery.phase, "in_the_air")
  luaunit.assertEquals({ delivery.zone, delivery.source }, { "Poti", "Kobuleti" })
  luaunit.assertEquals(delivery.route, { pair(10, 5), pair(50000) }, "from where it took off, not from the zone's centre")
  luaunit.assertEquals(delivery.cost, 15)
  luaunit.assertEquals(delivery.eta, 750, "30 km left at 40 m/s")
  luaunit.assertEquals(#supplyOf("blue").deliveries, 1)
  luaunit.assertEquals(#supplyOf("red").deliveries, 0, "a finished helicopter is not listed")
  record.landedAt = 90
  delivery = supplyOf("blue").deliveries[1]
  luaunit.assertEquals(delivery.phase, "landed")
  luaunit.assertEquals(delivery.eta, 0)
end

function TestCampaignSitacSupply:test_a_helicopter_that_cannot_be_read_has_no_eta()
  start()
  veafCampaignOps.helicopters = { helicopterRecord({ name = "gone" }) }
  dcs_mocks.removeGroup("gone")
  local delivery = supplyOf("blue").deliveries[1]
  luaunit.assertNil(delivery.eta)
  luaunit.assertEquals(delivery.cost, 15)
end

function TestCampaignSitacSupply:test_a_capture_helicopter_is_no_supply()
  start()
  veafCampaignOps.helicopters = { helicopterRecord({ kind = "capture", to = "Senaki" }) }
  luaunit.assertEquals(supplyOf("blue").deliveries, {})
end

function TestCampaignSitacSupply:test_every_list_is_a_sequence_with_no_hole_also_once_written()
  senakiNeedsConvoys(self)
  veafCampaignLogistics.dispatchDeliveries(0)
  veafCampaignOps.helicopters = { helicopterRecord() }
  local sitac = veafCampaign.stateTable().sitac
  local reloaded = assert(loadstring("return " .. veafCampaign.serialize(sitac)))()
  for _, block in ipairs({ sitac.supply, reloaded.supply }) do
    for _, side in ipairs({ "blue", "red" }) do
      local supply = block[side]
      for _, name in ipairs({ "factories", "routes", "deliveries" }) do
        luaunit.assertTrue(isSequence(supply[name]), side .. "." .. name)
      end
      for _, delivery in ipairs(supply.deliveries) do
        luaunit.assertTrue(isSequence(delivery.route))
      end
    end
  end
  luaunit.assertEquals(#reloaded.supply.red.deliveries, 1)
end

function TestCampaignSitacSupply:test_the_block_leaves_the_sides_as_they_were()
  start()
  veafCampaignLogistics.stocks.blue, veafCampaignLogistics.stocks.red = 700, 250
  local sides = veafCampaign.stateTable().sitac.sides
  luaunit.assertEquals(sides.blue.resources, 700)
  luaunit.assertEquals(sides.red, { resources = 250, air = 220 })
  luaunit.assertNil(sides.blue.supply)
end

-- ---------------------------------------------------------------------------
-- The friendly CAP (FEAT-CAMPAIGN-REX-FEEDBACK-2026-12-12 07)
-- ---------------------------------------------------------------------------
-- Rex, 2026-12-13: "déployer ça automatiquement plutôt que de passer par le menu". A side listed in `cap` beside the
-- players keeps one CAP up while an enemy fighter flies, paid from its stock, bound by the PRD's constraint on every
-- automatic sortie: back-off on failures, a budget per hour, the reserve, one at a time.
TestCampaignFriendlyCap = { setUp = setUpSuite, tearDown = tearDownSuite }

--- A red fighter flight in the air, x metres along the line of zones.
local function redFighterUp(name, x)
  name = name or "red cap Senaki"
  local fighter = unitAt({ x = x or 110000 }, { inAir = true, type = "MiG-29A" })
  fighter.getID = function()
    return 501
  end
  fighter.hasAttribute = function()
    return false
  end
  dcs_mocks.addGroup(name, {
    getUnits = function()
      return { fighter }
    end,
  })
  table.insert(veafCampaignOps.flights, { name = name, side = "red", role = "cap", spawnedAt = timer.getTime() })
  return fighter
end

local function blueCaps()
  local found = {}
  for _, flight in ipairs(veafCampaignOps.flights) do
    if flight.side == "blue" and flight.role == "cap" and flight.auto then
      table.insert(found, flight)
    end
  end
  return found
end

--- The last blue CAP ends: shot down (`destroyed`) or gone, `FLIGHT_GRACE` past.
local function endLastBlueCap(destroyed)
  local caps = blueCaps()
  local flight = caps[#caps]
  dcs_mocks.removeGroup(flight.name)
  if destroyed then
    veafCampaignOps.deaths[flight.name] = true
  end
  timer.setTime(timer.getTime() + veafCampaignOps.FLIGHT_GRACE + 1)
  return flight
end

--- The players' side's automatic CAP listed; its air stock of 1000 points with no production, so that the hour's budget
--- is a quarter of 1000 (FEAT-CAMPAIGN-AIR-ECONOMY: it pays from the air stock).
local function friendly(dynamic)
  dynamic = dynamic or {}
  dynamic.cap = dynamic.cap or { "red", "blue" }
  dynamic.air = { start = 1000, stock_max = 5000, per_base_per_hour = 0 }
  start(dynamic)
end

function TestCampaignFriendlyCap:test_no_friendly_cap_unless_the_players_side_is_listed()
  start()
  redFighterUp()
  veafCampaignOps.maintainCaps("blue")
  luaunit.assertEquals(#self.flights, 0)
end

function TestCampaignFriendlyCap:test_one_cap_goes_up_while_an_enemy_fighter_flies_and_one_at_a_time()
  friendly()
  veafCampaignOps.maintainCaps("blue")
  luaunit.assertEquals(#self.flights, 0) -- nothing to answer
  redFighterUp()
  veafCampaignOps.maintainCaps("blue")
  luaunit.assertEquals(#self.flights, 1)
  luaunit.assertEquals(self.flights[1].role, "zone_defense")
  luaunit.assertEquals(self.flights[1].params.zone.x, 50000) -- Poti, blue's front zone
  luaunit.assertEquals(blueCaps()[1].origin, "Kobuleti")
  redFighterUp("red cap Zugdidi", 150000)
  veafCampaignOps.maintainCaps("blue")
  luaunit.assertEquals(#self.flights, 1) -- one at a time, whatever the enemy flies
end

function TestCampaignFriendlyCap:test_an_enemy_player_fighter_calls_for_it_too()
  -- the players' side is red here: blue's fighters are players
  friendly({ cap = { "red" } })
  veafCampaign.data.player_side = "red"
  local fighter = unitAt({ x = 60000 }, { inAir = true, player = "P1", side = BLUE })
  fighter.hasAttribute = function()
    return false
  end
  coalition.getPlayers = function(side)
    return side == BLUE and { fighter } or {}
  end
  veafCampaignOps.maintainCaps("red")
  luaunit.assertEquals(#self.flights, 1)
  luaunit.assertTrue(veafCampaignOps.flights[1].auto)
end

function TestCampaignFriendlyCap:test_it_is_paid_from_the_side_s_stock_not_the_players_credits()
  friendly()
  local credits = veafCampaignEconomy.credits
  redFighterUp()
  veafCampaignOps.maintainCaps("blue")
  luaunit.assertEquals(veafCampaignLogistics.stock("blue", "air"), 940) -- two at 30
  luaunit.assertEquals(veafCampaignEconomy.credits, credits)
end

function TestCampaignFriendlyCap:test_the_reserve_holds_it_back()
  friendly({ resources = { auto_share = 100 } })
  veafCampaignLogistics.airStocks.blue = 159
  redFighterUp()
  veafCampaignOps.maintainCaps("blue")
  luaunit.assertEquals(#self.flights, 0)
  luaunit.assertEquals(veafCampaignLogistics.stock("blue", "air"), 159)
end

function TestCampaignFriendlyCap:test_the_players_are_told_where_it_holds_and_from_where()
  friendly()
  redFighterUp()
  veafCampaignOps.maintainCaps("blue")
  local told = dcs_mocks.messagesContaining("Friendly CAP")
  luaunit.assertEquals(#told, 1)
  luaunit.assertStrContains(told[1].text, "Poti")
  luaunit.assertStrContains(told[1].text, "Kobuleti")
  luaunit.assertEquals(told[1].target, BLUE)
end

function TestCampaignFriendlyCap:test_it_is_replaced_when_lost_and_given_up_after_two_losses_with_no_kill()
  friendly()
  redFighterUp()
  veafCampaignOps.maintainCaps("blue")
  endLastBlueCap(true)
  veafCampaignOps.maintainCaps("blue")
  luaunit.assertEquals(#self.flights, 2) -- replaced
  endLastBlueCap(true)
  veafCampaignOps.maintainCaps("blue")
  luaunit.assertEquals(#self.flights, 2) -- Poti given up: blue's only front zone
  luaunit.assertTrue(veafCampaign.givenUp("cap", "blue", "Poti"))
  timer.setTime(timer.getTime() + veafCampaign.setting("route_failure_seconds") + 1)
  veafCampaignOps.maintainCaps("blue")
  luaunit.assertEquals(#self.flights, 3)
end

function TestCampaignFriendlyCap:test_a_cap_that_shot_something_down_is_no_failure()
  friendly()
  redFighterUp()
  veafCampaignOps.maintainCaps("blue")
  local flight = blueCaps()[1]
  veafCampaignOps.onFlightEvent({
    type = { id = world.event.S_EVENT_KILL },
    initiator = { unitName = flight.name .. " #1" },
    target = { unitName = "red cap Senaki #1" },
  })
  endLastBlueCap(true)
  veafCampaignOps.maintainCaps("blue")
  luaunit.assertNil(veafCampaign.failures["cap blue Poti"])
  luaunit.assertEquals(#self.flights, 2)
end

function TestCampaignFriendlyCap:test_a_cap_gone_home_is_no_failure()
  friendly()
  redFighterUp()
  veafCampaignOps.maintainCaps("blue")
  endLastBlueCap(false)
  veafCampaignOps.maintainCaps("blue")
  luaunit.assertNil(veafCampaign.failures["cap blue Poti"])
end

function TestCampaignFriendlyCap:test_its_sorties_spend_at_most_their_share_of_the_stock_in_an_hour()
  friendly() -- 25 % of 1000: four CAP at 60, not five
  redFighterUp()
  for _ = 1, 5 do
    veafCampaignOps.maintainCaps("blue")
    endLastBlueCap(false)
  end
  luaunit.assertEquals(#self.flights, 4)
  luaunit.assertEquals(veafCampaignLogistics.stock("blue", "air"), 760)
  timer.setTime(timer.getTime() + 3600)
  veafCampaignOps.maintainCaps("blue")
  luaunit.assertEquals(#self.flights, 5)
end

function TestCampaignFriendlyCap:test_a_refusal_for_the_budget_is_logged_once()
  friendly({ resources = { auto_share = 1 } })
  redFighterUp()
  veafCampaignOps.maintainCaps("blue")
  veafCampaignOps.maintainCaps("blue")
  local lines = 0
  for _, entry in ipairs(dcs_mocks.logs) do
    if string.find(entry.text, "blue sends no CAP: its automatic sorties spent", 1, true) then
      lines = lines + 1
    end
  end
  luaunit.assertEquals(lines, 1)
end

function TestCampaignFriendlyCap:test_a_grounded_friendly_cap_goes_back_to_the_stock()
  friendly()
  redFighterUp()
  veafCampaignOps.maintainCaps("blue")
  local flight = blueCaps()[1]
  flight.onGround = true
  dcs_mocks.addGroup(flight.name, {
    getUnits = function()
      return { unitAt({ x = 0 }, { inAir = false }) }
    end,
  })
  veafCampaignOps.followFlights(flight.spawnedAt + veafCampaign.setting("takeoff_timeout"))
  luaunit.assertEquals(veafCampaignLogistics.stock("blue", "air"), 1000)
end

function TestCampaignFriendlyCap:test_it_goes_for_an_enemy_ai_fighter_near_its_zone()
  friendly()
  local fighter = redFighterUp("red cap Senaki", 70000)
  veafCampaignOps.maintainCaps("blue")
  local flight = blueCaps()[1]
  local tasks = {}
  local aircraft = unitAt({ x = 50000 }, { inAir = true })
  aircraft.getController = function()
    return {
      setTask = function(_, task)
        table.insert(tasks, task)
      end,
    }
  end
  dcs_mocks.addGroup(flight.name, {
    getUnits = function()
      return { aircraft }
    end,
  })
  veafCampaignOps.commitCaps("blue", 100)
  luaunit.assertEquals(#tasks, 1)
  luaunit.assertEquals(tasks[1].params.unitId, fighter:getID())
end

function TestCampaignFriendlyCap:test_a_bought_cap_holds_its_station()
  -- a BARCAP or a helicopter's escort the players bought keeps its job: only the automatic CAP goes for the enemy's AI
  friendly()
  redFighterUp("red cap Senaki", 70000)
  local tasks = {}
  local aircraft = unitAt({ x = 50000 }, { inAir = true })
  aircraft.getController = function()
    return {
      setTask = function(_, task)
        table.insert(tasks, task)
      end,
    }
  end
  dcs_mocks.addGroup("blue cap bought", {
    getUnits = function()
      return { aircraft }
    end,
  })
  table.insert(veafCampaignOps.flights, {
    name = "blue cap bought",
    side = "blue",
    role = "cap",
    zone = { x = 50000, z = 0, radius = 15000 },
    spawnedAt = timer.getTime(),
  })
  veafCampaignOps.commitCaps("blue", 100)
  luaunit.assertEquals(#tasks, 0)
end

function TestCampaignFriendlyCap:test_the_red_cap_does_not_answer_to_this_setting()
  -- the players' enemy keeps its CAP whatever `cap` lists: it is sized on the players
  start({ cap = { "blue" } })
  veafCampaignOps.maintainCaps("red")
  luaunit.assertEquals(#self.flights, 1)
end

--- The PRD's worst case: every friendly CAP shot down at once, for six hours; the stock never goes under its reserve.
function TestCampaignFriendlyCap:test_six_hours_of_caps_all_lost_at_once_never_empty_the_stock()
  for _, settings in ipairs({ {}, { resources = { auto_share = 100, start = 400 } } }) do
    friendly(settings)
    redFighterUp()
    local sent, start0 = 0, timer.getTime()
    while timer.getTime() < start0 + 6 * 3600 do
      local before = #self.flights
      veafCampaignOps.maintainCaps("blue")
      if #self.flights > before then
        sent = sent + 1
        endLastBlueCap(true)
      else
        timer.setTime(timer.getTime() + 60)
      end
      luaunit.assertTrue(veafCampaignLogistics.stock("blue", "air") >= veafCampaign.setting("resources", "reserve"))
    end
    -- two losses then an hour off: at most two an hour
    luaunit.assertTrue(sent <= 12, "sent " .. sent)
    luaunit.assertTrue(sent > 0)
    self.flights = {}
  end
end

-- ---------------------------------------------------------------------------
-- FEAT-CAMPAIGN-AIR-ECONOMY: an air stock made by the airbases, a ground stock made by the rest, and a side short of
-- air that concentrates on one base
-- ---------------------------------------------------------------------------
TestCampaignAirEconomy = { setUp = setUpSuite, tearDown = tearDownSuite }

--- Zugdidi as a second red airbase: Senaki on the front, Zugdidi behind it.
local function twoRedAirbases(data)
  data.zones[4].airbase = "Zugdidi"
end

function TestCampaignAirEconomy:test_each_side_starts_with_a_ground_and_an_air_stock()
  start()
  luaunit.assertEquals(veafCampaignLogistics.stock("red"), 1000)
  luaunit.assertEquals(veafCampaignLogistics.stock("red", "ground"), 1000)
  -- the reserve and two CAP of two MiG-29 at 30
  luaunit.assertEquals(veafCampaignLogistics.stock("red", "air"), 220)
  luaunit.assertEquals(veafCampaignLogistics.stock("blue", "air"), 220)
end

function TestCampaignAirEconomy:test_the_start_left_out_also_pays_a_sead_dearer_than_two_cap()
  -- ticket 07: on Oronte the SEAD costs 200 against 120 for two CAP; the start left red unable to answer a SAM
  local sead = { type = "MiG-29A", count = 6, payload = { pylons = {} } }
  start({ air = { red = { cap = AIRCRAFT, sead = sead, bomber = BOMBER } } })
  luaunit.assertEquals(veafCampaignLogistics.stock("red", "air"), 100 + 180)
  luaunit.assertEquals(veafCampaignLogistics.stock("blue", "air"), 220)
end

function TestCampaignAirEconomy:test_air_start_is_a_setting_per_side()
  start({ air = { start = { red = 500 } } })
  luaunit.assertEquals(veafCampaignLogistics.stock("red", "air"), 500)
  luaunit.assertEquals(veafCampaignLogistics.stock("blue", "air"), 220)
end

function TestCampaignAirEconomy:test_one_pool_never_pays_for_the_other_and_each_keeps_the_reserve()
  start()
  veafCampaignLogistics.stocks.red = 1000
  veafCampaignLogistics.airStocks.red = 160
  luaunit.assertTrue(veafCampaignLogistics.canPay("red", 60, nil, "air"))
  luaunit.assertFalse(veafCampaignLogistics.canPay("red", 61, nil, "air"))
  luaunit.assertFalse(veafCampaignLogistics.pay("red", 161, "essential", "x", "flight", "air"))
  luaunit.assertTrue(veafCampaignLogistics.pay("red", 160, "essential", "x", "flight", "air"))
  luaunit.assertEquals(veafCampaignLogistics.stock("red", "air"), 0)
  luaunit.assertEquals(veafCampaignLogistics.stock("red"), 1000)
  luaunit.assertFalse(veafCampaign.canPay("red", 60, nil, "air"))
  luaunit.assertTrue(veafCampaign.canPay("red", 60))
end

function TestCampaignAirEconomy:test_the_cap_pays_from_the_air_stock()
  start()
  veafCampaignLogistics.stocks.red = 1000
  veafCampaignLogistics.airStocks.red = 159
  veafCampaignOps.maintainCaps("red")
  luaunit.assertEquals(#self.flights, 0, "1000 ground points do not fly")
  veafCampaignLogistics.airStocks.red = 200
  veafCampaignOps.maintainCaps("red")
  luaunit.assertEquals(#self.flights, 1)
  luaunit.assertEquals(veafCampaignLogistics.stock("red", "air"), 140)
  luaunit.assertEquals(veafCampaignLogistics.stock("red"), 1000)
end

function TestCampaignAirEconomy:test_a_flight_stuck_on_the_ground_gives_its_price_back_to_the_air_stock()
  start({ takeoff_timeout = 600 })
  airfieldsWithRunway(2400)
  local this = self
  veafAircraftSpawn.spawnAirplaneGroup = function(groupData, role, params)
    table.insert(this.flights, { group = groupData, role = role, params = params })
    dcs_mocks.addGroup(groupData.name, {
      getUnits = function()
        return { unitAt({ x = 0 }, { inAir = false }) }
      end,
    })
    return groupData.name
  end
  veafCampaignLogistics.airStocks.red = 200
  veafCampaignOps.maintainCaps("red")
  local flight = veafCampaignOps.flights[1]
  veafCampaignOps.followFlights(flight.spawnedAt + 600)
  luaunit.assertEquals(veafCampaignLogistics.stock("red", "air"), 200)
  luaunit.assertEquals(veafCampaignLogistics.stock("red"), 1000)
end

function TestCampaignAirEconomy:test_a_supply_delivery_pays_from_the_ground_stock()
  start()
  local senaki = veafCampaign.zones["Senaki"]
  senaki.entry.garrison = garrison("Senaki", { 1 })
  local air = veafCampaignLogistics.stock("red", "air")
  veafCampaignLogistics.dispatchDeliveries(0)
  luaunit.assertEquals(veafCampaignLogistics.stock("red"), 1000 - 6)
  luaunit.assertEquals(veafCampaignLogistics.stock("red", "air"), air)
end

function TestCampaignAirEconomy:test_a_person_s_spawn_pays_the_pool_of_what_it_spawned()
  start()
  veafCampaignLogistics.stocks.red, veafCampaignLogistics.airStocks.red = 100, 100
  spawned(self, "armor 9", { "T-72B" })
  veafCampaignLogistics.spawnPaid("armoredPlatoon", { side = RED }, "armor 9", BLUE)
  luaunit.assertEquals(veafCampaignLogistics.stock("red"), 94)
  luaunit.assertEquals(veafCampaignLogistics.stock("red", "air"), 100)
  spawned(self, "cap 9", { "MiG-29A", "MiG-29A" })
  veafCampaignLogistics.spawnPaid("cap", { side = RED }, "cap 9", BLUE)
  luaunit.assertEquals(veafCampaignLogistics.stock("red"), 94)
  luaunit.assertEquals(veafCampaignLogistics.stock("red", "air"), 40)
end

function TestCampaignAirEconomy:test_the_friendly_cap_budget_counts_an_hour_of_air_production()
  -- a quarter of 220 alone (55) does not pay a CAP of 60; with Kobuleti's hour, a quarter of 340 (85) pays one
  start({ cap = { "red", "blue" } })
  luaunit.assertAlmostEquals(veafCampaignOps.autoBudgetLeft("blue", 0, "air"), 85, 0.001)
end

function TestCampaignAirEconomy:test_the_airbases_make_the_air_stock_the_factories_the_ground_one()
  start()
  luaunit.assertEquals(veafCampaignLogistics.productionPerHour("red", "air"), 120) -- Senaki
  luaunit.assertEquals(veafCampaignLogistics.productionPerHour("blue", "air"), 120) -- Kobuleti
  luaunit.assertEquals(veafCampaignLogistics.productionPerHour("red"), 240) -- the background and Tkvarcheli
  luaunit.assertEquals(veafCampaignLogistics.productionPerHour("red", "ground"), 240)
  local ground, air = veafCampaignLogistics.stock("red"), veafCampaignLogistics.stock("red", "air")
  veafCampaignLogistics.produce(900)
  luaunit.assertAlmostEquals(veafCampaignLogistics.stock("red") - ground, 60, 0.001)
  luaunit.assertAlmostEquals(veafCampaignLogistics.stock("red", "air") - air, 30, 0.001)
end

function TestCampaignAirEconomy:test_a_captured_airbase_makes_for_its_new_owner()
  start()
  local senaki = veafCampaign.zones["Senaki"]
  senaki.entry.owner = "blue"
  luaunit.assertEquals(veafCampaignLogistics.productionPerHour("red", "air"), 0)
  luaunit.assertEquals(veafCampaignLogistics.productionPerHour("blue", "air"), 240)
end

function TestCampaignAirEconomy:test_an_airbase_with_buildings_makes_by_the_share_standing()
  start({ air = { per_base_per_hour = { red = 100 } } }, function(data)
    data.zones[3].structures = { { type = "Tech hangar A", alive = true }, { type = "Tech hangar A", alive = false } }
  end)
  luaunit.assertEquals(veafCampaignLogistics.productionPerHour("red", "air"), 50)
  luaunit.assertEquals(veafCampaignLogistics.productionPerHour("blue", "air"), 120, "the default for the side left out")
end

function TestCampaignAirEconomy:test_the_air_stock_stops_at_its_ceiling_and_the_rest_is_lost()
  start({ air = { stock_max = 300 } })
  veafCampaignLogistics.airStocks.red = 290
  veafCampaignLogistics.produce(3600)
  luaunit.assertEquals(veafCampaignLogistics.stock("red", "air"), 300)
  luaunit.assertAlmostEquals(veafCampaignLogistics.counters.airLost.red, 110, 0.001)
end

function TestCampaignAirEconomy:test_the_ceiling_left_out_holds_three_cap_or_a_raid_above_the_reserve()
  start()
  -- three CAP of two MiG-29 (180) against a raid: the Tu-22M3 (100), its BARCAP (60) and its SEAD (60)
  luaunit.assertEquals(veafCampaignLogistics.airCeiling("red"), 100 + 220)
  start({ bombers = { enabled = false } })
  luaunit.assertEquals(veafCampaignLogistics.airCeiling("red"), 100 + 180)
end

function TestCampaignAirEconomy:test_the_ceiling_left_out_holds_every_cap_the_side_keeps_up()
  -- five players up, one CAP each: a ceiling of three CAP would keep red concentrated for good
  start({ bombers = { enabled = false }, air = { concentrate_horizon_minutes = 0 } })
  local wantedCaps = veafCampaignOps.wantedCaps
  veafCampaignOps.wantedCaps = function()
    return 5
  end
  local ceiling = veafCampaignLogistics.airCeiling("red")
  veafCampaignLogistics.airStocks.red = 100
  local concentrated = veafCampaignOps.reviewConcentration("red")
  veafCampaignLogistics.airStocks.red = 0
  veafCampaignLogistics.produce(10 * 3600)
  local left = veafCampaignOps.reviewConcentration("red")
  veafCampaignOps.wantedCaps = wantedCaps
  luaunit.assertEquals(ceiling, 100 + 5 * 60)
  luaunit.assertEquals(concentrated, "Senaki")
  luaunit.assertNil(left, "the stock reaches its ceiling, which pays the five CAP above the reserve")
end

function TestCampaignAirEconomy:test_an_old_save_with_one_stock_is_split()
  memoryFileSystem(self)
  start()
  veafCampaignLogistics.load({ stocks = { red = 500, blue = 1000 } })
  luaunit.assertEquals(veafCampaignLogistics.stock("red", "air"), 200)
  luaunit.assertEquals(veafCampaignLogistics.stock("red"), 300)
  luaunit.assertEquals(veafCampaignLogistics.stock("blue", "air"), 400)
  luaunit.assertEquals(veafCampaignLogistics.stock("blue"), 600)
end

function TestCampaignAirEconomy:test_both_stocks_survive_a_restart()
  memoryFileSystem(self)
  start()
  veafCampaignLogistics.stocks.red, veafCampaignLogistics.airStocks.red = 321, 123
  veafCampaign.writeState()
  start()
  luaunit.assertEquals(veafCampaignLogistics.stock("red"), 321)
  luaunit.assertEquals(veafCampaignLogistics.stock("red", "air"), 123)
end

function TestCampaignAirEconomy:test_the_sitac_carries_both_stocks()
  start()
  veafCampaignLogistics.stocks.red, veafCampaignLogistics.airStocks.red = 321, 123.6
  local sides = veafCampaign.sitacTable(true).sides
  luaunit.assertEquals(sides.red.resources, 321)
  luaunit.assertEquals(sides.red.air, 123)
  luaunit.assertNil(sides.red.priority_base)
end

function TestCampaignAirEconomy:test_the_status_line_says_both_stocks()
  start()
  local text = veafCampaignLogistics.statusText()
  luaunit.assertStrContains(text, "red: 3 zones, ground 1000 (+240/h), air 220 (+120/h)")
end

-- the concentration

function TestCampaignAirEconomy:test_a_side_short_of_air_concentrates_on_a_base_and_leaves_with_a_margin()
  -- one CAP wanted (60), no horizon: concentrates under 60 above the reserve, leaves at 60 above it
  start({ air = { concentrate_horizon_minutes = 0 } })
  veafCampaignLogistics.airStocks.red = 160
  luaunit.assertNil(veafCampaignOps.reviewConcentration("red"))
  veafCampaignLogistics.airStocks.red = 159
  luaunit.assertEquals(veafCampaignOps.reviewConcentration("red"), "Senaki")
  luaunit.assertEquals(veafCampaignOps.priorityBase("red"), "Senaki")
  veafCampaignLogistics.airStocks.red = 159
  luaunit.assertEquals(veafCampaignOps.reviewConcentration("red"), "Senaki", "not yet the CAP and its reserve")
  veafCampaignLogistics.airStocks.red = 160
  luaunit.assertNil(veafCampaignOps.reviewConcentration("red"))
  luaunit.assertNil(veafCampaignOps.priorityBase("red"))
end

function TestCampaignAirEconomy:test_the_horizon_counts_the_air_production_to_come()
  start()
  -- 30 above the reserve, and 15 min of Senaki's 120/h, pay the one CAP wanted
  veafCampaignLogistics.airStocks.red = 130
  luaunit.assertNil(veafCampaignOps.reviewConcentration("red"))
  veafCampaignLogistics.airStocks.red = 129
  luaunit.assertEquals(veafCampaignOps.reviewConcentration("red"), "Senaki")
  veafCampaignOps.concentration.red = nil
  veafCampaignLogistics.airStocks.red = 130
  veafCampaign.zones["Senaki"].entry.owner = "blue"
  luaunit.assertNil(veafCampaignOps.reviewConcentration("red"), "no airbase left: nothing to concentrate on")
end

function TestCampaignAirEconomy:test_the_priority_base_makes_the_most_then_stands_nearest_the_front()
  start({ air = { concentrate_horizon_minutes = 0 } }, twoRedAirbases)
  veafCampaignLogistics.airStocks.red = 0
  luaunit.assertEquals(veafCampaignOps.reviewConcentration("red"), "Senaki", "a tie: Senaki is on the front")
  veafCampaignOps.concentration.red = nil
  veafCampaign.zones["Senaki"].entry.structures = { { type = "Tech hangar A", alive = false }, { type = "Tech hangar A", alive = true } }
  luaunit.assertEquals(veafCampaignOps.reviewConcentration("red"), "Zugdidi", "Zugdidi makes more")
end

function TestCampaignAirEconomy:test_the_priority_base_stays_until_it_is_lost()
  start({ air = { concentrate_horizon_minutes = 0 } }, twoRedAirbases)
  veafCampaignLogistics.airStocks.red = 0
  luaunit.assertEquals(veafCampaignOps.reviewConcentration("red"), "Senaki")
  veafCampaign.zones["Senaki"].entry.structures = { { type = "Tech hangar A", alive = false }, { type = "Tech hangar A", alive = true } }
  luaunit.assertEquals(veafCampaignOps.reviewConcentration("red"), "Senaki", "kept while it is held")
  veafCampaign.zones["Senaki"].entry.owner = "blue"
  luaunit.assertEquals(veafCampaignOps.reviewConcentration("red"), "Zugdidi")
end

function TestCampaignAirEconomy:test_a_concentrating_side_flies_its_cap_over_its_base_only_and_no_strike()
  start({ air = { concentrate_horizon_minutes = 0 } }, twoRedAirbases)
  veafCampaignLogistics.airStocks.red = 0
  veafCampaignOps.reviewConcentration("red")
  local zones = veafCampaignOps.capZones("red")
  luaunit.assertEquals(#zones, 1)
  luaunit.assertEquals(zones[1].name, "Senaki")
  veafCampaignLogistics.airStocks.red = 1000
  veafCampaignOps.launchStrike("red", 0)
  veafCampaignOps.launchStrike("red", 10000)
  luaunit.assertEquals(#self.flights, 0)
  luaunit.assertNil(veafCampaignOps.sendRaid("red", veafCampaign.zones["Poti"]))
end

function TestCampaignAirEconomy:test_a_concentrating_side_supplies_its_priority_base_first()
  start({ air = { concentrate_horizon_minutes = 0 }, network = { max_deliveries = 1 } }, twoRedAirbases)
  veafCampaign.zones["Senaki"].entry.garrison = garrison("Senaki", { 1 })
  veafCampaign.zones["Zugdidi"].entry.garrison = garrison("Zugdidi", { 1 })
  veafCampaignOps.concentration.red = "Zugdidi"
  veafCampaignLogistics.dispatchDeliveries(0)
  luaunit.assertEquals(#veafCampaignLogistics.deliveries, 1)
  luaunit.assertEquals(veafCampaignLogistics.deliveries[1].zone, "Zugdidi")
end

function TestCampaignAirEconomy:test_a_concentrating_side_draws_its_point_defence_at_its_base_only()
  start({ air = { concentrate_horizon_minutes = 0 } }, twoRedAirbases)
  luaunit.assertEquals(veafCampaign.pointDefenseFor("red", "Zugdidi"), 1)
  veafCampaignOps.concentration.red = "Senaki"
  luaunit.assertEquals(veafCampaign.pointDefenseFor("red", "Zugdidi"), 0)
  luaunit.assertEquals(veafCampaign.pointDefenseFor("red", "Senaki"), 1)
end

function TestCampaignAirEconomy:test_the_sitac_names_the_priority_base()
  start({ air = { concentrate_horizon_minutes = 0 } })
  veafCampaignLogistics.airStocks.red = 0
  veafCampaignOps.reviewConcentration("red")
  luaunit.assertEquals(veafCampaign.sitacTable(true).sides.red.priority_base, "Senaki")
end

os.exit(luaunit.LuaUnit.run())
