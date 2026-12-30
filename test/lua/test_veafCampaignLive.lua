--- Tests for the persistent campaign's live play (FEAT-DYNAMIC-CAMPAIGN tickets 04 to 08): veafCampaignOps
--- (supply helicopters, enemy air, Hunter) and veafCampaignEconomy (credits, shop, tasks, intelligence).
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
-- the aircraft roles the sorties use are veafAircraftSpawn's; the module registers its own into the table
veafAircraftSpawn = { roles = {} }
dofile(src .. "/veafLive.lua")
dofile(src .. "/veafCampaign.lua")
dofile(src .. "/veafCampaignOps.lua")
dofile(src .. "/veafCampaignEconomy.lua")

local BLUE, RED = coalition.side.BLUE, coalition.side.RED

-- ---------------------------------------------------------------------------
-- Helpers
-- ---------------------------------------------------------------------------

local function garrison(name, dead, types)
  types = types or { "T-72B", "BMP-2", "Ural-375" }
  local units = {}
  for index, typeName in ipairs(types) do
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

local AIRCRAFT = { type = "MiG-29A", count = 2, payload = { fuel = 3376, pylons = { [1] = { CLSID = "x" } } } }

--- Kobuleti (blue airfield) — Poti (neutral) — Senaki (red airfield) — Zugdidi (red).
local function data(dynamic)
  return {
    format_version = 1,
    campaign = "Live",
    mission = 1,
    persistent = true,
    player_side = "blue",
    dynamic = dynamic or {
      air = {
        red = { cap = AIRCRAFT, cas = AIRCRAFT, sead = AIRCRAFT },
        blue = { cap = AIRCRAFT },
      },
    },
    zones = {
      zone("Kobuleti", "blue", 0, { airbase = "Kobuleti" }),
      zone("Poti", "neutral", 50000),
      zone("Senaki", "red", 100000, { airbase = "Senaki-Kolkhi" }),
      zone("Zugdidi", "red", 150000),
    },
    connections = { { "Kobuleti", "Poti" }, { "Poti", "Senaki" }, { "Senaki", "Zugdidi" } },
    sides = {},
  }
end

--- A unit as Group:getUnits and coalition.getPlayers hand it over.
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
    getPlayerName = function()
      return options.player
    end,
    getCoalition = function()
      return options.side or BLUE
    end,
    getDesc = function()
      return { category = options.category or Unit.Category.GROUND_UNIT }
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
    spawnHelicopterGroup = veafAircraftSpawn.spawnHelicopterGroup,
    spawnAirplaneGroup = veafAircraftSpawn.spawnAirplaneGroup,
    language = veaf.config.language,
    airbase = Airbase.getByName,
    opposition = veafOpposition,
    spawn = veafSpawn,
    troopManager = CTLDTroopManager,
    surface = land.getSurfaceType,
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
  veafOpposition = nil
  self.helicopters, self.flights = {}, {}
  local this = self
  veafAircraftSpawn.spawnHelicopterGroup = function(groupData, job)
    table.insert(this.helicopters, { group = groupData, job = job })
    return groupData.name
  end
  veafAircraftSpawn.spawnAirplaneGroup = function(groupData, role, params)
    table.insert(this.flights, { group = groupData, role = role, params = params })
    dcs_mocks.addGroup(groupData.name, {
      getUnits = function()
        return { unitAt({ x = 0 }, { inAir = true }) }
      end,
    })
    return groupData.name
  end
  veafCampaign.listeners = {}
  veafCampaign.saveParts = {}
end

local function tearDownSuite(self)
  for key, value in pairs({
    fileSystem = veafCampaign,
    callbacks = veafEventHandler,
    spawnHelicopterGroup = veafAircraftSpawn,
    spawnAirplaneGroup = veafAircraftSpawn,
  }) do
    value[key] = self.saved[key]
  end
  coalition.getPlayers = self.saved.getPlayers
  veaf.config.language = self.saved.language
  Airbase.getByName = self.saved.airbase
  veafOpposition = self.saved.opposition
  veafSpawn = self.saved.spawn
  CTLDTroopManager = self.saved.troopManager
  land.getSurfaceType = self.saved.surface
  veafCampaign.data = nil
  veafCampaign.listeners = {}
  veafCampaign.saveParts = {}
end

local function start(dynamic)
  veafCampaign.data = data(dynamic)
  veafCampaign.initialize()
end

-- ---------------------------------------------------------------------------
-- Supply helicopters
-- ---------------------------------------------------------------------------
TestCampaignHelicopters = { setUp = setUpSuite, tearDown = tearDownSuite }

function TestCampaignHelicopters:test_a_neutral_zone_bordered_comes_first()
  start()
  local target, kind = veafCampaignOps.supplyTarget("red")
  luaunit.assertEquals({ target.name, kind }, { "Poti", "capture" })
end

-- FEAT-CAMPAIGN-SUPPLY-STAGING 04: the capture helicopter does not land on a neutral zone where an enemy stands
function TestCampaignHelicopters:test_no_capture_helicopter_for_a_neutral_zone_where_an_enemy_stands()
  start()
  dcs_mocks.searchObjectsObjects = {
    {
      isExist = function()
        return true
      end,
      getLife = function()
        return 10
      end,
      isActive = function()
        return true
      end,
      getCoalition = function()
        return BLUE
      end,
      getName = function()
        return "a blue tank"
      end,
      getDesc = function()
        return { category = Unit.Category.GROUND_UNIT }
      end,
    },
  }
  luaunit.assertNil(veafCampaignOps.supplyTarget("red"))
  dcs_mocks.searchObjectsObjects = {}
  luaunit.assertEquals(veafCampaignOps.supplyTarget("red").name, "Poti")
end

function TestCampaignHelicopters:test_then_the_most_damaged_zone()
  start()
  veafCampaign.zones["Poti"].entry.owner = "blue"
  veafCampaign.zones["Zugdidi"].entry.garrison = garrison("Zugdidi", { 1, 2 })
  veafCampaign.zones["Senaki"].entry.garrison = garrison("Senaki", { 1 })
  local target, kind = veafCampaignOps.supplyTarget("red")
  luaunit.assertEquals({ target.name, kind }, { "Zugdidi", "resupply" })
end

-- FEAT-CAMPAIGN-SUPPLY-STAGING 03: no 15-point helicopter for a building that cannot be rebuilt yet
function TestCampaignHelicopters:test_a_zone_whose_only_damage_is_buildings_in_their_delay_gets_no_helicopter()
  start()
  veafCampaign.zones["Poti"].entry.owner = "blue"
  local zugdidi = veafCampaign.zones["Zugdidi"]
  zugdidi.entry.kind = "factory"
  zugdidi:drawStructures()
  zugdidi:onStructureLost(1)
  luaunit.assertNil(veafCampaignOps.supplyTarget("red"))
  luaunit.assertFalse(zugdidi:isRepairable())
  -- the zone is chosen by the strength of its garrison, as before: a lost unit makes it a target again
  zugdidi.entry.garrison = garrison("Zugdidi", { 1 })
  luaunit.assertEquals(veafCampaignOps.supplyTarget("red").name, "Zugdidi")
end

-- FEAT-CAMPAIGN-SUPPLY-STAGING 06: a factory whose garrison is whole gets a helicopter for a building past its delay
local function brokenFactory(name, down)
  local zone = veafCampaign.zones[name]
  zone.entry.kind = "factory"
  zone:drawStructures()
  zone:onStructureLost(1)
  zone.lastLossAt = nil -- the quiet period is another rule
  zone:followFactory(down)
  return zone
end

function TestCampaignHelicopters:test_a_whole_garrison_with_a_building_past_its_delay_is_a_target()
  start()
  veafCampaign.zones["Poti"].entry.owner = "blue"
  local zugdidi = brokenFactory("Zugdidi", 1800)
  luaunit.assertFalse(zugdidi:garrisonDamaged())
  local target, kind = veafCampaignOps.supplyTarget("red")
  luaunit.assertEquals({ target.name, kind }, { "Zugdidi", "resupply" })
end

function TestCampaignHelicopters:test_a_building_one_second_short_of_its_delay_is_no_target()
  start()
  veafCampaign.zones["Poti"].entry.owner = "blue"
  brokenFactory("Zugdidi", 1799)
  luaunit.assertNil(veafCampaignOps.supplyTarget("red"))
end

function TestCampaignHelicopters:test_the_order_is_capture_then_the_damaged_garrison_then_the_factory()
  start()
  local zugdidi = brokenFactory("Zugdidi", 1800)
  luaunit.assertEquals(veafCampaignOps.supplyTarget("red").name, "Poti", "the neutral capture first")
  veafCampaign.zones["Poti"].entry.owner = "blue"
  luaunit.assertEquals(veafCampaignOps.supplyTarget("red").name, "Zugdidi", "the factory when nothing else is damaged")
  veafCampaign.zones["Senaki"].entry.garrison = garrison("Senaki", { 1 })
  local target, kind = veafCampaignOps.supplyTarget("red")
  luaunit.assertEquals({ target.name, kind }, { "Senaki", "resupply" }, "a damaged garrison before a rebuild")
  luaunit.assertTrue(zugdidi:isRepairable())
end

