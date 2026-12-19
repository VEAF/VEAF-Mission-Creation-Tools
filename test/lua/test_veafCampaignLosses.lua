--- Tests for veafCampaign.lua's losses on the web map (FEAT-CAMPAIGN-SITAC-LOSSES 01): the `losses` list of the `sitac`
--- block keeps the destroyed garrison units (from their records), convoy vehicles and enemy AI aircraft (from the running
--- mission's dead and lost events), with the time of the loss and its killer when known, and `detected` by the rule of
--- the lot: the players' side losses, and the enemy ones of a zone detected now or that a player of the players' side
--- destroyed.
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
dofile(src .. "/veafGroundAI.lua")
dofile(src .. "/veafRadio.lua")
dofile(src .. "/veafLive.lua")
dofile(src .. "/veafCampaign.lua")

-- ---------------------------------------------------------------------------
-- Helpers
-- ---------------------------------------------------------------------------

--- A persistent campaign of one blue zone and one red zone, two garrison units each: blue flies, red is the enemy side.
local function persistentData()
  local function zone(name, owner, x)
    return {
      name = name,
      x = x,
      z = 0,
      radius = 2000,
      owner = owner,
      size = { size = 1, defense = 1, armor = 1, long_range_sam = false },
      garrison = {
        {
          name = name .. " garrison",
          units = {
            { type = "T-72B", x = x, z = 0, heading = 0, alive = true },
            { type = "ZSU-23-4 Shilka", x = x + 50, z = 0, heading = 0, alive = true },
          },
        },
      },
    }
  end
  return {
    format_version = 1,
    campaign = "Bouclier de l'Oronte",
    mission = 1,
    persistent = true,
    player_side = "blue",
    dynamic = {},
    zones = { zone("Minakh", "blue", 0), zone("Anadan", "red", 150000) },
    connections = { { "Minakh", "Anadan" } },
    sides = {},
  }
end

--- A DCS object as an event hands it over, `dcsInitiator`: its name, type, side, category and group, standing at `x`/`z`.
local function objectOf(name, typeName, side, category, groupName, x, z, player)
  local object = {}
  function object.getName()
    return name
  end
  function object.getTypeName()
    return typeName
  end
  function object.getCoalition()
    return side
  end
  function object.getDesc()
    return { category = category }
  end
  function object.getPlayerName()
    return player
  end
  function object.getGroup()
    return {
      getName = function()
        return groupName
      end,
    }
  end
  function object.getPoint()
    return { x = x, y = 0, z = z }
  end
  return object
end

--- A dead (or lost, or crash) event as veafEventHandler hands it over: the data table and the DCS object.
local function deathOf(object)
  return { initiator = { unitName = object.getName() }, dcsInitiator = object }
end

--- A kill event: `killer` the killer's DCS object, the target by its name.
local function killOf(killer, targetName)
  return { initiator = { unitName = killer.getName() }, dcsInitiator = killer, target = { unitName = targetName } }
end

local function garrisonName(zoneName, index)
  return veafCampaign.unitName(veafCampaign.zones[zoneName].entry.garrison[1], index)
end

--- A blue player in an F/A-18C, the killer of the tests.
local function bluePlayer()
  return objectOf("Paluche's Hornet", "FA-18C_hornet", coalition.side.BLUE, Unit.Category.AIRPLANE, "Blue flight", 0, 0, "Paluche")
end

--- A red AI tank, killer of a blue unit.
local function redTank()
  return objectOf("Red tank", "T-90", coalition.side.RED, Unit.Category.GROUND_UNIT, "Red armor", 0, 0, nil)
end

local function lossesOf(kind)
  local list = {}
  for _, loss in ipairs(veafCampaign.sitacLosses()) do
    if kind == nil or loss.kind == kind then
      table.insert(list, loss)
    end
  end
  return list
end

--- The real time of the tests, seconds since 1970 (2026-12-13 18:00 UTC).
local CLOCK = 1765648800

TestCampaignLosses = {}

function TestCampaignLosses:setUp()
  dcs_mocks.reset()
  self.saved = {
    fileSystem = veafCampaign.fileSystem,
    callbacks = veafEventHandler.callbacks,
    surface = land.getSurfaceType,
    LOtoLL = coord.LOtoLL,
    mission = env.mission,
    economy = veafCampaignEconomy,
    logistics = veafCampaignLogistics,
    support = veafSupport,
    getGroups = coalition.getGroups,
    getPlayers = coalition.getPlayers,
    wallClock = veafCampaign.wallClock,
  }
  veafEventHandler.callbacks = {}
  land.getSurfaceType = function()
    return land.SurfaceType.LAND
  end
  coord.LOtoLL = function(point)
    return 36 + point.x / 100000, 37 + point.z / 100000, 0
  end
  env.mission = { theatre = "Syria" }
  veafCampaignEconomy, veafCampaignLogistics, veafSupport = nil, nil, nil
  coalition.getGroups = function()
    return {}
  end
  coalition.getPlayers = function()
    return {}
  end
  veafCampaign.fileSystem = function()
    return nil, nil, "no file system in these tests"
  end
  veafCampaign.listeners = {}
  veafCampaign.saveParts = {}
  veafCampaign.data = persistentData()
  veafCampaign.initialize()
  -- spawned: a garrison unit is known by its DCS name once in the world
  veafCampaign.zones["Minakh"]:spawnGroup(1)
  veafCampaign.zones["Anadan"]:spawnGroup(1)
  dcs_mocks.scheduledTasks = {}
  veafCampaign.radarDetection = nil
  timer.setTime(1000)
  veafCampaign.wallClock = function()
    return CLOCK
  end
end

function TestCampaignLosses:tearDown()
  veafCampaign.fileSystem = self.saved.fileSystem
  veafEventHandler.callbacks = self.saved.callbacks
  land.getSurfaceType = self.saved.surface
  coord.LOtoLL = self.saved.LOtoLL
  env.mission = self.saved.mission
  veafCampaignEconomy, veafCampaignLogistics, veafSupport = self.saved.economy, self.saved.logistics, self.saved.support
  coalition.getGroups, coalition.getPlayers = self.saved.getGroups, self.saved.getPlayers
  veafCampaign.wallClock = self.saved.wallClock
  veafCampaign.data = nil
  veafCampaign.listeners = {}
  veafCampaign.saveParts = {}
  veafCampaign.convoys = {}
end

--- A red convoy on its way from Anadan to Minakh.
local function redConvoy()
  local record = { name = "Red convoy", side = "red", from = "Anadan", to = "Minakh", alive = { "BTR-80" } }
  veafCampaign.convoys = { record }
  return record
end

-- ---------------------------------------------------------------------------
-- Garrison losses
-- ---------------------------------------------------------------------------

function TestCampaignLosses:test_a_garrison_unit_destroyed_is_a_loss_at_its_wreck_with_its_time()
  local name = garrisonName("Anadan", 1)
  veafCampaign.onUnitDead(deathOf(objectOf(name, "T-72B", coalition.side.RED, Unit.Category.GROUND_UNIT, "Anadan garrison", 150100, 50)))
  local losses = lossesOf()
  luaunit.assertEquals(#losses, 1)
  local loss = losses[1]
  luaunit.assertEquals(loss.side, "red")
  luaunit.assertEquals(loss.kind, "garrison")
  luaunit.assertEquals(loss.type, "T-72B")
  luaunit.assertEquals(loss.role, veafCampaign.unitRole("T-72B"))
  luaunit.assertEquals(loss.group, "Anadan garrison")
  luaunit.assertEquals(loss.zone, "Anadan")
  luaunit.assertAlmostEquals(loss.lat, 37.501, 1e-9)
  luaunit.assertAlmostEquals(loss.lon, 37.0005, 1e-9)
  luaunit.assertEquals(loss.mgrs, "37S BV 12345 67890")
  luaunit.assertEquals(loss.at, 1000)
  luaunit.assertNil(loss.by, "no kill event: who destroyed it is not known")
end

function TestCampaignLosses:test_a_garrison_unit_lost_in_an_earlier_mission_is_at_its_record_without_time()
  veafCampaign.zones["Anadan"].entry.garrison[1].units[2].alive = false -- as the save brought it back
  local losses = lossesOf()
  luaunit.assertEquals(#losses, 1)
  luaunit.assertEquals(losses[1].type, "ZSU-23-4 Shilka")
  luaunit.assertAlmostEquals(losses[1].lat, 37.5005, 1e-9)
  luaunit.assertAlmostEquals(losses[1].lon, 37, 1e-9)
  luaunit.assertNil(losses[1].at)
  luaunit.assertNil(losses[1].by)
end

function TestCampaignLosses:test_a_unit_brought_back_leaves_the_losses()
  local name = garrisonName("Anadan", 1)
  veafCampaign.onUnitDead(deathOf(objectOf(name, "T-72B", coalition.side.RED, Unit.Category.GROUND_UNIT, "Anadan garrison", 150100, 50)))
  veafCampaign.onLossEvent(killOf(bluePlayer(), name))
  luaunit.assertEquals(#lossesOf(), 1)
  local zone = veafCampaign.zones["Anadan"]
  zone.lastLossAt = nil
  zone:reinforce()
  luaunit.assertTrue(zone.entry.garrison[1].units[1].alive)
  luaunit.assertEquals(lossesOf(), {})
  -- dead again, by an AI this time: the earlier killer is not reported
  veafCampaign.onUnitDead(deathOf(objectOf(name, "T-72B", coalition.side.RED, Unit.Category.GROUND_UNIT, "Anadan garrison", 150100, 50)))
  luaunit.assertNil(lossesOf()[1].by)
end

function TestCampaignLosses:test_the_wrecks_of_a_zone_that_turned_neutral_stay_for_the_mission()
  for index = 1, 2 do
    local name = garrisonName("Anadan", index)
    veafCampaign.onUnitDead(
      deathOf(objectOf(name, "T-72B", coalition.side.RED, Unit.Category.GROUND_UNIT, "Anadan garrison", 150000 + index, 0))
    )
  end
  luaunit.assertEquals(veafCampaign.zones["Anadan"].entry.owner, "neutral")
  local losses = lossesOf("garrison")
  luaunit.assertEquals(#losses, 2)
  luaunit.assertEquals(losses[1].side, "red")
  luaunit.assertEquals(losses[1].zone, "Anadan")
  luaunit.assertEquals(losses[1].at, 1000)
end

-- ---------------------------------------------------------------------------
-- Convoy and aircraft losses
-- ---------------------------------------------------------------------------

function TestCampaignLosses:test_a_convoy_vehicle_destroyed_is_a_loss()
  redConvoy()
  veafCampaign.onUnitDead(
    deathOf(objectOf("Red convoy #1", "BTR-80", coalition.side.RED, Unit.Category.GROUND_UNIT, "Red convoy", 80000, 200))
  )
  local losses = lossesOf()
  luaunit.assertEquals(#losses, 1)
  luaunit.assertEquals(losses[1].kind, "convoy")
  luaunit.assertEquals(losses[1].side, "red")
  luaunit.assertEquals(losses[1].type, "BTR-80")
  luaunit.assertEquals(losses[1].group, "Red convoy")
  luaunit.assertEquals(losses[1].zone, "Minakh")
  luaunit.assertAlmostEquals(losses[1].lat, 36.8, 1e-9)
  luaunit.assertEquals(losses[1].at, 1000)
end

function TestCampaignLosses:test_a_convoy_vehicle_seen_alive_is_known_by_its_name_when_its_object_no_longer_answers()
  local record = redConvoy()
  dcs_mocks.addUnit("Red convoy-1", {
    getTypeName = function()
      return "Ural-375"
    end,
    getLife = function()
      return 10
    end,
  })
  dcs_mocks.addGroup("Red convoy", {
    getUnits = function()
      return { Unit.getByName("Red convoy-1") }
    end,
  })
  veafCampaign.convoyUnits(record)
  local wreck = {
    getPoint = function()
      return { x = 70000, y = 0, z = 0 }
    end,
  }
  veafCampaign.onUnitDead({ initiator = { unitName = "Red convoy-1" }, dcsInitiator = wreck })
  local losses = lossesOf("convoy")
  luaunit.assertEquals(#losses, 1)
  luaunit.assertEquals(losses[1].type, "Ural-375")
  luaunit.assertEquals(losses[1].group, "Red convoy")
end

--- The red convoy in the world, watched by the convoy watch: a BTR and a KrAZ. `coalition.addGroup` builds what the
--- spawner submits, as DCS does in the same frame, and a destroyed vehicle leaves the world.
--- @return table the convoy's handler
--- @return table the KrAZ
local function redConvoyInTheWorld()
  local function vehicle(name, typeName, x)
    dcs_mocks.addUnit(name, {
      getTypeName = function()
        return typeName
      end,
      getLife = function()
        return 10
      end,
      getCountry = function()
        return country.id.RUSSIA
      end,
      getPoint = function()
        return { x = x, y = 0, z = 0 }
      end,
      getPosition = function()
        return { p = { x = x, y = 0, z = 0 }, x = { x = 1, y = 0, z = 0 } }
      end,
      destroy = function(self)
        self.isExist = function()
          return false
        end
      end,
    })
    return Unit.getByName(name)
  end
  local function group(name, units)
    dcs_mocks.addGroup(name, {
      getUnits = function()
        return units
      end,
    })
  end
  local btr, kraz = vehicle("Red convoy-1", "BTR-80", 80000), vehicle("Red convoy-2", "KrAZ6322", 80050)
  group("Red convoy", { btr, kraz })
  coalition.addGroup = function(_, _, submitted)
    local units = {}
    for _, unit in ipairs(submitted.units) do
      table.insert(units, vehicle(unit.name, unit.type, unit.x))
    end
    group(submitted.name, units)
  end
  return veafGroundAI.addConvoy("Red convoy"), kraz
end

--- A vehicle's wreck, as DCS hands it over in the frame it dies: its object no longer says its group.
local function wreckOf(name, x)
  return {
    initiator = { unitName = name },
    dcsInitiator = {
      getPoint = function()
        return { x = x, y = 0, z = 0 }
      end,
    },
  }
end

function TestCampaignLosses:test_a_truck_killed_in_the_frame_of_the_split_is_a_loss_of_its_convoy()
  -- FIX-CONVOY-SPLIT-LOSS: the convoy watch respawns the trucks under new names, and the campaign has not read the convoy
  -- since
  redConvoy()
  local saved = coalition.addGroup
  local handler, kraz = redConvoyInTheWorld()
  handler:detachUnarmed({ kraz }, { x = 79000, y = 0, z = 0 })
  local truckName = Group.getByName(handler.unarmedGroupName):getUnits()[1]:getName()
  veafCampaign.onUnitDead(wreckOf(truckName, 80050))
  coalition.addGroup = saved
  local losses = lossesOf("convoy")
  luaunit.assertEquals(#losses, 1)
  luaunit.assertEquals(losses[1].type, "KrAZ6322")
  luaunit.assertEquals(losses[1].group, "Red convoy")
  luaunit.assertAlmostEquals(losses[1].lat, 36.8005, 1e-9)
end

function TestCampaignLosses:test_a_vehicle_killed_in_the_frame_of_the_merge_is_a_loss_of_its_convoy()
  redConvoy()
  local saved = coalition.addGroup
  local handler, kraz = redConvoyInTheWorld()
  handler:detachUnarmed({ kraz }, { x = 79000, y = 0, z = 0 })
  -- the merge rebuilds the whole convoy under new names: the BTR is the one killed
  handler:mergeIfClose()
  local btrName = Group.getByName("Red convoy"):getUnits()[1]:getName()
  veafCampaign.onUnitDead(wreckOf(btrName, 80000))
  coalition.addGroup = saved
  luaunit.assertNil(handler.unarmedGroupName, "merged")
  local losses = lossesOf("convoy")
  luaunit.assertEquals(#losses, 1)
  luaunit.assertEquals(losses[1].type, "BTR-80")
  luaunit.assertEquals(losses[1].group, "Red convoy")
  luaunit.assertAlmostEquals(losses[1].lat, 36.8, 1e-9)
end

--- Destroy the red convoy's BTR with an AI, at `time`; what the sitac says of its wreck.
local function convoyWreckAt(time)
  timer.setTime(time)
  veafCampaign.onUnitDead(
    deathOf(objectOf("Red convoy #1", "BTR-80", coalition.side.RED, Unit.Category.GROUND_UNIT, "Red convoy", 80000, 200))
  )
  return lossesOf("convoy")[1]
end

function TestCampaignLosses:test_a_detected_convoys_vehicle_an_ai_destroyed_stays_after_the_detection_ends()
  -- GIVEN a convoy a low pass detected until 1600
  redConvoy().detectedUntil = 1600
  -- WHEN an AI destroys a vehicle meanwhile
  luaunit.assertTrue(convoyWreckAt(1500).detected)
  -- THEN its wreck stays once the detection ended
  timer.setTime(5000)
  luaunit.assertTrue(lossesOf("convoy")[1].detected)
end

function TestCampaignLosses:test_a_convoys_vehicle_destroyed_outside_a_detection_stays_hidden()
  local record = redConvoy()
  record.detectedUntil = 1400
  luaunit.assertFalse(convoyWreckAt(1500).detected)
  -- a pass over the rest of the convoy later on tells nothing of it
  record.detectedUntil = 3000
  luaunit.assertFalse(lossesOf("convoy")[1].detected)
end

function TestCampaignLosses:test_a_convoys_vehicle_a_radar_saw_when_it_died_leaves_its_wreck()
  redConvoy()
  veafCampaign.radarDetection = { at = 1495, names = { ["Red convoy #1"] = true }, groups = 1 }
  luaunit.assertTrue(convoyWreckAt(1500).detected)
end

function TestCampaignLosses:test_the_last_save_s_radar_pass_counts_but_not_an_older_one()
  -- GIVEN nobody watches the live map: the radars were last asked by the save
  redConvoy()
  veafCampaign.radarDetection = { at = 1500 - veafCampaign.writeInterval(), names = { ["Red convoy #1"] = true }, groups = 1 }
  luaunit.assertTrue(convoyWreckAt(1500).detected)

  veafCampaign.missionLosses, veafCampaign.lossNames = {}, {}
  veafCampaign.radarDetection = { at = 1500 - veafCampaign.writeInterval() - 1, names = { ["Red convoy #1"] = true }, groups = 1 }
  luaunit.assertFalse(convoyWreckAt(1500).detected)
end

function TestCampaignLosses:test_the_first_of_two_vehicles_destroyed_together_does_not_hide_the_second()
  -- GIVEN the last radar pass, half a save old, saw the second vehicle of two, and one made now would see neither
  local record = redConvoy()
  veafCampaign.radarDetection = { at = 1470, names = { ["Red convoy #2"] = true }, groups = 1 }
  timer.setTime(1500)
  -- WHEN a bomb kills both, the unseen one first
  for index = 1, 2 do
    local name = "Red convoy #" .. index
    veafCampaign.onUnitDead(
      deathOf(objectOf(name, "Ural-375", coalition.side.RED, Unit.Category.GROUND_UNIT, record.name, 1000 * index, 0))
    )
  end
  -- THEN the second keeps its wreck
  local losses = lossesOf("convoy")
  luaunit.assertEquals(#losses, 2)
  luaunit.assertFalse(losses[1].detected)
  luaunit.assertTrue(losses[2].detected)
end

function TestCampaignLosses:test_an_enemy_aircraft_shot_down_by_an_ai_stays_hidden_though_a_radar_saw_it()
  veafCampaign.radarDetection = { at = 1000, names = { ["Red CAP-1"] = true }, groups = 1 }
  local mig = objectOf("Red CAP-1", "MiG-29A", coalition.side.RED, Unit.Category.AIRPLANE, "Red CAP", 120000, 300)
  veafCampaign.onUnitDead(deathOf(mig))
  luaunit.assertFalse(lossesOf("aircraft")[1].detected)
end

function TestCampaignLosses:test_an_enemy_ai_aircraft_shot_down_is_a_loss()
  local mig = objectOf("Red CAP-1", "MiG-29A", coalition.side.RED, Unit.Category.AIRPLANE, "Red CAP", 120000, 300)
  veafCampaign.onLossEvent({ id = world.event.S_EVENT_CRASH, initiator = { unitName = "Red CAP-1" }, dcsInitiator = mig })
  local losses = lossesOf()
  luaunit.assertEquals(#losses, 1)
  luaunit.assertEquals(losses[1].kind, "aircraft")
  luaunit.assertEquals(losses[1].side, "red")
  luaunit.assertEquals(losses[1].type, "MiG-29A")
  luaunit.assertEquals(losses[1].role, "fighter")
  luaunit.assertEquals(losses[1].group, "Red CAP")
  luaunit.assertNil(losses[1].zone)
end

function TestCampaignLosses:test_one_death_reported_by_several_events_is_one_loss()
  local mig = objectOf("Red CAP-1", "MiG-29A", coalition.side.RED, Unit.Category.AIRPLANE, "Red CAP", 120000, 300)
  veafCampaign.onLossEvent({ id = world.event.S_EVENT_CRASH, initiator = { unitName = "Red CAP-1" }, dcsInitiator = mig })
  veafCampaign.onUnitDead(deathOf(mig))
  veafCampaign.onUnitDead(deathOf(mig))
  luaunit.assertEquals(#lossesOf(), 1)
end

function TestCampaignLosses:test_the_aircraft_left_out()
  veafSupport = {
    setting = function(key)
      return key == "assets" and { "Magic" } or nil
    end,
  }
  local deaths = {
    objectOf("Human", "MiG-29A", coalition.side.RED, Unit.Category.AIRPLANE, "Red flight", 0, 0, "Ivan"),
    objectOf("Magic-1", "A-50", coalition.side.RED, Unit.Category.AIRPLANE, "Magic", 0, 0),
    objectOf("Blue CAP-1", "F-16C_50", coalition.side.BLUE, Unit.Category.AIRPLANE, "Blue CAP", 0, 0),
    objectOf("Some truck", "Ural-375", coalition.side.RED, Unit.Category.GROUND_UNIT, "Not a convoy", 0, 0),
  }
  for _, object in ipairs(deaths) do
    veafCampaign.onUnitDead(deathOf(object))
  end
  luaunit.assertEquals(lossesOf(), {})
end

function TestCampaignLosses:test_a_death_without_a_place_is_not_listed()
  redConvoy()
  veafCampaign.onUnitDead({ initiator = { unitName = "Red convoy #1" } })
  luaunit.assertEquals(lossesOf(), {})
end

function TestCampaignLosses:test_a_new_mission_starts_without_the_convoy_and_aircraft_losses()
  local mig = objectOf("Red CAP-1", "MiG-29A", coalition.side.RED, Unit.Category.AIRPLANE, "Red CAP", 120000, 300)
  veafCampaign.onUnitDead(deathOf(mig))
  luaunit.assertEquals(#lossesOf(), 1)
  veafCampaign.data = persistentData()
  veafCampaign.initialize()
  luaunit.assertEquals(lossesOf(), {})
end

-- ---------------------------------------------------------------------------
-- Who destroyed it, and `detected`
-- ---------------------------------------------------------------------------

function TestCampaignLosses:test_a_players_side_loss_is_detected_and_names_an_ai_killer()
  local name = garrisonName("Minakh", 1)
  veafCampaign.onLossEvent(killOf(redTank(), name))
  veafCampaign.onUnitDead(deathOf(objectOf(name, "T-72B", coalition.side.BLUE, Unit.Category.GROUND_UNIT, "Minakh garrison", 10, 0)))
  local loss = lossesOf()[1]
  luaunit.assertEquals(loss.side, "blue")
  luaunit.assertTrue(loss.detected)
  luaunit.assertEquals(loss.by, "ai")
end

function TestCampaignLosses:test_an_enemy_loss_of_a_zone_detected_now_is_detected()
  veafCampaign.zones["Anadan"].revealedUntil = 1500
  veafCampaign.zones["Anadan"].detectedUntil = 1500
  veafCampaign.zones["Anadan"].entry.garrison[1].units[1].alive = false
  luaunit.assertTrue(lossesOf()[1].detected)
  timer.setTime(2000)
  luaunit.assertFalse(lossesOf()[1].detected, "no longer detected")
end

-- David, 2026-12-13: a wreck shows where the living unit would have shown; an informed zone draws no unit
function TestCampaignLosses:test_an_enemy_loss_of_a_zone_only_informed_is_not_detected()
  veafCampaign.zones["Anadan"].revealedUntil = 1500
  veafCampaign.zones["Anadan"].entry.garrison[1].units[1].alive = false
  luaunit.assertFalse(lossesOf()[1].detected)
end

function TestCampaignLosses:test_an_enemy_loss_a_player_of_the_players_side_destroyed_is_detected()
  local mig = objectOf("Red CAP-1", "MiG-29A", coalition.side.RED, Unit.Category.AIRPLANE, "Red CAP", 120000, 300)
  veafCampaign.onUnitDead(deathOf(mig))
  veafCampaign.onLossEvent(killOf(bluePlayer(), "Red CAP-1")) -- the kill read after the death
  local loss = lossesOf()[1]
  luaunit.assertTrue(loss.detected)
  luaunit.assertEquals(loss.by, "Paluche")
end

function TestCampaignLosses:test_an_enemy_loss_an_ai_destroyed_in_a_zone_not_detected_is_not_detected()
  local name = garrisonName("Anadan", 1)
  local blueAi = objectOf("Blue tank", "M-1 Abrams", coalition.side.BLUE, Unit.Category.GROUND_UNIT, "Blue armor", 0, 0, nil)
  veafCampaign.onLossEvent(killOf(blueAi, name))
  veafCampaign.onUnitDead(deathOf(objectOf(name, "T-72B", coalition.side.RED, Unit.Category.GROUND_UNIT, "Anadan garrison", 150100, 50)))
  local loss = lossesOf()[1]
  luaunit.assertFalse(loss.detected)
  luaunit.assertEquals(loss.by, "ai")
end

function TestCampaignLosses:test_a_kill_by_a_player_of_the_enemy_side_does_not_reveal_the_loss()
  local name = garrisonName("Anadan", 1)
  local redPlayer = objectOf("Ivan's MiG", "MiG-29A", coalition.side.RED, Unit.Category.AIRPLANE, "Red flight", 0, 0, "Ivan")
  veafCampaign.onLossEvent(killOf(redPlayer, name))
  veafCampaign.onUnitDead(deathOf(objectOf(name, "T-72B", coalition.side.RED, Unit.Category.GROUND_UNIT, "Anadan garrison", 150100, 50)))
  local loss = lossesOf()[1]
  luaunit.assertFalse(loss.detected)
  luaunit.assertEquals(loss.by, "Ivan")
end

-- ---------------------------------------------------------------------------
-- The block
-- ---------------------------------------------------------------------------

function TestCampaignLosses:test_the_list_has_no_holes_and_the_block_carries_it()
  redConvoy()
  veafCampaign.zones["Minakh"].entry.garrison[1].units[1].alive = false
  veafCampaign.zones["Anadan"].entry.garrison[1].units[2].alive = false
  veafCampaign.onUnitDead(
    deathOf(objectOf("Red convoy #1", "BTR-80", coalition.side.RED, Unit.Category.GROUND_UNIT, "Red convoy", 80000, 200))
  )
  veafCampaign.onUnitDead(deathOf(objectOf("Red CAP-1", "MiG-29A", coalition.side.RED, Unit.Category.AIRPLANE, "Red CAP", 120000, 300)))
  local losses = veafCampaign.sitacTable(true).losses
  local count = 0
  for _ in pairs(losses) do
    count = count + 1
  end
  luaunit.assertEquals(count, 4)
  luaunit.assertEquals(#losses, 4)
  luaunit.assertEquals(#veafCampaign.stateTable().sitac.losses, 4)
end

function TestCampaignLosses:test_the_kills_and_crashes_are_listened_to()
  local found
  for _, callback in ipairs(veafEventHandler.callbacks) do
    if callback.call == veafCampaign.onLossEvent then
      found = callback
    end
  end
  luaunit.assertNotNil(found)
  luaunit.assertEquals(found.events, { "S_EVENT_KILL", "S_EVENT_CRASH" })
end

-- ---------------------------------------------------------------------------
-- The real time of a loss, for the map's timeline (PRD decision 4)
-- ---------------------------------------------------------------------------

function TestCampaignLosses:test_a_garrison_loss_carries_its_real_time_and_its_record_keeps_it()
  local name = garrisonName("Anadan", 1)
  veafCampaign.onUnitDead(deathOf(objectOf(name, "T-72B", coalition.side.RED, Unit.Category.GROUND_UNIT, "Anadan garrison", 150100, 50)))
  luaunit.assertEquals(lossesOf()[1].time, CLOCK)
  luaunit.assertEquals(veafCampaign.zones["Anadan"].entry.garrison[1].units[1].diedAt, CLOCK, "saved with the record")
end

function TestCampaignLosses:test_a_garrison_loss_of_an_earlier_mission_keeps_its_real_time()
  local unit = veafCampaign.zones["Anadan"].entry.garrison[1].units[2]
  unit.alive, unit.diedAt = false, CLOCK - 86400 -- as the save brought it back
  local losses = lossesOf()
  luaunit.assertNil(losses[1].at, "the mission time of another mission means nothing")
  luaunit.assertEquals(losses[1].time, CLOCK - 86400)
end

function TestCampaignLosses:test_a_unit_brought_back_forgets_its_real_time()
  local name = garrisonName("Anadan", 1)
  veafCampaign.onUnitDead(deathOf(objectOf(name, "T-72B", coalition.side.RED, Unit.Category.GROUND_UNIT, "Anadan garrison", 150100, 50)))
  local zone = veafCampaign.zones["Anadan"]
  zone.lastLossAt = nil
  zone:reinforce()
  luaunit.assertTrue(zone.entry.garrison[1].units[1].alive)
  luaunit.assertNil(zone.entry.garrison[1].units[1].diedAt)
end

function TestCampaignLosses:test_the_wrecks_of_a_neutral_zone_and_a_convoy_carry_their_real_time()
  for index = 1, 2 do
    local name = garrisonName("Anadan", index)
    veafCampaign.onUnitDead(
      deathOf(objectOf(name, "T-72B", coalition.side.RED, Unit.Category.GROUND_UNIT, "Anadan garrison", 150000 + index, 0))
    )
  end
  redConvoy()
  veafCampaign.onUnitDead(
    deathOf(objectOf("Red convoy #1", "BTR-80", coalition.side.RED, Unit.Category.GROUND_UNIT, "Red convoy", 80000, 200))
  )
  local losses = lossesOf()
  luaunit.assertEquals(#losses, 3)
  for _, loss in ipairs(losses) do
    luaunit.assertEquals(loss.time, CLOCK, loss.kind)
  end
end

function TestCampaignLosses:test_without_a_clock_a_loss_has_no_real_time()
  veafCampaign.wallClock = function()
    return nil
  end
  local name = garrisonName("Anadan", 1)
  veafCampaign.onUnitDead(deathOf(objectOf(name, "T-72B", coalition.side.RED, Unit.Category.GROUND_UNIT, "Anadan garrison", 150100, 50)))
  luaunit.assertNil(lossesOf()[1].time)
  luaunit.assertEquals(lossesOf()[1].at, 1000, "the mission time is still there")
end

function TestCampaignLosses:test_the_clock_reads_the_real_time_when_the_environment_gives_os()
  veafCampaign.wallClock = self.saved.wallClock
  local before = os.time()
  local now = veafCampaign.wallClock()
  luaunit.assertTrue(now >= before and now <= os.time())
end

--- A file system that records the files written and gives `mtime` as their modification time (FIX-CAMPAIGN-WALLCLOCK-NO-OS).
local function clockFileSystem(mtime)
  local fs = { written = {} }
  fs.io = {
    open = function(path, mode)
      return {
        write = function(_, text)
          fs.written[#fs.written + 1] = { path = path, mode = mode, text = text }
        end,
        close = function() end,
      }
    end,
  }
  fs.lfs = {
    writedir = function()
      return "C:\\Saved Games\\DCS\\"
    end,
    attributes = function(path, what)
      luaunit.assertEquals(what, "modification")
      if fs.written[#fs.written] and fs.written[#fs.written].path == path then
        return mtime
      end
      return nil
    end,
  }
  return fs
end

--- Run `body` with the global `os` taken away, as on a VEAF server (`sanitizeModule('os')`), and give it back after.
local function withoutOs(body)
  local savedOs, savedServerConfig = os, SERVER_CONFIG
  os, SERVER_CONFIG = nil, nil
  local ok, err = pcall(body)
  os, SERVER_CONFIG = savedOs, savedServerConfig
  if not ok then
    error(err, 0)
  end
end

function TestCampaignLosses:test_without_os_the_clock_reads_the_modification_time_of_a_file_it_writes()
  veafCampaign.wallClock = self.saved.wallClock
  veafCampaign.fileClock = nil
  local fs = clockFileSystem(CLOCK)
  veafCampaign.fileSystem = function()
    return fs.io, fs.lfs, nil
  end
  local now
  withoutOs(function()
    now = veafCampaign.wallClock()
  end)
  luaunit.assertEquals(now, CLOCK)
  luaunit.assertEquals(#fs.written, 1)
  luaunit.assertEquals(fs.written[1].path, "C:\\Saved Games\\DCS\\Logs\\veafCampaign-clock.txt")
  luaunit.assertEquals(fs.written[1].mode, "w")
end

function TestCampaignLosses:test_without_os_the_clock_file_is_written_once_per_mission_second()
  veafCampaign.wallClock = self.saved.wallClock
  veafCampaign.fileClock = nil
  local fs = clockFileSystem(CLOCK)
  veafCampaign.fileSystem = function()
    return fs.io, fs.lfs, nil
  end
  local times = {}
  withoutOs(function()
    -- a burst of deaths in the same second: one write
    for _ = 1, 20 do
      times[#times + 1] = veafCampaign.wallClock()
    end
    timer.setTime(1000.9)
    times[#times + 1] = veafCampaign.wallClock()
    luaunit.assertEquals(#fs.written, 1, "a burst within one mission second writes the file once")
    -- a second later, the file is measured again
    fs = clockFileSystem(CLOCK + 60)
    timer.setTime(1001)
    times[#times + 1] = veafCampaign.wallClock()
  end)
  for i = 1, 21 do
    luaunit.assertEquals(times[i], CLOCK)
  end
  luaunit.assertEquals(times[22], CLOCK + 60, "measured again: a pause or a slow server does not shift it")
  luaunit.assertEquals(#fs.written, 1)
end

function TestCampaignLosses:test_without_os_io_or_lfs_the_clock_gives_nil()
  veafCampaign.wallClock = self.saved.wallClock
  veafCampaign.fileClock = nil
  local fs = clockFileSystem(CLOCK)
  local now = {}
  withoutOs(function()
    veafCampaign.fileSystem = function()
      return nil, nil, nil
    end
    now.none = veafCampaign.wallClock()
    veafCampaign.fileSystem = function()
      return fs.io, nil, nil
    end
    now.noLfs = veafCampaign.wallClock()
    veafCampaign.fileSystem = function()
      return nil, fs.lfs, nil
    end
    now.noIo = veafCampaign.wallClock()
  end)
  luaunit.assertNil(now.none)
  luaunit.assertNil(now.noLfs)
  luaunit.assertNil(now.noIo)
  luaunit.assertEquals(#fs.written, 0)
end

function TestCampaignLosses:test_without_os_a_failing_step_gives_nil()
  veafCampaign.wallClock = self.saved.wallClock
  veafCampaign.fileClock = nil
  local fs = clockFileSystem(CLOCK)
  local now = {}
  withoutOs(function()
    -- the file cannot be opened
    veafCampaign.fileSystem = function()
      return {
        open = function()
          return nil, "access denied"
        end,
      }, fs.lfs, nil
    end
    now.cannotOpen = veafCampaign.wallClock()
    -- writing raises
    veafCampaign.fileSystem = function()
      return {
        open = function()
          error("disk full")
        end,
      }, fs.lfs, nil
    end
    now.raises = veafCampaign.wallClock()
    -- no modification time
    veafCampaign.fileSystem = function()
      return fs.io, clockFileSystem(nil).lfs, nil
    end
    now.noTime = veafCampaign.wallClock()
  end)
  luaunit.assertNil(now.cannotOpen)
  luaunit.assertNil(now.raises)
  luaunit.assertNil(now.noTime)
  luaunit.assertNil(veafCampaign.fileClock, "a failure is not cached: the next call measures again")
end

function TestCampaignLosses:test_with_os_the_clock_writes_no_file()
  veafCampaign.wallClock = self.saved.wallClock
  veafCampaign.fileClock = nil
  local fs = clockFileSystem(CLOCK)
  veafCampaign.fileSystem = function()
    return fs.io, fs.lfs, os
  end
  local now = veafCampaign.wallClock()
  luaunit.assertTrue(now ~= CLOCK and math.abs(now - os.time()) <= 1)
  luaunit.assertEquals(#fs.written, 0)
end

function TestCampaignLosses:test_a_wreck_carries_the_terrain_elevation_at_its_place()
  local height = land.getHeight
  -- the northing plus twice the easting: land.getHeight takes the easting as y (FEAT-CAMPAIGN-SITAC-ELEVATION 01)
  land.getHeight = function(vec2)
    return vec2.x + 2 * vec2.y
  end
  local name = garrisonName("Anadan", 1)
  veafCampaign.onUnitDead(deathOf(objectOf(name, "T-72B", coalition.side.RED, Unit.Category.GROUND_UNIT, "Anadan garrison", 150100, 50)))
  local losses = lossesOf()
  land.getHeight = height
  luaunit.assertEquals(losses[1].elevation, 150200)
end

os.exit(luaunit.LuaUnit.run())
