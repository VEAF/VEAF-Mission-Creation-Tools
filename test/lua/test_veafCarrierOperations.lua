--- Tests for veafCarrierOperations.lua — AllCarriers data and constants.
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
dofile(src .. "/veafCarrierOperations.lua")

-- The assertions below pin the English wording; messages are now localized
-- (FR is the default language) so force English for these tests.
veaf.config.language = "en"

-- ---------------------------------------------------------------------------
-- Mocks required by veafCarrierOperations (not in dcs_mocks.lua)
-- ---------------------------------------------------------------------------

veaf.getHeading = function(unit, degrees)
  return 0
end
veaf.getAvgPos = function(units)
  return { x = 0, y = 0, z = 0 }
end

veafWeatherUnitSystem = {
  Systems = { FaaNavy = "FaaNavy", MetricEastern = "MetricEastern" },
}
veafWeatherData = {
  getWeatherString = function(...)
    return "WEATHER: test"
  end,
}
veafRadio = {
  addRootMenu = function(key, side)
    return veafRadio.addSubMenu(veaf.t(key), nil, side)
  end,
  addSubMenu = function(...)
    return {}
  end,
  addCommandToSubmenu = function(...) end,
  addSecuredCommandToSubmenu = function(...) end,
  delSubmenu = function(...) end,
  refreshRadioMenu = function(...) end,
  skipHelpMenus = true,
  USAGE_ForGroup = 0,
}

local CARRIER_NAME = "MockCarrierGroup"
local CARRIER_UNIT_NAME = "MockCarrierUnit"

local function setupMockCarrier()
  dcs_mocks.reset()
  veafCarrierOperations.carriers = {}

  dcs_mocks.addUnit(CARRIER_UNIT_NAME, {
    getPosition = function(self)
      return { p = { x = 0, y = 0, z = 0 } }
    end,
    getVelocity = function(self)
      return { x = 0, y = 0, z = 0 }
    end,
    getDesc = function(self)
      return { typeName = "NotACarrierType" }
    end,
    getTypeName = function(self)
      return "NotACarrierType"
    end,
    getID = function(self)
      return 1
    end,
  })

  dcs_mocks.addGroup(CARRIER_NAME, {
    getUnits = function(self)
      return {}
    end,
    getSize = function(self)
      return 0
    end,
    isExist = function(self)
      return true
    end,
    getCoalition = function(self)
      return coalition.side.BLUE
    end,
    getID = function(self)
      return 99
    end,
    getController = function(self)
      return { setTask = function() end }
    end,
  })

  veafCarrierOperations.carriers[CARRIER_NAME] = {
    carrierUnitName = CARRIER_UNIT_NAME,
    pedroUnitName = CARRIER_UNIT_NAME .. " Pedro",
    tankerUnitName = CARRIER_UNIT_NAME .. " S3B-Tanker",
    conductingAirOperations = false,
    stoppedAirOperations = false,
    side = coalition.side.BLUE,
    ATC = {},
    heading = 0,
    speed = 0,
    runwayAngleWithBRC = 9.05,
    desiredWindSpeedOnDeck = 25,
    initialPosition = { x = 0, y = 0, z = 0 },
    tankerData = nil,
    missionRoute = nil,
    tankerRouteSet = 0,
    airOperationsEndAt = 0,
    airOperationsStartedAt = 0,
  }
end

-- ---------------------------------------------------------------------------
-- TestVeafCarrierConstants
-- ---------------------------------------------------------------------------
TestVeafCarrierConstants = {}

function TestVeafCarrierConstants:test_alt_for_measuring_wind()
  luaunit.assertEquals(veafCarrierOperations.ALT_FOR_MEASURING_WIND, 30)
end

function TestVeafCarrierConstants:test_max_operations_duration()
  luaunit.assertEquals(veafCarrierOperations.MAX_OPERATIONS_DURATION, 45)
end

-- ---------------------------------------------------------------------------
-- TestVeafAllCarriers
-- ---------------------------------------------------------------------------
TestVeafAllCarriers = {}

function TestVeafAllCarriers:test_all_carriers_is_table()
  luaunit.assertIsTable(veafCarrierOperations.AllCarriers)
end

function TestVeafAllCarriers:test_all_carriers_has_nine_entries()
  local count = 0
  for _ in pairs(veafCarrierOperations.AllCarriers) do
    count = count + 1
  end
  luaunit.assertEquals(count, 9)
end

function TestVeafAllCarriers:test_stennis_entry_exists()
  luaunit.assertNotNil(veafCarrierOperations.AllCarriers["Stennis"])
end

function TestVeafAllCarriers:test_stennis_runway_angle()
  local s = veafCarrierOperations.AllCarriers["Stennis"]
  luaunit.assertEquals(s.runwayAngleWithBRC, 9.05)
