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

os.exit(luaunit.LuaUnit.run())
