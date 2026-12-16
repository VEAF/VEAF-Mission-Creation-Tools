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

--- A unit of the map at `x` metres north, `z` east, on the ground unless `y` says otherwise.
local function unitAt(unitName, typeName, side, x, z, player, y)
  local unit = shooter(unitName, typeName, side, player)
  unit.getPoint = function()
    return { x = x, y = y or 0, z = z or 0 }
  end
  return unit
end

--- The S_EVENT_HIT of a weapon DCS gives neither an object nor a name for, at `time`.
local function unnamedHit(time, target, by, weaponName, weapon)
  dcs_mocks.currentTime = time
  veafCampaign.onWeaponHit({
    type = { id = world.event.S_EVENT_HIT, name = "S_EVENT_HIT" },
    weaponName = weaponName,
    weapon = weapon,
    dcsInitiator = by,
    dcsTarget = target,
  })
end

--- The gun of a unit starts (or stops) firing at `time`.
local function gun(time, by, stops)
  dcs_mocks.currentTime = time
  local name = stops and "S_EVENT_SHOOTING_END" or "S_EVENT_SHOOTING_START"
  veafCampaign.onGunFire({ type = { id = world.event[name], name = name }, dcsInitiator = by })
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
  luaunit.assertEquals(events["veafCampaign.onGunFire"], { "S_EVENT_SHOOTING_START", "S_EVENT_SHOOTING_END" })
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

-- ---------------------------------------------------------------------------
-- Hits DCS names no weapon for (ticket 05). The times are those of the Campagne server's logs.
-- ---------------------------------------------------------------------------

--- The F-16C that fires the mod's missiles, far from what it hits.
local function harmShooter()
  return unitAt("Viper 1-1", "F-16C_50", BLUE, 20000, 0, "Zip", 8000)
end

