--- Tests for the game master on the campaign (FEAT-CAMPAIGN-SITAC-GAME-MASTER): the `_task` marker command and the
--- tasks it posts (`defend`, free tasks), and the website's actions run in the mission.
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
dofile(src .. "/veafMarkers.lua")
dofile(src .. "/veafCommands.lua")
dofile(src .. "/veafSecurity.lua")
-- the aircraft roles the sorties use are veafAircraftSpawn's; the module registers its own into the table
veafAircraftSpawn = { roles = {} }
dofile(src .. "/veafLive.lua")
dofile(src .. "/veafCampaign.lua")
dofile(src .. "/veafCampaignOps.lua")
dofile(src .. "/veafCampaignEconomy.lua")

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

--- Kobuleti (blue) — Poti (neutral) — Senaki (red) — Zugdidi (red).
local function data(dynamic)
  return {
    format_version = 1,
    campaign = "Game master",
    mission = 1,
    persistent = true,
    player_side = "blue",
    dynamic = dynamic or { air = {} },
    zones = {
      zone("Kobuleti", "blue", 0),
      zone("Poti", "neutral", 50000),
      zone("Senaki", "red", 100000),
      zone("Zugdidi", "red", 150000),
    },
    connections = { { "Kobuleti", "Poti" }, { "Poti", "Senaki" }, { "Senaki", "Zugdidi" } },
    sides = {},
  }
end

local function setUpSuite(self)
  dcs_mocks.reset()
  dcs_mocks.clearUnitsAndGroups()
  self.saved = {
    fileSystem = veafCampaign.fileSystem,
    getPlayers = coalition.getPlayers,
    callbacks = veafEventHandler.callbacks,
    language = veaf.config.language,
    handlers = veafCommands.commandHandlers,
    policy = veafCommands.markerPolicy,
    markToCoalition = trigger.action.markToCoalition,
    llToLo = coord.LLtoLO,
    loToLl = coord.LOtoLL,
    securityDisabled = veaf.SecurityDisabled,
  }
  veaf.config.language = "en"
  veaf.SecurityDisabled = false
  veafEventHandler.callbacks = {}
  veafCommands.commandHandlers = {}
  veafCommands.markerPolicy = nil
  veafCampaign.fileSystem = function()
    return nil, nil, nil
  end
  coalition.getPlayers = function()
    return {}
  end
  self.marks = {}
  local this = self
  trigger.action.markToCoalition = function(id, text, point, side)
    table.insert(this.marks, { id = id, text = text, point = point, side = side })
  end
  -- latitude is x / 1000 and longitude z / 1000 both ways, enough to follow a point through
  coord.LLtoLO = function(lat, lon)
    return { x = lat * 1000, y = 0, z = lon * 1000 }
  end
  coord.LOtoLL = function(p)
    return p.x / 1000, p.z / 1000, 0
  end
  veafCampaign.listeners = {}
  veafCampaign.saveParts = {}
  veafCampaign.convoys = {}
end

local function tearDownSuite(self)
  veafCampaign.fileSystem = self.saved.fileSystem
  coalition.getPlayers = self.saved.getPlayers
  veafEventHandler.callbacks = self.saved.callbacks
  veaf.config.language = self.saved.language
  veafCommands.commandHandlers = self.saved.handlers
  veafCommands.markerPolicy = self.saved.policy
  trigger.action.markToCoalition = self.saved.markToCoalition
  coord.LLtoLO = self.saved.llToLo
  coord.LOtoLL = self.saved.loToLl
  veaf.SecurityDisabled = self.saved.securityDisabled
  veafCampaign.data = nil
  veafCampaign.listeners = {}
  veafCampaign.saveParts = {}
  veafCampaign.convoys = {}
  veafSecurity.delegatedLevels = {}
end

local function start(dynamic)
  veafCampaign.data = data(dynamic)
  veafCampaign.initialize()
  veafCampaignEconomy.credits = 0
end

--- Run the `_task` command as the game master types it, at a marker `x` metres north.
local function gm(text, x)
  return veafCampaignEconomy.taskCommand(text, { x = x or 0, y = 0, z = 0 })
end

local function gmTasks()
  local found = {}
  for _, task in ipairs(veafCampaignEconomy.tasks) do
    if task.by == "gm" then
      table.insert(found, task)
    end
  end
  return found
end

