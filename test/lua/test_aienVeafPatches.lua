--- What VEAF changes in the vendored AIEN.lua, and the settings veaf.lua gives it.
--
-- The file is upstream's plus a short list of patches marked `VEAF` (see `manual_steps` in
-- vendored.yaml). A bump re-applies them by hand: each one has its test here, so that a forgotten
-- patch fails instead of shipping.
local _base = debug.getinfo(1, "S").source:match("^@(.+)[\\/]") or "."
luaunit = dofile(_base .. "/luaunit.lua")
dofile(_base .. "/dcs_mocks.lua")

dofile(_base .. "/../../src/scripts/community/AIEN.lua")
local _tasksAfterLoad = #dcs_mocks.scheduledTasks
dofile(_base .. "/../../src/scripts/veaf/veaf.lua")

local GROUND_UNIT = 2
local AIRPLANE = 0

local _lastId = 0

--- A unit and its group, as the AIEN event handlers read them.
local function _unitInGroup(groupName, unitCategory, attributes)
  _lastId = _lastId + 1
  local unit = {
    _id = _lastId,
    _attributes = attributes,
    getTypeName = function()
      return "M-113"
    end,
    getCategory = function()
      return Object.Category.UNIT, unitCategory
    end,
  }
  dcs_mocks.addUnit(groupName .. "-1", unit)
  local group = {
    _id = _lastId,
    getUnits = function()
      return { unit }
    end,
    getCategory = function()
      return GROUND_UNIT -- DCS's Group.Category.GROUND is 2 too; the mock's table says 0
    end,
    getCoalition = function()
      return coalition.side.BLUE
    end,
    getController = function()
      return { setOption = function() end }
    end,
  }
  dcs_mocks.addGroup(groupName, group)
  unit.getGroup = function()
    return group
  end
  return unit, group
end

TestAienVeafPatches = {}

function TestAienVeafPatches:setUp()
  self.config = {}
  for key, value in pairs(AIEN.config) do
    self.config[key] = value
  end
  self.loggers = AIEN.loggers
  self.ctld, self.csar = ctld, csar
  self.saved = {
    getCategory = Object.getCategory,
    unitGetGroup = Unit.getGroup,
    groupGetCategory = Group.getCategory,
    stop = trigger.action.groupStopMoving,
  }
  self.stopped = {}
  Object.getCategory = function(object)
    return object:getCategory()
  end
  Unit.getGroup = function(unit)
    return unit:getGroup()
  end
  Group.getCategory = function(group)
    return group:getCategory()
  end
  trigger.action.groupStopMoving = function(group)
    table.insert(self.stopped, group:getName())
  end
end

function TestAienVeafPatches:tearDown()
  for key in pairs(AIEN.config) do
    AIEN.config[key] = self.config[key]
  end
  AIEN.loggers = self.loggers
  ctld, csar = self.ctld, self.csar
  Object.getCategory = self.saved.getCategory
  Unit.getGroup = self.saved.unitGetGroup
  Group.getCategory = self.saved.groupGetCategory
  trigger.action.groupStopMoving = self.saved.stop
end

--- Hit a vehicle of a group with a plane, and tell whether AIEN took the group in hand.
function TestAienVeafPatches:_handles(groupName)
  self.stopped = {}
  AIEN.config.firemissions = false -- the counter-battery is not what this looks at
  local target = _unitInGroup(groupName, GROUND_UNIT, { ["Vehicles"] = true })
  local shooter = _unitInGroup("shooter", AIRPLANE, { ["Air"] = true })
  AIEN.eventHandler:onEvent({ id = world.event.S_EVENT_HIT, target = target, initiator = shooter })
  return #self.stopped == 1
end

function TestAienVeafPatches:test_loading_the_script_starts_nothing()
  luaunit.assertTrue(AIEN.config.dontInitialize)
  luaunit.assertEquals(_tasksAfterLoad, 0)
end

function TestAienVeafPatches:test_without_an_inclusion_tag_every_group_is_handled()
  luaunit.assertNil(AIEN.config.AIEN_icl_tag)
  luaunit.assertTrue(self:_handles("convoy"))
end

function TestAienVeafPatches:test_an_inclusion_tag_leaves_the_other_groups_alone()
  AIEN.config.AIEN_icl_tag = "SMART"
  luaunit.assertFalse(self:_handles("convoy"))
  luaunit.assertTrue(self:_handles("convoy SMART"))
end

function TestAienVeafPatches:test_the_exclusion_tag_wins_over_the_inclusion_tag()
  AIEN.config.AIEN_icl_tag = "SMART"
  luaunit.assertFalse(self:_handles("convoy SMART XCL"))
end

function TestAienVeafPatches:test_messages_go_through_the_veaf_logger()
  local received = {}
  AIEN.loggers = {
    get = function(id)
      return {
        info = function(_, text, ...)
          table.insert(received, id .. "|" .. text:format(...))
        end,
      }
    end,
  }
  dcs_mocks.logs = {}
  -- a hit with neither target nor shooter is the one event AIEN always logs
  AIEN.eventHandler:onEvent({ id = world.event.S_EVENT_HIT })
  luaunit.assertEquals(received, { "AIEN|AIEN.event_hit: both unit and shooter nil" })
  luaunit.assertEquals(dcs_mocks.logs, {})