end

function TestVeafAllCarriers:test_stennis_wind_speed()
  local s = veafCarrierOperations.AllCarriers["Stennis"]
  luaunit.assertEquals(s.desiredWindSpeedOnDeck, 25)
end

function TestVeafAllCarriers:test_lha_tarawa_exists()
  luaunit.assertNotNil(veafCarrierOperations.AllCarriers["LHA_Tarawa"])
end

function TestVeafAllCarriers:test_lha_tarawa_runway_angle()
  -- LHA Tarawa has no angled deck
  local t = veafCarrierOperations.AllCarriers["LHA_Tarawa"]
  luaunit.assertEquals(t.runwayAngleWithBRC, -1)
end

function TestVeafAllCarriers:test_lha_tarawa_wind_speed()
  local t = veafCarrierOperations.AllCarriers["LHA_Tarawa"]
  luaunit.assertEquals(t.desiredWindSpeedOnDeck, 20)
end

function TestVeafAllCarriers:test_forrestal_exists()
  luaunit.assertNotNil(veafCarrierOperations.AllCarriers["Forrestal"])
end

function TestVeafAllCarriers:test_kuznecow_exists()
  luaunit.assertNotNil(veafCarrierOperations.AllCarriers["KUZNECOW"])
end

function TestVeafAllCarriers:test_cvn_72_exists()
  luaunit.assertNotNil(veafCarrierOperations.AllCarriers["CVN_72"])
end

-- ---------------------------------------------------------------------------
-- TestVeafCarrierDebugMarkers
-- ---------------------------------------------------------------------------
TestVeafCarrierDebugMarkers = {}

function TestVeafCarrierDebugMarkers:test_getDebugMarkersErasedAtEachStep_no_name_returns_nil()
  -- Called without a name returns nil (by design)
  local v = veafCarrierOperations.getDebugMarkersErasedAtEachStep()
  luaunit.assertNil(v)
end

function TestVeafCarrierDebugMarkers:test_getDebugMarkersErasedAtEachStep_with_name_returns_table()
  local v = veafCarrierOperations.getDebugMarkersErasedAtEachStep("Stennis")
  luaunit.assertIsTable(v)
end

-- ---------------------------------------------------------------------------
-- TestVeafCarrierHelpers
-- ---------------------------------------------------------------------------
TestVeafCarrierHelpers = {}

function TestVeafCarrierHelpers:test_help_no_unit()
  -- outTextForGroup(nil, ...) falls back to outText → no crash
  veafCarrierOperations.help(nil)
end

function TestVeafCarrierHelpers:test_listAvailableCarriers_no_group()
  veafCarrierOperations.carriers = {}
  veafCarrierOperations.listAvailableCarriers(nil)
end

function TestVeafCarrierHelpers:test_listAvailableCarriers_with_group_id()
  veafCarrierOperations.carriers = {}
  veafCarrierOperations.listAvailableCarriers(99)
end

-- ---------------------------------------------------------------------------
-- TestVeafCarrierSimpleFunctions
-- ---------------------------------------------------------------------------
TestVeafCarrierSimpleFunctions = {}

function TestVeafCarrierSimpleFunctions:test_buildRadioMenu_empty_carriers()
  veafCarrierOperations.carriers = {}
  -- empty carriers → early return, no radio menu created
  veafCarrierOperations.buildRadioMenu()
end

function TestVeafCarrierSimpleFunctions:test_doOperations_empty_carriers()
  veafCarrierOperations.carriers = {}
  veafCarrierOperations.doOperations()
end

function TestVeafCarrierSimpleFunctions:test_operationsScheduler_empty_carriers()
  -- calls doOperations() then reschedules; veaf.scheduleFunction is a no-op mock
  veafCarrierOperations.carriers = {}
  veafCarrierOperations.operationsScheduler()
end

function TestVeafCarrierSimpleFunctions:test_rebuildRadioMenu_empty_carriers()
  veafCarrierOperations.carriers = {}
  veafCarrierOperations.rebuildRadioMenu()
end

-- ---------------------------------------------------------------------------
-- TestVeafCarrierEarlyReturns
-- ---------------------------------------------------------------------------
TestVeafCarrierEarlyReturns = {}

function TestVeafCarrierEarlyReturns:test_startCarrierOperations_unknown_group()
  veafCarrierOperations.carriers = {}
  -- carrierInfo = {"NoSuchGroup", 45}; carriers table is empty → early return
  veafCarrierOperations.startCarrierOperations({ { "NoSuchGroup", 45 } })
end

function TestVeafCarrierEarlyReturns:test_continueCarrierOperations_unknown_group()
  veafCarrierOperations.carriers = {}
  veafCarrierOperations.continueCarrierOperations("NoSuchGroup")
end

