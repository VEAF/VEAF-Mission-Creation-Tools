--- Tests for veafCampaignEvents.lua (FEAT-CAMPAIGN-REX-FEEDBACK-2026-12-12 tickets 04 and 05): the assaults of the
--- players' side that leave on their own, a convoy that calls for support, a JTAC over the zone the players attack.
local _base = debug.getinfo(1, "S").source:match("^@(.+)[\\/]") or "."
luaunit = dofile(_base .. "/luaunit.lua")
dofile(_base .. "/dcs_mocks.lua")
local src = _base .. "/../../src/scripts/veaf"
veafAircraftSpawn = { roles = {} }
for _, name in ipairs({
  "veaf",
  "veafI18n",
  "veafScheduler",
  "veafMath",
  "veafGeo",
  "veafMissionDb",
  "veafDcsSpawner",
  "dcsUnits",
  "veafUnits",
  "veafCasMission",
  "veafEventHandler",
  "veafRadio",
  "veafNamedPoints",
  "veafLive",
  "veafCampaign",
  "veafCampaignOps",
  "veafCampaignEconomy",
  "veafCampaignLogistics",
  "veafCampaignDirected",
  "veafCampaignObjectives",
  "veafCampaignEvents",
}) do
  dofile(src .. "/" .. name .. ".lua")
end

local BLUE = coalition.side.BLUE

-- ---------------------------------------------------------------------------
-- Helpers
-- ---------------------------------------------------------------------------

local function zone(name, owner, x, extra)
  local entry = {
    name = name,
    x = x,
    z = 0,
    radius = 2000,
    owner = owner,
    size = { size = 1, defense = 1, armor = 1, long_range_sam = false },
  }
  if owner ~= "neutral" then
    entry.garrison = { { name = name .. " garrison", units = { { type = "T-72B", x = 10, z = 20, heading = 0, alive = true } } } }
  end
  for key, value in pairs(extra or {}) do
    entry[key] = value
  end
  return entry
end

--- Kobuleti (blue airfield) — Poti (blue) — Senaki (red airfield) — Zugdidi (red), 50 km apart along x.
local function data(dynamic, senaki)
  return {
    format_version = 1,
    campaign = "Events",
    mission = 1,
    persistent = true,
    player_side = "blue",
    dynamic = dynamic or {},
    zones = {
      zone("Kobuleti", "blue", 0, { airbase = "Kobuleti" }),
      zone("Poti", "blue", 50000),
      zone("Senaki", senaki or "red", 100000, { airbase = "Senaki-Kolkhi" }),
      zone("Zugdidi", "red", 150000),
    },
    connections = { { "Kobuleti", "Poti" }, { "Poti", "Senaki" }, { "Senaki", "Zugdidi" } },
    sides = {},
  }
end

local function unitAt(x, options)
  options = options or {}
  local unit = { x = x, flying = options.flying, name = options.name or "unit" }
  function unit:isExist()
    return true
  end
  function unit:getLife()
    return 1
  end
  function unit:getPoint()
    return { x = self.x, y = 0, z = 0 }
  end
  function unit:inAir()
    return self.flying == true
  end
  function unit:getTypeName()
    return options.type or "M-1 Abrams"
  end
  function unit:getName()
    return self.name
  end
  function unit:getCoalition()
    return BLUE
  end
  function unit:getPlayerName()
    return options.player
  end
  function unit:getGroup()
    return {
      getID = function()
        return 77
      end,
    }
  end
  return unit
end

--- A DCS group with one unit, which leaves the world when destroyed.
local function addGroup(name, unit)
  local group
  group = {
    isExist = function()
      return Group.getByName(name) ~= nil
    end,
    getUnits = function()
      return { unit }
    end,
    destroy = function()
      dcs_mocks.removeGroup(name)
    end,
  }
  dcs_mocks.addGroup(name, group)
end

local SAVED = {
  { "veafCampaign", "fileSystem" },
  { "veafCampaign", "sendConvoy" },
  { "veafCampaign", "convoyHunters" },
  { "coalition", "getPlayers" },
  { "trigger", "action" },
}

