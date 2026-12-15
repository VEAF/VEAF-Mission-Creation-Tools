--- A website command in a mission with no campaign, run by the real interpreter (FEAT-SITAC-LIVE-FEEDBACK): every
--- request is answered, what runs is said done, and a parameter the interpreter cannot use is refused with its name
--- rather than said done with nothing on the map (David on the Open Training Syria, 2026-12-15).
local _base = debug.getinfo(1, "S").source:match("^@(.+)[\\/]") or "."
luaunit = dofile(_base .. "/luaunit.lua")
dofile(_base .. "/dcs_mocks.lua")
local src = _base .. "/../../src/scripts/veaf"
for _, module in ipairs({
  "veaf",
  "veafScheduler",
  "veafMath",
  "veafGeo",
  "veafMissionDb",
  "veafDcsSpawner",
  "veafI18n",
  "dcsUnits",
  "veafSecurity",
  "veafEventHandler",
  "veafMarkers",
  "veafCommands",
  "veafSpawn",
  "veafRadio",
  "veafMove",
  "veafShortcuts",
  "veafLive",
  "veafGroundAI",
}) do
  dofile(src .. "/" .. module .. ".lua")
end

local AT = { x = 1000, z = 2000 }

TestWebsiteCommands = {}

function TestWebsiteCommands:setUp()
  dcs_mocks.reset()
  self.saved = {
    LLtoLO = coord.LLtoLO,
    schedule = veaf.scheduleFunction,
    send = veafLive.sendToBot,
    named = veafNamedPoints,
    cas = veafCasMission,
    ground = veafGroundAI,
    handlers = veafCommands.commandHandlers,
    radio = { veafRadio.buildRadioMenu, veafRadio.refreshRadioMenu },
  }
  coord.LLtoLO = function()
    return { x = AT.x, y = 0, z = AT.z }
  end
  -- the modules an alias asks in turn, which this suite does not load
  for _, name in ipairs({ "veafNamedPoints", "veafCasMission", "veafGroundAI" }) do
    _G[name] = setmetatable({
      executeCommand = function()
        return false
      end,
      getPoint = function()
        return nil
      end,
    }, { __index = _G[name] })
  end
  veafRadio.buildRadioMenu = function() end
  veafRadio.refreshRadioMenu = function() end
  veafCommands.commandHandlers = {}
  veafShortcuts.buildDefaultList()
  for _, module in ipairs({ veafSpawn, veafShortcuts }) do
    pcall(module.initialize)
  end
  self.sent, self.explosions = {}, {}
  local sent, explosions = self.sent, self.explosions
  veafLive.sendToBot = function(message)
    table.insert(sent, message)
    return true
  end
  local schedule = veaf.scheduleFunction
  veaf.scheduleFunction = function(fn, args, when)
    if fn == trigger.action.explosion then
      table.insert(explosions, math.sqrt((args[1].x - AT.x) ^ 2 + (args[1].z - AT.z) ^ 2))
      return 1
    end
    return schedule(fn, args, when)
  end
end

function TestWebsiteCommands:tearDown()
  coord.LLtoLO, veaf.scheduleFunction, veafLive.sendToBot = self.saved.LLtoLO, self.saved.schedule, self.saved.send
  veafNamedPoints, veafCasMission, veafGroundAI = self.saved.named, self.saved.cas, self.saved.ground
  veafCommands.commandHandlers = self.saved.handlers
  veafRadio.buildRadioMenu, veafRadio.refreshRadioMenu = self.saved.radio[1], self.saved.radio[2]
end