function TestCampaignWeapons:test_an_unnamed_weapon_is_an_impact_where_it_hit()
  unnamedHit(6122.209, unitAt("Homs sam-1", "RPC_5N62V", RED, 60000), harmShooter())
  local impacts = veafCampaign.sitacTable(true).impacts
  luaunit.assertEquals(#impacts, 1)
  local impact = impacts[1]
  luaunit.assertEquals(impact.category, "unknown")
  luaunit.assertNil(impact.name)
  luaunit.assertNil(impact.type)
  luaunit.assertNil(impact.firedAt)
  luaunit.assertAlmostEquals(impact.lat, 36.6, 1e-9)
  luaunit.assertEquals(impact.at, 6122.209)
  luaunit.assertEquals(impact.shooter, "Zip")
  luaunit.assertEquals(impact.shooterType, "F-16C_50")
  luaunit.assertEquals(impact.side, "blue")
  luaunit.assertEquals(impact.count, 1)
  luaunit.assertEquals(impact.target, { type = "RPC_5N62V", side = "red" })
end

function TestCampaignWeapons:test_an_empty_weapon_name_is_no_name()
  unnamedHit(10, unitAt("Homs sam-1", "RPC_5N62V", RED, 60000), harmShooter(), "")
  luaunit.assertEquals(#veafCampaign.missionImpacts, 1)
end

function TestCampaignWeapons:test_the_hits_of_one_strike_are_one_impact()
  local post = unitAt("Homs sam-1", "RPC_5N62V", RED, 60000)
  local generator = unitAt("Homs sam-2", "generator_5i57", RED, 60040)
  for _, time in ipairs({ 6122.209, 6122.209, 6122.664, 6122.982 }) do
    unnamedHit(time, post, harmShooter())
    unnamedHit(time, generator, harmShooter())
  end
  luaunit.assertEquals(#veafCampaign.missionImpacts, 1)
  luaunit.assertEquals(veafCampaign.missionImpacts[1].target.type, "RPC_5N62V")
end

function TestCampaignWeapons:test_two_targets_two_shooters_or_two_moments_are_two_strikes()
  local post = unitAt("Homs sam-1", "RPC_5N62V", RED, 60000)
  unnamedHit(100, post, harmShooter())
  unnamedHit(100.5, unitAt("Homs sam-4", "RLS_19J6", RED, 60500), harmShooter())
  luaunit.assertEquals(#veafCampaign.missionImpacts, 2)
  unnamedHit(100.5, post, unitAt("Viper 1-2", "F-16C_50", BLUE, 20000, 0, "Paluche", 8000))
  luaunit.assertEquals(#veafCampaign.missionImpacts, 3)
  unnamedHit(120, post, harmShooter())
  luaunit.assertEquals(#veafCampaign.missionImpacts, 4)
end

function TestCampaignWeapons:test_a_hit_with_no_shooter_is_no_impact()
  -- the ZIL-131 burning next to the radar, t=6122.238
  unnamedHit(6122.238, unitAt("Homs sam-3", "ZIL-131 KUNG", RED, 60000), nil)
  luaunit.assertEquals(veafCampaign.missionImpacts, {})
end

function TestCampaignWeapons:test_a_weapon_object_that_names_nothing_is_no_weapon()
  -- GIVEN the hit of a combat log of 2026-11-16 (t=2641.41): a weapon object, but no type and no name
  local nothing = {
    getTypeName = function()
      error("no such object")
    end,
  }
  -- WHEN a pilot's hit comes with one
  unnamedHit(10, unitAt("Homs sam-1", "RPC_5N62V", RED, 60000), harmShooter(), nil, nothing)
  -- THEN it is an unknown weapon's
  luaunit.assertEquals(#veafCampaign.missionImpacts, 1)
  luaunit.assertEquals(veafCampaign.missionImpacts[1].category, "unknown")
end

function TestCampaignWeapons:test_a_hit_whose_weapon_is_a_unit_is_no_impact()
  -- GIVEN DCS gives the unit that rammed, or blew up beside, another one as the weapon (combat logs of November 2026)
  local tank = unitAt("Homs armor-1", "Leopard-2", RED, 60000)
  unnamedHit(10, unitAt("Homs armor-2", "T-80UD", RED, 60500), tank, nil, tank)
  luaunit.assertEquals(veafCampaign.missionImpacts, {})
end

function TestCampaignWeapons:test_a_shooter_of_no_side_is_no_impact()
  -- GIVEN the map's own parked truck blows up and hits the next one: DCS gives it as the shooter (t=1118.827)
  local truck = unitAt("277373867", "KAMAZ-TENT-P_1", 0, 60000)
  unnamedHit(10, unitAt("277372975", "GAZ-66", 0, 60300), truck)
  luaunit.assertEquals(veafCampaign.missionImpacts, {})
end

function TestCampaignWeapons:test_a_bomb_that_named_its_target_hides_no_unknown_weapon()
  -- GIVEN a bomb whose hit DCS named: it opened nowhere, it burst on its target
  local bomb = weapon(7, "GBU_38", Weapon.Category.BOMB, 60000, 0, BLUE, "GBU-38")
  shot(bomb, self.viper)
  dcs_mocks.currentTime = 30
  hit(bomb, unitAt("Homs sam-2", "ZIL-135", RED, 60000))
  bomb:gone()
  veafCampaign.pollWeapons()
  luaunit.assertEquals(#veafCampaign.missionImpacts, 1)
  -- WHEN the same pilot's unknown missile hits 400 m away twenty seconds later, then another on the bomb's own target
  unnamedHit(50, unitAt("Homs sam-1", "RPC_5N62V", RED, 60400), harmShooter())
  unnamedHit(60, unitAt("Homs sam-3", "RLS_19J6", RED, 60000), harmShooter())
  -- THEN both are told
  luaunit.assertEquals(#veafCampaign.missionImpacts, 3)
end

function TestCampaignWeapons:test_the_target_dcs_names_replaces_a_guessed_one()
  -- GIVEN a bomb still falling, given the target of an unnamed hit under it
  local bomb = weapon(7, "GBU_38", Weapon.Category.BOMB, 60000, 2000, BLUE, "GBU-38")
  shot(bomb, self.viper)
  unnamedHit(10, unitAt("Homs sam-1", "RPC_5N62V", RED, 60000), harmShooter())
  -- WHEN DCS names what the bomb itself hits, then something else its blast reaches
  bomb.x, bomb.y = 60200, 0
  dcs_mocks.currentTime = 15
  hit(bomb, unitAt("Homs sam-2", "ZIL-135", RED, 60200))
  hit(bomb, unitAt("Homs sam-3", "Ural-375", RED, 60210))
  bomb:gone()
  veafCampaign.pollWeapons()
  -- THEN its impact is there
  local impact = veafCampaign.missionImpacts[1]
  luaunit.assertEquals(impact.target.type, "ZIL-135")
  luaunit.assertAlmostEquals(impact.lat, 36.602, 1e-9)
end

function TestCampaignWeapons:test_a_rocket_salvo_whose_first_hit_is_named_keeps_its_other_rockets()
  local rocket = weapon(7, "HYDRA_70_M151", Weapon.Category.ROCKET, 60000, 0, BLUE, "Hydra 70")
  shot(rocket, self.viper)
  hit(rocket, unitAt("Homs sam-2", "ZIL-135", RED, 60000))
  rocket:gone()
  -- another rocket of the pod lands 400 m further
  unnamedHit(1, unitAt("Homs sam-3", "Ural-375", RED, 60400), harmShooter())
  veafCampaign.pollWeapons()
  unnamedHit(2, unitAt("Homs sam-4", "Ural-375", RED, 60500), harmShooter())
  luaunit.assertEquals(#veafCampaign.missionImpacts, 1)
end

function TestCampaignWeapons:test_a_named_gun_is_no_impact()
  unnamedHit(10, harmShooter(), unitAt("Homs aaa-1", "Gepard", RED, 60000), "35mm HE")
  luaunit.assertEquals(veafCampaign.missionImpacts, {})
end

function TestCampaignWeapons:test_a_players_gun_run_is_no_impact()
  -- the M-61 of a player: fires from 6107.22 to 6108.06, its shells hit from 6107.53 to 6108.80
  local bmp = unitAt("Minakh garrison-1", "BMP-3", RED, 60000)
  gun(6107.22, harmShooter())
  unnamedHit(6107.529, bmp, harmShooter())
  gun(6108.06, harmShooter(), true)
  unnamedHit(6108.161, bmp, harmShooter())
  unnamedHit(6108.803, bmp, harmShooter())
  luaunit.assertEquals(veafCampaign.missionImpacts, {})
  -- long after it, the same aircraft's missile is one; another aircraft's gun says nothing of it either
  gun(6200, unitAt("Viper 1-2", "F-16C_50", BLUE, 20000))
  unnamedHit(6200, bmp, harmShooter())
  luaunit.assertEquals(#veafCampaign.missionImpacts, 1)
end

function TestCampaignWeapons:test_a_gun_whose_end_never_came_stops_explaining_hits()
  gun(100, harmShooter()) -- shot down while it fired: no S_EVENT_SHOOTING_END
  unnamedHit(400, unitAt("Homs sam-1", "RPC_5N62V", RED, 60000), harmShooter())
  luaunit.assertEquals(#veafCampaign.missionImpacts, 1)
end

function TestCampaignWeapons:test_a_collision_is_no_impact()
  local truck = unitAt("Minakh garrison-1", "Ural-375", RED, 60000)
  unnamedHit(10, truck, unitAt("Viper 1-1", "F-16C_50", BLUE, 60015, 0, "Zip", 5))
  luaunit.assertEquals(veafCampaign.missionImpacts, {})
  -- right above it is not into it
  unnamedHit(20, truck, unitAt("Viper 1-1", "F-16C_50", BLUE, 60015, 0, "Zip", 3000))
  luaunit.assertEquals(#veafCampaign.missionImpacts, 1)
end

function TestCampaignWeapons:test_an_unnamed_hit_gives_the_followed_missile_its_target()
  -- the AGM-65F fired at 3378.99 and whose hit at 3397.83 had no weapon, then the truck next to it
  local missile = weapon(7, "AGM_65F", Weapon.Category.MISSILE, 59000, 900, BLUE, "AGM-65F")
  dcs_mocks.currentTime = 3378.99
  shot(missile, self.viper)
  missile:gone()
  unnamedHit(3397.829, unitAt("Minakh garrison-1", "CHAP_T64BV", RED, 60000), harmShooter())
  unnamedHit(3397.829, unitAt("Minakh garrison-2", "ZIL-135", RED, 60050), harmShooter())
  dcs_mocks.runScheduled(3398)
  luaunit.assertEquals(#veafCampaign.missionImpacts, 1)
  local impact = veafCampaign.missionImpacts[1]
  luaunit.assertEquals(impact.category, "missile")
  luaunit.assertEquals(impact.target.type, "CHAP_T64BV")
  luaunit.assertAlmostEquals(impact.lat, 36.6, 1e-9)
end

function TestCampaignWeapons:test_an_unnamed_hit_just_after_the_impact_gives_it_its_target()
  local missile = weapon(7, "AIM_120C", Weapon.Category.MISSILE, 59900, 900, BLUE)
  shot(missile, self.viper)
  missile:gone()
  dcs_mocks.runScheduled(1)
  luaunit.assertNil(veafCampaign.missionImpacts[1].target)
  unnamedHit(1.2, unitAt("Fulcrum", "MiG-29S", RED, 60000, 0, nil, 900), harmShooter())
  luaunit.assertEquals(#veafCampaign.missionImpacts, 1)
  luaunit.assertEquals(veafCampaign.missionImpacts[1].target.type, "MiG-29S")
end

function TestCampaignWeapons:test_the_submunitions_of_a_cluster_bomb_are_no_second_impact()
  -- the CBU-97 released at 5653.257: its submunitions hit from 5682.19 to 5688.28, with no weapon
  local bomb = weapon(7, "CBU_97", Weapon.Category.BOMB, 59500, 500, BLUE, "CBU-97")
  dcs_mocks.currentTime = 5653.257
  shot(bomb, self.viper)
  bomb:gone()
  dcs_mocks.runScheduled(5670)
  for index, time in ipairs({ 5682.191, 5682.56, 5684.59, 5686.294, 5688.277 }) do
    unnamedHit(time, unitAt("Minakh garrison-" .. index, "Ural-375", RED, 60000 + index * 100), harmShooter())
  end
  luaunit.assertEquals(#veafCampaign.missionImpacts, 1)
  luaunit.assertEquals(veafCampaign.missionImpacts[1].category, "bomb")
  luaunit.assertEquals(veafCampaign.missionImpacts[1].target.type, "Ural-375")
end

function TestCampaignWeapons:test_a_followed_weapon_explains_only_its_shooters_hits_near_it()
  local flying = weapon(7, "AGM_88", Weapon.Category.MISSILE, 58500, 900, BLUE)
  shot(flying, self.viper) -- still in flight, 1.5 km short of the target
  unnamedHit(0.5, unitAt("Homs sam-1", "RPC_5N62V", RED, 60000), harmShooter())
  luaunit.assertEquals(#veafCampaign.missionImpacts, 1)
  luaunit.assertNil(veafCampaign.weaponsInFlight[1].target)
  flying.x = 60000
  unnamedHit(0.6, unitAt("Homs sam-1", "RPC_5N62V", RED, 60000), unitAt("Viper 1-2", "F-16C_50", BLUE, 20000))
  luaunit.assertEquals(#veafCampaign.missionImpacts, 2)
  luaunit.assertNil(veafCampaign.weaponsInFlight[1].target)
end

function TestCampaignWeapons:test_a_new_mission_forgets_the_strikes_and_the_guns()
  local post = unitAt("Homs sam-1", "RPC_5N62V", RED, 60000)
  unnamedHit(10, post, harmShooter())
  gun(10, unitAt("Viper 1-2", "F-16C_50", BLUE, 20000))
  veafCampaign.initialize()
  unnamedHit(10.5, post, harmShooter())
  unnamedHit(10.5, post, unitAt("Viper 1-2", "F-16C_50", BLUE, 20000))
  luaunit.assertEquals(#veafCampaign.missionImpacts, 2)
end

os.exit(luaunit.LuaUnit.run())
