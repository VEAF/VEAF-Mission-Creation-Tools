--- Tests for veafCampaign.lua's weapons in flight and their impacts (FEAT-CAMPAIGN-SITAC-WEAPONS 01): the mission follows
--- each missile, bomb and rocket salvo fired, sends them with the live feed while a lease runs, and records where each one
--- ended in the `sitac` block, for the running mission only.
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

--- A campaign of two zones with no garrison: the tests look at the weapons alone.
local function campaignData()
  return {
    format_version = 1,
    campaign = "Bouclier de l'Oronte",
    mission = 1,
    persistent = false,
    player_side = "blue",
    dynamic = {},
    zones = {
      { name = "Minakh", x = 0, z = 0, radius = 2000, owner = "neutral", size = { size = 1, defense = 1, armor = 1 } },
      { name = "Anadan", x = 50000, z = 0, radius = 2000, owner = "neutral", size = { size = 1, defense = 1, armor = 1 } },
    },
    connections = { { "Minakh", "Anadan" } },
    sides = {},
  }
end

--- A unit that fires: its name, type, side and, for a human, the player's name.
local function shooter(unitName, typeName, side, player)
  return {
    getName = function()
      return unitName
    end,
    getTypeName = function()
      return typeName
    end,
    getCoalition = function()
      return side
    end,
    getPlayerName = function()
      return player
    end,
  }
end

--- A DCS weapon at `x` metres north, `y` high, flying east at 300 m/s; `gone()` makes it no longer exist.
local function weapon(id, typeName, category, x, y, side, displayName)
  local object = { id_ = id, alive = true, x = x, y = y, z = 0 }
  object.isExist = function(self)
    return self.alive
  end
  object.getPoint = function(self)
    if not self.alive then
      error("the weapon no longer exists")
    end
    return { x = self.x, y = self.y, z = self.z }
  end
  object.getPosition = function(self)
    return { p = { x = self.x, y = self.y, z = self.z }, x = { x = 0, y = 0, z = 1 } }
  end
  object.getVelocity = function()
    return { x = 0, y = 0, z = 300 }
  end
  object.getDesc = function()
    return { category = category, displayName = displayName }
  end
  object.getTypeName = function()
    return typeName
  end
  object.getCoalition = function()
    return side
  end
  object.gone = function(self)
    self.alive = false
  end
  return object
end

local BLUE, RED = coalition.side.BLUE, coalition.side.RED

local function shot(fired, by)
  veafCampaign.onWeaponShot({ type = { id = world.event.S_EVENT_SHOT, name = "S_EVENT_SHOT" }, weapon = fired, dcsInitiator = by })
end

local function hit(fired, target)
  veafCampaign.onWeaponHit({ type = { id = world.event.S_EVENT_HIT, name = "S_EVENT_HIT" }, weapon = fired, dcsTarget = target })
end

TestCampaignWeapons = {}

function TestCampaignWeapons:setUp()
  dcs_mocks.reset()
  self.saved = {
    callbacks = veafEventHandler.callbacks,
    LOtoLL = coord.LOtoLL,
    mission = env.mission,
    economy = veafCampaignEconomy,
    logistics = veafCampaignLogistics,
    getPlayers = coalition.getPlayers,
    dcsbot = dcsbot,
  }
  veafEventHandler.callbacks = {}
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
  veafCampaign.listeners = {}
  veafCampaign.data = campaignData()
  veafCampaign.initialize()
  dcs_mocks.scheduledTasks = {} -- the module's own beat: these tests run the weapons alone
  self.viper = shooter("Viper 1-1", "F-16C_50", BLUE, "Zip")
end

function TestCampaignWeapons:tearDown()
  veafEventHandler.callbacks = self.saved.callbacks
  coord.LOtoLL = self.saved.LOtoLL
  env.mission = self.saved.mission
  veafCampaignEconomy, veafCampaignLogistics = self.saved.economy, self.saved.logistics
  coalition.getPlayers = self.saved.getPlayers
  dcsbot = self.saved.dcsbot
  veafCampaign.data = nil
  veafCampaign.listeners = {}
end

--- The `weapons` of every live players message, in order.
function TestCampaignWeapons:liveWeapons()
  local list = {}
  for _, message in ipairs(self.sent) do
    if message.command == "campaignLivePlayers" then
      table.insert(list, message.weapons)
    end
  end
  return list
end

-- ---------------------------------------------------------------------------
-- The wiring
-- ---------------------------------------------------------------------------

function TestCampaignWeapons:test_the_shot_and_hit_events_are_listened_to()
  local events = {}
  for _, callback in ipairs(veafEventHandler.callbacks) do
    events[callback.name] = callback.events
  end
  luaunit.assertEquals(events["veafCampaign.onWeaponShot"], { "S_EVENT_SHOT" })
  luaunit.assertEquals(events["veafCampaign.onWeaponHit"], { "S_EVENT_HIT" })
