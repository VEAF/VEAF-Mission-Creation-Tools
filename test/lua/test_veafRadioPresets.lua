--- Unit tests for veafRadioPresets.lua
---
--- Run:  lua test/lua/test_veafRadioPresets.lua
---
--- Covers:
---   - veafRadioPresets.send: the whole plan to DCSServerBot, a new seq each time; nothing without a plan
---     or without the bot
---   - veafRadioPresets.initialize: first try after FIRST_SEND_SECONDS, retried until the bot is there,
---     MAX_TRIES at most

local _base = debug.getinfo(1, "S").source:match("^@(.+)[\\/]") or "."
luaunit = dofile(_base .. "/luaunit.lua")
dofile(_base .. "/dcs_mocks.lua")
local src = _base .. "/../../src/scripts/veaf"
dofile(src .. "/veaf.lua")
dofile(src .. "/veafRadioPresets.lua")

local MAGIC = { side = "blue", kind = "support", name = "Magic", title = "Magic", freq = 282.2, mod = "AM" }

local sent
local function fakeBot()
  sent = {}
  dcsbot = {
    sendBotTable = function(message)
      table.insert(sent, message)
    end,
  }
end

TestVeafRadioPresets = {}

function TestVeafRadioPresets:setUp()
  dcs_mocks.scheduledTasks = {}
  timer.setTime(0)
  veafRadioPresets.Plan = { MAGIC }
  veafRadioPresets.seq = 0
  fakeBot()
end

function TestVeafRadioPresets:tearDown()
  dcsbot = nil
end

function TestVeafRadioPresets:test_send_gives_the_whole_plan_with_a_new_seq()
  -- WHEN
  luaunit.assertTrue(veafRadioPresets.send())
  luaunit.assertTrue(veafRadioPresets.send())

  -- THEN
  luaunit.assertEquals(#sent, 2)
  luaunit.assertEquals(sent[1].command, "radioPresets")
  luaunit.assertEquals(sent[1].theatre, "Caucasus")
  luaunit.assertEquals(sent[1].presets, { MAGIC })
  luaunit.assertEquals(sent[1].seq, 1)
  luaunit.assertEquals(sent[2].seq, 2)
end

function TestVeafRadioPresets:test_nothing_without_a_plan_or_without_the_bot()
  veafRadioPresets.Plan = {}
  luaunit.assertFalse(veafRadioPresets.send())
  luaunit.assertEquals(#sent, 0)

  veafRadioPresets.Plan = { MAGIC }
  dcsbot = nil
  luaunit.assertFalse(veafRadioPresets.send())
end

function TestVeafRadioPresets:test_initialize_sends_once_the_mission_runs()
  -- WHEN
  veafRadioPresets.initialize()

  -- THEN nothing at once, one list after the first delay, then no more
  luaunit.assertEquals(#sent, 0)
  dcs_mocks.runScheduled(veafRadioPresets.FIRST_SEND_SECONDS)
  luaunit.assertEquals(#sent, 1)
  dcs_mocks.runScheduled(1000)
  luaunit.assertEquals(#sent, 1)
end

function TestVeafRadioPresets:test_initialize_waits_for_the_bot_then_gives_up()
  -- GIVEN no bot at first
  local bot = dcsbot
  dcsbot = nil
  veafRadioPresets.initialize()

  -- WHEN the bot comes after two tries
  dcs_mocks.runScheduled(veafRadioPresets.FIRST_SEND_SECONDS + veafRadioPresets.RETRY_SECONDS)
  dcsbot = bot
  dcs_mocks.runScheduled(veafRadioPresets.FIRST_SEND_SECONDS + 2 * veafRadioPresets.RETRY_SECONDS)

  -- THEN the third try sends
  luaunit.assertEquals(#sent, 1)

  -- AND without a bot at all, the tries stop at MAX_TRIES
  dcs_mocks.scheduledTasks = {}
  dcsbot = nil
  veafRadioPresets.initialize()
  local calls = dcs_mocks.runScheduled(100000)
  luaunit.assertEquals(calls, veafRadioPresets.MAX_TRIES)
end

os.exit(luaunit.LuaUnit.run())
