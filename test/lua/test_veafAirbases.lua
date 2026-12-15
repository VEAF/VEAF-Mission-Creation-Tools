--- Unit tests for veafAirbases.lua
---
--- Run:  lua test/lua/test_veafAirbases.lua
---
--- Covers:
---   - veafAirbaseRunway:toString       (display format: "RWY xx(hhh.hhT) / yy(hhh.hhT)")
---   - veafAirbase:getRunwayInService   (wind-based runway selection via headwind component)
---   - getRunwayInService with multiple runways (best headwind wins)
---   - Edge cases: crosswind (tie) and calm (both directions equal)
---   - veafAirbases.getAtcFrequencies / getMissionChannel (the airfield's tower and the mission's channel)
---   - veafAirbases.ownRunwayNames       (each runway named on its own data at multi-runway fields)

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
dofile(src .. "/veafAirfieldFrequencies.lua")
dofile(src .. "/veafAirbases.lua")

-- ---------------------------------------------------------------------------
-- Helpers: build runway and airbase instances without DCS APIs
-- ---------------------------------------------------------------------------

--- Create a veafAirbaseRunway instance directly (bypassing :create() which
--- requires live DCS APIs).  runwayEnd1/2 are {Number, Heading} tables.
local function makeRunway(num1, hdg1, num2, hdg2)
  return setmetatable({ [1] = { Number = num1, Heading = hdg1 }, [2] = { Number = num2, Heading = hdg2 } }, veafAirbaseRunway)
end

--- Create a veafAirbase instance with pre-built runways and no DCS airbase.
local function makeAirbase(runways, name)
  return setmetatable({ Name = name or "TestAB", DisplayName = name or "TestAB", Category = 0, Runways = runways }, veafAirbase)
end

-- ============================================================================
-- TestVeafAirbaseRunwayToString
-- ============================================================================
TestVeafAirbaseRunwayToString = {}

function TestVeafAirbaseRunwayToString:test_format_contains_rwy_numbers()
  local rwy = makeRunway(9, 90, 27, 270)
  local s = rwy:toString()
  luaunit.assertStrContains(s, "09")
  luaunit.assertStrContains(s, "27")
end

function TestVeafAirbaseRunwayToString:test_format_contains_headings()
  local rwy = makeRunway(9, 90, 27, 270)
  local s = rwy:toString()
  luaunit.assertStrContains(s, "90.00T")
  luaunit.assertStrContains(s, "270.00T")
end

function TestVeafAirbaseRunwayToString:test_format_two_digit_runway_number()
  local rwy = makeRunway(14, 140, 32, 320)
  local s = rwy:toString()
  luaunit.assertStrContains(s, "14")
  luaunit.assertStrContains(s, "32")
end

-- ============================================================================
-- TestVeafAirbaseRunwayInService  — single runway 09/27
-- ============================================================================
TestVeafAirbaseRunwayInService = {}

function TestVeafAirbaseRunwayInService:setUp()
  -- Single runway aligned east-west; runway ends: 09 (hdg 90) and 27 (hdg 270)
  local runways = { makeRunway(9, 90, 27, 270) }
  self.ab = makeAirbase(runways, "TestAB_EW")
end

function TestVeafAirbaseRunwayInService:test_wind_from_west_uses_rwy27()
  -- Wind from 270° → into RWY 27 (best headwind)
  local end_ = self.ab:getRunwayInService(270)
  luaunit.assertNotNil(end_)
  luaunit.assertEquals(end_.Number, 27)
end

function TestVeafAirbaseRunwayInService:test_wind_from_east_uses_rwy09()
  -- Wind from 090° → into RWY 09
  local end_ = self.ab:getRunwayInService(90)
  luaunit.assertNotNil(end_)
  luaunit.assertEquals(end_.Number, 9)
end

function TestVeafAirbaseRunwayInService:test_wind_from_south_returns_a_runway()
  -- Crosswind (180°): headwind = 0 for both; tie goes to first encountered (09)
  local end_ = self.ab:getRunwayInService(180)
  luaunit.assertNotNil(end_)
  -- Either is acceptable; just verify we get a result
  luaunit.assertTrue(end_.Number == 9 or end_.Number == 27)
