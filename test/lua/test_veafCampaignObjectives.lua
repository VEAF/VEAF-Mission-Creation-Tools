--- Tests for veafCampaignObjectives.lua (FEAT-CAMPAIGN-CHAINED-MISSIONS ticket 01): the objectives of a persistent
--- mission, judged at run time, and the mission won when all are met.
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
dofile(src .. "/veafCampaignObjectives.lua")

-- ---------------------------------------------------------------------------
-- Helpers
-- ---------------------------------------------------------------------------

--- A recorded garrison: one group of three units, and a long-range battery group of two when asked.
local function garrison(name, withBattery)
  local units = {
    { type = "T-72B", x = 10, z = 20, heading = 1, alive = true },
    { type = "BMP-2", x = 11, z = 21, heading = 2, alive = true },
    { type = "Ural-375", x = 12, z = 22, heading = 3, alive = true },
  }
  local groups = { { name = name .. " garrison", units = units } }
  if withBattery then
    table.insert(groups, {
      name = name .. " long-range SAM",
      units = {
        { type = "S-300PS 64H6E sr", x = 30, z = 20, heading = 1, alive = true },
        { type = "S-300PS 5P85C ln", x = 31, z = 21, heading = 2, alive = true },
      },
    })
  end
  return groups
end

local function zone(name, owner, x, extra)
  local entry = {
    name = name,
    x = x,
    z = 0,
    radius = 2000,
    owner = owner,
    size = { size = 1, defense = 1, armor = 1, long_range_sam = false },
    garrison = owner ~= "neutral" and garrison(name, extra and extra.battery) or nil,
  }
  for key, value in pairs(extra or {}) do
    if key ~= "battery" then
      entry[key] = value
    end
  end
  return entry
end