local function setUpSuite(self)
  dcs_mocks.reset()
  self.saved = { language = veaf.config.language, spawn = veafSpawn, groundAI = veafGroundAI, callbacks = veafEventHandler.callbacks }
  for index, path in ipairs(SAVED) do
    self.saved[index] = _G[path[1]][path[2]]
  end
  veaf.config.language = "en"
  veafEventHandler.callbacks = {}
  veafCampaign.fileSystem = function()
    return nil, nil, "no disk in this test"
  end
  self.player = unitAt(100000, { flying = true, name = "player", player = "Rex" })
  local this = self
  coalition.getPlayers = function(side)
    return side == BLUE and { this.player } or {}
  end
  veafCampaign.convoyHunters = function()
    return {}
  end
  -- what is said, whoever it is said to
  self.told = {}
  trigger.action = setmetatable({
    outTextForCoalition = function(_, text)
      table.insert(this.told, text)
    end,
    outTextForGroup = function(_, text)
      table.insert(this.told, text)
    end,
  }, { __index = self.saved[5] })
  -- an assault convoy as `sendConvoy` makes it: paid once it leaves, what really left
  self.convoys = {}
  veafCampaign.sendConvoy = function(side, from, to, purchased, armor)
    local record = {
      name = "convoy " .. (#this.convoys + 1),
      side = side,
      from = from.name,
      to = to.name,
      sent = armor or { "M-1 Abrams" },
      absorbed = {},
      purchased = purchased,
      sentAt = timer.getTime(),
      timeout = 1000000,
    }
    record.alive = { unpack(record.sent) }
    if not purchased then
      veafCampaign.pay(side, veafCampaign.unitsPrice(record.sent), "partial", "convoy", "convoy")
    end
    addGroup(record.name, unitAt(from.entry.x, { name = record.name .. " 1" }))
    table.insert(veafCampaign.convoys, record)
    table.insert(this.convoys, record)
    return record
  end
  veafGroundAI = { convoysByGroupName = {} }
  self.drones = {}
  veafSpawn = {
    airUnitTemplates = { ["VEAFSPAWN-MQ9"] = {} },
    convertLaserToFreq = function()
      return 30
    end,
    spawnAFAC = function(point, _, _, _, _, _, _, _, code)
      local name = "drone " .. (#this.drones + 1)
      addGroup(name, unitAt(point.x, { flying = true, name = name }))
      table.insert(this.drones, { name = name, x = point.x, code = code })
      return name
    end,
  }
  veafCampaign.listeners, veafCampaign.saveParts, veafCampaign.failures = {}, {}, {}
  veafCampaign.beatHooks, veafCampaign.selfChecks = {}, {}
  timer.setTime(0)
end

local function tearDownSuite(self)
  for index, path in ipairs(SAVED) do
    _G[path[1]][path[2]] = self.saved[index]
  end
  veaf.config.language, veafSpawn, veafGroundAI = self.saved.language, self.saved.spawn, self.saved.groundAI
  veafEventHandler.callbacks = self.saved.callbacks
  veafCampaign.data = nil
  veafCampaign.listeners, veafCampaign.saveParts, veafCampaign.failures = {}, {}, {}
  veafCampaign.beatHooks, veafCampaign.selfChecks = {}, {}
end

local function start(dynamic, senaki)
  dynamic = dynamic or {}
  dynamic.attacks = dynamic.attacks or { "red", "blue" }
  veafCampaign.data = data(dynamic, senaki)
  veafCampaign.initialize()
end

--- One beat of what this lot added, and of the board.
local function beat(now)
  timer.setTime(now)
  for _, record in ipairs(veafCampaign.convoys) do
    veafCampaign.refreshConvoy(record)
  end
  veafCampaignEvents.beat(now)
  veafCampaignEconomy.checkTasks()
end

--- Blue's counter-attack is due now.
local function counterAttack(now)
  timer.setTime(now)
  veafCampaign.nextAttack = { blue = now, red = now + 1000000 }
  veafCampaign.launchOffensives(now)
end

local function tasksOf(kind)
  local found = {}
  for _, task in ipairs(veafCampaignEconomy.tasks) do
    if task.kind == kind then
      table.insert(found, task)
    end
  end
  return found
end

local function heard(self, text)
  for _, told in ipairs(self.told) do
    if told:find(text, 1, true) then
      return true
    end
  end
  return false
end

--- The convoy's watch saw a shot at that time.
local function fireOn(record, at)
  veafGroundAI.convoysByGroupName[record.name] = { lastFireExchanged = at }
end

--- A zone lost a unit at that time.
local function lossIn(name, at)
  local lost = veafCampaign.zones[name]
  lost.lastLossAt, lost.lastLossOwner = at, lost.entry.owner
end

local function convoyFrom(side, purchased)
  return veafCampaign.sendConvoy(side, veafCampaign.zones.Poti, veafCampaign.zones.Senaki, purchased)
end

-- ---------------------------------------------------------------------------
-- Friendly assaults (ticket 04)
-- ---------------------------------------------------------------------------
TestFriendlyAssault = { setUp = setUpSuite, tearDown = tearDownSuite }

function TestFriendlyAssault:test_none_leaves_unless_the_players_side_is_listed()
  start({ attacks = { "red" } })
  counterAttack(900)
  luaunit.assertEquals(#self.convoys, 0)
end

function TestFriendlyAssault:test_a_convoy_leaves_and_an_escort_task_asks_the_players_to_cover_it()
  start()
  counterAttack(900)
  luaunit.assertEquals(#self.convoys, 1)
  local record = self.convoys[1]
  luaunit.assertEquals({ record.side, record.from, record.to, record.auto }, { "blue", "Poti", "Senaki", true })
  local tasks = tasksOf("escort")
  luaunit.assertEquals(#tasks, 1)
  luaunit.assertEquals(tasks[1].zone, "Senaki")
  luaunit.assertEquals(tasks[1].reward, 300)
  luaunit.assertNotNil(tasks[1].markId)
  luaunit.assertTrue(heard(self, "Escort the assault convoy to Senaki"))
  -- on the web map the task is where the convoy is, not on its target
  luaunit.assertNotNil(veafCampaignEconomy.sitacTasks()[1].target)
end

function TestFriendlyAssault:test_the_enemy_s_assaults_have_no_task_and_no_budget()
  start({ attacks = { "red" }, resources = { auto_share = 0 } })
  timer.setTime(900)
  veafCampaign.nextAttack = { red = 900 }
  veafCampaign.launchOffensives(900)
  luaunit.assertEquals(#self.convoys, 1)
  luaunit.assertNil(self.convoys[1].auto)
  luaunit.assertEquals(#tasksOf("escort"), 0)
end

function TestFriendlyAssault:test_the_escort_task_is_paid_when_the_convoy_takes_the_zone()
  start()
  counterAttack(900)
  local record, credits = self.convoys[1], veafCampaignEconomy.credits
  beat(910)
  luaunit.assertEquals(#tasksOf("escort"), 1)
  record.ended, record.absorbed, record.alive = true, { "M-1 Abrams" }, {}
  veafCampaign.zones.Senaki.entry.owner = "blue"
  beat(920)
  luaunit.assertEquals(#tasksOf("escort"), 0)
  luaunit.assertEquals(veafCampaignEconomy.credits, credits + 300)
  luaunit.assertEquals(next(veafCampaign.failures), nil)
end

function TestFriendlyAssault:test_a_convoy_destroyed_withdraws_its_task_and_two_in_a_row_give_the_target_up()
  start({ attack_seconds = 900 })
  for index = 1, 2 do
    local now = index * 900
    counterAttack(now)
    luaunit.assertEquals(#self.convoys, index)
    dcs_mocks.removeGroup(self.convoys[index].name)
    beat(now + 10)
    beat(now + 20) -- judged once
    luaunit.assertEquals(#tasksOf("escort"), 0)
  end
  luaunit.assertTrue(veafCampaign.givenUp("convoy", "blue", "Senaki"))
  counterAttack(2700)
  luaunit.assertEquals(#self.convoys, 2)
  counterAttack(1820 + 3600)
  luaunit.assertEquals(#self.convoys, 3, "tried again an hour later")
end

function TestFriendlyAssault:test_a_failure_already_counted_is_not_counted_twice()
  start()
  counterAttack(900)
  self.convoys[1].retiring = "it fell back under fire" -- `checkConvoyGoal` recorded it, a player keeps it in play
  dcs_mocks.removeGroup(self.convoys[1].name)
  beat(910)
  luaunit.assertEquals(next(veafCampaign.failures), nil)
end

function TestFriendlyAssault:test_the_hour_s_budget_holds_it_back()
  start({ resources = { start = 1000, background_per_hour = 0, auto_share = 1 }, factory = { per_hour = 0 } })
  counterAttack(900)
  luaunit.assertEquals(#self.convoys, 0)
end

function TestFriendlyAssault:test_the_reserve_holds_it_back()
  start({ resources = { start = 110, reserve = 100, auto_share = 100 } })
  counterAttack(900)
  luaunit.assertEquals(#self.convoys, 0)
  luaunit.assertEquals(veafCampaignLogistics.stock("blue", "ground"), 110)
end

function TestFriendlyAssault:test_an_assault_on_a_neutral_zone_waits_for_points_instead_of_being_lost()
  start({ resources = { start = 110, reserve = 100, auto_share = 100 } }, "neutral")
  luaunit.assertNotNil(veafCampaign.pendingAssaults["Senaki|blue"])
  timer.setTime(10000)
  veafCampaign.pendingAssaults["Senaki|red"] = nil
  veafCampaign.launchDueAssaults(10000)
  luaunit.assertEquals(#self.convoys, 0)
  luaunit.assertNotNil(veafCampaign.pendingAssaults["Senaki|blue"])
  veafCampaignLogistics.credit("blue", 1000)
  veafCampaign.launchDueAssaults(10010)
  luaunit.assertEquals(#self.convoys, 1)
  luaunit.assertNil(veafCampaign.pendingAssaults["Senaki|blue"])
end

function TestFriendlyAssault:test_the_ground_and_the_air_have_a_budget_each()
  start()
  local air = veafCampaignOps.autoBudgetLeft("blue", 0, "air")
  local ground = veafCampaignOps.autoBudgetLeft("blue", 0, "ground")
  veafCampaignOps.bookAuto("blue", 40, "ground", 0)
  luaunit.assertEquals(veafCampaignOps.autoBudgetLeft("blue", 0, "air"), air)
  luaunit.assertTrue(veafCampaignOps.autoBudgetLeft("blue", 0, "ground") < ground)
end

--- The worst case of the rule: every assault lost at once, for six hours.
function TestFriendlyAssault:test_six_hours_of_assaults_all_lost_at_once_never_empty_the_stock()
  for _, share in ipairs({ 25, 100 }) do
    self.convoys = {}
    veafCampaign.convoys, veafCampaign.failures = {}, {}
    start({ attack_seconds = 60, resources = { auto_share = share } })
    local reserve = veafCampaign.setting("resources", "reserve")
    for now = 60, 6 * 3600, 60 do
      local before = #self.convoys
      counterAttack(now)
      if #self.convoys > before then
        dcs_mocks.removeGroup(self.convoys[#self.convoys].name)
      end
      beat(now)
      luaunit.assertTrue(veafCampaignLogistics.stock("blue", "ground") >= reserve, "stock at " .. now)
    end
    luaunit.assertTrue(#self.convoys > 0 and #self.convoys <= 14, "convoys " .. #self.convoys)
  end
end

function TestFriendlyAssault:test_the_convoy_s_task_takes_no_place_on_the_board_nor_on_its_target()
  start({ tasks = { count = 1 } })
  counterAttack(900)
  veafCampaign.convoys = {} -- the board draws its own attack target
  veafCampaignEconomy.refreshTasks()
  local attacks = tasksOf("attack")
  luaunit.assertEquals(#attacks, 1)
  luaunit.assertEquals(attacks[1].zone, "Senaki")
end

function TestFriendlyAssault:test_a_convoy_s_task_is_not_saved()
  start()
  counterAttack(900)
  luaunit.assertEquals(#tasksOf("escort"), 1)
  for _, saved in ipairs(veafCampaignEconomy.save().tasks) do
    luaunit.assertNotEquals(saved.kind, "escort")
  end
end

function TestFriendlyAssault:test_the_mark_follows_the_convoy()
  start()
  local unit = unitAt(50000, { name = "lead" })
  counterAttack(900)
  addGroup(self.convoys[1].name, unit)
  beat(910)
  local task = tasksOf("escort")[1]
  local mark = task.markId
  unit.x = 53000
  beat(920)
  luaunit.assertNotEquals(task.markId, mark)
  luaunit.assertEquals(task.markedAt.x, 53000)
end

function TestFriendlyAssault:test_a_player_who_joins_hears_of_the_convoy_to_cover()
  start()
  counterAttack(900)
  self.told = {}
  local original = veafCampaign.playerUnitOf
  veafCampaign.playerUnitOf = function()
    return self.player, "Rex"
  end
  veafCampaign.onPlayerBirth({})
  veafCampaign.playerUnitOf = original
  luaunit.assertEquals(#self.told, 1)
  luaunit.assertStrContains(self.told[1], "our convoys to cover.")
  luaunit.assertStrContains(self.told[1], "from Poti to Senaki")
end

function TestFriendlyAssault:test_the_players_are_told_when_the_convoy_closes_in()
  start()
  counterAttack(900)
  local record = self.convoys[1]
  record.reported = true
  addGroup(record.name, unitAt(90000))
  self.told = {}
  veafCampaign.followConvoyProgress(record, 2000)
  luaunit.assertTrue(heard(self, "Our assault convoy is 10 km from Senaki"))
end

function TestFriendlyAssault:test_assaults_lost_or_under_way_leave_the_players_their_attack_task()
  start()
  local function offered()
    for _, task in ipairs(veafCampaignEconomy.candidateTasks()) do
      if task.kind == "attack" then
        return task.zone
      end
    end
  end
  veafCampaignEconomy.tasks = {}
  convoyFrom("blue")
  luaunit.assertEquals(offered(), "Senaki")
  veafCampaign.convoys = {}
  for _ = 1, 2 do
    veafCampaign.recordFailure("convoy", "blue", "Poti", "Senaki", "destroyed")
  end
  luaunit.assertNil(veafCampaign.attackTarget("blue"))
  luaunit.assertEquals(offered(), "Senaki")
end

-- ---------------------------------------------------------------------------
-- A convoy calling for support (ticket 05)
-- ---------------------------------------------------------------------------
TestConvoySupport = { setUp = setUpSuite, tearDown = tearDownSuite }

function TestConvoySupport:test_a_friendly_convoy_under_fire_calls_once()
  start()
  local record = convoyFrom("blue", true)
  beat(100)
  luaunit.assertEquals(#tasksOf("support"), 0)
  fireOn(record, 105)
  beat(110)
  beat(120)
  local tasks = tasksOf("support")
  luaunit.assertEquals(#tasks, 1)
  luaunit.assertEquals(tasks[1].reward, 200)
  luaunit.assertTrue(heard(self, "Losing it will cost 150 credits"))
end

function TestConvoySupport:test_nobody_in_the_air_an_enemy_convoy_or_the_event_off_makes_no_call()
  start()
  self.player.flying = false
  fireOn(convoyFrom("blue", true), 100)
  beat(100)
  luaunit.assertEquals(#tasksOf("support"), 0)
  self.player.flying = true
  veafCampaign.convoys = {}
  fireOn(convoyFrom("red"), 100)
  beat(100)
  luaunit.assertEquals(#tasksOf("support"), 0)
  veafCampaign.data.dynamic.events = { convoy_support = false }
  fireOn(convoyFrom("blue", true), 100)
  beat(100)
  luaunit.assertEquals(#tasksOf("support"), 0)
end

function TestConvoySupport:test_a_convoy_left_in_peace_long_enough_pays()
  start()
  local record = convoyFrom("blue", true)
  fireOn(record, 100)
  beat(100)
  fireOn(record, 200)
  beat(499)
  luaunit.assertEquals(#tasksOf("support"), 1)
  local credits = veafCampaignEconomy.credits
  beat(500) -- 300 s after the last shot
  luaunit.assertEquals(#tasksOf("support"), 0)
  luaunit.assertEquals(veafCampaignEconomy.credits, credits + 200)
end

function TestConvoySupport:test_a_convoy_destroyed_costs_credits_never_below_zero()
  for _, case in ipairs({ { 500, 350 }, { 100, 0 } }) do
    start()
    veafCampaignEconomy.credits = case[1]
    local record = convoyFrom("blue", true)
    fireOn(record, 100)
    beat(100)
    dcs_mocks.removeGroup(record.name)
    self.told = {}
    beat(110)
    luaunit.assertEquals(#tasksOf("support"), 0)
    luaunit.assertEquals(veafCampaignEconomy.credits, case[2])
    luaunit.assertTrue(heard(self, string.format("Credits: -%d", case[1] - case[2])))
    veafCampaign.convoys, veafCampaignEconomy.tasks = {}, {}
  end
end

function TestConvoySupport:test_a_convoy_destroyed_with_nobody_in_the_air_costs_nothing()
  start()
  local record = convoyFrom("blue", true)
  fireOn(record, 100)
  beat(100)
  self.player.flying = false
  dcs_mocks.removeGroup(record.name)
  local credits = veafCampaignEconomy.credits
  beat(110)
  luaunit.assertEquals(#tasksOf("support"), 0)
  luaunit.assertEquals(veafCampaignEconomy.credits, credits)
end

function TestConvoySupport:test_a_convoy_taken_off_the_road_before_it_arrived_pays_nothing()
  for _, case in ipairs({ { "supply", false, 0 }, { "supply", true, 200 }, { nil, false, 0 } }) do
    start()
    local record = convoyFrom("blue", true)
    record.kind = case[1]
    fireOn(record, 100)
    beat(100)
    local credits = veafCampaignEconomy.credits
    record.ended, record.retired, record.arrived = true, true, case[2]
    beat(110)
    luaunit.assertEquals(#tasksOf("support"), 0)
    luaunit.assertEquals(veafCampaignEconomy.credits, credits + case[3])
    veafCampaign.convoys, veafCampaignEconomy.tasks = {}, {}
  end
end

-- ---------------------------------------------------------------------------
-- A JTAC over the zone the players attack (ticket 05)
-- ---------------------------------------------------------------------------
TestJtacEvent = { setUp = setUpSuite, tearDown = tearDownSuite }

--- An air stock deep enough for several drones an hour.
local function rich(events)
  start({ air = { start = 2000, stock_max = 5000, per_base_per_hour = 0 }, events = events })
end

function TestJtacEvent:test_a_drone_joins_the_players_who_attack_a_zone()
  rich()
  beat(100)
  luaunit.assertEquals(#self.drones, 0, "nothing attacked")
  lossIn("Senaki", 100)
  beat(110)
  luaunit.assertEquals(#self.drones, 1)
  luaunit.assertEquals(self.drones[1].x, 100000)
  luaunit.assertEquals(self.drones[1].code, 1687)
  luaunit.assertTrue(heard(self, "A JTAC drone supports the attack on Senaki"))
  luaunit.assertTrue(veafCampaign.isDetected(veafCampaign.zones.Senaki))
  luaunit.assertEquals(veafCampaignLogistics.stock("blue", "air"), 2000 - veafCampaign.unitPrice("MQ-9 Reaper"))
end

function TestJtacEvent:test_nobody_near_a_zone_of_ours_an_old_loss_or_the_event_off_brings_none()
  rich()
  self.player.x = 60000
  lossIn("Senaki", 100)
  beat(110)
  self.player.x, self.player.flying = 100000, false
  beat(120)
  self.player.flying = true
  veafCampaign.zones.Senaki.lastLossAt = nil
  lossIn("Poti", 120)
  self.player.x = 50000
  beat(130)
  self.player.x = 100000
  lossIn("Senaki", 130)
  beat(430)
  veafCampaign.data.dynamic.events = { jtac = false }
  lossIn("Senaki", 430)
  beat(440)
  luaunit.assertEquals(#self.drones, 0)
end

function TestJtacEvent:test_one_at_a_time_then_a_pause_after_it_leaves()
  rich()
  lossIn("Senaki", 100)
  beat(100)
  lossIn("Senaki", 1890)
  beat(1890)
  luaunit.assertEquals(#self.drones, 1)
  beat(1900) -- 1800 s over the zone
  luaunit.assertNil(Group.getByName("drone 1"))
  luaunit.assertTrue(heard(self, "The JTAC drone leaves Senaki"))
  lossIn("Senaki", 3690)
  beat(3690)
  luaunit.assertEquals(#self.drones, 1)
  beat(3700)
  luaunit.assertEquals(#self.drones, 2)
end

function TestJtacEvent:test_it_leaves_once_the_zone_falls()
  rich()
  lossIn("Senaki", 100)
  beat(100)
  veafCampaign.zones.Senaki.entry.owner = "blue"
  beat(110)
  luaunit.assertNil(Group.getByName("drone 1"))
  luaunit.assertNil(veafCampaignEvents.jtac)
end

function TestJtacEvent:test_two_drones_lost_in_a_row_give_the_zone_up()
  rich({ jtac_cooldown_seconds = 0 })
  for index = 1, 2 do
    lossIn("Senaki", index * 100)
    beat(index * 100)
    luaunit.assertEquals(#self.drones, index)
    dcs_mocks.removeGroup("drone " .. index)
    beat(index * 100 + 10)
  end
  lossIn("Senaki", 300)
  beat(300)
  luaunit.assertEquals(#self.drones, 2)
end

function TestJtacEvent:test_the_budget_and_the_reserve_hold_it_back()
  for _, dynamic in ipairs({
    { air = { start = 1000, per_base_per_hour = 0 }, resources = { auto_share = 1 } },
    { air = { start = 110, per_base_per_hour = 0 }, resources = { auto_share = 100 } },
  }) do
    start(dynamic)
    lossIn("Senaki", 100)
    beat(100)
    luaunit.assertEquals(#self.drones, 0)
  end
end

function TestJtacEvent:test_none_over_a_zone_with_a_drone_bought_in_the_shop()
  rich()
  veafCampaignEconomy.credits = 1000
  luaunit.assertTrue(veafCampaignEconomy.buy({ "jtac", "Senaki" }))
  luaunit.assertEquals(self.drones[1].code, 1688)
  lossIn("Senaki", 100)
  beat(100)
  luaunit.assertEquals(#self.drones, 1)
end

function TestJtacEvent:test_a_mission_without_the_drone_s_template_asks_for_none()
  rich()
  veafSpawn.airUnitTemplates = {}
  lossIn("Senaki", 100)
  beat(100)
  luaunit.assertEquals(#self.drones, 0)
end

function TestJtacEvent:test_a_drone_that_cannot_be_launched_costs_nothing_and_is_not_asked_for_at_every_beat()
  rich()
  local asked = 0
  veafSpawn.spawnAFAC = function()
    asked = asked + 1
    return false
  end
  for now = 100, 200, 10 do
    lossIn("Senaki", now)
    beat(now)
  end
  luaunit.assertEquals(asked, 1)
  luaunit.assertEquals(veafCampaignLogistics.stock("blue", "air"), 2000)
end

function TestJtacEvent:test_what_we_lost_in_a_zone_the_enemy_just_took_is_no_attack_of_ours()
  rich()
  self.player.x = 50000
  local poti = veafCampaign.zones.Poti
  poti:onUnitLost(1, 1)
  poti.entry.owner = "red"
  beat(10)
  luaunit.assertEquals(#self.drones, 0)
  lossIn("Poti", 20)
  beat(20)
  luaunit.assertEquals(#self.drones, 1)
end

function TestJtacEvent:test_the_callsign_of_a_drone_that_is_gone_names_one_over_another_zone()
  rich()
  local spawn = veafSpawn.spawnAFAC
  veafSpawn.spawnAFAC = function(...)
    self.drones = {}
    return spawn(...)
  end
  local zones = veafCampaign.zones
  veafCampaignEconomy.launchDrone(zones.Senaki, 1687)
  dcs_mocks.removeGroup("drone 1")
  veafCampaignEconomy.launchDrone(zones.Zugdidi, 1688)
  luaunit.assertFalse(veafCampaignEconomy.droneOver(zones.Senaki))
  luaunit.assertTrue(veafCampaignEconomy.droneOver(zones.Zugdidi))
end

function TestJtacEvent:test_the_friendly_cap_comes_first_on_the_hour_s_budget()
  local price = veafCampaign.unitPrice("MQ-9 Reaper")
  for _, case in ipairs({ { { "red" }, 1 }, { { "red", "blue" }, 0 } }) do
    self.drones = {}
    -- the whole stock may be spent: enough for the drone, not for a CAP after it
    local air = { start = price + 110, per_base_per_hour = 0, blue = { cap = { type = "F-15C", count = 2 } } }
    start({ cap = case[1], air = air, resources = { auto_share = 100 } })
    lossIn("Senaki", 100)
    beat(100)
    luaunit.assertEquals(#self.drones, case[2])
    dcs_mocks.removeGroup("drone 1")
  end
end

os.exit(luaunit.LuaUnit.run())