function TestVeafCarrierEarlyReturns:test_stopCarrierOperations_unknown_group()
  veafCarrierOperations.carriers = {}
  veafCarrierOperations.stopCarrierOperations("NoSuchGroup")
end

-- ---------------------------------------------------------------------------
-- TestVeafCarrierRemoteInterface
-- ---------------------------------------------------------------------------
TestVeafCarrierRemoteInterface = {}

function TestVeafCarrierRemoteInterface:test_executeCommandFromRemote_nil_pilot_returns_false()
  local result = veafCarrierOperations.executeCommandFromRemote({ nil, nil, nil, nil })
  luaunit.assertFalse(result)
end

function TestVeafCarrierRemoteInterface:test_executeCommandFromRemote_list_returns_true()
  veafCarrierOperations.carriers = {}
  local result = veafCarrierOperations.executeCommandFromRemote({ { name = "pilot" }, "pilot", nil, "list" })
  luaunit.assertTrue(result)
end

function TestVeafCarrierRemoteInterface:test_executeCommandFromRemote_unknown_command_returns_false()
  local result = veafCarrierOperations.executeCommandFromRemote({ { name = "pilot" }, "pilot", nil, "unknownCommand" })
  luaunit.assertFalse(result)
end

-- ---------------------------------------------------------------------------
-- TestVeafCarrierWithMockCarrier
-- ---------------------------------------------------------------------------
TestVeafCarrierWithMockCarrier = {}

function TestVeafCarrierWithMockCarrier:setUp()
  setupMockCarrier()
  -- restore default zero wind
  atmosphere.getWind = function(point)
    return { x = 0, y = 0, z = 0 }
  end
end

function TestVeafCarrierWithMockCarrier:test_continueCarrierOperations_zero_wind()
  veafCarrierOperations.continueCarrierOperations(CARRIER_NAME)
  -- carrier heading updated (may stay 0 with zero wind)
  luaunit.assertIsNumber(veafCarrierOperations.carriers[CARRIER_NAME].heading)
end

--- #1564: the message was given the number of obstructions as well, so every value sat one place too far.
function TestVeafCarrierWithMockCarrier:test_an_obstruction_message_names_heading_group_and_new_heading()
  local pointInPolygon, outText = veaf.pointInPolygon, veaf.outTextForGroup
  local group, said = Group.getByName, nil
  Group.getByName = function(name)
    local escort = {
      getTypeName = function()
        return "PERRY"
      end,
      getName = function()
        return "Escort"
      end,
      getID = function()
        return -1
      end,
      getPosition = function()
        return { p = { x = 0, y = 0, z = 0 } }
      end,
    }
    local found = group(name)
    return setmetatable({
      getUnits = function()
        return { escort }
      end,
    }, { __index = found })
  end
  veaf.pointInPolygon = function()
    return true
  end
  veaf.outTextForGroup = function(_, text)
    said = said or text
  end
  local ok, err = pcall(veafCarrierOperations.continueCarrierOperations, CARRIER_NAME)
  Group.getByName, veaf.pointInPolygon, veaf.outTextForGroup = group, pointInPolygon, outText
  luaunit.assertTrue(ok, tostring(err))
  luaunit.assertEquals(said, "Obstruction found at heading 0, derouting " .. CARRIER_NAME .. " to heading 90")
end

function TestVeafCarrierWithMockCarrier:test_continueCarrierOperations_with_wind()
  atmosphere.getWind = function(point)
    return { x = 3, y = 0, z = 3 }
  end
  veafCarrierOperations.continueCarrierOperations(CARRIER_NAME)
  -- wind path was taken: heading should differ from 0 (wind from NE pushes to SW heading)
  luaunit.assertIsNumber(veafCarrierOperations.carriers[CARRIER_NAME].heading)
end

function TestVeafCarrierWithMockCarrier:test_getAtcForCarrierOperations_not_conducting()
  local result = veafCarrierOperations.getAtcForCarrierOperations(CARRIER_NAME, false)
  luaunit.assertIsString(result)
  luaunit.assertStrContains(result, "not conducting")
end

function TestVeafCarrierWithMockCarrier:test_getAtcForCarrierOperations_conducting()
  veafCarrierOperations.carriers[CARRIER_NAME].conductingAirOperations = true
  veafCarrierOperations.carriers[CARRIER_NAME].airOperationsEndAt = 9999
  local result = veafCarrierOperations.getAtcForCarrierOperations(CARRIER_NAME, false)
  luaunit.assertIsString(result)
  luaunit.assertStrContains(result, "conducting air operations")
end

function TestVeafCarrierWithMockCarrier:test_getAtcForCarrierOperations_skip_nav_data()
  local result = veafCarrierOperations.getAtcForCarrierOperations(CARRIER_NAME, true)
  luaunit.assertIsString(result)
  -- navigation data block skipped
  luaunit.assertNotStrContains(result, "Current navigation")