end

function TestVeafAirbaseRunwayInService:test_wind_roughly_from_west_uses_rwy27()
  -- 250° is closer to 270 than to 090
  local end_ = self.ab:getRunwayInService(250)
  luaunit.assertEquals(end_.Number, 27)
end

function TestVeafAirbaseRunwayInService:test_wind_from_360_uses_rwy09_or_27()
  -- Wind from north: both ends have equal headwind. Not an error.
  local end_ = self.ab:getRunwayInService(360)
  luaunit.assertNotNil(end_)
end

-- ============================================================================
-- TestVeafAirbaseRunwayInServiceMultiRunway — two crossing runways
-- ============================================================================
TestVeafAirbaseRunwayInServiceMultiRunway = {}

function TestVeafAirbaseRunwayInServiceMultiRunway:setUp()
  -- Two runways: 09/27 (E-W, hdg 090/270) and 14/32 (SE-NW, hdg 140/320)
  local runways = {
    makeRunway(9, 90, 27, 270),
    makeRunway(14, 140, 32, 320),
  }
  self.ab = makeAirbase(runways, "TestAB_2RWY")
end

function TestVeafAirbaseRunwayInServiceMultiRunway:test_wind_from_west_uses_rwy27()
  local end_ = self.ab:getRunwayInService(270)
  luaunit.assertNotNil(end_)
  luaunit.assertEquals(end_.Number, 27)
end

function TestVeafAirbaseRunwayInServiceMultiRunway:test_wind_from_south_uses_rwy14()
  -- Wind from ~180°: cos(180-90)=0, cos(180-270)=0, cos(180-140)=cos(40)≈0.766, cos(180-320)=cos(-140)≈-0.766
  -- Best headwind is for rwy14 end (heading 140)
  local end_ = self.ab:getRunwayInService(180)
  luaunit.assertNotNil(end_)
  luaunit.assertEquals(end_.Number, 14)
end

function TestVeafAirbaseRunwayInServiceMultiRunway:test_wind_from_north_uses_rwy32()
  -- Wind from 000/360°: cos(0-090)=0, cos(0-270)=0, cos(0-140)=cos(-140)≈-0.766, cos(0-320)=cos(-320)=cos(320)≈0.766
  -- Best headwind is rwy32 end (heading 320)
  local end_ = self.ab:getRunwayInService(0)
  luaunit.assertNotNil(end_)
  luaunit.assertEquals(end_.Number, 32)
end

function TestVeafAirbaseRunwayInServiceMultiRunway:test_returns_end_with_number_field()
  local end_ = self.ab:getRunwayInService(270)
  luaunit.assertNotNil(end_.Number)
  luaunit.assertNotNil(end_.Heading)
end

-- ============================================================================
-- TestVeafAirbaseNoRunway
-- ============================================================================
TestVeafAirbaseNoRunway = {}

function TestVeafAirbaseNoRunway:test_no_runways_returns_nil()
  local ab = makeAirbase({})
  local end_ = ab:getRunwayInService(270)
  luaunit.assertNil(end_)
end

-- ============================================================================
-- TestVeafAirbasesInit
-- ============================================================================
TestVeafAirbasesInit = {}

function TestVeafAirbasesInit:setUp()
  -- force re-initialization on every test
  veafAirbases.Airbases = nil
  veafAirbases.initialized = false
end

function TestVeafAirbasesInit:test_initialize_creates_empty_table()
  -- world.getAirbases() returns {} → Airbases populated but with no entries
  veafAirbases.initialize()
  luaunit.assertIsTable(veafAirbases.Airbases)
end

function TestVeafAirbasesInit:test_initialize_idempotent()
  veafAirbases.initialize()
  local first = veafAirbases.Airbases
  veafAirbases.initialize()
  -- second call without bReset should be a no-op (already initialized)
  luaunit.assertIsTable(veafAirbases.Airbases)
