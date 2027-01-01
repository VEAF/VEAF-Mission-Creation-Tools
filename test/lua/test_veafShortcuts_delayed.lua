--- An alias command keeps its `delayed` option (FIX-DCS-CHECKS-2026-12-07 ticket 04).
---
--- `veafSpawn.executeCommand` only defers a spawn when its `allowStartDelay` argument is true. The
--- `_spawn` handler passes it; the shortcut path used to pass nil, so `-cap fox3, delayed 30` spawned
--- at once.
---
--- Run:  lua test/lua/test_veafShortcuts_delayed.lua

local _base = debug.getinfo(1, "S").source:match("^@(.+)[\\/]") or "."
luaunit = dofile(_base .. "/luaunit.lua")
dofile(_base .. "/dcs_mocks.lua")
local src = _base .. "/../../src/scripts/veaf"
dofile(src .. "/veaf.lua")
dofile(src .. "/veafScheduler.lua")
dofile(src .. "/veafMath.lua")
dofile(src .. "/veafGeo.lua")
dofile(src .. "/veafMissionDb.lua")
dofile(src .. "/veafDcsSpawner.lua")
dofile(src .. "/veafI18n.lua")
dofile(src .. "/veafSecurity.lua")
dofile(src .. "/veafSpawn.lua")
dofile(src .. "/veafCommands.lua")
dofile(src .. "/veafShortcuts.lua")

-- The rest of the alias chain, which a refused command goes through.
for _, name in ipairs({ "veafNamedPoints", "veafCasMission", "veafMove", "veafRadio", "veafGroundAI" }) do
  _G[name] = _G[name] or {}
  _G[name].executeCommand = _G[name].executeCommand or function()
    return false
  end
end

TestShortcutDelayed = {}

function TestShortcutDelayed:setUp()
  dcs_mocks.reset()
  veafShortcuts.aliases = {}
  veafShortcuts.buildDefaultList()
  self.savedSpawnExecute = veafSpawn.executeCommand
  self.savedSecurityDisabled = veaf.SecurityDisabled
  veaf.SecurityDisabled = true
  self.reached = {}
  veafSpawn.executeCommand = function(_, command, _, _, _, _, _, _, _, allowStartDelay)
    table.insert(self.reached, { command = command, allowStartDelay = allowStartDelay })
    return true
  end
end

function TestShortcutDelayed:tearDown()
  veafSpawn.executeCommand = self.savedSpawnExecute
  veaf.SecurityDisabled = self.savedSecurityDisabled
end

function TestShortcutDelayed:testAliasLetsTheSpawnModuleHonourDelayed()
  veafShortcuts.executeCommand({ x = 0, y = 0, z = 0 }, "-cap fox3, delayed 30", coalition.side.RED, nil, true)
  luaunit.assertEquals(#self.reached, 1)
  luaunit.assertTrue(self.reached[1].allowStartDelay)
end

-- -----------------------------------------------------------------------
-- The author's level outlives his marker (FIX-DELAYED-MARKER-LEVEL)
-- -----------------------------------------------------------------------

local MARK_ID = 77
local AUTHOR = "Pilot 1"

TestDelayedMarkerLevel = {}

function TestDelayedMarkerLevel:setUp()
  dcs_mocks.reset()
  self.saved = {
    getMarkPanels = world.getMarkPanels,
    veafRemote = veafRemote,
    securityDisabled = veaf.SecurityDisabled,
    spawnHandlers = veafSpawn.commandHandlers,
  }
  veaf.SecurityDisabled = nil
  veafShortcuts.aliases = {}
  veafShortcuts.buildDefaultList()
  self.ran = {}
  veafSpawn.commandHandlers = {}
  for _, key in ipairs({ "armoredPlatoon", "unit" }) do
    veafSpawn.registerCommandHandler(key, "KNOWN_PILOT", function()
      table.insert(self.ran, timer.getTime())
    end)
  end
end

function TestDelayedMarkerLevel:tearDown()
  world.getMarkPanels = self.saved.getMarkPanels
  veafRemote = self.saved.veafRemote
  veaf.SecurityDisabled = self.saved.securityDisabled
  veafSpawn.commandHandlers = self.saved.spawnHandlers
end

--- Drops a marker as a pilot of this level, removes it at once as the dispatcher does, and lets an hour pass.
--- @return table the seconds after the drop at which the command ran
function TestDelayedMarkerLevel:drop(level, text)
  world.getMarkPanels = function()
    return { { idx = MARK_ID, author = AUTHOR } }
  end
  veafRemote = {
    getRemoteUser = function(name)
      return name == AUTHOR and level and { level = level } or nil
    end,
  }
  local start = timer.getTime()
  if text:sub(1, 1) == "-" then
    veafShortcuts.executeCommand({ x = 0, y = 0, z = 0 }, text, coalition.side.RED, MARK_ID, false)
  else
    veafSpawn.executeCommand({ x = 0, y = 0, z = 0 }, text, coalition.side.RED, MARK_ID, false, nil, nil, nil, nil, true)
  end
  world.getMarkPanels = function()
    return {}
  end
  dcs_mocks.runScheduled(start + 3600)
  local after = {}
  for _, at in ipairs(self.ran) do
    table.insert(after, at - start)
  end
  return after
end

function TestDelayedMarkerLevel:test_an_alias_put_off_runs_for_its_author()
  luaunit.assertEquals(self:drop(veafSecurity.LEVEL_KNOWN_PILOT, "-armor!600"), { 600 })
end

function TestDelayedMarkerLevel:test_a_delayed_command_runs_for_its_author()
  luaunit.assertEquals(self:drop(veafSecurity.LEVEL_KNOWN_PILOT, "-armor, delayed 600"), { 600 })
end

function TestDelayedMarkerLevel:test_every_repeat_runs_for_its_author()
  luaunit.assertEquals(self:drop(veafSecurity.LEVEL_KNOWN_PILOT, "-armor, repeat 3, delay 300"), { 0, 300, 600, 900 })
end

function TestDelayedMarkerLevel:test_a_raw_command_is_delayed_then_repeated()
  local ran = self:drop(veafSecurity.LEVEL_KNOWN_PILOT, "_spawn unit, name shilka, delayed 60, repeat 1, delay 300")
  luaunit.assertEquals(ran, { 60, 360 })
end

function TestDelayedMarkerLevel:test_waiting_gives_no_level_to_an_unknown_player()
  for _, text in ipairs({ "-armor!600", "-armor, delayed 600", "-armor, repeat 3, delay 300" }) do
    luaunit.assertEquals(self:drop(nil, text), {}, text)
  end
end

function TestDelayedMarkerLevel:test_the_level_is_lent_only_while_the_command_runs()
  self:drop(veafSecurity.LEVEL_KNOWN_PILOT, "-armor, repeat 3, delay 300")
  luaunit.assertNil(veafSecurity.delegatedLevels[MARK_ID])
end

function TestDelayedMarkerLevel:test_the_level_is_given_back_when_the_command_raises()
  veafSpawn.commandHandlers = {}
  veafSpawn.registerCommandHandler("armoredPlatoon", "KNOWN_PILOT", function()
    error("boom")
  end)
  pcall(self.drop, self, veafSecurity.LEVEL_KNOWN_PILOT, "-armor!600")
  luaunit.assertNil(veafSecurity.delegatedLevels[MARK_ID])
end

os.exit(luaunit.LuaUnit.run())