function TestCampaignHelicopters:test_it_flies_the_transport_job_from_the_nearest_own_zone()
  start()
  local record = veafCampaignOps.sendHelicopter("red", veafCampaign.zones["Poti"], "capture")
  luaunit.assertEquals(record.from, "Senaki")
  local call = self.helicopters[1]
  luaunit.assertEquals(call.job, { task = "transport", destination = "CAMPAIGN SUPPLY Poti" })
  luaunit.assertEquals(call.group.units[1].type, "Mi-8MT")
  luaunit.assertNotNil(veafNamedPoints.getPoint("CAMPAIGN SUPPLY Poti"))
  -- the other side hears of it at once, to intercept it (2026-11-16)
  local told = dcs_mocks.messagesContaining(veaf.t("campaign.speaker.intel"))
  luaunit.assertEquals(#told, 1)
  luaunit.assertEquals(told[1].target, coalition.side.BLUE)
end

-- FEAT-CAMPAIGN-SITAC-UNITS 05: the record keeps what the supply block needs, and the flight itself is unchanged
function TestCampaignHelicopters:test_the_record_keeps_its_cost_takeoff_point_landing_spot_and_speed()
  start()
  local record = veafCampaignOps.sendHelicopter("red", veafCampaign.zones["Poti"], "capture")
  luaunit.assertEquals(record.cost, veafCampaign.unitPrice("Mi-8MT"))
  luaunit.assertEquals(record.speed, veafAircraftSpawn.HELICOPTER_SPEED or 40)
  local group = self.helicopters[1].group.units[1]
  luaunit.assertEquals({ record.start.x, record.start.z }, { group.x, group.y }, "where it was put in the world")
  luaunit.assertEquals(record.landing.x, veafNamedPoints.getPoint("CAMPAIGN SUPPLY Poti").x)
end

-- FIX-CAMPAIGN-SECOND-SERVER-FLIGHT 04: four Mi-8 sent to Afrin's centre, a town, turned back at once
function TestCampaignHelicopters:test_a_town_zone_is_landed_in_on_a_clear_spot_an_airfield_on_its_field()
  start()
  local asked = {}
  local findSpawnPoint = veaf.findSpawnPoint
  veaf.findSpawnPoint = function(point, radius, clearance)
    table.insert(asked, { radius = radius, clearance = clearance })
    return { x = point.x + 300, y = 0, z = point.z }
  end
  local poti = veafCampaign.zones["Poti"]
  local spot = veafCampaignOps.landingSpot(poti)
  local senaki = veafCampaignOps.landingSpot(veafCampaign.zones["Senaki"])
  veaf.findSpawnPoint = findSpawnPoint
  luaunit.assertEquals(spot.x, poti:getCenter().x + 300)
  luaunit.assertEquals(asked[1].radius, (poti.entry.radius or 2000) * veafCampaignOps.LANDING_SEARCH_SHARE)
  luaunit.assertEquals(#asked, 1, "an airfield is landed on its field, as Menagh was")
  luaunit.assertEquals(senaki.x, veafCampaign.zones["Senaki"]:getCenter().x)
end

-- FIX-CAMPAIGN-SECOND-SERVER-FLIGHT 04: red sent one every 10 minutes regardless, 60 points for nothing
function TestCampaignHelicopters:test_after_two_failures_to_a_zone_red_sends_none_there_for_an_hour()
  start({ route_failures = 2, route_failure_seconds = 3600 })
  local first = veafCampaignOps.sendHelicopter("red", veafCampaign.zones["Poti"], "capture")
  veafCampaignOps.followHelicopter(first, 100) -- gone, no death seen
  luaunit.assertEquals(veafCampaignOps.supplyTarget("red").name, "Poti", "one failure is not enough")
  local second = veafCampaignOps.sendHelicopter("red", veafCampaign.zones["Poti"], "capture")
  veafCampaignOps.followHelicopter(second, 200)
  luaunit.assertNil(veafCampaignOps.supplyTarget("red"), "Poti given up, nothing else to do")
  luaunit.assertTrue(veafCampaign.givenUp("helicopter", "red", "Poti"))
  luaunit.assertFalse(veafCampaign.givenUp("helicopter", "blue", "Poti"), "the other side's memory is its own")
  dcs_mocks.currentTime = timer.getTime() + 3600
  luaunit.assertEquals(veafCampaignOps.supplyTarget("red").name, "Poti")
end

function TestCampaignHelicopters:test_no_more_helicopters_than_the_cap()
  start({ supply_seconds = 10, max_helicopters = 1, air = {} })
  veafCampaignOps.dispatchHelicopters(0)
  veafCampaignOps.dispatchHelicopters(10)
  veafCampaign.zones["Zugdidi"].entry.garrison = garrison("Zugdidi", { 1 })
  veafCampaignOps.dispatchHelicopters(20)
  luaunit.assertEquals(#self.helicopters, 1)
end

--- A helicopter group whose single unit stands at `point`.
local function flying(name, point, inAir)
  dcs_mocks.addGroup(name, {
    getUnits = function()
      return { unitAt(point, { inAir = inAir }) }
    end,
  })
end

-- FEAT-CAMPAIGN-SUPPLY-STAGING 06: the helicopter rebuilds one building per visit; the next goes once its own delay is over
function TestCampaignHelicopters:test_it_rebuilds_one_building_per_visit_and_the_next_waits_for_its_own_delay()
  start()
  veafCampaign.zones["Poti"].entry.owner = "blue"
  local zugdidi = brokenFactory("Zugdidi", 1800)
  zugdidi:onStructureLost(2)
  zugdidi.lastLossAt = nil
  local record = veafCampaignOps.sendHelicopter("red", zugdidi, "resupply")
  flying(record.name, { x = 150010 }, false)
  veafCampaignOps.followHelicopter(record, 100)
  luaunit.assertTrue(zugdidi.entry.structures[1].alive, "the building past its delay is rebuilt")
  luaunit.assertFalse(zugdidi.entry.structures[2].alive, "one building per visit")
  luaunit.assertFalse(zugdidi:isRepairable(), "the second building has not waited its own 30 minutes")
  veafCampaignOps.followHelicopter(record, 230)
  luaunit.assertEquals(record.outcome, "delivered")
  luaunit.assertNil(veafCampaignOps.supplyTarget("red"), "no next helicopter yet")
  zugdidi:followFactory(1800)
  luaunit.assertEquals(veafCampaignOps.supplyTarget("red").name, "Zugdidi", "the next one, for the next building")
end

function TestCampaignHelicopters:test_landed_back_away_from_its_zone_it_has_failed_at_once()
  -- 2026-11-16: two Mi-8 for Afrin landed back at Aleppo 3 minutes after leaving, and kept their place 20 minutes
  start()
  local record = veafCampaignOps.sendHelicopter("red", veafCampaign.zones["Poti"], "capture")
  flying(record.name, { x = 90000, z = 0 }, true)
  veafCampaignOps.followHelicopter(record, 60)
  luaunit.assertNil(record.done)
  flying(record.name, { x = 99000, z = 0 }, false) -- down at Senaki, where it left
  veafCampaignOps.followHelicopter(record, 180)
  luaunit.assertTrue(record.done)
  luaunit.assertEquals(record.outcome, "failed")
end

function TestCampaignHelicopters:test_landed_in_a_neutral_zone_it_waits_for_the_capture_and_is_consumed()
  start()
  local record = veafCampaignOps.sendHelicopter("red", veafCampaign.zones["Poti"], "capture")
  flying(record.name, { x = 50030 }, false)
  veafCampaignOps.followHelicopter(record, 100)
  luaunit.assertNil(record.done)
  luaunit.assertEquals(record.landedAt, 100)
  veafCampaign.zones["Poti"].entry.owner = "red" -- the capture rule took it
  veafCampaignOps.followHelicopter(record, 200)
  luaunit.assertEquals(record.outcome, "captured")
end

function TestCampaignHelicopters:test_landed_in_a_damaged_friendly_zone_it_reinforces_it_then_leaves()
  start()
  veafCampaign.zones["Zugdidi"].entry.garrison = garrison("Zugdidi", { 1 })
  local record = veafCampaignOps.sendHelicopter("red", veafCampaign.zones["Zugdidi"], "resupply")
  flying(record.name, { x = 150010 }, false)
  veafCampaignOps.followHelicopter(record, 100)
  luaunit.assertEquals(veafCampaign.zones["Zugdidi"]:strengthPercent(), 100)
  veafCampaignOps.followHelicopter(record, 129)
  luaunit.assertNil(record.done)
  veafCampaignOps.followHelicopter(record, 130)
  luaunit.assertEquals(record.outcome, "delivered")
end

-- FEAT-CAMPAIGN-SUPPLY-STAGING 04: a helicopter landed in a zone under fire waits, and fails at its timeout
function TestCampaignHelicopters:test_a_helicopter_landed_in_a_zone_under_fire_waits_and_retries()
  start()
  local zugdidi = veafCampaign.zones["Zugdidi"]
  zugdidi.entry.garrison = garrison("Zugdidi", { 1 })
  local record = veafCampaignOps.sendHelicopter("red", zugdidi, "resupply")
  flying(record.name, { x = 150010 }, false)
  zugdidi.lastLossAt = 90
  veafCampaignOps.followHelicopter(record, 100)
  luaunit.assertTrue(zugdidi:garrisonDamaged(), "nothing returns under fire")
  luaunit.assertNil(record.unloadUntil)
  luaunit.assertNil(record.done)
  veafCampaignOps.followHelicopter(record, 200)
  luaunit.assertTrue(zugdidi:garrisonDamaged())
  timer.setTime(800) -- calm: the hold of `under_fire_seconds` is over
  veafCampaignOps.followHelicopter(record, 800)
  luaunit.assertFalse(zugdidi:garrisonDamaged())
  luaunit.assertNotNil(record.unloadUntil)
end

function TestCampaignHelicopters:test_a_held_helicopter_fails_at_its_timeout()
  start()
  local zugdidi = veafCampaign.zones["Zugdidi"]
  zugdidi.entry.garrison = garrison("Zugdidi", { 1 })
  local record = veafCampaignOps.sendHelicopter("red", zugdidi, "resupply")
  flying(record.name, { x = 150010 }, false)
  zugdidi.lastLossAt = 1e9 -- always under fire
  veafCampaignOps.followHelicopter(record, 100)
  luaunit.assertNil(record.done)
  veafCampaignOps.followHelicopter(record, record.startedAt + record.timeout)
  luaunit.assertEquals(record.outcome, "failed")
end

-- FIX-CAMPAIGN-FIFTH-SERVER-FLIGHT 04: on 2026-11-22, Bassel Al-Assad -> Jisr al-Shughur, 57 km at 40 m/s, some 24 minutes
-- of flight: the 20-minute timeout took every supply helicopter away on its way, and sent the next on top of it
function TestCampaignHelicopters:test_a_helicopter_s_timeout_comes_from_its_distance_floored_at_the_setting()
  start()
  -- 57 km at 40 m/s, times 1.5, plus 300 s for the start-up and the landing
  luaunit.assertAlmostEquals(veafCampaignOps.helicopterTimeout(57000), 57000 / 40 * 1.5 + 300, 0.001)
  luaunit.assertEquals(veafCampaignOps.helicopterTimeout(10000), 1200, "a short hop keeps helicopter_timeout")
end

function TestCampaignHelicopters:test_still_flying_on_a_long_route_it_is_followed_until_its_own_timeout()
  start()
  local record = veafCampaignOps.sendHelicopter("red", veafCampaign.zones["Poti"], "capture")
  -- Senaki -> Poti, about 50 km
  luaunit.assertAlmostEquals(record.timeout, 50000 / 40 * 1.5 + 300, 40)
  flying(record.name, { x = 70000 }, true)
  record.startedAt = 0
  veafCampaignOps.followHelicopter(record, 1300)
  luaunit.assertNil(record.done, "past helicopter_timeout, not past its own")
  veafCampaignOps.followHelicopter(record, record.timeout - 1)
  luaunit.assertNil(record.done)
  veafCampaignOps.followHelicopter(record, record.timeout)
  luaunit.assertEquals(record.outcome, "failed")
  -- its departure says the distance and the timeout, so a failure reads against them
  luaunit.assertEquals(#dcs_mocks.findLog("leaves %[Senaki%] to capture %[Poti%], %d+ km, timeout %d+ min"), 1)
end

function TestCampaignHelicopters:test_a_record_with_no_timeout_of_its_own_uses_the_setting()
  start({ helicopter_timeout = 600, air = {} })
  local record = veafCampaignOps.sendHelicopter("red", veafCampaign.zones["Poti"], "capture")
  flying(record.name, { x = 70000 }, true)
  record.startedAt, record.timeout = 0, nil
  veafCampaignOps.followHelicopter(record, 599)
  luaunit.assertNil(record.done)
  veafCampaignOps.followHelicopter(record, 600)
  luaunit.assertEquals(record.outcome, "failed")
end

function TestCampaignHelicopters:test_shot_down_it_is_counted_as_failed()
  start()
  local record = veafCampaignOps.sendHelicopter("red", veafCampaign.zones["Poti"], "capture")
  veafCampaignOps.onFlightEvent({ id = world.event.S_EVENT_CRASH, initiator = { unitName = record.name .. " #1" } })
  veafCampaignOps.followHelicopter(record, 100)
  luaunit.assertEquals(record.outcome, "destroyed")
  luaunit.assertEquals(veafCampaignOps.counters.helicoptersFailed, 1)
end

-- FIX-CAMPAIGN-SECOND-SERVER-FLIGHT 09: a group that vanished with no death seen is "gone", not "destroyed"
function TestCampaignHelicopters:test_vanished_with_no_death_seen_it_is_gone()
  start()
  local record = veafCampaignOps.sendHelicopter("red", veafCampaign.zones["Poti"], "capture")
  veafCampaignOps.followHelicopter(record, 100)
  luaunit.assertEquals(record.outcome, "gone")
  luaunit.assertEquals(veafCampaignOps.counters.helicoptersFailed, 1)
end

-- ---------------------------------------------------------------------------
-- Enemy air
-- ---------------------------------------------------------------------------
TestCampaignAir = { setUp = setUpSuite, tearDown = tearDownSuite }

local function opposition(level, noAircraft)
  veafOpposition = {
    getLevel = function()
      return level
    end,
    isNoAircraft = function()
      return noAircraft == true
    end,
  }
end

function TestCampaignAir:test_the_cap_count_follows_the_opposition_level()
  start()
  luaunit.assertEquals(veafCampaignOps.wantedCaps(), 1)
  opposition(2)
  -- one per player since FEAT-CAMPAIGN-REX-FEEDBACK-2026-12-12 03 (one per 2 in FEAT-CAMPAIGN-AIR-THREAT 01)
  luaunit.assertEquals(veafCampaignOps.wantedCaps(), 2)
  opposition(5)
  luaunit.assertEquals(veafCampaignOps.wantedCaps(), 5)
  opposition(20)
  luaunit.assertEquals(veafCampaignOps.wantedCaps(), 6)
  opposition(4, true)
  luaunit.assertEquals(veafCampaignOps.wantedCaps(), 0)
end

-- 2026-11-16, after Foothold: the CAP follows the players' fighters, spares helicopters and attack airplanes,
-- and does not stay grounded because its nearest zone is under the enemy's SAMs.
local function spared(attributes, id)
  return {
    hasAttribute = function(_, name)
      return attributes[name] == true
    end,
    getID = function()
      return id or 1
    end,
  }
end

function TestCampaignAir:test_no_cap_when_following_and_no_fighter_is_up()
  start()
  opposition(0)
  veafOpposition.follow, veafOpposition.FOLLOW_OFF = "air_to_air", "off"
  luaunit.assertEquals(veafCampaignOps.wantedCaps(), 0)
  opposition(4)
  veafOpposition.follow, veafOpposition.FOLLOW_OFF = "air_to_air", "off"
  luaunit.assertEquals(veafCampaignOps.wantedCaps(), 4)
end

function TestCampaignAir:test_a_persistent_campaign_follows_the_fighters_unless_the_mission_follows_already()
  start()
  local followed
  opposition(0)
  veafOpposition.follow, veafOpposition.FOLLOW_OFF, veafOpposition.FOLLOW_AIR_TO_AIR = "off", "off", "air_to_air"
  veafOpposition.setFollow = function(mode)
    followed = mode
  end
  veafCampaignOps.followFighters()
  luaunit.assertEquals(followed, "air_to_air")
  followed = nil
  veafOpposition.follow = "players"
  veafCampaignOps.followFighters()
  luaunit.assertNil(followed)
end

function TestCampaignAir:test_the_cap_spares_helicopters_and_attack_airplanes_but_on_a_draw()
  start({ air = { cap_helicopter_chance = 0 } })
  luaunit.assertTrue(veafCampaignOps.capEngages("cap", spared({ Fighters = true }, 1)))
  luaunit.assertFalse(veafCampaignOps.capEngages("cap", spared({ Helicopters = true }, 2)))
  luaunit.assertFalse(veafCampaignOps.capEngages("cap", spared({ Battleplanes = true }, 3)))
  veafCampaign.data.dynamic.air.cap_helicopter_chance = 100
  luaunit.assertFalse(veafCampaignOps.capEngages("cap", spared({ Helicopters = true }, 2))) -- drawn once
  luaunit.assertTrue(veafCampaignOps.capEngages("cap", spared({ Helicopters = true }, 4)))
end

function TestCampaignAir:test_the_cap_takes_the_next_front_zone_when_the_nearest_is_under_the_sams()
  start()
  local first, second = veafCampaign.zones["Senaki"], veafCampaign.zones["Zugdidi"]
  second.entry.airbase = nil
  local capZones, capRadius = veafCampaignOps.capZones, veafCampaignOps.capRadius
  veafCampaignOps.capZones = function()
    return { first, second }
  end
  veafCampaignOps.capRadius = function(_, zone)
    if zone == first then
      return veafCampaignOps.CAP_MIN_RADIUS, "Kobuleti", true
    end
    return 30000, nil, false
  end
  veafCampaignOps.maintainCaps("red")
  veafCampaignOps.capZones, veafCampaignOps.capRadius = capZones, capRadius
  luaunit.assertEquals(#self.flights, 1)
  luaunit.assertEquals(self.flights[1].params.zone.x, second:getCenter().x)
end

function TestCampaignAir:test_a_cap_refused_everywhere_is_logged_once()
  start()
  local lines = 0
  local debug = veafCampaign.debug
  veafCampaign.debug = function()
    lines = lines + 1
  end
  local capRadius = veafCampaignOps.capRadius
  veafCampaignOps.capRadius = function()
    return veafCampaignOps.CAP_MIN_RADIUS, "Kobuleti", true
  end
  veafCampaignOps.maintainCaps("red")
  veafCampaignOps.maintainCaps("red")
  veafCampaignOps.capRadius, veafCampaign.debug = capRadius, debug
  luaunit.assertEquals(#self.flights, 0)
  luaunit.assertEquals(lines, 1)
end

function TestCampaignAir:test_a_cap_covers_the_front_with_the_zone_defense_role()
  start()
  veafCampaignOps.maintainCaps("red")
  luaunit.assertEquals(#self.flights, 1)
  local flight = self.flights[1]
  luaunit.assertEquals(flight.role, "zone_defense")
  luaunit.assertEquals(flight.params.zone.x, 100000) -- Senaki, red's only front zone
  luaunit.assertEquals(#flight.group.units, 2)
  veafCampaignOps.maintainCaps("red")
  luaunit.assertEquals(#self.flights, 1) -- one wanted, one up
end

-- FEAT-CAMPAIGN-REX-FEEDBACK-2026-12-12 03: Foothold's blue flies "Excellent"; the campaign's flew "High"
function TestCampaignAir:test_the_campaign_s_aircraft_fly_excellent_by_default()
  start()
  veafCampaignOps.maintainCaps("red")
  for _, unit in ipairs(self.flights[1].group.units) do
    luaunit.assertEquals(unit.skill, "Excellent")
  end
end

function TestCampaignAir:test_the_skill_is_a_setting()
  start()
  veafCampaign.data.dynamic = veafCampaign.data.dynamic or {}
  veafCampaign.data.dynamic.air = veafCampaign.data.dynamic.air or {}
  veafCampaign.data.dynamic.air.skill = "Good"
  veafCampaignOps.maintainCaps("red")
  luaunit.assertEquals(self.flights[1].group.units[1].skill, "Good")
end

function TestCampaignAir:test_cas_strikes_the_enemy_zone_with_most_units_sead_the_most_air_defence()
  start()
  veafCampaign.zones["Poti"].entry.owner = "blue"
  veafCampaign.zones["Poti"].entry.garrison = garrison("Poti", nil, { "T-72B", "T-72B", "T-72B", "T-72B" })
  veafCampaign.zones["Kobuleti"].entry.garrison = garrison("Kobuleti", nil, { "T-72B", "Avenger" })
  local savedCategory = veafCampaign.reserveCategory
  veafCampaign.reserveCategory = function(typeName)
    return typeName == "Avenger" and "air_defense" or "armor"
  end
  -- Kobuleti does not border red; Poti does
  luaunit.assertEquals(veafCampaignOps.strikeTarget("red", "cas").name, "Poti")
  luaunit.assertNil(veafCampaignOps.strikeTarget("red", "sead"))
  veafCampaign.connections = nil
  veafCampaign.data.connections = { { "Kobuleti", "Senaki" }, { "Poti", "Senaki" } }
  luaunit.assertEquals(veafCampaignOps.strikeTarget("red", "sead").name, "Kobuleti")
  veafCampaign.reserveCategory = savedCategory
end

function TestCampaignAir:test_cas_keeps_out_of_a_measured_medium_range_air_defence()
  -- 2026-11-16: a red CAS sent at Hatay, under a Hawk of 40 km, dropped its bombs 20 km short and was shot down
  start()
  veafCampaign.zones["Poti"].entry.owner = "blue"
  veafCampaign.zones["Poti"].entry.garrison = garrison("Poti", nil, { "T-72B", "T-72B", "T-72B" })
  veafCampaign.zones["Kobuleti"].entry.reach = 60000 -- Kobuleti's Hawk, measured, reaches Poti 50 km away
  local target, avoided = veafCampaignOps.strikeTarget("red", "cas")
  luaunit.assertNil(target)
  luaunit.assertEquals(avoided, "[Poti] under the air defence of [Kobuleti]")
  -- guns and short-range missiles do not keep it off
  veafCampaign.zones["Kobuleti"].entry.reach = 8000
  veafCampaign.zones["Poti"].entry.reach = 8000
  luaunit.assertEquals(veafCampaignOps.strikeTarget("red", "cas").name, "Poti")
end

function TestCampaignAir:test_a_strike_engages_orbits_and_lands_home()
  local route, state = veafAircraftSpawn.roles.campaign_strike.buildRoute({
    spot = { x = 0, y = 2500, z = 0 },
    params = {
      target = { x = 5000, y = 0, z = 6000 },
      radius = 2000,
      targetTypes = { "Air Defence" },
      airdromeId = 23,
      home = { x = 10, y = 0, z = 20 },
      task = "SEAD",
    },
  })
  luaunit.assertEquals(#route, 3)
  -- open fire, not weapons free: on 2026-11-22 a red CAS Su-25, weapons free, shot the AWACS down with its R-60M
  luaunit.assertEquals(route[1].task.params.tasks[1].params.action.params, { name = 0, value = 2 })
  local engage = route[1].task.params.tasks[2]
  luaunit.assertEquals(engage.id, "EngageTargetsInZone")
  luaunit.assertEquals(engage.params.point, { x = 5000, y = 6000 })
  luaunit.assertEquals(engage.params.targetTypes, { "Air Defence" })
  luaunit.assertEquals(route[2].task.params.tasks[1].params.stopCondition.duration, 600)
  luaunit.assertEquals({ route[3].action, route[3].airdromeId }, { "Landing", 23 })
  luaunit.assertEquals(state.task, "SEAD")
end

function TestCampaignAir:test_strikes_come_on_their_cadence()
  start({ air = { strike_seconds = 900, red = { cas = AIRCRAFT, sead = AIRCRAFT, cap = AIRCRAFT } } })
  veafCampaign.zones["Poti"].entry.owner = "blue"
  veafCampaign.zones["Poti"].entry.garrison = garrison("Poti")
  veafCampaignOps.launchStrike("red", 0)
  veafCampaignOps.launchStrike("red", 899)
  luaunit.assertEquals(#self.flights, 0)
  veafCampaignOps.launchStrike("red", 900)
  luaunit.assertEquals(self.flights[1].role, "campaign_strike")
  luaunit.assertEquals(self.flights[1].params.airdromeId, 23)
end

function TestCampaignAir:test_no_airfield_no_sortie()
  local campaignData = data()
  campaignData.zones[3].airbase = nil
  veafCampaign.data = campaignData
  veafCampaign.initialize()
  veafCampaignOps.maintainCaps("red")
  luaunit.assertEquals(#self.flights, 0)
end

-- FEAT-CAMPAIGN-AIR-THREAT 01: a CAP only engaged what its own radar showed inside its zone's radius (22 km over
-- Hama on 2026-11-28), so a player at 40 km was never met. It now commits on a player within the radius plus
-- `CAP_COMMIT_MARGIN` of its zone, out of the air defence of the player's side.
local function player(point, id, attributes)
  local unit = unitAt(point, { inAir = true, player = "P" .. id })
  unit.getID = function()
    return id
  end
  unit.hasAttribute = function(_, name)
    return (attributes or { Fighters = true })[name] == true
  end
  return unit
end

--- A red CAP over Senaki (x = 100000, radius 22 km) whose two aircraft record what they are told.
local function capFlight()
  local tasks = { set = {}, reset = 0 }
  local function aircraft()
    return {
      isExist = function()
        return true
      end,
      getLife = function()
        return 1
      end,
      inAir = function()
        return true
      end,
      getController = function()
        return {
          setTask = function(_, task)
            table.insert(tasks.set, task)
          end,
          resetTask = function()
            tasks.reset = tasks.reset + 1
          end,
        }
      end,
    }
  end
  dcs_mocks.addGroup("red cap Senaki", {
    getUnits = function()
      return { aircraft(), aircraft() }
    end,
  })
  local flight =
    { name = "red cap Senaki", side = "red", role = "cap", zone = { x = 100000, z = 0, radius = 22000 }, spawnedAt = timer.getTime() }
  table.insert(veafCampaignOps.flights, flight)
  return flight, tasks
end

local function playersAre(...)
  local units = { ... }
  coalition.getPlayers = function()
    return units
  end
end

function TestCampaignAir:test_a_cap_remembers_the_zone_it_covers()
  start()
  veafCampaignOps.maintainCaps("red")
  local zone = veafCampaignOps.flights[1].zone
  luaunit.assertEquals({ zone.x, zone.z }, { 100000, 0 })
  luaunit.assertTrue(zone.radius >= veafCampaignOps.CAP_MIN_RADIUS)
end

function TestCampaignAir:test_the_cap_commits_on_the_nearest_player_within_its_zone_and_the_margin()
  local zoneAt = { x = 100000, z = 0, radius = 22000 }
  local near, far, outside = { id = 1, x = 70000, z = 0 }, { id = 2, x = 55000, z = 0 }, { id = 3, x = 30000, z = 0 }
  luaunit.assertEquals(veafCampaignOps.commitPick(zoneAt, { far, outside, near }).id, 1)
  luaunit.assertEquals(veafCampaignOps.commitPick(zoneAt, { far }).id, 2) -- 45 km: inside 22 + 30
  luaunit.assertNil(veafCampaignOps.commitPick(zoneAt, { outside })) -- 70 km
  luaunit.assertNil(veafCampaignOps.commitPick(zoneAt, {}))
end

function TestCampaignAir:test_a_cap_goes_for_a_player_out_of_its_radius_and_lets_go_when_he_leaves()
  start()
  local flight, tasks = capFlight()
  playersAre(player({ x = 65000 }, 11)) -- 35 km from the zone's centre, 22 km radius: out of it, in the margin
  veafCampaignOps.commitCaps("red", 100)
  luaunit.assertEquals(#tasks.set, 2) -- both aircraft
  luaunit.assertEquals(tasks.set[1], { id = "EngageUnit", params = { unitId = 11, weaponType = "ALL" } })
  luaunit.assertEquals(flight.committed, 11)
  veafCampaignOps.commitCaps("red", 110)
  luaunit.assertEquals(#tasks.set, 2) -- not told again at every beat
  veafCampaignOps.commitCaps("red", 100 + veafCampaignOps.CAP_COMMIT_REFRESH)
  luaunit.assertEquals(#tasks.set, 4) -- but re-told now and then, the watchdog may have reset it
  playersAre(player({ x = 0 }, 11))
  veafCampaignOps.commitCaps("red", 200)
  luaunit.assertEquals(tasks.reset, 2)
  luaunit.assertNil(flight.committed)
end

function TestCampaignAir:test_a_cap_does_not_follow_a_player_into_the_air_defence_of_his_side()
  start()
  veafCampaign.zones["Poti"].entry.owner = "blue" -- 15 km from the player, its guns and short-range missiles reach him
  veafCampaign.zones["Poti"].entry.garrison = garrison("Poti")
  local _, tasks = capFlight()
  playersAre(player({ x = 65000 }, 11))
  veafCampaignOps.commitCaps("red", 100)
  luaunit.assertEquals(#tasks.set, 0)
end

function TestCampaignAir:test_a_cap_commits_on_a_helicopter_only_on_the_draw()
  start({ air = { cap_helicopter_chance = 0, red = { cap = AIRCRAFT }, blue = { cap = AIRCRAFT } } })
  local _, tasks = capFlight()
  playersAre(player({ x = 65000 }, 11, { Helicopters = true }))
  veafCampaignOps.commitCaps("red", 100)
  luaunit.assertEquals(#tasks.set, 0)
  veafCampaign.data.dynamic.air.cap_helicopter_chance = 100
  veafCampaignOps.capDraws = {}
  veafCampaignOps.commitCaps("red", 110)
  luaunit.assertEquals(#tasks.set, 2)
end

-- FEAT-CAMPAIGN-AIR-THREAT 02: with no fighter up, a light sweep (Su-25 or L-39 with R-60M) now and then.
function TestCampaignAir:test_a_sweep_is_due_when_no_fighter_is_up_the_cooldown_is_over_and_the_roll_wins()
  local due = veafCampaignOps.sweepDue
  luaunit.assertTrue(due(1000, 900, 0, 30, 30))
  luaunit.assertFalse(due(1000, 900, 1, 30, 30)) -- a fighter is up
  luaunit.assertFalse(due(800, 900, 0, 30, 30)) -- cooling down
  luaunit.assertFalse(due(1000, 900, 0, 31, 30)) -- the roll lost
  luaunit.assertFalse(due(1000, 900, 0, 1, 0)) -- a chance of nought never wins
end

function TestCampaignAir:test_a_sweep_goes_for_a_helicopter_near_a_red_zone_and_costs_its_price()
  start({ air = { red = { cap = AIRCRAFT, sweep = AIRCRAFT }, blue = { cap = AIRCRAFT } } })
  local price = veafCampaignOps.flightPrice("red", "sweep")
  luaunit.assertTrue(price > 0)
  playersAre(player({ x = 120000 }, 21, { Helicopters = true })) -- 20 km from Senaki
  veafCampaignOps.launchSweep("red", 5000)
  luaunit.assertEquals(#self.flights, 1)
  luaunit.assertEquals(self.flights[1].role, "campaign_intercept")
  luaunit.assertEquals(self.flights[1].params.groupId, 77)
  luaunit.assertEquals(veafCampaignOps.flights[1].role, "sweep")
  luaunit.assertEquals(veafCampaignOps.flights[1].price, price)
end

function TestCampaignAir:test_a_sweep_waits_out_its_cooldown()
  start({ air = { sweep_cooldown_seconds = 1800, red = { cap = AIRCRAFT, sweep = AIRCRAFT }, blue = { cap = AIRCRAFT } } })
  playersAre(player({ x = 120000 }, 21, { Helicopters = true }))
  veafCampaignOps.launchSweep("red", 5000)
  veafCampaignOps.launchSweep("red", 5000 + 1799)
  luaunit.assertEquals(#self.flights, 1)
end

function TestCampaignAir:test_no_sweep_at_the_most_flights_and_no_commitment_of_a_raid_barcap()
  start({ air = { max_flights = 1, red = { cap = AIRCRAFT, sweep = AIRCRAFT }, blue = { cap = AIRCRAFT } } })
  playersAre(player({ x = 120000 }, 21, { Helicopters = true }))
  veafCampaignOps.flights = { { name = "up", side = "red", role = "cas", spawnedAt = timer.getTime() } }
  veafCampaignOps.launchSweep("red", 5000)
  luaunit.assertEquals(#self.flights, 0)
  local flight, tasks = capFlight()
  flight.package = "raid 1"
  playersAre(player({ x = 65000 }, 11))
  veafCampaignOps.commitCaps("red", 100)
  luaunit.assertEquals(#tasks.set, 0)
end

function TestCampaignAir:test_no_sweep_while_a_cap_is_up_or_for_a_fighter_or_far_from_a_red_zone()
  start({ air = { red = { cap = AIRCRAFT, sweep = AIRCRAFT }, blue = { cap = AIRCRAFT } } })
  playersAre(player({ x = 120000 }, 21)) -- a fighter: the CAP's business
  veafCampaignOps.launchSweep("red", 5000)
  playersAre(player({ x = 0 }, 22, { Helicopters = true })) -- 100 km from Senaki
  veafCampaignOps.launchSweep("red", 9000)
  luaunit.assertEquals(#self.flights, 0)
  playersAre(player({ x = 120000 }, 23, { Battleplanes = true }))
  veafCampaignOps.flights = { { name = "up", side = "red", role = "cap", spawnedAt = timer.getTime() } }
  veafCampaignOps.launchSweep("red", 20000)
  luaunit.assertEquals(#self.flights, 0)
end

-- ---------------------------------------------------------------------------
-- Hunter
-- ---------------------------------------------------------------------------
TestCampaignHunter = { setUp = setUpSuite, tearDown = tearDownSuite }

--- A kill, in the shape veafEventHandler hands it over: `initiator` and `target` are data tables with no
--- methods, the killer's DCS object is `dcsInitiator`.
local function kill(player, category)
  return {
    initiator = { unitName = "Zip's Hog", unitCoalition = BLUE },
    dcsInitiator = unitAt({ x = 90000 }, { player = player, side = BLUE }),
    target = { unitName = "T-72", unitCoalition = RED, unitCategory = category or Unit.Category.GROUND_UNIT },
  }
end

function TestCampaignHunter:test_two_fighters_after_the_threshold_once_per_life()
  start()
  -- the mocks draw the lowest value: 8 ground kills needed, and the 10 % chance comes up
  for _ = 1, 7 do
    veafCampaignOps.onKill(kill("Zip"))
  end
  luaunit.assertEquals(#self.flights, 0)
  veafCampaignOps.onKill(kill("Zip"))
  luaunit.assertEquals(#self.flights, 1)
  luaunit.assertEquals(self.flights[1].role, "campaign_intercept")
  luaunit.assertEquals(self.flights[1].params.groupId, 77)
  luaunit.assertEquals(#dcs_mocks.messagesContaining("Zip"), 1)
  veafCampaignOps.onKill(kill("Zip"))
  luaunit.assertEquals(#self.flights, 1)
  veafCampaignOps.onBirth({ initiator = { unitName = "Zip's Hog" }, dcsInitiator = unitAt({ x = 0 }, { player = "Zip" }) })
  luaunit.assertNil(veafCampaignOps.hunted["Zip"])
end

function TestCampaignHunter:test_air_kills_count_on_their_own_threshold()
  start()
  for _ = 1, 4 do
    veafCampaignOps.onKill(kill("Zip", Unit.Category.AIRPLANE))
  end
  luaunit.assertEquals(#self.flights, 1)
end

function TestCampaignHunter:test_a_kill_read_from_the_data_table_alone_does_not_fail()
  start()
  -- the data table has no methods: reading getPlayerName on it would have failed silently in game
  veafCampaignOps.onKill({ initiator = { unitName = "x" }, target = { unitCoalition = RED } })
  luaunit.assertNil(next(veafCampaignOps.hunted))
end

function TestCampaignHunter:test_a_friendly_kill_does_not_count()
  start()
  local event = kill("Zip")
  event.target.unitCoalition = BLUE
  veafCampaignOps.onKill(event)
  luaunit.assertNil(next(veafCampaignOps.hunted))
end

function TestCampaignHunter:test_an_ai_kill_does_not_count()
  start()
  for _ = 1, 10 do
    veafCampaignOps.onKill(kill(nil))
  end
  luaunit.assertNil(next(veafCampaignOps.hunted))
end

-- ---------------------------------------------------------------------------
-- Credits and shop
-- ---------------------------------------------------------------------------
TestCampaignShop = { setUp = setUpSuite, tearDown = tearDownSuite }

function TestCampaignShop:setUp()
  setUpSuite(self)
  self.effects = {}
  local this = self
  veafSpawn = {
    spawnIlluminationFlare = function(spot)
      table.insert(this.effects, { "illumination", spot.x })
    end,
    spawnSmoke = function(spot)
      table.insert(this.effects, { "smoke", spot.x })
    end,
  }
  start({ economy = { start_credits = 100 }, air = {} })
end

-- #1568: the smoke fell where the vehicle was drawn, not where it had driven to
function TestCampaignShop:test_the_smoke_marks_a_vehicle_where_it_is()
  veafCampaignEconomy.credits = 1000
  local senaki = veafCampaign.zones["Senaki"]
  senaki.awake = true
  local group = senaki.entry.garrison[1]
  local driven = group.units[1].x + 400
  dcs_mocks.addUnit(veafCampaign.unitName(group, 1), {
    getPoint = function()
      return { x = driven, y = 0, z = 0 }
    end,
  })
  luaunit.assertTrue(veafCampaignEconomy.buy({ "smoke", "Senaki" }))
  luaunit.assertEquals(self.effects[1], { "smoke", driven })
end

-- FEAT-CAMPAIGN-SUPPLY-STAGING 06: the shop sells a resupply helicopter for a building past its delay, never before
function TestCampaignShop:test_a_resupply_helicopter_is_sold_for_a_building_past_its_delay_only()
  veafCampaignEconomy.credits = 1000
  veafCampaign.zones["Senaki"].entry.owner = "blue" -- the helicopter needs a zone of ours to take off from
  local kobuleti = veafCampaign.zones["Kobuleti"]
  kobuleti.entry.kind = "factory"
  kobuleti:drawStructures()
  kobuleti:onStructureLost(1)
  kobuleti.lastLossAt = nil
  kobuleti:followFactory(1799)
  luaunit.assertFalse(kobuleti:garrisonDamaged())
  luaunit.assertFalse(veafCampaignEconomy.buy({ "resupply", "Kobuleti" }), "a building still inside its delay")
  luaunit.assertEquals(veafCampaignEconomy.credits, 1000, "nothing charged")
  kobuleti:followFactory(1)
  luaunit.assertTrue(veafCampaignEconomy.buy({ "resupply", "Kobuleti" }), "past its delay, the garrison whole")
  luaunit.assertEquals(veafCampaignEconomy.credits, 1000 - veafCampaignEconomy.price("resupply"))
end

--- A helicopter group whose single unit stands at `point` with `life`, as DCS answers for a wreck still in the world.
local function helicopterWith(name, point, life, inAir)
  dcs_mocks.addGroup(name, {
    getUnits = function()
      local unit = unitAt(point, { inAir = inAir })
      unit.getLife = function()
        return life
      end
      return { unit }
    end,
  })
end

-- FEAT-CAMPAIGN-REX-FEEDBACK-2026-12-12 01: on 2026-12-12 a bought capture UH-1H aborted 5 s after its take-off at
-- Jisr al-Shughur, no shot, no hit, and its 250 credits were lost; the buyer saw nothing more
function TestCampaignShop:test_a_bought_helicopter_lost_near_its_start_is_refunded_and_another_can_be_bought()
  veafCampaignEconomy.credits = 1000
  local price = veafCampaignEconomy.price("capture")
  luaunit.assertTrue(veafCampaignEconomy.buy({ "capture", "Poti" }))
  luaunit.assertEquals(veafCampaignEconomy.credits, 1000 - price)
  local record = veafCampaignOps.helicopters[#veafCampaignOps.helicopters]
  helicopterWith(record.name, { x = record.start.x + 100, z = record.start.z }, 1, false)
  veafCampaignOps.followHelicopter(record, 10)
  luaunit.assertNil(record.done)
  -- damaged at its take-off: the unit is still in the world, its life under 1
  helicopterWith(record.name, { x = record.start.x + 300, z = record.start.z }, 0, true)
  veafCampaignOps.followHelicopter(record, 20)
  luaunit.assertTrue(record.done)
  luaunit.assertEquals(veafCampaignEconomy.credits, 1000, "the shop's price back")
  luaunit.assertEquals(#dcs_mocks.messagesContaining(veaf.t("campaign.shop.item.capture")), 2, "bought, then refunded")
  -- what DCS still answered, for the next diagnosis
  luaunit.assertEquals(#dcs_mocks.findLog("unit still in the world, life 0, in the air, 0 km from its start"), 1)
  -- once only
  veafCampaignOps.followHelicopter(record, 30)
  luaunit.assertEquals(veafCampaignEconomy.credits, 1000)
  -- and the next one can be bought
  luaunit.assertTrue(veafCampaignEconomy.buy({ "capture", "Poti" }))
  luaunit.assertEquals(veafCampaignEconomy.credits, 1000 - price)
  luaunit.assertEquals(#self.helicopters, 2)
end

function TestCampaignShop:test_a_bought_helicopter_shot_down_on_its_way_is_not_refunded_and_another_can_be_bought()
  veafCampaignEconomy.credits = 1000
  local price = veafCampaignEconomy.price("capture")
  luaunit.assertTrue(veafCampaignEconomy.buy({ "capture", "Poti" }))
  local record = veafCampaignOps.helicopters[#veafCampaignOps.helicopters]
  helicopterWith(record.name, { x = 30000, z = 0 }, 1, true)
  veafCampaignOps.followHelicopter(record, 600)
  veafCampaignOps.onFlightEvent({ id = world.event.S_EVENT_CRASH, initiator = { unitName = record.name .. " #1" } })
  dcs_mocks.removeGroup(record.name)
  veafCampaignOps.followHelicopter(record, 610)
  luaunit.assertEquals(record.outcome, "destroyed")
  luaunit.assertEquals(veafCampaignEconomy.credits, 1000 - price, "lost to the enemy on its way: nothing back")
  luaunit.assertTrue(veafCampaignEconomy.buy({ "capture", "Poti" }))
  luaunit.assertEquals(#self.helicopters, 2)
end

-- review of #1483: the farthest point seen counts, not the last
function TestCampaignShop:test_a_bought_helicopter_that_flew_out_and_came_back_to_its_start_is_not_refunded()
  veafCampaignEconomy.credits = 1000
  local price = veafCampaignEconomy.price("capture")
  luaunit.assertTrue(veafCampaignEconomy.buy({ "capture", "Poti" }))
  local record = veafCampaignOps.helicopters[#veafCampaignOps.helicopters]
  helicopterWith(record.name, { x = record.start.x + 30000, z = record.start.z }, 1, true)
  veafCampaignOps.followHelicopter(record, 600)
  helicopterWith(record.name, { x = record.start.x + 200, z = record.start.z }, 1, false) -- landed back where it left
  veafCampaignOps.followHelicopter(record, 1200)
  luaunit.assertEquals(record.outcome, "failed")
  luaunit.assertEquals(veafCampaignEconomy.credits, 1000 - price)
end

-- review of #1483: DCS may not answer a group just spawned by its name, and that one may still fly and capture
function TestCampaignShop:test_a_bought_helicopter_never_seen_alive_is_not_refunded()
  veafCampaignEconomy.credits = 1000
  local price = veafCampaignEconomy.price("capture")
  luaunit.assertTrue(veafCampaignEconomy.buy({ "capture", "Poti" }))
  local record = veafCampaignOps.helicopters[#veafCampaignOps.helicopters]
  veafCampaignOps.followHelicopter(record, 10)
  luaunit.assertEquals(record.outcome, "gone")
  luaunit.assertEquals(veafCampaignEconomy.credits, 1000 - price)
end

function TestCampaignShop:test_a_helicopter_the_ai_paid_for_is_not_refunded_in_credits()
  veafCampaignEconomy.credits = 1000
  local record = veafCampaignOps.sendHelicopter("blue", veafCampaign.zones["Poti"], "capture")
  veafCampaignOps.followHelicopter(record, 20) -- gone at its start, no purchase
  luaunit.assertEquals(record.outcome, "gone")
  luaunit.assertEquals(veafCampaignEconomy.credits, 1000)
end

-- FEAT-CAMPAIGN-REX-FEEDBACK-2026-12-12 01: a refused click said it on screen only, so dcs.log could not tell a refusal
-- from a click that never reached the shop
function TestCampaignShop:test_a_refused_purchase_is_logged_with_its_reason()
  luaunit.assertFalse(veafCampaignEconomy.buy({ "jtac", "Senaki" }))
  luaunit.assertEquals(#dcs_mocks.findLog("refused %[jtac%] for %[Senaki%]: costs 300, 100 credits left"), 1)
  luaunit.assertFalse(veafCampaignEconomy.buy({ "smoke", "Kobuleti" }))
  luaunit.assertEquals(#dcs_mocks.findLog("refused %[smoke%] for %[Kobuleti%]: campaign.shop.refused_zone"), 1)
  veafCampaignEconomy.credits = 1000
  veafCampaign.zones["Kobuleti"].entry.owner = "red" -- no zone of ours to leave from
  luaunit.assertFalse(veafCampaignEconomy.buy({ "capture", "Poti" }))
  luaunit.assertEquals(#dcs_mocks.findLog("refused %[capture%] for %[Poti%]: campaign.shop.refused_spawn"), 1)
  -- and a purchase made outside `buy`: the assault order's charge
  veafCampaignEconomy.credits = 100
  luaunit.assertFalse(veafCampaignEconomy.charge(300, "Assault"))
  luaunit.assertEquals(#dcs_mocks.findLog("refused %[Assault%]: costs 300, 100 credits left"), 1)
end

function TestCampaignShop:test_kills_captures_and_deliveries_earn_credits()
  -- a kill earns half at once, the other half when the pilot lands at a friendly base (economy.landing_share)
  veafCampaignEconomy.onKill(kill("Zip"))
  luaunit.assertEquals(veafCampaignEconomy.credits, 105)
  veafCampaignEconomy.onKill(kill("Zip", Unit.Category.AIRPLANE))
  luaunit.assertEquals(veafCampaignEconomy.credits, 130)
  veafCampaign.notify("captured", veafCampaign.zones["Poti"], "blue")
  luaunit.assertEquals(veafCampaignEconomy.credits, 330)
  veafCampaign.notify("delivered", veafCampaign.zones["Kobuleti"], "blue", "crate")
  luaunit.assertEquals(veafCampaignEconomy.credits, 430)
  -- the enemy's captures and an AI's kills earn nothing
  veafCampaign.notify("captured", veafCampaign.zones["Poti"], "red")
  veafCampaignEconomy.onKill(kill(nil))
  luaunit.assertEquals(veafCampaignEconomy.credits, 430)
end

--- An airbase of a side, as `Airbase.getByName` hands it.
local function airbaseOf(side)
  return {
    getCoalition = function()
      return side
    end,
  }
end

function TestCampaignShop:test_the_held_credits_are_earned_at_a_friendly_landing()
  -- David, 2026-11-16: "a share at the action, a bonus at landing"
  veafCampaignEconomy.onKill(kill("Zip", Unit.Category.AIRPLANE))
  luaunit.assertEquals(veafCampaignEconomy.credits, 125)
  local saved = Airbase.getByName
  Airbase.getByName = function(name)
    return airbaseOf(name == "Kobuleti" and BLUE or RED)
  end
  local function land(place)
    veafCampaignEconomy.onPilotEvent({
      type = { id = world.event.S_EVENT_LAND },
      initiator = { unitName = "Zip's Hog" },
      place = place and { unitName = place } or nil,
    })
  end
  land(nil) -- in the open
  land("Senaki-Kolkhi") -- an enemy field
  luaunit.assertEquals(veafCampaignEconomy.credits, 125)
  land("Kobuleti")
  Airbase.getByName = saved
  luaunit.assertEquals(veafCampaignEconomy.credits, 150)
  luaunit.assertNil(veafCampaignEconomy.held["Zip's Hog"])
end

function TestCampaignShop:test_the_held_credits_are_lost_with_the_pilot()
  veafCampaignEconomy.onKill(kill("Zip", Unit.Category.AIRPLANE))
  veafCampaignEconomy.onPilotEvent({ type = { id = world.event.S_EVENT_EJECTION }, initiator = { unitName = "Zip's Hog" } })
  luaunit.assertNil(veafCampaignEconomy.held["Zip's Hog"])
  luaunit.assertEquals(veafCampaignEconomy.credits, 125)
  luaunit.assertEquals(#dcs_mocks.messagesContaining("25"), 2) -- the kill, then the loss
end

--- The dcs.log lines holding `text`.
local function loggedLines(text)
  local found = {}
  for _, entry in ipairs(dcs_mocks.logs) do
    if string.find(entry.text, text, 1, true) then
      table.insert(found, entry.text)
    end
  end
  return found
end

-- FIX-CAMPAIGN-SECOND-SERVER-FLIGHT 10: 400 credits earned around 21:35 on 2026-11-17 could not be told to anyone
function TestCampaignShop:test_each_gain_is_logged_with_its_pilot_and_its_reason()
  veafCampaignEconomy.onKill(kill("Zip"))
  veafCampaign.notify("captured", veafCampaign.zones["Poti"], "blue")
  luaunit.assertEquals(#loggedLines("CREDITS Zip +5 (kill_held)"), 1)
  luaunit.assertEquals(#loggedLines("CREDITS team +200 (capture)"), 1)
  luaunit.assertEquals(veafCampaignEconomy.pilots["Zip"].total, 5)
  luaunit.assertEquals(veafCampaignEconomy.pilots["team"].reasons.capture, 200)
  -- kept in the save, for the debrief
  local saved = veafCampaignEconomy.save()
  luaunit.assertEquals(saved.pilots["Zip"].total, 5)
end

function TestCampaignShop:test_the_session_summary_says_who_earned_what_once_nobody_is_left()
  veafCampaignEconomy.onKill(kill("Zip", Unit.Category.AIRPLANE))
  veafCampaignEconomy.onKill(kill("Paluche"))
  local getPlayers = coalition.getPlayers
  coalition.getPlayers = function()
    return { "someone" }
  end
  veafCampaignEconomy.beat(100)
  luaunit.assertEquals(#loggedLines("CREDITS SUMMARY"), 0, "players still in a slot")
  coalition.getPlayers = function()
    return {}
  end
  veafCampaignEconomy.beat(200)
  coalition.getPlayers = getPlayers
  luaunit.assertEquals(#loggedLines("CREDITS SUMMARY (nobody left in a slot): 30 earned by the side"), 1)
  luaunit.assertEquals(#loggedLines("CREDITS SUMMARY Zip: 25 this session"), 1)
  luaunit.assertEquals(#loggedLines("CREDITS SUMMARY Paluche: 5 this session"), 1)
  luaunit.assertFalse(veafCampaignEconomy.summarizeSession("again"), "said once")
end

-- FIX-CAMPAIGN-ECONOMY-BALANCE 01: the rewards of Foothold (SAM 30, aircraft 50, building 100, rescue 200)
function TestCampaignShop:test_a_sam_pays_more_than_a_ground_unit()
  local getByName = Unit.getByName
  Unit.getByName = function(name)
    if name == "SA-11" then
      return {
        hasAttribute = function(_, attribute)
          return attribute == "SAM related"
        end,
      }
    end
    return getByName(name)
  end
  local event = kill("Zip")
  event.target.unitName = "SA-11"
  veafCampaignEconomy.onKill(event)
  Unit.getByName = getByName
  -- half at once, half at landing
  luaunit.assertEquals(veafCampaignEconomy.credits, 115)
  luaunit.assertEquals(veafCampaignEconomy.held["Zip's Hog"].amount, 15)
end

function TestCampaignShop:test_a_helicopter_pays_as_an_aeroplane()
  veafCampaignEconomy.onKill(kill("Zip", Unit.Category.HELICOPTER))
  luaunit.assertEquals(veafCampaignEconomy.credits, 125)
  luaunit.assertEquals(veafCampaignEconomy.held["Zip's Hog"].amount, 25)
end

--- A kill of a building of a zone, as veafEventHandler hands it: a static has no side it can read.
local function buildingKill(player, zoneName)
  veafCampaign.structureIndex["building of " .. zoneName] = { zone = veafCampaign.zones[zoneName], index = 1 }
  return {
    initiator = { unitName = "Zip's Hog", unitCoalition = BLUE },
    dcsInitiator = unitAt({ x = 90000 }, { player = player, side = BLUE }),
    target = { unitName = "building of " .. zoneName },
  }
end

function TestCampaignShop:test_a_building_of_an_enemy_zone_destroyed_by_a_player_pays()
  veafCampaignEconomy.onKill(buildingKill("Zip", "Senaki"))
  luaunit.assertEquals(veafCampaignEconomy.credits, 150)
  luaunit.assertEquals(veafCampaignEconomy.held["Zip's Hog"].amount, 50)
  luaunit.assertEquals(veafCampaignEconomy.pilots["Zip"].stats.Structure, 1)
  -- one of the players' own buildings, or one destroyed by the AI, pays nothing
  veafCampaignEconomy.onKill(buildingKill("Zip", "Kobuleti"))
  veafCampaignEconomy.onKill(buildingKill(nil, "Senaki"))
  luaunit.assertEquals(veafCampaignEconomy.credits, 150)
end

function TestCampaignShop:test_each_reward_is_a_setting()
  veafCampaign.data.dynamic.economy = { kill_air = 7, kill_sam = 8, kill_building = 9, landing_share = 0 }
  veafCampaignEconomy.onKill(kill("Zip", Unit.Category.AIRPLANE))
  veafCampaignEconomy.onKill(buildingKill("Zip", "Senaki"))
  luaunit.assertEquals(veafCampaignEconomy.credits, 116)
end

--- The CSAR module's registry and its delivery to the MASH, as CSAR.lua has them.
local function csarWithPilots(heliName, count)
  local rescued = {}
  local groups = {}
  for index = 1, count do
    groups["Downed " .. index] = { originalUnit = "x" .. index }
  end
  return {
    inTransitGroups = { [heliName] = groups },
    rescuePilots = function(heli)
      table.insert(rescued, heli)
      csar.inTransitGroups[heli:getName()] = nil
    end,
  },
    rescued
end

--- A helicopter as `csar.rescuePilots` is handed it.
local function heli(name, player, side)
  local unit = unitAt({ x = 0 }, { player = player, side = side or BLUE, category = Unit.Category.HELICOPTER })
  unit.getName = function()
    return name
  end
  return unit
end

function TestCampaignShop:test_a_rescue_pays_the_rescuing_pilot_per_pilot_delivered()
  local saved = csar
  local rescued
  csar, rescued = csarWithPilots("Zip's Huey", 2)
  veafCampaignEconomy.watchRescues()
  csar.rescuePilots(heli("Zip's Huey", "Zip"))
  -- the pilots are delivered as before, and the rescuer is paid in full: he is on the ground at the MASH
  luaunit.assertEquals(#rescued, 1)
  luaunit.assertEquals(veafCampaignEconomy.credits, 500)
  luaunit.assertEquals(veafCampaignEconomy.pilots["Zip"].reasons.rescue, 400)
  luaunit.assertEquals(#loggedLines("CREDITS Zip +400 (rescue)"), 1)
  -- a second call, nothing in transit any more, pays nothing; watching twice does not pay twice
  veafCampaignEconomy.watchRescues()
  csar.inTransitGroups["Zip's Huey"] = { ["Downed 3"] = {} }
  csar.rescuePilots(heli("Zip's Huey", "Zip"))
  luaunit.assertEquals(veafCampaignEconomy.credits, 700)
  csar.rescuePilots(heli("Zip's Huey", "Zip"))
  luaunit.assertEquals(veafCampaignEconomy.credits, 700)
  csar = saved
end

function TestCampaignShop:test_a_rescue_by_the_ai_or_the_enemy_pays_nothing()
  local saved = csar
  csar = csarWithPilots("AI Huey", 1)
  csar.inTransitGroups["Ivan's Mi-8"] = { ["Downed red"] = {} }
  veafCampaignEconomy.watchRescues()
  csar.rescuePilots(heli("AI Huey", nil))
  csar.rescuePilots(heli("Ivan's Mi-8", "Ivan", RED))
  luaunit.assertEquals(veafCampaignEconomy.credits, 100)
  csar = saved
end

function TestCampaignShop:test_no_csar_module_no_rescue_reward()
  local saved = csar
  csar = nil
  luaunit.assertFalse(veafCampaignEconomy.watchRescues())
  csar = saved
end

-- FIX-CAMPAIGN-ECONOMY-BALANCE 03: what the players earn and spend in an evening, by kind, to tune the prices
function TestCampaignShop:test_the_economy_summary_gives_what_was_earned_and_spent_by_kind()
  local getPlayers, getAirbase = coalition.getPlayers, Airbase.getByName
  coalition.getPlayers = function()
    return { "someone" }
  end
  dcs_mocks.currentTime = 1000
  veafCampaignEconomy.beat(1000) -- a player in a slot: the session's books open, at 100 credits
  luaunit.assertNotNil(veafCampaignEconomy.ledger)
  veafCampaignEconomy.onKill(kill("Zip", Unit.Category.AIRPLANE))
  Airbase.getByName = function()
    return airbaseOf(BLUE)
  end
  veafCampaignEconomy.onPilotEvent({
    type = { id = world.event.S_EVENT_LAND },
    initiator = { unitName = "Zip's Hog" },
    place = { unitName = "Kobuleti" },
  })
  Airbase.getByName = getAirbase
  veafCampaignEconomy.buy({ "illumination", "Senaki" })
  veafCampaignEconomy.buy({ "illumination", "Senaki" })
  coalition.getPlayers = function()
    return {}
  end
  dcs_mocks.currentTime = 1000 + 3 * 3600
  veafCampaignEconomy.beat(dcs_mocks.currentTime)
  coalition.getPlayers = getPlayers
  luaunit.assertEquals(#loggedLines("ECONOMY SUMMARY (nobody left in a slot): 180 min"), 1)
  luaunit.assertEquals(#loggedLines("ECONOMY SUMMARY blue credits: 100 at the start, 50 at the end"), 1)
  -- the kill counts once, both its parts under its own kind
  luaunit.assertEquals(#loggedLines("ECONOMY SUMMARY blue credits earned 50: kill_air 50 (x1)"), 1)
  luaunit.assertEquals(#loggedLines("ECONOMY SUMMARY blue credits spent 100: shop illumination 100 (x2)"), 1)
  -- closed until a player sits in a slot again
  luaunit.assertNil(veafCampaignEconomy.ledger)
  luaunit.assertFalse(veafCampaignEconomy.summarizeSession("again"))
end

function TestCampaignShop:test_no_economy_summary_when_nobody_played()
  veafCampaignEconomy.earn(200, "campaign.credits.capture", "Poti")
  veafCampaignEconomy.summarizeSession("the mission ends")
  luaunit.assertEquals(#loggedLines("ECONOMY SUMMARY"), 0)
  luaunit.assertEquals(#loggedLines("CREDITS SUMMARY (the mission ends): 200 earned"), 1)
end

function TestCampaignShop:test_the_mission_end_closes_the_books()
  veafCampaignEconomy.openLedger()
  luaunit.assertTrue(veafCampaignEconomy.charge(30, "Assault", "shop assault"))
  luaunit.assertTrue(veafCampaignEconomy.summarizeSession("the mission ends"))
  luaunit.assertEquals(#loggedLines("ECONOMY SUMMARY blue credits earned 0: nothing"), 1)
  luaunit.assertEquals(#loggedLines("ECONOMY SUMMARY blue credits spent 30: shop assault 30 (x1)"), 1)
end

function TestCampaignShop:test_credits_never_go_below_zero()
  veafCampaignEconomy.earn(-1000)
  luaunit.assertEquals(veafCampaignEconomy.credits, 0)
end

function TestCampaignShop:test_a_purchase_is_paid_and_takes_effect()
  luaunit.assertTrue(veafCampaignEconomy.buy({ "illumination", "Senaki" }))
  luaunit.assertEquals(self.effects, { { "illumination", 100000 } })
  luaunit.assertEquals(veafCampaignEconomy.credits, 50)
end

function TestCampaignShop:test_too_expensive_is_refused_and_free()
  luaunit.assertFalse(veafCampaignEconomy.buy({ "jtac", "Senaki" }))
  luaunit.assertEquals(veafCampaignEconomy.credits, 100)
  luaunit.assertEquals(#dcs_mocks.messagesContaining("costs 300"), 1)
end

function TestCampaignShop:test_a_zone_that_no_longer_suits_is_refused()
  luaunit.assertFalse(veafCampaignEconomy.buy({ "smoke", "Kobuleti" })) -- ours, smoke is for the enemy
  luaunit.assertEquals(veafCampaignEconomy.credits, 100)
end

function TestCampaignShop:test_an_effect_that_cannot_be_had_costs_nothing()
  veafCampaign.zones["Senaki"].entry.garrison = garrison("Senaki", { 1, 2, 3 })
  luaunit.assertFalse(veafCampaignEconomy.buy({ "smoke", "Senaki" }))
  luaunit.assertEquals(veafCampaignEconomy.credits, 100)
end

function TestCampaignShop:test_intel_reveals_the_zone()
  veafCampaignEconomy.earn(100) -- intel costs 150
  luaunit.assertTrue(veafCampaignEconomy.buy({ "intel", "Senaki" }))
  luaunit.assertTrue(veafCampaign.isRevealed(veafCampaign.zones["Senaki"]))
end

function TestCampaignShop:test_credits_survive_a_restart()
  veafCampaignEconomy.earn(250)
  local saved = veafCampaignEconomy.save()
  veafCampaignEconomy.credits = 0
  veafCampaignEconomy.load(saved)
  luaunit.assertEquals(veafCampaignEconomy.credits, 350)
end

-- ---------------------------------------------------------------------------
-- Zone upgrades (FEAT-CAMPAIGN-SHOP-UPGRADES 01)
-- ---------------------------------------------------------------------------
TestCampaignUpgrades = {}

--- The groups of veaf-units.yaml the upgrades are taken from, as `veafUnits.findGroup` hands them back.
local UPGRADE_GROUPS = {
  hawk = { "Hawk ln", "Hawk ln", "Hawk sr", "Hawk tr", "M 818" },
  nasams = { "NASAMS_LN_C", "NASAMS_Radar_MPQ64F1" },
  patriot = { "Patriot ln", "Patriot str" },
  avenger_squad = { "M1097 Avenger", "M 818" },
  iristslm = { "CHAP_IRISTSLM_STR", "CHAP_IRISTSLM_CP", "CHAP_IRISTSLM_LN", "CHAP_IRISTSLM_LN" },
  rapier_radar = { "rapier_fsa_blindfire_radar", "rapier_fsa_optical_tracker_unit", "rapier_fsa_launcher" },
}

local function processed(types, name)
  local group = { units = {}, groupName = name }
  for _, typeName in ipairs(types) do
    table.insert(group.units, { typeName = typeName })
  end
  return group
end

function TestCampaignUpgrades:setUp()
  setUpSuite(self)
  self.savedUpgrades = {
    findGroup = veafUnits.findGroup,
    processGroup = veafUnits.processGroup,
    infantry = veafCasMission.generateInfantryGroup,
    armor = veafCasMission.generateArmorPlatoon,
    placeGarrisonGroup = veafCampaign.placeGarrisonGroup,
    era = veaf.config.era,
  }
  local this = self
  self.found = {}
  veafUnits.findGroup = function(alias)
    table.insert(this.found, alias)
    return UPGRADE_GROUPS[alias] and processed(UPGRADE_GROUPS[alias], alias)
  end
  veafUnits.processGroup = function(definition)
    local types = {}
    for _, unit in ipairs(definition.units) do
      table.insert(types, unit.typeName or unit[1])
    end
    return processed(types, definition.groupName)
  end
  veafCasMission.generateInfantryGroup = function(name)
    return { units = { { "Soldier M4" }, { "Soldier M4" }, { "M 818" } }, groupName = name }
  end
  veafCasMission.generateArmorPlatoon = function(name)
    return { units = { { "M-1 Abrams" }, { "M-2 Bradley" } }, groupName = name }
  end
  veafCampaign.placeGarrisonGroup = function(definition, center, _, units)
    for index, unit in ipairs(definition.units) do
      table.insert(units, { typeName = unit.typeName, spawnPoint = { x = center.x + 30 * index, y = 0, z = center.z + 40 }, hdg = 0 })
    end
  end
  -- the groups are counted as they were drawn: no vehicle drives about the zone in this suite
  start({ economy = { start_credits = 100000 }, air = {}, garrison = { behaviour = "static" } })
end

function TestCampaignUpgrades:tearDown()
  local s = self.savedUpgrades
  veafUnits.findGroup, veafUnits.processGroup = s.findGroup, s.processGroup
  veafCasMission.generateInfantryGroup, veafCasMission.generateArmorPlatoon = s.infantry, s.armor
  veafCampaign.placeGarrisonGroup, veaf.config.era = s.placeGarrisonGroup, s.era
  tearDownSuite(self)
end

local function upgradeGroupNamed(zone, name)
  for _, group in ipairs(zone.entry.garrison) do
    if group.name == name then
      return group
    end
  end
  return nil
end

function TestCampaignUpgrades:test_a_bought_battery_joins_the_zone_s_garrison_at_its_spawn_price()
  local kobuleti = veafCampaign.zones["Kobuleti"]
  local price = veafCampaign.unitsPrice(UPGRADE_GROUPS.hawk) * 6 -- economy.credits_per_point
  luaunit.assertEquals(veafCampaignEconomy.upgradePrice("hawk"), price)
  luaunit.assertTrue(veafCampaignEconomy.buyUpgrade({ "hawk", "Kobuleti" }))
  luaunit.assertEquals(veafCampaignEconomy.credits, 100000 - price)
  local group = upgradeGroupNamed(kobuleti, "Kobuleti upgrade 1 hawk")
  luaunit.assertNotNil(group)
  luaunit.assertEquals(group.upgrade, "hawk")
  luaunit.assertEquals(#group.units, 5)
  luaunit.assertEquals(group.units[1].type, "Hawk ln")
  luaunit.assertEquals(#dcs_mocks.messagesContaining("Hawk battery"), 1)
end

-- FEAT-CAMPAIGN-REX-FEEDBACK-2026-12-12 01: a refused upgrade is logged as well as told
function TestCampaignUpgrades:test_a_refused_upgrade_is_logged_with_its_reason()
  veafCampaignEconomy.credits = 0
  luaunit.assertFalse(veafCampaignEconomy.buyUpgrade({ "hawk", "Kobuleti" }))
  luaunit.assertEquals(#dcs_mocks.findLog("refused upgrade %[hawk%] for %[Kobuleti%]: costs %d+, 0 credits left"), 1)
end

function TestCampaignUpgrades:test_the_battery_is_in_the_world_at_once_when_its_zone_is_awake_in_its_record_when_asleep()
  local kobuleti = veafCampaign.zones["Kobuleti"]
  kobuleti:sleep("test")
  dcs_mocks.groupsAdded = {}
  veafCampaignEconomy.buyUpgrade({ "hawk", "Kobuleti" })
  luaunit.assertEquals(#dcs_mocks.groupsAdded, 0, "asleep: recorded only")
  kobuleti:wake()
  while kobuleti.wakeQueue do
    kobuleti:continueSpawning()
  end
  local names = {}
  for _, call in ipairs(dcs_mocks.groupsAdded) do
    table.insert(names, call.group.name)
  end
  luaunit.assertEquals(names, { "Kobuleti garrison", "Kobuleti upgrade 1 hawk" }, "it wakes with the zone")
  dcs_mocks.groupsAdded = {}
  veafCampaignEconomy.buyUpgrade({ "gepard", "Kobuleti" })
  luaunit.assertEquals(#dcs_mocks.groupsAdded, 1, "awake: in the world at once")
  luaunit.assertEquals(dcs_mocks.groupsAdded[1].group.name, "Kobuleti upgrade 2 gepard")
  luaunit.assertEquals(#dcs_mocks.groupsAdded[1].group.units, 4)
end

function TestCampaignUpgrades:test_the_battery_is_saved_reinforced_and_lost_with_the_zone()
  local kobuleti = veafCampaign.zones["Kobuleti"]
  veafCampaignEconomy.buyUpgrade({ "nasams", "Kobuleti" })
  local saved = veafCampaign.stateTable().zones["Kobuleti"].garrison
  luaunit.assertEquals(saved[#saved].name, "Kobuleti upgrade 1 nasams")
  -- reinforced at its spawn price, as the rest of the garrison
  kobuleti.entry.garrison[1].units[1].alive = true
  local group = upgradeGroupNamed(kobuleti, "Kobuleti upgrade 1 nasams")
  group.units[1].alive = false
  luaunit.assertTrue(kobuleti:reinforce())
  luaunit.assertTrue(group.units[1].alive)
  -- lost with the zone
  kobuleti:becomeNeutral()
  luaunit.assertEquals(#kobuleti:upgrades(), 0)
end

function TestCampaignUpgrades:test_a_third_upgrade_on_a_zone_is_refused_and_free()
  luaunit.assertTrue(veafCampaignEconomy.buyUpgrade({ "infantry", "Kobuleti" }))
  luaunit.assertTrue(veafCampaignEconomy.buyUpgrade({ "armor", "Kobuleti" }))
  local credits = veafCampaignEconomy.credits
  luaunit.assertFalse(veafCampaignEconomy.buyUpgrade({ "avenger", "Kobuleti" }))
  luaunit.assertEquals(veafCampaignEconomy.credits, credits)
  luaunit.assertEquals(#veafCampaign.zones["Kobuleti"]:upgrades(), 2)
  luaunit.assertEquals(#dcs_mocks.messagesContaining("already holds its 2 bought upgrades"), 1)
end

function TestCampaignUpgrades:test_the_limit_per_zone_is_a_setting()
  veafCampaign.data.dynamic.economy.upgrades_per_zone = 1
  luaunit.assertTrue(veafCampaignEconomy.buyUpgrade({ "infantry", "Kobuleti" }))
  luaunit.assertFalse(veafCampaignEconomy.buyUpgrade({ "armor", "Kobuleti" }))
end

function TestCampaignUpgrades:test_a_second_patriot_on_a_zone_is_refused()
  veafCampaign.data.dynamic.economy.upgrades_per_zone = 3
  luaunit.assertTrue(veafCampaignEconomy.buyUpgrade({ "patriot", "Kobuleti" }))
  local credits = veafCampaignEconomy.credits
  luaunit.assertFalse(veafCampaignEconomy.buyUpgrade({ "patriot", "Kobuleti" }))
  luaunit.assertEquals(veafCampaignEconomy.credits, credits)
  luaunit.assertEquals(#dcs_mocks.messagesContaining("one per zone"), 1)
  luaunit.assertTrue(veafCampaignEconomy.buyUpgrade({ "hawk", "Kobuleti" }), "another upgrade still fits")
end

function TestCampaignUpgrades:test_an_upgrade_is_for_the_players_zones_only()
  luaunit.assertFalse(veafCampaignEconomy.buyUpgrade({ "hawk", "Senaki" }))
  luaunit.assertFalse(veafCampaignEconomy.buyUpgrade({ "hawk", "Poti" }))
  luaunit.assertEquals(veafCampaignEconomy.credits, 100000)
end

function TestCampaignUpgrades:test_too_expensive_is_refused_and_free()
  veafCampaignEconomy.credits = 10
  luaunit.assertFalse(veafCampaignEconomy.buyUpgrade({ "hawk", "Kobuleti" }))
  luaunit.assertEquals(veafCampaignEconomy.credits, 10)
  luaunit.assertEquals(#veafCampaign.zones["Kobuleti"]:upgrades(), 0)
end

function TestCampaignUpgrades:test_a_group_that_cannot_be_placed_costs_nothing()
  veafCampaign.placeGarrisonGroup = function() end
  luaunit.assertFalse(veafCampaignEconomy.buyUpgrade({ "hawk", "Kobuleti" }))
  luaunit.assertEquals(veafCampaignEconomy.credits, 100000)
  luaunit.assertEquals(#dcs_mocks.messagesContaining("no room for it"), 1)
end

function TestCampaignUpgrades:test_the_price_shown_is_the_group_placed_and_economy_prices_wins()
  -- drawn once: the menu's price and the purchase place the same units
  veafCampaignEconomy.upgradePrice("hawk")
  veafCampaignEconomy.buyUpgrade({ "hawk", "Kobuleti" })
  local hawks = 0
  for _, alias in ipairs(self.found) do
    hawks = hawks + (alias == "hawk" and 1 or 0)
  end
  luaunit.assertEquals(hawks, 1)
  veafCampaign.data.dynamic.economy.prices = { hawk = 2000 }
  luaunit.assertEquals(veafCampaignEconomy.upgradePrice("hawk"), 2000)
end

-- FIX-CAMPAIGN-ECONOMY-BALANCE 05: one rule, the spawn price; ticket 02's hand prices are gone
function TestCampaignUpgrades:test_the_nasams_and_the_patriot_cost_their_units_spawn_price()
  local nasams = veafCampaign.unitsPrice(UPGRADE_GROUPS.nasams) * 6 -- economy.credits_per_point
  local patriot = veafCampaign.unitsPrice(UPGRADE_GROUPS.patriot) * 6
  luaunit.assertEquals(veafCampaignEconomy.upgradePrice("nasams"), nasams)
  luaunit.assertEquals(veafCampaignEconomy.upgradePrice("patriot"), patriot)
  luaunit.assertTrue(veafCampaignEconomy.buyUpgrade({ "patriot", "Kobuleti" }))
  luaunit.assertEquals(veafCampaignEconomy.credits, 100000 - patriot)
  for _, upgrade in ipairs(veafCampaignEconomy.UPGRADES) do
    luaunit.assertNil(upgrade.price, upgrade.id)
  end
  -- a campaign's economy.prices still wins
  veafCampaign.data.dynamic.economy.prices = { nasams = 1500 }
  luaunit.assertEquals(veafCampaignEconomy.upgradePrice("nasams"), 1500)
end

-- FEAT-CAMPAIGN-AIR-DEFENCE-VARIETY 03
function TestCampaignUpgrades:test_the_iris_t_and_the_rapier_cost_their_units_spawn_price_and_are_placed()
  local iris = veafCampaign.unitsPrice(UPGRADE_GROUPS.iristslm) * 6 -- economy.credits_per_point
  local rapier = veafCampaign.unitsPrice(UPGRADE_GROUPS.rapier_radar) * 6
  luaunit.assertEquals(veafCampaignEconomy.upgradePrice("iristslm"), iris)
  luaunit.assertEquals(veafCampaignEconomy.upgradePrice("rapier"), rapier)
  luaunit.assertTrue(veafCampaignEconomy.buyUpgrade({ "iristslm", "Kobuleti" }))
  luaunit.assertTrue(veafCampaignEconomy.buyUpgrade({ "rapier", "Kobuleti" }))
  luaunit.assertEquals(veafCampaignEconomy.credits, 100000 - iris - rapier)
  local kobuleti = veafCampaign.zones["Kobuleti"]
  luaunit.assertNotNil(upgradeGroupNamed(kobuleti, "Kobuleti upgrade 1 iristslm"))
  luaunit.assertNotNil(upgradeGroupNamed(kobuleti, "Kobuleti upgrade 2 rapier"))
end

function TestCampaignUpgrades:test_the_upgrades_offered_follow_the_era()
  local function ids()
    local list = {}
    for _, upgrade in ipairs(veafCampaignEconomy.availableUpgrades()) do
      table.insert(list, upgrade.id)
    end
    return list
  end
  veaf.config.era = veaf.ERA.MODERN
  luaunit.assertEquals(ids(), { "hawk", "nasams", "iristslm", "patriot", "avenger", "rapier", "gepard", "infantry", "armor" })
  veaf.config.era = veaf.ERA.COLD_WAR
  luaunit.assertEquals(ids(), { "hawk", "rapier", "gepard", "infantry", "armor" })
  veaf.config.era = veaf.ERA.WW2
  luaunit.assertEquals(ids(), { "infantry", "armor" })
end

-- ---------------------------------------------------------------------------
-- CAS and SEAD flights (FEAT-CAMPAIGN-SHOP-UPGRADES 02)
-- ---------------------------------------------------------------------------
TestCampaignShopFlights = { setUp = setUpSuite, tearDown = tearDownSuite }

local function startWithFlights()
  start({
    economy = { start_credits = 2000 },
    air = { red = { cap = AIRCRAFT }, blue = { cap = AIRCRAFT, cas = AIRCRAFT, sead = AIRCRAFT } },
  })
end

function TestCampaignShopFlights:test_a_cas_bought_takes_off_from_our_airfield_and_strikes_the_zone()
  startWithFlights()
  luaunit.assertTrue(veafCampaignEconomy.buy({ "cas", "Senaki" }))
  luaunit.assertEquals(veafCampaignEconomy.credits, 1500)
  local flight = self.flights[1]
  luaunit.assertEquals(flight.role, "campaign_strike")
  luaunit.assertEquals(flight.params.task, "CAS")
  luaunit.assertEquals(flight.params.target.x, 100000)
  luaunit.assertEquals(flight.params.targetTypes, { "Ground Units" })
  luaunit.assertEquals(flight.params.airdromeId, 24) -- Kobuleti
  luaunit.assertStrContains(flight.group.name, "blue cas Kobuleti")
  luaunit.assertEquals(#dcs_mocks.messagesContaining("CAS flight: leaving Kobuleti for Senaki"), 1)
end

function TestCampaignShopFlights:test_a_sead_bought_engages_the_zone_s_air_defence()
  startWithFlights()
  luaunit.assertTrue(veafCampaignEconomy.buy({ "sead", "Senaki" }))
  luaunit.assertEquals(veafCampaignEconomy.credits, 1400)
  luaunit.assertEquals(self.flights[1].params.task, "SEAD")
  luaunit.assertEquals(self.flights[1].params.targetTypes, { "Air Defence" })
end

function TestCampaignShopFlights:test_one_flight_of_each_kind_in_the_air_at_a_time()
  startWithFlights()
  luaunit.assertTrue(veafCampaignEconomy.buy({ "sead", "Senaki" }))
  luaunit.assertFalse(veafCampaignEconomy.buy({ "sead", "Zugdidi" }))
  luaunit.assertEquals(veafCampaignEconomy.credits, 1400, "refused, nothing charged")
  luaunit.assertEquals(#dcs_mocks.messagesContaining("already in the air"), 1)
  luaunit.assertTrue(veafCampaignEconomy.buy({ "cas", "Zugdidi" }), "the other kind is free")
  -- the SEAD down, another one may go (once past the grace a flight just spawned is given to appear)
  dcs_mocks.removeGroup(self.flights[1].group.name)
  dcs_mocks.advanceTime(veafCampaignOps.FLIGHT_GRACE)
  luaunit.assertTrue(veafCampaignEconomy.buy({ "sead", "Zugdidi" }))
end

function TestCampaignShopFlights:test_no_airfield_to_leave_from_is_refused_and_free()
  local campaignData = data({ economy = { start_credits = 2000 }, air = { blue = { cas = AIRCRAFT } } })
  campaignData.zones[1].airbase = nil
  veafCampaign.data = campaignData
  veafCampaign.initialize()
  luaunit.assertFalse(veafCampaignEconomy.buy({ "cas", "Senaki" }))
  luaunit.assertEquals(veafCampaignEconomy.credits, 2000)
  luaunit.assertEquals(#self.flights, 0)
end

function TestCampaignShopFlights:test_a_flight_is_for_an_enemy_zone_only()
  startWithFlights()
  luaunit.assertFalse(veafCampaignEconomy.buy({ "cas", "Kobuleti" }))
  luaunit.assertFalse(veafCampaignEconomy.buy({ "sead", "Poti" }))
  luaunit.assertEquals(#self.flights, 0)
end

-- ---------------------------------------------------------------------------
-- Task board
-- ---------------------------------------------------------------------------
TestCampaignTasks = { setUp = setUpSuite, tearDown = tearDownSuite }

function TestCampaignTasks:test_the_board_is_drawn_from_the_situation()
  start({ air = {} })
  veafCampaign.zones["Kobuleti"].entry.garrison = garrison("Kobuleti", { 1 })
  veafCampaignEconomy.refreshTasks()
  local kinds = {}
  for _, task in ipairs(veafCampaignEconomy.tasks) do
    table.insert(kinds, task.kind .. ":" .. tostring(task.zone))
  end
  -- blue borders no enemy zone yet: capture Poti, resupply Kobuleti, air superiority
  luaunit.assertEquals(kinds, { "capture:Poti", "resupply:Kobuleti", "air:nil" })
end

-- FEAT-CAMPAIGN-SUPPLY-STAGING 06: a "resupply" task for a building past its delay, none before; done once rebuilt
function TestCampaignTasks:test_a_resupply_task_is_posted_for_a_building_past_its_delay_only()
  start({ air = {} })
  veafCampaign.zones["Poti"].entry.owner = "blue"
  local kobuleti = veafCampaign.zones["Kobuleti"]
  kobuleti.entry.kind = "factory"
  kobuleti:drawStructures()
  kobuleti:onStructureLost(1)
  kobuleti.lastLossAt = nil
  kobuleti:followFactory(1799)
  luaunit.assertFalse(kobuleti:garrisonDamaged())
  local function resupplies()
    local zones = {}
    for _, candidate in ipairs(veafCampaignEconomy.candidateTasks()) do
      if candidate.kind == "resupply" then
        table.insert(zones, candidate.zone)
      end
    end
    return zones
  end
  luaunit.assertEquals(resupplies(), {}, "still inside its delay")
  kobuleti:followFactory(1)
  luaunit.assertEquals(resupplies(), { "Kobuleti" })
  veafCampaignEconomy.post({ kind = "resupply", zone = "Kobuleti" })
  luaunit.assertNil(veafCampaignEconomy.taskState(veafCampaignEconomy.tasks[1]))
  luaunit.assertTrue(kobuleti:repairStructure())
  luaunit.assertEquals(veafCampaignEconomy.taskState(veafCampaignEconomy.tasks[1]), "done")
end

function TestCampaignTasks:test_a_task_done_pays_and_frees_its_place()
  start({ air = {}, economy = { start_credits = 0 } })
  veafCampaignEconomy.refreshTasks()
  veafCampaign.zones["Poti"].entry.owner = "blue"
  veafCampaignEconomy.checkTasks()
  luaunit.assertEquals(veafCampaignEconomy.credits, 300)
  luaunit.assertEquals(#veafCampaignEconomy.tasks, 1) -- air superiority stays
  veafCampaignEconomy.refreshTasks()
  -- Poti is ours now: blue borders Senaki, and the attack comes up
  luaunit.assertEquals(veafCampaignEconomy.tasks[2].kind, "attack")
  luaunit.assertEquals(veafCampaignEconomy.tasks[2].zone, "Senaki")
end

function TestCampaignTasks:test_a_capture_lost_to_the_enemy_is_withdrawn_without_reward()
  start({ air = {}, economy = { start_credits = 0 } })
  veafCampaignEconomy.refreshTasks()
  veafCampaign.zones["Poti"].entry.owner = "red"
  veafCampaignEconomy.checkTasks()
  luaunit.assertEquals(veafCampaignEconomy.credits, 0)
  luaunit.assertEquals(#dcs_mocks.messagesContaining("Task withdrawn"), 1)
end

function TestCampaignTasks:test_air_superiority_counts_aircraft_shot_down()
  start({ air = {}, economy = { start_credits = 0 }, tasks = { air_kills = 2 } })
  veafCampaignEconomy.refreshTasks()
  veafCampaignEconomy.onKill(kill("Zip", Unit.Category.AIRPLANE))
  veafCampaignEconomy.checkTasks()
  luaunit.assertEquals(#veafCampaignEconomy.tasks, 2)
  veafCampaignEconomy.onKill(kill("Zip", Unit.Category.AIRPLANE))
  veafCampaignEconomy.checkTasks()
  luaunit.assertEquals(#veafCampaignEconomy.tasks, 1)
  luaunit.assertEquals(veafCampaignEconomy.credits, 50 + 200) -- half of each kill, the rest held until landing
end

-- ---------------------------------------------------------------------------
-- Intelligence
-- ---------------------------------------------------------------------------
TestCampaignIntel = { setUp = setUpSuite, tearDown = tearDownSuite }

function TestCampaignIntel:test_an_enemy_zone_is_hidden_from_the_players_only()
  start({ air = {} })
  local senaki = veafCampaign.zones["Senaki"]
  luaunit.assertEquals(senaki:labelFor("blue"), "Senaki — strength unknown")
  luaunit.assertEquals(senaki:labelFor("red"), "Senaki — 100%")
  luaunit.assertEquals(veafCampaign.zones["Kobuleti"]:labelFor("blue"), "Kobuleti — 100%")
end

function TestCampaignIntel:test_hiding_can_be_turned_off()
  start({ air = {}, intel = { hidden = false } })
  luaunit.assertEquals(veafCampaign.zones["Senaki"]:labelFor("blue"), "Senaki — 100%")
end

function TestCampaignIntel:test_a_reveal_lasts_its_time()
  start({ air = {} })
  local senaki = veafCampaign.zones["Senaki"]
  dcs_mocks.currentTime = 100
  veafCampaignEconomy.reveal(senaki, 600, "purchase")
  luaunit.assertEquals(senaki:labelFor("blue"), "Senaki — 100%")
  dcs_mocks.currentTime = 701
  luaunit.assertEquals(senaki:labelFor("blue"), "Senaki — strength unknown")
end

function TestCampaignIntel:test_a_low_overflight_of_an_awake_zone_reveals_it()
  start({ air = {} })
  local senaki = veafCampaign.zones["Senaki"]
  senaki.awake = true
  coalition.getPlayers = function(side)
    return side == BLUE and { unitAt({ x = 100500, y = 2000 }) } or {}
  end
  veafCampaignEconomy.checkOverflights()
  luaunit.assertFalse(veafCampaign.isRevealed(senaki)) -- too high
  coalition.getPlayers = function(side)
    return side == BLUE and { unitAt({ x = 100500, y = 300 }) } or {}
  end
  veafCampaignEconomy.checkOverflights()
  luaunit.assertTrue(veafCampaign.isRevealed(senaki))
end

--- FEAT-CAMPAIGN-SITAC-ENEMY-VISIBILITY: bought intelligence and a spy inform, a low pass and a JTAC detect.
function TestCampaignIntel:test_bought_intelligence_informs_without_detecting()
  start({ air = {} })
  local senaki = veafCampaign.zones["Senaki"]
  dcs_mocks.currentTime = 100
  veafCampaignEconomy.reveal(senaki, 600, "purchase")
  luaunit.assertTrue(veafCampaign.isRevealed(senaki))
  luaunit.assertFalse(veafCampaign.isDetected(senaki))
  luaunit.assertEquals(veafCampaign.intelOf(senaki), { level = "informed", seconds = 600 })
end

function TestCampaignIntel:test_a_jtac_detects_and_informs()
  start({ air = {} })
  local senaki = veafCampaign.zones["Senaki"]
  dcs_mocks.currentTime = 100
  veafCampaignEconomy.reveal(senaki, 300, "jtac")
  luaunit.assertTrue(veafCampaign.isRevealed(senaki))
  luaunit.assertTrue(veafCampaign.isDetected(senaki))
  luaunit.assertEquals(veafCampaign.intelOf(senaki), { level = "detected", seconds = 300 })
  -- bought intelligence lasting longer: detected for the JTAC's time, then informed
  veafCampaignEconomy.reveal(senaki, 900, "purchase")
  dcs_mocks.currentTime = 500
  luaunit.assertEquals(veafCampaign.intelOf(senaki), { level = "informed", seconds = 500 })
  dcs_mocks.currentTime = 1001
  luaunit.assertNil(veafCampaign.intelOf(senaki))
end

function TestCampaignIntel:test_a_low_overflight_of_an_informed_zone_detects_it()
  start({ air = {} })
  local senaki = veafCampaign.zones["Senaki"]
  senaki.awake = true
  veafCampaignEconomy.reveal(senaki, 600, "spy")
  luaunit.assertFalse(veafCampaign.isDetected(senaki))
  coalition.getPlayers = function(side)
    return side == BLUE and { unitAt({ x = 100500, y = 300 }) } or {}
  end
  local reveals = veafCampaignEconomy.counters.reveals
  veafCampaignEconomy.checkOverflights()
  luaunit.assertTrue(veafCampaign.isDetected(senaki))
  -- the garrison was already known: the message says what is new, its units spotted, and the zone counts once
  luaunit.assertEquals(#dcs_mocks.messagesContaining("garrison is known"), 1)
  luaunit.assertEquals(#dcs_mocks.messagesContaining("units are spotted (overflight)"), 1)
  luaunit.assertEquals(veafCampaignEconomy.counters.reveals, reveals)
end

function TestCampaignIntel:test_a_first_detection_says_the_garrison_is_known_and_counts_once()
  start({ air = {} })
  local senaki = veafCampaign.zones["Senaki"]
  local reveals = veafCampaignEconomy.counters.reveals
  veafCampaignEconomy.reveal(senaki, 600, "jtac")
  luaunit.assertEquals(#dcs_mocks.messagesContaining("garrison is known"), 1)
  luaunit.assertEquals(#dcs_mocks.messagesContaining("units are spotted"), 0)
  luaunit.assertEquals(veafCampaignEconomy.counters.reveals, reveals + 1)
end

function TestCampaignIntel:test_a_detection_survives_a_restart_with_the_time_it_had_left()
  start({ air = {} })
  dcs_mocks.currentTime = 100
  veafCampaignEconomy.reveal(veafCampaign.zones["Senaki"], 600, "overflight")
  dcs_mocks.currentTime = 400
  local saved = veafCampaignEconomy.save()
  luaunit.assertEquals(saved.detected, { Senaki = 300 })
  dcs_mocks.currentTime = 0
  veafCampaign.zones["Senaki"].detectedUntil = nil
  veafCampaignEconomy.load(saved)
  luaunit.assertEquals(veafCampaign.zones["Senaki"].detectedUntil, 300)
end

function TestCampaignIntel:test_the_composition_lists_air_defence_first()
  start({ air = {} })
  local senaki = veafCampaign.zones["Senaki"]
  senaki.entry.garrison = garrison("Senaki", { 3 }, { "T-72B", "Avenger", "T-72B" })
  local savedCategory = veafCampaign.reserveCategory
  veafCampaign.reserveCategory = function(typeName)
    return typeName == "Avenger" and "air_defense" or "armor"
  end
  luaunit.assertEquals(veafCampaignEconomy.compositionText(senaki), "Senaki — garrison at 67%:\n- Avenger x1\n- T-72B x1")
  veafCampaign.reserveCategory = savedCategory
end

function TestCampaignIntel:test_a_spy_team_walks_to_the_nearest_enemy_zone_and_reveals_it()
  start({ air = {}, intel = { spy_range = 5000 } })
  local position = { x = 96000 }
  local tasks = {}
  dcs_mocks.addGroup("Spy-3", {
    getUnits = function()
      return { unitAt(position) }
    end,
    getController = function()
      return {
        setTask = function(_, task)
          table.insert(tasks, task)
        end,
      }
    end,
  })
  CTLDTroopManager = {
    getInstance = function()
      return { _droppedGroups = { [BLUE] = { "Spy-3" } }, _droppedTemplates = { ["Spy-3"] = { key = "spy", name = "Spy" } } }
    end,
  }
  veafCampaignEconomy.followSpies()
  luaunit.assertEquals(#tasks, 1)
  luaunit.assertEquals(tasks[1].params.route.points[2].x, 100000)
  luaunit.assertFalse(veafCampaign.isRevealed(veafCampaign.zones["Senaki"]))
  position.x = 99500
  veafCampaignEconomy.followSpies()
  luaunit.assertTrue(veafCampaign.isRevealed(veafCampaign.zones["Senaki"]))
end

function TestCampaignIntel:test_a_spy_team_with_no_enemy_zone_in_range_stays()
  start({ air = {}, intel = { spy_range = 5000 } })
  dcs_mocks.addGroup("Spy-4", {
    getUnits = function()
      return { unitAt({ x = 20000 }) }
    end,
  })
  CTLDTroopManager = {
    getInstance = function()
      return { _droppedGroups = { [BLUE] = { "Spy-4" } }, _droppedTemplates = { ["Spy-4"] = { key = "spy", name = "Spy" } } }
    end,
  }
  veafCampaignEconomy.followSpies()
  luaunit.assertEquals(#dcs_mocks.messagesContaining("no enemy zone within 5 km"), 1)
end

function TestCampaignIntel:test_a_reveal_survives_a_restart_with_the_time_it_had_left()
  start({ air = {} })
  dcs_mocks.currentTime = 100
  veafCampaignEconomy.reveal(veafCampaign.zones["Senaki"], 600, "purchase")
  dcs_mocks.currentTime = 400
  local saved = veafCampaignEconomy.save()
  luaunit.assertEquals(saved.revealed, { Senaki = 300 })
  dcs_mocks.currentTime = 0
  veafCampaign.zones["Senaki"].revealedUntil = nil
  veafCampaignEconomy.load(saved)
  luaunit.assertEquals(veafCampaign.zones["Senaki"].revealedUntil, 300)
end

-- ---------------------------------------------------------------------------
-- Enemy convoys: the overflight and the Tasks menu (FEAT-CAMPAIGN-CONVOY-OVERFLIGHT)
-- ---------------------------------------------------------------------------
TestCampaignConvoyOverflight = {}

local CONVOY = "Senaki - Kobuleti assault"

function TestCampaignConvoyOverflight:setUp()
  setUpSuite(self)
  self.savedMission, self.savedScan, self.savedCategory = env.mission, veafLive.radarScan, veafCampaign.reserveCategory
  self.savedHeight, self.savedLatLon, self.savedLo = land.getHeight, coord.LOtoLL, coord.LLtoLO
  -- x is the north, z the east: the bearing from the bullseye is corrected to the true north
  coord.LOtoLL = function(point)
    return point.x / 100000, point.z / 100000, 0
  end
  coord.LLtoLO = function(lat, lon)
    return { x = lat * 100000, y = 0, z = lon * 100000 }
  end
  self.radar = {}
  veafLive.radarScan = function()
    return self.radar, 1
  end
end

function TestCampaignConvoyOverflight:tearDown()
  env.mission, veafLive.radarScan, veafCampaign.reserveCategory = self.savedMission, self.savedScan, self.savedCategory
  land.getHeight, coord.LOtoLL, coord.LLtoLO = self.savedHeight, self.savedLatLon, self.savedLo
  veafCampaign.convoys, veafCampaign.radarDetection = {}, nil
  tearDownSuite(self)
end

--- A convoy on the road with a vehicle at each `x`, of the type given (a T-72B by default); 1000 s into the mission.
local function convoyAt(xs, options)
  options = options or {}
  local vehicles = {}
  for index, x in ipairs(xs) do
    local vehicle = unitAt({ x = x })
    vehicle.x = x
    vehicle.getPoint = function()
      return { x = vehicle.x, y = 0, z = 0 }
    end
    vehicle.getTypeName = function()
      return options.types and options.types[index] or "T-72B"
    end
    local name = (options.name or CONVOY) .. " #" .. index
    vehicle.getName = function()
      return name
    end
    table.insert(vehicles, vehicle)
  end
  dcs_mocks.addGroup(options.name or CONVOY, {
    getUnits = function()
      return vehicles
    end,
  })
  local record = {
    name = options.name or CONVOY,
    side = options.side or "red",
    from = options.from or "Senaki",
    to = options.to or "Kobuleti",
    kind = options.kind,
    reported = options.reported ~= false,
    axisFrom = { x = 100000, y = 0, z = 0 },
    axisTo = { x = 0, y = 0, z = 0 },
    intelAt = 0,
    lastDistance = 23400,
  }
  table.insert(veafCampaign.convoys, record)
  return record, vehicles
end

--- One check with a blue aircraft there, at this mission time.
local function pass(time, x, y, z)
  dcs_mocks.currentTime = time
  coalition.getPlayers = function(side)
    if side ~= BLUE then
      return {}
    end
    local unit = unitAt({ x = x, y = y, z = z }, { inAir = true, player = "Zip" })
    unit.getName = function()
      return "Hornet 1"
    end
    return { unit }
  end
  veafCampaignEconomy.checkOverflights()
end

--- The `detected` of each convoy vehicle the web map reads, by unit name.
local function vehiclesDetected()
  local found = {}
  for _, ref in ipairs(veafCampaign.sitacUnitRefs(true)) do
    if ref.kind == "convoy" then
      found[ref.name] = ref.detected
    end
  end
  return found
end

local function spotted()
  return #dcs_mocks.messagesContaining("vehicles are spotted")
end

local function tasksText()
  dcs_mocks.messages = {}
  veafCampaignEconomy.reportTasks()
  luaunit.assertEquals(#dcs_mocks.messages, 1)
  return dcs_mocks.messages[1].text
end

function TestCampaignConvoyOverflight:test_a_low_pass_within_range_detects_every_vehicle()
  start({ air = {} })
  -- the nearest vehicle counts, not the centre (54500) nor the axis
  local record = convoyAt({ 50000, 59000 })
  pass(1000, 47500, 300)
  luaunit.assertTrue(veafCampaign.isDetected(record))
  luaunit.assertEquals(vehiclesDetected(), { [CONVOY .. " #1"] = true, [CONVOY .. " #2"] = true })
  luaunit.assertEquals(spotted(), 1)
  luaunit.assertEquals(#dcs_mocks.messagesContaining("from Senaki to Kobuleti"), 1)
end

function TestCampaignConvoyOverflight:test_outside_the_range_detects_nothing()
  start({ air = {} })
  local record = convoyAt({ 50000 })
  pass(1000, 46900, 300)
  luaunit.assertFalse(veafCampaign.isDetected(record))
  luaunit.assertEquals(vehiclesDetected(), { [CONVOY .. " #1"] = false })
  luaunit.assertEquals(spotted(), 0)
end

function TestCampaignConvoyOverflight:test_the_ceiling_is_above_the_ground()
  start({ air = {} })
  local record = convoyAt({ 50000 })
  pass(1000, 50000, 1600)
  luaunit.assertFalse(veafCampaign.isDetected(record), "1600 m above the ground")
  land.getHeight = function()
    return 1000
  end
  pass(2000, 50000, 2400)
  luaunit.assertTrue(veafCampaign.isDetected(record), "2400 m above the sea, 1400 m above the ground")
end

function TestCampaignConvoyOverflight:test_the_settings_replace_the_range_and_the_time()
  start({ air = {}, intel = { convoy_range = 1000, convoy_seconds = 60 } })
  local record = convoyAt({ 50000 })
  pass(1000, 48000, 300)
  luaunit.assertFalse(veafCampaign.isDetected(record))
  pass(2000, 49500, 300)
  luaunit.assertEquals(record.detectedUntil, 2060)
end

function TestCampaignConvoyOverflight:test_ten_minutes_after_the_last_pass_the_radar_rule_alone_applies()
  start({ air = {} })
  convoyAt({ 50000, 50100 })
  pass(1000, 50000, 300)
  dcs_mocks.currentTime = 1599
  luaunit.assertTrue(vehiclesDetected()[CONVOY .. " #2"])
  -- past the radar pass read above, which stands for ten seconds
  dcs_mocks.currentTime = 1610
  self.radar = { [CONVOY .. " #1"] = true }
  luaunit.assertEquals(vehiclesDetected(), { [CONVOY .. " #1"] = true, [CONVOY .. " #2"] = false })
end

function TestCampaignConvoyOverflight:test_a_second_pass_extends_the_time_without_a_second_message()
  start({ air = {} })
  local record = convoyAt({ 50000 })
  pass(1000, 50000, 300)
  pass(1300, 50000, 300)
  luaunit.assertEquals(record.detectedUntil, 1900)
  luaunit.assertEquals(spotted(), 1)
  -- lost, then found again: that is news
  pass(2500, 50000, 300)
  luaunit.assertEquals(spotted(), 2)
end

function TestCampaignConvoyOverflight:test_a_fast_pass_between_two_checks_is_seen()
  start({ air = {} })
  local record = convoyAt({ 50000 })
  -- 300 m/s, 2.5 km abeam: 4 km away at each check, 2.5 km at the nearest
  pass(1000, 48500, 300, 2500 + 1300)
  luaunit.assertFalse(veafCampaign.isDetected(record))
  pass(1000, 46800, 300, 2500)
  luaunit.assertFalse(veafCampaign.isDetected(record))
  pass(1020, 53200, 300, 2500)
  luaunit.assertTrue(veafCampaign.isDetected(record))
end

function TestCampaignConvoyOverflight:test_the_path_is_not_drawn_across_a_gap_nor_a_change_of_place()
  start({ air = {} })
  local record = convoyAt({ 50000 })
  pass(1000, 40000, 300)
  pass(1100, 60000, 300)
  luaunit.assertFalse(veafCampaign.isDetected(record), "100 s without a check: the path is unknown")
  pass(1110, 30000, 300)
  luaunit.assertFalse(veafCampaign.isDetected(record), "3000 m/s: the same slot taken again elsewhere")
end

function TestCampaignConvoyOverflight:test_the_path_above_the_ceiling_is_not_a_low_pass()
  start({ air = {} })
  local record = convoyAt({ 50000 })
  pass(1000, 46800, 3000, 2500)
  pass(1020, 53200, 3000, 2500)
  luaunit.assertFalse(veafCampaign.isDetected(record))
end

function TestCampaignConvoyOverflight:test_a_convoy_not_reported_yet_is_reported_by_the_pass_once()
  start({ air = {} })
  local record = convoyAt({ 50000 }, { reported = false })
  record.intelAt = 5000
  pass(1000, 50000, 300)
  luaunit.assertTrue(record.reported)
  luaunit.assertNotNil(record.intelAxisId)
  luaunit.assertEquals(spotted(), 1)
  veafCampaign.reportConvoy(record, 5001)
  luaunit.assertEquals(#dcs_mocks.messagesContaining("enemy column is leaving"), 0)
end

function TestCampaignConvoyOverflight:test_one_convoy_is_detected_and_not_the_other()
  start({ air = {} })
  local near = convoyAt({ 50000 })
  local far = convoyAt({ 70000 }, { name = "Senaki - Poti supply", to = "Poti", kind = "supply" })
  pass(1000, 50000, 300)
  luaunit.assertTrue(veafCampaign.isDetected(near))
  luaunit.assertFalse(veafCampaign.isDetected(far))
  luaunit.assertEquals(vehiclesDetected(), { [CONVOY .. " #1"] = true, ["Senaki - Poti supply #1"] = false })
end

function TestCampaignConvoyOverflight:test_a_friendly_convoy_and_one_off_the_road_are_left_alone()
  start({ air = {} })
  local own = convoyAt({ 50000 }, { name = "own", side = "blue", from = "Kobuleti", to = "Poti" })
  local ended = convoyAt({ 50000 })
  ended.ended = true
  pass(1000, 50000, 300)
  luaunit.assertNil(own.detectedUntil)
  luaunit.assertNil(ended.detectedUntil)
  luaunit.assertEquals(spotted(), 0)
end

function TestCampaignConvoyOverflight:test_nothing_is_detected_when_hiding_is_turned_off()
  start({ air = {}, intel = { hidden = false } })
  local record = convoyAt({ 50000 })
  pass(1000, 50000, 300)
  luaunit.assertFalse(veafCampaign.isDetected(record))
  luaunit.assertStrContains(tasksText(), "from Senaki to Kobuleti, 23 km out")
end

function TestCampaignConvoyOverflight:test_the_beat_looks_at_the_convoys()
  start({ air = {} })
  local record = convoyAt({ 50000 })
  coalition.getPlayers = function(side)
    return side == BLUE and { unitAt({ x = 50000, y = 300 }, { player = "Zip" }) } or {}
  end
  veafCampaignEconomy.beat(0)
  luaunit.assertTrue(veafCampaign.isDetected(record))
end

-- the last known positions (FEAT-SITAC-GROUND-CONTACTS)

--- The convoy's vehicles as the live feed sends them now, by name.
local function vehiclesSent()
  local refs, byName = veafCampaign.sitacUnitRefs(true), {}
  for _, unit in ipairs(veafCampaign.liveGroundUnits(refs, 1, #refs)) do
    if unit.kind == "convoy" then
      byName[unit.name] = unit
    end
  end
  return byName
end

function TestCampaignConvoyOverflight:test_a_lost_convoy_stays_where_it_was_last_seen_until_its_time_is_over()
  start({ air = {} })
  local _, vehicles = convoyAt({ 50000 })
  local name = CONVOY .. " #1"
  pass(1000, 50000, 300)
  local unit = vehiclesSent()[name]
  luaunit.assertEquals(unit.contacts, { blue = { age = 0, left = 600 } })
  -- nobody asked the web map while it was seen: the place is the one of the pass
  vehicles[1].x = 55000
  dcs_mocks.currentTime = 1100
  unit = vehiclesSent()[name]
  luaunit.assertTrue(unit.detected)
  luaunit.assertAlmostEquals(unit.lat, 0.55, 1e-9)
  luaunit.assertAlmostEquals(unit.contacts.blue.lat, 0.5, 1e-9)
  luaunit.assertEquals({ unit.contacts.blue.age, unit.contacts.blue.left }, { 100, 500 })
  dcs_mocks.currentTime = 1601
  unit = vehiclesSent()[name]
  luaunit.assertFalse(unit.detected)
  luaunit.assertNil(unit.contacts)
end

function TestCampaignConvoyOverflight:test_a_detected_convoy_keeps_its_contacts_under_the_new_names_of_a_split()
  start({ air = {} })
  local record, vehicles = convoyAt({ 50000 })
  pass(1000, 50000, 300)
  dcs_mocks.currentTime = 1100
  vehicles[1].getName = function()
    return "split #1"
  end
  veafCampaign.onConvoyRespawned(record.name)
  dcs_mocks.currentTime = 1200
  vehicles[1].x = 58000
  local unit = vehiclesSent()["split #1"]
  luaunit.assertAlmostEquals(unit.contacts.blue.lat, 0.5, 1e-9)
end

function TestCampaignConvoyOverflight:test_a_pod_detects_a_convoy_from_high_after_a_minute()
  start({ air = {} })
  local record = convoyAt({ 50000 })
  local savedPods = veafLive.POD_AIRCRAFT
  veafLive.POD_AIRCRAFT = setmetatable({}, {
    __index = function()
      return true
    end,
  })
  for time = 1000, 1050, 10 do
    pass(time, 42000, 5000)
  end
  luaunit.assertFalse(veafCampaign.isDetected(record))
  pass(1060, 42000, 5000)
  veafLive.POD_AIRCRAFT = savedPods
  luaunit.assertTrue(veafCampaign.isDetected(record))
  luaunit.assertEquals(#dcs_mocks.messagesContaining("vehicles are spotted (targeting pod)"), 1)
end

function TestCampaignConvoyOverflight:test_a_zone_seen_again_gets_its_time_back_without_a_word()
  start({ air = {} })
  local senaki = veafCampaign.zones["Senaki"]
  senaki.awake = true
  pass(1000, 100500, 300)
  luaunit.assertEquals(senaki.detectedUntil, 4600)
  dcs_mocks.messages = {}
  pass(2000, 100500, 300)
  luaunit.assertEquals(senaki.detectedUntil, 5600)
  luaunit.assertEquals(dcs_mocks.messages, {})
end

function TestCampaignConvoyOverflight:test_a_zone_detected_before_a_restart_holds_its_units_where_they_are_placed()
  start({ air = {} })
  local senaki = veafCampaign.zones["Senaki"]
  dcs_mocks.currentTime = 100
  veafCampaignEconomy.load({ detected = { Senaki = 300 } })
  local function detected()
    for _, ref in ipairs(veafCampaign.garrisonRefs(senaki)) do
      return ref.detected
    end
  end
  luaunit.assertFalse(detected())
  veafCampaignEconomy.beat(100)
  luaunit.assertTrue(detected())
  dcs_mocks.currentTime = 390
  luaunit.assertTrue(detected())
  dcs_mocks.currentTime = 401
  luaunit.assertFalse(detected())
end

function TestCampaignConvoyOverflight:test_a_garrison_unit_that_died_and_came_back_is_not_known()
  start({ air = {} })
  local senaki = veafCampaign.zones["Senaki"]
  veafCampaignEconomy.reveal(senaki, 600, "jtac")
  local unit = senaki.entry.garrison[1].units[1]
  luaunit.assertTrue(veafCampaign.garrisonRefs(senaki)[1].detected)
  dcs_mocks.currentTime = dcs_mocks.currentTime + 60
  unit.alive = false
  veafCampaign.garrisonRefs(senaki)
  unit.alive = true
  luaunit.assertFalse(veafCampaign.garrisonRefs(senaki)[1].detected)
  luaunit.assertTrue(veafCampaign.garrisonRefs(senaki)[2].detected)
end

-- the Tasks menu (ticket 03)

--- What a pilot taking a slot is told.
local function reminderText()
  dcs_mocks.messages = {}
  veafCampaign.remindedAt = {}
  local unit = unitAt({ x = 0 }, { player = "Zip" })
  unit.getName = function()
    return "Hornet 1"
  end
  veafCampaign.onPlayerBirth({ dcsInitiator = unit })
  return dcs_mocks.messages[1].text
end

function TestCampaignConvoyOverflight:test_the_menu_says_of_a_reported_convoy_what_the_reminder_says()
  start({ air = {} })
  convoyAt({ 50000 })
  local reminder = reminderText()
  luaunit.assertStrContains(reminder, "\n- assault, from Senaki to Kobuleti, 23 km out")
  local text = tasksText()
  luaunit.assertEquals(text:sub(-#reminder), reminder)
  luaunit.assertNotStrContains(text, "T-72B")
end

function TestCampaignConvoyOverflight:test_the_menu_has_no_heading_without_a_known_convoy()
  start({ air = {} })
  luaunit.assertNotStrContains(tasksText(), "enemy columns")
  convoyAt({ 50000 }, { reported = false })
  convoyAt({ 50000 }, { name = "own", side = "blue" })
  local ended = convoyAt({ 50000 }, { name = "ended" })
  ended.ended = true
  local text = tasksText()
  luaunit.assertNotStrContains(text, "enemy columns")
  luaunit.assertNotStrContains(text, "Kobuleti, 23 km")
end

function TestCampaignConvoyOverflight:test_the_menu_details_a_convoy_flown_over_until_its_time_is_over()
  start({ air = {} })
  env.mission = { coalition = { blue = { bullseye = { x = 50000, y = 20000 } } } }
  veafCampaign.reserveCategory = function(typeName)
    return typeName == "ZSU-23-4 Shilka" and "air_defense" or "armor"
  end
  local _, vehicles = convoyAt({ 50000, 50100, 50200, 50300 }, { types = { "T-72B", "ZSU-23-4 Shilka", "T-72B", "BMP-2" } })
  local before = tasksText()
  pass(1000, 50000, 300)
  vehicles[4].isExist = function()
    return false
  end
  dcs_mocks.currentTime = 1150
  local text = tasksText()
  luaunit.assertStrContains(text, "from Senaki to Kobuleti, 23 km out\n  ZSU-23-4 Shilka x1, T-72B x2\n")
  -- 20 km west of the bullseye (z is the east)
  luaunit.assertStrContains(text, "270 for 20km /11nm from the bullseye, MGRS 37S BV 123 679")
  luaunit.assertStrContains(text, "8 more min")
  luaunit.assertNotStrContains(text, "BMP-2")
  -- the time is over: back to the reported line
  dcs_mocks.currentTime = 1601
  luaunit.assertEquals(tasksText(), before)
end

function TestCampaignConvoyOverflight:test_the_menu_details_a_convoy_a_radar_sees_without_a_time_left()
  start({ air = {} })
  env.mission = { coalition = {} }
  convoyAt({ 50000, 50100 })
  self.radar = { [CONVOY .. " #2"] = true }
  local text = tasksText()
  luaunit.assertStrContains(text, "\n  T-72B x2\n  position: MGRS 37S BV 123 679")
  luaunit.assertNotStrContains(text, "bullseye")
  luaunit.assertNotStrContains(text, "more min")
end

function TestCampaignConvoyOverflight:test_the_convoys_are_not_tasks()
  start({ air = {} })
  convoyAt({ 50000 })
  local tasks, missions = #veafCampaignEconomy.tasks, #veafCampaignEconomy.sitacTasks()
  pass(1000, 50000, 300)
  tasksText()
  luaunit.assertEquals(#veafCampaignEconomy.tasks, tasks)
  luaunit.assertEquals(#veafCampaignEconomy.sitacTasks(), missions)
end

function TestCampaignConvoyOverflight:test_the_texts_exist_in_french()
  start({ air = {} })
  veaf.config.language = "fr"
  convoyAt({ 50000 })
  pass(1000, 50000, 300)
  luaunit.assertEquals(#dcs_mocks.messagesContaining("sont repérés (survol)"), 1)
  local text = tasksText()
  luaunit.assertStrContains(text, "colonnes ennemies signalées en route.\n- assaut, de Senaki vers Kobuleti, à 23 km")
  luaunit.assertStrContains(text, "encore 10 min")
end

-- ---------------------------------------------------------------------------
-- Self-check
-- ---------------------------------------------------------------------------
TestCampaignLiveSelfCheck = { setUp = setUpSuite, tearDown = tearDownSuite }

local function verdict(ok, key)
  return (ok and "OK " or "KO ") .. key
end

function TestCampaignLiveSelfCheck:test_an_empty_board_is_not_a_fault_before_the_first_beat()
  start({ air = {} })
  luaunit.assertEquals(veafCampaignEconomy.selfCheck(verdict)[2], "OK campaign.check.tasks")
  veafCampaignEconomy.nextTasks = 300 -- drawn once, and nothing on it
  veafCampaignEconomy.tasks = {}
  luaunit.assertEquals(veafCampaignEconomy.selfCheck(verdict)[2], "KO campaign.check.tasks")
end

-- ---------------------------------------------------------------------------
-- Take-off and BARCAP
-- ---------------------------------------------------------------------------
TestCampaignTakeoff = { setUp = setUpSuite, tearDown = tearDownSuite }

--- An airbase whose stands are those given: `{ index, type, taken }`.
local function airbaseWithStands(stands)
  local parking = {}
  for _, stand in ipairs(stands) do
    table.insert(parking, {
      Term_Index = stand[1],
      Term_Type = stand[2],
      TO_AC = stand[3] or nil,
      vTerminalPos = { x = 1000 + stand[1], y = 0, z = 2000 },
    })
  end
  return {
    getPoint = function()
      return { x = 1000, y = 0, z = 2000 }
    end,
    getID = function()
      return 23
    end,
    getParking = function()
      return parking
    end,
  }
end

function TestCampaignTakeoff:test_a_flight_starts_hot_on_free_aircraft_stands()
  -- a runway (16), a helicopter pad (40), a taken stand, then two free ones
  local airbase = airbaseWithStands({ { 1, 16 }, { 2, 40 }, { 3, 72, true }, { 5, 72 }, { 4, 104 } })
  local point, positions = veafCampaignOps.takeoffFrom(airbase, 2)
  luaunit.assertEquals({ point.type, point.action, point.airdromeId }, { "TakeOffParkingHot", "From Parking Area Hot", 23 })
  luaunit.assertEquals({ positions[1].parking, positions[2].parking }, { 4, 5 })
  luaunit.assertEquals({ positions[1].x, positions[1].z }, { 1004, 2000 })
end

function TestCampaignTakeoff:test_a_fighter_takes_the_shelters_before_the_open_stands()
  -- Senaki, measured 2026-11-16: open stands 2-6 (104) line the strip to the runway, and groups
  -- sharing them deadlock; the shelters (68) come first
  local airbase = airbaseWithStands({ { 2, 104 }, { 3, 104 }, { 14, 68 }, { 15, 68 } })
  local _, positions = veafCampaignOps.takeoffFrom(airbase, 2, "MiG-29A")
  luaunit.assertEquals({ positions[1].parking, positions[2].parking }, { 14, 15 })
end

function TestCampaignTakeoff:test_a_fighter_falls_back_on_open_stands_when_the_shelters_are_full()
  local airbase = airbaseWithStands({ { 2, 104 }, { 14, 68 } })
  local _, positions = veafCampaignOps.takeoffFrom(airbase, 2, "MiG-29A")
  luaunit.assertEquals({ positions[1].parking, positions[2].parking }, { 14, 2 })
end

function TestCampaignTakeoff:test_a_large_aircraft_never_takes_a_shelter()
  local airbase = airbaseWithStands({ { 6, 104 }, { 14, 68 } })
  local _, positions = veafCampaignOps.takeoffFrom(airbase, 1, "Tu-22M3")
  luaunit.assertEquals(positions[1].parking, 6)
  local point = veafCampaignOps.takeoffFrom(airbaseWithStands({ { 14, 68 }, { 15, 68 } }), 1, "Tu-22M3")
  luaunit.assertEquals(point.type, "TakeOff")
end

function TestCampaignTakeoff:test_too_few_free_stands_start_on_the_runway()
  local airbase = airbaseWithStands({ { 5, 72 } })
  local point, positions = veafCampaignOps.takeoffFrom(airbase, 2)
  luaunit.assertEquals({ point.type, point.action }, { "TakeOff", "From Runway" })
  luaunit.assertEquals(#positions, 2)
  luaunit.assertNil(positions[1].parking)
end

function TestCampaignTakeoff:test_a_raid_flight_starts_on_the_runway_even_with_free_stands()
  -- FIX-CAMPAIGN-RAID-EFFECTIVENESS 02 (David, 2026-12-08): a raid's flights taxied slowly from the parking
  local airbase = airbaseWithStands({ { 4, 72 }, { 5, 72 } })
  local point, positions = veafCampaignOps.takeoffFrom(airbase, 2, nil, true)
  luaunit.assertEquals({ point.type, point.action }, { "TakeOff", "From Runway" })
  luaunit.assertNil(positions[1].parking)
end

function TestCampaignTakeoff:test_a_sortie_takes_off_from_its_airfield()
  start()
  local airbase = airbaseWithStands({ { 4, 72 }, { 5, 72 } })
  Airbase.getByName = function()
    return airbase
  end
  veafCampaignOps.maintainCaps("red")
  local flight = self.flights[1]
  luaunit.assertEquals(flight.params.takeoffPoint.type, "TakeOffParkingHot")
  luaunit.assertEquals({ flight.group.units[1].parking, flight.group.units[2].parking }, { 4, 5 })
  -- seated on the ground, not in the air
  luaunit.assertEquals(flight.group.units[1].alt, land.getHeight({ x = 1004, y = 2000 }))
end

function TestCampaignTakeoff:test_nothing_takes_off_from_a_field_under_an_enemy_defence_measured()
  -- 2026-11-16: the whole raid package of Senaki, under Kobuleti's Patriot, lost within 70 s of the take-off.
  -- Senaki is 100 km from Kobuleti here: a take-off threat range of 150 km puts it under.
  start({ takeoff_threat_range = 150000 })
  local senaki, kobuleti = veafCampaign.zones["Senaki"], veafCampaign.zones["Kobuleti"]
  kobuleti.entry.reach = 120000 -- measured while Kobuleti was awake
  luaunit.assertEquals(veafCampaignOps.coveringEnemy("red", senaki), "Kobuleti")
  luaunit.assertFalse(veafCampaignOps.canTakeOffFrom("red", senaki))
  luaunit.assertNil(veafCampaignOps.nearestOwnZone("red", kobuleti, true))
  luaunit.assertNil(veafCampaignOps.raidOrigin("red", kobuleti))
  veafCampaignOps.maintainCaps("red")
  luaunit.assertEquals(#self.flights, 0)
  -- out of its reach, it does
  kobuleti.entry.reach = 80000
  luaunit.assertTrue(veafCampaignOps.canTakeOffFrom("red", senaki))
end

function TestCampaignTakeoff:test_a_long_reach_grounds_only_within_the_takeoff_threat_range()
  -- 2026-11-16: the Patriot's reach as DCS gives it grounded every red field, Sukhumi 120 km away included
  start()
  local senaki, kobuleti = veafCampaign.zones["Senaki"], veafCampaign.zones["Kobuleti"]
  kobuleti.entry.reach = 160000
  luaunit.assertTrue(veafCampaignOps.canTakeOffFrom("red", senaki)) -- 100 km, beyond the default 40 km
end

function TestCampaignTakeoff:test_a_sead_takes_off_under_the_defence_it_is_there_to_put_out()
  -- David, 2026-11-16: what it destroys frees the field for the strikes
  start({ takeoff_threat_range = 150000 })
  local senaki, kobuleti = veafCampaign.zones["Senaki"], veafCampaign.zones["Kobuleti"]
  kobuleti.entry.reach = 120000
  luaunit.assertFalse(veafCampaignOps.canTakeOffFrom("red", senaki, "cas"))
  luaunit.assertTrue(veafCampaignOps.canTakeOffFrom("red", senaki, "sead"))
  luaunit.assertEquals(veafCampaignOps.nearestOwnZone("red", kobuleti, true, "sead").name, "Senaki")
  luaunit.assertNil(veafCampaignOps.nearestOwnZone("red", kobuleti, true, "cas"))
end

function TestCampaignTakeoff:test_an_assumed_reach_grounds_nobody()
  -- a sleeping zone never measured: its reach is a guess, which must not ground a side
  start()
  veafCampaign.zones["Kobuleti"].entry.size.long_range_sam = true -- 75 km assumed; Poti is 50 km away
  luaunit.assertEquals({ veafCampaignOps.threatRange(veafCampaign.zones["Kobuleti"]) }, { 75000, false })
  luaunit.assertNil(veafCampaignOps.coveringEnemy("red", veafCampaign.zones["Poti"]))
end

-- FEAT-CAMPAIGN-AIR-DEFENCE-VARIETY 02: a medium-range battery is assumed to reach between the two
function TestCampaignTakeoff:test_a_medium_range_sam_is_assumed_to_reach_its_own_distance()
  start()
  local kobuleti = veafCampaign.zones["Kobuleti"]
  kobuleti.entry.size.medium_range_sam = true
  luaunit.assertEquals({ veafCampaignOps.threatRange(kobuleti) }, { veafCampaignOps.ASSUMED_MEDIUM_RANGE, false })
  kobuleti.entry.size.long_range_sam = true
  luaunit.assertEquals({ veafCampaignOps.threatRange(kobuleti) }, { veafCampaignOps.ASSUMED_LONG_RANGE, false })
  luaunit.assertTrue(veafCampaignOps.ASSUMED_SHORT_RANGE < veafCampaignOps.ASSUMED_MEDIUM_RANGE)
  luaunit.assertTrue(veafCampaignOps.ASSUMED_MEDIUM_RANGE < veafCampaignOps.ASSUMED_LONG_RANGE)
end

function TestCampaignTakeoff:test_a_strike_takes_off_then_flies_at_its_altitude()
  local takeoff = { type = "TakeOffParkingHot", action = "From Parking Area Hot", airdromeId = 23 }
  local route = veafAircraftSpawn.roles.campaign_strike.buildRoute({
    spot = { x = 0, y = 10, z = 0 },
    takeoffPoint = takeoff,
    params = {
      target = { x = 5000, y = 0, z = 6000 },
      radius = 2000,
      targetTypes = { "Ground Units" },
      airdromeId = 23,
      home = { x = 0, y = 0, z = 0 },
      altitude = 2600,
    },
  })
  luaunit.assertEquals(route[1].type, "TakeOffParkingHot")
  luaunit.assertEquals(route[1].task.params.tasks[2].id, "EngageTargetsInZone")
  luaunit.assertEquals(route[2].alt, 2600)
end

function TestCampaignTakeoff:test_a_barcap_holds_beyond_the_measured_air_defence()
  start()
  local senaki = veafCampaign.zones["Senaki"]
  -- a live SA-11 launcher of Senaki's garrison, its missile reaching 35 km
  dcs_mocks.addUnit("Senaki garrison #1", {
    getAmmo = function()
      return { { count = 4, desc = { category = Weapon.Category.MISSILE, rangeMaxAltMax = 35000 } } }
    end,
  })
  local station, origin, distance, reach, measured = veafCampaignOps.barcapStation("blue", senaki)
  luaunit.assertEquals(origin.name, "Kobuleti")
  luaunit.assertEquals({ reach, measured }, { 35000, true })
  luaunit.assertEquals(distance, 35000 + 15000 + 15000)
  -- on the line from Senaki (x = 100000) back to Kobuleti (x = 0)
  luaunit.assertEquals({ station.x, station.y, station.radius }, { 100000 - 65000, 0, 15000 })
  dcs_mocks.removeUnit("Senaki garrison #1")
end

function TestCampaignTakeoff:test_a_reach_measured_is_remembered_once_the_zone_sleeps()
  start()
  local senaki = veafCampaign.zones["Senaki"]
  dcs_mocks.addUnit("Senaki garrison #1", {
    getAmmo = function()
      return { { count = 4, desc = { category = Weapon.Category.MISSILE, rangeMaxAltMax = 35000 } } }
    end,
  })
  veafCampaignOps.threatRange(senaki)
  dcs_mocks.removeUnit("Senaki garrison #1")
  -- asleep: no live unit, the reach measured is still known, and saved with the zone
  luaunit.assertEquals({ veafCampaignOps.threatRange(senaki) }, { 35000, true })
  luaunit.assertEquals(veafCampaign.stateTable().zones.Senaki.reach, 35000)
end

function TestCampaignTakeoff:test_a_reach_remembered_is_forgotten_once_the_launchers_are_gone()
  -- a SEAD destroyed the launchers, the radars stand: the zone no longer grounds the fields around it
  start()
  local senaki = veafCampaign.zones["Senaki"]
  senaki.entry.reach = 35000
  dcs_mocks.addUnit("Senaki garrison #2", {
    getAmmo = function()
      return nil
    end,
  })
  luaunit.assertEquals({ veafCampaignOps.threatRange(senaki) }, { 20000, false })
  luaunit.assertNil(senaki.entry.reach)
  dcs_mocks.removeUnit("Senaki garrison #2")
end

function TestCampaignTakeoff:test_a_zone_that_changes_hands_forgets_the_reach_remembered()
  start()
  local senaki = veafCampaign.zones["Senaki"]
  senaki.entry.reach = 35000
  senaki:becomeNeutral()
  luaunit.assertNil(senaki.entry.reach)
  senaki.entry.reach = 35000
  senaki:capturedBy("blue")
  luaunit.assertNil(senaki.entry.reach)
end

function TestCampaignTakeoff:test_a_sleeping_zone_s_reach_is_assumed()
  start()
  local senaki = veafCampaign.zones["Senaki"]
  local _, _, _, reach, measured = veafCampaignOps.barcapStation("blue", senaki)
  luaunit.assertEquals({ reach, measured }, { 20000, false })
  senaki.entry.size.long_range_sam = true
  _, _, _, reach = veafCampaignOps.barcapStation("blue", senaki)
  luaunit.assertEquals(reach, 75000)
end

function TestCampaignTakeoff:test_a_barcap_is_bought_against_an_enemy_zone()
  start({ air = { blue = { cap = AIRCRAFT } }, economy = { start_credits = 1000 } })
  luaunit.assertTrue(veafCampaignEconomy.buy({ "barcap", "Senaki" }))
  luaunit.assertEquals(self.flights[1].role, "zone_defense")
  luaunit.assertEquals(self.flights[1].params.zone.x, 100000 - 50000)
  luaunit.assertEquals(veafCampaignEconomy.credits, 600)
  luaunit.assertFalse(veafCampaignEconomy.buy({ "barcap", "Kobuleti" })) -- ours: a BARCAP is on an enemy zone
end

TestCampaignTankers = { setUp = setUpSuite, tearDown = tearDownSuite }

-- David, 2026-11-17: a boom and a basket, each its own shop item
function TestCampaignTankers:test_each_tanker_is_bought_apart()
  start({ economy = { start_credits = 1000, tanker = { "Tanker Texaco", "Tanker Arco" } } })
  local respawned = {}
  local savedAssets = veafAssets
  veafAssets = {
    respawn = function(name)
      table.insert(respawned, name)
    end,
  }
  luaunit.assertTrue(veafCampaignEconomy.buy({ "tanker", "Tanker Arco" }))
  luaunit.assertFalse(veafCampaignEconomy.buy({ "tanker", "Tanker Shell" }), "a tanker the campaign does not name")
  veafAssets = savedAssets
  luaunit.assertEquals(respawned, { "Tanker Arco" })
  luaunit.assertEquals(veafCampaignEconomy.tankers(), { "Tanker Texaco", "Tanker Arco" })
end

-- David, 2026-11-17: the shop says whether each tanker is a boom or a basket
function TestCampaignTankers:test_each_tanker_says_how_it_refuels()
  local function tanker(name, typeName)
    dcs_mocks.addGroup(name, {
      getUnit = function()
        return {
          getTypeName = function()
            return typeName
          end,
        }
      end,
    })
  end
  tanker("Tanker Texaco", "KC-135")
  tanker("Tanker Arco", "KC135MPRS")
  luaunit.assertEquals(veafCampaignEconomy.tankerTitle("Tanker Texaco"), "Tanker Texaco (" .. veaf.t("tanker.kind.boom") .. ")")
  luaunit.assertEquals(veafCampaignEconomy.tankerTitle("Tanker Arco"), "Tanker Arco (" .. veaf.t("tanker.kind.basket") .. ")")
  luaunit.assertEquals(veafCampaignEconomy.tankerTitle("Tanker Shell"), "Tanker Shell", "a group not in the mission")
  dcs_mocks.removeGroup("Tanker Texaco")
  dcs_mocks.removeGroup("Tanker Arco")
end

function TestCampaignTankers:test_one_name_still_works()
  start({ economy = { tanker = "Tanker Texaco" } })
  luaunit.assertEquals(veafCampaignEconomy.tankers(), { "Tanker Texaco" })
end

TestCampaignAdminMenus = { setUp = setUpSuite, tearDown = tearDownSuite }

-- 2026-11-16, first server evening: a senior pilot opened the self-check marked "(admin)"
function TestCampaignAdminMenus:test_the_admin_commands_ask_the_admin_level()
  start()
  local added = {}
  local add = veafRadio.addSecuredCommandToSubmenu
  veafRadio.addSecuredCommandToSubmenu = function(title, ...)
    local command = { title = title }
    added[title] = command
    return command
  end
  veafCampaign.buildAdminMenu()
  veafRadio.addSecuredCommandToSubmenu = add
  for _, key in ipairs({ "menu.campaign.counters", "menu.campaign.self_check", "menu.campaign.reset" }) do
    local command = added[veaf.t(key)]
    luaunit.assertNotNil(command, key)
    luaunit.assertEquals(command.securityLevel, 90, key)
    luaunit.assertTrue(command.sortLast, key .. ": veafRadio sorts by label, the order of insertion is not enough")
  end
  luaunit.assertTrue(added[veaf.t("menu.campaign.counters")].sortKey < added[veaf.t("menu.campaign.reset")].sortKey)
end

-- 2026-11-16: the admin commands came before the shop and the rest, which fell to the menu's second page
function TestCampaignAdminMenus:test_the_admin_commands_come_last()
  local titles = {}
  local saved = {}
  for _, name in ipairs({ "addCommandToSubmenu", "addSecuredCommandToSubmenu", "addSubMenu" }) do
    saved[name] = veafRadio[name]
    veafRadio[name] = function(title, menu, ...)
      if menu ~= nil and menu == veafCampaign.rootPath then
        table.insert(titles, title)
      end
      return saved[name](title, menu, ...)
    end
  end
  start()
  for name, original in pairs(saved) do
    veafRadio[name] = original
  end
  local admin =
    { [veaf.t("menu.campaign.counters")] = true, [veaf.t("menu.campaign.self_check")] = true, [veaf.t("menu.campaign.reset")] = true }
  local seenAdmin = false
  for _, title in ipairs(titles) do
    if admin[title] then
      seenAdmin = true
    else
      luaunit.assertFalse(seenAdmin, "a command after the admin ones: " .. tostring(title))
    end
  end
  luaunit.assertTrue(seenAdmin)
  luaunit.assertEquals(titles[#titles], veaf.t("menu.campaign.reset"))
end

-- ---------------------------------------------------------------------------
-- The sitac's ranking, ejected pilots and task board (FIX-CAMPAIGN-THIRD-SERVER-FLIGHT 03 to 05)
-- ---------------------------------------------------------------------------
TestCampaignRanking = { setUp = setUpSuite, tearDown = tearDownSuite }

--- A kill of the unit `name` by Zip, the unit registered with its DCS attributes.
local function killOf(name, attributes, category)
  dcs_mocks.addUnit(name, { _attributes = attributes or {} })
  local event = kill("Zip", category)
  event.target.unitName = name
  return event
end

function TestCampaignRanking:test_each_kill_counts_under_its_foothold_category()
  start({ economy = { start_credits = 0 }, air = {} })
  veafCampaignEconomy.onKill(killOf("T-72"))
  veafCampaignEconomy.onKill(killOf("Soldier", { Infantry = true }))
  veafCampaignEconomy.onKill(killOf("SA-11 launcher", { ["SAM related"] = true }))
  veafCampaignEconomy.onKill(killOf("ZU-23", { ["Air Defence"] = true }))
  veafCampaignEconomy.onKill(killOf("MiG-29", {}, Unit.Category.AIRPLANE))
  veafCampaignEconomy.onKill(killOf("Mi-24", {}, Unit.Category.HELICOPTER))
  local zip = veafCampaignEconomy.sitacStats()["Zip"]
  luaunit.assertEquals(zip["Ground Units"], 1)
  luaunit.assertEquals(zip.Infantry, 1)
  luaunit.assertEquals(zip.SAM, 2)
  luaunit.assertEquals(zip.Air, 1)
  luaunit.assertEquals(zip.Helo, 1)
  luaunit.assertEquals(zip.Points, veafCampaignEconomy.pilots["Zip"].total)
end

function TestCampaignRanking:test_a_building_of_the_enemy_counts_as_a_structure()
  start({ economy = { start_credits = 0 }, air = {} })
  veafCampaign.structureIndex["Workshop 1"] = { zone = veafCampaign.zones["Senaki"], index = 1 }
  -- a static object: veafEventHandler cannot read its side, and calls it neutral
  local event = kill("Zip")
  event.target = { unitName = "Workshop 1", unitCoalition = coalition.side.NEUTRAL }
  veafCampaignEconomy.onKill(event)
  luaunit.assertEquals(veafCampaignEconomy.sitacStats()["Zip"].Structure, 1)
  -- one of ours, shot by mistake, is no score
  veafCampaign.structureIndex["Workshop 2"] = { zone = veafCampaign.zones["Kobuleti"], index = 1 }
  event.target = { unitName = "Workshop 2", unitCoalition = coalition.side.NEUTRAL }
  veafCampaignEconomy.onKill(event)
  luaunit.assertEquals(veafCampaignEconomy.sitacStats()["Zip"].Structure, 1)
end

function TestCampaignRanking:test_a_death_and_a_delivery_are_counted()
  start({ economy = { start_credits = 0 }, air = {} })
  veafCampaignEconomy.onPilotEvent({
    type = { id = world.event.S_EVENT_PILOT_DEAD },
    initiator = { unitName = "Zip's Hog" },
    dcsInitiator = unitAt({ x = 0 }, { player = "Zip" }),
  })
  veafCampaignEconomy.earnBy("Zip", 10, "campaign.credits.warehouse", "Kobuleti")
  local zip = veafCampaignEconomy.sitacStats()["Zip"]
  luaunit.assertEquals(zip.Deaths, 1)
  luaunit.assertEquals(zip["Warehouse delivery"], 1)
  luaunit.assertEquals(zip.Points, 10)
end

function TestCampaignRanking:test_the_team_is_no_pilot_and_the_figures_survive_a_restart()
  start({ economy = { start_credits = 0 }, air = {} })
  veafCampaignEconomy.onKill(killOf("T-72"))
  veafCampaign.notify("captured", veafCampaign.zones["Poti"], "blue")
  local before = veafCampaignEconomy.sitacStats()
  luaunit.assertNil(before[veafCampaignEconomy.TEAM])
  local saved = veafCampaign.serialize(veafCampaignEconomy.save())
  veafCampaignEconomy.pilots = {}
  veafCampaignEconomy.load(assert(loadstring("return " .. saved))())
  luaunit.assertEquals(veafCampaignEconomy.sitacStats(), before)
end

function TestCampaignRanking:test_the_credits_lost_at_an_ejection_are_remembered()
  start({ economy = { start_credits = 100 }, air = {} })
  veafCampaignEconomy.onKill(kill("Zip", Unit.Category.AIRPLANE))
  veafCampaignEconomy.onPilotEvent({ type = { id = world.event.S_EVENT_EJECTION }, initiator = { unitName = "Zip's Hog" } })
  luaunit.assertEquals(veafCampaignEconomy.lostAtEjection["Zip's Hog"], 25)
end

function TestCampaignRanking:test_the_board_is_listed_as_the_f10_menu_gives_it()
  start({ air = {}, tasks = { air_kills = 3 } })
  veafCampaignEconomy.refreshTasks()
  veafCampaignEconomy.onKill(kill("Zip", Unit.Category.AIRPLANE))
  local missions = veafCampaignEconomy.sitacTasks()
  luaunit.assertEquals(#missions, 2)
  luaunit.assertEquals(missions[1].title, veaf.t("campaign.task.capture", "Poti", 300))
  luaunit.assertTrue(missions[1].isRunning)
  luaunit.assertFalse(missions[1].isEscortMission)
  luaunit.assertEquals({ missions[1].kind, missions[1].zone, missions[1].reward }, { "capture", "Poti", 300 })
  luaunit.assertEquals(missions[2].kind, "air")
  luaunit.assertNil(missions[2].zone)
  luaunit.assertEquals(missions[2].description, "1/3")
end

-- ---------------------------------------------------------------------------
-- The assault order, a purchase open to every player (FIX-CAMPAIGN-ASSAULT-ORDER-OPEN)
-- ---------------------------------------------------------------------------
TestCampaignAssaultOrder = { setUp = setUpSuite, tearDown = tearDownSuite }

function TestCampaignAssaultOrder:setUp()
  setUpSuite(self)
  self.savedSendConvoy = veafCampaign.sendConvoy
  self.sent = {}
  local this = self
  veafCampaign.sendConvoy = function(side, from, to, purchased)
    table.insert(this.sent, { side = side, from = from.name, to = to.name, purchased = purchased })
    return { side = side }
  end
end

function TestCampaignAssaultOrder:tearDown()
  veafCampaign.sendConvoy = self.savedSendConvoy
  tearDownSuite(self)
end

-- 2026-11-21: the entries were secured, a player without the VEAF password could not run them on the Campagne server
function TestCampaignAssaultOrder:test_the_entries_are_open_to_every_player()
  start({ economy = { start_credits = 500 } })
  local commands = veafCampaign.assaultPath.commands
  luaunit.assertTrue(#commands > 0)
  for _, command in ipairs(commands) do
    luaunit.assertFalse(command.isSecured, command.title)
    luaunit.assertEquals(command.usage, veafRadio.USAGE_ForAll, command.title)
  end
end

function TestCampaignAssaultOrder:test_the_menu_gives_the_price()
  start({ economy = { start_credits = 500, prices = { assault = 250 } } })
  luaunit.assertEquals(veafCampaign.assaultPath.title, veaf.t("menu.campaign.shop_item", veaf.t("menu.campaign.assault"), 250))
end

function TestCampaignAssaultOrder:test_an_order_is_paid_and_a_convoy_leaves()
  start({ economy = { start_credits = 500 } })
  local command = veafCampaign.assaultPath.commands[1]
  command.method(command.parameters)
  luaunit.assertEquals(self.sent, { { side = "blue", from = "Kobuleti", to = "Poti", purchased = true } })
  luaunit.assertEquals(veafCampaignEconomy.credits, 200)
end

function TestCampaignAssaultOrder:test_too_few_credits_send_nothing()
  start({ economy = { start_credits = 299 } })
  veafCampaign.orderAssault({ "Kobuleti", "Poti" })
  luaunit.assertEquals(self.sent, {})
  luaunit.assertEquals(veafCampaignEconomy.credits, 299)
end

-- ---------------------------------------------------------------------------
-- A ground kill whose target is already gone (FIX-CAMPAIGN-GROUND-KILLS-UNPAID 01)
-- ---------------------------------------------------------------------------
TestCampaignGroundKill = { setUp = setUpSuite, tearDown = tearDownSuite }

function TestCampaignGroundKill:setUp()
  setUpSuite(self)
  self.descByName = Unit.getDescByName
  start({ economy = { start_credits = 0, landing_share = 0 }, air = {} })
end

function TestCampaignGroundKill:tearDown()
  Unit.getDescByName = self.descByName
  tearDownSuite(self)
end

--- A kill as the evening of 2026-11-21 handed it over: the target was no longer found by `Unit.getByName`, so its
--- data table says neutral with no category; `dcsTarget` is the raw DCS object, `raw` how it answers (nil: gone).
local function goneKill(name, raw)
  local event = kill("Zip")
  event.target = { unitName = name, unitCoalition = coalition.side.NEUTRAL }
  if raw then
    event.dcsTarget = {
      getName = function()
        return name
      end,
      getCoalition = function()
        return raw.side
      end,
      getDesc = function()
        return { category = raw.category or Unit.Category.GROUND_UNIT }
      end,
      getTypeName = function()
        return raw.type or "T-72B"
      end,
      hasAttribute = function(_, attribute)
        return (raw.attributes or {})[attribute] == true
      end,
    }
  else
    -- the object no longer answers anything
    event.dcsTarget = setmetatable({}, {
      __index = function()
        return function()
          error("the object is gone")
        end
      end,
    })
  end
  return event
end

function TestCampaignGroundKill:test_a_red_vehicle_gone_by_name_is_counted_and_paid()
  veafCampaignEconomy.onKill(goneKill("Red armor #1", { side = RED }))
  luaunit.assertEquals(veafCampaignEconomy.sitacStats()["Zip"]["Ground Units"], 1)
  luaunit.assertEquals(#loggedLines("CREDITS Zip +10 (kill)"), 1)
end

function TestCampaignGroundKill:test_the_held_share_is_held_as_for_any_kill()
  veafCampaign.data.dynamic.economy.landing_share = 50
  veafCampaignEconomy.onKill(goneKill("Red armor #1", { side = RED }))
  luaunit.assertEquals(#loggedLines("CREDITS Zip +5 (kill_held)"), 1)
end

function TestCampaignGroundKill:test_a_sam_gone_by_name_is_still_a_sam()
  veafCampaignEconomy.onKill(goneKill("Red SAM #1", { side = RED, attributes = { ["SAM related"] = true } }))
  luaunit.assertEquals(veafCampaignEconomy.sitacStats()["Zip"].SAM, 1)
  luaunit.assertEquals(#loggedLines("CREDITS Zip +30 (kill)"), 1)
end

function TestCampaignGroundKill:test_a_garrison_unit_found_by_the_campaign_alone_is_counted()
  -- nothing answers any more: the campaign's index says the unit stood in Senaki, which red holds
  Unit.getDescByName = function(typeName)
    return { attributes = typeName == "T-72B" and { ["Ground Units"] = true } or {} }
  end
  veafCampaign.unitIndex["Senaki garrison #1"] = { zone = veafCampaign.zones["Senaki"], group = 1, unit = 1 }
  veafCampaignEconomy.onKill(goneKill("Senaki garrison #1"))
  luaunit.assertEquals(veafCampaignEconomy.sitacStats()["Zip"]["Ground Units"], 1)
  luaunit.assertEquals(#loggedLines("CREDITS Zip +10 (kill)"), 1)
end

function TestCampaignGroundKill:test_the_last_unit_of_a_zone_is_paid_when_its_death_came_first()
  -- Zugdidi's garrison spawned; its units die one after the other, each death read before its kill: the last one
  -- turns the zone neutral and drops its garrison before its kill is read
  local zugdidi = veafCampaign.zones["Zugdidi"]
  zugdidi:spawnGroup(1)
  local names = {}
  for index in ipairs(zugdidi.entry.garrison[1].units) do
    table.insert(names, veafCampaign.unitName(zugdidi.entry.garrison[1], index))
  end
  for index, name in ipairs(names) do
    zugdidi:onUnitLost(1, index)
    veafCampaignEconomy.onKill(goneKill(name))
  end
  luaunit.assertEquals(zugdidi:getOwner(), "neutral")
  luaunit.assertEquals(veafCampaignEconomy.sitacStats()["Zip"]["Ground Units"], #names)
end

function TestCampaignGroundKill:test_a_garrison_sam_found_by_the_campaign_alone_is_a_sam()
  Unit.getDescByName = function(typeName)
    return { attributes = typeName == "SA-11 Buk LN 9A310M1" and { ["SAM related"] = true } or {} }
  end
  veafCampaign.zones["Senaki"].entry.garrison = garrison("Senaki", nil, { "SA-11 Buk LN 9A310M1" })
  veafCampaign.unitIndex["Senaki garrison #1"] = { zone = veafCampaign.zones["Senaki"], group = 1, unit = 1 }
  veafCampaignEconomy.onKill(goneKill("Senaki garrison #1"))
  luaunit.assertEquals(veafCampaignEconomy.sitacStats()["Zip"].SAM, 1)
end

-- FIX-CAMPAIGN-MANPAD-KILL-REWARD: a MANPAD shooter is an Infantry unit and a SAM, and pays as a SAM
local MANPAD_SHOOTER = { Infantry = true, MANPADS = true, ["SAM related"] = true, ["Air Defence"] = true }
local MANPAD_COMM = { Infantry = true, ["MANPADS AUX"] = true, ["SAM related"] = true, ["Air Defence"] = true }

function TestCampaignGroundKill:test_a_manpad_shooter_found_by_name_pays_as_a_sam()
  veafCampaignEconomy.onKill(killOf("Igla #1", MANPAD_SHOOTER))
  local zip = veafCampaignEconomy.sitacStats()["Zip"]
  luaunit.assertEquals(zip.SAM, 1)
  luaunit.assertNil(zip.Infantry)
  luaunit.assertEquals(#loggedLines("CREDITS Zip +30 (kill)"), 1)
end

function TestCampaignGroundKill:test_a_manpad_comm_post_pays_as_a_sam_too()
  veafCampaignEconomy.onKill(killOf("Igla comm #1", MANPAD_COMM))
  luaunit.assertEquals(veafCampaignEconomy.sitacStats()["Zip"].SAM, 1)
end

function TestCampaignGroundKill:test_a_manpad_shooter_gone_by_name_pays_as_a_sam()
  veafCampaignEconomy.onKill(goneKill("Igla #2", { side = RED, attributes = MANPAD_SHOOTER }))
  local zip = veafCampaignEconomy.sitacStats()["Zip"]
  luaunit.assertEquals(zip.SAM, 1)
  luaunit.assertNil(zip.Infantry)
  luaunit.assertEquals(#loggedLines("CREDITS Zip +30 (kill)"), 1)
end

function TestCampaignGroundKill:test_a_manpad_shooter_found_by_its_type_pays_as_a_sam()
  Unit.getDescByName = function(typeName)
    return { attributes = typeName == "SA-18 Igla-S manpad" and MANPAD_SHOOTER or {} }
  end
  local event = goneKill("Senaki garrison #1")
  event.dcsTarget = nil
  veafCampaign.unitIndex["Senaki garrison #1"] = { zone = veafCampaign.zones["Senaki"], group = 1, unit = 1 }
  veafCampaign.zones["Senaki"].entry.garrison = garrison("Senaki", nil, { "SA-18 Igla-S manpad" })
  veafCampaignEconomy.onKill(event)
  luaunit.assertEquals(veafCampaignEconomy.sitacStats()["Zip"].SAM, 1)
  luaunit.assertEquals(#loggedLines("CREDITS Zip +30 (kill)"), 1)
end

function TestCampaignGroundKill:test_an_ordinary_infantryman_stays_infantry()
  veafCampaignEconomy.onKill(killOf("Rifleman #1", { Infantry = true }))
  veafCampaignEconomy.onKill(goneKill("Rifleman #2", { side = RED, attributes = { Infantry = true } }))
  local zip = veafCampaignEconomy.sitacStats()["Zip"]
  luaunit.assertEquals(zip.Infantry, 2)
  luaunit.assertNil(zip.SAM)
  luaunit.assertEquals(#loggedLines("CREDITS Zip +10 (kill)"), 2)
end

function TestCampaignGroundKill:test_an_assault_convoy_found_by_the_campaign_alone_is_counted()
  table.insert(veafCampaign.convoys, { name = "Senaki - Poti assault", side = "red" })
  veafCampaignEconomy.onKill(goneKill("Senaki - Poti assault #3"))
  luaunit.assertEquals(veafCampaignEconomy.sitacStats()["Zip"]["Ground Units"], 1)
end

function TestCampaignGroundKill:test_the_hunter_counts_it_too()
  veafCampaign.data.dynamic.hunter = { enabled = true }
  veafCampaignOps.onKill(goneKill("Red armor #1", { side = RED }))
  luaunit.assertEquals(veafCampaignOps.hunted["Zip"].ground, 1)
end

function TestCampaignGroundKill:test_an_air_kill_is_still_paid()
  veafCampaignEconomy.onKill(kill("Zip", Unit.Category.AIRPLANE))
  luaunit.assertEquals(veafCampaignEconomy.sitacStats()["Zip"].Air, 1)
end

function TestCampaignGroundKill:test_a_truly_neutral_target_is_ignored()
  veafCampaignEconomy.onKill(goneKill("Civilian car #1", { side = coalition.side.NEUTRAL }))
  veafCampaignEconomy.onKill(goneKill("Unknown wreck #1"))
  luaunit.assertNil(veafCampaignEconomy.sitacStats()["Zip"])
end

function TestCampaignGroundKill:test_friendly_fire_is_ignored()
  veafCampaignEconomy.onKill(goneKill("Blue armor #1", { side = BLUE }))
  veafCampaign.unitIndex["Kobuleti garrison #1"] = { zone = veafCampaign.zones["Kobuleti"], group = 1, unit = 1 }
  veafCampaignEconomy.onKill(goneKill("Kobuleti garrison #1"))
  luaunit.assertNil(veafCampaignEconomy.sitacStats()["Zip"])
end

-- ---------------------------------------------------------------------------
-- Every pilot on the ranking, and the evening's summary (FIX-CAMPAIGN-GROUND-KILLS-UNPAID 02 and 03)
-- ---------------------------------------------------------------------------
TestCampaignEvening = { setUp = setUpSuite, tearDown = tearDownSuite }

function TestCampaignEvening:setUp()
  setUpSuite(self)
  start({ economy = { start_credits = 0, landing_share = 0 }, air = {} })
end

--- A player's aircraft, named `name`, as coalition.getPlayers and an event's `dcsInitiator` hand it over.
local function playerAircraft(name, player, side)
  local unit = unitAt({ x = 0 }, { player = player, side = side or BLUE })
  unit.getName = function()
    return name
  end
  return unit
end

--- An event of a player's aircraft, in the shape veafEventHandler hands it over.
local function pilotEvent(id, unit)
  return { type = { id = id }, initiator = { unitName = unit:getName() }, dcsInitiator = unit }
end

function TestCampaignEvening:test_a_pilot_who_took_a_slot_is_on_the_ranking_with_zero()
  veafCampaignEconomy.onPlayerEnter(pilotEvent(world.event.S_EVENT_BIRTH, playerAircraft("Hog 1", "griffin")))
  luaunit.assertEquals(veafCampaignEconomy.sitacStats()["griffin"], { Points = 0 })
end

function TestCampaignEvening:test_a_gain_afterwards_adds_to_the_same_books()
  veafCampaignEconomy.onPlayerEnter(pilotEvent(world.event.S_EVENT_PLAYER_ENTER_UNIT, playerAircraft("Hog 1", "Zip")))
  veafCampaignEconomy.onKill(kill("Zip"))
  luaunit.assertEquals(veafCampaignEconomy.sitacStats()["Zip"].Points, 10)
  luaunit.assertEquals(veafCampaignEconomy.sitacStats()["Zip"]["Ground Units"], 1)
end

function TestCampaignEvening:test_an_enemy_pilot_and_an_ai_get_no_books()
  veafCampaignEconomy.onPlayerEnter(pilotEvent(world.event.S_EVENT_BIRTH, playerAircraft("Fulcrum 1", "Ivan", RED)))
  veafCampaignEconomy.onPlayerEnter(pilotEvent(world.event.S_EVENT_BIRTH, playerAircraft("Hog 2", nil)))
  luaunit.assertNil(next(veafCampaignEconomy.sitacStats()))
end

function TestCampaignEvening:test_the_last_player_leaving_writes_the_summary_at_once()
  local hog = playerAircraft("Hog 1", "Zip")
  coalition.getPlayers = function(side)
    return side == BLUE and { hog } or {}
  end
  veafCampaignEconomy.beat(100) -- a player in a slot: the session's books open
  veafCampaignEconomy.onKill(kill("Zip"))
  -- he quits the server from his cockpit; DCS pauses the mission at once, so no beat follows
  veafCampaignEconomy.onPlayerLeave(pilotEvent(world.event.S_EVENT_PLAYER_LEAVE_UNIT, hog))
  luaunit.assertEquals(#loggedLines("CREDITS SUMMARY (the last player left his slot): 10 earned by the side"), 1)
  luaunit.assertEquals(#loggedLines("ECONOMY SUMMARY (the last player left his slot)"), 1)
  -- said once: the beat that may come has nothing left to say
  coalition.getPlayers = function()
    return {}
  end
  veafCampaignEconomy.beat(200)
  luaunit.assertEquals(#loggedLines("SUMMARY (nobody left in a slot)"), 0)
end

function TestCampaignEvening:test_a_player_still_in_a_slot_keeps_the_session_open()
  local hog, viper = playerAircraft("Hog 1", "Zip"), playerAircraft("Viper 1", "Paluche")
  coalition.getPlayers = function(side)
    return side == BLUE and { hog, viper } or {}
  end
  veafCampaignEconomy.beat(100)
  veafCampaignEconomy.onKill(kill("Zip"))
  veafCampaignEconomy.onPlayerLeave(pilotEvent(world.event.S_EVENT_PLAYER_LEAVE_UNIT, hog))
  veafCampaignEconomy.onPlayerLeave(pilotEvent(world.event.S_EVENT_PILOT_DEAD, hog))
  luaunit.assertEquals(#loggedLines("SUMMARY"), 0)
  luaunit.assertNotNil(veafCampaignEconomy.ledger)
end

function TestCampaignEvening:test_the_last_pilot_dead_writes_the_summary_too()
  local hog = playerAircraft("Hog 1", "Zip")
  coalition.getPlayers = function(side)
    return side == BLUE and { hog } or {}
  end
  veafCampaignEconomy.beat(100)
  veafCampaignEconomy.onKill(kill("Zip"))
  veafCampaignEconomy.onPlayerLeave(pilotEvent(world.event.S_EVENT_PILOT_DEAD, hog))
  luaunit.assertEquals(#loggedLines("CREDITS SUMMARY (the last player left his slot)"), 1)
end

-- ---------------------------------------------------------------------------
-- My earnings (FEAT-CAMPAIGN-PILOT-EARNINGS-MENU 01)
-- ---------------------------------------------------------------------------
TestCampaignEarnings = { setUp = setUpSuite, tearDown = tearDownSuite }

--- The unit a pilot calls the menu from, registered so that `Unit.getByName` finds it.
local function cockpit(unitName, player, id)
  dcs_mocks.addUnit(unitName, {
    _id = id,
    getPlayerName = function()
      return player
    end,
    getGroup = function()
      return {
        getID = function()
          return 77
        end,
      }
    end,
  })
end

--- What `reportEarnings` said to the unit `id`: one message.
local function earningsTo(id)
  local said = {}
  for _, message in ipairs(dcs_mocks.messages) do
    if message.fn == "outTextForUnit" and message.target == id then
      table.insert(said, message.text)
    end
  end
  luaunit.assertEquals(#said, 1)
  return said[1]
end

local function contains(text, part)
  luaunit.assertNotNil(string.find(text, part, 1, true), string.format("%q not in:\n%s", part, text))
end

function TestCampaignEarnings:test_the_entry_is_split_per_pilot_and_knows_its_caller()
  local perPilot, commands = {}, {}
  local saved = { veafRadio.addSubMenuPerPilot, veafRadio.addCommandToSubmenu }
  veafRadio.addSubMenuPerPilot = function(title, menu, filter, side)
    local subMenu = saved[1](title, menu, filter, side)
    perPilot[title] = { menu = menu, subMenu = subMenu, side = side }
    return subMenu
  end
  veafRadio.addCommandToSubmenu = function(title, menu, method, parameters, usage, ...)
    table.insert(commands, { title = title, menu = menu, method = method, usage = usage })
    return saved[2](title, menu, method, parameters, usage, ...)
  end
  start({ economy = { start_credits = 0 }, air = {} })
  veafRadio.addSubMenuPerPilot, veafRadio.addCommandToSubmenu = saved[1], saved[2]
  local entry = perPilot[veaf.t("menu.campaign.earnings")]
  luaunit.assertNotNil(entry)
  luaunit.assertEquals(entry.menu, veafCampaign.rootPath)
  luaunit.assertEquals(entry.side, BLUE)
  local found = nil
  for _, command in ipairs(commands) do
    if command.menu == entry.subMenu then
      found = command
    end
  end
  luaunit.assertNotNil(found)
  luaunit.assertEquals(found.method, veafCampaignEconomy.reportEarnings)
  luaunit.assertEquals(found.usage, veafRadio.USAGE_ForGroup)
end

function TestCampaignEarnings:test_a_pilot_reads_his_session_his_held_credits_his_total_his_rank_and_his_kills()
  start({ economy = { start_credits = 0 }, air = {} })
  cockpit("Zip's Hog", "Zip", 5)
  veafCampaignEconomy.onKill(killOf("T-72")) -- 5 now, 5 held
  veafCampaignEconomy.onKill(killOf("MiG-29", {}, Unit.Category.AIRPLANE)) -- 25 now, 25 held
  veafCampaignEconomy.earnBy("Paluche", 200, "campaign.credits.rescue", "Paluche", 1)
  veafCampaignEconomy.count("Zip", "Deaths")
  veafCampaignEconomy.reportEarnings("Zip's Hog")
  local text = earningsTo(5)
  contains(text, "My earnings - Zip")
  contains(text, "This session (since nobody was left in a slot): 30 cr.")
  contains(text, "- kills: 30 cr.")
  contains(text, "Held in your aircraft: 30 cr.")
  contains(text, "Campaign: 30 cr., rank 2 of 2")
  contains(text, "aircraft 1, ground units 1, deaths 1")
  luaunit.assertNil(string.find(text, "helicopters", 1, true), "a category at zero is left out")
  luaunit.assertNil(string.find(text, "kill_held", 1, true), "the code's keys are not shown")
end

function TestCampaignEarnings:test_the_held_credits_move_into_the_session_once_landed()
  start({ economy = { start_credits = 0 }, air = {} })
  cockpit("Zip's Hog", "Zip", 5)
  veafCampaignEconomy.onKill(killOf("MiG-29", {}, Unit.Category.AIRPLANE))
  Airbase.getByName = function()
    return airbaseOf(BLUE)
  end
  veafCampaignEconomy.onPilotEvent({
    type = { id = world.event.S_EVENT_LAND },
    initiator = { unitName = "Zip's Hog" },
    place = { unitName = "Kobuleti" },
  })
  veafCampaignEconomy.reportEarnings("Zip's Hog")
  local text = earningsTo(5)
  contains(text, "This session (since nobody was left in a slot): 50 cr.")
  contains(text, "- kills: 25 cr.")
  contains(text, "- bonus banked at landing: 25 cr.")
  contains(text, "Held in your aircraft: nothing")
end

function TestCampaignEarnings:test_a_pilot_with_no_books_reads_a_short_answer()
  start({ economy = { start_credits = 0 }, air = {} })
  cockpit("Hog 2", "Newbie", 6)
  veafCampaignEconomy.reportEarnings("Hog 2")
  luaunit.assertEquals(earningsTo(6), "My earnings - Newbie: nothing yet this session.")
  -- his books opened at his first slot, still empty: the same short answer
  veafCampaignEconomy.onPlayerEnter({ initiator = { unitName = "Hog 2" }, dcsInitiator = Unit.getByName("Hog 2") })
  dcs_mocks.messages = {}
  veafCampaignEconomy.reportEarnings({ "Hog 2" })
  luaunit.assertEquals(earningsTo(6), "My earnings - Newbie: nothing yet this session.")
end

function TestCampaignEarnings:test_two_pilots_read_each_their_own()
  start({ economy = { start_credits = 0 }, air = {} })
  cockpit("Zip's Hog", "Zip", 5)
  cockpit("Hog 2", "Paluche", 6)
  veafCampaignEconomy.onKill(killOf("MiG-29", {}, Unit.Category.AIRPLANE))
  veafCampaignEconomy.earnBy("Paluche", 200, "campaign.credits.rescue", "Paluche", 1)
  veafCampaignEconomy.reportEarnings("Zip's Hog")
  veafCampaignEconomy.reportEarnings("Hog 2")
  local zip, paluche = earningsTo(5), earningsTo(6)
  contains(zip, "My earnings - Zip")
  contains(zip, "rank 2 of 2")
  contains(paluche, "My earnings - Paluche")
  contains(paluche, "This session (since nobody was left in a slot): 200 cr.")
  contains(paluche, "- rescues: 200 cr.")
  contains(paluche, "Held in your aircraft: nothing")
  contains(paluche, "rank 1 of 2")
  luaunit.assertNil(string.find(paluche, "aircraft 1", 1, true))
end

function TestCampaignEarnings:test_the_team_line_says_what_the_whole_side_earned()
  start({ economy = { start_credits = 0 }, air = {} })
  cockpit("Zip's Hog", "Zip", 5)
  veafCampaignEconomy.onKill(killOf("T-72"))
  veafCampaign.notify("captured", veafCampaign.zones["Poti"], "blue")
  veafCampaignEconomy.reportEarnings("Zip's Hog")
  local text = earningsTo(5)
  contains(text, "Captures, tasks and network deliveries go to the whole team: 200 cr. this session")
  -- the team is no pilot of the ranking
  contains(text, "rank 1 of 1")
end

function TestCampaignEarnings:test_the_session_starts_again_after_the_summary()
  start({ economy = { start_credits = 0 }, air = {} })
  cockpit("Zip's Hog", "Zip", 5)
  veafCampaignEconomy.onKill(killOf("MiG-29", {}, Unit.Category.AIRPLANE))
  veafCampaignEconomy.summarizeSession("nobody left in a slot")
  veafCampaignEconomy.onKill(killOf("T-72"))
  veafCampaignEconomy.reportEarnings("Zip's Hog")
  local text = earningsTo(5)
  contains(text, "This session (since nobody was left in a slot): 5 cr.")
  contains(text, "Campaign: 30 cr.")
  -- the held credits belong to the aircraft, not to the session
  contains(text, "Held in your aircraft: 30 cr.")
end

function TestCampaignEarnings:test_a_caller_gone_or_with_no_player_reads_nothing()
  start({ economy = { start_credits = 0 }, air = {} })
  cockpit("AI Hog", nil, 7)
  veafCampaignEconomy.reportEarnings("AI Hog")
  veafCampaignEconomy.reportEarnings("nobody")
  veafCampaignEconomy.reportEarnings(nil)
  luaunit.assertEquals(#dcs_mocks.messages, 0)
end

os.exit(luaunit.LuaUnit.run())