--- The mission's one answer to a command of the website's game master.
function TestWebsiteCommands:ask(text)
  local before = #self.sent
  veafLive.websiteAction({ id = "a1", user = "Zip", role = "game_master", level = 90, kind = "marker", lat = 35, lon = 36, text = text })
  luaunit.assertEquals(#self.sent, before + 1, text)
  local answer = self.sent[#self.sent]
  luaunit.assertEquals({ answer.command, answer.id }, { "campaignActionResult", "a1" })
  return answer
end

function TestWebsiteCommands:test_the_shelling_david_asked_for_runs_and_is_answered()
  local answer = self:ask("-shell, multiplier 500, radius 1000")
  luaunit.assertEquals({ answer.ok, answer.reason }, { true, nil })
  luaunit.assertTrue(#self.explosions >= 500, tostring(#self.explosions))
end

function TestWebsiteCommands:test_an_unknown_option_is_refused_with_its_name()
  local answer = self:ask("-shell, multiplicateur 500")
  luaunit.assertEquals({ answer.ok, answer.reason }, { false, "refused" })
  luaunit.assertStrContains(answer.message, "multiplicateur")
  luaunit.assertEquals(#self.explosions, 0)
end

function TestWebsiteCommands:test_an_unreadable_value_is_refused_with_its_name()
  for _, parameter in ipairs({ "radius abc", "side bleu", "laser 9999", "alarm 7", "delayed soon" }) do
    local answer = self:ask("-shell, " .. parameter)
    luaunit.assertEquals({ answer.ok, answer.reason }, { false, "refused" }, parameter)
    luaunit.assertStrContains(answer.message, parameter)
  end
  luaunit.assertEquals(#self.explosions, 0)
end

function TestWebsiteCommands:test_an_order_to_the_artillery_with_an_unreadable_value_is_refused()
  for _, order in ipairs({ "fire nowhere", "aim nowhere", "fire, target nowhere", "correct 12", "fire, shells many", "fire, radius wide" }) do
    veaf.commandJournal = { text = "_gc arty-1, " .. order, told = {} }
    local options = veafGroundAI.markTextAnalysis(nil, nil, veaf.commandJournal.text)
    local refused = veaf.commandJournal.refused
    veaf.commandJournal = nil
    luaunit.assertNil(options, order)
    luaunit.assertStrContains(refused, veaf.trim(order:match("[^,]+$")))
    -- on the F10 map, the order is read as it always was
    luaunit.assertNotNil(veafGroundAI.markTextAnalysis(nil, nil, "_gc arty-1, " .. order), order)
  end
end

function TestWebsiteCommands:test_a_smoke_of_no_known_colour_is_refused()
  luaunit.assertStrContains(self:ask("_spawn smoke, color mauve").message, "color mauve")
  luaunit.assertTrue(self:ask("_spawn smoke, color green").ok)
end

function TestWebsiteCommands:test_an_option_with_no_value_keeps_its_default()
  local answer = self:ask("-shell, radius")
  luaunit.assertEquals({ answer.ok, answer.reason }, { true, nil })
  luaunit.assertTrue(#self.explosions > 0)
end

function TestWebsiteCommands:test_a_command_nobody_knows_is_refused()
  local answer = self:ask("-nimportequoi")
  luaunit.assertFalse(answer.ok)
  luaunit.assertNotNil(answer.message)
  luaunit.assertFalse(self:ask("bonjour").ok)
end

function TestWebsiteCommands:test_a_mark_on_the_f10_map_keeps_the_default_of_an_unreadable_value()
  luaunit.assertNil(veaf.commandJournal)
  local options = veafSpawn.markTextAnalysis("_spawn bomb, radius abc")
  luaunit.assertNotNil(options)
  luaunit.assertNil(veaf.commandJournal)
end

function TestWebsiteCommands:test_what_the_command_says_in_game_reaches_the_website()
  veafCommands.commandHandlers = {}
  veafCommands.registerCommandHandler(function(_, event)
    if event.text ~= "_probe" then
      return false
    end
    veaf.reportToPilot("no group of that name", 10, nil)
    return false
  end, 1, "OPEN")
  local done, why, told = veafCommands.executeAs({ x = 0, y = 0, z = 0 }, "_probe", coalition.side.BLUE, 90, "Zip")
  luaunit.assertEquals({ done, why, told }, { false, "not_run", "no group of that name" })
  luaunit.assertNil(veaf.commandJournal)
end

os.exit(luaunit.LuaUnit.run())