end

function TestAienVeafPatches:test_without_a_logger_messages_go_to_the_dcs_log()
  AIEN.loggers = nil
  dcs_mocks.logs = {}
  AIEN.eventHandler:onEvent({ id = world.event.S_EVENT_HIT })
  luaunit.assertEquals(#dcs_mocks.logs, 1)
end

function TestAienVeafPatches:test_a_drone_birth_does_not_raise_with_the_details_logged()
  -- upstream 1.5 names the drone through a variable that no longer exists at that point
  AIEN.config.AIEN_debugProcessDetail = true
  local drone = _unitInGroup("reaper", AIRPLANE, { ["UAVs"] = true })
  AIEN.eventHandler:onEvent({ id = world.event.S_EVENT_BIRTH, initiator = drone })
end

function TestAienVeafPatches:test_no_infantry_is_loaded_while_the_cycle_is_not_started()
  -- upstream 1.5 loads the carriers at birth: with neither CTLD nor CSAR, each one that is hit would
  -- then dismount soldiers, in missions that never started AIEN (the Normandy Open Training)
  ctld, csar = nil, nil -- luacheck: ignore
  luaunit.assertTrue(AIEN.config.dismount)
  AIEN.config.AIEN_debugProcessDetail = true -- it is what says that a team was loaded
  AIEN.loggers = nil
  dcs_mocks.logs = {}
  local carrier = _unitInGroup("apc", GROUND_UNIT, { ["APC"] = true, ["Vehicles"] = true })
  AIEN.eventHandler:onEvent({ id = world.event.S_EVENT_BIRTH, initiator = carrier })
  for _, entry in ipairs(dcs_mocks.logs) do
    luaunit.assertNotStrContains(entry.text, "loadDismountTeams")
  end
end

--- A vehicle is hit while the cycle is not started, with an artillery group in range and a radar near:
--- the fire orders the artillery gets, and the texts its side reads.
function TestAienVeafPatches:_counterBattery()
  local orders, texts = 0, {}
  local arty, artyGroup = _unitInGroup("arty", GROUND_UNIT, { ["Ground Units"] = true, ["Indirect fire"] = true, ["Artillery"] = true })
  arty.getTypeName = function()
    return "M-109"
  end
  local controller = {
    setOption = function() end,
    getDetectedTargets = function()
      return {}
    end,
    pushTask = function()
      orders = orders + 1
    end,
  }
  arty.getController = function()
    return controller
  end
  artyGroup.getController = arty.getController
  arty.getLife = function()
    return 10
  end
  arty.getLife0 = arty.getLife
  arty.getAmmo = function()
    return { { count = 10, desc = {} } }
  end
  arty.getVelocity = function()
    return { x = 0, y = 0, z = 0 }
  end
  arty.getDesc = function()
    return { life = 10, speedMaxOffRoad = 10 }
  end
  artyGroup.getSize = function()
    return 1
  end
  artyGroup.getInitialSize = artyGroup.getSize
  local radar = _unitInGroup("radar", GROUND_UNIT, { ["EWR"] = true })
  local target = _unitInGroup("truck", GROUND_UNIT, { ["Vehicles"] = true })
  local shooter = _unitInGroup("tank", GROUND_UNIT, { ["Ground Units"] = true })
  shooter.getPoint = function()
    return { x = 3000, y = 0, z = 0 }
  end

  -- DCS's `Unit.isExist(unit)` is `unit:isExist()`
  local unitMeta, groupMeta = getmetatable(Unit), getmetatable(Group)
  local asMethods = {
    __index = function(_, method)
      return function(object, ...)
        return object[method](object, ...)
      end
    end,
  }
  setmetatable(Unit, asMethods)
  setmetatable(Group, asMethods)
  local random, searchObjects, outText = math.random, world.searchObjects, trigger.action.outTextForCoalition
  math.random = function(low, high)
    if low == 100 and not high then
      return 10 -- the draw of aie_random(1, 100): the radar always works the shooter's position out
    end
    if high then
      return random(low, high)
    end
    return low and random(low) or random()
  end
  world.searchObjects = function(_, _, handler)
    handler(radar)
  end
  trigger.action.outTextForCoalition = function(_, text)
    table.insert(texts, text)
  end
  dcs_mocks.scheduledTasks = {}
  local ok, problem = pcall(function()
    AIEN.eventHandler:onEvent({ id = world.event.S_EVENT_BIRTH, initiator = arty })
    AIEN.eventHandler:onEvent({ id = world.event.S_EVENT_HIT, target = target, initiator = shooter })
    for _, task in pairs(dcs_mocks.scheduledTasks) do
      task.fn(task.args)
    end
  end)
  setmetatable(Unit, unitMeta)
  setmetatable(Group, groupMeta)
  math.random, world.searchObjects, trigger.action.outTextForCoalition = random, searchObjects, outText
  luaunit.assertTrue(ok, problem)
  return orders, table.concat(texts, "\n")
end

function TestAienVeafPatches:test_counter_battery_without_the_cycle()
  -- the artillery has no `sa` then: upstream skips it
  local orders = self:_counterBattery()
  luaunit.assertEquals(orders, 1)
end

function TestAienVeafPatches:test_a_fire_mission_is_announced()
  -- upstream 1.5 tests `skmsg == false`, which no caller passes: no fire mission was announced any more
  luaunit.assertTrue(AIEN.config.message_feed)
  local _, texts = self:_counterBattery()
  luaunit.assertStrContains(texts, "request fire mission, fire for Effect")
end

function TestAienVeafPatches:test_veaf_keeps_the_ground_groups_from_moving_on_their_own()
  luaunit.assertFalse(AIEN.config.initiative)
end

function TestAienVeafPatches:test_veaf_leaves_the_detailed_log_off()
  -- in 1.5 this flag writes one or more lines per group every 0.2 s, at the info level
  luaunit.assertFalse(AIEN.config.AIEN_debugProcessDetail)
end

--- A ground group the cycle can assess, which writes its name in `assessed` when it is (the assessment asks each unit's
--- controller for its targets).
local function _assessableGroup(name, assessed)
  local unit, group = _unitInGroup(name, GROUND_UNIT, { ["Vehicles"] = true })
  unit.getController = function()
    assessed[name] = true
    return {
      getDetectedTargets = function()
        return {}
      end,
    }
  end
  local answers = { getLife = 1, getLife0 = 1, getVelocity = { x = 0, y = 0, z = 0 }, getPosition = { p = { x = 0, y = 0, z = 0 } } }
  for method, answer in pairs(answers) do
    unit[method] = function()
      return answer
    end
  end
  unit.getAmmo = function() end
  group.getSize = function()
    return 1
  end
  group.getInitialSize = group.getSize
  return unit, group
end

--- Start AIEN's cycle, in a copy of the script of its own (once started, it does not stop), over the groups of
--- `groups`, then hand `body` a function that runs the cycle for a number of steps.
function TestAienVeafPatches:_withTheCycle(groups, body)
  local getGroups, mission, loaded, isExist = coalition.getGroups, env.mission, AIEN, Unit.isExist
  Unit.isExist = function(unit)
    return unit:isExist()
  end
  coalition.getGroups = function(side)
    return side == coalition.side.BLUE and groups or {}
  end
  env.mission = { coalition = {} }
  dcs_mocks.scheduledTasks = {}
  local ok, problem = pcall(function()
    dofile(_base .. "/../../src/scripts/community/AIEN.lua")
    AIEN.performPhaseCycle()
    body(function(steps)
      for _ = 1, steps do
        local due = dcs_mocks.scheduledTasks
        dcs_mocks.scheduledTasks = {}
        for _, task in pairs(due) do
          if task.fn == AIEN.performPhaseCycle then
            task.fn(task.args)
          end
        end
      end
    end)
  end)
  coalition.getGroups, env.mission, AIEN, Unit.isExist = getGroups, mission, loaded, isExist
  luaunit.assertTrue(ok, problem)
end

function TestAienVeafPatches:test_a_group_gone_does_not_stop_the_pass()
  -- in game, 2026-12-17: the Caucasus Open Training loses 142 groups at its start, each ended the pass it was found in,
  -- and the groups listed after it were not assessed, so they never reacted
  local assessed, groups = {}, {}
  for index = 1, 3 do
    local _, group = _assessableGroup("cycle-" .. index, assessed)
    groups[index] = group
  end
  self:_withTheCycle(groups, function(run)
    groups[1].isExist = function()
      return false
    end
    run(3)
  end)
  luaunit.assertNil(assessed["cycle-1"])
  luaunit.assertTrue(assessed["cycle-2"], "the pass stopped at the group that is gone")
  luaunit.assertTrue(assessed["cycle-3"])
end

function TestAienVeafPatches:test_a_group_born_after_the_assessment_is_not_dropped()
  -- in game, 2026-12-17: a group spawned between two assessments met the artillery pass first, which took it out of the
  -- base for the rest of the mission
  local assessed = {}
  local _, first = _assessableGroup("first", assessed)
  self:_withTheCycle({ first }, function(run)
    run(2) -- the first group assessed, the assessment over
    luaunit.assertTrue(assessed["first"])
    local unit = _assessableGroup("born-later", assessed)
    AIEN.eventHandler:onEvent({ id = world.event.S_EVENT_BIRTH, initiator = unit })
    luaunit.assertNil(assessed["born-later"])
    run(20) -- more than a whole cycle of two groups
  end)
  luaunit.assertTrue(assessed["born-later"], "the artillery pass dropped a living group")
end

local runner = luaunit.LuaUnit.new()
os.exit(runner:runSuite())