--- Kobuleti (blue) — Senaki (red) — Poti (red factory) — Zugdidi (red, with a long-range battery).
local function missionData(objectives)
  return {
    format_version = 1,
    campaign = "Objectives",
    mission = 1,
    persistent = true,
    player_side = "blue",
    dynamic = {},
    objectives = objectives,
    zones = {
      zone("Kobuleti", "blue", 0),
      zone("Senaki", "red", 50000),
      zone("Poti", "red", 100000, { kind = "factory" }),
      zone("Zugdidi", "red", 150000, { battery = true }),
    },
    connections = { { "Kobuleti", "Senaki" }, { "Senaki", "Poti" }, { "Poti", "Zugdidi" } },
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

local function setUpSuite(self)
  dcs_mocks.reset()
  self.saved = {
    fileSystem = veafCampaign.fileSystem,
    getPlayers = coalition.getPlayers,
    callbacks = veafEventHandler.callbacks,
    surface = land.getSurfaceType,
    language = veaf.config.language,
    convoyUnits = veafCampaign.convoyUnits,
  }
  veaf.config.language = "en"
  veafEventHandler.callbacks = {}
  land.getSurfaceType = function()
    return land.SurfaceType.LAND
  end
  coalition.getPlayers = function()
    return {}
  end
  memoryFileSystem(self)
  veafCampaign.listeners = {}
  veafCampaign.saveParts = {}
end

local function tearDownSuite(self)
  veafCampaign.fileSystem = self.saved.fileSystem
  coalition.getPlayers = self.saved.getPlayers
  veafEventHandler.callbacks = self.saved.callbacks
  land.getSurfaceType = self.saved.surface
  veaf.config.language = self.saved.language
  veafCampaign.convoyUnits = self.saved.convoyUnits
  veafCampaign.data = nil
  veafCampaign.listeners = {}
  veafCampaign.saveParts = {}
  veafCampaign.stateUnwritableReported = nil
end

local function start(objectives)
  veafCampaign.data = missionData(objectives)
  veafCampaign.initialize()
end

--- Destroy `count` buildings of a factory (all of them without a count).
local function destroyBuildings(zoneName, count)
  local target = veafCampaign.zones[zoneName]
  for index = 1, count or #target.entry.structures do
    target:onStructureLost(index)
  end
end

local DESTROY_POTI = { kind = "destroy", zones = { "Poti" }, target_kind = "factory" }
local CAPTURE_SENAKI = { kind = "capture", zones = { "Senaki" } }

TestObjectives = { setUp = setUpSuite, tearDown = tearDownSuite }

-- ---------------------------------------------------------------------------
-- Which missions have objectives
-- ---------------------------------------------------------------------------

function TestObjectives:test_a_mission_with_no_objective_judges_nothing_and_keeps_the_zone_victory()
  start(nil)
  luaunit.assertFalse(veafCampaignObjectives.active)
  luaunit.assertNil(veafCampaignObjectives.evaluate())
  for _, name in ipairs({ "Senaki", "Poti", "Zugdidi" }) do
    veafCampaign.zones[name].entry.owner = "blue"
  end
  luaunit.assertEquals(veafCampaign.checkOutcome(), "victory")
end

function TestObjectives:test_no_zone_left_to_the_enemy_is_not_a_victory_while_an_objective_is_not_met()
  start({ DESTROY_POTI })
  for _, name in ipairs({ "Senaki", "Poti", "Zugdidi" }) do
    veafCampaign.zones[name].entry.owner = "blue"
  end
  luaunit.assertNil(veafCampaign.checkOutcome())
  luaunit.assertNil(veafCampaign.over)
  destroyBuildings("Poti")
  veafCampaignObjectives.evaluate()
  luaunit.assertEquals(veafCampaign.over, "victory")
end

function TestObjectives:test_the_players_holding_no_zone_is_still_a_defeat_with_objectives()
  start({ DESTROY_POTI })
  veafCampaign.zones["Kobuleti"].entry.owner = "red"
  luaunit.assertEquals(veafCampaign.checkOutcome(), "defeat")
end

function TestObjectives:test_an_episodic_campaign_judges_no_objective_in_flight()
  veafCampaign.data = missionData({ CAPTURE_SENAKI })
  veafCampaign.data.persistent = nil
  veafCampaign.initialize()
  veafCampaignObjectives.initialize() -- veafCampaign starts it in a persistent campaign only
  luaunit.assertFalse(veafCampaignObjectives.active)
end

-- ---------------------------------------------------------------------------
-- Destroy a factory
-- ---------------------------------------------------------------------------

function TestObjectives:test_destroying_part_of_a_factory_is_not_destroying_it()
  start({ DESTROY_POTI })
  destroyBuildings("Poti", 2)
  luaunit.assertNil(veafCampaignObjectives.evaluate())
  luaunit.assertFalse(veafCampaignObjectives.states[1].met)
  luaunit.assertNil(veafCampaign.over)
end

function TestObjectives:test_the_last_building_of_a_factory_wins_a_mission_of_one_objective()
  start({ DESTROY_POTI })
  destroyBuildings("Poti")
  luaunit.assertEquals(veafCampaign.over, "victory")
  luaunit.assertEquals(#dcs_mocks.messagesContaining("Objective met: destroy Poti"), 1)
end

function TestObjectives:test_a_mission_of_two_objectives_is_won_when_both_are_met_and_not_before()
  start({ DESTROY_POTI, CAPTURE_SENAKI })
  destroyBuildings("Poti")
  luaunit.assertTrue(veafCampaignObjectives.states[1].met)
  luaunit.assertNil(veafCampaign.over)
  veafCampaign.zones["Senaki"].entry.owner = "blue"
  veafCampaignObjectives.evaluate()
  luaunit.assertEquals(veafCampaign.over, "victory")
end

function TestObjectives:test_a_rebuilt_factory_does_not_take_the_objective_back()
  start({ DESTROY_POTI, CAPTURE_SENAKI })
  destroyBuildings("Poti")
  for _, structure in ipairs(veafCampaign.zones["Poti"].entry.structures) do
    structure.alive = true
  end
  veafCampaignObjectives.evaluate()
  luaunit.assertTrue(veafCampaignObjectives.states[1].met)
end

-- ---------------------------------------------------------------------------
-- Capture
-- ---------------------------------------------------------------------------

function TestObjectives:test_a_capture_alone_wins_the_mission_when_the_zone_is_held()
  start({ CAPTURE_SENAKI })
  luaunit.assertNil(veafCampaign.over)
  veafCampaign.zones["Senaki"].entry.owner = "blue"
  veafCampaignObjectives.evaluate()
  luaunit.assertEquals(veafCampaign.over, "victory")
end

function TestObjectives:test_a_capture_lost_again_is_unmet_and_announced_again_when_retaken()
  start({ CAPTURE_SENAKI, DESTROY_POTI })
  veafCampaign.zones["Senaki"].entry.owner = "blue"
  veafCampaignObjectives.evaluate()
  veafCampaign.zones["Senaki"].entry.owner = "red"
  veafCampaignObjectives.evaluate()
  luaunit.assertFalse(veafCampaignObjectives.states[1].met)
  veafCampaign.zones["Senaki"].entry.owner = "blue"
  veafCampaignObjectives.evaluate()
  luaunit.assertEquals(#dcs_mocks.messagesContaining("Objective met: capture Senaki"), 2)
end

-- ---------------------------------------------------------------------------
-- Hold a zone for N minutes (FEAT-CAMPAIGN-DIRECTED-OBJECTIVES 06)
-- ---------------------------------------------------------------------------

local HOLD_SENAKI = { kind = "capture", zones = { "Senaki" }, hold_seconds = 1800 }

--- Evaluate at `now`, the mission time.
local function evaluateAt(now)
  timer.setTime(now)
  return veafCampaignObjectives.evaluate()
end

function TestObjectives:test_a_held_capture_is_met_once_held_long_enough_in_a_row()
  start({ HOLD_SENAKI, DESTROY_POTI })
  veafCampaign.zones["Senaki"].entry.owner = "blue"
  evaluateAt(100)
  evaluateAt(1000)
  luaunit.assertFalse(veafCampaignObjectives.states[1].met)
  luaunit.assertStrContains(veafCampaignObjectives.situationLine(1), "(held 15 min of 30)")
  evaluateAt(1900)
  luaunit.assertTrue(veafCampaignObjectives.states[1].met)
  luaunit.assertEquals(#dcs_mocks.messagesContaining("Objective met: capture Senaki and hold it 30 min"), 1)
end

function TestObjectives:test_a_held_capture_lost_counts_again_from_zero()
  start({ HOLD_SENAKI, DESTROY_POTI })
  veafCampaign.zones["Senaki"].entry.owner = "blue"
  evaluateAt(0)
  evaluateAt(1700)
  veafCampaign.zones["Senaki"].entry.owner = "red"
  evaluateAt(1750)
  luaunit.assertEquals(veafCampaignObjectives.states[1].held, 0)
  veafCampaign.zones["Senaki"].entry.owner = "blue"
  evaluateAt(1800)
  evaluateAt(3500)
  luaunit.assertFalse(veafCampaignObjectives.states[1].met)
  evaluateAt(3600)
  luaunit.assertTrue(veafCampaignObjectives.states[1].met)
end

function TestObjectives:test_a_held_capture_met_stays_met_when_the_zone_is_lost()
  start({ HOLD_SENAKI, DESTROY_POTI })
  veafCampaign.zones["Senaki"].entry.owner = "blue"
  evaluateAt(0)
  evaluateAt(1800)
  veafCampaign.zones["Senaki"].entry.owner = "red"
  evaluateAt(1900)
  luaunit.assertTrue(veafCampaignObjectives.states[1].met)
end

function TestObjectives:test_the_time_held_survives_a_restart_of_the_mission()
  start({ HOLD_SENAKI, DESTROY_POTI })
  veafCampaign.zones["Senaki"].entry.owner = "blue"
  evaluateAt(0)
  evaluateAt(1200)
  veafCampaign.writeState()
  timer.setTime(0) -- the mission time starts again at the restart
  start({ HOLD_SENAKI, DESTROY_POTI })
  luaunit.assertEquals(veafCampaignObjectives.states[1].held, 1200)
  evaluateAt(10)
  evaluateAt(600)
  luaunit.assertFalse(veafCampaignObjectives.states[1].met, "29 min 50 s held")
  evaluateAt(610)
  luaunit.assertTrue(veafCampaignObjectives.states[1].met, "20 min before the restart and 10 after")
end

-- ---------------------------------------------------------------------------
-- Intercept convoys and raids
-- ---------------------------------------------------------------------------

function TestObjectives:test_only_enemy_convoys_count_and_the_mission_is_won_at_the_count()
  start({ { kind = "intercept_convoys", zones = {}, count = 2 } })
  veafCampaign.notify("convoy_destroyed", { side = "blue", name = "ours" })
  luaunit.assertEquals(veafCampaignObjectives.states[1].count, 0)
  veafCampaign.notify("convoy_destroyed", { side = "red", name = "theirs 1" })
  luaunit.assertNil(veafCampaign.over)
  luaunit.assertStrContains(veafCampaignObjectives.situationLine(1), "(1 of 2)")
  veafCampaign.notify("convoy_destroyed", { side = "red", name = "theirs 2" })
  luaunit.assertEquals(veafCampaign.over, "victory")
end

function TestObjectives:test_only_enemy_raids_shot_down_count()
  start({ { kind = "intercept_raids", zones = {}, count = 1 } })
  veafCampaign.notify("raid_destroyed", { side = "blue" })
  luaunit.assertNil(veafCampaign.over)
  veafCampaign.notify("raid_destroyed", { side = "red" })
  luaunit.assertEquals(veafCampaign.over, "victory")
end

function TestObjectives:test_a_convoy_with_nobody_left_is_told_to_the_objectives()
  start({ { kind = "intercept_convoys", zones = {}, count = 1 } })
  local record = { side = "red", name = "c1", kind = "assault", to = "Senaki", sent = {}, alive = {} }
  veafCampaign.convoyUnits = function()
    return {}
  end
  veafCampaign.refreshConvoy(record)
  luaunit.assertTrue(record.ended)
  luaunit.assertEquals(veafCampaign.over, "victory")
end

-- ---------------------------------------------------------------------------
-- Battery
-- ---------------------------------------------------------------------------

function TestObjectives:test_a_long_range_battery_is_destroyed_when_its_whole_group_is_dead()
  start({ { kind = "destroy_battery", zones = { "Zugdidi" } } })
  luaunit.assertEquals(veafCampaign.zones["Zugdidi"].entry.garrison[2].name, "Zugdidi long-range SAM")
  veafCampaign.zones["Zugdidi"]:onUnitLost(2, 1)
  luaunit.assertNil(veafCampaignObjectives.evaluate())
  veafCampaign.zones["Zugdidi"]:onUnitLost(2, 2)
  luaunit.assertNil(veafCampaign.over, "the battery is gone, but nothing has judged it yet")
  luaunit.assertEquals(veafCampaignObjectives.evaluate(), "victory")
end

function TestObjectives:test_a_zone_with_its_own_garrison_list_has_no_battery_group_to_destroy()
  -- `campaign validate` refuses the objective on such a zone: its garrison is one group, drawn from the list
  start({ { kind = "destroy_battery", zones = { "Zugdidi" } } })
  local entry = veafCampaign.zones["Zugdidi"].entry
  entry.garrison = { entry.garrison[1] }
  for _, unit in ipairs(entry.garrison[1].units) do
    unit.alive = false
  end
  luaunit.assertNil(veafCampaignObjectives.evaluate())
  luaunit.assertFalse(veafCampaignObjectives.states[1].met)
end

function TestObjectives:test_a_zone_that_lost_its_whole_garrison_has_no_battery_left()
  start({ { kind = "destroy_battery", zones = { "Zugdidi" } } })
  veafCampaign.zones["Zugdidi"]:becomeNeutral()
  luaunit.assertEquals(veafCampaign.over, "victory")
end

-- ---------------------------------------------------------------------------
-- Spare a zone
-- ---------------------------------------------------------------------------

function TestObjectives:test_a_failed_objective_is_counted_failed_and_the_campaign_goes_on()
  -- FIX-CAMPAIGN-DIRECTED-FOLLOWUPS 03, David's choice (b): one quiet evening must not end a campaign of weeks
  start({ { kind = "spare", zones = { "Senaki" } }, DESTROY_POTI })
  veafCampaign.zones["Senaki"]:onUnitLost(1, 1)
  luaunit.assertNil(veafCampaignObjectives.evaluate())
  luaunit.assertNil(veafCampaign.over)
  luaunit.assertTrue(veafCampaignObjectives.states[1].failed)
  luaunit.assertEquals(#dcs_mocks.messagesContaining("Objective failed: spare Senaki"), 1)
  luaunit.assertStrContains(veafCampaign.situationText("blue"), "- [!] spare Senaki")
  -- every objective settled, one of them met: the campaign is won
  destroyBuildings("Poti")
  luaunit.assertEquals(veafCampaign.over, "victory")
end

function TestObjectives:test_a_campaign_whose_every_objective_failed_is_lost()
  start({ { kind = "spare", zones = { "Senaki" } } })
  veafCampaign.zones["Senaki"]:onUnitLost(1, 1)
  luaunit.assertEquals(veafCampaignObjectives.evaluate(), "defeat")
end

function TestObjectives:test_a_zone_still_spared_does_not_turn_the_failure_of_the_rest_into_a_victory()
  -- review of FIX-CAMPAIGN-DIRECTED-FOLLOWUPS 03: a spare untouched is met as things stand, not an achievement
  start({ { kind = "spare", zones = { "Senaki" } }, DESTROY_POTI, CAPTURE_SENAKI })
  veafCampaignObjectives.states[2].failed = true
  veafCampaignObjectives.states[3].failed = true
  luaunit.assertEquals(veafCampaignObjectives.evaluate(), "defeat")
end

function TestObjectives:test_a_campaign_with_nothing_failed_is_won_its_zone_spared_included()
  start({ { kind = "spare", zones = { "Senaki" } }, DESTROY_POTI })
  destroyBuildings("Poti")
  luaunit.assertEquals(veafCampaign.over, "victory")
end

function TestObjectives:test_a_failed_objective_stays_failed_across_a_restart()
  local objectives = { { kind = "spare", zones = { "Senaki" } }, DESTROY_POTI }
  start(objectives)
  veafCampaign.zones["Senaki"]:onUnitLost(1, 1)
  veafCampaignObjectives.evaluate()
  veafCampaign.writeState()
  start(objectives)
  luaunit.assertEquals(veafCampaign.loadResult, "loaded")
  luaunit.assertTrue(veafCampaignObjectives.states[1].failed)
  luaunit.assertNil(veafCampaignObjectives.evaluate())
  luaunit.assertNil(veafCampaign.over)
  luaunit.assertEquals(#dcs_mocks.messagesContaining("Objective failed: spare Senaki"), 1)
end

-- #1570: a zone to spare is a constraint, held so far and never achieved before the end
function TestObjectives:test_a_zone_to_spare_is_neither_announced_nor_ticked_while_the_mission_runs()
  start({ { kind = "spare", zones = { "Senaki" } }, DESTROY_POTI })
  luaunit.assertNil(veafCampaignObjectives.evaluate())
  luaunit.assertEquals(#dcs_mocks.messagesContaining("Objective met: spare Senaki"), 0)
  luaunit.assertStrContains(veafCampaign.situationText("blue"), "- [-] spare Senaki")
  destroyBuildings("Poti")
  luaunit.assertEquals(#dcs_mocks.messagesContaining("Objective met: spare Senaki"), 0)
  luaunit.assertEquals(veafCampaign.over, "victory")
  luaunit.assertStrContains(veafCampaignObjectives.situationLine(1), "- [x] spare Senaki")
end

function TestObjectives:test_zones_only_to_spare_do_not_win_the_mission_at_the_first_beat()
  start({ { kind = "spare", zones = { "Senaki" } } })
  luaunit.assertNil(veafCampaignObjectives.evaluate())
  luaunit.assertNil(veafCampaign.over)
end

function TestObjectives:test_a_zone_to_spare_untouched_counts_as_met()
  start({ { kind = "spare", zones = { "Senaki" } }, DESTROY_POTI })
  luaunit.assertNil(veafCampaign.over)
  destroyBuildings("Poti")
  luaunit.assertEquals(veafCampaign.over, "victory")
end

-- ---------------------------------------------------------------------------
-- Save, situation
-- ---------------------------------------------------------------------------

function TestObjectives:test_what_was_met_and_counted_survives_the_reload()
  local objectives = { DESTROY_POTI, { kind = "intercept_convoys", zones = {}, count = 3 } }
  start(objectives)
  destroyBuildings("Poti")
  veafCampaign.notify("convoy_destroyed", { side = "red", name = "c1" })
  veafCampaign.writeState()
  start(objectives)
  luaunit.assertEquals(veafCampaign.loadResult, "loaded")
  luaunit.assertTrue(veafCampaignObjectives.states[1].met)
  luaunit.assertEquals(veafCampaignObjectives.states[2].count, 1)
end

function TestObjectives:test_a_save_written_for_another_list_of_objectives_is_not_applied()
  start({ DESTROY_POTI })
  destroyBuildings("Poti")
  veafCampaign.over = nil
  veafCampaign.writeState()
  start({ DESTROY_POTI, CAPTURE_SENAKI })
  luaunit.assertFalse(veafCampaignObjectives.states[1].met)
end

function TestObjectives:test_the_situation_report_ticks_what_is_met()
  start({ DESTROY_POTI, CAPTURE_SENAKI })
  destroyBuildings("Poti")
  local text = veafCampaign.situationText("blue")
  luaunit.assertStrContains(text, "- [x] destroy Poti")
  luaunit.assertStrContains(text, "- [ ] capture Senaki")
end

-- ---------------------------------------------------------------------------
-- The result file (ticket 02)
-- ---------------------------------------------------------------------------

local RESULT = "C:\\Saved Games\\DCS\\Missions\\Saves\\Objectives\\persistent.result"

--- Read the result file the way the tools do: it must end with its keyword, and it is a plain table.
local function readResult(self)
  local content = self.files[RESULT]
  luaunit.assertNotNil(content, "no result file")
  luaunit.assertStrContains(content, "\n" .. veafCampaign.RESULT_KEYWORD .. "\n")
  return assert(loadstring(content))()
end

function TestObjectives:test_a_victory_leaves_a_result_file_with_what_the_campaign_needs()
  start({ DESTROY_POTI, CAPTURE_SENAKI })
  veafCampaign.zones["Senaki"].entry.owner = "blue"
  destroyBuildings("Poti")
  luaunit.assertEquals(veafCampaign.over, "victory")
  local result = readResult(self)
  luaunit.assertEquals(result.campaign, "Objectives")
  luaunit.assertEquals(result.mission, 1)
  luaunit.assertEquals(result.outcome, "victory")
  luaunit.assertEquals(result.player_side, "blue")
  luaunit.assertItemsEquals(result.zones_held, { "Kobuleti", "Senaki" })
  luaunit.assertEquals(result.owners.Poti, "red")
  luaunit.assertEquals(result.factories_destroyed, { "Poti" })
  luaunit.assertEquals(result.depots_destroyed, {})
  luaunit.assertEquals(#result.objectives, 2)
  luaunit.assertEquals(result.objectives[1].kind, "destroy")
  luaunit.assertTrue(result.objectives[1].met)
end

function TestObjectives:test_a_defeat_leaves_a_result_file_too()
  start({ { kind = "spare", zones = { "Senaki" } } })
  veafCampaign.zones["Senaki"]:onUnitLost(1, 1)
  veafCampaignObjectives.evaluate()
  local result = readResult(self)
  luaunit.assertEquals(result.outcome, "defeat")
  luaunit.assertTrue(result.objectives[1].failed)
end

function TestObjectives:test_a_reset_leaves_no_result_and_covers_none()
  start({ DESTROY_POTI })
  veafCampaign.endCampaign("victory")
  local before = self.files[RESULT]
  luaunit.assertNotNil(before)
  veafCampaign.over = nil
  veafCampaign.endCampaign("reset")
  luaunit.assertEquals(self.files[RESULT], before)
end

function TestObjectives:test_a_mission_without_objectives_leaves_a_result_too()
  start(nil)
  for _, name in ipairs({ "Senaki", "Poti", "Zugdidi" }) do
    veafCampaign.zones[name].entry.owner = "blue"
  end
  veafCampaign.checkOutcome()
  luaunit.assertEquals(#readResult(self).objectives, 0)
end

function TestObjectives:test_a_sanitized_install_writes_no_result_and_does_not_fail()
  start({ DESTROY_POTI })
  veafCampaign.fileSystem = function()
    return nil, nil, nil
  end
  luaunit.assertFalse(veafCampaign.writeResult("victory"))
end

-- ---------------------------------------------------------------------------
-- The save of mission N is not the start of mission N+1
-- ---------------------------------------------------------------------------

function TestObjectives:test_a_save_of_another_mission_of_the_campaign_is_not_applied()
  start({ CAPTURE_SENAKI })
  veafCampaign.zones["Kobuleti"].entry.owner = "red"
  veafCampaign.writeState()
  veafCampaign.data = missionData({ CAPTURE_SENAKI })
  veafCampaign.data.mission = 2
  veafCampaign.initialize()
  luaunit.assertEquals(veafCampaign.loadResult, "other")
  luaunit.assertEquals(veafCampaign.zones["Kobuleti"].entry.owner, "blue")
end

function TestObjectives:test_a_save_of_the_same_mission_is_applied()
  start({ CAPTURE_SENAKI })
  veafCampaign.zones["Kobuleti"].entry.owner = "red"
  veafCampaign.writeState()
  start({ CAPTURE_SENAKI })
  luaunit.assertEquals(veafCampaign.loadResult, "loaded")
end

os.exit(luaunit.LuaUnit.run())
