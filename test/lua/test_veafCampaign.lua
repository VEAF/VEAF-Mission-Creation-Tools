--- Tests for veafCampaign.lua — a campaign flown mission after mission (FEAT-MULTI-MISSION-CAMPAIGN).
local _base = debug.getinfo(1, "S").source:match("^@(.+)[\\/]") or "."
luaunit = dofile(_base .. "/luaunit.lua")
dofile(_base .. "/dcs_mocks.lua")
local src = _base .. "/../../src/scripts/veaf"
dofile(src .. "/veaf.lua")
dofile(src .. "/veafI18n.lua")
dofile(src .. "/veafScheduler.lua")
dofile(src .. "/veafMath.lua")
dofile(src .. "/veafGeo.lua")
dofile(src .. "/veafMissionDb.lua")
dofile(src .. "/veafDcsSpawner.lua")
dofile(src .. "/dcsUnits.lua")
dofile(src .. "/veafUnits.lua")
dofile(src .. "/veafCasMission.lua")
dofile(src .. "/veafEventHandler.lua")
dofile(src .. "/veafRadio.lua")
dofile(src .. "/veafLive.lua")
dofile(src .. "/veafCampaign.lua")

-- ---------------------------------------------------------------------------
-- Helpers
-- ---------------------------------------------------------------------------

--- A placed unit as veafCasMission's generators hand it back.
local function placed(typeName, x, z)
  return { typeName = typeName, spawnPoint = { x = x, y = 0, z = z }, hdg = 0.5 }
end

--- A zone entry of the data table, owned by `owner`, with nothing drawn yet.
local function zoneEntry(name, owner, extra)
  local entry = {
    name = name,
    x = 1000,
    z = 2000,
    owner = owner,
    size = { size = 2, defense = 1, armor = 1, long_range_sam = false },
  }
  for key, value in pairs(extra or {}) do
    entry[key] = value
  end
  return entry
end

--- A recorded garrison: one group of three units.
local function recordedGarrison(name)
  return {
    {
      name = name .. " garrison",
      units = {
        { type = "T-72B", x = 10, z = 20, heading = 1, alive = true },
        { type = "BMP-2", x = 11, z = 21, heading = 2, alive = true },
        { type = "Ural-375", x = 12, z = 22, heading = 3, alive = true },
      },
    },
  }
end

--- The units submitted to DCS, by group name.
local function submitted()
  local byGroup = {}
  for _, call in ipairs(dcs_mocks.groupsAdded) do
    byGroup[call.group.name] = call.group.units
  end
  return byGroup
end

local function deadEvent(unitName)
  return { initiator = { unitName = unitName } }
end

--- Common set-up: a clean mock world, and the CAS generators replaced by spies.
local function setUpSuite(self)
  dcs_mocks.reset()
  local this = self
  self.saved = {
    composeGarrison = veafCampaign.composeGarrison,
    generateLongRange = veafCasMission.generateLongRangeAirDefenseGroup,
    generateMediumRange = veafCasMission.generateMediumRangeAirDefenseGroup,
    placeGroup = veafCasMission.placeGroup,
    findGroup = veafUnits.findGroup,
    callbacks = veafEventHandler.callbacks,
    fileSystem = veafCampaign.fileSystem,
    textToAll = trigger.action.textToAll,
    lineToAll = trigger.action.lineToAll,
    language = veaf.config.language,
    surface = land.getSurfaceType,
  }
  veafEventHandler.callbacks = {}
  self.texts, self.lines = {}, {}
  trigger.action.textToAll = function(side, id, point, color, fill, size, readOnly, text)
    table.insert(this.texts, { id = id, text = text })
  end
  trigger.action.lineToAll = function(side, id, from, to)
    table.insert(this.lines, { id = id, from = from, to = to })
  end
  self.casCalls = {}
  veafCampaign.composeGarrison = function(name, center, radius, size, side)
    table.insert(
      this.casCalls,
      { name = name, size = size.size, defense = size.defense, armor = size.armor, side = side, pointDefense = size.point_defense }
    )
    return { placed("T-72B", 1, 2), placed("BMP-2", 3, 4) }
  end
  veafCampaign.data = nil
end

local function tearDownSuite(self)
  veafCampaign.composeGarrison = self.saved.composeGarrison
  veafCasMission.generateLongRangeAirDefenseGroup = self.saved.generateLongRange
  veafCasMission.generateMediumRangeAirDefenseGroup = self.saved.generateMediumRange
  veafCasMission.placeGroup = self.saved.placeGroup
  veafUnits.findGroup = self.saved.findGroup
  veafEventHandler.callbacks = self.saved.callbacks
  veafCampaign.fileSystem = self.saved.fileSystem
  trigger.action.textToAll = self.saved.textToAll
  trigger.action.lineToAll = self.saved.lineToAll
  veaf.config.language = self.saved.language
  land.getSurfaceType = self.saved.surface
  veafCampaign.data = nil
  veafCampaign.stateUnwritableReported = nil
end

--- The airfield's concrete, as DCS reports it: `RUNWAY` west of x = 50 (runways, taxiways, aprons alike).
local function concreteWestOf50()
  land.getSurfaceType = function(vec2)
    return vec2.x < 50 and land.SurfaceType.RUNWAY or land.SurfaceType.LAND
  end
end

-- ---------------------------------------------------------------------------
-- TestVeafCampaignWithoutData
-- ---------------------------------------------------------------------------
TestVeafCampaignWithoutData = { setUp = setUpSuite, tearDown = tearDownSuite }