end

function TestVeafCarrierWithMockCarrier:test_stopCarrierOperations_basic()
  veafCarrierOperations.carriers[CARRIER_NAME].conductingAirOperations = true
  veafCarrierOperations.stopCarrierOperations(CARRIER_NAME)
  luaunit.assertFalse(veafCarrierOperations.carriers[CARRIER_NAME].conductingAirOperations)
end

function TestVeafCarrierWithMockCarrier:test_stopCarrierOperations_with_pedro_spawned()
  veafCarrierOperations.carriers[CARRIER_NAME].pedroIsSpawned = true
  veafCarrierOperations.stopCarrierOperations(CARRIER_NAME)
  luaunit.assertFalse(veafCarrierOperations.carriers[CARRIER_NAME].pedroIsSpawned)
end

function TestVeafCarrierWithMockCarrier:test_rebuildRadioMenu_not_conducting()
  veafCarrierOperations.carriers[CARRIER_NAME].conductingAirOperations = false
  veafCarrierOperations.rebuildRadioMenu()
  -- should complete without error
end

function TestVeafCarrierWithMockCarrier:test_rebuildRadioMenu_conducting()
  veafCarrierOperations.carriers[CARRIER_NAME].conductingAirOperations = true
  veafCarrierOperations.rebuildRadioMenu()
  -- should complete without error
end

function TestVeafCarrierWithMockCarrier:test_buildRadioMenu_with_carrier()
  -- with one carrier registered, radio menu is built
  veafCarrierOperations.buildRadioMenu()
end

function TestVeafCarrierWithMockCarrier:test_doOperations_stopped_carrier()
  veafCarrierOperations.carriers[CARRIER_NAME].stoppedAirOperations = true
  veafCarrierOperations.doOperations()
  -- stoppedAirOperations branch: should reset the flag
  luaunit.assertFalse(veafCarrierOperations.carriers[CARRIER_NAME].stoppedAirOperations)
end

function TestVeafCarrierWithMockCarrier:test_doOperations_expired_timer_calls_stop()
  veafCarrierOperations.carriers[CARRIER_NAME].conductingAirOperations = true
  veafCarrierOperations.carriers[CARRIER_NAME].airOperationsEndAt = -10 -- definitely in the past
  veafCarrierOperations.doOperations()
  -- stopCarrierOperations was called, so conductingAirOperations should now be false
  luaunit.assertFalse(veafCarrierOperations.carriers[CARRIER_NAME].conductingAirOperations)
end

function TestVeafCarrierWithMockCarrier:test_doOperations_active_not_expired()
  veafCarrierOperations.carriers[CARRIER_NAME].conductingAirOperations = true
  veafCarrierOperations.carriers[CARRIER_NAME].airOperationsEndAt = 9999 -- far future
  veafCarrierOperations.doOperations()
  -- should still be conducting (calls continueCarrierOperations)
  luaunit.assertTrue(veafCarrierOperations.carriers[CARRIER_NAME].conductingAirOperations)
end

function TestVeafCarrierWithMockCarrier:test_executeCommandFromRemote_atc_with_carrier()
  local result = veafCarrierOperations.executeCommandFromRemote({
    { name = "pilot" },
    "pilot",
    nil,
    "atc " .. CARRIER_NAME,
  })
  luaunit.assertTrue(result)
end

--- FIX-DOC-REVIEW-CODE-DEFECTS ticket 09: the headings the report calls « (true) » were grid headings.
function TestVeafCarrierWithMockCarrier:test_getAtc_gives_its_headings_against_true_north()
  local savedCorrection, savedHeading = veaf.getNorthCorrection, veaf.getHeading
  veaf.getNorthCorrection = function()
    return math.rad(5)
  end
  veaf.getHeading = function(_, raw)
    luaunit.assertTrue(raw)
    return math.rad(357)
  end
  local carrier = veafCarrierOperations.carriers[CARRIER_NAME]
  carrier.conductingAirOperations, carrier.airOperationsEndAt, carrier.heading, carrier.speed = true, 600, 90, 20
  local text = veafCarrierOperations.getAtcForCarrierOperations(CARRIER_NAME)
  veaf.getNorthCorrection, veaf.getHeading = savedCorrection, savedHeading
  luaunit.assertStrContains(text, "BRC : 95 ")
  luaunit.assertStrMatches(text, ".*%(%a+%) 2\n.*")
end

-- SECREV-007: getAtcForCarrierOperations must nil-check the carrier before
-- dereferencing it, returning nil for an unknown group instead of crashing.
function TestVeafCarrierWithMockCarrier:test_getAtc_unknown_group_returns_nil()
  luaunit.assertNil(veafCarrierOperations.getAtcForCarrierOperations("no-such-carrier"))