end

-- ---------------------------------------------------------------------------
-- In flight
-- ---------------------------------------------------------------------------

function TestCampaignWeapons:test_a_missile_in_flight_goes_with_the_live_players()
  shot(weapon(7, "AGM_88", Weapon.Category.MISSILE, 50000, 6000, BLUE, "AGM-88C HARM"), self.viper)
  veafCampaign.realtimeLease(60)
  dcs_mocks.runScheduled(0)
  local weapons = self:liveWeapons()[1]
  luaunit.assertEquals(#weapons, 1)
  local missile = weapons[1]
  luaunit.assertEquals(missile.type, "AGM_88")
  luaunit.assertEquals(missile.name, "AGM-88C HARM")
  luaunit.assertEquals(missile.category, "missile")
  luaunit.assertEquals(missile.shooter, "Zip")
  luaunit.assertEquals(missile.shooterType, "F-16C_50")
  luaunit.assertEquals(missile.side, "blue")
  luaunit.assertEquals(missile.count, 1)
  luaunit.assertAlmostEquals(missile.latitude, 36.5, 1e-9)
  luaunit.assertAlmostEquals(missile.longitude, 37, 1e-9)
  luaunit.assertEquals(missile.altitude, 6000)
  luaunit.assertAlmostEquals(missile.heading, 90, 0.01)
  luaunit.assertAlmostEquals(missile.speed, 300, 1e-9)
  luaunit.assertNotNil(missile.id)
end

function TestCampaignWeapons:test_an_ai_shooter_is_named_by_its_unit()
  shot(weapon(7, "SA9M311", Weapon.Category.MISSILE, 0, 100, RED), shooter("Anadan garrison-3", "2S6 Tunguska", RED))
  veafCampaign.realtimeLease(60)
  dcs_mocks.runScheduled(0)
  local missile = self:liveWeapons()[1][1]
  luaunit.assertEquals(missile.shooter, "Anadan garrison-3")
  luaunit.assertEquals(missile.side, "red")
end

function TestCampaignWeapons:test_without_a_lease_no_weapon_is_sent()
  shot(weapon(7, "AGM_88", Weapon.Category.MISSILE, 50000, 6000, BLUE), self.viper)
  dcs_mocks.runScheduled(10)
  luaunit.assertEquals(self.sent, {})
end

function TestCampaignWeapons:test_shells_are_not_followed()
  shot(weapon(7, "weapons.shells.2A38_30_HE", Weapon.Category.SHELL, 0, 0, RED), shooter("Anadan garrison-3", "2S6 Tunguska", RED))
  luaunit.assertEquals(veafCampaign.weaponsInFlight, {})
  luaunit.assertEquals(next(dcs_mocks.scheduledTasks), nil)
end

function TestCampaignWeapons:test_a_weapon_gone_leaves_the_live_list()
  local missile = weapon(7, "AGM_88", Weapon.Category.MISSILE, 50000, 6000, BLUE)
  shot(missile, self.viper)
  veafCampaign.realtimeLease(60)
  dcs_mocks.runScheduled(0)
  missile:gone()
  dcs_mocks.runScheduled(2)
  local sends = self:liveWeapons()
  luaunit.assertEquals(#sends[1], 1)
  luaunit.assertEquals(sends[#sends], {})
end

-- ---------------------------------------------------------------------------
-- Rocket salvos
-- ---------------------------------------------------------------------------

function TestCampaignWeapons:test_a_rocket_salvo_is_one_weapon_with_its_count()
  for id = 1, 19 do
    dcs_mocks.currentTime = id * 0.05
    shot(weapon(id, "HYDRA_70_M151", Weapon.Category.ROCKET, 1000, 500, BLUE, "Hydra 70 M151"), self.viper)
  end
  luaunit.assertEquals(#veafCampaign.weaponsInFlight, 1)
  luaunit.assertEquals(veafCampaign.weaponsInFlight[1].count, 19)
end

function TestCampaignWeapons:test_rockets_of_two_shooters_or_two_passes_are_two_salvos()
  local other = shooter("Viper 1-2", "F-16C_50", BLUE, "Paluche")
  shot(weapon(1, "HYDRA_70_M151", Weapon.Category.ROCKET, 1000, 500, BLUE), self.viper)
  shot(weapon(2, "HYDRA_70_M151", Weapon.Category.ROCKET, 1000, 500, BLUE), other)
  dcs_mocks.currentTime = 5 -- the next pass, well after the window
  shot(weapon(3, "HYDRA_70_M151", Weapon.Category.ROCKET, 1000, 500, BLUE), self.viper)
  luaunit.assertEquals(#veafCampaign.weaponsInFlight, 3)
end

function TestCampaignWeapons:test_the_salvo_window_is_a_setting()
  veafCampaign.data.dynamic.shots = { salvo_seconds = 0.1 }
  shot(weapon(1, "HYDRA_70_M151", Weapon.Category.ROCKET, 1000, 500, BLUE), self.viper)
  dcs_mocks.currentTime = 0.5
  shot(weapon(2, "HYDRA_70_M151", Weapon.Category.ROCKET, 1000, 500, BLUE), self.viper)
  luaunit.assertEquals(#veafCampaign.weaponsInFlight, 2)
end

function TestCampaignWeapons:test_bombs_are_never_grouped()
  shot(weapon(1, "Mk_82", Weapon.Category.BOMB, 1000, 500, BLUE), self.viper)
  shot(weapon(2, "Mk_82", Weapon.Category.BOMB, 1000, 500, BLUE), self.viper)
  luaunit.assertEquals(#veafCampaign.weaponsInFlight, 2)
end

-- ---------------------------------------------------------------------------
-- The cost of a burst
-- ---------------------------------------------------------------------------

function TestCampaignWeapons:test_weapons_beyond_the_cap_are_not_followed()
  veafCampaign.data.dynamic.shots = { max_in_flight = 2 }
  for id = 1, 5 do
    shot(weapon(id, "AIM_120C", Weapon.Category.MISSILE, 1000, 500, BLUE), self.viper)
  end
  luaunit.assertEquals(#veafCampaign.weaponsInFlight, 2)
end

function TestCampaignWeapons:test_the_poll_stops_when_nothing_flies()
  local missile = weapon(7, "AGM_88", Weapon.Category.MISSILE, 50000, 6000, BLUE)
  shot(missile, self.viper)
  luaunit.assertNotNil(next(dcs_mocks.scheduledTasks))
  missile:gone()
  dcs_mocks.runScheduled(5)
  luaunit.assertEquals(next(dcs_mocks.scheduledTasks), nil)
  -- a later shot starts it again
  shot(weapon(8, "AGM_88", Weapon.Category.MISSILE, 50000, 6000, BLUE), self.viper)
  luaunit.assertNotNil(next(dcs_mocks.scheduledTasks))
end

function TestCampaignWeapons:test_a_poll_that_raises_does_not_stop_the_tracking()
  local first = weapon(7, "AGM_88", Weapon.Category.MISSILE, 50000, 6000, BLUE)
  local second = weapon(8, "AGM_88", Weapon.Category.MISSILE, 70000, 6000, BLUE)
  shot(first, self.viper)
  shot(second, self.viper)
  local record, errors = veafCampaign.recordImpact, 0
  local logger = veaf.loggers.get(veafCampaign.Id)
  local logError = logger.error
  logger.error = function()
    errors = errors + 1
  end
  veafCampaign.recordImpact = function()
    error("boom")
  end
  first:gone()
  dcs_mocks.runScheduled(1) -- this poll raises on the first missile
  veafCampaign.recordImpact = record
  luaunit.assertEquals(#veafCampaign.weaponsInFlight, 1)
  luaunit.assertNotNil(next(dcs_mocks.scheduledTasks))
  -- the next poll still runs: it follows the second missile, then records its impact
  second.x = 75000
  dcs_mocks.runScheduled(2)
  luaunit.assertEquals(veafCampaign.weaponsInFlight[1].point.x, 75000)
  second:gone()
  dcs_mocks.runScheduled(3)
  logger.error = logError
  luaunit.assertEquals(#veafCampaign.weaponsInFlight, 0)
  luaunit.assertEquals(#veafCampaign.missionImpacts, 1)
  luaunit.assertEquals(errors, 1)
end

-- ---------------------------------------------------------------------------
-- Impacts
-- ---------------------------------------------------------------------------

function TestCampaignWeapons:test_a_weapon_gone_is_an_impact_at_its_last_position_without_a_lease()
  local missile = weapon(7, "AGM_88", Weapon.Category.MISSILE, 50000, 6000, BLUE, "AGM-88C HARM")
  shot(missile, self.viper)
  dcs_mocks.runScheduled(1) -- followed at 1 s
  missile.x, missile.y = 60000, 120
  dcs_mocks.runScheduled(2) -- seen there at 2 s
  missile:gone()
  dcs_mocks.runScheduled(3)
  luaunit.assertEquals(#veafCampaign.weaponsInFlight, 0)
  local impacts = veafCampaign.sitacTable(true).impacts
  luaunit.assertEquals(#impacts, 1)
  local impact = impacts[1]
  luaunit.assertAlmostEquals(impact.lat, 36.6, 1e-9)
  luaunit.assertAlmostEquals(impact.lon, 37, 1e-9)
  luaunit.assertEquals(impact.altitude, 120)
  luaunit.assertNotNil(impact.mgrs)
  luaunit.assertNotNil(impact.elevation)
  luaunit.assertEquals(impact.type, "AGM_88")
  luaunit.assertEquals(impact.name, "AGM-88C HARM")
  luaunit.assertEquals(impact.category, "missile")
  luaunit.assertEquals(impact.shooter, "Zip")
  luaunit.assertEquals(impact.shooterType, "F-16C_50")
  luaunit.assertEquals(impact.side, "blue")
  luaunit.assertEquals(impact.count, 1)
  luaunit.assertEquals(impact.firedAt, 0)
  luaunit.assertEquals(impact.at, 3)
  luaunit.assertNil(impact.target)
end

function TestCampaignWeapons:test_a_hit_says_what_was_hit_and_where()
  local missile = weapon(7, "AGM_88", Weapon.Category.MISSILE, 50000, 6000, BLUE)
  shot(missile, self.viper)
  missile.x, missile.y = 55000, 300
  hit(missile, shooter("Anadan sam-1", "Kub 1S91 str", RED))
  missile.x = 70000 -- what DCS says of the weapon after the hit does not move the impact
  missile:gone()
  dcs_mocks.runScheduled(1)
  local impact = veafCampaign.sitacTable(true).impacts[1]
  luaunit.assertAlmostEquals(impact.lat, 36.55, 1e-9)
  luaunit.assertEquals(impact.target, { type = "Kub 1S91 str", side = "red" })
end

function TestCampaignWeapons:test_a_human_hit_is_named()
  local missile = weapon(7, "R_73", Weapon.Category.MISSILE, 50000, 6000, RED)
  shot(missile, shooter("Fulcrum", "MiG-29A", RED))
  hit(missile, self.viper)
  missile:gone()
  dcs_mocks.runScheduled(1)
  luaunit.assertEquals(veafCampaign.sitacTable(true).impacts[1].target, { type = "F-16C_50", side = "blue", player = "Zip" })
end

function TestCampaignWeapons:test_a_hit_of_a_weapon_not_followed_is_ignored()
  hit(weapon(7, "weapons.shells.M61_20_HE", Weapon.Category.SHELL, 0, 0, BLUE), shooter("Anadan sam-1", "Kub 1S91 str", RED))
  luaunit.assertEquals(veafCampaign.sitacTable(true).impacts, {})
end

function TestCampaignWeapons:test_a_salvo_is_one_impact_with_its_count()
  local first = weapon(1, "HYDRA_70_M151", Weapon.Category.ROCKET, 1000, 500, BLUE)
  shot(first, self.viper)
  local second = weapon(2, "HYDRA_70_M151", Weapon.Category.ROCKET, 1000, 500, BLUE)
  shot(second, self.viper)
  hit(second, shooter("Anadan garrison-1", "T-72B", RED)) -- the second rocket hit: the salvo did
  first:gone()
  second:gone()
  dcs_mocks.runScheduled(1)
  local impacts = veafCampaign.sitacTable(true).impacts
  luaunit.assertEquals(#impacts, 1)
  luaunit.assertEquals(impacts[1].count, 2)
  luaunit.assertEquals(impacts[1].target.type, "T-72B")
end

function TestCampaignWeapons:test_the_impacts_are_capped_to_the_latest()
  veafCampaign.data.dynamic.shots = { max_impacts = 2 }
  for id = 1, 3 do
    local bomb = weapon(id, "Mk_82", Weapon.Category.BOMB, id * 1000, 0, BLUE)
    shot(bomb, self.viper)
    bomb:gone()
    dcs_mocks.runScheduled(id)
  end
  local impacts = veafCampaign.sitacTable(true).impacts
  luaunit.assertEquals(#impacts, 2)
  luaunit.assertAlmostEquals(impacts[1].lat, 36.02, 1e-9)
  luaunit.assertAlmostEquals(impacts[2].lat, 36.03, 1e-9)
end

function TestCampaignWeapons:test_a_new_mission_starts_with_no_impact()
  local bomb = weapon(1, "Mk_82", Weapon.Category.BOMB, 1000, 0, BLUE)
  shot(bomb, self.viper)
  bomb:gone()
  dcs_mocks.runScheduled(1)
  luaunit.assertEquals(#veafCampaign.sitacTable(true).impacts, 1)
  veafCampaign.initialize()
  luaunit.assertEquals(veafCampaign.sitacTable(true).impacts, {})
  luaunit.assertEquals(veafCampaign.weaponsInFlight, {})
end

os.exit(luaunit.LuaUnit.run())