function TestVeafCampaignWithoutData:test_a_mission_without_campaign_data_does_nothing()
  luaunit.assertFalse(veafCampaign.initialize())
  luaunit.assertEquals(#dcs_mocks.groupsAdded, 0)
  luaunit.assertEquals(#veafEventHandler.callbacks, 0)
end

-- ---------------------------------------------------------------------------
-- TestVeafCampaignDraw
-- ---------------------------------------------------------------------------
TestVeafCampaignDraw = { setUp = setUpSuite, tearDown = tearDownSuite }

function TestVeafCampaignDraw:test_a_zone_with_no_recorded_garrison_draws_one_from_its_size_class()
  veafCampaign.data = { zones = { zoneEntry("Senaki", "red") } }
  veafCampaign.initialize()
  luaunit.assertEquals(#self.casCalls, 1)
  local call = self.casCalls[1]
  luaunit.assertEquals({ call.size, call.defense, call.armor, call.side }, { 2, 1, 1, coalition.side.RED })
end

-- FEAT-CAMPAIGN-REX-FEEDBACK-2026-12-12 03: Rex found no Tor M2 nor Pantsir at the front; the outposts drew none
function TestVeafCampaignDraw:test_a_red_garrison_asks_for_one_point_defence_launcher_a_blue_one_for_none()
  veafCampaign.data = { zones = { zoneEntry("Senaki", "red"), zoneEntry("Kobuleti", "blue") } }
  veafCampaign.initialize()
  local byName = {}
  for _, call in ipairs(self.casCalls) do
    byName[call.name] = call.pointDefense
  end
  luaunit.assertEquals(byName["Senaki garrison"], 1)
  luaunit.assertEquals(byName["Kobuleti garrison"], 0)
end

function TestVeafCampaignDraw:test_the_campaign_sets_the_point_defence_of_each_side()
  veafCampaign.data = {
    zones = { zoneEntry("Senaki", "red"), zoneEntry("Kobuleti", "blue") },
    dynamic = { garrison = { point_defense = { red = 2 } } },
  }
  veafCampaign.initialize()
  luaunit.assertEquals(self.casCalls[1].pointDefense, 2)
  -- a side the campaign leaves out keeps its default, a number and not the default table
  luaunit.assertEquals(self.casCalls[2].pointDefense, 0)
end

function TestVeafCampaignDraw:test_a_token_garrison_gets_no_point_defence()
  veafCampaign.data = { zones = { zoneEntry("Senaki", "red") } }
  veafCampaign.initialize()
  self.casCalls = {}
  veafCampaign.zones["Senaki"]:drawGarrison({ armor = 0, infantry = 0 })
  luaunit.assertEquals(self.casCalls[1].pointDefense, 0)
end

function TestVeafCampaignDraw:test_the_zone_s_size_class_is_left_as_it_was()
  veafCampaign.data = { zones = { zoneEntry("Senaki", "red") } }
  veafCampaign.initialize()
  luaunit.assertNil(veafCampaign.data.zones[1].size.point_defense)
end

function TestVeafCampaignDraw:test_the_drawn_garrison_is_recorded_in_the_data_table()
  veafCampaign.data = { zones = { zoneEntry("Senaki", "red") } }
  veafCampaign.initialize()
  local garrison = veafCampaign.data.zones[1].garrison
  luaunit.assertEquals(#garrison, 1)
  luaunit.assertEquals(garrison[1].name, "Senaki garrison")
  luaunit.assertEquals(garrison[1].units[1], { type = "T-72B", x = 1, z = 2, heading = 0.5, alive = true })
  luaunit.assertEquals(garrison[1].units[2].type, "BMP-2")
end

function TestVeafCampaignDraw:test_a_draw_that_places_nothing_is_left_for_the_next_mission()
  veafCampaign.composeGarrison = function()
    return {}
  end
  veafCampaign.data = { zones = { zoneEntry("Senaki", "red") } }
  veafCampaign.initialize()
  -- an empty record would hold the zone for ever: never redrawn, never neutral
  luaunit.assertNil(veafCampaign.data.zones[1].garrison)
  luaunit.assertEquals(veafCampaign.data.zones[1].owner, "red")
  luaunit.assertEquals(#dcs_mocks.groupsAdded, 0)
end

function TestVeafCampaignDraw:test_no_drawn_unit_stands_on_the_airfields_concrete()
  -- FIX-CAMPAIGN-MISSION-1-FINDINGS ticket 03: a Patriot on Batumi's runway, armour on Senaki's
  concreteWestOf50()
  veafCampaign.composeGarrison = function()
    return { placed("T-72B", 10, 2), placed("BMP-2", 60, 4) }
  end
  veafCampaign.data = { zones = { zoneEntry("Senaki", "red") } }
  veafCampaign.initialize()
  local units = veafCampaign.data.zones[1].garrison[1].units
  luaunit.assertEquals(#units, 1)
  luaunit.assertEquals(units[1].type, "BMP-2")
end

-- FIX-CAMPAIGN-SECOND-SERVER-FLIGHT 07: "un véhicule sur un bâtiment à Alep", 2026-11-17
function TestVeafCampaignDraw:test_no_drawn_unit_stands_on_a_building()
  local asked = {}
  veafGrass = {
    isSpotOccupied = function(position, clearance)
      table.insert(asked, { position.x, position.y, clearance })
      return position.x > 50, "a house"
    end,
  }
  veafCampaign.composeGarrison = function()
    return { placed("T-72B", 10, 2), placed("BMP-2", 60, 4) }
  end
  veafCampaign.data = { zones = { zoneEntry("Senaki", "red") } }
  veafCampaign.initialize()
  veafGrass = nil
  local units = veafCampaign.data.zones[1].garrison[1].units
  luaunit.assertEquals(#units, 1)
  luaunit.assertEquals(units[1].type, "T-72B")
  -- a mission-table position: y is the easting, the spawn point's z
  luaunit.assertEquals(asked[1], { 10, 2, veafCampaign.GARRISON_BUILDING_CLEARANCE })
end

function TestVeafCampaignDraw:test_a_zone_with_a_recorded_garrison_does_not_draw_again()
  veafCampaign.data = { zones = { zoneEntry("Senaki", "red", { garrison = recordedGarrison("Senaki") }) } }
  veafCampaign.initialize()
  luaunit.assertEquals(#self.casCalls, 0)
end

function TestVeafCampaignDraw:test_a_zone_is_placed_on_its_airbase_or_at_its_coordinates()
  local savedAirbase, savedLLtoLO = Airbase.getByName, coord.LLtoLO
  Airbase.getByName = function(name)
    if name == "Senaki-Kolkhi" then
      return {
        getPoint = function()
          return { x = 100, y = 7, z = 200 }
        end,
      }
    end
    return nil
  end
  coord.LLtoLO = function(lat, lon)
    return { x = lat * 1000, y = 0, z = lon * 1000 }
  end
  local senaki = { name = "Senaki", airbase = "Senaki-Kolkhi", owner = "neutral" }
  local depot = { name = "Depot", lat = 43, lon = 40, owner = "neutral" }
  local lost = { name = "Lost", airbase = "Atlantis", owner = "red", size = { size = 1, defense = 0, armor = 0 } }
  veafCampaign.data = { zones = { senaki, depot, lost } }
  veafCampaign.initialize()
  Airbase.getByName, coord.LLtoLO = savedAirbase, savedLLtoLO
  luaunit.assertEquals({ senaki.x, senaki.z }, { 100, 200 })
  luaunit.assertEquals({ depot.x, depot.z }, { 43000, 40000 })
  -- a zone that cannot be placed is neither drawn nor garrisoned, and keeps its record in the state
  luaunit.assertFalse(veafCampaign.zones["Lost"].placed)
  luaunit.assertEquals(#self.casCalls, 0)
  luaunit.assertEquals(#dcs_mocks.circlesDrawn, 2)
  luaunit.assertEquals(veafCampaign.stateTable().zones.Lost.owner, "red")
  veafCampaign.beat()
end

function TestVeafCampaignDraw:test_the_starting_garrisons_of_mission_one_cost_nothing()
  local reserve = { armor = 5, air_defense = 0, transport = 0 }
  veafCampaign.data = { mission = 1, sides = { red = { reserve = reserve } }, zones = { zoneEntry("Senaki", "red") } }
  veafCampaign.initialize()
  luaunit.assertEquals(reserve.armor, 5)
end

function TestVeafCampaignDraw:test_a_zone_taken_between_missions_draws_from_the_reserve_at_the_next_start()
  local reserve = { armor = 5, air_defense = 0, transport = 0 }
  veafCampaign.data = { mission = 3, sides = { red = { reserve = reserve } }, zones = { zoneEntry("Senaki", "red") } }
  veafCampaign.initialize()
  luaunit.assertEquals(reserve.armor, 3)
end

function TestVeafCampaignDraw:test_a_unit_type_falls_in_one_reserve_category()
  luaunit.assertEquals(veafCampaign.reserveCategory("T-72B"), "armor")
  luaunit.assertEquals(veafCampaign.reserveCategory("Osa 9A33 ln"), "air_defense")
  luaunit.assertEquals(veafCampaign.reserveCategory("Ural-375"), "transport")
  luaunit.assertEquals(veafCampaign.reserveCategory("Some mod"), "armor")
end

function TestVeafCampaignDraw:test_the_owner_side_is_used_for_a_blue_zone()
  veafCampaign.data = { zones = { zoneEntry("Kobuleti", "blue") } }
  veafCampaign.initialize()
  luaunit.assertEquals(self.casCalls[1].side, coalition.side.BLUE)
end

function TestVeafCampaignDraw:test_a_neutral_zone_draws_nothing_and_spawns_nothing()
  veafCampaign.data = { zones = { zoneEntry("Poti", "neutral") } }
  veafCampaign.initialize()
  luaunit.assertEquals(#self.casCalls, 0)
  luaunit.assertEquals(#dcs_mocks.groupsAdded, 0)
end

function TestVeafCampaignDraw:test_a_size_class_with_a_long_range_sam_adds_a_battery_of_its_own()
  veafCasMission.generateLongRangeAirDefenseGroup = function(name, side)
    return { units = { { "S-300PS 40B6M tr" } }, groupName = name }
  end
  veafCasMission.placeGroup = function(definition, position, spacing, result)
    table.insert(result, placed("S-300PS 40B6M tr", 5, 6))
    return result
  end
  local entry = zoneEntry("Senaki", "red")
  entry.size.long_range_sam = true
  veafCampaign.data = { zones = { entry } }
  veafCampaign.initialize()
  local garrison = veafCampaign.data.zones[1].garrison
  luaunit.assertEquals(#garrison, 2)
  luaunit.assertEquals(garrison[2].name, "Senaki long-range SAM")
  luaunit.assertEquals(garrison[2].units[1].type, "S-300PS 40B6M tr")
end

-- FEAT-CAMPAIGN-AIR-DEFENCE-VARIETY 02: a medium-range battery of its own, named as the long-range one is
function TestVeafCampaignDraw:test_a_zone_with_a_medium_range_sam_adds_a_battery_of_its_own()
  local asked = {}
  veafCasMission.generateMediumRangeAirDefenseGroup = function(name, side)
    table.insert(asked, { name, side })
    return { units = { { "SA-11 Buk LN 9A310M1" } }, groupName = name }
  end
  veafCasMission.placeGroup = function(definition, position, spacing, result)
    table.insert(result, placed(definition.units[1][1] or "Infantry AK", 5, 6))
    return result
  end
  local entry = zoneEntry("Senaki", "red")
  entry.size.medium_range_sam = true
  veafCampaign.data = { zones = { entry } }
  veafCampaign.initialize()
  local garrison = veafCampaign.data.zones[1].garrison
  luaunit.assertEquals(asked, { { "Senaki medium-range SAM", coalition.side.RED } })
  luaunit.assertEquals(garrison[#garrison].name, "Senaki medium-range SAM")
  luaunit.assertEquals(garrison[#garrison].units[1].type, "SA-11 Buk LN 9A310M1")
end

function TestVeafCampaignDraw:test_an_explicit_garrison_list_replaces_the_draw()
  local definitions = {}
  veafUnits.findGroup = function(name)
    if name == "hq7" then
      return { units = { { "HQ-7_LN_SP" } }, groupName = "hq7" }
    end
    return nil
  end
  veafCasMission.placeGroup = function(definition, position, spacing, result)
    table.insert(definitions, definition)
    for _, unit in ipairs(definition.units) do
      table.insert(result, placed(unit[1], 7, 8))
    end
    return result
  end
  veafCampaign.data = { zones = { zoneEntry("Gudauta depot", "red", { garrison_list = { "hq7", "sa8", "T-72B" } }) } }
  veafCampaign.initialize()
  luaunit.assertEquals(#self.casCalls, 0)
  -- the group alias is a group of its own, the unit alias and the DCS type are gathered in another
  luaunit.assertEquals(#definitions, 2)
  local types = {}
  for _, unit in ipairs(veafCampaign.data.zones[1].garrison[1].units) do
    table.insert(types, unit.type)
  end
  luaunit.assertEquals(types, { "HQ-7_LN_SP", "sa8", "T-72B" })
end

-- ---------------------------------------------------------------------------
-- TestVeafCampaignSamGroup — a SAM of separate pieces in a group of its own (FEAT-CAMPAIGN-SKYNET 02)
-- ---------------------------------------------------------------------------
TestVeafCampaignSamGroup = { setUp = setUpSuite, tearDown = tearDownSuite }

--- A blue level-5 garrison's units, as `generateAirDefenseGroup-BLUE-5` and an armour platoon give them.
local function hawkGarrison()
  return {
    placed("M-1 Abrams", 1, 2),
    placed("Hawk sr", 3, 4),
    placed("Gepard", 5, 6),
    placed("Hawk tr", 7, 8),
    placed("Hawk ln", 9, 10),
    placed("M1097 Avenger", 11, 12),
    placed("Hawk pcp", 13, 14),
    placed("Hawk ln", 15, 16),
  }
end

local function typesOf(group)
  local types = {}
  for _, unit in ipairs(group.units) do
    table.insert(types, unit.type)
  end
  return types
end

--- A recorded garrison group, from a list of types.
local function recordedGroup(name, types)
  local group = { name = name, units = {} }
  for index, typeName in ipairs(types) do
    table.insert(group.units, { type = typeName, x = index, z = index, heading = 0, alive = true })
  end
  return group
end

function TestVeafCampaignSamGroup:test_the_pieces_of_a_sam_are_told_from_its_self_contained_vehicles()
  for _, typeName in ipairs({ "Hawk ln", "Hawk sr", "Hawk tr", "Hawk pcp", "Hawk cwar", "Kub 2P25 ln", "NASAMS_LN_C" }) do
    luaunit.assertTrue(veafCampaign.isSamPiece(typeName), typeName)
  end
  for _, typeName in ipairs({ "Gepard", "M1097 Avenger", "Roland ADS", "Tor 9A331", "2S6 Tunguska", "Strela-10M3", "Vulcan", "M-1 Abrams" }) do
    luaunit.assertFalse(veafCampaign.isSamPiece(typeName), typeName)
  end
end

function TestVeafCampaignSamGroup:test_a_fresh_garrison_puts_its_hawk_in_a_group_of_its_own()
  veafCampaign.composeGarrison = function()
    return hawkGarrison()
  end
  veafCampaign.data = { zones = { zoneEntry("Hatay", "blue") } }
  veafCampaign.initialize()
  local garrison = veafCampaign.data.zones[1].garrison
  luaunit.assertEquals(#garrison, 2)
  luaunit.assertEquals(garrison[1].name, "Hatay garrison")
  luaunit.assertEquals(typesOf(garrison[1]), { "M-1 Abrams", "Gepard", "M1097 Avenger" })
  luaunit.assertEquals(garrison[2].name, "Hatay SAM")
  luaunit.assertEquals(typesOf(garrison[2]), { "Hawk sr", "Hawk tr", "Hawk ln", "Hawk pcp", "Hawk ln" })
  -- each spawns as its own DCS group
  luaunit.assertEquals(#submitted()["Hatay SAM"], 5)
  luaunit.assertEquals(#submitted()["Hatay garrison"], 3)
end

function TestVeafCampaignSamGroup:test_a_garrison_without_such_a_sam_keeps_one_group()
  -- a lone acquisition radar (the Dog Ear of the red groups, the Roland's radar) is no SAM of its own
  veafCampaign.composeGarrison = function()
    return { placed("2S6 Tunguska", 1, 2), placed("Dog Ear radar", 3, 4), placed("Roland ADS", 5, 6), placed("Roland Radar", 7, 8) }
  end
  veafCampaign.data = { zones = { zoneEntry("Minakh", "red") } }
  veafCampaign.initialize()
  local garrison = veafCampaign.data.zones[1].garrison
  luaunit.assertEquals(#garrison, 1)
  luaunit.assertEquals(#garrison[1].units, 4)
end

function TestVeafCampaignSamGroup:test_a_loaded_garrison_is_split_with_its_dead_and_its_positions()
  local main = recordedGroup("Hatay garrison", { "M-1 Abrams", "Hawk sr", "Gepard", "Hawk ln", "Hawk ln" })
  main.units[4].alive = false
  main.units[2].heading = 2.5
  local before = veafCampaign.garrisonPrice({ main })
  veafCampaign.data = { zones = { zoneEntry("Hatay", "blue", { garrison = { main } }) } }
  veafCampaign.initialize()
  local garrison = veafCampaign.data.zones[1].garrison
  luaunit.assertEquals(typesOf(garrison[1]), { "M-1 Abrams", "Gepard" })
  luaunit.assertEquals(garrison[2].name, "Hatay SAM")
  luaunit.assertEquals(garrison[2].units[1], { type = "Hawk sr", x = 2, z = 2, heading = 2.5, alive = true })
  luaunit.assertEquals({ garrison[2].units[2].alive, garrison[2].units[3].alive }, { false, true })
  luaunit.assertEquals(veafCampaign.garrisonPrice(garrison), before)
  luaunit.assertEquals({ veafCampaign.zones["Hatay"]:countUnits() }, { 4, 5 })
  -- the dead launcher is not spawned, and the living units are indexed under their new group
  luaunit.assertEquals(#submitted()["Hatay SAM"], 2)
  luaunit.assertEquals(veafCampaign.unitIndex["Hatay SAM #3"].group, 2)
  luaunit.assertEquals(veafCampaign.unitIndex["Hatay garrison #2"].type, "Gepard")
end

function TestVeafCampaignSamGroup:test_a_loss_in_the_sam_group_is_recorded_against_it()
  local main = recordedGroup("Hatay garrison", { "M-1 Abrams", "Hawk sr", "Hawk ln" })
  veafCampaign.data = { zones = { zoneEntry("Hatay", "blue", { garrison = { main } }) } }
  veafCampaign.initialize()
  veafCampaign.onUnitDead(deadEvent("Hatay SAM #2"))
  local garrison = veafCampaign.data.zones[1].garrison
  luaunit.assertEquals({ garrison[2].units[1].alive, garrison[2].units[2].alive }, { true, false })
  luaunit.assertEquals({ veafCampaign.zones["Hatay"]:countUnits() }, { 2, 3 })
end

function TestVeafCampaignSamGroup:test_a_garrison_already_split_is_left_alone()
  local garrison = {
    recordedGroup("Hatay garrison", { "M-1 Abrams", "Gepard" }),
    recordedGroup("Hatay medium-range SAM", { "Hawk sr", "Hawk ln" }),
    recordedGroup("Hatay SAM", { "Hawk sr", "Hawk ln" }),
  }
  veafCampaign.data = { zones = { zoneEntry("Hatay", "blue", { garrison = garrison }) } }
  veafCampaign.initialize()
  local after = veafCampaign.data.zones[1].garrison
  luaunit.assertEquals(#after, 3)
  luaunit.assertEquals({ #after[1].units, #after[2].units, #after[3].units }, { 2, 2, 2 })
end

function TestVeafCampaignSamGroup:test_the_sam_group_wakes_whole_after_the_main_group()
  local main = recordedGroup("Hatay garrison", { "M-1 Abrams", "Hawk sr", "Hawk ln", "Hawk tr" })
  local zone = VeafCampaignZone:new(zoneEntry("Hatay", "blue", { garrison = { main } }))
  zone:separateSam()
  -- a group bought later comes after it in the garrison, and still wakes before it
  table.insert(zone.entry.garrison, recordedGroup("Hatay upgrade 1 gepard", { "Gepard" }))
  zone:startSpawning()
  local order = {}
  for _, call in ipairs(dcs_mocks.groupsAdded) do
    table.insert(order, call.group.name)
  end
  for _, groupIndex in ipairs(zone.wakeQueue or {}) do
    table.insert(order, zone.entry.garrison[groupIndex].name)
  end
  luaunit.assertEquals(order[#order], "Hatay SAM")
end

-- ---------------------------------------------------------------------------
-- TestVeafCampaignSkynet — the campaign declares its SAM groups to Skynet (FEAT-CAMPAIGN-SKYNET 03)
-- ---------------------------------------------------------------------------
TestVeafCampaignSkynet = {}

function TestVeafCampaignSkynet:setUp()
  setUpSuite(self)
  local this = self
  self.savedSkynet = veafSkynet
  self.declared, self.removed, self.rebuilt = {}, {}, {}
  self.networks = {
    ["blue iads"] = { iads = { samSites = {} } },
    ["red iads"] = { iads = { samSites = {} } },
  }
  veafSkynet = {
    initialized = true,
    defaultIADS = { [tostring(coalition.side.BLUE)] = "blue iads", [tostring(coalition.side.RED)] = "red iads" },
    getNetwork = function(name)
      return this.networks[name]
    end,
    removeSkynetElement = function(site, network)
      table.insert(this.removed, site.dcsName)
      for index, listed in ipairs(network.iads.samSites) do
        if listed == site then
          table.remove(network.iads.samSites, index)
          break
        end
      end
    end,
    rebuildRadarCoverage = function(name)
      table.insert(this.rebuilt, name)
    end,
    integrateMissionSpawn = function(groupName)
      table.insert(this.declared, groupName)
    end,
  }
end

function TestVeafCampaignSkynet:tearDown()
  veafSkynet = self.savedSkynet
  tearDownSuite(self)
end

--- Blue Hatay, with its main group, its SAM group, a medium-range battery and four groups bought in the shop.
local function hatayGarrison()
  return {
    recordedGroup("Hatay garrison", { "M-1 Abrams", "Gepard", "M1097 Avenger" }),
    recordedGroup("Hatay SAM", { "Hawk sr", "Hawk tr", "Hawk ln" }),
    recordedGroup("Hatay medium-range SAM", { "Tor 9A331" }),
    recordedGroup("Hatay upgrade 1 nasams", { "NASAMS_Radar_MPQ64F1", "NASAMS_LN_C", "NASAMS_Command_Post" }),
    recordedGroup("Hatay upgrade 2 rapier", { "rapier_fsa_launcher", "rapier_fsa_blindfire_radar" }),
    recordedGroup("Hatay upgrade 3 avenger", { "M1097 Avenger", "M1097 Avenger" }),
    recordedGroup("Hatay upgrade 4 gepard", { "Gepard", "Gepard", "M 818" }),
  }
end

function TestVeafCampaignSkynet:test_every_sam_group_is_declared_and_no_other()
  veafCampaign.data = { zones = { zoneEntry("Hatay", "blue", { garrison = hatayGarrison() }) } }
  veafCampaign.initialize()
  table.sort(self.declared)
  luaunit.assertEquals(self.declared, { "Hatay SAM", "Hatay medium-range SAM", "Hatay upgrade 1 nasams", "Hatay upgrade 2 rapier" })
end

function TestVeafCampaignSkynet:test_a_group_spawned_again_replaces_its_old_site()
  -- a zone woken again, or a SAM brought back by a delivery: the same name, a new DCS group
  local old = { dcsName = "Hatay SAM" }
  self.networks["blue iads"].iads.samSites = { { dcsName = "Antakya SAM" }, old }
  veafCampaign.data = { zones = { zoneEntry("Hatay", "blue", { garrison = hatayGarrison() }) } }
  veafCampaign.initialize()
  luaunit.assertEquals(self.removed, { "Hatay SAM" })
  luaunit.assertEquals(self.rebuilt, { "blue iads" })
  luaunit.assertEquals(#self.networks["blue iads"].iads.samSites, 1)
end

function TestVeafCampaignSkynet:test_a_zone_of_the_other_side_declares_to_its_own_network()
  -- a captured zone: the new owner's garrison carries the same names; the old owner's network is not touched
  self.networks["blue iads"].iads.samSites = { { dcsName = "Hatay SAM" } }
  veafCampaign.data = { zones = { zoneEntry("Hatay", "red", { garrison = hatayGarrison() }) } }
  veafCampaign.initialize()
  luaunit.assertEquals(self.removed, {})
  luaunit.assertEquals(#self.networks["blue iads"].iads.samSites, 1)
  luaunit.assertTrue(#self.declared > 0)
end

function TestVeafCampaignSkynet:test_the_units_a_delivery_brings_back_beside_a_group_are_not_declared()
  local garrison = hatayGarrison()
  garrison[1].units[1].alive = false
  veafCampaign.data = { zones = { zoneEntry("Hatay", "blue", { garrison = garrison }) } }
  veafCampaign.initialize()
  self.declared = {}
  luaunit.assertTrue(veafCampaign.zones["Hatay"]:reinforce())
  luaunit.assertEquals(self.declared, {})
end

function TestVeafCampaignSkynet:test_a_lorry_brought_back_beside_a_battery_is_not_declared()
  local garrison = hatayGarrison()
  garrison[1].units[1].alive = true
  table.insert(garrison[3].units, { type = "M 818", x = 0, z = 0, heading = 0, alive = false })
  veafCampaign.data = { zones = { zoneEntry("Hatay", "blue", { garrison = garrison }) } }
  veafCampaign.initialize()
  self.declared = {}
  luaunit.assertTrue(veafCampaign.zones["Hatay"]:reinforce())
  luaunit.assertNotNil(submitted()["Hatay medium-range SAM +1"])
  luaunit.assertEquals(self.declared, {})
end

function TestVeafCampaignSkynet:test_a_sam_brought_back_by_a_delivery_is_declared_again()
  local garrison = hatayGarrison()
  garrison[2].units[3].alive = false
  veafCampaign.data = { zones = { zoneEntry("Hatay", "blue", { garrison = garrison }) } }
  veafCampaign.initialize()
  self.declared = {}
  luaunit.assertTrue(veafCampaign.zones["Hatay"]:reinforce())
  luaunit.assertEquals(self.declared, { "Hatay SAM" })
end

function TestVeafCampaignSkynet:test_nothing_is_declared_while_skynet_is_not_running()
  veafSkynet.initialized = false
  veafCampaign.data = { zones = { zoneEntry("Hatay", "blue", { garrison = hatayGarrison() }) } }
  veafCampaign.initialize()
  luaunit.assertEquals(self.declared, {})
  veafSkynet = nil
  veafCampaign.data = { zones = { zoneEntry("Hatay", "blue", { garrison = hatayGarrison() }) } }
  luaunit.assertTrue(veafCampaign.initialize())
end

-- ---------------------------------------------------------------------------
-- TestVeafCampaignCompose — the garrison is not a CAS target group
-- ---------------------------------------------------------------------------
TestVeafCampaignCompose = {}

function TestVeafCampaignCompose:setUp()
  self.saved = {
    random = math.random,
    findPointInZone = veaf.findPointInZone,
    placeGroup = veafCasMission.placeGroup,
    infantry = veafCasMission.generateInfantryGroup,
    armor = veafCasMission.generateArmorPlatoon,
    airDefense = veafCasMission.generateAirDefenseGroup,
    transport = veafCasMission.generateTransportCompany,
    surface = land.getSurfaceType,
  }
  local this = self
  self.made, self.radii = {}, {}
  math.random = function(low, high)
    return high or low -- the largest draw
  end
  veaf.findPointInZone = function(center, radius)
    table.insert(this.radii, radius)
    return { x = center.x, y = center.z }
  end
  veafCasMission.placeGroup = function(group, position, spacing, result)
    table.insert(result, placed(group.kind, position.x, position.y))
    return result
  end
  local function maker(kind)
    return function()
      table.insert(this.made, kind)
      return { kind = kind, units = {} }
    end
  end
  veafCasMission.generateInfantryGroup = maker("infantry")
  veafCasMission.generateArmorPlatoon = maker("armor")
  veafCasMission.generateAirDefenseGroup = maker("air defense")
  veafCasMission.generateTransportCompany = maker("transport")
end

function TestVeafCampaignCompose:tearDown()
  local s = self.saved
  land.getSurfaceType = s.surface
  math.random, veaf.findPointInZone, veafCasMission.placeGroup = s.random, s.findPointInZone, s.placeGroup
  veafCasMission.generateInfantryGroup, veafCasMission.generateArmorPlatoon = s.infantry, s.armor
  veafCasMission.generateAirDefenseGroup, veafCasMission.generateTransportCompany = s.airDefense, s.transport
end

local function count(list, kind)
  local n = 0
  for _, item in ipairs(list) do
    if item == kind then
      n = n + 1
    end
  end
  return n
end

function TestVeafCampaignCompose:test_the_same_groups_as_a_cas_target_but_no_transport_company()
  veafCampaign.composeGarrison("Z", { x = 1, y = 0, z = 2 }, 1500, { size = 2, defense = 4, armor = 1 }, coalition.side.RED)
  -- the largest draw of a size 2: size + 1 sections and platoons; one air defence group
  luaunit.assertEquals(count(self.made, "infantry"), 3)
  luaunit.assertEquals(count(self.made, "armor"), 3)
  luaunit.assertEquals(count(self.made, "air defense"), 1)
  luaunit.assertEquals(count(self.made, "transport"), 0)
end

-- FIX-CAMPAIGN-THIRD-SERVER-FLIGHT 08: two groups of level 5 gave Aleppo 32 air defence units and 121 missiles on
-- 2026-11-19; David kept level 5 (Tor, Osa, Tunguska) but one group
function TestVeafCampaignCompose:test_a_level_5_garrison_draws_one_air_defence_group()
  veafCampaign.composeGarrison("Z", { x = 1, y = 0, z = 2 }, 1500, { size = 3, defense = 5, armor = 2 }, coalition.side.RED)
  luaunit.assertEquals(count(self.made, "air defense"), 1)
end

function TestVeafCampaignCompose:test_only_a_level_above_5_draws_two()
  veafCampaign.composeGarrison("Z", { x = 1, y = 0, z = 2 }, 1500, { size = 3, defense = 6, armor = 2 }, coalition.side.RED)
  luaunit.assertEquals(count(self.made, "air defense"), 2)
end

function TestVeafCampaignCompose:test_a_garrison_asked_for_point_defence_places_its_launchers_in_one_group()
  local placedGroups = {}
  veafCasMission.placeGroup = function(group, position, spacing, result)
    table.insert(placedGroups, group)
    table.insert(result, placed(group.kind, position.x, position.y))
    return result
  end
  veafCampaign.composeGarrison(
    "Z",
    { x = 1, y = 0, z = 2 },
    1500,
    { size = 1, defense = 3, armor = 1, point_defense = 2 },
    coalition.side.RED
  )
  local pointDefence = placedGroups[#placedGroups]
  luaunit.assertEquals(pointDefence.groupName, "Z - Point Defense")
  luaunit.assertEquals(#pointDefence.units, 2)
end

function TestVeafCampaignCompose:test_no_point_defence_unless_asked()
  local names = {}
  veafCasMission.placeGroup = function(group, position, spacing, result)
    table.insert(names, group.groupName or group.kind)
    table.insert(result, placed(group.kind, position.x, position.y))
    return result
  end
  veafCampaign.composeGarrison("Z", { x = 1, y = 0, z = 2 }, 1500, { size = 1, defense = 3, armor = 1 }, coalition.side.RED)
  for _, name in ipairs(names) do
    luaunit.assertNotEquals(name, "Z - Point Defense")
  end
end

function TestVeafCampaignCompose:test_no_armour_and_no_defence_mean_infantry_alone()
  veafCampaign.composeGarrison("Z", { x = 1, y = 0, z = 2 }, 1500, { size = 1, defense = 0, armor = 0 }, coalition.side.RED)
  luaunit.assertEquals(self.made, { "infantry", "infantry" })
end

function TestVeafCampaignCompose:test_every_group_stands_within_the_zone_radius()
  local units = veafCampaign.composeGarrison("Z", { x = 1, y = 0, z = 2 }, 1500, { size = 1, defense = 1, armor = 1 }, coalition.side.RED)
  luaunit.assertEquals(#units, #self.made)
  for _, radius in ipairs(self.radii) do
    -- the zone's, or the infantry's position near its centre and its sections around it
    luaunit.assertTrue(radius == 1500 or radius == veafCampaign.setting("infantry_radius") or radius == veafCampaign.INFANTRY_SPREAD)
  end
end

-- FIX-CAMPAIGN-SIXTH-SERVER-FLIGHT ticket 06: every section stood at its own random point of a 2 to 3 km zone, and the
-- pilots could not find the infantry
function TestVeafCampaignCompose:test_the_infantry_holds_one_point_near_the_centre()
  local infantryRadius = veafCampaign.setting("infantry_radius")
  luaunit.assertEquals(infantryRadius, 600)
  local anchors = 0
  veaf.findPointInZone = function(center, radius)
    if radius == infantryRadius then
      anchors = anchors + 1
      return { x = center.x + 400, y = center.z }
    end
    luaunit.assertTrue(radius == 1500 or radius == veafCampaign.INFANTRY_SPREAD, "radius " .. radius)
    return { x = center.x, y = center.z }
  end
  local units = veafCampaign.composeGarrison("Z", { x = 1, y = 0, z = 2 }, 1500, { size = 2, defense = 1, armor = 1 }, coalition.side.RED)
  luaunit.assertEquals(anchors, 1, "one point for all the sections")
  local infantry = 0
  for _, unit in ipairs(units) do
    if unit.typeName == "infantry" then
      infantry = infantry + 1
      luaunit.assertEquals(unit.spawnPoint.x, 401, "around the infantry's point")
    else
      luaunit.assertEquals(unit.spawnPoint.x, 1, unit.typeName .. " keeps the whole zone")
    end
  end
  luaunit.assertEquals(infantry, 3)
end

function TestVeafCampaignCompose:test_the_infantry_point_is_off_the_concrete()
  concreteWestOf50()
  local points = { { x = 0, y = 0 }, { x = 200, y = 0 } }
  local anchors = 0
  veaf.findPointInZone = function(center, radius)
    if radius == veafCampaign.setting("infantry_radius") then
      anchors = anchors + 1
      return points[math.min(anchors, #points)]
    end
    return { x = center.x, y = center.z }
  end
  local units = veafCampaign.composeGarrison("Z", { x = 1, y = 0, z = 2 }, 1500, { size = 1, defense = 0, armor = 0 }, coalition.side.RED)
  luaunit.assertEquals(anchors, 2)
  for _, unit in ipairs(units) do
    luaunit.assertEquals(unit.spawnPoint.x, 200)
  end
end

function TestVeafCampaignCompose:test_with_no_infantry_point_the_sections_take_the_whole_zone()
  veaf.findPointInZone = function(center, radius)
    table.insert(self.radii, radius)
    if radius == veafCampaign.setting("infantry_radius") then
      return nil
    end
    return { x = center.x, y = center.z }
  end
  local units = veafCampaign.composeGarrison("Z", { x = 1, y = 0, z = 2 }, 1500, { size = 1, defense = 0, armor = 0 }, coalition.side.RED)
  luaunit.assertEquals(#units, 2)
  luaunit.assertEquals(self.radii, { 600, 1500, 1500 })
end

function TestVeafCampaignCompose:test_a_group_landing_on_concrete_is_placed_again_elsewhere_in_the_zone()
  concreteWestOf50()
  local points = { { x = 0, y = 0 }, { x = 0, y = 0 }, { x = 100, y = 0 } }
  local asked = 0
  veaf.findPointInZone = function()
    asked = asked + 1
    return points[math.min(asked, #points)]
  end
  local units = veafCampaign.composeGarrison("Z", { x = 1, y = 0, z = 2 }, 1500, { size = 1, defense = 0, armor = 0 }, coalition.side.RED)
  -- the infantry's position tries twice on the concrete then lands on x = 100, and both sections around it
  luaunit.assertEquals(asked, 5)
  luaunit.assertEquals(#units, 2)
  for _, unit in ipairs(units) do
    luaunit.assertEquals(unit.spawnPoint.x, 100)
  end
end

function TestVeafCampaignCompose:test_a_group_landing_on_a_building_is_placed_again_elsewhere_in_the_zone()
  veafGrass = {
    isSpotOccupied = function(position)
      return position.x < 50
    end,
  }
  local points = { { x = 0, y = 0 }, { x = 100, y = 0 } }
  local asked = 0
  veaf.findPointInZone = function()
    asked = asked + 1
    return points[math.min(asked, #points)]
  end
  local units = veafCampaign.composeGarrison("Z", { x = 1, y = 0, z = 2 }, 1500, { size = 1, defense = 0, armor = 0 }, coalition.side.RED)
  veafGrass = nil
  for _, unit in ipairs(units) do
    luaunit.assertEquals(unit.spawnPoint.x, 100)
  end
end

function TestVeafCampaignCompose:test_a_zone_all_concrete_gives_up_after_its_tries()
  concreteWestOf50()
  local asked = 0
  veaf.findPointInZone = function()
    asked = asked + 1
    return { x = 0, y = 0 }
  end
  veafCampaign.composeGarrison("Z", { x = 1, y = 0, z = 2 }, 1500, { size = 1, defense = 0, armor = 0 }, coalition.side.RED)
  -- no infantry position, then each section over the whole zone; what it keeps then is dropped by drawGarrison's
  -- check, unit by unit
  luaunit.assertEquals(asked, 3 * veafCampaign.GARRISON_PLACEMENT_TRIES)
end

-- ---------------------------------------------------------------------------
-- TestVeafCampaignSpawn
-- ---------------------------------------------------------------------------
-- ---------------------------------------------------------------------------
-- TestVeafCampaignPointDefense — FEAT-CAMPAIGN-REX-FEEDBACK-2026-12-12 03
-- ---------------------------------------------------------------------------
TestVeafCampaignPointDefense = {}

function TestVeafCampaignPointDefense:setUp()
  self.era = veaf.config.era
  self.style = veafCasMission.AIR_DEFENSE_STYLE
  veafCasMission.AIR_DEFENSE_STYLE = {}
end

function TestVeafCampaignPointDefense:tearDown()
  veaf.config.era = self.era
  veafCasMission.AIR_DEFENSE_STYLE = self.style
end

local function typesOf(group)
  local types = {}
  for _, unit in ipairs(group and group.units or {}) do
    types[unit[1]] = true
  end
  return types
end

function TestVeafCampaignPointDefense:test_red_draws_a_tor_m2_or_a_pantsir_in_the_modern_era()
  veaf.config.era = veaf.ERA.MODERN
  local random, calls = math.random, 0
  math.random = function(low, high)
    calls = calls + 1 -- each launcher drawn on its own: the lowest, then the highest
    return calls % 2 == 1 and low or high
  end
  local group = veafCampaign.pointDefenseGroup("Z - Point Defense", 2, coalition.side.RED)
  math.random = random
  luaunit.assertEquals(#group.units, 2)
  luaunit.assertEquals(typesOf(group), { CHAP_TorM2 = true, CHAP_PantsirS1 = true })
end

function TestVeafCampaignPointDefense:test_red_draws_an_osa_in_the_cold_war()
  -- the Tor M2 entered service in 2009, the Pantsir S1 in 2012
  veaf.config.era = veaf.ERA.COLD_WAR
  local group = veafCampaign.pointDefenseGroup("Z - Point Defense", 3, coalition.side.RED)
  luaunit.assertEquals(typesOf(group), { ["Osa 9A33 ln"] = true })
end

function TestVeafCampaignPointDefense:test_blue_draws_a_roland()
  veaf.config.era = veaf.ERA.MODERN
  luaunit.assertEquals(typesOf(veafCampaign.pointDefenseGroup("Z", 2, coalition.side.BLUE)), { ["Roland ADS"] = true })
end

function TestVeafCampaignPointDefense:test_nothing_in_ww2()
  veaf.config.era = veaf.ERA.WW2
  luaunit.assertNil(veafCampaign.pointDefenseGroup("Z", 1, coalition.side.RED))
end

function TestVeafCampaignPointDefense:test_a_side_styled_like_the_other_draws_the_other_s()
  veaf.config.era = veaf.ERA.MODERN
  veafCasMission.AIR_DEFENSE_STYLE[coalition.side.BLUE] = coalition.side.RED
  local types = typesOf(veafCampaign.pointDefenseGroup("Z", 20, coalition.side.BLUE))
  luaunit.assertNil(types["Roland ADS"])
end

TestVeafCampaignSpawn = { setUp = setUpSuite, tearDown = tearDownSuite }

function TestVeafCampaignSpawn:test_a_recorded_garrison_spawns_identically()
  veafCampaign.data = { zones = { zoneEntry("Senaki", "red", { garrison = recordedGarrison("Senaki") }) } }
  veafCampaign.initialize()
  local units = submitted()["Senaki garrison"]
  luaunit.assertEquals(#units, 3)
  luaunit.assertEquals({ units[1].type, units[1].x, units[1].y, units[1].heading }, { "T-72B", 10, 20, 1 })
  luaunit.assertEquals(units[3].name, "Senaki garrison #3")
end

function TestVeafCampaignSpawn:test_a_recorded_unit_on_the_concrete_is_moved_off_it_and_recorded_there()
  -- the garrisons drawn before the fix still hold units on the runways: Senaki's would keep its QRA down
  concreteWestOf50()
  local garrison = recordedGarrison("Senaki")
  garrison[1].units[2].x = 80
  veafCampaign.data = { zones = { zoneEntry("Senaki", "red", { garrison = garrison }) } }
  veafCampaign.initialize()
  local units = submitted()["Senaki garrison"]
  for index, unit in ipairs(units) do
    luaunit.assertTrue(unit.x >= 50, "unit " .. index .. " still on the concrete at x = " .. unit.x)
  end
  -- moved by the shortest step that leaves the concrete, and the record follows
  -- from x = 10, the first ring that reaches past x = 50 is the second, 2 * 25 m, due north
  luaunit.assertEquals(units[1].x, 60)
  luaunit.assertEquals(veafCampaign.data.zones[1].garrison[1].units[1].x, 60)
  luaunit.assertEquals(units[2].x, 80)
end

function TestVeafCampaignSpawn:test_lost_units_are_not_spawned_and_the_others_keep_their_names()
  local garrison = recordedGarrison("Senaki")
  garrison[1].units[2].alive = false
  veafCampaign.data = { zones = { zoneEntry("Senaki", "red", { garrison = garrison }) } }
  veafCampaign.initialize()
  local units = submitted()["Senaki garrison"]
  luaunit.assertEquals(#units, 2)
  luaunit.assertEquals({ units[1].name, units[2].name }, { "Senaki garrison #1", "Senaki garrison #3" })
end

function TestVeafCampaignSpawn:test_a_group_whose_units_are_all_lost_is_not_submitted()
  local garrison = recordedGarrison("Senaki")
  table.insert(
    garrison,
    { name = "Senaki long-range SAM", units = { { type = "S-300PS 40B6M tr", x = 0, z = 0, heading = 0, alive = false } } }
  )
  veafCampaign.data = { zones = { zoneEntry("Senaki", "red", { garrison = garrison }) } }
  veafCampaign.initialize()
  luaunit.assertNil(submitted()["Senaki long-range SAM"])
  luaunit.assertNotNil(submitted()["Senaki garrison"])
end

-- ---------------------------------------------------------------------------
-- TestVeafCampaignLosses
-- ---------------------------------------------------------------------------
TestVeafCampaignLosses = { setUp = setUpSuite, tearDown = tearDownSuite }

function TestVeafCampaignLosses:setUp()
  setUpSuite(self)
  veafCampaign.data = { zones = { zoneEntry("Senaki", "red", { garrison = recordedGarrison("Senaki") }) } }
  veafCampaign.initialize()
end

--- The callback registered for a function, or nil.
local function callbackFor(fn)
  for _, callback in ipairs(veafEventHandler.callbacks) do
    if callback.call == fn then
      return callback
    end
  end
  return nil
end

function TestVeafCampaignLosses:test_the_module_listens_to_dead_and_lost_events()
  luaunit.assertEquals(callbackFor(veafCampaign.onUnitDead).events, { "S_EVENT_DEAD", "S_EVENT_UNIT_LOST" })
end

function TestVeafCampaignLosses:test_a_dead_garrison_unit_is_recorded_as_lost()
  veafCampaign.onUnitDead(deadEvent("Senaki garrison #2"))
  local units = veafCampaign.data.zones[1].garrison[1].units
  luaunit.assertEquals({ units[1].alive, units[2].alive, units[3].alive }, { true, false, true })
  luaunit.assertEquals({ veafCampaign.zones["Senaki"]:countUnits() }, { 2, 3 })
end

function TestVeafCampaignLosses:test_a_unit_that_is_not_the_campaigns_is_ignored()
  veafCampaign.onUnitDead(deadEvent("Some player"))
  veafCampaign.onUnitDead({})
  luaunit.assertEquals({ veafCampaign.zones["Senaki"]:countUnits() }, { 3, 3 })
end

function TestVeafCampaignLosses:test_a_zone_that_loses_its_whole_garrison_turns_neutral_and_says_so()
  for index = 1, 3 do
    veafCampaign.onUnitDead(deadEvent("Senaki garrison #" .. index))
    -- DCS sends a lost event after the dead one: counted once
    veafCampaign.onUnitDead(deadEvent("Senaki garrison #" .. index))
  end
  local entry = veafCampaign.data.zones[1]
  luaunit.assertEquals(entry.owner, "neutral")
  luaunit.assertNil(entry.garrison)
  luaunit.assertEquals(#dcs_mocks.messages, 2, "one per side")
  luaunit.assertStrContains(dcs_mocks.messages[1].text, "Senaki")
end

function TestVeafCampaignLosses:test_a_zone_that_keeps_one_unit_stays_with_its_owner()
  veafCampaign.onUnitDead(deadEvent("Senaki garrison #1"))
  veafCampaign.onUnitDead(deadEvent("Senaki garrison #2"))
  luaunit.assertEquals(veafCampaign.data.zones[1].owner, "red")
end

-- ---------------------------------------------------------------------------
-- TestVeafCampaignMap (ticket 03)
-- ---------------------------------------------------------------------------
TestVeafCampaignMap = { tearDown = tearDownSuite }

function TestVeafCampaignMap:setUp()
  setUpSuite(self)
  veaf.config.language = "en"
  local poti = zoneEntry("Poti", "neutral")
  poti.x, poti.z = 5000, 6000
  veafCampaign.data = {
    zones = {
      zoneEntry("Senaki", "red", { garrison = recordedGarrison("Senaki"), radius = 3000 }),
      zoneEntry("Kobuleti", "blue", { garrison = recordedGarrison("Kobuleti") }),
      poti,
    },
    connections = { { "Senaki", "Kobuleti" }, { "Senaki", "Poti" } },
  }
  veafCampaign.initialize()
end

function TestVeafCampaignMap:test_every_zone_is_drawn_once_with_its_owner_colour()
  luaunit.assertEquals(#dcs_mocks.circlesDrawn, 3)
  local senaki = dcs_mocks.circlesDrawn[1]
  luaunit.assertEquals(senaki.coalition, -1)
  luaunit.assertEquals(senaki.radius, 3000)
  luaunit.assertEquals(senaki.color, veafCampaign.COLORS.red.line)
  luaunit.assertEquals(senaki.fillColor, veafCampaign.COLORS.red.fill)
  luaunit.assertEquals(dcs_mocks.circlesDrawn[2].color, veafCampaign.COLORS.blue.line)
  luaunit.assertEquals(dcs_mocks.circlesDrawn[3].color, veafCampaign.COLORS.neutral.line)
end

function TestVeafCampaignMap:test_each_zone_is_labelled_with_its_name_and_state()
  luaunit.assertEquals(self.texts[1].text, "Senaki — 100%")
  luaunit.assertEquals(self.texts[3].text, "Poti — neutral")
end

function TestVeafCampaignMap:test_one_line_per_connection()
  luaunit.assertEquals(#self.lines, 2)
  luaunit.assertEquals(self.lines[2].to, { x = 5000, y = 0, z = 6000 })
end

function TestVeafCampaignMap:test_nothing_is_redrawn_without_a_change()
  local drawn = #self.texts
  veafCampaign.beat()
  veafCampaign.beat()
  luaunit.assertEquals(#self.texts, drawn)
  luaunit.assertEquals(#dcs_mocks.marksRemoved, 0)
end

function TestVeafCampaignMap:test_a_loss_redraws_the_zone_and_only_that_one()
  local drawn = #self.texts
  veafCampaign.onUnitDead(deadEvent("Senaki garrison #1"))
  luaunit.assertEquals(#self.texts, drawn + 1)
  luaunit.assertEquals(self.texts[#self.texts].text, "Senaki — 67%")
  -- the former circle and label are gone, the new ones are the only Senaki drawing left
  luaunit.assertEquals(#dcs_mocks.marksRemoved, 2)
  luaunit.assertEquals(#dcs_mocks.circlesDrawn, 3)
end

function TestVeafCampaignMap:test_a_zone_turned_neutral_is_redrawn_grey()
  for index = 1, 3 do
    veafCampaign.onUnitDead(deadEvent("Senaki garrison #" .. index))
  end
  local last = dcs_mocks.circlesDrawn[#dcs_mocks.circlesDrawn]
  luaunit.assertEquals(last.color, veafCampaign.COLORS.neutral.line)
  luaunit.assertEquals(self.texts[#self.texts].text, "Senaki — neutral")
end

function TestVeafCampaignMap:test_a_capture_in_progress_shows_on_the_label()
  veafCampaign.zones["Poti"].entry.capture = { side = "blue", seconds = 40 }
  veafCampaign.zones["Poti"]:draw()
  luaunit.assertEquals(self.texts[#self.texts].text, "Poti — blue capture in progress, taken in 1 min 20 s")
end

function TestVeafCampaignMap:test_a_capture_counts_down_to_its_end()
  -- FIX-CAMPAIGN-SIXTH-SERVER-FLIGHT ticket 01: the map showed how long the capture had run, not how long it had left
  veafCampaign.data.capture_seconds = 600
  veafCampaign.zones["Poti"].entry.capture = { side = "blue", seconds = 120 }
  veafCampaign.zones["Poti"]:draw()
  luaunit.assertEquals(self.texts[#self.texts].text, "Poti — blue capture in progress, taken in 8 min")
  veafCampaign.zones["Poti"].entry.capture = { side = "blue", seconds = 555 }
  veafCampaign.zones["Poti"]:draw()
  luaunit.assertEquals(self.texts[#self.texts].text, "Poti — blue capture in progress, taken in 45 s")
  veafCampaign.zones["Poti"].entry.capture = { side = "blue", seconds = 650 }
  veafCampaign.zones["Poti"]:draw()
  luaunit.assertEquals(self.texts[#self.texts].text, "Poti — blue capture in progress, taken in 0 s", "never below zero")
end

function TestVeafCampaignMap:test_the_module_runs_one_loop_for_all_its_zones()
  local loops = 0
  for _, task in pairs(dcs_mocks.scheduledTasks) do
    if not task.done then
      loops = loops + 1
    end
  end
  luaunit.assertEquals(loops, 1)
  veafCampaign.beat()
  luaunit.assertEquals(veafCampaign.counters.beats, 1)
  luaunit.assertEquals(veafCampaign.counters.zonesProcessed, 3)
end

-- ---------------------------------------------------------------------------
-- TestVeafCampaignMenu (ticket 03)
-- ---------------------------------------------------------------------------
TestVeafCampaignMenu = { tearDown = tearDownSuite }

function TestVeafCampaignMenu:setUp()
  setUpSuite(self)
  local garrison = recordedGarrison("Senaki")
  garrison[1].units[1].alive = false
  veafCampaign.data = {
    campaign = "Caucasus Front",
    mission = 2,
    missions = 10,
    objectives = { { kind = "capture", zones = { "Senaki", "Kutaisi" } }, { kind = "destroy", zones = { "Gudauta depot" } } },
    zones = {
      zoneEntry("Senaki", "red", { garrison = garrison, capture = { side = "blue", seconds = 30 } }),
      zoneEntry("Kobuleti", "blue", { garrison = recordedGarrison("Kobuleti") }),
    },
  }
  veafCampaign.initialize()
end

function TestVeafCampaignMenu:test_the_situation_in_english()
  veaf.config.language = "en"
  luaunit.assertEquals(
    veafCampaign.situationText(),
    table.concat({
      "Campaign Caucasus Front — mission 2 of 10",
      "- Senaki: red, garrison 67%, blue capture in progress, taken in 1 min 30 s",
      "- Kobuleti: blue, garrison 100%",
      "Objectives:",
      "- capture Senaki, Kutaisi",
      "- destroy Gudauta depot",
    }, "\n")
  )
end

function TestVeafCampaignMenu:test_the_situation_in_french()
  veaf.config.language = "fr"
  local text = veafCampaign.situationText()
  luaunit.assertStrContains(text, "Campagne Caucasus Front — mission 2 sur 10")
  luaunit.assertStrContains(text, "- Senaki : rouge, garnison 67 %, capture bleu en cours, prise dans 1 min 30 s")
  luaunit.assertStrContains(text, "- prendre Senaki, Kutaisi")
end

function TestVeafCampaignMenu:test_the_situation_goes_to_everybody()
  veafCampaign.reportSituation()
  luaunit.assertEquals(dcs_mocks.messages[#dcs_mocks.messages].fn, "outText")
end

function TestVeafCampaignMenu:test_the_menu_is_built()
  luaunit.assertNotNil(veafCampaign.rootPath)
end

function TestVeafCampaignMenu:test_the_counters_are_reported_in_both_languages()
  veaf.config.language = "en"
  veafCampaign.beat()
  veafCampaign.reportCounters()
  luaunit.assertStrContains(dcs_mocks.messages[#dcs_mocks.messages].text, "Campaign: 1 beats, 2 zones visited")
  veaf.config.language = "fr"
  veafCampaign.reportCounters()
  luaunit.assertStrContains(dcs_mocks.messages[#dcs_mocks.messages].text, "Campagne : 1 battements, 2 zones visitées")
end

-- ---------------------------------------------------------------------------
-- TestVeafCampaignStateFile (ticket 05)
-- ---------------------------------------------------------------------------
TestVeafCampaignStateFile = { tearDown = tearDownSuite }

--- A file system in memory: what was created, written, renamed and removed.
local function fakeFileSystem(self, options)
  options = options or {}
  self.files, self.mkdirs, self.renames, self.removed = {}, {}, {}, {}
  local this = self
  local fakeIo = {
    open = function(path, mode)
      if options.openFails then
        return nil, "Permission denied"
      end
      local chunks = {}
      local file = {}
      -- the real Lua 5.1 contract: write returns the file and close returns true, both nil and a message on failure
      file.write = function(_, text)
        if options.writeFails then
          return nil, "No space left on device"
        end
        table.insert(chunks, text)
        if options.answersNothing then
          return -- what DCS's io did on 2026-11-16 for a write that worked
        end
        return file
      end
      file.close = function()
        this.files[path] = table.concat(chunks)
        if options.answersNothing then
          return
        end
        if options.closeFails then
          -- buffered: a full disk shows up at close, with what was flushed left behind
          this.files[path] = table.concat(chunks):sub(1, 10)
          return nil, "No space left on device"
        end
        return true
      end
      return file
    end,
  }
  local fakeLfs = {
    writedir = function()
      return "C:\\Saved Games\\DCS\\"
    end,
    mkdir = function(path)
      table.insert(this.mkdirs, path)
      return true
    end,
  }
  local fakeOs = {
    rename = function(from, to)
      table.insert(this.renames, { from, to })
      this.files[to], this.files[from] = this.files[from], nil
      return true
    end,
    remove = function(path)
      table.insert(this.removed, path)
      this.files[path] = nil
      return true
    end,
  }
  veafCampaign.fileSystem = function()
    if options.sanitized then
      return nil, nil, nil
    end
    if options.withoutOs then
      return fakeIo, fakeLfs, nil
    end
    return fakeIo, fakeLfs, fakeOs
  end
end

local FOLDER = "C:\\Saved Games\\DCS\\Missions\\Saves\\Caucasus Front\\"
local PATH = FOLDER .. "mission-02.state"

function TestVeafCampaignStateFile:setUp()
  setUpSuite(self)
  local garrison = recordedGarrison("Senaki")
  garrison[1].units[2].alive = false
  veafCampaign.data = {
    format_version = 1,
    campaign = "Caucasus Front",
    mission = 2,
    state_write_seconds = 60,
    zones = {
      zoneEntry("Senaki", "red", { garrison = garrison }),
      zoneEntry("Poti", "neutral", { capture = { side = "blue", seconds = 20 } }),
    },
    sides = { red = { reserve = { armor = 4 } }, blue = { reserve = {} } },
    scenery_destroyed = { { id = 1234, x = 1.5, z = -2.5 } },
  }
  dcs_mocks.currentTime = 100
  veafCampaign.initialize()
end

function TestVeafCampaignStateFile:test_the_state_holds_everything_the_next_mission_depends_on()
  dcs_mocks.currentTime = 130
  local state = veafCampaign.stateTable()
  luaunit.assertEquals(state.format_version, 1)
  luaunit.assertEquals(state.campaign, "Caucasus Front")
  luaunit.assertEquals(state.mission, 2)
  luaunit.assertEquals(state.simulation_time, 130)
  luaunit.assertEquals(state.zones.Senaki.owner, "red")
  luaunit.assertFalse(state.zones.Senaki.garrison[1].units[2].alive)
  luaunit.assertEquals(state.zones.Poti, { owner = "neutral", capture = { side = "blue", seconds = 20 } })
  luaunit.assertEquals(state.sides.red.reserve.armor, 4)
  luaunit.assertEquals(state.scenery_destroyed[1].id, 1234)
end

function TestVeafCampaignStateFile:test_a_serialized_state_reads_back_identical()
  local state = veafCampaign.stateTable()
  local text = veafCampaign.serialize(state)
  local read = assert(loadstring("return " .. text))()
  luaunit.assertEquals(read, state)
  -- the same state always serializes the same way
  luaunit.assertEquals(veafCampaign.serialize(read), text)
end

function TestVeafCampaignStateFile:test_numbers_keep_their_precision()
  local value = { 1234.5678901234, -0.1, 3, 1e20 }
  luaunit.assertEquals(assert(loadstring("return " .. veafCampaign.serialize(value)))(), value)
end

function TestVeafCampaignStateFile:test_the_file_is_written_to_a_temporary_then_moved_over_the_previous_one()
  fakeFileSystem(self)
  luaunit.assertTrue(veafCampaign.writeState())
  luaunit.assertEquals(self.mkdirs, {
    "C:\\Saved Games\\DCS\\Missions",
    "C:\\Saved Games\\DCS\\Missions\\Saves",
    FOLDER,
  })
  luaunit.assertEquals(self.removed, { PATH })
  luaunit.assertEquals(self.renames, { { PATH .. ".tmp", PATH } })
  luaunit.assertNil(self.files[PATH .. ".tmp"])
  local content = self.files[PATH]
  luaunit.assertEquals(content:sub(1, 7), "return ")
  luaunit.assertEquals(assert(loadstring(content))().zones.Senaki.owner, "red")
end

function TestVeafCampaignStateFile:test_without_os_the_complete_temporary_is_written_before_the_file_itself()
  -- the VEAF servers sanitize `os` and keep `io` and `lfs` (measured 2026-10-03)
  fakeFileSystem(self, { withoutOs = true })
  luaunit.assertTrue(veafCampaign.writeState())
  luaunit.assertEquals(self.renames, {})
  luaunit.assertNotNil(self.files[PATH .. ".tmp"])
  luaunit.assertEquals(self.files[PATH], self.files[PATH .. ".tmp"])
end

function TestVeafCampaignStateFile:test_a_file_that_cannot_be_opened_keeps_the_previous_one()
  fakeFileSystem(self, { openFails = true })
  luaunit.assertFalse(veafCampaign.writeState())
  luaunit.assertEquals(self.removed, {})
  luaunit.assertEquals(self.renames, {})
end

-- issue #1146: a write cut short must never replace the previous state
local PREVIOUS_STATE = "return { previous = true }"

function TestVeafCampaignStateFile:test_a_failed_write_keeps_the_previous_state()
  fakeFileSystem(self, { writeFails = true })
  self.files[PATH] = PREVIOUS_STATE
  luaunit.assertFalse(veafCampaign.writeState())
  luaunit.assertEquals(self.removed, {})
  luaunit.assertEquals(self.renames, {})
  luaunit.assertEquals(self.files[PATH], PREVIOUS_STATE)
end

function TestVeafCampaignStateFile:test_a_write_that_answers_nothing_has_worked()
  -- inside DCS a successful write can return nothing: every save of a persistent campaign was logged as failed
  -- and the state file itself was never written, only its temporary (measured 2026-11-16)
  fakeFileSystem(self, { answersNothing = true })
  luaunit.assertTrue(veafCampaign.writeState())
  luaunit.assertEquals(#self.renames, 1)
  luaunit.assertTrue(veafCampaign.lastWriteOk)
end

function TestVeafCampaignStateFile:test_a_failed_close_keeps_the_previous_state()
  fakeFileSystem(self, { closeFails = true })
  self.files[PATH] = PREVIOUS_STATE
  luaunit.assertFalse(veafCampaign.writeState())
  luaunit.assertEquals(self.removed, {})
  luaunit.assertEquals(self.renames, {})
  luaunit.assertEquals(self.files[PATH], PREVIOUS_STATE)
end

function TestVeafCampaignStateFile:test_without_os_a_failed_close_is_reported()
  fakeFileSystem(self, { withoutOs = true, closeFails = true })
  luaunit.assertFalse(veafCampaign.writeState())
end

function TestVeafCampaignStateFile:test_a_sanitized_install_is_reported_once_and_never_crashes()
  fakeFileSystem(self, { sanitized = true })
  luaunit.assertFalse(veafCampaign.writeState())
  luaunit.assertFalse(veafCampaign.writeState())
  luaunit.assertEquals(#dcs_mocks.messages, 1)
end

function TestVeafCampaignStateFile:test_the_state_is_written_every_interval_during_the_flight()
  fakeFileSystem(self)
  dcs_mocks.currentTime = 150
  veafCampaign.beat()
  luaunit.assertEquals(#self.renames, 0)
  dcs_mocks.currentTime = 160
  veafCampaign.beat()
  luaunit.assertEquals(#self.renames, 1)
  dcs_mocks.currentTime = 200
  veafCampaign.beat()
  luaunit.assertEquals(#self.renames, 1)
  dcs_mocks.currentTime = 220
  veafCampaign.beat()
  luaunit.assertEquals(#self.renames, 2)
  luaunit.assertEquals(veafCampaign.counters.stateWrites, 2)
end

function TestVeafCampaignStateFile:test_the_state_is_written_at_mission_end()
  fakeFileSystem(self)
  luaunit.assertEquals(callbackFor(veafCampaign.onMissionEnd).events, { "S_EVENT_MISSION_END" })
  veafCampaign.onMissionEnd()
  luaunit.assertNotNil(self.files[PATH])
end

function TestVeafCampaignStateFile:test_scenery_destroyed_in_this_mission_is_added_to_the_earlier_record()
  local saved = veafMissionDb.destroyedScenery
  veafMissionDb.destroyedScenery = {
    [1234] = { id = 1234, position = { x = 1.5, y = 0, z = -2.5 } }, -- already recorded by an earlier mission
    [77] = { id = 77, position = { x = 10, y = 3, z = 20 }, typeName = "BRIDGE" },
  }
  local scenery = veafCampaign.stateTable().scenery_destroyed
  veafMissionDb.destroyedScenery = saved
  luaunit.assertEquals(scenery, { { id = 1234, x = 1.5, z = -2.5 }, { id = 77, x = 10, z = 20, type = "BRIDGE" } })
end

function TestVeafCampaignStateFile:test_the_missiles_a_garrison_unit_has_left_are_recorded()
  local saved = Unit.getByName
  Unit.getByName = function(name)
    if name ~= "Senaki garrison #1" then
      return nil
    end
    return {
      getAmmo = function()
        return {
          { count = 3, desc = { category = Weapon.Category.MISSILE } },
          { count = 200, desc = { category = Weapon.Category.SHELL } },
        }
      end,
    }
  end
  local units = veafCampaign.stateTable().zones.Senaki.garrison[1].units
  Unit.getByName = saved
  luaunit.assertEquals(units[1].missiles, 3)
  luaunit.assertNil(units[3].missiles)
end

function TestVeafCampaignStateFile:test_the_airbase_warehouse_is_recorded()
  local saved = Airbase.getByName
  local inventory = { aircraft = { ["F-16C_50"] = 4 }, weapon = { ["AIM-120C"] = 20 }, liquids = { 1000 } }
  Airbase.getByName = function(name)
    return {
      getWarehouse = function()
        return {
          getInventory = function()
            return inventory
          end,
        }
      end,
    }
  end
  veafCampaign.zones["Senaki"].entry.airbase = "Senaki-Kolkhi"
  local zones = veafCampaign.stateTable().zones
  Airbase.getByName = saved
  luaunit.assertEquals(zones.Senaki.warehouse, inventory)
  luaunit.assertNil(zones.Poti.warehouse)
end

function TestVeafCampaignStateFile:test_a_campaign_name_cannot_escape_its_folder()
  veafCampaign.data.campaign = "..\\..\\Windows"
  luaunit.assertEquals(veafCampaign.stateFolder("W\\"), "W\\Missions\\Saves\\______Windows\\")
end

function TestVeafCampaignStateFile:test_the_mission_tells_the_bot_which_campaign_runs()
  local savedBot, sent = dcsbot, {}
  dcsbot = {
    sendBotTable = function(message)
      table.insert(sent, message)
    end,
  }
  veafCampaign.data.campaign, veafCampaign.data.persistent = "Bouclier de l'Oronte", true
  veafLive.announceMission()
  veafCampaign.data.persistent = nil
  veafLive.announceMission()
  dcsbot = savedBot
  -- the folder is the one its saves go to: the bot finds them by it
  luaunit.assertEquals(sent[1].campaign, { name = "Bouclier de l'Oronte", folder = "Bouclier de l_Oronte", persistent = true })
  luaunit.assertFalse(sent[2].campaign.persistent)
end

-- ---------------------------------------------------------------------------
-- TestVeafCampaignCapture (ticket 04)
-- ---------------------------------------------------------------------------
TestVeafCampaignCapture = {}

--- An object as world.searchObjects hands it over.
local function object(side, category, options)
  options = options or {}
  return {
    getDesc = function()
      return { category = category }
    end,
    getCoalition = function()
      return side
    end,
    isActive = function()
      return not options.inactive
    end,
    inAir = function()
      return options.inAir or false
    end,
    getName = function()
      return options.name or "some object"
    end,
    isExist = function()
      return not options.gone
    end,
    getLife = function()
      return options.life or 10
    end,
  }
end

local function groundUnit(side, options)
  return object(side, Unit.Category.GROUND_UNIT, options)
end

local BLUE, RED = coalition.side.BLUE, coalition.side.RED

function TestVeafCampaignCapture:setUp()
  setUpSuite(self)
  self.savedAirbase, self.savedCrates = Airbase.getByName, CTLDCrateManager
  self.airbaseCalls = {}
  local this = self
  Airbase.getByName = function(name)
    return {
      autoCapture = function(_, enabled)
        table.insert(this.airbaseCalls, { "autoCapture", name, enabled })
      end,
      setCoalition = function(_, side)
        table.insert(this.airbaseCalls, { "setCoalition", name, side })
      end,
    }
  end
  veafCampaign.data = {
    capture_seconds = 60,
    zones = {
      zoneEntry("Poti", "neutral", { airbase = "Poti" }),
      zoneEntry("Senaki", "red", { garrison = recordedGarrison("Senaki"), airbase = "Senaki-Kolkhi" }),
    },
  }
  veafCampaign.initialize()
  self.poti = veafCampaign.zones["Poti"]
end

function TestVeafCampaignCapture:tearDown()
  Airbase.getByName, CTLDCrateManager = self.savedAirbase, self.savedCrates
  dcs_mocks.searchObjectsObjects = {}
  tearDownSuite(self)
end

local function beats(count)
  for _ = 1, count do
    veafCampaign.beat()
  end
end

function TestVeafCampaignCapture:test_one_side_alone_runs_the_clock()
  dcs_mocks.searchObjectsObjects = { groundUnit(BLUE) }
  beats(3)
  luaunit.assertEquals(self.poti.entry.capture, { side = "blue", seconds = 30 })
  luaunit.assertEquals(self.poti.entry.owner, "neutral")
end

function TestVeafCampaignCapture:test_a_csar_pilot_neither_contests_nor_takes_a_zone()
  -- Menagh, 2026-11-16: an immortal red "Wounded Pilot" kept the zone contested until an admin destroyed him
  dcs_mocks.searchObjectsObjects = { groundUnit(BLUE), groundUnit(RED, { name = "Wounded Pilot #201080" }) }
  beats(3)
  luaunit.assertEquals(self.poti.entry.capture, { side = "blue", seconds = 30 })
  dcs_mocks.searchObjectsObjects = { groundUnit(RED, { name = "Wounded Pilot #201080" }) }
  beats(1)
  luaunit.assertNil(self.poti.entry.capture, "a pilot alone holds nothing")
end

function TestVeafCampaignCapture:test_the_clock_reaching_capture_seconds_captures_the_zone()
  dcs_mocks.searchObjectsObjects = { groundUnit(BLUE) }
  beats(6)
  local entry = self.poti.entry
  luaunit.assertEquals(entry.owner, "blue")
  luaunit.assertNil(entry.capture)
  -- the new owner's garrison is drawn and spawned at once
  luaunit.assertEquals(self.casCalls[1].side, BLUE)
  luaunit.assertNotNil(entry.garrison)
  luaunit.assertNotNil(submitted()["Poti garrison"])
  -- each side hears it from its own command (2026-11-16: "the announcements say nothing of the side")
  luaunit.assertEquals(#dcs_mocks.messagesContaining(veaf.t("campaign.speaker.blue") .. "Poti"), 1)
  luaunit.assertEquals(#dcs_mocks.messagesContaining(veaf.t("campaign.speaker.red") .. "Poti"), 1)
end

function TestVeafCampaignCapture:test_only_a_neutral_zone_can_be_captured()
  dcs_mocks.searchObjectsObjects = { groundUnit(BLUE) }
  beats(10)
  luaunit.assertEquals(veafCampaign.zones["Senaki"].entry.owner, "red")
  luaunit.assertNil(veafCampaign.zones["Senaki"].entry.capture)
end

function TestVeafCampaignCapture:test_both_sides_present_stop_the_clock()
  dcs_mocks.searchObjectsObjects = { groundUnit(BLUE) }
  beats(3)
  dcs_mocks.searchObjectsObjects = { groundUnit(BLUE), groundUnit(RED) }
  beats(10)
  luaunit.assertEquals(self.poti.entry.capture, { side = "blue", seconds = 30 })
  luaunit.assertEquals(self.poti.entry.owner, "neutral")
end

function TestVeafCampaignCapture:test_everyone_gone_cancels_the_capture()
  dcs_mocks.searchObjectsObjects = { groundUnit(BLUE) }
  beats(3)
  dcs_mocks.searchObjectsObjects = {}
  beats(1)
  luaunit.assertNil(self.poti.entry.capture)
end

function TestVeafCampaignCapture:test_the_other_side_alone_starts_its_own_clock()
  dcs_mocks.searchObjectsObjects = { groundUnit(BLUE) }
  beats(3)
  dcs_mocks.searchObjectsObjects = { groundUnit(RED) }
  beats(1)
  luaunit.assertEquals(self.poti.entry.capture, { side = "red", seconds = 10 })
end

function TestVeafCampaignCapture:test_aircraft_in_flight_never_hold_ground()
  dcs_mocks.searchObjectsObjects = {
    object(BLUE, Unit.Category.AIRPLANE),
    object(BLUE, Unit.Category.HELICOPTER, { inAir = true }),
  }
  beats(10)
  luaunit.assertNil(self.poti.entry.capture)
  luaunit.assertEquals(self.poti.entry.owner, "neutral")
end

function TestVeafCampaignCapture:test_a_landed_helicopter_holds_ground()
  dcs_mocks.searchObjectsObjects = { object(BLUE, Unit.Category.HELICOPTER, { inAir = false }) }
  beats(1)
  luaunit.assertEquals(self.poti.entry.capture.side, "blue")
end

function TestVeafCampaignCapture:test_a_late_activated_unit_does_not_hold_ground()
  dcs_mocks.searchObjectsObjects = { groundUnit(BLUE, { inactive = true }) }
  beats(1)
  luaunit.assertNil(self.poti.entry.capture)
end

function TestVeafCampaignCapture:test_the_wreck_of_a_dead_unit_does_not_contest_the_zone()
  -- a garrison destroyed, its wrecks still around: they must not stop the capture
  dcs_mocks.searchObjectsObjects = {
    groundUnit(BLUE),
    groundUnit(RED, { life = 0 }),
    groundUnit(RED, { gone = true }),
  }
  beats(1)
  luaunit.assertEquals(self.poti.entry.capture, { side = "blue", seconds = 10 })
end

function TestVeafCampaignCapture:test_who_holds_a_neutral_zone_is_said_when_it_changes()
  dcs_mocks.searchObjectsObjects = { groundUnit(BLUE, { name = "Abrams 1" }) }
  beats(1)
  luaunit.assertEquals(self.poti.presence, "blue (Abrams 1)")
  dcs_mocks.searchObjectsObjects = { groundUnit(BLUE, { name = "Abrams 1" }), groundUnit(RED, { name = "BMP 7" }) }
  beats(1)
  luaunit.assertEquals(self.poti.presence, "contested: blue (Abrams 1), red (BMP 7)")
  dcs_mocks.searchObjectsObjects = {}
  beats(1)
  luaunit.assertEquals(self.poti.presence, "nobody")
end

function TestVeafCampaignCapture:test_a_ctld_crate_holds_ground_and_another_static_does_not()
  CTLDCrateManager = {
    getInstance = function()
      return { crates = { ["CTLD crate 7"] = {} } }
    end,
  }
  dcs_mocks.searchObjectsObjects = { object(RED, -1, { name = "a fuel tank" }) }
  beats(1)
  luaunit.assertNil(self.poti.entry.capture)
  dcs_mocks.searchObjectsObjects = { object(RED, -1, { name = "CTLD crate 7" }) }
  beats(1)
  luaunit.assertEquals(self.poti.entry.capture.side, "red")
end

function TestVeafCampaignCapture:test_both_units_and_statics_are_searched_over_the_zone()
  beats(1)
  local poti = dcs_mocks.searchObjectsCalls[1]
  luaunit.assertEquals(poti.category, Object.Category.UNIT)
  luaunit.assertEquals(poti.volume.params.point, { x = 1000, y = 0, z = 2000 })
  luaunit.assertEquals(dcs_mocks.searchObjectsCalls[2].category, Object.Category.STATIC)
end

function TestVeafCampaignCapture:test_the_capturing_side_draws_its_own_garrison_not_the_declared_list()
  local poti = self.poti.entry
  poti.garrison_list, poti.declared_side = { "sa8", "shilka" }, "red"
  dcs_mocks.searchObjectsObjects = { groundUnit(BLUE) }
  beats(6)
  luaunit.assertEquals(poti.owner, "blue")
  luaunit.assertEquals(#self.casCalls, 1)
  luaunit.assertEquals(self.casCalls[1].side, BLUE)
end

function TestVeafCampaignCapture:test_a_garrison_drawn_after_a_capture_is_paid_from_the_reserve()
  veafCampaign.data.sides = { blue = { reserve = { armor = 5, air_defense = 0, transport = 1 } } }
  dcs_mocks.searchObjectsObjects = { groundUnit(BLUE) }
  beats(6)
  -- the spy draws a T-72B and a BMP-2, both armour
  luaunit.assertEquals(veafCampaign.data.sides.blue.reserve, { armor = 3, air_defense = 0, transport = 1 })
  luaunit.assertEquals(self.casCalls[1].size, 2)
end

function TestVeafCampaignCapture:test_an_empty_reserve_gives_the_smallest_draw()
  veafCampaign.data.sides = { blue = { reserve = { armor = 0, air_defense = 0, transport = 0 } } }
  veafCampaign.zones["Poti"].entry.size = { size = 4, defense = 3, armor = 2, long_range_sam = true }
  dcs_mocks.searchObjectsObjects = { groundUnit(BLUE) }
  beats(6)
  local call = self.casCalls[1]
  luaunit.assertEquals({ call.size, call.defense, call.armor }, { 1, 1, 1 })
  luaunit.assertEquals(#veafCampaign.zones["Poti"].entry.garrison, 1) -- no long-range battery
  luaunit.assertEquals(veafCampaign.data.sides.blue.reserve.armor, 0)
end

function TestVeafCampaignCapture:test_the_campaign_owns_its_airbases_from_the_start()
  luaunit.assertEquals(self.airbaseCalls, {
    { "autoCapture", "Poti", false },
    { "setCoalition", "Poti", coalition.side.NEUTRAL },
    { "autoCapture", "Senaki-Kolkhi", false },
    { "setCoalition", "Senaki-Kolkhi", RED },
  })
end

function TestVeafCampaignCapture:test_a_captured_airbase_follows_its_zone()
  dcs_mocks.searchObjectsObjects = { groundUnit(BLUE) }
  beats(6)
  luaunit.assertEquals(self.airbaseCalls[#self.airbaseCalls], { "setCoalition", "Poti", BLUE })
end

function TestVeafCampaignCapture:test_an_airbase_whose_zone_turns_neutral_turns_neutral()
  for index = 1, 3 do
    veafCampaign.onUnitDead(deadEvent("Senaki garrison #" .. index))
  end
  luaunit.assertEquals(self.airbaseCalls[#self.airbaseCalls], { "setCoalition", "Senaki-Kolkhi", coalition.side.NEUTRAL })
end

-- ---------------------------------------------------------------------------
-- TestVeafCampaignAssault — FEAT-OPPOSITION-SCALES-WITH-PLAYERS ticket 04: assault convoys in flight
-- ---------------------------------------------------------------------------
TestVeafCampaignAssault = {}

--- A convoy unit as Group:getUnits() and world.searchObjects hand it over, at a position that can be moved.
local function convoyUnit(name, typeName, x, z, side)
  local unit = { _name = name, _type = typeName, _alive = true, _x = x, _z = z, _side = side }
  function unit:getName()
    return self._name
  end
  function unit:getCoalition()
    return self._side
  end
  function unit:getDesc()
    return { category = Unit.Category.GROUND_UNIT }
  end
  function unit:isActive()
    return true
  end
  function unit:getTypeName()
    return self._type
  end
  function unit:isExist()
    return self._alive
  end
  function unit:getLife()
    return self._alive and 10 or 0
  end
  function unit:getPoint()
    return { x = self._x, y = 0, z = self._z }
  end
  return unit
end

function TestVeafCampaignAssault:setUp()
  setUpSuite(self)
  local this = self
  self.savedSpawn, self.savedNamedPoints, self.savedOpposition = veafSpawn, veafNamedPoints, veafOpposition
  self.savedUnits = veafUnits.DefaultPathfindingUnitType
  veafUnits.DefaultPathfindingUnitType = "Fixer"
  self.spawns, self.points, self.units = {}, {}, {}
  veafNamedPoints = {
    addPoint = function(name, point)
      this.points[name] = point
    end,
  }
  veafSpawn = {
    spawnConvoy = function(
      spot,
      name,
      _,
      radius,
      country,
      side,
      heading,
      spacing,
      speed,
      patrol,
      offroad,
      destination,
      defense,
      size,
      armor,
      _silent,
      _hiddenOnMFD,
      _itinerary,
      armorTypes
    )
      table.insert(this.spawns, {
        spot = spot,
        name = name,
        side = side,
        speed = speed,
        destination = destination,
        defense = defense,
        size = size,
        armor = armor,
        armorTypes = armorTypes,
      })
      local units = {
        convoyUnit(name .. " #1", "T-72B", spot.x, spot.z, side),
        convoyUnit(name .. " #2", "BMP-2", spot.x, spot.z, side),
        convoyUnit(name .. " #3", "Ural-375", spot.x, spot.z, side),
        convoyUnit(name .. " #4", "Fixer", spot.x, spot.z, side),
      }
      this.units[name] = units
      dcs_mocks.addGroup(name, {
        getUnits = function()
          return units
        end,
      })
      return name
    end,
  }
  veafOpposition = nil
  timer.setTime(0)
  veafCampaign.data = {
    capture_seconds = 60,
    assault_seconds = 600,
    zones = {
      zoneEntry("Kutaisi", "blue", { x = 0, z = 0, garrison = recordedGarrison("Kutaisi") }),
      zoneEntry("Poti", "neutral", { x = 10000, z = 0 }),
      zoneEntry("Senaki", "red", { x = 20000, z = 0, garrison = recordedGarrison("Senaki") }),
    },
    connections = { { "Kutaisi", "Poti" }, { "Poti", "Senaki" } },
    sides = {
      blue = { reserve = { armor = 6, air_defense = 2, transport = 3 } },
      red = { reserve = { armor = 6, air_defense = 2, transport = 3 } },
    },
  }
end

function TestVeafCampaignAssault:tearDown()
  veafSpawn, veafNamedPoints, veafOpposition = self.savedSpawn, self.savedNamedPoints, self.savedOpposition
  veafUnits.DefaultPathfindingUnitType = self.savedUnits
  dcs_mocks.searchObjectsObjects = {}
  tearDownSuite(self)
end

-- FIX-CAMPAIGN-CONVOY-SPEED: an assault drives at `assault_speed`, not at the supply convoys'
function TestVeafCampaignAssault:test_an_assault_drives_at_assault_speed()
  veafCampaign.data.dynamic = { assault_speed = 30, supply_speed = 80 }
  veafCampaign.initialize()
  veafCampaign.pendingAssaults["Poti|blue"] = nil
  timer.setTime(600)
  veafCampaign.beat()
  luaunit.assertEquals(self.spawns[1].speed, 30)
end

function TestVeafCampaignAssault:test_a_neutral_zone_at_the_start_is_the_target_of_both_neighbours()
  veafCampaign.initialize()
  local red, blue = veafCampaign.pendingAssaults["Poti|red"], veafCampaign.pendingAssaults["Poti|blue"]
  luaunit.assertEquals({ red.from, red.at }, { "Senaki", 600 })
  luaunit.assertEquals({ blue.from, blue.at }, { "Kutaisi", 600 })
end

-- FIX-CAPTURE-ZONE-MEMBERSHIP ticket 04: strong enough to fight, an assault drives into the zone it was sent to.
function TestVeafCampaignAssault:test_the_convoy_s_watch_knows_the_zone_it_is_sent_to_take()
  local saved, objectives = veafGroundAI, {}
  veafGroundAI = {
    setConvoyObjective = function(groupName, point)
      objectives[groupName] = point
    end,
  }
  veafCampaign.initialize()
  veafCampaign.pendingAssaults["Poti|blue"] = nil
  timer.setTime(600)
  veafCampaign.beat()
  veafGroundAI = saved
  local objective = objectives[veafCampaign.convoys[1].name]
  luaunit.assertNotNil(objective)
  luaunit.assertEquals({ objective.x, objective.z }, { 10000, 0 }, "Poti's centre")
end

-- FIX-CAPTURE-ZONE-MEMBERSHIP ticket 02: the blue convoy halted 2.04 to 2.08 km from Poti's centre, and
-- whether its road ends there could not be read anywhere. Its departure now says where its road ends.
function TestVeafCampaignAssault:test_the_departure_says_where_the_convoy_s_road_ends()
  local spawnConvoy = veafSpawn.spawnConvoy
  veafSpawn.spawnedConvoys = {}
  veafSpawn.spawnConvoy = function(spot, name, ...)
    local groupName = spawnConvoy(spot, name, ...)
    veafSpawn.spawnedConvoys[groupName] = {
      route = { {}, {}, { name = "END", x = 12040, y = 0 }, { name = "T_END", x = 10000, y = 0, action = "Diamond" } },
    }
    return groupName
  end
  veafCampaign.initialize()
  veafCampaign.pendingAssaults["Poti|red"] = nil
  timer.setTime(600)
  veafCampaign.beat()
  local line = dcs_mocks.findLog("its road ends 2040 m from %[Poti%]'s centre %(radius 2000%), then Diamond to the centre")[1]
  luaunit.assertNotNil(line, "the road's end, measured, in dcs.log")
end

function TestVeafCampaignAssault:test_nothing_leaves_before_the_delay()
  veafCampaign.initialize()
  timer.setTime(599)
  veafCampaign.beat()
  luaunit.assertEquals(#self.spawns, 0)
end

function TestVeafCampaignAssault:test_the_convoy_leaves_on_the_road_to_its_target_paid_from_the_reserve()
  veafCampaign.initialize()
  veafCampaign.pendingAssaults["Poti|blue"] = nil
  timer.setTime(600)
  veafCampaign.beat()
  luaunit.assertEquals(#self.spawns, 1)
  local spawn = self.spawns[1]
  luaunit.assertEquals({ spawn.side, spawn.destination, spawn.spot.x }, { coalition.side.RED, "CAMPAIGN Poti", 20000 })
  luaunit.assertEquals(self.points["CAMPAIGN Poti"].x, 10000)
  local record = veafCampaign.convoys[1]
  luaunit.assertEquals({ record.side, record.from, record.to }, { "red", "Senaki", "Poti" })
  -- the pathfinding unit a spawned convoy carries is not counted, nor paid for
  luaunit.assertEquals(record.sent, { "BMP-2", "T-72B", "Ural-375" })
  luaunit.assertEquals(veafCampaign.data.sides.red.reserve, { armor = 4, air_defense = 2, transport = 2 })
  local told = dcs_mocks.messagesContaining("Senaki")
  luaunit.assertEquals(#told, 1, "its own side is told at once; the other one hears it later")
  luaunit.assertEquals(told[1].target, coalition.side.RED)
end

-- FIX-ASSAULT-CONVOY-FINDINGS ticket 04: on Kolkhida, 2026-10-08, both convoys came out as air defence and
-- trucks, no tank — "c'était effectivement déjà comme ça dans tous les tests". An assault is tanks and IFVs
-- of its side and era, as many as its source zone's class says, with at most a gun or two of air defence.
function TestVeafCampaignAssault:test_an_assault_is_tanks_and_ifvs_of_its_side_and_era()
  local classes = {
    outpost = { size = 1, defense = 1, armor = 1, long_range_sam = false },
    airfield = { size = 1, defense = 3, armor = 2, long_range_sam = true },
  }
  local expected = { outpost = 4, airfield = 6 }
  local savedEra = veaf.config.era
  for _, era in ipairs({ veaf.ERA.MODERN, veaf.ERA.COLD_WAR }) do
    veaf.config.era = era
    for _, side in ipairs({ coalition.side.BLUE, coalition.side.RED }) do
      local allowed = {}
      for level = 1, 5 do
        for _, typeName in ipairs(veafCasMission.ARMOR_TYPES[side][era][level]) do
          allowed[typeName] = true
        end
      end
      for className, size in pairs(classes) do
        local label = string.format("era %s, side %d, %s", era, side, className)
        local armor = veafCampaign.composeAssaultArmor(side, size)
        luaunit.assertEquals(#armor, expected[className], label)
        for _, typeName in ipairs(armor) do
          luaunit.assertTrue(allowed[typeName], label .. ": " .. typeName .. " is of that side and era")
          local attributes = veafUnits.findDcsUnit(typeName).attribute
          luaunit.assertTrue(attributes.Tanks or attributes.IFV, label .. ": " .. typeName .. " is a tank or an IFV")
        end
      end
    end
  end
  veaf.config.era = savedEra
end

function TestVeafCampaignAssault:test_the_assault_brings_its_armour_and_light_air_defence_to_the_spawn()
  veafCampaign.data.zones[3].size = { size = 1, defense = 3, armor = 2, long_range_sam = true }
  veafCampaign.initialize()
  veafCampaign.pendingAssaults["Poti|blue"] = nil
  timer.setTime(600)
  veafCampaign.beat()
  local spawn = self.spawns[1]
  luaunit.assertEquals(#spawn.armorTypes, 6)
  luaunit.assertEquals(spawn.defense, 1, "a gun or two, never the airfield's missiles")
  luaunit.assertEquals(spawn.size, veafCampaign.ASSAULT_TRUCKS)
end

--- Send the red convoy from Senaki at 600 s, with the axis lines and arrows recorded from then on.
local function sendRedConvoyRecordingDrawings(test)
  veafCampaign.initialize()
  test.savedArrow, test.savedLine = trigger.action.arrowToAll, trigger.action.lineToAll
  test.arrows, test.lines = 0, {}
  trigger.action.arrowToAll = function()
    test.arrows = test.arrows + 1
  end
  trigger.action.lineToAll = function(coalitionSide, id, startPoint, endPoint, color)
    table.insert(test.lines, { coalition = coalitionSide, id = id, startPoint = startPoint, endPoint = endPoint, color = color })
  end
  veafCampaign.pendingAssaults["Poti|blue"] = nil
  timer.setTime(600)
  veafCampaign.beat()
end

local function restoreDrawings(test)
  trigger.action.arrowToAll, trigger.action.lineToAll = test.savedArrow, test.savedLine
end

-- FIX-CAMPAIGN-ARROW-ALTITUDE: on the F10 map an `arrowToAll` axis slid away from its points as the map
-- was panned, at sea level or on the terrain alike. The axis is a line in the side's colour over the
-- link, the primitive the links themselves use and that holds still.
-- FEAT-CAMPAIGN-INTEL-DELAY: drawn for its own side only when it leaves.
function TestVeafCampaignAssault:test_the_axis_is_a_line_in_the_side_colour_for_its_own_side()
  sendRedConvoyRecordingDrawings(self)
  restoreDrawings(self)
  luaunit.assertEquals(self.arrows, 0)
  luaunit.assertEquals(#self.lines, 1)
  luaunit.assertEquals(self.lines[1].coalition, coalition.side.RED)
  luaunit.assertEquals({ self.lines[1].startPoint.x, self.lines[1].endPoint.x }, { 20000, 10000 })
  luaunit.assertEquals(self.lines[1].color, veafCampaign.AXIS_COLORS.red)
  luaunit.assertEquals(self.lines[1].id, veafCampaign.convoys[1].axisId)
end

-- 2026-11-16: in a persistent campaign the other side hears of a convoy when it leaves; told 20 minutes later, it
-- read as the cause of a capture a helicopter made in the same second
function TestVeafCampaignAssault:test_a_persistent_campaign_tells_the_other_side_at_once()
  veafCampaign.initialize()
  veafCampaign.data.persistent = true
  veafCampaign.pendingAssaults["Poti|blue"] = nil
  timer.setTime(600)
  veafCampaign.launchDueAssaults(600)
  local told = dcs_mocks.messagesContaining(veaf.t("campaign.speaker.intel"))
  luaunit.assertEquals(#told, 1)
  luaunit.assertEquals(told[1].target, coalition.side.BLUE)
  veafCampaign.data.persistent = nil
end

-- FEAT-CAMPAIGN-INTEL-DELAY: the other side learns of a convoy `intel_seconds` after it left (1200 by
-- default) — the message and the line on its map together, as intelligence would bring them.
function TestVeafCampaignAssault:test_the_other_side_hears_of_it_after_the_intelligence_delay()
  sendRedConvoyRecordingDrawings(self)
  timer.setTime(600 + veafCampaign.INTEL_SECONDS - 1)
  veafCampaign.beat()
  luaunit.assertEquals(#dcs_mocks.messagesContaining("Senaki"), 1, "nothing for blue yet")
  luaunit.assertEquals(#self.lines, 1)
  timer.setTime(600 + veafCampaign.INTEL_SECONDS)
  veafCampaign.beat()
  veafCampaign.beat()
  restoreDrawings(self)
  local told = dcs_mocks.messagesContaining("Senaki")
  luaunit.assertEquals(#told, 2, "blue hears of it once")
  luaunit.assertEquals(told[2].target, coalition.side.BLUE)
  luaunit.assertEquals(#self.lines, 2)
  luaunit.assertEquals(self.lines[2].coalition, coalition.side.BLUE)
  luaunit.assertEquals(self.lines[2].color, veafCampaign.AXIS_COLORS.red)
  luaunit.assertEquals(self.lines[2].id, veafCampaign.convoys[1].intelAxisId)
end

function TestVeafCampaignAssault:test_the_campaign_sets_its_own_intelligence_delay()
  veafCampaign.data.intel_seconds = 0
  sendRedConvoyRecordingDrawings(self)
  restoreDrawings(self)
  luaunit.assertEquals(#dcs_mocks.messagesContaining("Senaki"), 2)
  luaunit.assertEquals(#self.lines, 2)
end

function TestVeafCampaignAssault:test_a_convoy_destroyed_before_the_delay_is_never_reported_and_leaves_no_line()
  sendRedConvoyRecordingDrawings(self)
  local record = veafCampaign.convoys[1]
  local axisId = record.axisId
  for _, unit in ipairs(self.units[record.name]) do
    unit._alive = false
  end
  timer.setTime(600 + veafCampaign.INTEL_SECONDS)
  veafCampaign.beat()
  restoreDrawings(self)
  luaunit.assertEquals(#dcs_mocks.messagesContaining("Senaki"), 1)
  luaunit.assertEquals(#self.lines, 1)
  luaunit.assertTrue(record.ended)
  luaunit.assertEquals(dcs_mocks.marksRemoved[#dcs_mocks.marksRemoved], axisId, "its own side's line is removed")
end

function TestVeafCampaignAssault:test_a_bigger_opposition_attacks_earlier()
  veafOpposition = {
    getLevel = function()
      return 8
    end,
  }
  veafCampaign.initialize()
  luaunit.assertEquals(veafCampaign.pendingAssaults["Poti|red"].at, 300)
end

function TestVeafCampaignAssault:test_the_campaign_can_turn_the_rule_off()
  veafCampaign.data.assault_convoys = false
  veafCampaign.initialize()
  luaunit.assertNil(next(veafCampaign.pendingAssaults))
end

function TestVeafCampaignAssault:test_a_zone_that_falls_neutral_is_counter_attacked()
  veafCampaign.data.zones[2].owner = "red"
  veafCampaign.data.zones[2].garrison = recordedGarrison("Poti")
  veafCampaign.initialize()
  luaunit.assertNil(next(veafCampaign.pendingAssaults))
  timer.setTime(100)
  for index = 1, 3 do
    veafCampaign.onUnitDead(deadEvent("Kutaisi garrison #" .. index))
  end
  luaunit.assertEquals(veafCampaign.zones["Kutaisi"].entry.owner, "neutral")
  local pending = veafCampaign.pendingAssaults["Kutaisi|red"]
  luaunit.assertEquals({ pending.from, pending.at }, { "Poti", 700 })
end

function TestVeafCampaignAssault:test_one_convoy_at_a_time_per_side_and_target()
  veafCampaign.initialize()
  timer.setTime(600)
  veafCampaign.beat()
  veafCampaign.planAssaults(veafCampaign.zones["Poti"], 700)
  luaunit.assertNil(veafCampaign.pendingAssaults["Poti|red"], "a red convoy is already on its way")
end

function TestVeafCampaignAssault:test_an_empty_reserve_sends_nothing()
  veafCampaign.data.sides.red.reserve = { armor = 0, air_defense = 0, transport = 0 }
  veafCampaign.initialize()
  timer.setTime(600)
  veafCampaign.beat()
  for _, spawn in ipairs(self.spawns) do
    luaunit.assertNotEquals(spawn.side, coalition.side.RED)
  end
end

function TestVeafCampaignAssault:test_the_dead_of_a_convoy_are_in_the_state()
  veafCampaign.initialize()
  veafCampaign.pendingAssaults["Poti|blue"] = nil
  timer.setTime(600)
  veafCampaign.beat()
  local name = veafCampaign.convoys[1].name
  self.units[name][1]._alive = false
  local state = veafCampaign.stateTable()
  luaunit.assertEquals(state.convoys[1].sent, { "BMP-2", "T-72B", "Ural-375" })
  luaunit.assertEquals(state.convoys[1].alive, { "BMP-2", "Ural-375" })
  self.units[name][2]._alive, self.units[name][3]._alive = false, false
  veafCampaign.beat()
  luaunit.assertTrue(veafCampaign.convoys[1].ended)
  luaunit.assertEquals(veafCampaign.convoys[1].alive, {})
end

function TestVeafCampaignAssault:test_a_convoy_that_takes_the_zone_becomes_its_garrison()
  veafCampaign.initialize()
  veafCampaign.pendingAssaults["Poti|blue"] = nil
  timer.setTime(600)
  veafCampaign.beat()
  local record = veafCampaign.convoys[1]
  for _, unit in ipairs(self.units[record.name]) do
    unit._x = 10050 -- arrived in Poti
  end
  self.units[record.name][3]._alive = false
  dcs_mocks.searchObjectsObjects = self.units[record.name] -- what DCS finds in Poti
  self.casCalls = {}
  veafCampaign.zones["Poti"]:capturedBy("red")
  local garrison = veafCampaign.zones["Poti"].entry.garrison
  luaunit.assertEquals(#self.casCalls, 0, "no second draw: the convoy was paid for when it left")
  luaunit.assertEquals(#garrison[1].units, 2)
  luaunit.assertEquals(record.absorbed, { "BMP-2", "T-72B" })
  luaunit.assertTrue(record.ended)
  -- its units keep their names, and their loss is the zone's
  veafCampaign.onUnitDead(deadEvent(record.name .. " #1"))
  luaunit.assertEquals(veafCampaign.zones["Poti"]:countUnits(), 1)
end

-- FIX-ASSAULT-CONVOY-FINDINGS ticket 03: Poti, taken by the blue convoy, drew a garrison anyway, and nothing
-- in dcs.log said why. The capture now says, for each convoy it looks at, why it is or is not absorbed.
function TestVeafCampaignAssault:test_the_capture_logs_why_each_convoy_is_or_is_not_absorbed()
  veafCampaign.initialize()
  veafCampaign.pendingAssaults["Poti|blue"] = nil
  timer.setTime(600)
  veafCampaign.beat()
  local record = veafCampaign.convoys[1]
  veafCampaign.zones["Poti"]:capturedBy("red") -- the convoy is still in Senaki, 10 km away
  luaunit.assertEquals(#self.casCalls, 1)
  local line = dcs_mocks.findLog("zone %[Poti%]: convoy %[" .. record.name:gsub("%p", "%%%0") .. "%]")[1]
  luaunit.assertNotNil(line, "the convoy looked at is logged")
  luaunit.assertStrContains(
    line.text,
    "of red, ended nil, group exists, 3 unit(s) alive, 0 inside, nearest 10000 m from the centre (radius 2000)"
  )
  luaunit.assertEquals(#dcs_mocks.findLog("no assault convoy of red in it, its garrison is drawn from the reserve"), 1)
end

-- FIX-CAPTURE-ZONE-MEMBERSHIP ticket 01: on Kolkhida, 2026-10-08, world.searchObjects returned the blue
-- convoy's nine units 2036 to 2077 m from the centre of Poti's 2000 m zone. They took it, and the absorption,
-- measuring the exact distance, found none of them in it: a 24-unit garrison was drawn from the reserve.
local function placeAtTheEdge(units)
  for index, unit in ipairs(units) do
    unit._x = 10000 + 2036 + (index - 1) * 13 -- 2036 to 2075 m from Poti's centre, radius 2000
  end
end

function TestVeafCampaignAssault:test_the_units_that_took_the_zone_become_its_garrison()
  veafCampaign.initialize()
  veafCampaign.pendingAssaults["Poti|blue"] = nil
  timer.setTime(600)
  veafCampaign.beat()
  local record = veafCampaign.convoys[1]
  placeAtTheEdge(self.units[record.name])
  dcs_mocks.searchObjectsObjects = self.units[record.name] -- the search overshoots its sphere
  self.casCalls = {}
  local reserve = veaf.deepCopy(veafCampaign.data.sides.red.reserve)
  local poti = veafCampaign.zones["Poti"]
  poti:checkCapture(veafCampaign.data.capture_seconds)
  luaunit.assertEquals(poti.entry.owner, "red", "the convoy took the zone")
  luaunit.assertEquals(#self.casCalls, 0, "nothing drawn from the reserve")
  luaunit.assertEquals(record.absorbed, { "BMP-2", "T-72B", "Ural-375" })
  luaunit.assertEquals(#poti.entry.garrison[1].units, 3)
  luaunit.assertEquals(veafCampaign.data.sides.red.reserve, reserve, "the convoy was paid for when it left")
end

function TestVeafCampaignAssault:test_a_unit_the_search_does_not_find_is_not_in_the_zone()
  veafCampaign.initialize()
  veafCampaign.pendingAssaults["Poti|blue"] = nil
  timer.setTime(600)
  veafCampaign.beat()
  local record = veafCampaign.convoys[1]
  local units = self.units[record.name]
  for _, unit in ipairs(units) do
    unit._x = 10050 -- inside by the exact distance
  end
  dcs_mocks.searchObjectsObjects = { units[1] } -- but DCS found only the tank
  veafCampaign.zones["Poti"]:capturedBy("red")
  luaunit.assertEquals(record.absorbed, { "T-72B" }, "the units that held the zone, and only them")
end

function TestVeafCampaignAssault:test_without_a_convoy_there_the_capture_draws_a_garrison()
  veafCampaign.initialize()
  veafCampaign.zones["Poti"]:capturedBy("blue")
  luaunit.assertEquals(#self.casCalls, 1)
end

function TestVeafCampaignAssault:test_blue_orders_an_assault_from_the_menu()
  veafCampaign.initialize()
  veafCampaign.orderAssault({ "Kutaisi", "Poti" })
  luaunit.assertEquals(#self.spawns, 1)
  luaunit.assertEquals(self.spawns[1].side, coalition.side.BLUE)
  veafCampaign.orderAssault({ "Kutaisi", "Poti" })
  luaunit.assertEquals(#self.spawns, 1, "one convoy at a time to the same target")
end

function TestVeafCampaignAssault:test_blue_cannot_order_from_a_zone_it_does_not_hold()
  veafCampaign.initialize()
  veafCampaign.orderAssault({ "Senaki", "Poti" })
  luaunit.assertEquals(#self.spawns, 0)
end

function TestVeafCampaignAssault:test_an_assault_whose_start_zone_was_lost_does_not_leave()
  veafCampaign.initialize()
  veafCampaign.zones["Senaki"].entry.owner = "blue"
  timer.setTime(600)
  veafCampaign.launchDueAssaults(600)
  for _, spawn in ipairs(self.spawns) do
    luaunit.assertNotEquals(spawn.side, coalition.side.RED)
  end
end

function TestVeafCampaignAssault:test_the_blue_menu_lists_each_blue_zone_towards_each_neighbour_it_does_not_hold()
  veaf.config.language = "en"
  veafCampaign.initialize()
  local titles = {}
  for _, command in ipairs(veafCampaign.assaultPath.commands or {}) do
    table.insert(titles, command.title)
  end
  luaunit.assertEquals(titles, { "Kutaisi to Poti" })
  luaunit.assertEquals(veafCampaign.assaultPath.commands[1].isSecured, true)
end

-- FIX-CAMPAIGN-NAMES-AND-BRIEFING-SECTIONS 01
function TestVeafCampaignAssault:test_the_blue_menu_names_a_zone_by_its_label()
  veaf.config.language = "en"
  veafCampaign.initialize()
  veafCampaign.zones["Poti"].entry.label = "Port of Poti"
  veafCampaign.buildAssaultMenu()
  local command = veafCampaign.assaultPath.commands[1]
  luaunit.assertEquals(command.title, "Kutaisi to Port of Poti")
  luaunit.assertEquals(command.parameters, { "Kutaisi", "Poti" })
end

-- ---------------------------------------------------------------------------
-- TestVeafCampaignGarrisonWander — the vehicles of a zone garrison drive about it and scatter under attack
-- (FIX-CAMPAIGN-REX-FIELD-REPORTS 01)
-- ---------------------------------------------------------------------------
TestVeafCampaignGarrisonWander = { setUp = setUpSuite, tearDown = tearDownSuite }

--- A persistent campaign data table, with the garrison setting (behaviour "wander" by default).
local function persistentData(zones, garrison)
  return { persistent = true, zones = zones, dynamic = { garrison = garrison } }
end

--- A recorded group whose units stand at the given places: `{ type, x, z }`.
local function groupAt(name, units)
  local group = { name = name, units = {} }
  for _, unit in ipairs(units) do
    table.insert(group.units, { type = unit[1], x = unit[2], z = unit[3], heading = 0, alive = true })
  end
  return group
end

--- Five vehicles of two platoons 500 m apart, a Shilka and a soldier, in one group.
local function mixedGroup()
  return groupAt("Hatay garrison", {
    { "T-72B", 0, 0 },
    { "BMP-2", 10, 0 },
    { "T-72B", 500, 500 },
    { "BMP-2", 510, 500 },
    { "Ural-375", 520, 500 },
    { "ZSU-23-4 Shilka", 30, 30 },
    { "Soldier M4", 40, 40 },
  })
end

local function wanderZone(garrisonGroups, garrison)
  veafCampaign.data = persistentData({}, garrison)
  return VeafCampaignZone:new(zoneEntry("Hatay", "blue", { garrison = garrisonGroups, radius = 2000 }))
end

local function namesIn(group)
  local names = {}
  for _, unit in ipairs(group) do
    table.insert(names, unit.name)
  end
  return names
end

function TestVeafCampaignGarrisonWander:test_the_vehicles_are_told_from_infantry_air_defence_and_unknown_types()
  for _, typeName in ipairs({ "T-72B", "BMP-2", "Ural-375" }) do
    luaunit.assertTrue(veafCampaign.isMobileType(typeName), typeName)
  end
  for _, typeName in ipairs({ "Soldier M4", "ZSU-23-4 Shilka", "Gepard", "Hawk ln", "not a unit" }) do
    luaunit.assertFalse(veafCampaign.isMobileType(typeName), typeName)
  end
end

function TestVeafCampaignGarrisonWander:test_vehicles_drawn_together_form_a_platoon_and_a_platoon_has_a_limit()
  local near = {}
  for index = 1, 8 do
    table.insert(near, { x = index, y = 0 })
  end
  local clusters = veafCampaign.clusterUnits(near)
  luaunit.assertEquals({ #clusters[1], #clusters[2] }, { veafCampaign.MOBILE_CLUSTER_SIZE, 2 })
  local apart = veafCampaign.clusterUnits({ { x = 0, y = 0 }, { x = 500, y = 0 }, { x = 5, y = 5 } })
  luaunit.assertEquals({ #apart, #apart[1], #apart[2] }, { 2, 2, 1 })
end

function TestVeafCampaignGarrisonWander:test_a_wander_target_stays_near_home_and_inside_the_zone()
  local home, center, range, radius = { x = 700, z = 0 }, { x = 0, z = 0 }, 400, 1000
  for angle = 0, 10 do
    for distance = 0, 10 do
      local target = veafCampaign.wanderTarget(home, range, center, radius, angle / 10, distance / 10)
      luaunit.assertTrue(math.sqrt((target.x - home.x) ^ 2 + (target.z - home.z) ^ 2) <= range + 0.001)
      luaunit.assertTrue(math.sqrt(target.x ^ 2 + target.z ^ 2) <= radius * veafCampaign.WANDER_ZONE_FRACTION + 0.001)
    end
  end
end

function TestVeafCampaignGarrisonWander:test_the_pause_between_two_moves_varies_by_half()
  luaunit.assertEquals(veafCampaign.nextWanderDelay(600, 0), 300)
  luaunit.assertEquals(veafCampaign.nextWanderDelay(600, 1), 900)
end

function TestVeafCampaignGarrisonWander:test_the_vehicles_leave_the_main_group_and_keep_their_names()
  local zone = wanderZone({ mixedGroup() })
  zone:spawnGroup(1)
  local groups = submitted()
  luaunit.assertEquals(namesIn(groups["Hatay garrison"]), { "Hatay garrison #6", "Hatay garrison #7" })
  luaunit.assertEquals(namesIn(groups["Hatay garrison - mobile 1"]), { "Hatay garrison #1", "Hatay garrison #2" })
  luaunit.assertEquals(namesIn(groups["Hatay garrison - mobile 2"]), { "Hatay garrison #3", "Hatay garrison #4", "Hatay garrison #5" })
  -- a loss is still read against the record of the zone
  luaunit.assertEquals(veafCampaign.unitIndex["Hatay garrison #3"].unit, 3)
end

function TestVeafCampaignGarrisonWander:test_static_leaves_the_group_whole()
  local zone = wanderZone({ mixedGroup() }, { behaviour = "static" })
  luaunit.assertEquals(zone:spawnGroup(1), 7)
  luaunit.assertEquals(#submitted()["Hatay garrison"], 7)
  luaunit.assertNil(zone.mobileGroups)
  luaunit.assertEquals(zone:wanderGarrison(100000), 0)
  luaunit.assertEquals(#dcs_mocks.tasksSet, 0)
end

function TestVeafCampaignGarrisonWander:test_a_campaign_that_is_not_persistent_never_wanders()
  local zone = wanderZone({ mixedGroup() })
  veafCampaign.data.persistent = false
  zone:spawnGroup(1)
  luaunit.assertEquals(#submitted()["Hatay garrison"], 7)
  luaunit.assertNil(zone.mobileGroups)
end

function TestVeafCampaignGarrisonWander:test_a_sam_site_does_not_drive_about()
  local zone = wanderZone({ groupAt("Hatay SAM", { { "T-72B", 0, 0 }, { "BMP-2", 5, 0 } }) })
  zone:spawnGroup(1)
  luaunit.assertEquals(#submitted()["Hatay SAM"], 2)
  luaunit.assertNil(zone.mobileGroups)
end

function TestVeafCampaignGarrisonWander:test_a_platoon_scatters_when_attacked_for_the_time_set()
  dcs_mocks.addGroup("Hatay garrison - mobile 1", {})
  local zone = wanderZone({ mixedGroup() }, { disperse_seconds = 45 })
  zone:spawnGroup(1)
  local set = nil
  for _, option in ipairs(dcs_mocks.optionsSet) do
    if option.group == "Hatay garrison - mobile 1" and option.id == AI.Option.Ground.id.DISPERSE_ON_ATTACK then
      set = option.value
    end
  end
  luaunit.assertEquals(set, 45)
end

--- A zone with its platoons spawned and each of them known to the mock world, `size.n` units strong.
local function zoneWithPlatoons(sizes, garrison)
  for name, size in pairs(sizes) do
    dcs_mocks.addGroup(name, {
      getSize = function()
        return size.n
      end,
    })
  end
  local zone = wanderZone({ mixedGroup() }, garrison)
  zone:spawnGroup(1)
  return zone
end

function TestVeafCampaignGarrisonWander:test_a_platoon_whose_time_has_come_drives_to_a_point_of_the_zone()
  local sizes = { ["Hatay garrison - mobile 1"] = { n = 2 }, ["Hatay garrison - mobile 2"] = { n = 3 } }
  local zone = zoneWithPlatoons(sizes, { pause = 600, wander_range = 300 })
  luaunit.assertEquals(zone:wanderGarrison(0), 0) -- not yet
  luaunit.assertEquals(zone:wanderGarrison(100000), 2)
  luaunit.assertEquals(#dcs_mocks.tasksSet, 2)
  local center = zone:getCenter()
  for _, set in ipairs(dcs_mocks.tasksSet) do
    local points = set.task.params.route.points
    luaunit.assertEquals(#points, 2)
    luaunit.assertEquals(points[2].action, "Off Road")
    luaunit.assertTrue(
      math.sqrt((points[2].x - center.x) ^ 2 + (points[2].y - center.z) ^ 2) <= 2000 * veafCampaign.WANDER_ZONE_FRACTION + 0.001
    )
  end
  -- and is not sent again at once
  luaunit.assertEquals(zone:wanderGarrison(100001), 0)
end

function TestVeafCampaignGarrisonWander:test_a_platoon_that_lost_a_unit_scatters_and_stays_put_for_a_while()
  local sizes = { ["Hatay garrison - mobile 1"] = { n = 1 }, ["Hatay garrison - mobile 2"] = { n = 3 } }
  local zone = zoneWithPlatoons(sizes, { pause = 600, disperse_seconds = 90 })
  luaunit.assertEquals(zone:wanderGarrison(100000), 1) -- only the platoon with its three units
  luaunit.assertEquals(dcs_mocks.tasksSet[1].group, "Hatay garrison - mobile 2")
  -- the hurt one waits twice the time it scatters for
  luaunit.assertTrue(zone.mobileGroups[1].nextAt >= 100000 + 2 * 90)
end

-- #1568: a bomber's aim is read when it spawns; a platoon that left afterwards would not be under its bombs
function TestVeafCampaignGarrisonWander:test_no_platoon_leaves_while_a_raid_is_out_against_the_zone()
  local sizes = { ["Hatay garrison - mobile 1"] = { n = 2 }, ["Hatay garrison - mobile 2"] = { n = 3 } }
  local zone = zoneWithPlatoons(sizes)
  local saved, raid = veafCampaignOps, { target = "Hatay" }
  veafCampaignOps = {
    raidOn = function(target)
      return target.name == raid.target and raid or nil
    end,
  }
  local during = zone:wanderGarrison(100000)
  raid = {}
  local after = zone:wanderGarrison(100000)
  veafCampaignOps = saved
  luaunit.assertEquals(during, 0)
  luaunit.assertEquals(after, 2)
end

function TestVeafCampaignGarrisonWander:test_a_sleeping_zone_sends_nothing()
  local sizes = { ["Hatay garrison - mobile 1"] = { n = 2 }, ["Hatay garrison - mobile 2"] = { n = 3 } }
  local zone = zoneWithPlatoons(sizes)
  zone:sleep("test")
  luaunit.assertNil(zone.mobileGroups)
  luaunit.assertEquals(zone:wanderGarrison(100000), 0)
end

function TestVeafCampaignGarrisonWander:test_the_record_does_not_depend_on_where_a_vehicle_stands()
  local sizes = { ["Hatay garrison - mobile 1"] = { n = 2 }, ["Hatay garrison - mobile 2"] = { n = 3 } }
  local zone = zoneWithPlatoons(sizes)
  local before = {}
  for _, unit in ipairs(zone.entry.garrison[1].units) do
    table.insert(before, { unit.x, unit.z })
  end
  zone:wanderGarrison(100000)
  veafCampaign.onUnitDead(deadEvent("Hatay garrison #3"))
  -- a vehicle that drove about is a loss of the zone like any other, and counts once
  luaunit.assertEquals({ zone:countUnits() }, { 6, 7 })
  luaunit.assertFalse(zone.entry.garrison[1].units[3].alive)
  for index, unit in ipairs(zone.entry.garrison[1].units) do
    luaunit.assertEquals({ unit.x, unit.z }, before[index])
  end
end

function TestVeafCampaignGarrisonWander:test_a_dead_vehicle_comes_back_at_its_recorded_place_whatever_the_platoon_did()
  local sizes = { ["Hatay garrison - mobile 1"] = { n = 2 }, ["Hatay garrison - mobile 2"] = { n = 3 } }
  local zone = zoneWithPlatoons(sizes)
  zone.entry.garrison[1].units[3].alive = false
  zone:wanderGarrison(100000)
  dcs_mocks.groupsAdded = {}
  luaunit.assertTrue(zone:reinforce())
  luaunit.assertTrue(zone.entry.garrison[1].units[3].alive)
  local revived = submitted()["Hatay garrison +1"]
  luaunit.assertEquals(namesIn(revived), { "Hatay garrison #3" })
  local unit = zone.entry.garrison[1].units[3]
  luaunit.assertEquals({ revived[1].x, revived[1].y }, { unit.x, unit.z })
  luaunit.assertTrue(math.sqrt((unit.x - 500) ^ 2 + (unit.z - 500) ^ 2) <= 2 * veafCampaign.WRECK_CLEARANCE)
end

function TestVeafCampaignGarrisonWander:test_a_garrison_woken_again_comes_back_as_it_was_drawn()
  local sizes = { ["Hatay garrison - mobile 1"] = { n = 2 }, ["Hatay garrison - mobile 2"] = { n = 3 } }
  local zone = zoneWithPlatoons(sizes)
  zone:sleep("test")
  dcs_mocks.groupsAdded = {}
  zone:spawnGarrison()
  local groups = submitted()
  luaunit.assertEquals(namesIn(groups["Hatay garrison - mobile 1"]), { "Hatay garrison #1", "Hatay garrison #2" })
  luaunit.assertEquals({ groups["Hatay garrison - mobile 1"][1].x, groups["Hatay garrison - mobile 1"][1].y }, { 0, 0 })
  luaunit.assertEquals(#zone.mobileGroups, 2)
end

function TestVeafCampaignGarrisonWander:test_spawning_a_group_whole_takes_its_old_platoons_out_of_the_world()
  local destroyed = {}
  for _, name in ipairs({ "Hatay garrison - mobile 1", "Hatay garrison - mobile 2" }) do
    dcs_mocks.addGroup(name, {
      getSize = function()
        return 2
      end,
      destroy = function()
        table.insert(destroyed, name)
      end,
    })
  end
  local zone = wanderZone({ mixedGroup() })
  zone:spawnGroup(1)
  destroyed = {}
  zone:spawnGroup(1)
  luaunit.assertEquals(destroyed, { "Hatay garrison - mobile 1", "Hatay garrison - mobile 2" })
  luaunit.assertEquals(#zone.mobileGroups, 2)
end

-- ---------------------------------------------------------------------------
-- FIX-CAMPAIGN-GROUP-LOSES-RADAR: a placed unit dropped from the record is logged; a SAM site never loses its
-- radar or command post in silence
-- ---------------------------------------------------------------------------

TestCampaignDroppedUnits = {}

function TestCampaignDroppedUnits:setUp()
  setUpSuite(self)
  local this = self
  self.logged = {}
  local logger = {}
  for _, level in ipairs({ "error", "warn", "info", "debug", "trace" }) do
    logger[level] = function(_, message, ...)
      table.insert(this.logged, { level = level, text = string.format(message, ...) })
    end
  end
  self.savedGet = veaf.loggers.get
  veaf.loggers.get = function(id)
    if id == veafCampaign.Id then
      return logger
    end
    return this.savedGet(id)
  end
  self.savedFns = {
    check = veafUnits.checkPositionForUnit,
    concrete = veafCampaign.isOnConcrete,
    building = veafCampaign.isOnBuilding,
    place = veafCasMission.placeGroup,
    find = veaf.findPointInZone,
  }
  -- a spot is refused by the test its x says: 1 checkPositionForUnit, 2 concrete, 3 building
  veafUnits.checkPositionForUnit = function(point)
    return point.x ~= 1
  end
  veafCampaign.isOnConcrete = function(point)
    return point.x == 2
  end
  veafCampaign.isOnBuilding = function(point)
    return point.x == 3
  end
  veaf.findPointInZone = function()
    return { x = 0, z = 0 }
  end
end

function TestCampaignDroppedUnits:tearDown()
  veaf.loggers.get = self.savedGet
  veafUnits.checkPositionForUnit = self.savedFns.check
  veafCampaign.isOnConcrete = self.savedFns.concrete
  veafCampaign.isOnBuilding = self.savedFns.building
  veafCasMission.placeGroup = self.savedFns.place
  veaf.findPointInZone = self.savedFns.find
  tearDownSuite(self)
end

--- The lines logged that contain `fragment`.
function TestCampaignDroppedUnits:linesWith(fragment)
  local found = {}
  for _, line in ipairs(self.logged) do
    if line.text:find(fragment, 1, true) then
      table.insert(found, line.text)
    end
  end
  return found
end

function TestCampaignDroppedUnits:testEachDroppedUnitIsLoggedWithItsReason()
  local zone = VeafCampaignZone:new(zoneEntry("Hatay", "blue", { garrison = { { name = "Hatay garrison", units = {} } } }))
  zone.awake = false
  zone.draw = function() end
  veafCasMission.placeGroup = function()
    return { placed("M-1 Abrams", 1, 0), placed("T-72B", 2, 0), placed("BMP-2", 3, 0), placed("Ural-375", 10, 0) }
  end
  local group = zone:addUpgrade("test", { groupName = "test", units = {} })
  luaunit.assertEquals(#group.units, 1)
  luaunit.assertEquals(group.units[1].type, "Ural-375")
  luaunit.assertEquals(#self:linesWith("dropped from the record"), 3)
  luaunit.assertEquals(#self:linesWith("[M-1 Abrams] dropped from the record (checkPositionForUnit)"), 1)
  luaunit.assertEquals(#self:linesWith("[T-72B] dropped from the record (concrete)"), 1)
  luaunit.assertEquals(#self:linesWith("[BMP-2] dropped from the record (building)"), 1)
  luaunit.assertEquals(#self:linesWith("zone [Hatay] group [Hatay upgrade 1 test]"), 3)
end

--- The IRIS-T SLM as drawn, its radar at `radarX` and its command post at `postX`.
local function iris(radarX, postX)
  return {
    placed("CHAP_IRISTSLM_STR", radarX, 0),
    placed("CHAP_IRISTSLM_CP", postX, 0),
    placed("CHAP_IRISTSLM_LN", 10, 0),
    placed("CHAP_IRISTSLM_LN", 11, 0),
  }
end

--- Make `placeGroup` hand back these draws in turn, the last one for any more.
function TestCampaignDroppedUnits:drawing(draws)
  self.calls = 0
  local this = self
  veafCasMission.placeGroup = function()
    this.calls = this.calls + 1
    return draws[math.min(this.calls, #draws)]
  end
end

function TestCampaignDroppedUnits:testGroupLosingItsRadarIsPlacedAgain()
  local second = iris(10, 10)
  self:drawing({ iris(1, 10), second })
  local units = {}
  veafCampaign.placeGarrisonGroup({ groupName = "iristslm" }, { x = 0, y = 0, z = 0 }, 1000, units)
  luaunit.assertEquals(self.calls, 2)
  luaunit.assertEquals(units, second)
  luaunit.assertEquals(#self:linesWith("recorded without it"), 0)
end

function TestCampaignDroppedUnits:testGroupLosingItsCommandPostIsPlacedAgain()
  local second = iris(10, 10)
  self:drawing({ iris(10, 2), iris(10, 3), second })
  local units = {}
  veafCampaign.placeGarrisonGroup({ groupName = "iristslm" }, { x = 0, y = 0, z = 0 }, 1000, units)
  luaunit.assertEquals(self.calls, 3)
  luaunit.assertEquals(units, second)
end

function TestCampaignDroppedUnits:testWholeGroupIsDrawnOnce()
  self:drawing({ iris(10, 10) })
  veafCampaign.placeGarrisonGroup({ groupName = "iristslm" }, { x = 0, y = 0, z = 0 }, 1000, {})
  luaunit.assertEquals(self.calls, 1)
end

function TestCampaignDroppedUnits:testNoDrawKeepsItsRadarWarnsNamingTheMissingUnit()
  self:drawing({ iris(1, 10) })
  local units = {}
  veafCampaign.placeGarrisonGroup({ groupName = "iristslm" }, { x = 0, y = 0, z = 0 }, 1000, units)
  luaunit.assertEquals(self.calls, veafCampaign.GARRISON_PLACEMENT_TRIES)
  luaunit.assertEquals(#units, 4)
  local warnings = self:linesWith("recorded without it")
  luaunit.assertEquals(#warnings > 0, true)
  luaunit.assertStrContains(warnings[1], "CHAP_IRISTSLM_STR")
  luaunit.assertStrContains(warnings[1], "iristslm")
end

function TestCampaignDroppedUnits:testBestDrawIsKeptWhenNoneIsWhole()
  local lacksTwo = iris(1, 1)
  local lacksOne = iris(1, 10)
  self:drawing({ lacksTwo, lacksOne, lacksTwo })
  local units = {}
  veafCampaign.placeGarrisonGroup({ groupName = "iristslm" }, { x = 0, y = 0, z = 0 }, 1000, units)
  luaunit.assertEquals(units, lacksOne)
end

function TestCampaignDroppedUnits:testGroupWithoutEssentialPartsIsNeverDrawnAgainForThem()
  self:drawing({ { placed("T-72B", 10, 0), placed("BMP-2", 1, 0) } })
  veafCampaign.placeGarrisonGroup({ groupName = "armour" }, { x = 0, y = 0, z = 0 }, 1000, {})
  luaunit.assertEquals(self.calls, 1)
  luaunit.assertEquals(#self:linesWith("recorded without it"), 0)
end

function TestCampaignDroppedUnits:testOneTrackRadarOfThreeLostIsNotMissing()
  local draw = { placed("Hawk sr", 10, 0), placed("Hawk tr", 1, 0), placed("Hawk tr", 10, 0), placed("Hawk pcp", 10, 0) }
  luaunit.assertEquals(veafCampaign.missingParts(draw), {})
end

os.exit(luaunit.LuaUnit.run())