end

function TestVeafAirbasesInit:test_initialize_bReset_reinitializes()
  veafAirbases.initialize()
  veafAirbases.initialize(true)
  luaunit.assertIsTable(veafAirbases.Airbases)
end

-- ============================================================================
-- TestVeafAirbasesLookup
-- ============================================================================
TestVeafAirbasesLookup = {}

function TestVeafAirbasesLookup:setUp()
  veafAirbases.Airbases = nil
  veafAirbases.initialized = false
  veafAirbases.initialize()
end

function TestVeafAirbasesLookup:test_getAirbaseByName_not_found()
  local ab = veafAirbases.getAirbaseByName("NotFound")
  luaunit.assertNil(ab)
end

function TestVeafAirbasesLookup:test_getAirbaseFromDcsAirbase_nil()
  local ab = veafAirbases.getAirbaseFromDcsAirbase(nil)
  luaunit.assertNil(ab)
end

function TestVeafAirbasesLookup:test_getNearestAirbaseList_empty_db()
  -- With empty Airbases table, loop body never executes → returns {}
  local mockUnit = {
    getPoint = function()
      return { x = 0, y = 0, z = 0 }
    end,
  }
  local list = veafAirbases.getNearestAirbaseList(mockUnit, 1)
  luaunit.assertIsTable(list)
end

-- ============================================================================
-- TestVeafAirbaseToString
-- ============================================================================
TestVeafAirbaseToString = {}

