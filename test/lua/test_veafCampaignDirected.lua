--- Tests for veafCampaignDirected.lua (FEAT-CAMPAIGN-DIRECTED-OBJECTIVES): the attacks the campaign aims at a target it
--- chooses, bound by the rule on every automatic sortie.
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
dofile(src .. "/veafCampaignDirected.lua")
dofile(src .. "/veafCampaignObjectives.lua")

local BLUE = coalition.side.BLUE

-- ---------------------------------------------------------------------------
-- Helpers
-- ---------------------------------------------------------------------------

local function garrison(name)
  local units = {}
  for index, typeName in ipairs({ "T-72B", "BMP-2", "Ural-375" }) do
    table.insert(units, { type = typeName, x = 10 * index, z = 20, heading = 0, alive = true })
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

--- Kobuleti (blue airfield) — Poti (blue) — Senaki (red airfield) — Zugdidi (red), 50 km apart along x.
local function data(attacks, dynamic, objectives, groups)
  dynamic = dynamic or {}
  dynamic.air = dynamic.air or {}
  dynamic.air.red = dynamic.air.red or { cap = AIRCRAFT, cas = AIRCRAFT, sead = AIRCRAFT, bomber = BOMBER }
  dynamic.air.blue = dynamic.air.blue or { cap = AIRCRAFT, bomber = BOMBER }
  return {
    format_version = 1,
    campaign = "Directed",
    mission = 1,
    persistent = true,
    player_side = "blue",
    dynamic = dynamic,
    objectives = objectives,
    directed_attacks = attacks,
    groups = groups,
    zones = {
      zone("Kobuleti", "blue", 0, { airbase = "Kobuleti" }),
      zone("Poti", "blue", 50000),
      zone("Senaki", "red", 100000, { airbase = "Senaki-Kolkhi" }),
      zone("Zugdidi", "red", 150000),
    },
    connections = { { "Kobuleti", "Poti" }, { "Poti", "Senaki" }, { "Senaki", "Zugdidi" } },
    sides = {},
  }
end

