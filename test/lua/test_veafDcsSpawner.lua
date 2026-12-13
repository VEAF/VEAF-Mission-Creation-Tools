--- Tests for the runtime static spawner — DROP-MIST ticket 07, half (A).
--
-- This replaces `mist.dynAddStatic`, the call behind every static VEAF puts into a running mission:
-- FARP furniture and runway plots (12 of the 18 call sites, all in veafGrass), the FARP itself, an
-- outpost, a tower, cargo, a `-spawn static`, and a static aircraft.
--
-- What is asserted is what reaches `coalition.addStaticObject`, because that is the only thing DCS
-- ever sees. The mock records the submission rather than discarding it.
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

-- ---------------------------------------------------------------------------
-- Helpers
-- ---------------------------------------------------------------------------

--- The last object submitted to DCS.
local function submitted()
  local entries = dcs_mocks.staticsAdded
  return entries[#entries] and entries[#entries].object
end

local function countrySubmitted()
  local entries = dcs_mocks.staticsAdded
  return entries[#entries] and entries[#entries].countryId
end

--- Sentinel meaning "remove this field", since `{ name = nil }` creates no key at all and `pairs`
--- would never see it — the default would quietly survive and the test would assert nothing.
local NONE = {}

--- A minimal valid static: mission-table shape, x northing and y easting.
local function _static(overrides)
  local object = { type = "outpost", country = "USA", x = 1000, y = 2000, name = "thing" }
  for key, value in pairs(overrides or {}) do
    if value == NONE then
      object[key] = nil
    else
      object[key] = value
    end
  end
  return object
end

-- ---------------------------------------------------------------------------
-- TestVeafDcsSpawnerAddStatic
-- ---------------------------------------------------------------------------
TestVeafDcsSpawnerAddStatic = {}

function TestVeafDcsSpawnerAddStatic:setUp()
  dcs_mocks.reset()
end

function TestVeafDcsSpawnerAddStatic:test_a_valid_static_reaches_dcs()
  local result = veafDcsSpawner.addStatic(_static())

  luaunit.assertNotNil(result)
  luaunit.assertEquals(#dcs_mocks.staticsAdded, 1)
  luaunit.assertEquals(submitted().type, "outpost")
end

function TestVeafDcsSpawnerAddStatic:test_the_coordinates_are_passed_through_untouched()
  -- x is the northing, y the **easting** — the mission-table shape. veafSpawnGround writes
  -- `["y"] = spawnPosition.z` on purpose, and a port that "fixes" it moves every static.
  veafDcsSpawner.addStatic(_static({ x = 12345, y = -6789 }))

  luaunit.assertEquals(submitted().x, 12345)
  luaunit.assertEquals(submitted().y, -6789)
  luaunit.assertNil(submitted().z, "a static's table has no z")
end

function TestVeafDcsSpawnerAddStatic:test_the_country_is_resolved_to_its_id()
  veafDcsSpawner.addStatic(_static({ country = "USA" }))

  luaunit.assertEquals(countrySubmitted(), country.id.USA)
end

function TestVeafDcsSpawnerAddStatic:test_a_country_id_is_accepted_as_well_as_a_name()
  veafDcsSpawner.addStatic(_static({ country = NONE, countryId = country.id.RUSSIA }))

  luaunit.assertEquals(countrySubmitted(), country.id.RUSSIA)
end

function TestVeafDcsSpawnerAddStatic:test_a_country_name_is_matched_case_insensitively()
  veafDcsSpawner.addStatic(_static({ country = "usa" }))

  luaunit.assertEquals(countrySubmitted(), country.id.USA)
end

function TestVeafDcsSpawnerAddStatic:test_an_unknown_country_creates_nothing()
  -- Loud, not silent: an object with no country cannot belong to anyone.
  luaunit.assertFalse(veafDcsSpawner.addStatic(_static({ country = "Atlantis" })))
  luaunit.assertEquals(#dcs_mocks.staticsAdded, 0)
end

function TestVeafDcsSpawnerAddStatic:test_a_static_without_coordinates_creates_nothing()
  luaunit.assertFalse(veafDcsSpawner.addStatic(_static({ x = NONE })))
  luaunit.assertFalse(veafDcsSpawner.addStatic(_static({ y = "over there" })))
  luaunit.assertEquals(#dcs_mocks.staticsAdded, 0)
end

function TestVeafDcsSpawnerAddStatic:test_a_static_without_a_type_creates_nothing()
  luaunit.assertFalse(veafDcsSpawner.addStatic(_static({ type = NONE })))
  luaunit.assertEquals(#dcs_mocks.staticsAdded, 0)
end

function TestVeafDcsSpawnerAddStatic:test_the_caller_table_is_not_mutated()
  -- The caller keeps its own table: veafGrass reuses a template across several plots.
  local original = _static({ heading = NONE })

  veafDcsSpawner.addStatic(original)

  luaunit.assertNil(original.heading, "the caller's table must not gain a heading")
  luaunit.assertNil(original.unitId, "nor an id")
end

-- ---------------------------------------------------------------------------
-- The four behaviours the port had to preserve deliberately
-- ---------------------------------------------------------------------------

function TestVeafDcsSpawnerAddStatic:test_the_mist_wrapper_form_is_flattened()
  -- veafSpawnAircraft:187 is the only site passing { country, groupName, units = { … } }.
  veafDcsSpawner.addStatic({
    country = "USA",
    groupName = "static flight",
    units = { [1] = { type = "outpost", x = 500, y = 600, name = "the unit" } },
  })

  luaunit.assertEquals(#dcs_mocks.staticsAdded, 1, "the wrapper form must still create the object")
  luaunit.assertEquals(submitted().type, "outpost")
  luaunit.assertEquals(submitted().x, 500)
  luaunit.assertEquals(submitted().name, "the unit")
end

function TestVeafDcsSpawnerAddStatic:test_a_static_with_no_heading_gets_a_random_one()
  -- Nothing in veafSpawnObjects sets a heading. Defaulting to zero would line every cargo drop up on
  -- the same axis — visible in game, invisible to a test that only checks the object exists.
  dcs_mocks.setRandomSequence({ 0.5 })

  veafDcsSpawner.addStatic(_static({ heading = NONE }))

  luaunit.assertNotNil(submitted().heading)
  luaunit.assertTrue(submitted().heading > 0, "a drawn heading, not zero")
end

function TestVeafDcsSpawnerAddStatic:test_a_heading_that_was_given_is_kept()
  veafDcsSpawner.addStatic(_static({ heading = 1.25 }))

  luaunit.assertEquals(submitted().heading, 1.25)
end

function TestVeafDcsSpawnerAddStatic:test_mass_forces_the_cargo_category()
  veafDcsSpawner.addStatic(_static({ category = "Fortifications", mass = 500 }))

  luaunit.assertEquals(submitted().category, "Cargos", "mass overrides whatever the caller said")
end

function TestVeafDcsSpawnerAddStatic:test_categoryStatic_is_an_alias_for_category()
  -- The spelling veafGrass uses throughout for its FARP furniture.
  veafDcsSpawner.addStatic(_static({ categoryStatic = "Fortifications" }))

  luaunit.assertEquals(submitted().category, "Fortifications")
end

-- ---------------------------------------------------------------------------
-- Shapes
-- ---------------------------------------------------------------------------

function TestVeafDcsSpawnerAddStatic:test_a_shape_given_explicitly_is_kept()
  -- The FARP, the windsock and the runway cones all pass their own shape.
  veafDcsSpawner.addStatic(_static({ shape_name = "invisiblefarp" }))

  luaunit.assertEquals(submitted().shape_name, "invisiblefarp")
end

function TestVeafDcsSpawnerAddStatic:test_shapeName_is_an_alias_for_shape_name()
  veafDcsSpawner.addStatic(_static({ shapeName = "H-Windsock_RW" }))

  luaunit.assertEquals(submitted().shape_name, "H-Windsock_RW")
end

function TestVeafDcsSpawnerAddStatic:test_a_known_type_gets_its_shape_from_the_table()
  -- The reason the 124-entry table is ported at all: `-spawn static, Cafe` supplies no shape, and 93
  -- of the catalogue's types need one.
  veafDcsSpawner.addStatic(_static({ type = "Cafe" }))

  luaunit.assertEquals(submitted().shape_name, "stolovaya")
end

function TestVeafDcsSpawnerAddStatic:test_an_unknown_type_is_submitted_without_a_shape()
  -- "outpost" is not in the table, and MiST submitted it anyway.
  veafDcsSpawner.addStatic(_static({ type = "outpost" }))

  luaunit.assertEquals(#dcs_mocks.staticsAdded, 1)
  luaunit.assertNil(submitted().shape_name)
end

function TestVeafDcsSpawnerAddStatic:test_the_shape_table_carries_the_whole_mist_set()
  local count = 0
  for _ in pairs(veafDcsSpawner.SHAPE_NAMES) do
    count = count + 1
  end

  luaunit.assertEquals(count, 124, "the table is ported verbatim, not filtered")
  luaunit.assertEquals(veafDcsSpawner.SHAPE_NAMES["FARP"], "farps")
end

-- ---------------------------------------------------------------------------
-- Identity
-- ---------------------------------------------------------------------------

function TestVeafDcsSpawnerAddStatic:test_ids_are_allocated_when_absent()
  veafDcsSpawner.addStatic(_static())

  luaunit.assertNotNil(submitted().unitId)
  luaunit.assertNotNil(submitted().groupId)
  luaunit.assertTrue(submitted().unitId >= veafMissionDb.FIRST_UNIT_ID, "ids come from VEAF's own allocator")
end

function TestVeafDcsSpawnerAddStatic:test_an_id_that_was_given_is_kept()
  veafDcsSpawner.addStatic(_static({ unitId = 4242, groupId = 77 }))

  luaunit.assertEquals(submitted().unitId, 4242)
  luaunit.assertEquals(submitted().groupId, 77)
end

function TestVeafDcsSpawnerAddStatic:test_two_statics_never_share_a_unit_id()
  veafDcsSpawner.addStatic(_static({ name = "one" }))
  veafDcsSpawner.addStatic(_static({ name = "two" }))

  luaunit.assertNotEquals(dcs_mocks.staticsAdded[1].object.unitId, dcs_mocks.staticsAdded[2].object.unitId)
end

function TestVeafDcsSpawnerAddStatic:test_a_nameless_static_is_named_after_its_country()
  veafDcsSpawner.addStatic(_static({ name = NONE }))

  luaunit.assertNotNil(submitted().name)
  luaunit.assertStrContains(submitted().name, "USA")
end

function TestVeafDcsSpawnerAddStatic:test_unitName_serves_as_the_name()
  veafDcsSpawner.addStatic(_static({ name = NONE, unitName = "windsock 3" }))

  luaunit.assertEquals(submitted().name, "windsock 3")
end

function TestVeafDcsSpawnerAddStatic:test_dead_defaults_to_false_and_is_not_overwritten()
  veafDcsSpawner.addStatic(_static())
  luaunit.assertEquals(submitted().dead, false)

  veafDcsSpawner.addStatic(_static({ dead = true }))
  luaunit.assertEquals(submitted().dead, true, "a caller asking for a wreck must get one")
end

function TestVeafDcsSpawnerAddStatic:test_nothing_at_all_is_survivable()
  luaunit.assertFalse(veafDcsSpawner.addStatic(nil))
  luaunit.assertEquals(#dcs_mocks.staticsAdded, 0)
end

-- ---------------------------------------------------------------------------
-- TestVeafDcsSpawnerRoutes
-- ---------------------------------------------------------------------------
-- `getGroupRoute` replaces `mist.getGroupRoute(name, "task")` — every one of the eight VEAF call sites
-- passed "task", so the task-less form is not ported.
TestVeafDcsSpawnerRoutes = {}

function TestVeafDcsSpawnerRoutes:setUp()
  dcs_mocks.reset()
end

--- Put a group with a route into the mocked mission, and index it the way startup does.
function TestVeafDcsSpawnerRoutes:_mission(groupName, route)
  env.mission.coalition.blue.country = {
    [1] = { name = "USA", id = country.id.USA, plane = { group = { { name = groupName, groupId = 42, route = route, units = {} } } } },
  }
  veafMissionDb.buildSnapshot()
end

function TestVeafDcsSpawnerRoutes:test_the_route_points_are_returned()
  self:_mission("Arco", { points = { { x = 1, y = 2 }, { x = 3, y = 4 } } })

  local route = veafDcsSpawner.getGroupRoute("Arco")

  luaunit.assertNotNil(route)
  luaunit.assertEquals(#route, 2)
end

function TestVeafDcsSpawnerRoutes:test_the_projection_carries_the_fields_callers_read()
  self:_mission("Arco", {
    points = {
      { x = 10, y = 20, speed = 200, alt = 6000, alt_type = "BARO", action = "Turning Point", type = "Turning Point", airdromeId = 7 },
    },
  })

  local point = veafDcsSpawner.getGroupRoute("Arco")[1]

  luaunit.assertEquals(point.x, 10)
  luaunit.assertEquals(point.y, 20, "y is the easting, as the mission table holds it")
  luaunit.assertEquals(point.speed, 200)
  luaunit.assertEquals(point.alt, 6000)
  luaunit.assertEquals(point.alt_type, "BARO")
  luaunit.assertEquals(point.airdromeId, 7)
  luaunit.assertEquals(point.form, "Turning Point", "MiST called the action `form` as well, and callers read it")
  luaunit.assertEquals(point.action, "Turning Point")
end

function TestVeafDcsSpawnerRoutes:test_the_task_is_carried()
  -- Always: the eight call sites all asked for it.
  self:_mission("Arco", { points = { { x = 1, y = 2, task = { id = "ComboTask" } } } })

  luaunit.assertEquals(veafDcsSpawner.getGroupRoute("Arco")[1].task.id, "ComboTask")
end

function TestVeafDcsSpawnerRoutes:test_a_vec2_point_shape_is_preserved()
  -- The editor can write `point = {x, y}` instead of loose coordinates; MiST kept whichever it found.
  self:_mission("Arco", { points = { { point = { x = 5, y = 6 } } } })

  local point = veafDcsSpawner.getGroupRoute("Arco")[1]

  luaunit.assertNotNil(point.point)
  luaunit.assertEquals(point.point.x, 5)
  luaunit.assertNil(point.x, "the loose form must not be invented alongside it")
end

function TestVeafDcsSpawnerRoutes:test_an_unknown_group_returns_nil()
  self:_mission("Arco", { points = { { x = 1, y = 2 } } })

  luaunit.assertNil(veafDcsSpawner.getGroupRoute("Nobody"))
end

function TestVeafDcsSpawnerRoutes:test_a_group_without_a_route_returns_nil()
  self:_mission("Arco", nil)

  luaunit.assertNil(veafDcsSpawner.getGroupRoute("Arco"))
end

function TestVeafDcsSpawnerRoutes:test_an_empty_route_returns_nil()
  self:_mission("Arco", { points = {} })

  luaunit.assertNil(veafDcsSpawner.getGroupRoute("Arco"), "no points is not a route")
end

function TestVeafDcsSpawnerRoutes:test_the_caller_cannot_reach_into_the_mission_table()
  -- The projection is a new table; MiST's was too. A caller that mutates its route must not rewrite
  -- what the Mission Editor placed.
  self:_mission("Arco", { points = { { x = 1, y = 2, speed = 100 } } })

  local route = veafDcsSpawner.getGroupRoute("Arco")
  route[1].speed = 999

  luaunit.assertEquals(veafDcsSpawner.getGroupRoute("Arco")[1].speed, 100)
end

-- ---------------------------------------------------------------------------
-- goRoute
-- ---------------------------------------------------------------------------

function TestVeafDcsSpawnerRoutes:test_goRoute_sets_a_mission_task_on_the_group()
  dcs_mocks.addGroup("Convoy", { _id = 5 })

  luaunit.assertTrue(veafDcsSpawner.goRoute("Convoy", { { x = 1, y = 2 } }))

  local entry = dcs_mocks.tasksSet[#dcs_mocks.tasksSet]
  luaunit.assertEquals(entry.group, "Convoy")
  luaunit.assertEquals(entry.task.id, "Mission")
  luaunit.assertEquals(#entry.task.params.route.points, 1)
end

function TestVeafDcsSpawnerRoutes:test_goRoute_accepts_a_group_object()
  -- veaf.lua and veafSpawnCore pass the object; the other seven sites pass the name.
  dcs_mocks.addGroup("Convoy", { _id = 5 })

  luaunit.assertTrue(veafDcsSpawner.goRoute(Group.getByName("Convoy"), { { x = 1, y = 2 } }))
end

function TestVeafDcsSpawnerRoutes:test_goRoute_on_an_unknown_group_is_false_not_an_error()
  luaunit.assertFalse(veafDcsSpawner.goRoute("Ghost", { { x = 1, y = 2 } }))
end

function TestVeafDcsSpawnerRoutes:test_goRoute_copies_the_route_it_is_given()
  dcs_mocks.addGroup("Convoy", { _id = 5 })
  local route = { { x = 1, y = 2 } }

  veafDcsSpawner.goRoute("Convoy", route)
  route[1].x = 999

  luaunit.assertEquals(dcs_mocks.tasksSet[#dcs_mocks.tasksSet].task.params.route.points[1].x, 1)
end

-- ---------------------------------------------------------------------------
-- TestVeafDcsSpawnerAddGroup
-- ---------------------------------------------------------------------------
-- Replaces `mist.dynAdd`, which was a **no-op stub** in these mocks and which no test ever overrode.
-- The 13 call sites it serves were therefore never exercised; the branches below come from the
-- call-site enumeration in DROP-MIST ticket 07.
TestVeafDcsSpawnerAddGroup = {}

function TestVeafDcsSpawnerAddGroup:setUp()
  dcs_mocks.reset()
end

local function _group(overrides)
  local group = {
    country = "USA",
    category = "GROUND_UNIT",
    name = "a group",
    units = { { type = "M-1 Abrams", x = 100, y = 200 } },
  }
  for key, value in pairs(overrides or {}) do
    if value == NONE then
      group[key] = nil
    else
      group[key] = value
    end
  end
  return group
end

local function submittedGroup()
  local entries = dcs_mocks.groupsAdded
  return entries[#entries] and entries[#entries].group
end

local function submittedCategory()
  local entries = dcs_mocks.groupsAdded
  return entries[#entries] and entries[#entries].categoryId
end

function TestVeafDcsSpawnerAddGroup:test_a_valid_group_reaches_dcs()
  luaunit.assertNotNil(veafDcsSpawner.addGroup(_group()))

  luaunit.assertEquals(#dcs_mocks.groupsAdded, 1)
  luaunit.assertEquals(submittedGroup().name, "a group")
end

-- The categories the enumeration found, including the two spellings of the same thing -------------

function TestVeafDcsSpawnerAddGroup:test_ground_units()
  veafDcsSpawner.addGroup(_group({ category = "GROUND_UNIT" }))

  luaunit.assertEquals(submittedCategory(), Unit.Category.GROUND_UNIT)
end

function TestVeafDcsSpawnerAddGroup:test_airplane_spelled_AIRPLANE()
  -- veafSpawnCore.lua:794
  veafDcsSpawner.addGroup(_group({ category = "AIRPLANE" }))

  luaunit.assertEquals(submittedCategory(), Unit.Category.AIRPLANE)
end

function TestVeafDcsSpawnerAddGroup:test_airplane_spelled_PLANE()
  -- veafSpawnAircraft.lua:191 passes this spelling for the same thing. MiST mapped it; a port that
  -- only accepted the canonical name would break that site and say nothing.
  veafDcsSpawner.addGroup(_group({ category = "PLANE" }))

  luaunit.assertEquals(submittedCategory(), Unit.Category.AIRPLANE)
end

function TestVeafDcsSpawnerAddGroup:test_ship()
  veafDcsSpawner.addGroup(_group({ category = "SHIP" }))

  luaunit.assertEquals(submittedCategory(), Unit.Category.SHIP)
end

function TestVeafDcsSpawnerAddGroup:test_helicopter()
  -- Never a literal at a call site, but it arrives through the three sites that pass a group table
  -- built from a template.
  veafDcsSpawner.addGroup(_group({ category = "HELICOPTER" }))

  luaunit.assertEquals(submittedCategory(), Unit.Category.HELICOPTER)
end

function TestVeafDcsSpawnerAddGroup:test_the_ground_aliases_are_accepted()
  for _, spelling in ipairs({ "VEHICLE", "GROUND", "ground_unit" }) do
    dcs_mocks.reset()
    veafDcsSpawner.addGroup(_group({ category = spelling }))
    luaunit.assertEquals(submittedCategory(), Unit.Category.GROUND_UNIT, spelling .. " must resolve to ground")
  end
end

function TestVeafDcsSpawnerAddGroup:test_an_unknown_category_creates_nothing_and_says_so()
  -- MiST left the type nil and submitted the group anyway, so a typo produced a group DCS could not
  -- classify and nobody was told.
  luaunit.assertFalse(veafDcsSpawner.addGroup(_group({ category = "SUBMARINE" })))
  luaunit.assertEquals(#dcs_mocks.groupsAdded, 0)
end

-- What it fills in --------------------------------------------------------------------------------

function TestVeafDcsSpawnerAddGroup:test_ids_are_allocated()
  veafDcsSpawner.addGroup(_group())

  luaunit.assertNotNil(submittedGroup().groupId)
  luaunit.assertNotNil(submittedGroup().units[1].unitId)
  luaunit.assertTrue(submittedGroup().groupId >= veafMissionDb.FIRST_UNIT_ID)
end

function TestVeafDcsSpawnerAddGroup:test_given_ids_are_kept()
  veafDcsSpawner.addGroup(_group({ groupId = 11, units = { { type = "M-1 Abrams", x = 1, y = 2, unitId = 22 } } }))

  luaunit.assertEquals(submittedGroup().groupId, 11)
  luaunit.assertEquals(submittedGroup().units[1].unitId, 22)
end

function TestVeafDcsSpawnerAddGroup:test_a_unit_with_no_name_is_named_after_its_group()
  veafDcsSpawner.addGroup(_group({ name = "Convoy" }))

  luaunit.assertEquals(submittedGroup().units[1].name, "Convoy unit1")
end

function TestVeafDcsSpawnerAddGroup:test_groupName_is_accepted_as_the_name()
  veafDcsSpawner.addGroup(_group({ name = NONE, groupName = "from groupName" }))

  luaunit.assertEquals(submittedGroup().name, "from groupName")
end

function TestVeafDcsSpawnerAddGroup:test_skill_defaults_to_random()
  veafDcsSpawner.addGroup(_group())

  luaunit.assertEquals(submittedGroup().units[1].skill, "Random")
end

function TestVeafDcsSpawnerAddGroup:test_a_ground_unit_can_be_driven_by_a_player()
  veafDcsSpawner.addGroup(_group())

  luaunit.assertTrue(submittedGroup().units[1].playerCanDrive)
end

-- David, 2026-09-27: every spawned vehicle starts warm, so it shows on a targeting pod. `coldAtStart`
-- unticked is what gives a unit an infrared signature at mission start (DCS 2.8.4.39731 notes), and it
-- is what the editor writes for every ground unit — a table built by a script simply had no key.
function TestVeafDcsSpawnerAddGroup:test_a_ground_unit_starts_warm()
  veafDcsSpawner.addGroup(_group())

  luaunit.assertEquals(submittedGroup().units[1].coldAtStart, false)
end

function TestVeafDcsSpawnerAddGroup:test_a_ground_unit_the_mission_maker_made_cold_stays_cold()
  veafDcsSpawner.addGroup(_group({ units = { { type = "M-1 Abrams", x = 100, y = 200, coldAtStart = true } } }))

  luaunit.assertTrue(submittedGroup().units[1].coldAtStart)
end

function TestVeafDcsSpawnerAddGroup:test_an_aircraft_gets_no_coldAtStart()
  veafDcsSpawner.addGroup(_group({ category = "AIRPLANE", units = { { type = "F-16C_50", x = 100, y = 200 } } }))

  luaunit.assertNil(submittedGroup().units[1].coldAtStart)
end

function TestVeafDcsSpawnerAddGroup:test_startTime_is_rounded_into_start_time()
  veafDcsSpawner.addGroup(_group({ startTime = 12.7 }))

  luaunit.assertEquals(submittedGroup().start_time, 13)
end

function TestVeafDcsSpawnerAddGroup:test_start_time_defaults_to_zero()
  veafDcsSpawner.addGroup(_group())

  luaunit.assertEquals(submittedGroup().start_time, 0)
end

-- Aircraft ----------------------------------------------------------------------------------------

function TestVeafDcsSpawnerAddGroup:test_an_airplane_gets_its_cruise_defaults()
  veafDcsSpawner.addGroup(_group({ category = "AIRPLANE", units = { { type = "F-16C_50", x = 1, y = 2 } } }))

  luaunit.assertEquals(submittedGroup().units[1].speed, 150)
  luaunit.assertEquals(submittedGroup().units[1].alt, 2000)
  luaunit.assertEquals(submittedGroup().units[1].alt_type, "RADIO")
end

function TestVeafDcsSpawnerAddGroup:test_a_helicopter_gets_slower_and_lower_defaults()
  veafDcsSpawner.addGroup(_group({ category = "HELICOPTER", units = { { type = "UH-1H", x = 1, y = 2 } } }))

  luaunit.assertEquals(submittedGroup().units[1].speed, 60)
  luaunit.assertEquals(submittedGroup().units[1].alt, 500)
end

function TestVeafDcsSpawnerAddGroup:test_a_baro_altitude_is_left_alone()
  veafDcsSpawner.addGroup(_group({
    category = "AIRPLANE",
    units = { { type = "F-16C_50", x = 1, y = 2, alt = 9000, alt_type = "BARO" } },
  }))

  luaunit.assertEquals(submittedGroup().units[1].alt_type, "BARO", "a caller asking for barometric altitude means it")
  luaunit.assertEquals(submittedGroup().units[1].alt, 9000)
end

function TestVeafDcsSpawnerAddGroup:test_an_aircraft_with_no_route_gets_an_empty_one()
  -- Without it DCS sends the aircraft home the moment it spawns.
  veafDcsSpawner.addGroup(_group({ category = "AIRPLANE", units = { { type = "F-16C_50", x = 1, y = 2 } } }))

  luaunit.assertNotNil(submittedGroup().route)
  luaunit.assertNotNil(submittedGroup().route.points)
end

function TestVeafDcsSpawnerAddGroup:test_a_ground_group_with_no_route_gets_none_invented()
  veafDcsSpawner.addGroup(_group())

  luaunit.assertNil(submittedGroup().route)
end

function TestVeafDcsSpawnerAddGroup:test_a_bare_list_of_points_is_wrapped_into_a_route()
  veafDcsSpawner.addGroup(_group({ route = { { x = 1, y = 2 }, { x = 3, y = 4 } } }))

  luaunit.assertNotNil(submittedGroup().route.points)
  luaunit.assertEquals(#submittedGroup().route.points, 2)
end

-- The payload, which is why the snapshot carries it ------------------------------------------------

function TestVeafDcsSpawnerAddGroup:test_an_aircraft_without_a_payload_gets_the_editor_one()
  env.mission.coalition.blue.country = {
    [1] = {
      name = "USA",
      id = country.id.USA,
      plane = {
        group = { { name = "Template", groupId = 7, units = { { name = "Template-1", unitId = 3, payload = { fuel = 5000 } } } } },
      },
    },
  }
  veafMissionDb.buildSnapshot()

  veafDcsSpawner.addGroup(_group({
    category = "AIRPLANE",
    units = { { type = "F-16C_50", x = 1, y = 2, unitName = "Template-1" } },
  }))

  luaunit.assertNotNil(submittedGroup().units[1].payload, "the loadout must come from the mission")
  luaunit.assertEquals(submittedGroup().units[1].payload.fuel, 5000)
end

function TestVeafDcsSpawnerAddGroup:test_a_payload_that_was_given_is_kept()
  veafDcsSpawner.addGroup(_group({
    category = "AIRPLANE",
    units = { { type = "F-16C_50", x = 1, y = 2, payload = { fuel = 1 } } },
  }))

  luaunit.assertEquals(submittedGroup().units[1].payload.fuel, 1)
end

-- Tasks that name the ids just allocated -----------------------------------------------------------

function TestVeafDcsSpawnerAddGroup:test_an_eplrs_task_points_at_the_new_group_id()
  local group = _group({
    route = { points = { { task = { params = { tasks = { { params = { action = { id = "EPLRS", params = { groupId = 999 } } } } } } } } } },
  })

  veafDcsSpawner.addGroup(group)

  local action = submittedGroup().route.points[1].task.params.tasks[1].params.action
  luaunit.assertEquals(action.params.groupId, submittedGroup().groupId)
end

function TestVeafDcsSpawnerAddGroup:test_a_beacon_task_points_at_the_new_unit_id()
  local group = _group({
    route = {
      points = { { task = { params = { tasks = { { params = { action = { id = "ActivateBeacon", params = { unitId = 999 } } } } } } } } },
    },
  })

  veafDcsSpawner.addGroup(group)

  local action = submittedGroup().route.points[1].task.params.tasks[1].params.action
  luaunit.assertEquals(action.params.unitId, submittedGroup().units[1].unitId)
end

-- Refusals and hygiene -----------------------------------------------------------------------------

function TestVeafDcsSpawnerAddGroup:test_a_group_with_no_units_creates_nothing()
  luaunit.assertFalse(veafDcsSpawner.addGroup(_group({ units = {} })))
  luaunit.assertEquals(#dcs_mocks.groupsAdded, 0)
end

function TestVeafDcsSpawnerAddGroup:test_an_unknown_country_creates_nothing()
  luaunit.assertFalse(veafDcsSpawner.addGroup(_group({ country = "Atlantis" })))
end

function TestVeafDcsSpawnerAddGroup:test_nothing_at_all_is_survivable()
  luaunit.assertFalse(veafDcsSpawner.addGroup(nil))
end

function TestVeafDcsSpawnerAddGroup:test_the_bookkeeping_fields_are_stripped()
  -- DCS reads country and category from the call arguments and chokes on them in the table.
  veafDcsSpawner.addGroup(_group({ groupName = "x", startTime = 5 }))

  luaunit.assertNil(submittedGroup().category)
  luaunit.assertNil(submittedGroup().country)
  luaunit.assertNil(submittedGroup().groupName)
  luaunit.assertNil(submittedGroup().units[1].unitName)
end

function TestVeafDcsSpawnerAddGroup:test_the_caller_table_is_not_mutated()
  local original = _group()

  veafDcsSpawner.addGroup(original)

  luaunit.assertEquals(original.category, "GROUND_UNIT", "the caller keeps its own table")
  luaunit.assertNil(original.groupId)
end

-- ---------------------------------------------------------------------------
-- TestVeafDcsSpawnerTerrain
-- ---------------------------------------------------------------------------
-- `isTerrainValid` is what stops a ship spawning on a hill and a convoy in a lake: the teleport draws
-- up to a hundred random points and keeps the first this accepts.
TestVeafDcsSpawnerTerrain = {}

function TestVeafDcsSpawnerTerrain:setUp()
  dcs_mocks.reset()
  self._surface = land.getSurfaceType
end

function TestVeafDcsSpawnerTerrain:tearDown()
  land.getSurfaceType = self._surface
end

function TestVeafDcsSpawnerTerrain:_surfaceIs(name)
  land.getSurfaceType = function()
    return land.SurfaceType[name]
  end
end

function TestVeafDcsSpawnerTerrain:test_a_matching_surface_is_valid()
  self:_surfaceIs("LAND")

  luaunit.assertTrue(veafDcsSpawner.isTerrainValid({ x = 1, y = 2 }, { "LAND", "ROAD" }))
end

function TestVeafDcsSpawnerTerrain:test_a_surface_not_in_the_list_is_not()
  self:_surfaceIs("WATER")

  luaunit.assertFalse(veafDcsSpawner.isTerrainValid({ x = 1, y = 2 }, { "LAND", "ROAD" }))
end

function TestVeafDcsSpawnerTerrain:test_a_single_surface_name_is_accepted()
  self:_surfaceIs("WATER")

  luaunit.assertTrue(veafDcsSpawner.isTerrainValid({ x = 1, y = 2 }, "WATER"))
end

function TestVeafDcsSpawnerTerrain:test_the_name_is_matched_whatever_its_case()
  self:_surfaceIs("SHALLOW_WATER")

  luaunit.assertTrue(veafDcsSpawner.isTerrainValid({ x = 1, y = 2 }, { "shallow_water" }))
end

function TestVeafDcsSpawnerTerrain:test_a_vec3_is_read_with_z_as_the_easting()
  -- The trap this whole module is careful about: land.getSurfaceType wants a vec2 whose `y` is the
  -- easting, and a vec3 carries that in `z`. Reading `y` instead asks about a completely different
  -- place, and answers without complaining.
  local asked
  land.getSurfaceType = function(point)
    asked = point
    return land.SurfaceType.LAND
  end

  veafDcsSpawner.isTerrainValid({ x = 10, y = 9999, z = 20 }, { "LAND" })

  luaunit.assertEquals(asked.x, 10)
  luaunit.assertEquals(asked.y, 20, "the vec3's z is the easting, not its y")
end

function TestVeafDcsSpawnerTerrain:test_nonsense_is_not_valid_terrain()
  self:_surfaceIs("LAND")

  luaunit.assertFalse(veafDcsSpawner.isTerrainValid(nil, { "LAND" }))
  luaunit.assertFalse(veafDcsSpawner.isTerrainValid({ x = 1 }, { "LAND" }))
  luaunit.assertFalse(veafDcsSpawner.isTerrainValid({ x = 1, y = 2 }, nil))
end

-- CHORE-ONE-TERRAIN-CHECK — the whole truth table, since this predicate is the one the other five sites
-- were routed through. Twenty-five cells: every surface DCS can report against every surface a caller
-- can ask for. Sampling would leave room for a name that matches more than its own surface.
function TestVeafDcsSpawnerTerrain:test_each_surface_matches_its_own_name_and_no_other()
  local names = { "LAND", "SHALLOW_WATER", "WATER", "ROAD", "RUNWAY" }
  for _, actual in ipairs(names) do
    self:_surfaceIs(actual)
    for _, asked in ipairs(names) do
      luaunit.assertEquals(
        veafDcsSpawner.isTerrainValid({ x = 1, y = 2 }, { asked }),
        asked == actual,
        string.format("on %s, asked for %s", actual, asked)
      )
    end
  end
end

function TestVeafDcsSpawnerTerrain:test_a_ship_belongs_on_water()
  luaunit.assertEquals(veafDcsSpawner.terrainForCategory("ship"), { "SHALLOW_WATER", "WATER" })
end

function TestVeafDcsSpawnerTerrain:test_a_vehicle_may_stand_on_a_runway()
  -- Deliberate, and inherited: DCS reports a dam's surface as RUNWAY, so excluding it would refuse a
  -- convoy the crossing it was drawn to take.
  local surfaces = veafDcsSpawner.terrainForCategory("vehicle")

  luaunit.assertEquals(surfaces, { "LAND", "ROAD", "RUNWAY" })
end

function TestVeafDcsSpawnerTerrain:test_an_unknown_category_accepts_anything()
  luaunit.assertEquals(veafDcsSpawner.terrainForCategory("plane"), veafDcsSpawner.ANY_TERRAIN)
  luaunit.assertEquals(veafDcsSpawner.terrainForCategory(nil), veafDcsSpawner.ANY_TERRAIN)
end

-- ---------------------------------------------------------------------------
-- TestVeafDcsSpawnerCurrentGroupData
-- ---------------------------------------------------------------------------
-- The source the `teleport` verb reads: the group as it stands right now, rather than as the Mission
-- Editor drew it. Five of the thirteen teleport call sites ask for it.
TestVeafDcsSpawnerCurrentGroupData = {}

function TestVeafDcsSpawnerCurrentGroupData:setUp()
  dcs_mocks.reset()
end

--- An editor record for the group, so the fields the running world does not expose have somewhere to
--- come from — skill and payload above all.
function TestVeafDcsSpawnerCurrentGroupData:_editorGroup()
  env.mission.coalition.blue.country = {
    [1] = {
      name = "USA",
      id = country.id.USA,
      plane = {
        group = {
          {
            name = "Arco",
            groupId = 7,
            units = { { name = "Arco-1", unitId = 3, type = "KC-135", skill = "High", payload = { fuel = 90000 } } },
          },
        },
      },
    },
  }
  veafMissionDb.buildSnapshot()
end

--- A live group at a position, with a heading and a speed.
function TestVeafDcsSpawnerCurrentGroupData:_liveGroup(x, alt, z)
  -- The id matches the editor record's on purpose: this is the same unit, so its record still
  -- describes it. The tests below cover the case where it does not.
  dcs_mocks.addUnit("Arco-1", {
    _id = 3,
    getTypeName = function()
      return "KC-135"
    end,
    getPosition = function()
      return { p = { x = x, y = alt, z = z }, x = { x = 1, y = 0, z = 0 } }
    end,
    getVelocity = function()
      return { x = 100, y = 0, z = 0 }
    end,
  })
  dcs_mocks.addGroup("Arco", {
    _id = 99,
    getUnits = function()
      return { Unit.getByName("Arco-1") }
    end,
  })
end

function TestVeafDcsSpawnerCurrentGroupData:test_a_group_the_editor_never_placed_still_has_a_country()
  -- Found in game, not here (DCS-SESSION-TODO item 23): teleporting a CSAR downed pilot — a group
  -- CSAR had just created itself — failed with "country not found". A dynamic group has no editor
  -- record, so everything the snapshot would have supplied is missing, the country included, and
  -- `addGroup` refuses a group without one. MiST never met this: its database was refreshed every
  -- two seconds and held the dynamic groups too. DCS knows the answer, so ask the live unit.
  dcs_mocks.addUnit("Dynamic-1", {
    _id = 4242,
    getTypeName = function()
      return "Soldier M4"
    end,
    getCountry = function()
      return country.id.USA
    end,
    getPosition = function()
      return { p = { x = 10, y = 0, z = 20 } }
    end,
    getVelocity = function()
      return { x = 0, y = 0, z = 0 }
    end,
  })
  dcs_mocks.addGroup("Dynamic", {
    _id = 4241,
    getUnits = function()
      return { Unit.getByName("Dynamic-1") }
    end,
  })

  local data = veafDcsSpawner.getCurrentGroupData("Dynamic")

  luaunit.assertNotNil(data, "the group is alive, so there is data")
  luaunit.assertEquals(data.countryId, country.id.USA, "the country comes from the live unit")
end

--- FIX-SPAWN-ANCHOR-AND-STATIC-SHIPS ticket 02 — a **teleport** does not carry the editor's
--- cold-and-dark, where a clone and a respawn do.
---
--- MiST drew the line here: `getCurrentGroupData` forced `uncontrolled = false; hidden = false` for
--- every group it had not created itself, i.e. every Mission Editor group (mist.lua:1040).
--- FIX-TRIPACK-FIELD-REPORTS ticket 05 taught the record to carry both — right for the verbs that
--- rebuild a group from its editor definition — and this function starts from that record, so the
--- teleport inherited them silently. An aircraft parked cold and moved by `_move group` arrived
--- flyable up to 6.19.0 and arrived cold after it.
function TestVeafDcsSpawnerCurrentGroupData:test_a_teleport_does_not_carry_the_editors_uncontrolled()
  env.mission.coalition.blue.country = {
    [1] = {
      name = "USA",
      id = country.id.USA,
      plane = {
        group = {
          {
            name = "Arco",
            groupId = 7,
            uncontrolled = true,
            hidden = true,
            units = { { name = "Arco-1", unitId = 3, type = "KC-135", skill = "High" } },
          },
        },
      },
    },
  }
  veafMissionDb.buildSnapshot()
  self:_liveGroup(1, 2, 3)

  local data = veafDcsSpawner.getCurrentGroupData("Arco")

  luaunit.assertFalse(data.uncontrolled, "a teleported aircraft comes back flyable")
  luaunit.assertFalse(data.hidden, "and visible on the F10 map")
end

--- The static branch needed the same clearing, and did not have it. MiST applied its rule *before*
--- splitting group from static (mist.lua:1040, ahead of the `objType == "group"` test), so a
--- teleported static was covered too. Found by the review of #933: a static hidden in the editor and
--- moved by `_move` came back hidden, which is this ticket's own regression surviving for statics.
function TestVeafDcsSpawnerCurrentGroupData:test_a_teleported_static_comes_back_visible()
  env.mission.coalition.blue.country = {
    [1] = {
      name = "USA",
      id = country.id.USA,
      static = {
        group = {
          {
            name = "Bunker",
            groupId = 9,
            hidden = true,
            uncontrolled = true,
            units = { { name = "Bunker", unitId = 5, type = "Sandbag_06", category = "Fortifications", x = 0, y = 0 } },
          },
        },
      },
    },
  }
  veafMissionDb.buildSnapshot()

  -- The harness has no StaticObject registry, so the one live static is stood up here and taken back
  -- down after. `getPosition` is all this branch reads off it.
  local savedGetByName = StaticObject.getByName
  StaticObject.getByName = function(name)
    if name ~= "Bunker" then
      return nil
    end
    return {
      isExist = function()
        return true
      end,
      getPosition = function()
        return { p = { x = 10, y = 0, z = 20 } }
      end,
    }
  end

  local data = veafDcsSpawner.getCurrentGroupData("Bunker")
  StaticObject.getByName = savedGetByName

  luaunit.assertNotNil(data, "the static must be found")
  luaunit.assertFalse(data.hidden, "a teleported static comes back visible")
  luaunit.assertFalse(data.uncontrolled, "and controlled, as MiST left it")
end

--- FIX-STATIC-RESPAWN-BY-UNIT-NAME — reaching the record through the unit name must not rename the
--- object it describes. The record is the **group**'s, so it names `Bunker 02-4`, while the live
--- object — and every caller holding a reference to it — knows `Bunker 02-4-1`. Submitting the group
--- name would move the static *and* give it a new identity, which is worse than the refusal this
--- lookup replaced: `veafMove` and the combat zone both track their objects by that name.
function TestVeafDcsSpawnerCurrentGroupData:test_a_teleported_static_keeps_the_name_it_answers_to()
  env.mission.coalition.blue.country = {
    [1] = {
      name = "USA",
      id = country.id.USA,
      static = {
        group = {
          {
            name = "Bunker 02-4",
            groupId = 9,
            units = { { name = "Bunker 02-4-1", unitId = 5, type = "Sandbag_06", category = "Fortifications", x = 0, y = 0 } },
          },
        },
      },
    },
  }
  veafMissionDb.buildSnapshot()

  local savedGetByName = StaticObject.getByName
  StaticObject.getByName = function(name)
    if name ~= "Bunker 02-4-1" then
      return nil
    end
    return {
      isExist = function()
        return true
      end,
      getPosition = function()
        return { p = { x = 10, y = 0, z = 20 } }
      end,
    }
  end

  local data = veafDcsSpawner.getCurrentGroupData("Bunker 02-4-1")
  StaticObject.getByName = savedGetByName

  luaunit.assertNotNil(data, "the static must be found through its unit name")
  luaunit.assertEquals(data.name, "Bunker 02-4-1", "the teleport must not rename the object")
  luaunit.assertEquals(data.groupName, "Bunker 02-4-1")
end

function TestVeafDcsSpawnerCurrentGroupData:test_the_editors_country_is_not_overwritten()
  -- The live lookup is a fallback, not a replacement: an editor group keeps what the snapshot says.
  --
  -- The live unit is made to answer a *different* country on purpose. Asserting merely that some
  -- country field is set would pass against an implementation that overwrites the record — which is
  -- exactly what this test exists to forbid.
  self:_editorGroup()
  self:_liveGroup(1, 2, 3)
  Unit.getByName("Arco-1").getCountry = function()
    return country.id.RUSSIA
  end

  local data = veafDcsSpawner.getCurrentGroupData("Arco")

  luaunit.assertEquals(data.country, "USA", "the editor's country, not the live unit's")
  luaunit.assertEquals(data.countryId, country.id.USA, "and its id, not RUSSIA's from the live unit")
  luaunit.assertNotEquals(data.countryId, country.id.RUSSIA, "the fallback did not run over the record")
end

function TestVeafDcsSpawnerCurrentGroupData:test_the_live_position_wins_over_the_editor_one()
  self:_editorGroup()
  self:_liveGroup(5000, 7000, 6000)

  local data = veafDcsSpawner.getCurrentGroupData("Arco")

  luaunit.assertNotNil(data)
  luaunit.assertEquals(data.units[1].x, 5000)
  luaunit.assertEquals(data.units[1].y, 6000, "the live vec3's z is the record's y — the easting")
  luaunit.assertEquals(data.units[1].alt, 7000)
end

function TestVeafDcsSpawnerCurrentGroupData:test_the_live_group_id_is_used()
  self:_editorGroup()
  self:_liveGroup(1, 2, 3)

  luaunit.assertEquals(veafDcsSpawner.getCurrentGroupData("Arco").groupId, 99, "DCS's id, not the editor's 7")
end

function TestVeafDcsSpawnerCurrentGroupData:test_what_the_world_does_not_expose_survives_from_the_editor()
  -- The whole reason this starts from the record rather than from the live group.
  self:_editorGroup()
  self:_liveGroup(1, 2, 3)

  local unit = veafDcsSpawner.getCurrentGroupData("Arco").units[1]

  luaunit.assertEquals(unit.skill, "High")
  luaunit.assertNotNil(unit.payload)
  luaunit.assertEquals(unit.payload.fuel, 90000)
end

function TestVeafDcsSpawnerCurrentGroupData:test_the_speed_comes_from_the_velocity()
  self:_editorGroup()
  self:_liveGroup(1, 2, 3)

  luaunit.assertAlmostEquals(veafDcsSpawner.getCurrentGroupData("Arco").units[1].speed, 100, 0.001)
end

function TestVeafDcsSpawnerCurrentGroupData:test_a_group_that_is_not_alive_returns_nil()
  self:_editorGroup()

  luaunit.assertNil(veafDcsSpawner.getCurrentGroupData("Arco"), "the editor knowing it is not enough")
end

function TestVeafDcsSpawnerCurrentGroupData:test_an_unknown_name_returns_nil()
  luaunit.assertNil(veafDcsSpawner.getCurrentGroupData("Nobody"))
end

-- Both of these come from the Sourcery review of PR #841, and one of them was a real defect.

function TestVeafDcsSpawnerCurrentGroupData:test_a_category_never_comes_back_as_a_number()
  -- Group.Category and Unit.Category do not number the same things the same way, so a category left
  -- as a number is read against the wrong table further down: an airplane comes back a helicopter.
  -- That is the shape of #299.
  self:_editorGroup()
  self:_liveGroup(1, 2, 3)
  dcs_mocks.addGroup("Arco", {
    _id = 99,
    getCategory = function()
      return Group.Category.AIRPLANE
    end,
    getUnits = function()
      return { Unit.getByName("Arco-1") }
    end,
  })

  local category = veafDcsSpawner.getCurrentGroupData("Arco").category

  luaunit.assertEquals(type(category), "string", "a bare number would be read against Unit.Category")
  luaunit.assertEquals(category, "plane")
end

function TestVeafDcsSpawnerCurrentGroupData:test_every_group_category_has_an_editor_word()
  for name, id in pairs(Group.Category) do
    if name ~= "TRAIN" then
      luaunit.assertNotNil(
        veafDcsSpawner.EDITOR_CATEGORY_BY_GROUP_CATEGORY[id],
        name .. " must convert to a name the spawn chain understands"
      )
    end
  end
end

function TestVeafDcsSpawnerCurrentGroupData:test_a_replaced_unit_does_not_inherit_the_old_loadout()
  -- The defect the review caught: reusing the editor record on the name alone. A unit dynamically
  -- respawned under a known name but of another type would take the old payload, skill and callsign.
  self:_editorGroup()
  dcs_mocks.addUnit("Arco-1", {
    _id = 4242,
    getTypeName = function()
      return "F-16C_50" -- the record says KC-135
    end,
    getPosition = function()
      return { p = { x = 1, y = 2, z = 3 }, x = { x = 1, y = 0, z = 0 } }
    end,
    getVelocity = function()
      return { x = 0, y = 0, z = 0 }
    end,
  })
  dcs_mocks.addGroup("Arco", {
    _id = 99,
    getUnits = function()
      return { Unit.getByName("Arco-1") }
    end,
  })

  local unit = veafDcsSpawner.getCurrentGroupData("Arco").units[1]

  luaunit.assertEquals(unit.type, "F-16C_50", "the live type wins")
  luaunit.assertNil(unit.payload, "a KC-135 loadout must not follow the name onto an F-16")
  luaunit.assertNil(unit.skill)
end

function TestVeafDcsSpawnerCurrentGroupData:test_a_unit_whose_id_moved_does_not_inherit_either()
  self:_editorGroup()
  dcs_mocks.addUnit("Arco-1", {
    _id = 5555, -- the record says 3
    getTypeName = function()
      return "KC-135"
    end,
    getPosition = function()
      return { p = { x = 1, y = 2, z = 3 }, x = { x = 1, y = 0, z = 0 } }
    end,
    getVelocity = function()
      return { x = 0, y = 0, z = 0 }
    end,
  })
  dcs_mocks.addGroup("Arco", {
    _id = 99,
    getUnits = function()
      return { Unit.getByName("Arco-1") }
    end,
  })

  luaunit.assertNil(veafDcsSpawner.getCurrentGroupData("Arco").units[1].payload)
end

-- ---------------------------------------------------------------------------
-- TestVeafGroupSpawnChain
-- ---------------------------------------------------------------------------
-- Replaces `mist.teleportToPoint`, whose interface was a table called `vars` carrying a string called
-- `action`. That string chose between three verbs and an unnamed boolean chose a fourth; a misspelling
-- fell through to "teleport" and a misspelled key did nothing at all.
TestVeafGroupSpawnChain = {}

function TestVeafGroupSpawnChain:setUp()
  dcs_mocks.reset()
  land.getHeight = function()
    return 0
  end
  land.getSurfaceType = function()
    return land.SurfaceType.LAND
  end
  env.mission.coalition.blue.country = {
    [1] = {
      name = "USA",
      id = country.id.USA,
      vehicle = {
        group = {
          {
            name = "Convoy",
            groupId = 7,
            units = { { name = "Convoy-1", unitId = 3, type = "M-1 Abrams", x = 1000, y = 2000, skill = "High" } },
          },
        },
      },
    },
  }
  veafMissionDb.buildSnapshot()
end

local function spawned()
  local entries = dcs_mocks.groupsAdded
  return entries[#entries] and entries[#entries].group
end

-- The verbs -----------------------------------------------------------------------------------

function TestVeafGroupSpawnChain:test_a_clone_creates_a_group()
  local result = VeafGroupSpawn:new():forGroup("Convoy"):at({ x = 5000, y = 0, z = 6000 }):clone()

  luaunit.assertNotNil(result)
  luaunit.assertEquals(#dcs_mocks.groupsAdded, 1)
end

function TestVeafGroupSpawnChain:test_a_clone_asks_for_new_ids()
  -- A new identity is the whole difference between cloning and respawning.
  VeafGroupSpawn:new():forGroup("Convoy"):at({ x = 5000, y = 0, z = 6000 }):clone()

  luaunit.assertNotEquals(spawned().groupId, 7, "the editor's group id must not be reused")
  luaunit.assertNotEquals(spawned().units[1].unitId, 3)
end

function TestVeafGroupSpawnChain:test_a_respawn_keeps_the_editor_identity()
  VeafGroupSpawn:new():forGroup("Convoy"):at({ x = 5000, y = 0, z = 6000 }):respawn()

  luaunit.assertEquals(spawned().groupId, 7)
  luaunit.assertEquals(spawned().units[1].unitId, 3)
end

-- The editor's COLD AT START travels through the mission record, or the warm default of `addGroup`
-- overrides the mission maker's choice on every respawn.
function TestVeafGroupSpawnChain:test_a_respawn_keeps_the_editor_cold_at_start()
  env.mission.coalition.blue.country[1].vehicle.group[1].units[1].coldAtStart = true
  veafMissionDb.buildSnapshot()

  VeafGroupSpawn:new():forGroup("Convoy"):at({ x = 5000, y = 0, z = 6000 }):respawn()

  luaunit.assertTrue(spawned().units[1].coldAtStart)
end

-- FIX-CAMPAIGN-SIXTH-SERVER-FLIGHT ticket 05: the campaign's AWACS bought back after a loss answered nothing, every
-- call failing in DCS's speech with "Callname -1 not found for AWACS Magic-1": the mission record carried no callsign,
-- so the respawn submitted none. A western aircraft's callsign is a table, an eastern one's a number.
function TestVeafGroupSpawnChain:test_a_respawn_keeps_the_editor_callsign()
  local magic = { [1] = 1, [2] = 1, [3] = 1, name = "Magic11" }
  env.mission.coalition.blue.country[1].plane = {
    group = {
      {
        name = "AWACS Magic",
        groupId = 8,
        units = { { name = "AWACS Magic-1", unitId = 4, type = "E-3A", x = 1000, y = 2000, alt = 9000, callsign = magic } },
      },
    },
  }
  env.mission.coalition.blue.country[1].vehicle.group[1].units[1].callsign = 101
  veafMissionDb.buildSnapshot()

  VeafGroupSpawn:new():forGroup("AWACS Magic"):respawn()
  luaunit.assertEquals(spawned().units[1].callsign, magic)

  VeafGroupSpawn:new():forGroup("Convoy"):respawn()
  luaunit.assertEquals(spawned().units[1].callsign, 101)
end

function TestVeafGroupSpawnChain:test_a_respawn_of_an_editor_unit_left_warm_is_warm()
  VeafGroupSpawn:new():forGroup("Convoy"):at({ x = 5000, y = 0, z = 6000 }):respawn()

  luaunit.assertEquals(spawned().units[1].coldAtStart, false)
end

-- A new identity includes a new name ------------------------------------------------------------
-- `mist.dynAdd` invented a fresh name for a clone whose name was already taken. The port kept the
-- name unless none was supplied at all, so every clone of a live group was a homonym: `Group.getByName`
-- can only answer one of them, and both callers (`veafQraCore`, `veafAirWaves`) track their groups
-- *by* that name.

local function spawnedNames()
  local names = {}
  for _, entry in ipairs(dcs_mocks.groupsAdded) do
    names[#names + 1] = entry.group and entry.group.name
  end
  return names
end

function TestVeafGroupSpawnChain:test_cloning_a_live_group_does_not_reuse_its_name()
  VeafGroupSpawn:new():forGroup("Convoy"):at({ x = 5000, y = 0, z = 6000 }):clone()

  luaunit.assertNotEquals(spawned().name, "Convoy", "the editor group still exists under that name")
end

function TestVeafGroupSpawnChain:test_three_clones_get_three_distinct_names()
  -- The measured defect: three calls, three groups, one name.
  for _ = 1, 3 do
    VeafGroupSpawn:new():forGroup("Convoy"):at({ x = 5000, y = 0, z = 6000 }):clone()
  end

  local names = spawnedNames()
  luaunit.assertEquals(#names, 3)
  local seen = {}
  for _, name in ipairs(names) do
    luaunit.assertNil(seen[name], string.format("name [%s] handed out twice", tostring(name)))
    seen[name] = true
  end
end

function TestVeafGroupSpawnChain:test_a_renamed_clone_renames_its_units_too()
  -- Unit names collided as well; DCS is no happier about two "Convoy-1" than about two "Convoy".
  VeafGroupSpawn:new():forGroup("Convoy"):at({ x = 5000, y = 0, z = 6000 }):clone()

  luaunit.assertNotEquals(spawned().units[1].name, "Convoy-1")
  luaunit.assertStrContains(spawned().units[1].name, spawned().name, "a unit is named after its group")
end

function TestVeafGroupSpawnChain:test_the_registry_learns_the_name_a_clone_took()
  -- `takeSpawnedName` had no caller anywhere: the registry was released but never taken, so the
  -- check only ever saw the editor's names and two clones could still collide with each other.
  VeafGroupSpawn:new():forGroup("Convoy"):at({ x = 5000, y = 0, z = 6000 }):clone()

  luaunit.assertTrue(veaf.isNameTaken(spawned().name), "the name a clone took is now taken")
end

function TestVeafGroupSpawnChain:test_a_spawn_that_never_happened_reserves_nothing()
  -- The name is registered where the group reaches DCS, not where the name is chosen: everything in
  -- between can still refuse it. Reserving earlier left a name held forever by a group that was
  -- never created, and the next clone stepped over it. Found by review on #848.
  land.getSurfaceType = function()
    return land.SurfaceType.WATER
  end

  local result = VeafGroupSpawn:new():forGroup("Convoy"):at({ x = 5000, y = 0, z = 6000 }):clone()

  luaunit.assertFalse(result, "a ground group cannot spawn on water")
  luaunit.assertEquals(#dcs_mocks.groupsAdded, 0)
  luaunit.assertFalse(veaf.isNameTaken("Convoy #2"), "the name it would have taken is still free")
end

function TestVeafGroupSpawnChain:test_the_registry_records_the_name_dcs_was_given()
  -- `buildCloneData` chooses a name, and a caller may replace it before submitting. Registering the
  -- chosen one would block a name nothing uses and leave the real one unprotected. Found by review on
  -- #848. (`veafCombatMission` was that caller; it names its clone up front now, because renaming a
  -- group after building leaves its units named after the discarded name — FIX-CLONE-KEEPS-UNIT-NAMES.)
  local data = VeafGroupSpawn:new():forGroup("Convoy"):at({ x = 5000, y = 0, z = 6000 }):buildCloneData()
  luaunit.assertNotNil(data)
  local chosen = data.name
  data.groupName = "Convoy #0001"

  veafDcsSpawner.addGroup(data)

  luaunit.assertEquals(spawned().name, "Convoy #0001")
  luaunit.assertTrue(veaf.isNameTaken("Convoy #0001"), "what DCS was given is what is recorded")
  luaunit.assertFalse(veaf.isNameTaken(chosen), "the name the caller discarded is not held")
end

function TestVeafGroupSpawnChain:test_an_explicit_name_is_used_when_it_is_free()
  VeafGroupSpawn:new():forGroup("Convoy"):named("Convoy Bravo"):at({ x = 5000, y = 0, z = 6000 }):clone()

  luaunit.assertEquals(spawned().name, "Convoy Bravo")
end

function TestVeafGroupSpawnChain:test_an_explicit_name_that_is_taken_does_not_create_a_homonym()
  -- Asking for a name that exists is the ambiguous case. Refusing to rename would hand DCS two
  -- groups called the same thing, which is the defect this fixes -- so the request loses, loudly.
  VeafGroupSpawn:new():forGroup("Convoy"):named("Convoy"):at({ x = 5000, y = 0, z = 6000 }):clone()

  luaunit.assertNotEquals(spawned().name, "Convoy")
end

function TestVeafGroupSpawnChain:test_a_respawn_keeps_its_name()
  -- A respawn reuses an identity rather than creating one: renaming it would break every caller
  -- that looks the group up afterwards.
  VeafGroupSpawn:new():forGroup("Convoy"):at({ x = 5000, y = 0, z = 6000 }):respawn()

  luaunit.assertEquals(spawned().name, "Convoy")
end

function TestVeafGroupSpawnChain:test_a_teleport_keeps_its_name()
  -- A teleport reads the *runtime* group rather than the editor record, so it is driven here the
  -- way veafMove drives it: with the definition supplied. It moves a group that already exists,
  -- which is precisely why renaming it would be wrong.
  VeafGroupSpawn:new()
    :forGroup("Convoy")
    :withGroupData({
      country = "USA",
      category = "GROUND_UNIT",
      name = "Convoy",
      units = { { type = "Hummer", x = 1, y = 2 } },
    })
    :at({ x = 5000, y = 0, z = 6000 })
    :teleport()

  luaunit.assertEquals(spawned().name, "Convoy")
end

--- FIX-DCS-CHECKS-2026-12-07 ticket 03: a teleported aircraft keeps the heading it had, unless told
--- otherwise. A tanker moved to fly west kept flying north-east, turned about, and reached its tasks
--- waypoint two and a half minutes later instead of one.
function TestVeafGroupSpawnChain:test_a_teleport_can_face_a_new_heading()
  VeafGroupSpawn:new()
    :forGroup("Arco")
    :withGroupData({
      country = "USA",
      category = "AIRPLANE",
      name = "Arco",
      units = { { type = "KC-135", x = 1, y = 2, heading = 0.85 }, { type = "KC-135", x = 3, y = 4, heading = 0.85 } },
    })
    :at({ x = 5000, y = 6000, z = 6000 })
    :facing(4.71)
    :teleport()

  for _, unit in ipairs(spawned().units) do
    luaunit.assertEquals(unit.heading, 4.71)
  end
end

function TestVeafGroupSpawnChain:test_a_teleport_keeps_its_heading_by_default()
  VeafGroupSpawn:new()
    :forGroup("Arco")
    :withGroupData({
      country = "USA",
      category = "AIRPLANE",
      name = "Arco",
      units = { { type = "KC-135", x = 1, y = 2, heading = 0.85 } },
    })
    :at({ x = 5000, y = 6000, z = 6000 })
    :teleport()

  luaunit.assertEquals(spawned().units[1].heading, 0.85)
end

function TestVeafGroupSpawnChain:test_building_only_creates_nothing()
  -- Replaces MiST's unnamed second argument. All three sites that passed it were cloning.
  local data = VeafGroupSpawn:new():forGroup("Convoy"):at({ x = 5000, y = 0, z = 6000 }):buildCloneData()

  luaunit.assertNotNil(data, "the data still comes back")
  luaunit.assertEquals(#dcs_mocks.groupsAdded, 0, "but nothing was created")
end

function TestVeafGroupSpawnChain:test_an_unfinished_chain_creates_nothing()
  -- MiST fell through to "tele" when the action was unrecognised. Here the verb is the method, so
  -- there is no unrecognised action to fall through from.
  VeafGroupSpawn:new():forGroup("Convoy"):at({ x = 1, y = 0, z = 2 })

  luaunit.assertEquals(#dcs_mocks.groupsAdded, 0)
end

function TestVeafGroupSpawnChain:test_a_verb_cannot_be_misspelled_into_silence()
  -- The property the chain buys: a wrong verb is a nil method call, not a silent default.
  luaunit.assertNil(VeafGroupSpawn.clown)
  luaunit.assertNotNil(VeafGroupSpawn.clone)
end

-- Placement -----------------------------------------------------------------------------------

function TestVeafGroupSpawnChain:test_the_group_lands_at_the_point_asked_for()
  dcs_mocks.setRandomSequence({ 0 }) -- a zero draw puts the origin exactly on the point

  VeafGroupSpawn:new():forGroup("Convoy"):at({ x = 5000, y = 0, z = 6000 }):withRadius(100):respawn()

  luaunit.assertEquals(spawned().units[1].x, 5000)
  luaunit.assertEquals(spawned().units[1].y, 6000, "the point's z is the unit's y — the easting")
end

function TestVeafGroupSpawnChain:test_the_whole_group_keeps_its_formation()
  -- One offset for everyone: the draw places unit 1 and the others follow, or a convoy would arrive
  -- as a heap.
  env.mission.coalition.blue.country[1].vehicle.group[1].units[2] =
    { name = "Convoy-2", unitId = 4, type = "M-1 Abrams", x = 1050, y = 2000 }
  veafMissionDb.buildSnapshot()
  dcs_mocks.setRandomSequence({ 0 })

  VeafGroupSpawn:new():forGroup("Convoy"):at({ x = 5000, y = 0, z = 6000 }):withRadius(100):respawn()

  local units = spawned().units
  luaunit.assertEquals(units[2].x - units[1].x, 50, "the 50 m spacing must survive the move")
end

function TestVeafGroupSpawnChain:test_terrain_the_group_cannot_use_is_refused()
  -- A convoy on water: a hundred draws, none valid, and nothing is created rather than a group
  -- dropped in a lake.
  land.getSurfaceType = function()
    return land.SurfaceType.WATER
  end

  local result = VeafGroupSpawn:new():forGroup("Convoy"):at({ x = 5000, y = 0, z = 6000 }):withRadius(500):respawn()

  luaunit.assertFalse(result)
  luaunit.assertEquals(#dcs_mocks.groupsAdded, 0)
end

--- FIX-ZERO-RADIUS-REFUSES-DECLARED-POSITION — measured in DCS on GermanyCW-v6, 2026-09-25:
--- `combatZone_ConvoiA24` stopped spawning entirely. Its convoy sits on a bridge, and DCS answers
--- `WATER` for the surface under a bridge; the zone had run the whole scenery search itself, kept
--- the declared position as rule 3 requires, and this draw then vetoed it. The group was lost.
---
--- `honouringDeclaredPosition` is the caller saying it owns the placement. There is nothing left to
--- draw at radius 0 — the hundred attempts all weigh the same spot — so the check can only agree or
--- kill the spawn, and killing editor content is what rule 3 of David's arbitration (2026-08-27,
--- `.backlog/FIX-PLACEMENT-IGNORES-SCENERY/PRD.md`) forbids: nobody is in the room to read a refusal.
function TestVeafGroupSpawnChain:test_a_declared_position_is_kept_on_terrain_the_group_cannot_use()
  land.getSurfaceType = function()
    return land.SurfaceType.WATER
  end

  local result = VeafGroupSpawn:new():forGroup("Convoy"):at({ x = 5000, y = 0, z = 6000 }):honouringDeclaredPosition():respawn()

  luaunit.assertIsTable(result, "the caller settled the position, so the spawn must go through")
  luaunit.assertEquals(#dcs_mocks.groupsAdded, 1)
  luaunit.assertEquals(spawned().units[1].x, 5000, "the declared northing, untouched")
  luaunit.assertEquals(spawned().units[1].y, 6000, "the declared easting, untouched")
end

--- The other half of rule 3, and the reason the exemption above is opt-in rather than "radius is 0":
--- zero is this builder's default, so every caller that never states a radius would have been
--- exempted with it — `veafSpawn.teleport` among them, which is a marker command with a user
--- standing there to read `spawn.cannot_teleport`. A command still refuses.
function TestVeafGroupSpawnChain:test_a_caller_that_did_not_ask_still_refuses_at_radius_zero()
  land.getSurfaceType = function()
    return land.SurfaceType.WATER
  end

  local result = VeafGroupSpawn:new():forGroup("Convoy"):at({ x = 5000, y = 0, z = 6000 }):respawn()

  luaunit.assertFalse(result, "a teleport onto a lake is still refused")
  luaunit.assertEquals(#dcs_mocks.groupsAdded, 0)
end

--- And a caller that grants a radius has not settled anything: a radius is a licence to move, so the
--- scenery awareness PR #1002 added still applies and an impossible circle is still refused.
function TestVeafGroupSpawnChain:test_a_radius_beats_the_declared_position_exemption()
  land.getSurfaceType = function()
    return land.SurfaceType.WATER
  end

  local result =
    VeafGroupSpawn:new():forGroup("Convoy"):at({ x = 5000, y = 0, z = 6000 }):honouringDeclaredPosition():withRadius(500):respawn()

  luaunit.assertFalse(result)
  luaunit.assertEquals(#dcs_mocks.groupsAdded, 0)
end

--- FIX-TRIPACK-FIELD-REPORTS ticket 03 — the refusal used to name only the radius and the group,
--- which is what made this defect take Tripack's mission file to diagnose instead of the log alone.
function TestVeafGroupSpawnChain:test_the_refusal_names_category_surfaces_point_and_actual_surface()
  land.getSurfaceType = function()
    return land.SurfaceType.WATER
  end
  local logger = veaf.loggers.get(veafDcsSpawner.Id)
  local savedError = logger.error
  local captured
  logger.error = function(_self, text, ...)
    captured = { text, ... }
  end

  VeafGroupSpawn:new():forGroup("Convoy"):at({ x = 5000, y = 0, z = 6000 }):withRadius(500):respawn()

  logger.error = savedError
  luaunit.assertNotNil(captured, "the refusal must be logged")
  local message = string.format(veaf.safeUnpack(captured))
  luaunit.assertStrContains(message, "vehicle", false, "the resolved category")
  luaunit.assertStrContains(message, "LAND", false, "an accepted surface")
  luaunit.assertStrContains(message, "WATER", false, "the surface DCS actually reported")
end

function TestVeafGroupSpawnChain:test_any_terrain_skips_the_check()
  -- What veafMove uses for a dynamically spawned AFAC.
  land.getSurfaceType = function()
    return land.SurfaceType.WATER
  end

  local result = VeafGroupSpawn:new():forGroup("Convoy"):at({ x = 5000, y = 0, z = 6000 }):withRadius(500):onAnyTerrain():respawn()

  luaunit.assertNotNil(result)
  luaunit.assertEquals(#dcs_mocks.groupsAdded, 1)
end

function TestVeafGroupSpawnChain:test_an_explicit_terrain_list_overrides_the_category_one()
  land.getSurfaceType = function()
    return land.SurfaceType.WATER
  end

  local result = VeafGroupSpawn:new():forGroup("Convoy"):at({ x = 5000, y = 0, z = 6000 }):withRadius(500):onTerrain({ "WATER" }):respawn()

  luaunit.assertNotNil(result, "a caller naming its surfaces means it")
end

-- Naming and renaming -----------------------------------------------------------------------------

function TestVeafGroupSpawnChain:test_a_new_name_is_used()
  VeafGroupSpawn:new():forGroup("Convoy"):named("Convoy #0001"):at({ x = 1, y = 0, z = 2 }):respawn()

  luaunit.assertEquals(spawned().name, "Convoy #0001")
end

function TestVeafGroupSpawnChain:test_units_can_be_renamed_after_their_group()
  VeafGroupSpawn:new():forGroup("Convoy"):named("Alpha"):at({ x = 1, y = 0, z = 2 }):renamingUnitsSequentially():respawn()

  luaunit.assertStrContains(spawned().units[1].name, "Alpha")
end

function TestVeafGroupSpawnChain:test_renaming_is_off_unless_asked()
  VeafGroupSpawn:new():forGroup("Convoy"):at({ x = 1, y = 0, z = 2 }):respawn()

  luaunit.assertEquals(spawned().units[1].name, "Convoy-1")
end

function TestVeafGroupSpawnChain:test_renaming_can_be_declined_explicitly()
  -- veafCombatZone passes a boolean through, so false has to mean false.
  VeafGroupSpawn:new():forGroup("Convoy"):at({ x = 1, y = 0, z = 2 }):renamingUnitsSequentially(false):respawn()

  luaunit.assertEquals(spawned().units[1].name, "Convoy-1")
end

-- A clone always renames its units -----------------------------------------------------------------
-- FIX-CLONE-KEEPS-UNIT-NAMES. The unit rename used to hang off `renamed`, which is true only when the
-- group name was already taken. A caller that allocates its own unique name -- `veafSpawn-f15-fox1
-- #0001`, `#0002`, ... -- makes `isNameTaken` answer no, so its units kept the template's names. The
-- second `-cap f15` then submitted units DCS already knew, and DCS removed the first ones: a teleport,
-- which is exactly what was reported in game.

--- Every unit name handed to DCS so far, in submission order.
local function spawnedUnitNames()
  local names = {}
  for _, entry in ipairs(dcs_mocks.groupsAdded) do
    for _, unit in ipairs(entry.group and entry.group.units or {}) do
      names[#names + 1] = unit.name
    end
  end
  return names
end

--- Fails when one unit name was submitted twice, which is what makes DCS drop the earlier group.
local function assertNoHomonymUnits(names)
  local seen = {}
  for _, name in ipairs(names) do
    luaunit.assertNil(seen[name], string.format("unit name [%s] was submitted twice", tostring(name)))
    seen[name] = true
  end
end

--- Give the editor group a second unit, so a multi-unit template is covered too.
local function addSecondUnitToConvoy()
  env.mission.coalition.blue.country[1].vehicle.group[1].units[2] =
    { name = "Convoy-2", unitId = 4, type = "M-1 Abrams", x = 1050, y = 2000 }
  veafMissionDb.buildSnapshot()
end

function TestVeafGroupSpawnChain:test_the_same_template_cloned_twice_under_caller_names_keeps_both_groups()
  -- The measured defect, at the level the spawner sees it: two clones, two names chosen by the
  -- caller, and the very same unit handed to DCS twice.
  VeafGroupSpawn:new():forGroup("Convoy"):named("Convoy #0001"):at({ x = 5000, y = 0, z = 6000 }):clone()
  VeafGroupSpawn:new():forGroup("Convoy"):named("Convoy #0002"):at({ x = 5000, y = 0, z = 6000 }):clone()

  luaunit.assertEquals(#dcs_mocks.groupsAdded, 2, "both clones must reach DCS")
  luaunit.assertEquals(dcs_mocks.groupsAdded[1].group.name, "Convoy #0001")
  luaunit.assertEquals(dcs_mocks.groupsAdded[2].group.name, "Convoy #0002")
  assertNoHomonymUnits(spawnedUnitNames())
end

function TestVeafGroupSpawnChain:test_a_clone_that_names_itself_still_renames_its_units()
  -- A free group name is not a reason to keep the template's unit names: the clone is a new
  -- identity either way.
  VeafGroupSpawn:new():forGroup("Convoy"):named("Convoy Bravo"):at({ x = 5000, y = 0, z = 6000 }):clone()

  luaunit.assertNotEquals(spawned().units[1].name, "Convoy-1", "the template's unit name must not be reused")
  luaunit.assertStrContains(spawned().units[1].name, "Convoy Bravo", "a unit is named after its group")
end

function TestVeafGroupSpawnChain:test_every_unit_of_a_named_clone_is_renamed()
  addSecondUnitToConvoy()

  VeafGroupSpawn:new():forGroup("Convoy"):named("Convoy Bravo"):at({ x = 5000, y = 0, z = 6000 }):clone()

  luaunit.assertEquals(spawned().units[1].name, "Convoy Bravo-1")
  luaunit.assertEquals(spawned().units[2].name, "Convoy Bravo-2", "the second unit is not a special case")
end

function TestVeafGroupSpawnChain:test_the_fallback_path_still_renames_units()
  -- The callers that supply no name at all (veafAirWaves, veafQraCore) reach the rename through the
  -- group name being taken. The fix must not replace that branch with another one.
  VeafGroupSpawn:new():forGroup("Convoy"):at({ x = 5000, y = 0, z = 6000 }):clone()
  VeafGroupSpawn:new():forGroup("Convoy"):at({ x = 5000, y = 0, z = 6000 }):clone()

  luaunit.assertEquals(#dcs_mocks.groupsAdded, 2)
  assertNoHomonymUnits(spawnedUnitNames())
  luaunit.assertStrContains(dcs_mocks.groupsAdded[1].group.units[1].name, dcs_mocks.groupsAdded[1].group.name)
  luaunit.assertStrContains(dcs_mocks.groupsAdded[2].group.units[1].name, dcs_mocks.groupsAdded[2].group.name)
end

function TestVeafGroupSpawnChain:test_a_clone_uses_the_editor_shape_for_its_unit_names()
  -- Two shapes exist on purpose: `<group>-<n>` is the Mission Editor's own, and it is the one a
  -- clone uses because the `#` form would read `Convoy #2 #1` and tell nobody anything.
  VeafGroupSpawn:new():forGroup("Convoy"):named("Convoy Bravo"):at({ x = 5000, y = 0, z = 6000 }):clone()

  luaunit.assertEquals(spawned().units[1].name, "Convoy Bravo-1")
end

function TestVeafGroupSpawnChain:test_a_clone_that_asks_for_the_hash_shape_still_gets_it()
  -- ...and `renamingUnitsSequentially` keeps its own meaning, which veafCombatZone relies on.
  VeafGroupSpawn:new():forGroup("Convoy"):named("Convoy Bravo"):at({ x = 5000, y = 0, z = 6000 }):renamingUnitsSequentially():clone()

  luaunit.assertEquals(spawned().units[1].name, "Convoy Bravo #1")
end

function TestVeafGroupSpawnChain:test_a_respawn_still_keeps_its_unit_names()
  -- A respawn reuses an identity rather than creating one, so nothing about it may be renamed.
  VeafGroupSpawn:new():forGroup("Convoy"):named("Convoy #0001"):at({ x = 5000, y = 0, z = 6000 }):respawn()

  luaunit.assertEquals(spawned().units[1].name, "Convoy-1")
end

-- Routes ---------------------------------------------------------------------------------------

function TestVeafGroupSpawnChain:test_a_route_that_was_given_is_used()
  VeafGroupSpawn:new():forGroup("Convoy"):at({ x = 1, y = 0, z = 2 }):withRoute({ { x = 9, y = 9 } }):respawn()

  luaunit.assertNotNil(spawned().route)
  luaunit.assertEquals(#spawned().route.points, 1)
end

function TestVeafGroupSpawnChain:test_a_whole_route_table_is_not_wrapped_twice()
  -- FEAT-AIRCRAFT-ROLES: the CAP and AFAC builders hand over `{ points = … }`, and DCS received
  -- `route.points.points` — no waypoint at all — for every `-cap` and `-afac` since #842.
  VeafGroupSpawn:new()
    :forGroup("Convoy")
    :at({ x = 1, y = 0, z = 2 })
    :withRoute({ points = { { x = 9, y = 9 }, { x = 8, y = 8 } } })
    :respawn()

  luaunit.assertEquals(#spawned().route.points, 2)
  luaunit.assertEquals(spawned().route.points[1].x, 9)
  luaunit.assertNil(spawned().route.points.points)
end

function TestVeafGroupSpawnChain:test_the_first_waypoint_follows_the_group_when_asked()
  -- FIX-COMBATZONE-SPAWN-ROUTE-OFFSET: without this a displaced group drove back to a waypoint 1
  -- still at its editor position.
  dcs_mocks.setRandomSequence({ 0 })

  VeafGroupSpawn:new()
    :forGroup("Convoy")
    :at({ x = 5000, y = 0, z = 6000 })
    :withRoute({ { x = 1000, y = 2000 } })
    :offsettingFirstWaypoint()
    :respawn()

  luaunit.assertEquals(spawned().route.points[1].x, 5000, "waypoint 1 moved with the group")
end

function TestVeafGroupSpawnChain:test_the_first_waypoint_stays_put_by_default()
  dcs_mocks.setRandomSequence({ 0 })

  VeafGroupSpawn:new():forGroup("Convoy"):at({ x = 5000, y = 0, z = 6000 }):withRoute({ { x = 1000, y = 2000 } }):respawn()

  luaunit.assertEquals(spawned().route.points[1].x, 1000)
end

-- Sources ---------------------------------------------------------------------------------------

function TestVeafGroupSpawnChain:test_a_caller_may_supply_the_group_definition()
  -- veafMove does this for a dynamically spawned AFAC, which is not in the mission at all.
  local result = VeafGroupSpawn:new()
    :forGroup("NotInTheMission")
    :withGroupData({
      country = "USA",
      category = "GROUND_UNIT",
      name = "AFAC",
      units = { { type = "Hummer", x = 1, y = 2 } },
    })
    :at({ x = 10, y = 0, z = 20 })
    :teleport()

  luaunit.assertNotNil(result)
  luaunit.assertEquals(spawned().name, "AFAC")
end

function TestVeafGroupSpawnChain:test_an_unknown_group_creates_nothing()
  luaunit.assertFalse(VeafGroupSpawn:new():forGroup("Nobody"):at({ x = 1, y = 0, z = 2 }):respawn())
  luaunit.assertEquals(#dcs_mocks.groupsAdded, 0)
end

function TestVeafGroupSpawnChain:test_a_chain_with_no_group_at_all_creates_nothing()
  luaunit.assertFalse(VeafGroupSpawn:new():at({ x = 1, y = 0, z = 2 }):respawn())
end

function TestVeafGroupSpawnChain:test_a_group_with_no_units_creates_nothing()
  env.mission.coalition.blue.country[1].vehicle.group[1].units = {}
  veafMissionDb.buildSnapshot()

  luaunit.assertFalse(VeafGroupSpawn:new():forGroup("Convoy"):at({ x = 1, y = 0, z = 2 }):respawn())
end

function TestVeafGroupSpawnChain:test_a_unit_with_no_position_creates_nothing()
  -- MiST raised an arithmetic error on nil here, and in DCS a raised error stops the whole script.
  -- Refusing says the same thing about the group and leaves the mission running.
  env.mission.coalition.blue.country[1].vehicle.group[1].units[1].x = nil
  veafMissionDb.buildSnapshot()

  luaunit.assertFalse(VeafGroupSpawn:new():forGroup("Convoy"):at({ x = 1, y = 0, z = 2 }):respawn())
  luaunit.assertEquals(#dcs_mocks.groupsAdded, 0)
end

-- ---------------------------------------------------------------------------
-- TestVeafGroupSpawnFieldForwarding
-- ---------------------------------------------------------------------------
-- FIX-TRIPACK-FIELD-REPORTS ticket 05 — the group-level fields a clone or respawn must carry
-- through to `coalition.addGroup`, asserted on **the wiring**: what the spawn actually submits,
-- not that some helper along the way was called. Reproduces Tripack's QRA report: a pre-placed
-- `CAP_AL_MINHAD-1`-style group carries `task = 'CAP'`, and the clone used to submit none of it.
-- ---------------------------------------------------------------------------
TestVeafGroupSpawnFieldForwarding = {}

function TestVeafGroupSpawnFieldForwarding:setUp()
  dcs_mocks.reset()
  land.getHeight = function()
    return 0
  end
  land.getSurfaceType = function()
    return land.SurfaceType.LAND
  end
  env.mission.coalition.blue.country = {
    [1] = {
      name = "USA",
      id = country.id.USA,
      plane = {
        group = {
          {
            name = "CAP_AL_MINHAD-1",
            groupId = 42,
            task = "CAP",
            taskSelected = true,
            uncontrolled = false,
            frequency = 251.5,
            modulation = 0,
            communication = true,
            radioSet = true,
            hidden = true,
            units = { { name = "CAP_AL_MINHAD-1-1", unitId = 4, type = "F-15C", x = 1000, y = 2000, alt = 3000 } },
          },
        },
      },
    },
  }
  veafMissionDb.buildSnapshot()
end

local function lastSpawned()
  local entries = dcs_mocks.groupsAdded
  return entries[#entries] and entries[#entries].group
end

function TestVeafGroupSpawnFieldForwarding:test_a_clone_submits_the_editors_task()
  VeafGroupSpawn:new():forGroup("CAP_AL_MINHAD-1"):at({ x = 5000, y = 0, z = 6000 }):clone()
  luaunit.assertEquals(lastSpawned().task, "CAP")
  luaunit.assertTrue(lastSpawned().taskSelected)
end

function TestVeafGroupSpawnFieldForwarding:test_a_clone_submits_the_radio_fields()
  VeafGroupSpawn:new():forGroup("CAP_AL_MINHAD-1"):at({ x = 5000, y = 0, z = 6000 }):clone()
  luaunit.assertEquals(lastSpawned().frequency, 251.5)
  luaunit.assertEquals(lastSpawned().modulation, 0)
  luaunit.assertTrue(lastSpawned().communication)
  luaunit.assertTrue(lastSpawned().radioSet)
end

function TestVeafGroupSpawnFieldForwarding:test_a_clone_submits_uncontrolled()
  VeafGroupSpawn:new():forGroup("CAP_AL_MINHAD-1"):at({ x = 5000, y = 0, z = 6000 }):clone()
  luaunit.assertFalse(lastSpawned().uncontrolled)
end

--- The regression named explicitly in the ticket: the editor hid this group, so a scrambled QRA
--- flight must not become visible on the F10 map just because it was cloned.
function TestVeafGroupSpawnFieldForwarding:test_a_clone_keeps_the_editors_hidden_flag()
  VeafGroupSpawn:new():forGroup("CAP_AL_MINHAD-1"):at({ x = 5000, y = 0, z = 6000 }):clone()
  luaunit.assertTrue(lastSpawned().hidden, "the editor hid this group; the clone must stay hidden")
end

--- The other half of FIX-SPAWN-ANCHOR-AND-STATIC-SHIPS ticket 02: only the **teleport** drops these,
--- so a clone must still carry an editor `uncontrolled = true`. Asserted through the verb — the first
--- version of this test read the record instead and would have survived clearing the field in every
--- verb, which is exactly what it existed to forbid (review of #933).
function TestVeafGroupSpawnFieldForwarding:test_a_clone_carries_an_uncontrolled_editor_group()
  local record = veafMissionDb.getGroupRecord("CAP_AL_MINHAD-1")
  record.uncontrolled = true

  VeafGroupSpawn:new():forGroup("CAP_AL_MINHAD-1"):at({ x = 5000, y = 0, z = 6000 }):clone()

  luaunit.assertTrue(lastSpawned().uncontrolled, "a clone reproduces what the editor set")
end

--- A group with no editor record at all (no `forGroup`, built inline) keeps `addGroup`'s own
--- default: hidden must fall back to false, not be forced true by this fix.
function TestVeafGroupSpawnFieldForwarding:test_a_group_with_no_editor_record_keeps_addgroups_default()
  local result = VeafGroupSpawn:new()
    :withGroupData({
      name = "Inline",
      country = "USA",
      category = "vehicle",
      units = { { type = "M-1 Abrams", x = 1, y = 2 } },
    })
    :at({ x = 10, y = 0, z = 20 })
    :teleport()

  luaunit.assertNotNil(result)
  luaunit.assertFalse(lastSpawned().hidden)
end

-- ---------------------------------------------------------------------------
-- TestVeafStaticRespawnByUnitName
-- ---------------------------------------------------------------------------
-- FIX-STATIC-RESPAWN-BY-UNIT-NAME ticket 01 — a static answers at runtime to the name of its unit,
-- and a combat zone records that name. The respawn looked it up as a group name, found nothing and
-- logged `no group data`; the deactivation that preceded it had already destroyed the object, since
-- `StaticObject.getByName` does take the unit name. Twelve such lines in the log attached to #953,
-- for five of the eight neutral statics of that mission — the three others are named the other way.
-- ---------------------------------------------------------------------------
TestVeafStaticRespawnByUnitName = {}

function TestVeafStaticRespawnByUnitName:setUp()
  dcs_mocks.reset()
  land.getHeight = function()
    return 0
  end
  land.getSurfaceType = function()
    return land.SurfaceType.LAND
  end
  env.mission.coalition.neutrals = {
    country = {
      [1] = {
        name = "Insurgents",
        id = country.id.INSURGENTS,
        static = {
          group = {
            -- The copy: the editor appends `-1` to the unit of a duplicated static.
            {
              name = "Sandbag 02-4",
              groupId = 31,
              hidden = true,
              hiddenOnMFD = true,
              hiddenOnPlanner = true,
              units = { { name = "Sandbag 02-4-1", unitId = 311, type = "Sandbox", x = 7100, y = 8100 } },
            },
            -- The original: unit and group share a name, which is the half that always worked.
            {
              name = "Sandbag 06-1",
              groupId = 30,
              hidden = true,
              hiddenOnMFD = true,
              hiddenOnPlanner = true,
              units = { { name = "Sandbag 06-1", unitId = 301, type = "Sandbox", x = 7000, y = 8000 } },
            },
          },
        },
      },
    },
  }
  veafMissionDb.buildSnapshot()
end

local function lastStatic()
  local entries = dcs_mocks.staticsAdded
  return entries[#entries] and entries[#entries].object
end

function TestVeafStaticRespawnByUnitName:test_a_static_respawns_from_its_unit_name()
  local result = VeafGroupSpawn:new():forGroup("Sandbag 02-4-1"):at({ x = 7100, y = 0, z = 8100 }):respawn()

  luaunit.assertNotNil(result)
  luaunit.assertEquals(#dcs_mocks.staticsAdded, 1, "the object the zone destroyed has to come back")
end

function TestVeafStaticRespawnByUnitName:test_a_static_named_like_its_group_still_respawns()
  local result = VeafGroupSpawn:new():forGroup("Sandbag 06-1"):at({ x = 7000, y = 0, z = 8000 }):respawn()

  luaunit.assertNotNil(result)
  luaunit.assertEquals(#dcs_mocks.staticsAdded, 1)
end

--- The hide flags travel with it: a sandbag the mission maker hid must not reappear on the F10 map,
--- on a datalink display, or in the planner because a combat zone put it back.
function TestVeafStaticRespawnByUnitName:test_a_respawned_static_keeps_the_editors_hide_flags()
  VeafGroupSpawn:new():forGroup("Sandbag 02-4-1"):at({ x = 7100, y = 0, z = 8100 }):respawn()

  luaunit.assertTrue(lastStatic().hidden)
  luaunit.assertTrue(lastStatic().hiddenOnMFD)
  luaunit.assertTrue(lastStatic().hiddenOnPlanner)
end

--- Ticket 02, through the group verb rather than the record: the editor sets the three together.
function TestVeafStaticRespawnByUnitName:test_a_cloned_group_keeps_the_two_other_hide_flags()
  env.mission.coalition.blue.country[1].plane = {
    group = {
      {
        name = "CAP_FUJAIRAH-1",
        groupId = 43,
        hidden = true,
        hiddenOnMFD = true,
        hiddenOnPlanner = true,
        units = { { name = "CAP_FUJAIRAH-1-1", unitId = 5, type = "F-15C", x = 1000, y = 2000, alt = 3000 } },
      },
    },
  }
  veafMissionDb.buildSnapshot()

  VeafGroupSpawn:new():forGroup("CAP_FUJAIRAH-1"):at({ x = 5000, y = 0, z = 6000 }):clone()

  local entries = dcs_mocks.groupsAdded
  local spawned = entries[#entries] and entries[#entries].group
  luaunit.assertTrue(spawned.hiddenOnMFD)
  luaunit.assertTrue(spawned.hiddenOnPlanner)
end

--- An unknown name still creates nothing: the fallback widens *how* a name is resolved, not *what*
--- a missing group means.
function TestVeafStaticRespawnByUnitName:test_an_unknown_name_still_creates_nothing()
  luaunit.assertFalse(VeafGroupSpawn:new():forGroup("Sandbag 99-9"):at({ x = 1, y = 0, z = 2 }):respawn())
  luaunit.assertEquals(#dcs_mocks.staticsAdded, 0)
end

os.exit(luaunit.LuaUnit.run())