function TestVeafAirbaseToString:test_toString_no_runways()
  local ab = makeAirbase({})
  local s = ab:toString()
  luaunit.assertIsString(s)
  luaunit.assertTrue(#s > 0)
end

function TestVeafAirbaseToString:test_toString_with_runway()
  local ab = makeAirbase({ makeRunway(9, 90, 27, 270) })
  local s = ab:toString()
  luaunit.assertIsString(s)
  luaunit.assertTrue(#s > 0)
end

-- ============================================================================
-- TestVeafAirbaseRunwayCreate — exercises veafAirbaseRunway:create()
-- ============================================================================
TestVeafAirbaseRunwayCreate = {}

-- Minimal DCS airbase/runway mock for create()
local function makeDcsAirbase(name)
  return {
    getName = function()
      return name
    end,
  }
end
local function makeDcsRunway(numberStr, courseDeg)
  -- DCS convention: course stored as negative radians of the True heading
  return { Name = numberStr, course = -math.rad(courseDeg) }
end

function TestVeafAirbaseRunwayCreate:test_create_nil_dcsAirbase_returns_nil()
  local rwy = veafAirbaseRunway:create(nil, makeDcsRunway("9", 90), "9")
  luaunit.assertNil(rwy)
end

function TestVeafAirbaseRunwayCreate:test_create_nil_dcsRunway_returns_nil()
  local rwy = veafAirbaseRunway:create(makeDcsAirbase("TestAB"), nil, "9")
  luaunit.assertNil(rwy)
end

function TestVeafAirbaseRunwayCreate:test_create_rwy09_27_east_west()
  -- Runway 9 (heading 90°) / 27 (heading 270°)
  local dcsAb = makeDcsAirbase("TestAB")
  local dcsRwy = makeDcsRunway("9", 90)
  local rwy = veafAirbaseRunway:create(dcsAb, dcsRwy, dcsRwy.Name)
  luaunit.assertNotNil(rwy)
  -- result ordered by ascending runway number
  luaunit.assertEquals(rwy[1].Number, 9)
  luaunit.assertEquals(rwy[2].Number, 27)
end

function TestVeafAirbaseRunwayCreate:test_create_rwy14_32()
  local dcsAb = makeDcsAirbase("TestAB")
  local dcsRwy = makeDcsRunway("14", 140)
  local rwy = veafAirbaseRunway:create(dcsAb, dcsRwy, dcsRwy.Name)
  luaunit.assertNotNil(rwy)
  luaunit.assertEquals(rwy[1].Number, 14)
  luaunit.assertEquals(rwy[2].Number, 32)
end

function TestVeafAirbaseRunwayCreate:test_create_sets_heading_fields()
  local dcsAb = makeDcsAirbase("TestAB")
  local dcsRwy = makeDcsRunway("9", 90)
  local rwy = veafAirbaseRunway:create(dcsAb, dcsRwy, dcsRwy.Name)
  luaunit.assertNotNil(rwy[1].Heading)
  luaunit.assertNotNil(rwy[2].Heading)
end

function TestVeafAirbaseRunwayCreate:test_create_without_a_name_numbers_from_the_heading()
  local rwy = veafAirbaseRunway:create(makeDcsAirbase("TestAB"), makeDcsRunway(nil, 88), nil)
  luaunit.assertEquals(rwy[1].Number, 9)
  luaunit.assertEquals(rwy[2].Number, 27)
end

function TestVeafAirbaseRunwayCreate:test_create_a_name_of_the_opposite_end_numbers_that_end()
  -- landed on 262°, named 8: the 08 end is landed on 082°
  local rwy = veafAirbaseRunway:create(makeDcsAirbase("TestAB"), makeDcsRunway("8", 262), "8")
  luaunit.assertEquals(rwy[1], { Number = 8, Heading = 82 })
  luaunit.assertEquals(rwy[2], { Number = 26, Heading = 262 })
end

function TestVeafAirbaseRunwayCreate:test_create_another_runways_name_is_ignored()
  -- a name 90° off both directions is not this runway's: the heading numbers it
  local rwy = veafAirbaseRunway:create(makeDcsAirbase("TestAB"), makeDcsRunway("33", 76), "33")
  luaunit.assertEquals(rwy[1].Number, 8)
  luaunit.assertEquals(rwy[2].Number, 26)
end

function TestVeafAirbaseRunwayCreate:test_create_result_has_metatable()
  local dcsAb = makeDcsAirbase("TestAB")
  local dcsRwy = makeDcsRunway("9", 90)
  local rwy = veafAirbaseRunway:create(dcsAb, dcsRwy, dcsRwy.Name)
  luaunit.assertNotNil(rwy)
  -- toString() works because metatable is set
  luaunit.assertIsString(rwy:toString())
end

-- ============================================================================
-- TestVeafAirbaseOwnRunways — getRunways() as DCS gives it at multi-runway fields
-- ============================================================================
-- Element k of getRunways() carries its own course but the name of runway ceil(k / 2) (known limitation
-- getrunways-mixup). The elements below are DCS's, captured on Syria on 2026-12-14
-- (veaf_build/dcs_data/airbase_dumps/runways/Syria.json); the expected runways are the fields' published ones.
TestVeafAirbaseOwnRunways = {}

--- A DCS airdrome answering the given getRunways() list.
local function makeDcsAirdrome(name, runways)
  return {
    getName = function()
      return name
    end,
    getCategoryEx = function()
      return Airbase.Category.AIRDROME
    end,
    getTypeName = function()
      return name
    end,
    getRunways = function()
      return runways
    end,
  }
end

--- The runways veafAirbase:create builds, as "09/27" strings in DCS's order.
local function runwaysOf(name, elements)
  local runways = {}
  for _, element in ipairs(elements) do
    table.insert(runways, { Name = element[1], course = element[2] })
  end
  local names = {}
  for _, runway in ipairs(veafAirbase:create(makeDcsAirdrome(name, runways)).Runways) do
    table.insert(names, string.format("%02d/%02d", runway[1].Number, runway[2].Number))
  end
  return names
end

function TestVeafAirbaseOwnRunways:test_ramat_david()
  local elements = { { "33", 0.58273905515671 }, { "15", -1.9251000881195 }, { "11", -1.5477079153061 } }
  luaunit.assertEquals(runwaysOf("Ramat David", elements), { "15/33", "11/29", "09/27" })
end

function TestVeafAirbaseOwnRunways:test_ben_gurion()
  local elements = { { "12", -2.1608216762543 }, { "30", 2.6016709804535 }, { "21", 1.7093578577042 } }
  luaunit.assertEquals(runwaysOf("Ben Gurion", elements), { "12/30", "03/21", "08/26" })
end

function TestVeafAirbaseOwnRunways:test_beirut()
  local elements = { { "34", 0.19391629099846 }, { "16", -3.1218852996826 }, { "17", 2.5335834026337 } }
  luaunit.assertEquals(runwaysOf("Beirut-Rafic Hariri", elements), { "16/34", "17/35", "03/21" })
end

function TestVeafAirbaseOwnRunways:test_tel_nof_takes_a_parallel_runways_name()
  -- runway 3 has no element 5: it lies parallel to runway 1, whose name it takes
  local elements = { { "33", 0.47295969724655 }, { "15", 3.0572047233582 }, { "18", 0.47299036383629 } }
  luaunit.assertEquals(runwaysOf("Tel Nof", elements), { "15/33", "18/36", "15/33" })
end

function TestVeafAirbaseOwnRunways:test_minakh_closed_runway_is_left_out()
  local elements = { { "10", -1.7755016088486 }, { "28", -0.73824679851532 } }
  luaunit.assertEquals(runwaysOf("Minakh", elements), { "10/28" })
end

function TestVeafAirbaseOwnRunways:test_ramat_david_atis_announces_its_own_runway()
  -- wind from 270°: runway 27 of 09/27, which DCS names 11
  local elements = { { "33", 0.58273905515671 }, { "15", -1.9251000881195 }, { "11", -1.5477079153061 } }
  local runways = {}
  for _, element in ipairs(elements) do
    table.insert(runways, { Name = element[1], course = element[2] })
  end
  local airbase = veafAirbase:create(makeDcsAirdrome("Ramat David", runways))
  luaunit.assertEquals(airbase:getRunwayInServiceString(270), "27")
end

function TestVeafAirbaseOwnRunways:test_own_names_of_a_single_runway()
  luaunit.assertEquals(veafAirbases.ownRunwayNames({ { Name = "09", course = -math.rad(90) } }), { "09" })
end

-- ============================================================================
-- TestVeafAirbasesGetNearest — exercises getNearestAirbase()
-- ============================================================================
TestVeafAirbasesGetNearest = {}

function TestVeafAirbasesGetNearest:setUp()
  veafAirbases.Airbases = nil
  veafAirbases.initialized = false
  veafAirbases.initialize()
end

function TestVeafAirbasesGetNearest:test_getNearestAirbase_empty_db_returns_nil()
  -- Empty Airbases: loop never runs → nearestList={} → return nil
  local mockUnit = {
    getPoint = function()
      return { x = 0, y = 0, z = 0 }
    end,
    getName = function()
      return "mockUnit"
    end,
  }
  local ab = veafAirbases.getNearestAirbase(mockUnit)
  luaunit.assertNil(ab)
end

-- ============================================================================
-- TestVeafAirbaseRunwayInServiceString
-- ============================================================================
TestVeafAirbaseRunwayInServiceString = {}

function TestVeafAirbaseRunwayInServiceString:test_returns_string_when_runway_found()
  local ab = makeAirbase({ makeRunway(9, 90, 27, 270) })
  local s = ab:getRunwayInServiceString(270)
  luaunit.assertIsString(s)
  luaunit.assertEquals(s, "27")
end

function TestVeafAirbaseRunwayInServiceString:test_returns_nil_when_no_runways()
  local ab = makeAirbase({})
  local s = ab:getRunwayInServiceString(270)
  luaunit.assertNil(s)
end

-- ============================================================================
-- TestVeafAirbasesFrequencies — the tower DCS gives an airfield, and the mission's own channel
-- (FEAT-AIRFIELD-FREQS-IN-ATIS). The scripts cannot ask DCS for them; the table is rendered at build time.
-- ============================================================================
TestVeafAirbasesFrequencies = {}

function TestVeafAirbasesFrequencies:setUp()
  dcs_mocks.reset()
  env.mission.theatre = "Caucasus"
  self._savedChannels = veafAirbases.MissionChannels
end

function TestVeafAirbasesFrequencies:tearDown()
  veafAirbases.MissionChannels = self._savedChannels
end

--- An airbase of `category` whose DCS object answers `id` to getID().
local function airbaseWithId(category, id)
  return setmetatable({
    Name = "TestAB",
    Category = category,
    DcsAirbase = {
      getID = function()
        return id
      end,
    },
  }, veafAirbase)
end

function TestVeafAirbasesFrequencies:test_an_airdrome_gets_the_tower_of_the_rendered_table()
  -- Batumi is airdrome 22 on Caucasus; the values are the committed table's, so this also proves it loads.
  local freqs = veafAirbases.getAtcFrequencies(airbaseWithId(Airbase.Category.AIRDROME, 22))
  luaunit.assertNotNil(freqs)
  luaunit.assertEquals(freqs.uhf, 260.0)
  luaunit.assertEquals(freqs.vhf, 131.0)
  luaunit.assertEquals(freqs.fm, 40.4)
  luaunit.assertEquals(freqs.tacan, "16X")
end

function TestVeafAirbasesFrequencies:test_the_theatre_decides_which_table_is_read()
  env.mission.theatre = "PersianGulf"
  local freqs = veafAirbases.getAtcFrequencies(airbaseWithId(Airbase.Category.AIRDROME, 22))
  luaunit.assertEquals(freqs, veafAirfieldFrequencies.PersianGulf[22], "the table of the mission's own map")
  luaunit.assertNotEquals(freqs, veafAirfieldFrequencies.Caucasus[22], "Batumi's tower must not answer on another map")
end

function TestVeafAirbasesFrequencies:test_a_ship_is_never_looked_up_even_when_its_id_collides()
  -- A ship's or a FARP's id is a unit id, which can be any number: 22 would read as Batumi.
  luaunit.assertNil(veafAirbases.getAtcFrequencies(airbaseWithId(Airbase.Category.SHIP, 22)))
  luaunit.assertNil(veafAirbases.getAtcFrequencies(airbaseWithId(Airbase.Category.HELIPAD, 22)))
end

function TestVeafAirbasesFrequencies:test_an_unknown_field_or_theatre_has_no_tower()
  luaunit.assertNil(veafAirbases.getAtcFrequencies(airbaseWithId(Airbase.Category.AIRDROME, 999999)))
  env.mission.theatre = "NoSuchMap"
  luaunit.assertNil(veafAirbases.getAtcFrequencies(airbaseWithId(Airbase.Category.AIRDROME, 22)))
  luaunit.assertNil(veafAirbases.getAtcFrequencies(nil))
end

function TestVeafAirbasesFrequencies:test_the_mission_channel_comes_from_the_table_the_build_writes()
  veafAirbases.MissionChannels = { [22] = { alias = "Base-Batumi", title = "Batumi / 16X", uhf = 270.3 } }
  local channel = veafAirbases.getMissionChannel(airbaseWithId(Airbase.Category.AIRDROME, 22))
  luaunit.assertNotNil(channel)
  luaunit.assertEquals(channel.alias, "Base-Batumi")
  luaunit.assertNil(veafAirbases.getMissionChannel(airbaseWithId(Airbase.Category.SHIP, 22)))
  luaunit.assertNil(veafAirbases.getMissionChannel(airbaseWithId(Airbase.Category.AIRDROME, 23)))
end

function TestVeafAirbasesFrequencies:test_no_mission_channel_without_a_table()
  -- A mission with no `bases` collection gets no table from the build.
  veafAirbases.MissionChannels = nil
  luaunit.assertNil(veafAirbases.getMissionChannel(airbaseWithId(Airbase.Category.AIRDROME, 22)))
end

-- ============================================================================
-- Run
-- ============================================================================

os.exit(luaunit.LuaUnit.run())