--- A file system in memory that can read what it holds.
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
    getName = function()
      return options.name or "unit"
    end,
    getDesc = function()
      return { category = options.category or Unit.Category.GROUND_UNIT, attributes = options.attributes or {} }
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
    language = veaf.config.language,
    airbase = Airbase.getByName,
    surface = land.getSurfaceType,
    sendConvoy = veafCampaign.sendConvoy,
    spawn = veafSpawn,
    addStatic = veafDcsSpawner.addStatic,
    addGroup = veafDcsSpawner.addGroup,
    llToLo = coord.LLtoLO,
    detectConvoy = veafCampaignEconomy.detectConvoy,
  }
  -- latitude and longitude read as metres on the map, so that a test places an area or a group where it means
  coord.LLtoLO = function(lat, lon)
    return { x = lat, y = 0, z = lon }
  end
  veaf.config.language = "en"
  veafEventHandler.callbacks = {}
  land.getSurfaceType = function()
    return land.SurfaceType.LAND
  end
  memoryFileSystem(self)
  self.players = { unitAt({ x = 10000 }, { inAir = true }) }
  local this = self
  coalition.getPlayers = function(side)
    return side == BLUE and this.players or {}
  end
  Airbase.getByName = function(name)
    return {
      getID = function()
        return name == "Kobuleti" and 24 or 23
      end,
      getPoint = function()
        return { x = 0, y = 0, z = 0 }
      end,
      getRunways = function()
        return { { length = 2400 } }
      end,
      getParking = function()
        return {}
      end,
    }
  end
  self.flights, self.convoys = {}, {}
  veafAircraftSpawn.spawnAirplaneGroup = function(groupData, role, params)
    table.insert(this.flights, { group = groupData, role = role, params = params })
    dcs_mocks.addGroup(groupData.name, {
      getUnits = function()
        return { unitAt({ x = 0 }, { inAir = true }) }
      end,
    })
    return groupData.name
  end
  -- an assault convoy as `sendConvoy` makes it: paid once it leaves, what really left
  veafCampaign.sendConvoy = function(side, from, to, purchased, armor)
    local sent = { "T-72B", "T-72B", "BMP-2", "Ural-375" }
    local record = { name = "convoy " .. #this.convoys, side = side, from = from.name, to = to.name, sent = sent, alive = sent }
    veafCampaign.pay(side, veafCampaign.unitsPrice(sent), "partial", "convoy", "convoy")
    table.insert(veafCampaign.convoys, record)
    table.insert(this.convoys, { record = record, to = to, armor = armor })
    return record
  end
  -- what the declared groups put in the world, by kind
  self.statics, self.vehicles = {}, {}
  local addStatic, addGroup = veafDcsSpawner.addStatic, veafDcsSpawner.addGroup
  veafDcsSpawner.addStatic = function(object)
    table.insert(this.statics, object)
    return addStatic(object)
  end
  veafDcsSpawner.addGroup = function(group)
    if group.category == "vehicle" then
      table.insert(this.vehicles, group)
    end
    return addGroup(group)
  end
  veafSpawn = {}
  veafCampaign.listeners = {}
  veafCampaign.saveParts = {}
  veafCampaign.failures = {}
end

local function tearDownSuite(self)
  veafCampaign.fileSystem = self.saved.fileSystem
  coalition.getPlayers = self.saved.getPlayers
  veafEventHandler.callbacks = self.saved.callbacks
  veafAircraftSpawn.spawnAirplaneGroup = self.saved.spawnAirplaneGroup
  veaf.config.language = self.saved.language
  Airbase.getByName = self.saved.airbase
  land.getSurfaceType = self.saved.surface
  veafCampaign.sendConvoy = self.saved.sendConvoy
  veafSpawn = self.saved.spawn
  veafDcsSpawner.addStatic = self.saved.addStatic
  veafDcsSpawner.addGroup = self.saved.addGroup
  coord.LLtoLO = self.saved.llToLo
  veafCampaignEconomy.detectConvoy = self.saved.detectConvoy
  veafCampaign.data = nil
  veafCampaign.listeners = {}
  veafCampaign.saveParts = {}
  veafCampaign.failures = {}
end

local function start(attacks, dynamic, objectives, groups)
  veafCampaign.data = data(attacks, dynamic, objectives, groups)
  veafCampaign.initialize()
end

local function beat(now)
  timer.setTime(now)
  veafCampaignDirected.beat(now)
end

--- The last directed strike is shot down: its group gone with a death seen, `FLIGHT_GRACE` past.
local function loseLastFlight(self)
  local name = self.flights[#self.flights].group.name
  dcs_mocks.removeGroup(name)
  veafCampaignOps.deaths[name] = true
  return name
end

--- The last directed convoy is destroyed to its last vehicle.
local function loseLastConvoy(self)
  local record = self.convoys[#self.convoys].record
  record.ended, record.alive = true, {}
end

local STRIKE_POTI = { target = { zone = "Poti" }, by = { "strike" }, at = 600 }

--- An air stock deep enough that the hour's budget pays several flights.
local function rich()
  return { air = { start = 2000, stock_max = 5000 } }
end

TestDirectedAttack = { setUp = setUpSuite, tearDown = tearDownSuite }

-- ---------------------------------------------------------------------------
-- It leaves on time, toward its target
-- ---------------------------------------------------------------------------

function TestDirectedAttack:test_nothing_runs_without_a_declared_attack()
  start(nil)
  luaunit.assertFalse(veafCampaignDirected.active)
end

function TestDirectedAttack:test_a_strike_leaves_at_its_time_toward_its_target()
  start({ STRIKE_POTI })
  beat(599)
  luaunit.assertEquals(#self.flights, 0)
  beat(600)
  luaunit.assertEquals(#self.flights, 1)
  luaunit.assertEquals(self.flights[1].params.target.x, 50000) -- Poti, not the zone red would have picked
  luaunit.assertEquals(self.flights[1].params.task, "CAS")
  luaunit.assertTrue(veafCampaignDirected.attacks[1].done)
end

function TestDirectedAttack:test_an_assault_convoy_leaves_from_the_nearest_zone_of_its_side()
  start({ { target = { zone = "Kobuleti" }, by = { "convoy" }, at = 0 } })
  beat(1)
  luaunit.assertEquals(#self.convoys, 1)
  luaunit.assertEquals(self.convoys[1].record.from, "Senaki")
  luaunit.assertEquals(self.convoys[1].to.name, "Kobuleti")
  luaunit.assertTrue(self.convoys[1].record.directed)
end

function TestDirectedAttack:test_both_kinds_leave_together()
  start({ { target = { zone = "Poti" }, by = { "convoy", "strike" }, at = 0 } })
  beat(1)
  luaunit.assertEquals(#self.convoys, 1)
  luaunit.assertEquals(#self.flights, 1)
  luaunit.assertEquals(#veafCampaignDirected.attacks[1].sorties, 2)
end

function TestDirectedAttack:test_an_attack_at_an_interval_goes_again_once_the_last_one_is_over()
  start({ { target = { zone = "Poti" }, by = { "strike" }, at = 0, every = 1800 } }, rich())
  beat(1)
  beat(1801)
  luaunit.assertEquals(#self.flights, 1, "the first is still out")
  dcs_mocks.removeGroup(self.flights[1].group.name) -- home, nothing lost
  beat(1802 + veafCampaignOps.FLIGHT_GRACE)
  luaunit.assertEquals(#self.flights, 1, "put off by the retry delay")
  beat(1802 + veafCampaignOps.FLIGHT_GRACE + veafCampaign.setting("directed", "retry_seconds"))
  luaunit.assertEquals(#self.flights, 2)
end

--- A circle 8 km wide around (70 km, 5 km), between Poti and Senaki.
local GOLAN = { name = "Golan", lat = 70000, lon = 5000, radius = 8000 }

--- The campaign with its declared areas.
local function startWithAreas(attacks, objectives, areas)
  veafCampaign.data = data(attacks, nil, objectives)
  veafCampaign.data.areas = areas or { GOLAN }
  veafCampaign.initialize()
end

function TestDirectedAttack:test_a_strike_on_an_area_aims_at_its_centre_with_the_search_radius_set()
  startWithAreas({ { target = { area = "Golan" }, by = { "strike" }, at = 0 } })
  beat(1)
  luaunit.assertEquals(self.flights[1].params.target.x, 70000)
  luaunit.assertEquals(self.flights[1].params.radius, 8000)
end

-- ---------------------------------------------------------------------------
-- It is refused, with a log line, when the rule says no
-- ---------------------------------------------------------------------------

function TestDirectedAttack:test_no_player_on_the_server_puts_it_off()
  start({ STRIKE_POTI })
  self.players = {}
  beat(600)
  luaunit.assertEquals(#self.flights, 0)
  luaunit.assertEquals(veafCampaignDirected.attacks[1].nextAt, 600 + veafCampaign.setting("directed", "retry_seconds"))
  luaunit.assertFalse(veafCampaignDirected.attacks[1].done == true)
end

function TestDirectedAttack:test_an_attack_may_say_it_goes_without_players()
  start({ { target = { zone = "Poti" }, by = { "strike" }, at = 0, players_only = false } })
  self.players = {}
  beat(1)
  luaunit.assertEquals(#self.flights, 1)
end

function TestDirectedAttack:test_a_sortie_over_the_hour_s_budget_is_refused()
  start({ STRIKE_POTI }, { air = { start = 300, stock_max = 5000, per_base_per_hour = 0 } })
  -- a quarter of 300 points is 75: a CAS flight of two MiG-29 costs 60, then nothing more this hour
  luaunit.assertTrue(veafCampaignDirected.budgetLeft("red", "air", 0) < 2 * veafCampaignOps.flightPrice("red", "cas"))
  beat(600)
  luaunit.assertEquals(#self.flights, 1)
  luaunit.assertTrue(veafCampaignDirected.budgetLeft("red", "air", 600) < veafCampaignOps.flightPrice("red", "cas"))
end

function TestDirectedAttack:test_a_sortie_that_would_take_the_stock_under_its_reserve_is_refused()
  start({ STRIKE_POTI }, { resources = { auto_share = 100 } })
  veafCampaignLogistics.airStocks.red = veafCampaign.setting("resources", "reserve") + 10
  beat(600)
  luaunit.assertEquals(#self.flights, 0)
end

function TestDirectedAttack:test_two_losses_in_a_row_give_the_target_up_for_a_while()
  start({ { target = { zone = "Poti" }, by = { "strike" }, at = 0, every = 600 } }, rich())
  for loss = 1, 2 do
    beat(loss * 1000)
    luaunit.assertEquals(#self.flights, loss)
    loseLastFlight(self)
  end
  beat(2000 + veafCampaignOps.FLIGHT_GRACE + 1)
  beat(4000)
  luaunit.assertEquals(#self.flights, 2, "given up after two losses")
  luaunit.assertTrue(veafCampaign.givenUp("directed", "red", "Poti"))
  beat(2000 + veafCampaign.setting("route_failure_seconds") + 3600)
  luaunit.assertEquals(#self.flights, 3)
end

function TestDirectedAttack:test_a_target_that_is_not_there_puts_it_off()
  start({ { target = { convoy = "UN 1" }, by = { "strike" }, at = 0 } })
  beat(1)
  luaunit.assertNil(veafCampaignDirected.attacks[1].nextAt, "it waits for its convoy to leave")
  luaunit.assertEquals(#self.flights, 0)
end

function TestDirectedAttack:test_two_attacks_on_the_same_target_never_go_together()
  start({
    { target = { zone = "Poti" }, by = { "strike" }, at = 0 },
    { target = { zone = "Poti" }, by = { "convoy" }, at = 0 },
  })
  beat(1)
  luaunit.assertEquals(#self.flights + #self.convoys, 1)
end

function TestDirectedAttack:test_a_convoy_leaves_with_the_armour_it_was_priced_with()
  local compose = veafCampaign.composeAssaultArmor
  local draws = 0
  veafCampaign.composeAssaultArmor = function()
    draws = draws + 1
    return { draws == 1 and "T-72B" or "T-90" }
  end
  start({ { target = { zone = "Poti" }, by = { "convoy" }, at = 0 } })
  beat(1)
  veafCampaign.composeAssaultArmor = compose
  luaunit.assertEquals(#self.convoys, 1)
  luaunit.assertEquals(self.convoys[1].armor, { "T-72B" })
end

function TestDirectedAttack:test_a_convoy_without_armour_to_price_is_refused()
  local compose = veafCampaign.composeAssaultArmor
  veafCampaign.composeAssaultArmor = function()
    return nil
  end
  start({ { target = { zone = "Poti" }, by = { "convoy" }, at = 0 } })
  beat(1)
  veafCampaign.composeAssaultArmor = compose
  luaunit.assertEquals(#self.convoys, 0)
end

function TestDirectedAttack:test_a_zone_the_attacker_holds_is_not_attacked()
  start({ { target = { zone = "Senaki" }, by = { "convoy", "strike" }, at = 0 } })
  beat(1)
  luaunit.assertEquals(#self.convoys, 0)
  luaunit.assertEquals(#self.flights, 0)
end

-- ---------------------------------------------------------------------------
-- The save
-- ---------------------------------------------------------------------------

function TestDirectedAttack:test_an_attack_that_went_once_does_not_go_again_after_a_restart()
  start({ STRIKE_POTI })
  beat(600)
  veafCampaign.writeState()
  timer.setTime(0)
  start({ STRIKE_POTI })
  luaunit.assertTrue(veafCampaignDirected.attacks[1].done)
  beat(700)
  luaunit.assertEquals(#self.flights, 1)
end

function TestDirectedAttack:test_the_wait_and_the_hour_s_spending_survive_a_restart()
  start({ { target = { zone = "Poti" }, by = { "strike" }, at = 0, every = 1800 } })
  beat(100)
  timer.setTime(200)
  veafCampaign.writeState()
  timer.setTime(0)
  start({ { target = { zone = "Poti" }, by = { "strike" }, at = 0, every = 1800 } })
  luaunit.assertEquals(veafCampaignDirected.attacks[1].nextAt, 1700)
  luaunit.assertEquals(veafCampaignDirected.spent.red[1].points, veafCampaignOps.flightPrice("red", "cas"))
end

-- ---------------------------------------------------------------------------
-- Declared groups (ticket 05)
-- ---------------------------------------------------------------------------

local RADAR =
  { name = "Radar", side = "red", lat = 42.2, lon = 41.7, heading = 90, static = false, units = { "p-19 s-125 sr", "Ural-375" } }
local PARKED = { name = "Parked", side = "red", lat = 42.2, lon = 41.8, heading = 0, static = true, units = { "Su-25T", "Su-25T" } }

--- A unit of a declared group dies, as DCS reports it.
local function kill(name)
  veafCampaignDirected.onUnitDead({ initiator = { unitName = name } })
end

function TestDirectedAttack:test_declared_groups_alone_start_the_module()
  start(nil, nil, nil, { RADAR })
  luaunit.assertTrue(veafCampaignDirected.active)
end

function TestDirectedAttack:test_a_vehicle_group_is_put_in_the_world_with_stable_unit_names()
  start(nil, nil, nil, { RADAR })
  luaunit.assertEquals(#self.vehicles, 1)
  local group = self.vehicles[1]
  luaunit.assertEquals(group.name, "Radar")
  luaunit.assertEquals(group.country, veaf.getCountryForCoalition(coalition.side.RED))
  luaunit.assertEquals(group.units[1].name, "Radar #1")
  luaunit.assertEquals(group.units[2].type, "Ural-375")
  -- a row across the heading: east-west for a heading of 90, the two units 40 m apart
  luaunit.assertAlmostEquals(math.abs(group.units[1].x - group.units[2].x), veafCampaignDirected.GROUP_SPACING, 0.01)
end

function TestDirectedAttack:test_aircraft_on_the_ground_stand_as_statics_of_their_category()
  start(nil, nil, nil, { PARKED })
  luaunit.assertEquals(#self.statics, 2)
  luaunit.assertEquals(self.statics[1].category, "Planes")
  luaunit.assertEquals(self.statics[2].name, "Parked #2")
  luaunit.assertFalse(self.statics[1].dead)
end

function TestDirectedAttack:test_the_death_of_a_unit_is_listened_to()
  start(nil, nil, nil, { RADAR })
  local listened = false
  for _, callback in ipairs(veafEventHandler.callbacks) do
    if callback.call == veafCampaignDirected.onUnitDead then
      listened = true
    end
  end
  luaunit.assertTrue(listened)
end

function TestDirectedAttack:test_a_group_is_destroyed_once_its_last_unit_dies()
  start(nil, nil, nil, { RADAR })
  local told = {}
  veafCampaign.listen("group_destroyed", function(name)
    table.insert(told, name)
  end)
  kill("Radar #1")
  luaunit.assertFalse(veafCampaignDirected.groupDestroyed("Radar"))
  kill("Radar #2")
  luaunit.assertTrue(veafCampaignDirected.groupDestroyed("Radar"))
  luaunit.assertEquals(told, { "Radar" })
end

function TestDirectedAttack:test_a_static_s_death_is_read_from_the_dcs_object()
  start(nil, nil, nil, { PARKED })
  veafCampaignDirected.onUnitDead({ dcsInitiator = {
    getName = function()
      return "Parked #1"
    end,
  } })
  luaunit.assertFalse(veafCampaignDirected.groups.Parked.alive[1])
end

function TestDirectedAttack:test_what_died_stays_dead_after_a_restart()
  start(nil, nil, nil, { RADAR, PARKED })
  kill("Radar #1")
  kill("Parked #2")
  veafCampaign.writeState()
  self.statics, self.vehicles = {}, {}
  start(nil, nil, nil, { RADAR, PARKED })
  -- the dead vehicle is not spawned again, the dead static stands as a wreck
  luaunit.assertEquals(#self.vehicles[1].units, 1)
  luaunit.assertEquals(self.vehicles[1].units[1].name, "Radar #2")
  luaunit.assertTrue(self.statics[2].dead)
  luaunit.assertFalse(self.statics[1].dead)
end

function TestDirectedAttack:test_a_group_destroyed_is_not_spawned_again()
  start(nil, nil, nil, { RADAR })
  kill("Radar #1")
  kill("Radar #2")
  veafCampaign.writeState()
  self.vehicles = {}
  start(nil, nil, nil, { RADAR })
  luaunit.assertEquals(#self.vehicles, 0)
  luaunit.assertTrue(veafCampaignDirected.groupDestroyed("Radar"))
end

function TestDirectedAttack:test_a_changed_group_in_the_yaml_starts_whole_again()
  start(nil, nil, nil, { RADAR })
  kill("Radar #1")
  veafCampaign.writeState()
  local bigger = veaf.deepCopy(RADAR)
  table.insert(bigger.units, "Ural-375")
  start(nil, nil, nil, { bigger })
  luaunit.assertEquals(veafCampaignDirected.groups.Radar.alive, { true, true, true })
end

function TestDirectedAttack:test_the_destroy_group_objective_is_met_when_the_group_dies()
  local objectives = { { kind = "destroy_group", target = "Radar" }, { kind = "capture", zones = { "Zugdidi" } } }
  start(nil, nil, objectives, { RADAR })
  luaunit.assertEquals(veafCampaignObjectives.label(1), "destroy Radar")
  kill("Radar #1")
  luaunit.assertFalse(veafCampaignObjectives.states[1].met)
  kill("Radar #2")
  luaunit.assertTrue(veafCampaignObjectives.states[1].met)
  luaunit.assertEquals(#dcs_mocks.messagesContaining("Objective met: destroy Radar"), 1)
end

-- ---------------------------------------------------------------------------
-- A civilian site to defend (ticket 03)
-- ---------------------------------------------------------------------------

--- The campaign with a blue refugee camp between Poti and Senaki, and its `defend_site` objective.
local function startWithCamp(holdSeconds, maxLosses)
  local objectives = {
    { kind = "defend_site", zones = { "Camp" }, hold_seconds = holdSeconds or 1800, limit = maxLosses or 1 },
    { kind = "capture", zones = { "Zugdidi" } },
  }
  veafCampaign.data = data(nil, nil, objectives)
  table.insert(veafCampaign.data.zones, zone("Camp", "blue", 75000, { kind = "civilian" }))
  table.insert(veafCampaign.data.connections, { "Poti", "Camp" })
  veafCampaign.initialize()
  return veafCampaign.zones.Camp
end

local function evaluateAt(now)
  timer.setTime(now)
  return veafCampaignObjectives.evaluate()
end

function TestDirectedAttack:test_a_civilian_site_stands_its_buildings_of_civilian_types()
  local camp = startWithCamp()
  luaunit.assertTrue(camp:hasStructures())
  local standing, total = camp:structuresStanding()
  luaunit.assertEquals(total, veafCampaign.setting("civilian", "buildings"))
  luaunit.assertEquals(standing, total)
  luaunit.assertEquals(camp.entry.structures[1].type, veafCampaign.setting("civilian", "types")[1])
  luaunit.assertStrContains(camp:kindSuffix(), "civilian site 4/4")
end

function TestDirectedAttack:test_a_civilian_site_makes_nothing_and_counts_no_factory_lost()
  local camp = startWithCamp()
  luaunit.assertFalse(camp:isFactory())
  for index = 1, 4 do
    camp:onStructureLost(index)
  end
  camp:followFactory(100000)
  luaunit.assertEquals(camp:structuresStanding(), 0)
end

function TestDirectedAttack:test_a_site_held_long_enough_with_few_losses_is_defended()
  local camp = startWithCamp(1800, 1)
  evaluateAt(0)
  camp:onStructureLost(1)
  evaluateAt(1000)
  luaunit.assertFalse(veafCampaignObjectives.states[1].met)
  luaunit.assertStrContains(veafCampaignObjectives.situationLine(1), "(1 building(s) lost, 1 at most)")
  evaluateAt(1800)
  luaunit.assertTrue(veafCampaignObjectives.states[1].met)
  luaunit.assertEquals(#dcs_mocks.messagesContaining("Objective met: defend Camp for 30 min"), 1)
end

function TestDirectedAttack:test_a_site_past_its_losses_is_failed_for_good()
  local camp = startWithCamp(1800, 1)
  evaluateAt(0)
  camp:onStructureLost(1)
  luaunit.assertFalse(veafCampaignObjectives.states[1].failed)
  camp:onStructureLost(2)
  luaunit.assertTrue(veafCampaignObjectives.states[1].failed)
  evaluateAt(3600)
  luaunit.assertFalse(veafCampaignObjectives.states[1].met)
end

function TestDirectedAttack:test_a_site_captured_is_failed()
  local camp = startWithCamp(1800, 1)
  evaluateAt(0)
  camp.entry.owner = "red"
  evaluateAt(600)
  luaunit.assertTrue(veafCampaignObjectives.states[1].failed)
end

function TestDirectedAttack:test_a_site_defended_stays_defended_when_it_falls_later()
  local camp = startWithCamp(600, 0)
  evaluateAt(0)
  evaluateAt(600)
  luaunit.assertTrue(veafCampaignObjectives.states[1].met)
  camp.entry.owner = "red"
  evaluateAt(700)
  luaunit.assertTrue(veafCampaignObjectives.states[1].met)
  luaunit.assertNotEquals(veafCampaignObjectives.states[1].failed, true)
end

--- The camp of `startWithCamp`, harassed by a red strike every 30 min, with these objectives.
local function startCampHarassed(objectives, attack)
  local harass = attack or { target = { zone = "Camp" }, by = { "strike" }, at = 0, every = 1800 }
  veafCampaign.data = data({ harass }, rich(), objectives)
  table.insert(veafCampaign.data.zones, zone("Camp", "blue", 75000, { kind = "civilian" }))
  table.insert(veafCampaign.data.connections, { "Poti", "Camp" })
  veafCampaign.initialize()
end

--- Bring the last strike home, nothing lost, and beat once the retry delay is past.
local function homeAndBeat(self, now)
  dcs_mocks.removeGroup(self.flights[#self.flights].group.name)
  beat(now)
  beat(now + veafCampaignOps.FLIGHT_GRACE + veafCampaign.setting("directed", "retry_seconds"))
end

local DEFEND_CAMP = { kind = "defend_site", zones = { "Camp" }, hold_seconds = 600, limit = 1 }

function TestDirectedAttack:test_an_attack_stops_once_every_objective_on_its_target_is_settled()
  -- FIX-CAMPAIGN-DIRECTED-FOLLOWUPS 04: the camp stayed harassed after it was defended, and red paid for nothing
  startCampHarassed({ DEFEND_CAMP, { kind = "capture", zones = { "Zugdidi" } } })
  beat(1)
  luaunit.assertEquals(#self.flights, 1)
  evaluateAt(1)
  evaluateAt(601)
  luaunit.assertTrue(veafCampaignObjectives.states[1].met)
  homeAndBeat(self, 1801)
  luaunit.assertEquals(#self.flights, 1)
  luaunit.assertTrue(veafCampaignDirected.attacks[1].done)
end

function TestDirectedAttack:test_an_attack_may_say_it_goes_on_after_its_objective_is_settled()
  startCampHarassed(
    { DEFEND_CAMP, { kind = "capture", zones = { "Zugdidi" } } },
    { target = { zone = "Camp" }, by = { "strike" }, at = 0, every = 1800, stop_when_settled = false }
  )
  beat(1)
  evaluateAt(1)
  evaluateAt(601)
  luaunit.assertTrue(veafCampaignObjectives.states[1].met)
  homeAndBeat(self, 1801)
  luaunit.assertEquals(#self.flights, 2)
end

function TestDirectedAttack:test_a_zone_to_spare_still_untouched_does_not_stop_the_attack_on_it()
  -- a zone to spare is met while nothing is lost there: met so far, not for good
  startCampHarassed({ { kind = "spare", zones = { "Camp" } }, { kind = "capture", zones = { "Zugdidi" } } })
  beat(1)
  evaluateAt(601)
  luaunit.assertTrue(veafCampaignObjectives.states[1].met)
  homeAndBeat(self, 1801)
  luaunit.assertEquals(#self.flights, 2)
end

-- ---------------------------------------------------------------------------
-- Areas the enemy must not enter (ticket 04)
-- ---------------------------------------------------------------------------

--- A red group whose units stand at that point, of that category; the test moves it by changing the point.
--- @return table the group's units
local function redGroup(name, point, category)
  local units = { unitAt(point, { category = category }) }
  dcs_mocks.addGroup(name, {
    _coalition = coalition.side.RED,
    getUnits = function()
      return units
    end,
  })
  return units
end

local OUTSIDE, INSIDE = 90000, 72000

local function look(seen, ground, ceiling)
  return veafCampaignDirected.countEntries("Golan", ground ~= false, ceiling, seen)
end

function TestDirectedAttack:test_a_polygon_aims_at_the_mean_of_its_corners_and_holds_what_is_inside()
  local triangle = { name = "Golan", points = { { lat = 0, lon = 0 }, { lat = 30000, lon = 0 }, { lat = 0, lon = 30000 } } }
  startWithAreas(nil, nil, { triangle })
  local area = veafCampaignDirected.areaIndex.Golan
  luaunit.assertEquals(veafCampaignDirected.areaCenter("Golan").point, { x = 10000, y = 0, z = 10000 })
  luaunit.assertTrue(veafCampaignDirected.inArea(area, { x = 5000, z = 5000 }))
  luaunit.assertFalse(veafCampaignDirected.inArea(area, { x = 20000, z = 20000 }))
end

function TestDirectedAttack:test_a_ground_group_entering_is_counted_once_and_told_with_its_position()
  startWithAreas()
  local seen, point = {}, { x = OUTSIDE, z = 5000 }
  redGroup("red column", point)
  luaunit.assertEquals(look(seen), 0)
  point.x = INSIDE
  luaunit.assertEquals(look(seen), 1)
  luaunit.assertEquals(look(seen), 0) -- still inside: the same entry
  luaunit.assertEquals(#dcs_mocks.messagesContaining("Enemy entered Golan (ground): MGRS"), 1)
end

function TestDirectedAttack:test_a_group_first_seen_inside_is_not_an_entry()
  -- a garrison that stands there, a zone woken up, the first look after a restart
  startWithAreas()
  local seen = {}
  redGroup("garrison", { x = INSIDE, z = 5000 })
  luaunit.assertEquals(look(seen), 0)
  luaunit.assertEquals(look(seen), 0)
end

function TestDirectedAttack:test_a_group_that_vanished_inside_and_spawns_there_again_is_not_an_entry()
  startWithAreas()
  local seen = {}
  redGroup("garrison", { x = INSIDE, z = 5000 })
  look(seen)
  dcs_mocks.removeGroup("garrison") -- its zone goes to sleep
  look(seen)
  redGroup("garrison", { x = INSIDE, z = 5000 }) -- and wakes up
  luaunit.assertEquals(look(seen), 0)
end

function TestDirectedAttack:test_a_late_activated_group_is_not_there_yet()
  startWithAreas()
  local seen, point = {}, { x = OUTSIDE, z = 5000 }
  local units = redGroup("late", point)
  look(seen)
  point.x = INSIDE
  units[1].isActive = function()
    return false
  end
  luaunit.assertEquals(look(seen), 0)
end

function TestDirectedAttack:test_a_group_that_leaves_and_comes_back_enters_twice()
  startWithAreas()
  local seen, point = {}, { x = OUTSIDE, z = 5000 }
  redGroup("red column", point)
  look(seen)
  point.x = INSIDE
  luaunit.assertEquals(look(seen), 1)
  point.x = OUTSIDE
  look(seen)
  point.x = INSIDE
  luaunit.assertEquals(look(seen), 1)
end

function TestDirectedAttack:test_an_aircraft_counts_under_the_ceiling_only()
  startWithAreas()
  local low, high = { x = OUTSIDE, y = 200, z = 5000 }, { x = OUTSIDE, y = 3000, z = 5000 }
  redGroup("low", low, Unit.Category.AIRPLANE)
  redGroup("high", high, Unit.Category.HELICOPTER)
  local seen, noCeiling = {}, {}
  look(seen, true, 500)
  look(noCeiling, true, nil)
  low.x, high.x = INSIDE, INSIDE
  luaunit.assertEquals(look(seen, true, 500), 1)
  luaunit.assertEquals(look(noCeiling, true, nil), 0) -- no ceiling: aircraft never count
end

function TestDirectedAttack:test_ground_units_do_not_count_when_the_watch_is_for_the_air()
  startWithAreas()
  local seen, point = {}, { x = OUTSIDE, z = 5000 }
  redGroup("red column", point)
  look(seen, false, 500)
  point.x = INSIDE
  luaunit.assertEquals(look(seen, false, 500), 0)
end

function TestDirectedAttack:test_a_campaign_convoy_entering_is_detected()
  startWithAreas()
  local detected = {}
  veafCampaignEconomy.detectConvoy = function(record)
    table.insert(detected, record.name)
  end
  table.insert(veafCampaign.convoys, { name = "red column", side = "red", alive = { "T-72B" } })
  local seen, point = {}, { x = OUTSIDE, z = 5000 }
  redGroup("red column", point)
  look(seen)
  point.x = INSIDE
  look(seen)
  luaunit.assertEquals(detected, { "red column" })
end

--- A `deny_area` on Golan for 30 minutes, at most `entries` enemy entries.
local function denyGolan(entries, ceiling)
  return {
    { kind = "deny_area", target = "Golan", hold_seconds = 1800, limit = entries, ground = true, ceiling = ceiling },
    { kind = "capture", zones = { "Zugdidi" } },
  }
end

function TestDirectedAttack:test_an_area_kept_long_enough_is_denied()
  startWithAreas(nil, denyGolan(1))
  local point = { x = OUTSIDE, z = 5000 }
  redGroup("red column", point)
  evaluateAt(0)
  point.x = INSIDE
  evaluateAt(600)
  luaunit.assertStrContains(veafCampaignObjectives.situationLine(1), "(1 enemy entry(ies), 1 at most)")
  luaunit.assertEquals(veafCampaignObjectives.label(1), "keep the enemy out of Golan for 30 min")
  evaluateAt(1800)
  luaunit.assertTrue(veafCampaignObjectives.states[1].met)
end

function TestDirectedAttack:test_an_area_with_a_garrison_inside_at_the_start_is_not_failed()
  startWithAreas(nil, denyGolan(0))
  redGroup("garrison", { x = INSIDE, z = 5000 })
  evaluateAt(0)
  evaluateAt(60)
  luaunit.assertNotEquals(veafCampaignObjectives.states[1].failed, true)
end

function TestDirectedAttack:test_an_area_past_its_entries_is_failed_for_good()
  startWithAreas(nil, denyGolan(0, 500))
  local point = { x = OUTSIDE, y = 100, z = 5000 }
  redGroup("raid", point, Unit.Category.AIRPLANE)
  evaluateAt(0)
  point.x = INSIDE
  evaluateAt(60)
  luaunit.assertTrue(veafCampaignObjectives.states[1].failed)
  evaluateAt(3600)
  luaunit.assertFalse(veafCampaignObjectives.states[1].met)
end

-- ---------------------------------------------------------------------------
-- Humanitarian convoys (ticket 02)
-- ---------------------------------------------------------------------------

local UN1 = { name = "UN 1", from = "Kobuleti", to = "Poti", at = 600, vehicles = 4 }

--- The campaign with its humanitarian convoys and their objectives; `spawnConvoy` stands each convoy's trucks at one
--- point, `self.road[name]`, that a test moves and whose units a test kills.
local function startWithConvoys(self, convoys, objectives, attacks)
  self.road = {}
  local this = self
  veafSpawn.spawnConvoy = function(start, name, ...)
    local types = select(17, ...)
    local country = select(3, ...)
    local road = { point = { x = start.x, y = 0, z = start.z }, units = {}, country = country, start = start }
    for _, typeName in ipairs(types) do
      table.insert(road.units, unitAt(road.point, { type = typeName }))
    end
    this.road[name] = road
    dcs_mocks.addGroup(name, {
      _coalition = BLUE,
      getUnits = function()
        return road.units
      end,
    })
    return name
  end
  veafCampaign.data = data(attacks, nil, objectives)
  veafCampaign.data.humanitarian_convoys = convoys or { UN1 }
  veafCampaign.initialize()
end

local function escortUN1(arrive)
  return { { kind = "escort_convoy", target = "UN 1", limit = arrive or 3 }, { kind = "capture", zones = { "Zugdidi" } } }
end

--- Kill `count` of the convoy's trucks.
local function hit(road, count)
  for _ = 1, count do
    table.remove(road.units)
  end
end

function TestDirectedAttack:test_a_humanitarian_convoy_leaves_at_its_time()
  startWithConvoys(self)
  beat(599)
  luaunit.assertNil(self.road["UN 1"])
  beat(600)
  local road = self.road["UN 1"]
  luaunit.assertEquals(#road.units, 4)
  luaunit.assertEquals(veafCampaignDirected.convoys["UN 1"].status, "road")
  luaunit.assertEquals(#dcs_mocks.messagesContaining("The humanitarian convoy UN 1 leaves"), 1)
  -- outside the AI's convoys: `convoy_timeout` and the refunds of a restart never see it
  luaunit.assertEquals(#veafCampaign.convoys, 0)
end

function TestDirectedAttack:test_a_humanitarian_convoy_flies_the_country_it_can()
  startWithConvoys(self)
  beat(600)
  -- the peacekeepers are not in the players' coalition of the mocks: the coalition's own country
  luaunit.assertEquals(self.road["UN 1"].country, veaf.getCountryForCoalition(BLUE))
  local coalitionFor = veaf.getCoalitionForCountry
  veaf.getCoalitionForCountry = function(name, asNumber)
    return name == "UN_PEACEKEEPERS" and BLUE or coalitionFor(name, asNumber)
  end
  luaunit.assertEquals(veafCampaignDirected.humanitarianCountry(UN1), "UN_PEACEKEEPERS")
  veaf.getCoalitionForCountry = coalitionFor
end

function TestDirectedAttack:test_a_convoy_arriving_with_enough_vehicles_meets_its_objective()
  startWithConvoys(self, nil, escortUN1(3))
  beat(600)
  local road = self.road["UN 1"]
  hit(road, 1)
  road.point.x = 49000
  beat(900)
  luaunit.assertEquals(veafCampaignDirected.convoys["UN 1"].status, "arrived")
  luaunit.assertTrue(veafCampaignObjectives.states[1].met)
  luaunit.assertEquals(#dcs_mocks.messagesContaining("arrived: 3 vehicle(s) of 4"), 1)
end

function TestDirectedAttack:test_a_convoy_with_too_few_vehicles_left_fails_its_objective()
  startWithConvoys(self, nil, escortUN1(3))
  beat(600)
  hit(self.road["UN 1"], 2)
  beat(700)
  evaluateAt(700)
  luaunit.assertTrue(veafCampaignObjectives.states[1].failed)
end

function TestDirectedAttack:test_a_convoy_destroyed_fails_its_objective()
  startWithConvoys(self, nil, escortUN1(1))
  beat(600)
  hit(self.road["UN 1"], 4)
  beat(700)
  luaunit.assertEquals(veafCampaignDirected.convoys["UN 1"].status, "lost")
  luaunit.assertTrue(veafCampaignObjectives.states[1].failed)
end

function TestDirectedAttack:test_a_convoy_past_its_deadline_fails_its_objective()
  local late = { name = "UN 1", from = "Kobuleti", to = "Poti", at = 0, vehicles = 4, deadline = 1800 }
  startWithConvoys(self, { late }, escortUN1(1))
  beat(0)
  beat(1800)
  evaluateAt(1800)
  luaunit.assertNotEquals(veafCampaignObjectives.states[1].failed, true)
  beat(1801)
  evaluateAt(1801)
  luaunit.assertTrue(veafCampaignObjectives.states[1].failed)
end

function TestDirectedAttack:test_a_convoy_split_under_fire_still_counts_its_trucks()
  -- under fire, the convoy watch respawns the trucks of a convoy with armour in it as `<name> unarmed`
  -- (veafGroundAI, FEAT-CONVOY-UNDER-FIRE); then the armour dies
  local mixed = { name = "UN 1", from = "Kobuleti", to = "Poti", at = 600, vehicles = { "M 818", "M 818", "M 818", "M1126 Stryker ICV" } }
  startWithConvoys(self, { mixed }, escortUN1(3))
  beat(600)
  local road = self.road["UN 1"]
  local trucks = { road.units[1], road.units[2], road.units[3] }
  dcs_mocks.addGroup("UN 1 unarmed", {
    _coalition = BLUE,
    getUnits = function()
      return trucks
    end,
  })
  local groundAI = veafGroundAI
  veafGroundAI = { convoysByGroupName = { ["UN 1"] = { unarmedGroupName = "UN 1 unarmed" } } }
  road.units = {}
  beat(700)
  evaluateAt(700)
  local convoy = veafCampaignDirected.convoys["UN 1"]
  luaunit.assertEquals(convoy.status, "road")
  luaunit.assertNotEquals(veafCampaignObjectives.states[1].failed, true)
  luaunit.assertEquals(veafCampaignDirected.save().convoys["UN 1"].vehicles, { "M 818", "M 818", "M 818" })
  road.point.x = 49000
  beat(900)
  veafGroundAI = groundAI
  luaunit.assertEquals(convoy.status, "arrived")
  luaunit.assertTrue(veafCampaignObjectives.states[1].met)
end

function TestDirectedAttack:test_a_convoy_on_the_road_at_a_restart_leaves_again_from_where_it_stood()
  startWithConvoys(self, nil, escortUN1(1))
  beat(600)
  local road = self.road["UN 1"]
  hit(road, 1)
  road.point.x = 20000
  beat(1200)
  veafCampaign.writeState()
  timer.setTime(0)
  startWithConvoys(self, nil, escortUN1(1))
  local again = self.road["UN 1"]
  luaunit.assertEquals(#again.units, 3)
  luaunit.assertEquals(again.start.x, 20000)
  luaunit.assertEquals(veafCampaignDirected.convoys["UN 1"].elapsed, 600)
end

function TestDirectedAttack:test_a_convoy_arrived_stays_arrived_after_a_restart()
  startWithConvoys(self)
  beat(600)
  self.road["UN 1"].point.x = 50000
  beat(700)
  veafCampaign.writeState()
  self.road = {}
  startWithConvoys(self)
  luaunit.assertNil(self.road["UN 1"])
  luaunit.assertEquals(veafCampaignDirected.convoys["UN 1"].status, "arrived")
  luaunit.assertEquals(veafCampaignDirected.convoys["UN 1"].arrived, 4)
end

function TestDirectedAttack:test_a_strike_on_the_convoy_leaves_after_its_departure_toward_where_it_is()
  local attack = { target = { convoy = "UN 1" }, by = { "strike" }, at = 300 }
  startWithConvoys(self, nil, nil, { attack })
  beat(600)
  self.road["UN 1"].point.x = 15000
  beat(899)
  luaunit.assertEquals(#self.flights, 0)
  beat(900)
  luaunit.assertEquals(#self.flights, 1)
  luaunit.assertEquals(self.flights[1].params.target.x, 15000)
end

-- ---------------------------------------------------------------------------
-- The worst case of the rule (David, 2026-12-13)
-- ---------------------------------------------------------------------------

--- Every sortie lost at once, every ten minutes for six hours: neither stock ever goes under its reserve, and the
--- back-off holds the losses to a handful.
function TestDirectedAttack:test_six_hours_of_attacks_all_lost_at_once_never_empty_the_stocks()
  for _, settings in ipairs({ {}, { resources = { auto_share = 100 } } }) do
    self.flights, self.convoys = {}, {}
    veafCampaign.failures = {}
    timer.setTime(0)
    start({ { target = { zone = "Poti" }, by = { "convoy", "strike" }, at = 0, every = 600 } }, settings)
    local reserve = veafCampaign.setting("resources", "reserve")
    for now = 0, 6 * 3600, 60 do
      local flights, convoys = #self.flights, #self.convoys
      beat(now)
      if #self.flights > flights then
        loseLastFlight(self)
      end
      if #self.convoys > convoys then
        loseLastConvoy(self)
      end
      luaunit.assertTrue(veafCampaignLogistics.stock("red", "air") >= reserve, "air stock at " .. now)
      luaunit.assertTrue(veafCampaignLogistics.stock("red", "ground") >= reserve, "ground stock at " .. now)
    end
    -- two losses, then the target given up for an hour: about two attacks an hour at most
    luaunit.assertTrue(#self.flights <= 14, "flights " .. #self.flights)
    luaunit.assertTrue(#self.convoys <= 14, "convoys " .. #self.convoys)
    luaunit.assertTrue(#self.flights > 0)
  end
end

os.exit(luaunit.LuaUnit.run())
