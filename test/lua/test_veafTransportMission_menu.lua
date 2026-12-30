--- #1561 — the transport menu stays, its entries stay, as the CAS mission's (test_veafCasMission_menu.lua).
---
--- Its entries were removed by English titles, so in a French mission they piled up; "Drop zone information" was removed
--- under a title no entry carried, in every language.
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
dofile(src .. "/veafSecurity.lua")
dofile(src .. "/veafRadio.lua")
dofile(src .. "/veafI18n.lua")
dofile(src .. "/dcsUnits.lua")
dofile(src .. "/veafUnits.lua")
dofile(src .. "/veafTransportMission.lua")

TestVeafTransportMissionMenu = {}

local MENU_API = {
  "addSubMenu",
  "addSubMenuForCoalition",
  "addCommand",
  "addCommandForCoalition",
  "addCommandForGroup",
  "removeItem",
  "removeItemForCoalition",
  "removeItemForGroup",
}

function TestVeafTransportMissionMenu:setUp()
  self._origMissionCommands = {}
  self.calls = {}
  local this = self
  for _, name in ipairs(MENU_API) do
    self._origMissionCommands[name] = missionCommands[name]
    missionCommands[name] = function(...)
      local args = { ... }
      table.insert(this.calls, { kind = name, args = args })
      return { kind = name, title = name:find("For") and args[2] or args[1] }
    end
  end
  self._orig = {
    language = veaf.config.language,
    outText = trigger.action.outText,
    outTextForUnit = veaf.outTextForUnit,
    spawnSmoke = veafSpawn and veafSpawn.spawnSmoke,
    spawnIlluminationFlare = veafSpawn and veafSpawn.spawnIlluminationFlare,
    getAveragePosition = veaf.getAveragePosition,
    scheduleFunction = veaf.scheduleFunction,
    skipHelpMenus = veafRadio.skipHelpMenus,
  }
  veaf.config.language = "fr"
  self.messages = {}
  trigger.action.outText = function(text)
    table.insert(this.messages, text)
  end
  veaf.outTextForUnit = function(_, text)
    table.insert(this.messages, text)
  end
  veafSpawn = veafSpawn or {}
  self.smokes, self.flares = 0, 0
  veafSpawn.spawnSmoke = function()
    this.smokes = this.smokes + 1
  end
  veafSpawn.spawnIlluminationFlare = function()
    this.flares = this.flares + 1
  end
  veaf.getAveragePosition = function()
    return { x = 0, y = 0, z = 0 }
  end
  self.scheduled = {}
  veaf.scheduleFunction = function(f)
    table.insert(this.scheduled, f)
    return #this.scheduled
  end
  veafRadio.skipHelpMenus = false
  veafRadio.humanGroups = {}
  veafRadio.humanUnits = {}
  veafRadio.radioMenu.subMenus = {}
  veafRadio.radioMenu.commands = {}
  veafRadio._builder = veafRadio.RadioMenuBuilder:new(veafRadio.radioMenu)
  veafTransportMission.friendlyGroupAliveCheckTaskID = "none"
  veafTransportMission.buildRadioMenu()
  veafRadio._builder:rebuild()
  self.calls = {}
end

function TestVeafTransportMissionMenu:tearDown()
  for name, value in pairs(self._origMissionCommands) do
    missionCommands[name] = value
  end
  veaf.config.language = self._orig.language
  trigger.action.outText = self._orig.outText
  veaf.outTextForUnit = self._orig.outTextForUnit
  veafSpawn.spawnSmoke = self._orig.spawnSmoke
  veafSpawn.spawnIlluminationFlare = self._orig.spawnIlluminationFlare
  veaf.getAveragePosition = self._orig.getAveragePosition
  veaf.scheduleFunction = self._orig.scheduleFunction
  veafRadio.skipHelpMenus = self._orig.skipHelpMenus
  veafTransportMission.friendlyGroupAliveCheckTaskID = "none"
end

--- The titles of the entries a menu node holds, commands then sub-menus, sorted.
local function titlesOf(menu)
  local titles = {}
  for _, command in ipairs(menu.commands) do
    table.insert(titles, command.title)
  end
  for _, subMenu in ipairs(menu.subMenus) do
    table.insert(titles, "[" .. subMenu.title .. "]")
  end
  table.sort(titles)
  return titles
end

--- The command under `menu` titled after the i18n key.
local function command(menu, key)
  for _, candidate in ipairs(menu.commands) do
    if candidate.title == veaf.t(key) then
      return candidate
    end
  end
  return nil
end

--- What a mission start leaves running, without spawning one: the watchdog is the mission's mark.
local function startMission()
  veafTransportMission.friendlyGroupAliveCheckTaskID = 42
end

function TestVeafTransportMissionMenu:_assertNoMenuChange()
  self.calls = {}
  veafRadio._builder:rebuild()
  luaunit.assertEquals(self.calls, {})
end