--- A ground group of one unit at `point`, alive while `state.alive`.
local function groundGroup(name, point, state, side)
  state = state or { alive = true }
  side = side or coalition.side.RED
  local unit = {
    isExist = function()
      return state.alive
    end,
    getLife = function()
      return state.alive and 1 or 0
    end,
    getPoint = function()
      return { x = point.x, y = 0, z = point.z }
    end,
    getName = function()
      return name .. "-1"
    end,
  }
  dcs_mocks.addGroup(name, {
    _coalition = side,
    getCoalition = function()
      return side
    end,
    getName = function()
      return name
    end,
    isExist = function()
      return state.alive
    end,
    getUnits = function()
      return state.alive and { unit } or {}
    end,
    getSize = function()
      return state.alive and 1 or 0
    end,
    getCategory = function()
      return Group.Category.GROUND
    end,
  })
  return state
end

-- ---------------------------------------------------------------------------
-- The `_task` marker command (ticket 01)
-- ---------------------------------------------------------------------------
TestGameMasterTasks = { setUp = setUpSuite, tearDown = tearDownSuite }

function TestGameMasterTasks:test_an_attack_goes_on_the_zone_nearest_the_marker_with_the_default_reward()
  start()
  luaunit.assertTrue(gm("_task attack", 99000))
  local task = gmTasks()[1]
  luaunit.assertEquals({ task.kind, task.zone, task.reward, task.by }, { "attack", "Senaki", 300, "gm" })
  luaunit.assertNotNil(task.id)
  luaunit.assertEquals(#self.marks, 1)
  luaunit.assertEquals(self.marks[1].side, BLUE)
  luaunit.assertEquals(#dcs_mocks.messagesContaining("New task: Attack Senaki (300 cr.)"), 1)
end

function TestGameMasterTasks:test_a_named_zone_and_a_set_reward()
  start()
  luaunit.assertTrue(gm("_task attack, zone zugdidi, reward 750", 0))
  local task = gmTasks()[1]
  luaunit.assertEquals({ task.zone, task.reward }, { "Zugdidi", 750 })
end

-- FIX-CAMPAIGN-NAMES-AND-BRIEFING-SECTIONS 01
function TestGameMasterTasks:test_a_zone_is_found_and_marked_by_its_label()
  start()
  veafCampaign.zones["Zugdidi"].entry.label = "Zugdidi power plant"
  luaunit.assertTrue(gm("_task attack, zone zugdidi power plant", 0))
  luaunit.assertEquals(gmTasks()[1].zone, "Zugdidi", "the name stays the key")
  luaunit.assertStrContains(self.marks[1].text, "Zugdidi power plant")
end

function TestGameMasterTasks:test_a_zone_s_name_wins_over_another_zone_s_label()
  start()
  veafCampaign.zones["Senaki"].entry.label = "Zugdidi"
  luaunit.assertTrue(gm("_task attack, zone Zugdidi", 0))
  luaunit.assertEquals(gmTasks()[1].zone, "Zugdidi")
end

function TestGameMasterTasks:test_a_kind_that_does_not_suit_the_zone_is_refused()
  start()
  local ok, message = gm("_task attack, zone Kobuleti")
  luaunit.assertFalse(ok)
  luaunit.assertStrContains(message, "Kobuleti")
  luaunit.assertEquals(#gmTasks(), 0)
end

function TestGameMasterTasks:test_an_unknown_verb_gets_the_help()
  start()
  local ok, message = gm("_task bombard")
  luaunit.assertFalse(ok)
  luaunit.assertStrContains(message, "_task <kind>")
end

function TestGameMasterTasks:test_the_list_gives_each_open_task_an_id()
  start()
  gm("_task attack", 99000)
  gm("_task air")
  local ok, message = gm("_task list")
  luaunit.assertTrue(ok)
  luaunit.assertStrContains(message, "#" .. gmTasks()[1].id .. " Attack Senaki (300 cr.)")
  luaunit.assertStrContains(message, "#" .. gmTasks()[2].id .. " Air superiority")
end

function TestGameMasterTasks:test_a_task_closed_paid_pays_its_reward()
  start()
  gm("_task attack, reward 450", 99000)
  local id = gmTasks()[1].id
  luaunit.assertTrue(gm("_task close, id " .. id .. ", paid"))
  luaunit.assertEquals(#gmTasks(), 0)
  luaunit.assertEquals(veafCampaignEconomy.credits, 450)
  luaunit.assertEquals(dcs_mocks.marksRemoved[#dcs_mocks.marksRemoved], self.marks[1].id)
end

function TestGameMasterTasks:test_a_task_closed_cancelled_pays_nothing()
  start()
  gm("_task attack", 99000)
  local id = gmTasks()[1].id
  luaunit.assertTrue(gm("_task close, id " .. id .. ", cancel"))
  luaunit.assertEquals(#gmTasks(), 0)
  luaunit.assertEquals(veafCampaignEconomy.credits, 0)
  luaunit.assertEquals(#dcs_mocks.messagesContaining("Task cancelled: Attack Senaki"), 1)
end

function TestGameMasterTasks:test_a_close_without_paid_or_cancel_or_with_an_unknown_id_is_refused()
  start()
  gm("_task attack", 99000)
  local id = gmTasks()[1].id
  luaunit.assertFalse(gm("_task close, id " .. id))
  luaunit.assertFalse(gm("_task close, id 999, paid"))
  luaunit.assertEquals(#gmTasks(), 1)
end

function TestGameMasterTasks:test_the_board_fills_its_places_around_a_game_master_task()
  start({ air = {}, tasks = { count = 1 } })
  gm("_task attack, zone Zugdidi")
  veafCampaignEconomy.refreshTasks()
  local automatic = 0
  for _, task in ipairs(veafCampaignEconomy.tasks) do
    if task.by ~= "gm" then
      automatic = automatic + 1
    end
  end
  luaunit.assertEquals(automatic, 1, "the game master's task takes no place")
  luaunit.assertEquals(#veafCampaignEconomy.tasks, 2)
end

function TestGameMasterTasks:test_the_board_survives_a_restart()
  start()
  gm("_task attack, zone Zugdidi, reward 600")
  veafCampaignEconomy.refreshTasks()
  local count = #veafCampaignEconomy.tasks
  local saved = veafCampaignEconomy.save()
  veafCampaignEconomy.tasks = {}
  self.marks = {}
  veafCampaignEconomy.load(saved)
  luaunit.assertEquals(#veafCampaignEconomy.tasks, count)
  local task = gmTasks()[1]
  luaunit.assertEquals({ task.kind, task.zone, task.reward, task.by }, { "attack", "Zugdidi", 600, "gm" })
  luaunit.assertEquals(#self.marks, count - 1, "every zone task gets its mark back, air superiority has none")
  -- a new task never takes an id a saved one holds
  gm("_task air")
  local ids = {}
  for _, posted in ipairs(veafCampaignEconomy.tasks) do
    luaunit.assertNil(ids[posted.id])
    ids[posted.id] = true
  end
end

function TestGameMasterTasks:test_an_option_given_without_its_value_is_refused_not_raised()
  start()
  for _, text in ipairs({ "_task attack, zone", "_task free, group, text Go", "_task free, text", "_task defend, zone Kobuleti, minutes" }) do
    local ok, done, message = pcall(gm, text)
    luaunit.assertTrue(ok, text .. " raised: " .. tostring(done))
    luaunit.assertFalse(done, text)
    luaunit.assertNotNil(message, text)
  end
  luaunit.assertEquals(#gmTasks(), 0)
end

function TestGameMasterTasks:test_a_zone_left_out_of_the_mission_is_never_the_task_s_zone()
  start()
  local lost = veafCampaign.zones.Senaki
  lost.placed = false
  lost.entry.x, lost.entry.z = nil, nil
  local ok, raised, told = pcall(gm, "_task attack", 110000)
  luaunit.assertTrue(ok, tostring(raised))
  luaunit.assertTrue(raised, tostring(told))
  luaunit.assertEquals(gmTasks()[1].zone, "Zugdidi")
  gm("_task attack, zone Senaki")
  luaunit.assertEquals(#gmTasks(), 1, "a zone with no place is not offered by name either")
end

function TestGameMasterTasks:test_the_command_is_the_admin_s_a_pilot_is_refused()
  start()
  -- the level the website or a pilot's marker carries: a known pilot is refused, the admin runs it
  local done = veafCommands.executeAs({ x = 99000, y = 0, z = 0 }, "_task attack", BLUE, veafSecurity.LEVEL_KNOWN_PILOT)
  luaunit.assertFalse(done)
  luaunit.assertEquals(#gmTasks(), 0)
  done = veafCommands.executeAs({ x = 99000, y = 0, z = 0 }, "_task attack", BLUE, veafSecurity.LEVEL_ADMIN)
  luaunit.assertTrue(done)
  luaunit.assertEquals(#gmTasks(), 1)
end

-- ---------------------------------------------------------------------------
-- The `defend` kind (ticket 02)
-- ---------------------------------------------------------------------------
TestGameMasterDefend = { setUp = setUpSuite, tearDown = tearDownSuite }

function TestGameMasterDefend:test_done_when_its_duration_runs_out_with_the_zone_still_ours()
  start()
  timer.setTime(100)
  luaunit.assertTrue(gm("_task defend, zone Kobuleti, minutes 30"))
  local task = gmTasks()[1]
  luaunit.assertEquals(task.ends, 100 + 1800)
  luaunit.assertEquals(task.reward, veafCampaignEconomy.REWARDS.defend)
  timer.setTime(1899)
  veafCampaignEconomy.checkTasks()
  luaunit.assertEquals(#gmTasks(), 1)
  timer.setTime(1900)
  veafCampaignEconomy.checkTasks()
  luaunit.assertEquals(#gmTasks(), 0)
  luaunit.assertEquals(veafCampaignEconomy.credits, veafCampaignEconomy.REWARDS.defend)
end

function TestGameMasterDefend:test_done_when_the_assault_on_it_is_over()
  start()
  gm("_task defend, zone Kobuleti")
  veafCampaignEconomy.checkTasks()
  luaunit.assertEquals(#gmTasks(), 1, "no assault yet: nothing to have held")
  local assault = { side = "red", to = "Kobuleti", ended = false }
  table.insert(veafCampaign.convoys, assault)
  veafCampaignEconomy.checkTasks()
  luaunit.assertEquals(#gmTasks(), 1, "the assault is on its way")
  assault.ended = true
  veafCampaignEconomy.checkTasks()
  luaunit.assertEquals(#gmTasks(), 0)
  luaunit.assertEquals(veafCampaignEconomy.credits, veafCampaignEconomy.REWARDS.defend)
end

function TestGameMasterDefend:test_an_assault_under_way_at_a_restart_pays_nothing()
  -- the assault's convoy is not restored: the restarted mission would read the defence as held and pay it
  start()
  gm("_task defend, zone Kobuleti")
  table.insert(veafCampaign.convoys, { side = "red", to = "Kobuleti", ended = false })
  veafCampaignEconomy.checkTasks()
  local saved = veafCampaignEconomy.save()
  veafCampaignEconomy.tasks = {}
  veafCampaign.convoys = {}
  veafCampaignEconomy.load(saved)
  veafCampaignEconomy.checkTasks()
  luaunit.assertEquals(#gmTasks(), 1)
  luaunit.assertEquals(veafCampaignEconomy.credits, 0)
end

function TestGameMasterDefend:test_withdrawn_when_the_zone_falls()
  start()
  gm("_task defend, zone Kobuleti, minutes 30")
  veafCampaign.zones["Kobuleti"].entry.owner = "red"
  veafCampaignEconomy.checkTasks()
  luaunit.assertEquals(#gmTasks(), 0)
  luaunit.assertEquals(veafCampaignEconomy.credits, 0)
  luaunit.assertEquals(#dcs_mocks.messagesContaining("Task withdrawn: Defend Kobuleti"), 1)
end

function TestGameMasterDefend:test_refused_on_a_zone_that_is_not_ours()
  start()
  luaunit.assertFalse(gm("_task defend, zone Senaki"))
end

function TestGameMasterDefend:test_the_time_left_survives_a_restart()
  start()
  timer.setTime(100)
  gm("_task defend, zone Kobuleti, minutes 30")
  local saved = veafCampaignEconomy.save()
  veafCampaignEconomy.tasks = {}
  timer.setTime(10)
  veafCampaignEconomy.load(saved)
  luaunit.assertEquals(gmTasks()[1].ends, 10 + 1800)
end

-- ---------------------------------------------------------------------------
-- Free tasks (ticket 03)
-- ---------------------------------------------------------------------------
TestGameMasterFreeTasks = { setUp = setUpSuite, tearDown = tearDownSuite }

function TestGameMasterFreeTasks:test_a_group_target_closes_and_pays_when_the_group_is_destroyed()
  start()
  local state = groundGroup("Red convoy", { x = 70000, z = 0 })
  luaunit.assertTrue(gm("_task free, group Red convoy, reward 500, text Destroy the convoy, now"))
  local task = gmTasks()[1]
  luaunit.assertEquals({ task.kind, task.group, task.text, task.reward }, { "free", "Red convoy", "Destroy the convoy, now", 500 })
  luaunit.assertEquals(self.marks[1].point.x, 70000)
  veafCampaignEconomy.checkTasks()
  luaunit.assertEquals(#gmTasks(), 1)
  state.alive = false
  veafCampaignEconomy.checkTasks()
  luaunit.assertEquals(#gmTasks(), 0)
  luaunit.assertEquals(veafCampaignEconomy.credits, 500)
end

function TestGameMasterFreeTasks:test_a_friendly_group_s_loss_pays_nothing_the_game_master_closes_it()
  start()
  local state = groundGroup("Blue supply", { x = 20000, z = 0 }, nil, coalition.side.BLUE)
  gm("_task free, group Blue supply, text Escort the supply convoy")
  state.alive = false
  veafCampaignEconomy.checkTasks()
  luaunit.assertEquals(#gmTasks(), 1)
  luaunit.assertEquals(veafCampaignEconomy.credits, 0)
end

function TestGameMasterFreeTasks:test_the_nearest_group_to_the_marker()
  start()
  groundGroup("Far", { x = 90000, z = 0 })
  groundGroup("Near", { x = 61000, z = 0 })
  luaunit.assertTrue(gm("_task free, nearest, text Kill it", 60000))
  luaunit.assertEquals(gmTasks()[1].group, "Near")
end

function TestGameMasterFreeTasks:test_a_group_not_found_is_refused()
  start()
  luaunit.assertFalse(gm("_task free, group Nobody, text Kill it"))
  luaunit.assertFalse(gm("_task free, nearest, text Kill it", 60000))
end

function TestGameMasterFreeTasks:test_a_free_task_needs_a_text()
  start()
  luaunit.assertFalse(gm("_task free", 60000))
end

function TestGameMasterFreeTasks:test_a_point_target_stays_open_until_the_game_master_closes_it()
  start()
  luaunit.assertTrue(gm("_task free, text Recon the bridge", 42000))
  local task = gmTasks()[1]
  luaunit.assertEquals(task.point, { x = 42000, z = 0 })
  luaunit.assertEquals(self.marks[1].point.x, 42000)
  veafCampaignEconomy.checkTasks()
  luaunit.assertEquals(#gmTasks(), 1)
  luaunit.assertTrue(gm("_task close, id " .. task.id .. ", paid"))
  luaunit.assertEquals(veafCampaignEconomy.credits, veafCampaignEconomy.REWARDS.free)
end

function TestGameMasterFreeTasks:test_the_mark_follows_a_moving_group()
  start()
  local point = { x = 70000, z = 0 }
  groundGroup("Tanker", point)
  gm("_task free, group Tanker, text Escort the tanker")
  local first = self.marks[1].id
  point.x = 70100 -- a hundred metres: not worth a new mark
  veafCampaignEconomy.checkTasks()
  luaunit.assertEquals(#self.marks, 1)
  point.x = 75000
  veafCampaignEconomy.checkTasks()
  luaunit.assertEquals(#self.marks, 2)
  luaunit.assertEquals(self.marks[2].point.x, 75000)
  luaunit.assertEquals(dcs_mocks.marksRemoved[#dcs_mocks.marksRemoved], first)
  luaunit.assertEquals(gmTasks()[1].markId, self.marks[2].id)
end

-- ---------------------------------------------------------------------------
-- The sitac carries the new kinds (ticket 04)
-- ---------------------------------------------------------------------------
TestGameMasterSitac = { setUp = setUpSuite, tearDown = tearDownSuite }

function TestGameMasterSitac:test_defend_carries_its_end_and_free_its_text_and_target()
  start()
  timer.setTime(100)
  groundGroup("Red convoy", { x = 70000, z = 3000 })
  gm("_task defend, zone Kobuleti, minutes 10")
  gm("_task free, group Red convoy, text Destroy the convoy")
  gm("_task free, text Recon the bridge", 42000)
  local missions = {}
  for _, mission in ipairs(veafCampaignEconomy.sitacTasks()) do
    missions[mission.kind .. (mission.text or "")] = mission
  end
  local defend = missions["defend"]
  luaunit.assertEquals({ defend.zone, defend.ends, defend.by }, { "Kobuleti", 700, "gm" })
  luaunit.assertEquals(defend.title, veaf.t("campaign.task.defend", "Kobuleti", veafCampaignEconomy.REWARDS.defend))
  local convoy = missions["freeDestroy the convoy"]
  luaunit.assertNil(convoy.zone)
  luaunit.assertEquals(convoy.target, { 70, 3 })
  luaunit.assertEquals(convoy.title, veaf.t("campaign.task.free", "Destroy the convoy", veafCampaignEconomy.REWARDS.free))
  luaunit.assertEquals(missions["freeRecon the bridge"].target, { 42, 0 })
  luaunit.assertNotNil(convoy.id)
end

-- ---------------------------------------------------------------------------
-- The website's actions, run in the mission (ticket 06)
-- ---------------------------------------------------------------------------
TestWebsiteActions = { setUp = setUpSuite, tearDown = tearDownSuite }

function TestWebsiteActions:setUp()
  setUpSuite(self)
  self.sent = {}
  local this = self
  self.savedBot = dcsbot
  dcsbot = {
    sendBotTable = function(message)
      table.insert(this.sent, message)
    end,
  }
  self.ran = {}
  local function handler(keyphrase)
    return function(pos, event)
      if not event.text:find(keyphrase, 1, true) then
        return false
      end
      table.insert(this.ran, { text = event.text, pos = pos, side = event.coalition, author = event.author })
      return true
    end
  end
  start()
  veafCommands.registerCommandHandler(handler("_smoke"), 1, "KNOWN_PILOT", "_smoke")
  veafCommands.registerCommandHandler(handler("_destroy"), 1, "ADMIN", "_destroy")
  veafCommands.registerCommandHandler(handler("_pause"), 1, "SENIOR_PILOT", "_pause")
  veafCommands.registerCommandHandler(handler("_info"), 1, "OPEN", "_info")
end

function TestWebsiteActions:tearDown()
  dcsbot = self.savedBot
  tearDownSuite(self)
end

local function marker(text, level)
  return { id = "a1", user = "Zip", role = "pilot_advanced", level = level, kind = "marker", lat = 42, lon = 3, text = text }
end

function TestWebsiteActions:test_a_marker_command_runs_at_its_level_at_the_map_point_for_the_players_side()
  local result = veafCampaignEconomy.websiteAction(marker("_smoke red", veafSecurity.LEVEL_KNOWN_PILOT))
  luaunit.assertTrue(result.ok)
  luaunit.assertEquals(#self.ran, 1)
  luaunit.assertEquals({ self.ran[1].pos.x, self.ran[1].pos.z }, { 42000, 3000 })
  luaunit.assertEquals(self.ran[1].side, BLUE)
  luaunit.assertEquals(self.ran[1].author, "Zip (site)")
end

function TestWebsiteActions:test_a_command_above_the_level_is_refused()
  local result = veafCampaignEconomy.websiteAction(marker("_destroy", veafSecurity.LEVEL_KNOWN_PILOT))
  luaunit.assertFalse(result.ok)
  luaunit.assertEquals(result.reason, "level")
  luaunit.assertEquals(#self.ran, 0)
  luaunit.assertTrue(veafCampaignEconomy.websiteAction(marker("_destroy", veafSecurity.LEVEL_ADMIN)).ok)
end

-- FEAT-CAMPAIGN-SITAC-ACCESS 02: the website's base pilot acts at level 0, what a player with no level runs in game
function TestWebsiteActions:test_level_0_runs_an_open_marker_command()
  local result = veafCampaignEconomy.websiteAction(marker("_info", 0))
  luaunit.assertTrue(result.ok)
  luaunit.assertEquals(#self.ran, 1)
end

function TestWebsiteActions:test_level_0_buys_a_shop_item()
  local price = veafCampaignEconomy.price("intel")
  veafCampaignEconomy.credits = price
  local result = veafCampaignEconomy.websiteAction({
    id = "b1",
    user = "Cadet",
    role = "pilot",
    level = 0,
    kind = "campaign",
    action = "buy",
    item = "intel",
    target = "Senaki",
  })
  luaunit.assertTrue(result.ok)
  luaunit.assertEquals(veafCampaignEconomy.credits, 0)
end

function TestWebsiteActions:test_level_0_is_refused_a_secured_marker_command()
  for _, text in ipairs({ "_smoke red", "_pause", "_destroy" }) do
    local result = veafCampaignEconomy.websiteAction(marker(text, 0))
    luaunit.assertFalse(result.ok, text)
    luaunit.assertEquals(result.reason, "level", text)
  end
  luaunit.assertEquals(#self.ran, 0)
end

function TestWebsiteActions:test_a_senior_pilot_runs_a_senior_command_and_not_an_admin_one()
  luaunit.assertTrue(veafCampaignEconomy.websiteAction(marker("_pause", veafSecurity.LEVEL_SENIOR_PILOT)).ok)
  luaunit.assertTrue(veafCampaignEconomy.websiteAction(marker("_smoke red", veafSecurity.LEVEL_SENIOR_PILOT)).ok)
  luaunit.assertEquals(veafCampaignEconomy.websiteAction(marker("_destroy", veafSecurity.LEVEL_SENIOR_PILOT)).reason, "level")
end

function TestWebsiteActions:test_the_admin_runs_every_command()
  for _, text in ipairs({ "_info", "_smoke red", "_pause", "_destroy" }) do
    luaunit.assertTrue(veafCampaignEconomy.websiteAction(marker(text, veafSecurity.LEVEL_ADMIN)).ok, text)
  end
end

function TestWebsiteActions:test_a_negative_level_is_refused_even_an_open_command()
  local result = veafCampaignEconomy.websiteAction(marker("_info", -1))
  luaunit.assertFalse(result.ok)
  luaunit.assertEquals(result.reason, "level")
  luaunit.assertEquals(#self.ran, 0)
end

function TestWebsiteActions:test_the_log_line_names_the_user_his_role_and_his_level()
  local lines = {}
  local logger = veaf.loggers.get(veafCampaignEconomy.Id)
  local info = logger.info
  logger.info = function(_, fmt, ...)
    table.insert(lines, string.format(fmt, ...))
  end
  veafCampaignEconomy.websiteAction(marker("_info", 0))
  logger.info = info
  local found = false
  for _, line in ipairs(lines) do
    if line:find("website action [_info] by [Zip] (pilot_advanced, level 0): done", 1, true) then
      found = true
    end
  end
  luaunit.assertTrue(found, table.concat(lines, "\n"))
end

function TestWebsiteActions:test_a_level_above_the_admin_s_counts_as_the_admin_s_and_no_level_is_refused()
  luaunit.assertTrue(veafCampaignEconomy.websiteAction(marker("_destroy", 1000)).ok)
  local result = veafCampaignEconomy.websiteAction(marker("_smoke red", nil))
  luaunit.assertFalse(result.ok)
  luaunit.assertEquals(result.reason, "level")
end

function TestWebsiteActions:test_an_unknown_command_or_a_missing_point_is_refused()
  luaunit.assertEquals(veafCampaignEconomy.websiteAction(marker("_nothing", veafSecurity.LEVEL_ADMIN)).reason, "unknown")
  local request = marker("_smoke red", veafSecurity.LEVEL_ADMIN)
  request.lat = nil
  luaunit.assertEquals(veafCampaignEconomy.websiteAction(request).reason, "bad_request")
end

function TestWebsiteActions:test_a_task_the_mission_refuses_is_a_refusal_with_its_reason()
  -- `_task` answers "handled" even when it refuses (it tells the author itself): the website must still hear the refusal
  local result = veafCampaignEconomy.websiteAction(marker("_task close, id 99, paid", veafSecurity.LEVEL_ADMIN))
  luaunit.assertFalse(result.ok)
  luaunit.assertEquals(result.reason, "refused")
  luaunit.assertEquals(result.message, veaf.t("campaign.gm_task.no_task", 99))
end

function TestWebsiteActions:test_a_task_the_mission_posts_answers_with_its_message()
  local result = veafCampaignEconomy.websiteAction(marker("_task free, text Escort the convoy", veafSecurity.LEVEL_ADMIN))
  luaunit.assertTrue(result.ok)
  luaunit.assertStrContains(result.message, "Escort the convoy")
  luaunit.assertEquals(#veafCampaignEconomy.tasks, 1)
end

function TestWebsiteActions:test_a_task_marker_placed_in_game_keeps_no_answer_for_the_website()
  veafCampaignEconomy.onTaskMarker({ x = 0, y = 0, z = 0 }, { idx = 7, text = "_task list", coalition = BLUE })
  luaunit.assertEquals(veafCommands.delegatedAnswers[7], nil)
end

function TestWebsiteActions:test_a_purchase_is_paid_from_the_side_s_credits()
  local price = veafCampaignEconomy.price("intel")
  veafCampaignEconomy.credits = price + 5
  local result = veafCampaignEconomy.websiteAction({
    id = "a2",
    user = "Zip",
    role = "pilot_advanced",
    level = veafSecurity.LEVEL_KNOWN_PILOT,
    kind = "campaign",
    action = "buy",
    item = "intel",
    target = "Senaki",
  })
  luaunit.assertTrue(result.ok)
  luaunit.assertEquals(veafCampaignEconomy.credits, 5)
end

function TestWebsiteActions:test_an_upgrade_of_another_era_is_refused()
  local era = veaf.config.era
  veaf.config.era = veaf.ERA.COLD_WAR
  veafCampaignEconomy.credits = 100000
  local result = veafCampaignEconomy.websiteAction({
    id = "a9",
    user = "Zip",
    role = "pilot_advanced",
    level = veafSecurity.LEVEL_KNOWN_PILOT,
    kind = "campaign",
    action = "upgrade",
    upgrade = "patriot",
    zone = "Kobuleti",
  })
  veaf.config.era = era
  luaunit.assertFalse(result.ok)
  luaunit.assertEquals(veafCampaignEconomy.credits, 100000)
end

function TestWebsiteActions:test_a_purchase_for_a_zone_left_out_of_the_mission_is_refused()
  veafCampaignEconomy.credits = 100000
  veafCampaign.zones.Senaki.placed = false
  local result = veafCampaignEconomy.websiteAction({
    id = "a10",
    user = "Zip",
    role = "pilot_advanced",
    level = veafSecurity.LEVEL_KNOWN_PILOT,
    kind = "campaign",
    action = "buy",
    item = "intel",
    target = "Senaki",
  })
  luaunit.assertFalse(result.ok)
  luaunit.assertEquals(veafCampaignEconomy.credits, 100000)
end

function TestWebsiteActions:test_a_purchase_the_side_cannot_pay_is_refused_and_says_why()
  veafCampaignEconomy.credits = 0
  local result = veafCampaignEconomy.websiteAction({
    id = "a3",
    user = "Zip",
    role = "pilot_advanced",
    level = veafSecurity.LEVEL_KNOWN_PILOT,
    kind = "campaign",
    action = "buy",
    item = "intel",
    target = "Senaki",
  })
  luaunit.assertFalse(result.ok)
  luaunit.assertEquals(result.reason, "refused")
  luaunit.assertStrContains(result.message, tostring(veafCampaignEconomy.price("intel")))
  luaunit.assertEquals(veafCampaignEconomy.credits, 0)
end

function TestWebsiteActions:test_an_unknown_campaign_action_is_refused()
  local result = veafCampaignEconomy.websiteAction({ id = "a4", user = "Zip", level = 1, kind = "campaign", action = "steal" })
  luaunit.assertFalse(result.ok)
  luaunit.assertEquals(result.reason, "bad_request")
end

function TestWebsiteActions:test_the_assault_order_asks_the_level_its_radio_entry_asks()
  local function assault(level)
    return veafCampaignEconomy.websiteAction({
      id = "a5",
      user = "Zip",
      level = level,
      kind = "campaign",
      action = "assault",
      from = "Kobuleti",
      to = "Poti",
    })
  end
  -- free outside a persistent campaign: a secured command, a senior pilot's
  veafCampaign.data.persistent = false
  luaunit.assertEquals(assault(veafSecurity.LEVEL_KNOWN_PILOT).reason, "level")
  luaunit.assertNotEquals(assault(veafSecurity.LEVEL_SENIOR_PILOT).reason, "level")
  -- never for a red players' side: the order is blue's
  veafCampaign.data.persistent = true
  veafCampaign.data.player_side = "red"
  luaunit.assertEquals(assault(veafSecurity.LEVEL_ADMIN).reason, "level")
end

function TestWebsiteActions:test_each_action_is_traced_told_to_the_side_and_answered_to_the_bot()
  veafCampaignEconomy.websiteAction(marker("_smoke red", veafSecurity.LEVEL_KNOWN_PILOT))
  luaunit.assertTrue(#dcs_mocks.findLog("Zip") > 0)
  luaunit.assertTrue(#dcs_mocks.findLog("pilot_advanced") > 0)
  local told = dcs_mocks.messagesContaining("Zip (site)")
  luaunit.assertEquals(#told, 1)
  luaunit.assertEquals(told[1].target, BLUE)
  luaunit.assertEquals(#self.sent, 1)
  luaunit.assertEquals(self.sent[1].command, "campaignActionResult")
  luaunit.assertEquals({ self.sent[1].id, self.sent[1].ok }, { "a1", true })
end

function TestWebsiteActions:test_the_sitac_lists_the_shop_with_prices_and_targets()
  local shop = veafCampaignEconomy.sitacShop()
  local byId = {}
  for _, item in ipairs(shop.items) do
    byId[item.id] = item
  end
  luaunit.assertEquals(byId.intel.price, veafCampaignEconomy.price("intel"))
  luaunit.assertEquals(byId.intel.title, veaf.t("campaign.shop.item.intel"))
  local targets = {}
  for _, target in ipairs(byId.intel.targets) do
    table.insert(targets, target.name)
  end
  luaunit.assertEquals(targets, { "Senaki", "Zugdidi" })
  luaunit.assertNil(byId.escort, "an escort is for the buyer's own group: none from the site")
end

os.exit(luaunit.LuaUnit.run())