end

-------------------------------------------------------------------------------------------------
-- SECREV-2 / VMR-086 — the remote `start` command ignored the duration it was given
--
-- `_parameters` comes out of `_command:match(RemoteCommandParser)`, so it is always a string or
-- nil. The guard read `type(_parameters) == "number"`, which is therefore never true, and the
-- duration silently stayed at the 45-minute default. Had the branch ever run it would have read
-- a global `parameters` that does not exist — two defects covering for each other.
-------------------------------------------------------------------------------------------------

TestSecrev2CarrierRemoteDuration = {}

function TestSecrev2CarrierRemoteDuration:setUp()
  self._savedStart = veafCarrierOperations.startCarrierOperations
  self._savedCarriers = veafCarrierOperations.carriers
  self.started = {}
  -- unpacked exactly as the real function does (`{ {groupName, duration}, userUnitName }`): a stub reading
  -- `parameters[2]` hid that the remote command passed `{ carrier, duration }`, and the duration arrived as
  -- `userUnitName` (FIX-DOC-REVIEW-6-44-LUA ticket 04)
  veafCarrierOperations.startCarrierOperations = function(parameters)
    local carrierInfo = veaf.safeUnpack(parameters)
    local groupName, duration = veaf.safeUnpack(carrierInfo)
    table.insert(self.started, { carrier = groupName, duration = duration })
  end
  veafCarrierOperations.carriers = { ["Stennis"] = {} }
end

function TestSecrev2CarrierRemoteDuration:tearDown()
  veafCarrierOperations.startCarrierOperations = self._savedStart
  veafCarrierOperations.carriers = self._savedCarriers
end