function TestVeafTransportMissionMenu:test_the_menu_is_whole_from_the_start_with_no_mission()
  local root = veafTransportMission.rootPath
  luaunit.assertEquals(root.title, "MISSION DE TRANSPORT")
  luaunit.assertEquals(root.rootRank, veafRadio.rootRank("menu.transportmission.root"))
  luaunit.assertEquals(
    titlesOf(root),
    titlesOf({
      commands = {
        { title = veaf.t("menu.common.help") },
        { title = veaf.t("menu.transportmission.info") },
        { title = veaf.t("menu.transportmission.skip") },
      },
      subMenus = { { title = veaf.t("menu.transportmission.markers") } },
    })
  )
  luaunit.assertEquals(
    titlesOf(veafTransportMission.targetMarkersPath),
    titlesOf({
      commands = {
        { title = veaf.t("menu.transportmission.request_smoke") },
        { title = veaf.t("menu.transportmission.request_flare") },
      },
      subMenus = {},
    })
  )
end

function TestVeafTransportMissionMenu:test_with_no_mission_every_entry_says_how_to_start_one()
  local root = veafTransportMission.rootPath
  local markers = veafTransportMission.targetMarkersPath
  command(root, "menu.transportmission.info").method("pilot")
  command(root, "menu.transportmission.skip").method()
  command(markers, "menu.transportmission.request_smoke").method()
  command(markers, "menu.transportmission.request_flare").method()
  luaunit.assertEquals(self.messages, {
    veaf.t("transport.no_mission"),
    veaf.t("transport.no_mission"),
    veaf.t("transport.no_mission"),
    veaf.t("transport.no_mission"),
  })
  luaunit.assertEquals(self.smokes + self.flares, 0)
  luaunit.assertStrContains(veaf.t("transport.no_mission"), "_transport")
end

function TestVeafTransportMissionMenu:test_a_second_smoke_request_answers_instead_of_smoking()
  startMission()
  local smoke = command(veafTransportMission.targetMarkersPath, "menu.transportmission.request_smoke")
  smoke.method()
  smoke.method()
  luaunit.assertEquals(self.smokes, 1)
  luaunit.assertEquals(self.messages, { veaf.t("transport.smoke_requested"), veaf.t("transport.smoke_already_requested") })
  -- the reset makes it available again
  veafTransportMission.smokeReset()
  smoke.method()
  luaunit.assertEquals(self.smokes, 2)
end

function TestVeafTransportMissionMenu:test_a_second_flare_request_answers_instead_of_firing()
  startMission()
  local flare = command(veafTransportMission.targetMarkersPath, "menu.transportmission.request_flare")
  flare.method()
  flare.method()
  luaunit.assertEquals(self.flares, 1)
  luaunit.assertEquals(self.messages, { veaf.t("transport.illum_requested"), veaf.t("transport.illum_already_requested") })
  veafTransportMission.flareReset()
  flare.method()
  luaunit.assertEquals(self.flares, 2)
end

function TestVeafTransportMissionMenu:test_a_whole_mission_adds_and_removes_no_menu_entry()
  startMission()
  self:_assertNoMenuChange()
  local markers = veafTransportMission.targetMarkersPath
  command(markers, "menu.transportmission.request_smoke").method()
  self:_assertNoMenuChange()
  command(markers, "menu.transportmission.request_flare").method()
  self:_assertNoMenuChange()
  veafTransportMission.smokeReset()
  veafTransportMission.flareReset()
  self:_assertNoMenuChange()
  veafTransportMission.cleanupAfterMission()
  self:_assertNoMenuChange()
  luaunit.assertEquals(veafTransportMission.friendlyGroupAliveCheckTaskID, "none")
end

function TestVeafTransportMissionMenu:test_the_end_of_a_mission_makes_the_markers_available_again()
  startMission()
  command(veafTransportMission.targetMarkersPath, "menu.transportmission.request_smoke").method()
  veafTransportMission.cleanupAfterMission()
  startMission()
  self.messages = {}
  command(veafTransportMission.targetMarkersPath, "menu.transportmission.request_smoke").method()
  luaunit.assertEquals(self.messages, { veaf.t("transport.smoke_requested") })
end

function TestVeafTransportMissionMenu:test_the_menu_is_the_same_in_english()
  veaf.config.language = "en"
  veafRadio.radioMenu.subMenus = {}
  veafRadio.radioMenu.commands = {}
  veafTransportMission.buildRadioMenu()
  luaunit.assertEquals(veafTransportMission.rootPath.title, "TRANSPORT MISSION")
  startMission()
  command(veafTransportMission.targetMarkersPath, "menu.transportmission.request_smoke").method()
  veafTransportMission.cleanupAfterMission()
  luaunit.assertEquals(#veafTransportMission.rootPath.commands, 3)
  luaunit.assertEquals(#veafTransportMission.targetMarkersPath.commands, 2)
end

os.exit(luaunit.LuaUnit.run())