--- Duration the remote command actually asked for.
function TestSecrev2CarrierRemoteDuration:_durationFor(command)
  self.started = {}
  local pilot = { name = "Zip", level = 9 }
  veafCarrierOperations.executeCommandFromRemote({ pilot, "Zip", nil, command })
  luaunit.assertEquals(#self.started, 1, "the command did not reach startCarrierOperations")
  return self.started[1].duration
end

function TestSecrev2CarrierRemoteDuration:test_a_duration_is_honoured()
  luaunit.assertEquals(self:_durationFor("start Stennis 90"), 90)
end

function TestSecrev2CarrierRemoteDuration:test_no_duration_keeps_the_default()
  luaunit.assertEquals(self:_durationFor("start Stennis"), 45)
end

function TestSecrev2CarrierRemoteDuration:test_an_unusable_duration_keeps_the_default()
  luaunit.assertEquals(self:_durationFor("start Stennis banana"), 45)
end

function TestSecrev2CarrierRemoteDuration:test_the_carrier_is_still_resolved()
  -- The control: a test that only watched the duration would pass on a handler that
  -- never found the carrier at all.
  self:_durationFor("start Stennis 90")
  luaunit.assertEquals(self.started[1].carrier, "Stennis")
end

--- FIX-DOC-REVIEW-CODE-DEFECTS ticket 13: « - » was read as a Lua pattern, and an unknown name raised.
TestVeafCarrierRemoteName = {}

function TestVeafCarrierRemoteName:setUp()
  self.savedRemote = veafRemote
  veafRemote = {}
  self.saved = {
    carriers = veafCarrierOperations.carriers,
    start = veafCarrierOperations.startCarrierOperations,
    stop = veafCarrierOperations.stopCarrierOperations,
  }
  veafCarrierOperations.carriers = { ["CVN-71 Roosevelt"] = {} }
  self.started, self.answers = {}, {}
  veafCarrierOperations.startCarrierOperations = function(parameters)
    table.insert(self.started, parameters[1][1])
  end
  veafCarrierOperations.stopCarrierOperations = function()
    error("nothing to stop")
  end
  veafRemote.answerPilot = function(unitName, message)
    table.insert(self.answers, { unitName, message })
  end
end

function TestVeafCarrierRemoteName:tearDown()
  veafCarrierOperations.carriers = self.saved.carriers
  veafCarrierOperations.startCarrierOperations = self.saved.start
  veafCarrierOperations.stopCarrierOperations = self.saved.stop
  veafRemote = self.savedRemote
end

function TestVeafCarrierRemoteName:_run(command)
  return veafCarrierOperations.executeCommandFromRemote({ { name = "Zip", level = 9 }, "Zip", "Unit1", command })
end

function TestVeafCarrierRemoteName:test_a_name_typed_with_its_hyphen_is_found()
  luaunit.assertTrue(self:_run("start CVN-71"))
  luaunit.assertEquals(self.started, { "CVN-71 Roosevelt" })
  luaunit.assertEquals(self.answers, {})
end

function TestVeafCarrierRemoteName:test_a_name_that_matches_nothing_answers_the_pilot()
  for _, command in ipairs({ "start nimitz", "stop nimitz", "atc nimitz" }) do
    self.answers = {}
    luaunit.assertFalse(self:_run(command))
    luaunit.assertEquals(self.answers, { { "Unit1", veaf.t("carrier.remote_not_found", "nimitz") } })
  end
  luaunit.assertEquals(self.started, {})
end

function TestVeafCarrierRemoteName:test_no_name_takes_the_only_carrier()
  luaunit.assertTrue(self:_run("start"))
  luaunit.assertEquals(self.started, { "CVN-71 Roosevelt" })
end

function TestVeafCarrierRemoteName:test_no_name_among_several_carriers_answers_the_pilot()
  veafCarrierOperations.carriers["CVN-74 Stennis"] = {}
  for _, command in ipairs({ "start", "stop", "atc" }) do
    self.answers = {}
    luaunit.assertFalse(self:_run(command))
    luaunit.assertEquals(#self.answers, 1)
  end
end

-- ---------------------------------------------------------------------------
-- FIX-CARRIER-MENU-COALITION — #87
--
-- The per-side carrier menus existed (`rootPathBlue` / `rootPathRed`), but were created without their
-- coalition, so the renderer had nothing to filter on: a red pilot at Palmyra opened "Carrier
-- operations" and drove the blue carrier (measured in DCS on 2026-08-18).
--
-- Asserting the argument rather than the rendering: the rendering itself is covered by
-- TestVeafRadioCoalitionMenus in test_veafRadio.lua, including that a scoped menu scopes every
-- generation below it — which is what puts each carrier's own submenu on the right side.
-- ---------------------------------------------------------------------------
TestVeafCarrierMenuCoalition = {}

function TestVeafCarrierMenuCoalition:setUp()
  self._veafRadio = veafRadio
  self.subMenus = {}
  local this = self
  veafRadio = {
    skipHelpMenus = true,
    USAGE_ForGroup = "ForGroup",
    addRootMenu = function(key, side)
      return veafRadio.addSubMenu(veaf.t(key), nil, side)
    end,
    addSubMenu = function(title, parent, coalitionSide)
      local node = { title = title, parent = parent, coalitionSide = coalitionSide }
      table.insert(this.subMenus, node)
      return node
    end,
    addCommandToSubmenu = function() end,
    addSecuredCommandToSubmenu = function() end,
    refreshRadioMenu = function() end,
  }
  self._carriers = veafCarrierOperations.carriers
  veafCarrierOperations.carriers = { Stennis = { name = "Stennis", side = coalition.side.BLUE } }
end

function TestVeafCarrierMenuCoalition:tearDown()
  veafRadio = self._veafRadio
  veafCarrierOperations.carriers = self._carriers
end

function TestVeafCarrierMenuCoalition:_find(title)
  for _, node in ipairs(self.subMenus) do
    if node.title == title then
      return node
    end
  end
  return nil
end

function TestVeafCarrierMenuCoalition:test_the_blue_menu_is_scoped_to_blue()
  veafCarrierOperations.buildRadioMenu()
  local blue = self:_find(veaf.t(veafCarrierOperations.RadioMenuNameBlue))
  luaunit.assertNotNil(blue, "the blue carrier menu was not created")
  luaunit.assertEquals(blue.coalitionSide, coalition.side.BLUE)
end

function TestVeafCarrierMenuCoalition:test_the_red_menu_is_scoped_to_red()
  veafCarrierOperations.buildRadioMenu()
  local red = self:_find(veaf.t(veafCarrierOperations.RadioMenuNameRed))
  luaunit.assertNotNil(red, "the red carrier menu was not created")
  luaunit.assertEquals(red.coalitionSide, coalition.side.RED)
end

-- The shared root stays global on purpose: it holds the help command, which belongs to everyone, and
-- scoping it would hide both sides' menus from everybody.
function TestVeafCarrierMenuCoalition:test_the_shared_root_stays_global()
  veafCarrierOperations.buildRadioMenu()
  local root = self:_find(veaf.t(veafCarrierOperations.RadioMenuName))
  luaunit.assertNotNil(root)
  luaunit.assertNil(root.coalitionSide)
end

function TestVeafCarrierMenuCoalition:test_no_menu_is_built_without_carriers()
  veafCarrierOperations.carriers = {}
  veafCarrierOperations.buildRadioMenu()
  luaunit.assertEquals(#self.subMenus, 0)
end

-- ============================================================================
-- FIX-UNGUARDED-DCS-LOOKUPS — starting operations on a carrier DCS has lost
--
-- `startCarrierOperations` checks `veafCarrierOperations.carriers[groupName]`, which is VEAF's own
-- record, built when the module initialized. It then looked the DCS group up and called
-- `group:getUnits()` on the answer without checking it. The two are not the same claim: a carrier can
-- be sunk, or its group removed, hours after the record was made, and a pilot asking for air
-- operations then took the command down.
-- ============================================================================
TestVeafCarrierVanishedGroup = {}

local VANISHED_CARRIER = "SunkCarrierGroup"

function TestVeafCarrierVanishedGroup:setUp()
  dcs_mocks.reset()
  -- The VEAF record is there; the DCS group is deliberately *not* registered with the mocks, which is
  -- what `Group.getByName` answers for a group DCS no longer knows.
  veafCarrierOperations.carriers = {
    [VANISHED_CARRIER] = { carrierUnitName = "SunkCarrierUnit", conductingAirOperations = false, ATC = {} },
  }
  self._logger = veaf.loggers.get(veafCarrierOperations.Id)
  self._originalWarn = self._logger.warn
  self.warned = {}
  local warned = self.warned
  self._logger.warn = function(_, text, ...)
    table.insert(warned, tostring(text))
  end
end

function TestVeafCarrierVanishedGroup:tearDown()
  self._logger.warn = self._originalWarn
  veafCarrierOperations.carriers = {}
  dcs_mocks.reset()
end

-- The defect itself: without the guard this raises on `group:getUnits()`.
function TestVeafCarrierVanishedGroup:test_starting_operations_does_not_raise()
  local ok, err = pcall(veafCarrierOperations.startCarrierOperations, { { VANISHED_CARRIER, 45 }, "Chevy11" })
  luaunit.assertTrue(ok, string.format("startCarrierOperations raised on a carrier DCS has lost: %s", tostring(err)))
end

-- And it stops rather than falling through: air operations must not be marked as running on a carrier
-- that is not there.
function TestVeafCarrierVanishedGroup:test_operations_are_not_started()
  veafCarrierOperations.startCarrierOperations({ { VANISHED_CARRIER, 45 }, "Chevy11" })
  luaunit.assertFalse(veafCarrierOperations.carriers[VANISHED_CARRIER].conductingAirOperations)
end

function TestVeafCarrierVanishedGroup:test_the_warning_names_the_carrier()
  veafCarrierOperations.startCarrierOperations({ { VANISHED_CARRIER, 45 }, "Chevy11" })
  local named = false
  for _, warning in ipairs(self.warned) do
    if warning:find(VANISHED_CARRIER, 1, true) then
      named = true
    end
  end
  luaunit.assertTrue(named, "the warning must name the carrier group")
end

-- ---------------------------------------------------------------------------
-- FIX-DEMO-MISSION-FINDINGS 08 — the start commands speak the mission's language
--
-- « Start carrier air operations for 45 minutes » stayed in English in a `language: fr` mission.
-- ---------------------------------------------------------------------------
TestVeafCarrierStartMenuLanguage = {}

local function contains(list, value)
  for _, item in ipairs(list) do
    if item == value then
      return true
    end
  end
  return false
end

function TestVeafCarrierStartMenuLanguage:setUp()
  self._veafRadio = veafRadio
  self._carriers = veafCarrierOperations.carriers
  self._language = veaf.config.language
  self.titles = {}
  local this = self
  local function record(title)
    table.insert(this.titles, title)
  end
  veafRadio = {
    skipHelpMenus = true,
    USAGE_ForGroup = "ForGroup",
    addRootMenu = function(key, side)
      return veafRadio.addSubMenu(veaf.t(key), nil, side)
    end,
    addSubMenu = function(title)
      return { title = title }
    end,
    delSubmenu = function() end,
    addCommandToSubmenu = record,
    addSecuredCommandToSubmenu = record,
    refreshRadioMenu = function() end,
  }
  veafCarrierOperations.carriers = { Stennis = { name = "Stennis", side = coalition.side.BLUE } }
end

function TestVeafCarrierStartMenuLanguage:tearDown()
  veafRadio = self._veafRadio
  veafCarrierOperations.carriers = self._carriers
  veaf.config.language = self._language
end

function TestVeafCarrierStartMenuLanguage:test_a_french_mission_gets_french_start_commands()
  veaf.config.language = "fr"
  veafCarrierOperations.rebuildRadioMenu()
  local duration = veafCarrierOperations.MAX_OPERATIONS_DURATION
  luaunit.assertTrue(
    contains(self.titles, string.format("Démarrer les opérations aériennes pour %d minutes", duration)),
    "got: " .. table.concat(self.titles, " | ")
  )
  luaunit.assertTrue(
    contains(self.titles, string.format("Démarrer les opérations aériennes pour %d minutes", duration * 2)),
    "got: " .. table.concat(self.titles, " | ")
  )
end

function TestVeafCarrierStartMenuLanguage:test_an_english_mission_keeps_its_wording()
  veaf.config.language = "en"
  veafCarrierOperations.rebuildRadioMenu()
  local expected = string.format("Start carrier air operations for %d minutes", veafCarrierOperations.MAX_OPERATIONS_DURATION)
  luaunit.assertTrue(contains(self.titles, expected), "got: " .. table.concat(self.titles, " | "))
end

-- ---------------------------------------------------------------------------
-- TestVeafCarrierDeckLights — FEAT-FORCED-MISSION-OPTIONS ticket 04
-- ---------------------------------------------------------------------------
TestVeafCarrierDeckLights = {}

function TestVeafCarrierDeckLights:setUp()
  setupMockCarrier()
  dcs_mocks.cockpitCalls = {}
  veafCarrierOperations.deckLightsUnavailableLogged = nil
end

function TestVeafCarrierDeckLights:tearDown()
  dcs_mocks.restoreTriggerGlobals()
end

local function lightCalls()
  local modes = {}
  for _, call in ipairs(dcs_mocks.cockpitCallsTo("a_set_carrier_illumination_mode")) do
    table.insert(modes, { call.args[1], call.args[2] })
  end
  return modes
end

function TestVeafCarrierDeckLights:test_starting_air_operations_turns_the_recovery_lights_on()
  veafCarrierOperations.startCarrierOperations({ { CARRIER_NAME, 30 } })

  luaunit.assertEquals(lightCalls(), { { 1, 2 } })
end

function TestVeafCarrierDeckLights:test_stopping_air_operations_gives_the_lights_back_to_dcs()
  veafCarrierOperations.stopCarrierOperations(CARRIER_NAME)

  luaunit.assertEquals(lightCalls(), { { 1, -1 } })
end

function TestVeafCarrierDeckLights:test_a_vanished_carrier_unit_sets_nothing()
  luaunit.assertFalse(veafCarrierOperations.setDeckLights("NoSuchUnit", 2))
  luaunit.assertEquals(lightCalls(), {})
end

function TestVeafCarrierDeckLights:test_without_net_operations_still_start()
  local savedNet = net
  net = nil
  local ok, err = pcall(veafCarrierOperations.startCarrierOperations, { { CARRIER_NAME, 30 } })
  net = savedNet

  luaunit.assertTrue(ok, tostring(err))
  luaunit.assertTrue(veafCarrierOperations.carriers[CARRIER_NAME].conductingAirOperations)
  luaunit.assertTrue(veafCarrierOperations.deckLightsUnavailableLogged)
  luaunit.assertEquals(lightCalls(), {})
end

function TestVeafCarrierDeckLights:test_an_action_missing_from_the_trigger_environment_is_not_fatal()
  dcs_mocks.setTriggerGlobal("a_set_carrier_illumination_mode", nil)

  luaunit.assertFalse(veafCarrierOperations.setDeckLights(CARRIER_UNIT_NAME, 2))
end

-- ============================================================================
-- initialize(includeRadioMenu, runOperationsScheduler) — FEAT-BFR-V6-SUPPORT ticket 07: a mission that drives
-- its carriers itself keeps the carriers and their menu without VEAF's 60 s loop.
-- ============================================================================
TestCarrierInitializeOptions = {}

function TestCarrierInitializeOptions:setUp()
  self.saved = {
    initializeCarrierGroups = veafCarrierOperations.initializeCarrierGroups,
    buildRadioMenu = veafCarrierOperations.buildRadioMenu,
    operationsScheduler = veafCarrierOperations.operationsScheduler,
  }
  self.savedRemote = veafRemote
  veafRemote = { registerRemoteModule = function() end }
  self.called = {}
  for name in pairs(self.saved) do
    veafCarrierOperations[name] = function()
      self.called[name] = true
    end
  end
end

function TestCarrierInitializeOptions:tearDown()
  veafRemote = self.savedRemote
  for name, fn in pairs(self.saved) do
    veafCarrierOperations[name] = fn
  end
end

function TestCarrierInitializeOptions:test_no_argument_starts_everything()
  veafCarrierOperations.initialize()
  luaunit.assertEquals(self.called, { initializeCarrierGroups = true, buildRadioMenu = true, operationsScheduler = true })
end

function TestCarrierInitializeOptions:test_the_loop_can_be_left_off()
  veafCarrierOperations.initialize(true, false)
  luaunit.assertEquals(self.called, { initializeCarrierGroups = true, buildRadioMenu = true })
end

function TestCarrierInitializeOptions:test_the_menu_can_be_left_off()
  veafCarrierOperations.initialize(false)
  luaunit.assertEquals(self.called, { initializeCarrierGroups = true, operationsScheduler = true })
end

os.exit(luaunit.LuaUnit.run())
