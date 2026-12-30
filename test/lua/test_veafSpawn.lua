--- Tests for veafSpawn.lua — constants, markTextAnalysis, missionMaster, helpers.
local _base = debug.getinfo(1, "S").source:match("^@(.+)[\\/]") or "."
luaunit = dofile(_base .. "/luaunit.lua")
dofile(_base .. "/dcs_mocks.lua")
local src = _base .. "/../../src/scripts/veaf"
dofile(src .. "/veaf.lua")
dofile(src .. "/dcsUnits.lua")
dofile(src .. "/veafScheduler.lua")
dofile(src .. "/veafMath.lua")
dofile(src .. "/veafGeo.lua")
dofile(src .. "/veafMissionDb.lua")
dofile(src .. "/veafDcsSpawner.lua")
-- The catalog, not just the runtime: FEAT-CONVOY-WAYPOINTS asserts on the *messages* a convoy command
-- gives the player, and `veaf.t` hands back the bare key when the catalog was never loaded.
dofile(src .. "/veafI18n.lua")
-- `spawnFarp` asks veafGrass whether the escort can be placed before it creates anything
-- (FIX-PLACEMENT-IGNORES-SCENERY ticket 04).
dofile(src .. "/veafGrass.lua")
dofile(src .. "/veafSpawn.lua")

-- ---------------------------------------------------------------------------
-- TestVeafSpawnConstants
-- ---------------------------------------------------------------------------
TestVeafSpawnConstants = {}

function TestVeafSpawnConstants:test_id()
  luaunit.assertEquals(veafSpawn.Id, "SPAWN")
end

function TestVeafSpawnConstants:test_spawnKeyphrase()
  luaunit.assertEquals(veafSpawn.SpawnKeyphrase, "_spawn")
end

function TestVeafSpawnConstants:test_destroyKeyphrase()
  luaunit.assertEquals(veafSpawn.DestroyKeyphrase, "_destroy")
end

function TestVeafSpawnConstants:test_teleportKeyphrase()
  luaunit.assertEquals(veafSpawn.TeleportKeyphrase, "_teleport")
end

function TestVeafSpawnConstants:test_drawingKeyphrase()
  luaunit.assertEquals(veafSpawn.DrawingKeyphrase, "_drawing")
end

function TestVeafSpawnConstants:test_missionMasterKeyphrase()
  luaunit.assertEquals(veafSpawn.MissionMasterKeyphrase, "_mm")
end

function TestVeafSpawnConstants:test_capWatchdogDelay()
  luaunit.assertEquals(veafSpawn.CAP_WATCHDOG_DELAY, 10)
end

function TestVeafSpawnConstants:test_defaultFlakPower()
  luaunit.assertEquals(veafSpawn.DEFAULT_FLAK_POWER, 1)
end

function TestVeafSpawnConstants:test_defaultFlakCloudSize()
  luaunit.assertEquals(veafSpawn.DEFAULT_FLAK_CLOUD_SIZE, 30)
end

function TestVeafSpawnConstants:test_defaultFlakFireDelay()
  luaunit.assertAlmostEquals(veafSpawn.DEFAULT_FLAK_FIRE_DELAY, 0.1, 1e-9)
end

function TestVeafSpawnConstants:test_defaultFlakRepeatDelay()
  luaunit.assertAlmostEquals(veafSpawn.DEFAULT_FLAK_REPEAT_DELAY, 0.2, 1e-9)
end

function TestVeafSpawnConstants:test_minRepeatDelay()
  luaunit.assertEquals(veafSpawn.MIN_REPEAT_DELAY, 5)
end

function TestVeafSpawnConstants:test_nbFlaksAtDensity1()
  luaunit.assertEquals(veafSpawn.NB_OF_FLAKS_AT_DENSITY_1, 30)
end

function TestVeafSpawnConstants:test_hideRadioMenu_false()
  luaunit.assertFalse(veafSpawn.HideRadioMenu)
end

function TestVeafSpawnConstants:test_jtacAutoLase_is_function()
  -- JTACAutoLase is a callback function, not a plain boolean
  luaunit.assertEquals(type(veafSpawn.JTACAutoLase), "function")
end

function TestVeafSpawnConstants:test_airUnitTemplatesPrefix()
  luaunit.assertEquals(veafSpawn.AirUnitTemplatesPrefix, "veafSpawn-")
end

function TestVeafSpawnConstants:test_logisticUnitCategory()
  luaunit.assertEquals(veafSpawn.LogisticUnitCategory, "Fortifications")
end

function TestVeafSpawnConstants:test_logisticUnitType()
  luaunit.assertEquals(veafSpawn.LogisticUnitType, "FARP Ammo Dump Coating")
end

function TestVeafSpawnConstants:test_flakingInterval()
  luaunit.assertEquals(veafSpawn.FlakingInterval, 2)
end

function TestVeafSpawnConstants:test_illuminationFlareAglAltitude()
  luaunit.assertEquals(veafSpawn.IlluminationFlareAglAltitude, 1000)
end

function TestVeafSpawnConstants:test_shellingInterval()
  luaunit.assertEquals(veafSpawn.ShellingInterval, 5)
end

function TestVeafSpawnConstants:test_cargoWeightBiasRange()
  luaunit.assertEquals(veafSpawn.cargoWeightBiasRange, 6)
end

--- Not a constant: a running total that every spawn increments. It read as one only because this
--- suite happened to run before anything in this file had spawned — in a shuffled order it was the
--- count left by whichever suite went first. What is worth pinning is that a test starts from zero,
--- which is what `dcs_mocks.reset()` now guarantees.
function TestVeafSpawnConstants:test_spawnedUnitsCounter_starts_each_test_at_zero()
  dcs_mocks.reset()
  luaunit.assertEquals(veafSpawn.spawnedUnitsCounter, 0)
end

-- ---------------------------------------------------------------------------
-- TestVeafSpawnTables
-- ---------------------------------------------------------------------------
TestVeafSpawnTables = {}

function TestVeafSpawnTables:test_drawings_is_table()
  luaunit.assertIsTable(veafSpawn.drawings)
end

function TestVeafSpawnTables:test_spawnedConvoys_is_table()
  luaunit.assertIsTable(veafSpawn.spawnedConvoys)
end

function TestVeafSpawnTables:test_missionMasterRunnables_is_table()
  luaunit.assertIsTable(veafSpawn.missionMasterRunnables)
end

function TestVeafSpawnTables:test_airUnitTemplates_is_table()
  luaunit.assertIsTable(veafSpawn.airUnitTemplates)
end

function TestVeafSpawnTables:test_afac_maximum_amount()
  luaunit.assertEquals(veafSpawn.AFAC.maximumAmount, 8)
end

function TestVeafSpawnTables:test_afac_callsigns_is_table()
  luaunit.assertIsTable(veafSpawn.AFAC.callsigns)
end

-- ---------------------------------------------------------------------------
-- TestVeafSpawnMarkTextAnalysis
-- ---------------------------------------------------------------------------
TestVeafSpawnMarkTextAnalysis = {}

function TestVeafSpawnMarkTextAnalysis:test_spawn_alone_returns_nil()
  -- "_spawn" without subtype is not a valid command
  local r = veafSpawn.markTextAnalysis("_spawn")
  luaunit.assertNil(r)
end

function TestVeafSpawnMarkTextAnalysis:test_spawn_unit_returns_nil_without_name()
  -- "unit" requires a "name" parameter — empty name must be rejected
  local r = veafSpawn.markTextAnalysis("_spawn unit")
  luaunit.assertNil(r)
end

function TestVeafSpawnMarkTextAnalysis:test_spawn_unit_returns_table_with_name()
  local r = veafSpawn.markTextAnalysis("_spawn unit, name F-16C")
  luaunit.assertIsTable(r)
end

function TestVeafSpawnMarkTextAnalysis:test_spawn_unit_sets_flag()
  local r = veafSpawn.markTextAnalysis("_spawn unit, name F-16C")
  luaunit.assertNotNil(r)
  luaunit.assertTrue(r.unit)
end

function TestVeafSpawnMarkTextAnalysis:test_spawn_group_returns_nil_without_name()
  -- "group" requires a "name" parameter — empty name must be rejected
  local r = veafSpawn.markTextAnalysis("_spawn group")
  luaunit.assertNil(r)
end

function TestVeafSpawnMarkTextAnalysis:test_spawn_group_sets_flag()
  local r = veafSpawn.markTextAnalysis("_spawn group, name MyGroup")
  luaunit.assertNotNil(r)
  luaunit.assertTrue(r.group)
end

-- FIX-SCRATCH-MISSION-FINDINGS 12: `-samVLR` spawns a real long-range battery, `-samLR` keeps its
-- defense-level group
function TestVeafSpawnMarkTextAnalysis:test_spawn_longrangesam_sets_both_flags()
  local r = veafSpawn.markTextAnalysis("_spawn longrangesam, skynet true")
  luaunit.assertNotNil(r)
  luaunit.assertTrue(r.airDefenseBattery)
  luaunit.assertTrue(r.longRange)
  luaunit.assertTrue(r.skynet)
end

function TestVeafSpawnMarkTextAnalysis:test_spawn_samgroup_is_not_long_range()
  local r = veafSpawn.markTextAnalysis("_spawn samgroup")
  luaunit.assertTrue(r.airDefenseBattery)
  luaunit.assertFalse(r.longRange == true)
end

function TestVeafSpawnMarkTextAnalysis:test_spawn_smoke_sets_flag()
  local r = veafSpawn.markTextAnalysis("_spawn smoke")
  luaunit.assertNotNil(r)
  luaunit.assertTrue(r.smoke)
end

function TestVeafSpawnMarkTextAnalysis:test_spawn_flare_sets_flag()
  local r = veafSpawn.markTextAnalysis("_spawn flare")
  luaunit.assertNotNil(r)
  luaunit.assertTrue(r.flare)
end

function TestVeafSpawnMarkTextAnalysis:test_spawn_signal_sets_flag()
  local r = veafSpawn.markTextAnalysis("_spawn signal")
  luaunit.assertNotNil(r)
  luaunit.assertTrue(r.signal)
end

function TestVeafSpawnMarkTextAnalysis:test_spawn_bomb_sets_flag()
  local r = veafSpawn.markTextAnalysis("_spawn bomb")
  luaunit.assertNotNil(r)
  luaunit.assertTrue(r.bomb)
end

function TestVeafSpawnMarkTextAnalysis:test_spawn_cargo_sets_flag()
  local r = veafSpawn.markTextAnalysis("_spawn cargo")
  luaunit.assertNotNil(r)
  luaunit.assertTrue(r.cargo)
end

function TestVeafSpawnMarkTextAnalysis:test_spawn_group_name_keyword()
  local r = veafSpawn.markTextAnalysis("_spawn group, name Bravo")
  luaunit.assertNotNil(r)
  luaunit.assertEquals(r.name, "Bravo")
end

function TestVeafSpawnMarkTextAnalysis:test_spawn_group_size_keyword()
  local r = veafSpawn.markTextAnalysis("_spawn group, name X, size 4")
  luaunit.assertNotNil(r)
  luaunit.assertEquals(r.size, 4)
end

function TestVeafSpawnMarkTextAnalysis:test_spawn_group_defense_keyword()
  local r = veafSpawn.markTextAnalysis("_spawn group, name X, defense 3")
  luaunit.assertNotNil(r)
  luaunit.assertEquals(r.defense, 3)
end

function TestVeafSpawnMarkTextAnalysis:test_spawn_group_armor_keyword()
  local r = veafSpawn.markTextAnalysis("_spawn group, name X, armor 5")
  luaunit.assertNotNil(r)
  luaunit.assertEquals(r.armor, 5)
end

function TestVeafSpawnMarkTextAnalysis:test_spawn_group_country_keyword()
  local r = veafSpawn.markTextAnalysis("_spawn group, name X, country Russia")
  luaunit.assertNotNil(r)
  luaunit.assertEquals(r.country, "RUSSIA")
end

function TestVeafSpawnMarkTextAnalysis:test_destroy_sets_flag()
  local r = veafSpawn.markTextAnalysis("_destroy")
  luaunit.assertNotNil(r)
  luaunit.assertTrue(r.destroy)
end

function TestVeafSpawnMarkTextAnalysis:test_teleport_sets_flag()
  local r = veafSpawn.markTextAnalysis("_teleport, name G1")
  luaunit.assertNotNil(r)
  luaunit.assertTrue(r.teleport)
end

function TestVeafSpawnMarkTextAnalysis:test_teleport_name_keyword()
  local r = veafSpawn.markTextAnalysis("_teleport, name MyGroup")
  luaunit.assertNotNil(r)
  luaunit.assertEquals(r.name, "MyGroup")
end

function TestVeafSpawnMarkTextAnalysis:test_drawing_circle_sets_flag()
  local r = veafSpawn.markTextAnalysis("_drawing circle")
  luaunit.assertNotNil(r)
  luaunit.assertTrue(r.drawCircle)
end

function TestVeafSpawnMarkTextAnalysis:test_drawing_square_sets_flag()
  local r = veafSpawn.markTextAnalysis("_drawing square")
  luaunit.assertNotNil(r)
  luaunit.assertTrue(r.drawSquare)
end

function TestVeafSpawnMarkTextAnalysis:test_mm_getFlag_returns_table()
  local r = veafSpawn.markTextAnalysis("_mm getFlag 5")
  luaunit.assertIsTable(r)
end

function TestVeafSpawnMarkTextAnalysis:test_non_matching_returns_nil()
  local r = veafSpawn.markTextAnalysis("_cas")
  luaunit.assertNil(r)
end

-- ---------------------------------------------------------------------------
-- TestVeafSpawnConvertLaserToFreq
-- ---------------------------------------------------------------------------
TestVeafSpawnConvertLaserToFreq = {}

function TestVeafSpawnConvertLaserToFreq:test_1688_returns_40_4()
  -- convertLaserToFreq returns a string representation of the frequency
  luaunit.assertEquals(veafSpawn.convertLaserToFreq(1688), "40.4")
end

function TestVeafSpawnConvertLaserToFreq:test_1111_returns_31_55()
  luaunit.assertEquals(veafSpawn.convertLaserToFreq(1111), "31.55")
end

function TestVeafSpawnConvertLaserToFreq:test_returns_string()
  -- Was 1500, which this test asserted produced a frequency. It does not: a DCS laser code
  -- carries no 0 digit, so 1500 is not dialable and VMR-102 now refuses it. 1511 is.
  luaunit.assertIsString(veafSpawn.convertLaserToFreq(1511))
end

-- ---------------------------------------------------------------------------
-- TestVeafSpawnEffects
-- ---------------------------------------------------------------------------
TestVeafSpawnEffects = {}

function TestVeafSpawnEffects:setUp()
  dcs_mocks.reset()
  veaf.DO_NOT_EXPORT_JSON_FILES = true
end

function TestVeafSpawnEffects:test_spawnBomb_ground_level()
  veafSpawn.spawnBomb({ x = 0, y = 0, z = 0 }, 0, 1, 100, 0, 0, nil)
  luaunit.assertTrue(true)
end

function TestVeafSpawnEffects:test_spawnBomb_at_altitude()
  veafSpawn.spawnBomb({ x = 0, y = 0, z = 0 }, 0, 2, 100, 1000, 50, nil)
  luaunit.assertTrue(true)
end

--- The single-shell smoke is the one Paluche never saw: it is scheduled for exactly
--- `timer.getTime()`, and the framework used to hand that to the native timer as-is
--- (FIX-TUTORIAL-FIRST-RUN ticket 05). Asserting the call is what the old `assertTrue(true)` could
--- not do — this fails if the effect never reaches the engine, whatever the reason.
function TestVeafSpawnEffects:test_spawnSmoke_single()
  timer.setTime(500) -- a mission well under way, as it is when a player asks for smoke
  veafSpawn.spawnSmoke({ x = 1000, y = 0, z = 2000 }, trigger.smokeColor.Red, 50, 1)

  dcs_mocks.runScheduled(505)

  luaunit.assertEquals(#dcs_mocks.effects, 1)
  local effect = dcs_mocks.effects[1]
  luaunit.assertEquals(effect.kind, "smoke")
  luaunit.assertEquals(effect.color, trigger.smokeColor.Red)
  -- A usable point: on the ground, and inside the requested radius of where it was asked for.
  luaunit.assertNotNil(effect.position)
  luaunit.assertNotNil(effect.position.y)
  luaunit.assertTrue(math.abs(effect.position.x - 1000) <= 50)
  luaunit.assertTrue(math.abs(effect.position.z - 2000) <= 50)
end

--- `trigger.smokeColor.Green` is **0**, so a colour that travels as a falsy-looking number must
--- still arrive. Green is also the default a marker command gets when no colour is named.
function TestVeafSpawnEffects:test_spawnSmoke_green_is_not_lost()
  timer.setTime(500)
  veafSpawn.spawnSmoke({ x = 0, y = 0, z = 0 }, trigger.smokeColor.Green, 0, 1)

  dcs_mocks.runScheduled(505)

  luaunit.assertEquals(#dcs_mocks.effects, 1)
  luaunit.assertEquals(dcs_mocks.effects[1].color, trigger.smokeColor.Green)
end

--- shells>1 adds a burst under each plume, and the first one is asked for `timer.getTime() - 1` —
--- a full second in the past. Both plumes and both bursts must still reach the engine.
function TestVeafSpawnEffects:test_spawnSmoke_multiple_shells()
  timer.setTime(500)
  veafSpawn.spawnSmoke({ x = 0, y = 0, z = 0 }, trigger.smokeColor.Green, 50, 2)

  dcs_mocks.runScheduled(520) -- shells are 5 s apart, randomised by 30 %

  local counts = { smoke = 0, explosion = 0 }
  for _, effect in ipairs(dcs_mocks.effects) do
    counts[effect.kind] = (counts[effect.kind] or 0) + 1
  end
  luaunit.assertEquals(counts.smoke, 2)
  luaunit.assertEquals(counts.explosion, 2)
end

--- The other effect scheduled for "now" with a single shell, and so the other one that could be
--- lost without a word.
function TestVeafSpawnEffects:test_spawnSignalFlare()
  timer.setTime(500)
  veafSpawn.spawnSignalFlare({ x = 0, y = 0, z = 0 }, 0, 1, trigger.flareColor.Red)

  dcs_mocks.runScheduled(505)

  luaunit.assertEquals(#dcs_mocks.effects, 1)
  luaunit.assertEquals(dcs_mocks.effects[1].kind, "signalFlare")
  luaunit.assertEquals(dcs_mocks.effects[1].color, trigger.flareColor.Red)
end

--- `_spawn signal` fires the flare colour it was asked, read from the flare table.
---
--- It used to be handed the **smoke** colour: red, green and white share a number in both tables,
--- orange (smoke 3) came out yellow (flare 3), and blue (smoke 4) is no flare colour at all
--- (FIX-IN-GAME-SESSION-2026-10-03 ticket 01, "not done, noted").
local function signalColoursFired(text)
  timer.setTime(500)
  veafSpawn.executeCommand({ x = 0, y = 0, z = 0 }, text, coalition.side.BLUE, 0, true)
  dcs_mocks.runScheduled(600)
  local colours = {}
  for _, effect in ipairs(dcs_mocks.effects) do
    if effect.kind == "signalFlare" then
      table.insert(colours, effect.color)
    end
  end
  return colours
end

function TestVeafSpawnEffects:test_a_signal_fires_the_flare_colour_asked()
  for name, colour in pairs({ red = "Red", green = "Green", white = "White", yellow = "Yellow" }) do
    dcs_mocks.reset()
    luaunit.assertEquals(signalColoursFired("_spawn signal, color " .. name), { trigger.flareColor[colour] }, name)
  end
end

function TestVeafSpawnEffects:test_a_signal_with_no_colour_is_red()
  luaunit.assertEquals(signalColoursFired("_spawn signal"), { trigger.flareColor.Red })
end

--- Orange and blue exist as smoke and not as flares: refused aloud, never fired in another colour.
function TestVeafSpawnEffects:test_a_signal_in_a_colour_flares_do_not_have_is_refused_aloud()
  for _, name in ipairs({ "orange", "blue" }) do
    dcs_mocks.reset()
    luaunit.assertEquals(signalColoursFired("_spawn signal, color " .. name), {}, name .. " must fire nothing")
    luaunit.assertEquals(#dcs_mocks.messagesContaining(name), 1, name .. " must be named in a message")
  end
end

function TestVeafSpawnEffects:test_spawnIlluminationFlare_simple()
  veafSpawn.spawnIlluminationFlare({ x = 0, y = 0, z = 0 }, 0, 2, 10, 500)
  luaunit.assertTrue(true)
end

function TestVeafSpawnEffects:test_spawnIlluminationFlare_heading_distance()
  veafSpawn.spawnIlluminationFlare({ x = 0, y = 0, z = 0 }, 0, 2, 10, 500, 45, 5)
  luaunit.assertTrue(true)
end

--- FIX-DOC-REVIEW-6-44-LUA ticket 06: one step and a distance divided by `steps - 1 = 0`, and every flare was
--- placed at NaN. One step has no walk: the flares are over the spot.
function TestVeafSpawnEffects:test_spawnIlluminationFlare_one_step_with_a_distance_stays_over_the_spot()
  local spots = {}
  local saved = veaf.scheduleFunction
  veaf.scheduleFunction = function(fn, args)
    if fn == trigger.action.illuminationBomb then
      table.insert(spots, args[1])
    end
  end
  veafSpawn.spawnIlluminationFlare({ x = 1000, y = 0, z = 2000 }, 0, 1, 10, 500, 45, 5)
  veaf.scheduleFunction = saved
  luaunit.assertTrue(#spots > 0)
  for _, spot in ipairs(spots) do
    luaunit.assertEquals({ spot.x, spot.z }, { 1000, 2000 })
  end
end

function TestVeafSpawnEffects:test_spawnIlluminationFlare_heading_speed()
  veafSpawn.spawnIlluminationFlare({ x = 0, y = 0, z = 0 }, 0, 2, 10, 500, 90, nil, 200)
  luaunit.assertTrue(true)
end

function TestVeafSpawnEffects:test_destroyObjectWithFlak_not_exist()
  local obj = {
    isExist = function()
      return false
    end,
  }
  veafSpawn.destroyObjectWithFlak(obj, 1, 1)
  luaunit.assertTrue(true)
end

function TestVeafSpawnEffects:test_destroyObjectWithFlak_exists()
  local obj = {
    isExist = function()
      return true
    end,
    getPoint = function()
      return { x = 0, y = 100, z = 0 }
    end,
    getVelocity = function()
      return { x = 0, y = 0, z = 0 }
    end,
  }
  -- density=0.1 → 3 flak shells fired synchronously (no recursion since scheduleFunction is a stub)
  veafSpawn.destroyObjectWithFlak(obj, 1, 0.1)
  luaunit.assertTrue(true)
end

function TestVeafSpawnEffects:test_destroy_unitName_not_found()
  veafSpawn.destroy({ x = 0, y = 0, z = 0 }, 0, "NoSuchUnit")
  luaunit.assertTrue(true)
end

function TestVeafSpawnEffects:test_destroy_unitName_found()
  dcs_mocks.addUnit("targetUnit")
  veafSpawn.destroy({ x = 0, y = 0, z = 0 }, 0, "targetUnit")
  luaunit.assertTrue(true)
end

function TestVeafSpawnEffects:test_destroy_by_radius()
  veafSpawn.destroy({ x = 0, y = 0, z = 0 }, 50, nil)
  luaunit.assertTrue(true)
end

--- Run a `_destroy` marker through the parser and the registered handler, with "Tank-1" and a
--- "Bystander" standing inside the search circle, and return the names of the units destroyed.
local function unitsDestroyedBy(text)
  local destroyed = {}
  local function recordDestroy(self)
    table.insert(destroyed, self:getName())
  end
  dcs_mocks.addUnit("Tank-1", { destroy = recordDestroy })
  dcs_mocks.addUnit("Bystander", { destroy = recordDestroy })
  local savedFind, savedDestroy = veaf.findUnitsInCircle, Unit.destroy
  veaf.findUnitsInCircle = function()
    return { ["Tank-1"] = Unit.getByName("Tank-1"), ["Bystander"] = Unit.getByName("Bystander") }
  end
  Unit.destroy = function(unit)
    unit:destroy()
  end
  veafSpawn.executeCommand({ x = 0, y = 0, z = 0 }, text, coalition.side.BLUE, 0, true)
  veaf.findUnitsInCircle, Unit.destroy = savedFind, savedDestroy
  table.sort(destroyed)
  return destroyed
end

--- `_destroy, name X` is what the pages showed and what pilots type, as for `_teleport, name X`.
--- It used to leave `unitName` nil and fall into the radius branch: X survived and everything
--- within 150 m of the marker went (FIX-DESTROY-NAME-KEY).
function TestVeafSpawnEffects:test_destroy_by_name_destroys_only_that_unit()
  luaunit.assertEquals(unitsDestroyedBy("_destroy, name Tank-1"), { "Tank-1" })
end

function TestVeafSpawnEffects:test_destroy_by_unitname_destroys_only_that_unit()
  luaunit.assertEquals(unitsDestroyedBy("_destroy, unitname Tank-1"), { "Tank-1" })
end

--- Both written: `unitname` is the specific key and wins.
function TestVeafSpawnEffects:test_destroy_unitname_wins_over_name()
  luaunit.assertEquals(unitsDestroyedBy("_destroy, unitname Bystander, name Tank-1"), { "Bystander" })
end

function TestVeafSpawnEffects:test_destroy_with_no_name_clears_the_circle()
  luaunit.assertEquals(unitsDestroyedBy("_destroy, radius 100"), { "Bystander", "Tank-1" })
end

--- With neither a name nor a radius the circle is empty: the pilot is told instead of meeting silence
--- (FIX-DOC-REVIEW-CODE-DEFECTS ticket 06).
function TestVeafSpawnEffects:test_destroy_with_no_name_and_no_radius_is_refused_with_a_message()
  local savedOutText, said = trigger.action.outText, {}
  trigger.action.outText = function(text)
    table.insert(said, text)
  end
  local destroyed = unitsDestroyedBy("_destroy")
  unitsDestroyedBy("_destroy, unitname Tank-1")
  trigger.action.outText = savedOutText
  luaunit.assertEquals(destroyed, {})
  luaunit.assertEquals(said, { veaf.t("spawn.destroy_needs_target") })
end

--- The flare altitude is a setting (FIX-DOC-REVIEW-CODE-DEFECTS ticket 07).
function TestVeafSpawnEffects:test_flare_reads_its_default_altitude_from_the_setting()
  local savedSpawn, savedAltitude = veafSpawn.spawnIlluminationFlare, veafSpawn.IlluminationFlareAglAltitude
  local altitudes = {}
  veafSpawn.spawnIlluminationFlare = function(_, _, _, _, altitude)
    table.insert(altitudes, altitude)
  end
  veafSpawn.IlluminationFlareAglAltitude = 600
  veafSpawn.executeCommand({ x = 0, y = 0, z = 0 }, "_spawn flare", coalition.side.BLUE, 0, true)
  veafSpawn.executeCommand({ x = 0, y = 0, z = 0 }, "_spawn flare, alt 800", coalition.side.BLUE, 0, true)
  veafSpawn.spawnIlluminationFlare, veafSpawn.IlluminationFlareAglAltitude = savedSpawn, savedAltitude
  luaunit.assertEquals(altitudes, { 600, 800 })
end

--- The radius branch destroys the objects the search found. It used to look each one up again with
--- `Unit.getByName`, and in game that lookup returns nil for the « [CH] » vehicle pack units even though
--- the search returns them: `-menage` left a whole platoon alive (FIX-DEMO-RECETTE-FINDINGS 01).
function TestVeafSpawnEffects:test_destroy_by_radius_destroys_a_unit_unknown_to_getByName()
  local destroyed = false
  local unit = {
    getName = function()
      return "[r]-Armored Platoon#10252 - IFV BMP-3 [CH]"
    end,
    getPosition = function()
      return { p = { x = 100, y = 0, z = 0 } }
    end,
    destroy = function()
      destroyed = true
    end,
  }
  dcs_mocks.addGroup("[r]-Armored Platoon#10252", {
    _coalition = coalition.side.RED,
    getUnits = function()
      return { unit }
    end,
  })
  luaunit.assertNil(Unit.getByName(unit:getName()))
  veafSpawn.destroy({ x = 0, y = 0, z = 0 }, 2000, nil)
  luaunit.assertTrue(destroyed)
end

function TestVeafSpawnEffects:test_teleport_silent()
  veafSpawn.teleport({ x = 0, y = 0, z = 0 }, "SomeGroup", true)
  luaunit.assertTrue(true)
end

function TestVeafSpawnEffects:test_teleport_not_silent()
  -- mist.teleportToPoint returns nil → outText "Cannot teleport group"
  veafSpawn.teleport({ x = 0, y = 0, z = 0 }, "SomeGroup", false)
  luaunit.assertTrue(true)
end

--- A teleport rebuilds the group under the same name, and what DCS does to a player in a replaced
--- group was never measured: a group with a player in it is refused, with the reason (ticket 10 of
--- FIX-DOC-REVIEW-6-44-LUA, David 2026-12-21).
local function addTeleportGroup(name, playerName)
  local unit = {
    getName = function()
      return name .. "-1"
    end,
    getPlayerName = function()
      return playerName
    end,
  }
  dcs_mocks.addGroup(name, {
    getUnits = function()
      return { unit }
    end,
  })
end

local function spyTeleport()
  local calls = 0
  local original = VeafGroupSpawn.teleport
  -- Counted, not run: the mock unit carries only what the guard reads.
  VeafGroupSpawn.teleport = function()
    calls = calls + 1
    return nil
  end
  return function()
    VeafGroupSpawn.teleport = original
    return calls
  end
end

function TestVeafSpawnEffects:test_teleport_refuses_a_group_with_a_player()
  addTeleportGroup("Viper Flight", "Zip")
  local restore = spyTeleport()
  veafSpawn.teleport({ x = 0, y = 0, z = 0 }, "Viper Flight", false)
  luaunit.assertEquals(restore(), 0)
  luaunit.assertEquals(#dcs_mocks.messages, 1)
  luaunit.assertEquals(dcs_mocks.messages[1].text, veaf.t("spawn.cannot_teleport_player", "Viper Flight"))
end

function TestVeafSpawnEffects:test_teleport_refusal_is_silent_when_asked()
  addTeleportGroup("Viper Flight", "Zip")
  local restore = spyTeleport()
  veafSpawn.teleport({ x = 0, y = 0, z = 0 }, "Viper Flight", true)
  luaunit.assertEquals(restore(), 0)
  luaunit.assertEquals(#dcs_mocks.messages, 0)
end

function TestVeafSpawnEffects:test_teleport_still_moves_an_ai_group()
  addTeleportGroup("Tank Platoon 1", nil)
  local restore = spyTeleport()
  veafSpawn.teleport({ x = 0, y = 0, z = 0 }, "Tank Platoon 1", false)
  luaunit.assertEquals(restore(), 1)
  luaunit.assertEquals(#dcs_mocks.messagesContaining(veaf.t("spawn.cannot_teleport_player", "Tank Platoon 1")), 0)
end

function TestVeafSpawnEffects:test_spawnCargo_not_found()
  -- veafUnits.findDcsUnit returns nil for both cargoType and cargoType.."_cargo" → logs error and returns
  veafSpawn.spawnCargo({ x = 0, y = 0, z = 0 }, 0, "unknown_cargo_xyz", "usa", 2, nil, nil, true, false)
  luaunit.assertTrue(true)
end

function TestVeafSpawnEffects:test_spawnLogistic_not_found()
  -- doSpawnStatic: veafUnits.findDcsUnit returns nil → unitName=nil → else branch → outText and return
  veafSpawn.spawnLogistic({ x = 0, y = 0, z = 0 }, 0, "usa", false, false)
  luaunit.assertTrue(true)
end

-- ---------------------------------------------------------------------------
-- TestVeafSpawnCore
-- ---------------------------------------------------------------------------
TestVeafSpawnCore = {}

function TestVeafSpawnCore:setUp()
  dcs_mocks.reset()
  veaf.DO_NOT_EXPORT_JSON_FILES = true
  veafSpawn.drawings = {}
  veafSpawn.drawingsMarkers = {}
  veafSpawn.missionMasterRunnables = {}
  veafSpawn.missionMasterRunnables.__silent = true
  -- An empty registry is this suite's own starting point — it counts what a test registers, so it
  -- cannot share the handlers the module registered at load. Saved and put back, because those
  -- handlers are what `TestSecrev2ShowMfd` looks the `afac` and `cap` commands up in: emptying the
  -- registry and walking away makes that suite pass only while it happens to run first.
  self._savedCommandHandlers = veafSpawn.commandHandlers
  veafSpawn.commandHandlers = {}
end

function TestVeafSpawnCore:tearDown()
  veafSpawn.commandHandlers = self._savedCommandHandlers
end

function TestVeafSpawnCore:test_registerCommandHandler()
  local called = false
  veafSpawn.registerCommandHandler("testkey", "OPEN", function()
    called = true
  end)
  luaunit.assertEquals(#veafSpawn.commandHandlers, 1)
  luaunit.assertEquals(veafSpawn.commandHandlers[1].key, "testkey")
end

--- The 2-argument form (key, fn) used to mean "no security check", so omitting the level
--- and forgetting it were indistinguishable. That is the shape SECREV-2 ticket 03 removes:
--- the call is now refused rather than silently registering an ungated command.
function TestVeafSpawnCore:test_registerCommandHandler_refuses_the_legacy_2arg_form()
  local ok, err = pcall(veafSpawn.registerCommandHandler, "k", function() end)

  luaunit.assertFalse(ok)
  luaunit.assertNotNil(string.find(tostring(err), "2-argument form", 1, true))
  luaunit.assertEquals(#veafSpawn.commandHandlers, 0)
end

--- A misspelled level must not be accepted and then quietly deny at dispatch either: it is
--- a typo in the source, and the place to catch it is registration.
function TestVeafSpawnCore:test_registerCommandHandler_refuses_an_unknown_level()
  local ok = pcall(veafSpawn.registerCommandHandler, "k", "BOGUS", function() end)

  luaunit.assertFalse(ok)
  luaunit.assertEquals(#veafSpawn.commandHandlers, 0)
end

function TestVeafSpawnCore:test_registerCommandHandler_stores_security_level()
  local fn = function() end
  veafSpawn.registerCommandHandler("k", "L9", fn)
  luaunit.assertEquals(veafSpawn.commandHandlers[1].fn, fn)
  luaunit.assertEquals(veafSpawn.commandHandlers[1].security, "L9")
end

--- FIX-DOCAUDIT-CODE 01 — the tier names REVIEW-SECURITY-LAYER decision b settled on (2026-08-08)
--- were refused here too: this dispatcher's table held `L9`/`L1`/`MM`/`OPEN` only, so a handler
--- declaring `ADMIN` failed the assert. Both vocabularies now, in one sweep. `MM` and `OPEN` are
--- not tiers — a Mission Master password carries no level, and OPEN means "no check" — so they keep
--- their own spelling.
function TestVeafSpawnCore:test_registerCommandHandler_accepts_both_vocabularies()
  local levels = { "ADMIN", "SENIOR_PILOT", "KNOWN_PILOT", "L0", "L1", "L9", "MM", "OPEN" }
  for _, level in ipairs(levels) do
    veafSpawn.commandHandlers = {}
    veafSpawn.registerCommandHandler("k", level, function() end)
    luaunit.assertEquals(#veafSpawn.commandHandlers, 1, "level rejected: " .. tostring(level))
    luaunit.assertEquals(veafSpawn.commandHandlers[1].security, level)
  end
end

--- A deprecated name and its replacement share the **same** function, not a copy: two copies is
--- how one of two paths receives tomorrow's fix.
function TestVeafSpawnCore:test_a_deprecated_level_shares_its_replacement_check()
  luaunit.assertIs(veafSpawn.SECURITY_CHECKS.L0, veafSpawn.SECURITY_CHECKS.ADMIN)
  luaunit.assertIs(veafSpawn.SECURITY_CHECKS.L1, veafSpawn.SECURITY_CHECKS.SENIOR_PILOT)
  luaunit.assertIs(veafSpawn.SECURITY_CHECKS.L9, veafSpawn.SECURITY_CHECKS.KNOWN_PILOT)
end

--- The new names must be *enforced*, not merely accepted at registration — and enforced by the
--- check the name actually means. `ADMIN` is the tightest tier, so it runs `checkSecurity_L0`; the
--- ticket's own example claimed `ADMIN ≡ L9`, which `veafSecurity.LEVELS_BY_NAME` contradicts.
--- Stubbing that one function is what pins the wiring: a mis-aliased `ADMIN` would sail through.
function TestVeafSpawnCore:_runAdminHandlerWith(verdict)
  local orig = veafSecurity.checkSecurity_L0
  veafSecurity.checkSecurity_L0 = function()
    return verdict
  end
  local called = false
  veafSpawn.registerCommandHandler("unit", "ADMIN", function()
    called = true
    return nil
  end)
  veafSpawn.executeCommand({ x = 0, y = 0, z = 0 }, "_spawn unit, name shilka", 1, 0, false)
  veafSecurity.checkSecurity_L0 = orig
  return called
end

function TestVeafSpawnCore:test_an_admin_handler_is_blocked_when_the_admin_check_fails()
  luaunit.assertFalse(self:_runAdminHandlerWith(false))
end

function TestVeafSpawnCore:test_an_admin_handler_runs_when_the_admin_check_passes()
  luaunit.assertTrue(self:_runAdminHandlerWith(true))
end

function TestVeafSpawnCore:test_unknown_parameter_aborts_without_spawning()
  -- An unrecognized parameter (typo) must abort the command, not spawn anyway.
  local spawned = false
  veafSpawn.registerCommandHandler("unit", "OPEN", function()
    spawned = true
    return nil
  end)
  veafSpawn.executeCommand({ x = 0, y = 0, z = 0 }, "_spawn unit, name shilka, headng 90", 1, nil, true)
  luaunit.assertFalse(spawned)
end

--- A persistent campaign's spawn gate (FEAT-DYNAMIC-CAMPAIGN ticket 14): asked before the handler with the
--- command's key, told after it with the group, never for a script's spawn.
function TestVeafSpawnCore:_runGated(allowed, groupName, scripted)
  local calls = { handled = false, gate = {}, paid = {} }
  veafSpawn.commandHandlers = {}
  veafSpawn.registerCommandHandler("unit", "OPEN", function()
    calls.handled = true
    return groupName
  end)
  veafSpawn.spawnGate = function(key, options, requester)
    table.insert(calls.gate, { key, options.side, requester })
    return allowed
  end
  veafSpawn.spawnPaid = function(key, _, group)
    table.insert(calls.paid, { key, group })
  end
  veafSpawn.executeCommand({ x = 0, y = 0, z = 0 }, "_spawn unit, name shilka", 1, nil, true, nil, nil, nil, nil, nil, 2, scripted)
  veafSpawn.spawnGate, veafSpawn.spawnPaid = nil, nil
  return calls
end

function TestVeafSpawnCore:test_a_refused_spawn_never_reaches_its_handler()
  local calls = self:_runGated(false, "g")
  luaunit.assertFalse(calls.handled)
  luaunit.assertEquals(calls.gate, { { "unit", 1, 2 } })
  luaunit.assertEquals(calls.paid, {})
end

function TestVeafSpawnCore:test_an_allowed_spawn_is_paid_once_it_spawned_something()
  luaunit.assertEquals(self:_runGated(true, "g").paid, { { "unit", "g" } })
  luaunit.assertEquals(self:_runGated(true, nil).paid, {})
end

function TestVeafSpawnCore:test_a_multiplied_spawn_is_gated_once_and_each_copy_paid()
  -- accepted or refused whole, never in part (FEAT-DYNAMIC-CAMPAIGN ticket 14, David 2026-11-16)
  local gates, paid = 0, 0
  veafSpawn.commandHandlers = {}
  veafSpawn.registerCommandHandler("unit", "OPEN", function()
    return "g"
  end)
  veafSpawn.spawnGate = function()
    gates = gates + 1
    return true
  end
  veafSpawn.spawnPaid = function()
    paid = paid + 1
  end
  veafSpawn.executeCommand(
    { x = 0, y = 0, z = 0 },
    "_spawn unit, name shilka, multiplier 3",
    1,
    nil,
    true,
    nil,
    nil,
    nil,
    nil,
    nil,
    2,
    false
  )
  veafSpawn.spawnGate, veafSpawn.spawnPaid = nil, nil
  luaunit.assertEquals({ gates, paid }, { 1, 3 })
end

function TestVeafSpawnCore:test_a_scripted_spawn_is_neither_gated_nor_paid()
  local calls = self:_runGated(false, "g", true)
  luaunit.assertTrue(calls.handled)
  luaunit.assertEquals(calls.gate, {})
  luaunit.assertEquals(calls.paid, {})
end

--- FIX-DOC-REVIEW-6-44-LUA ticket 01: a written `side` wins over a country of the other side, the one an
--- alias such as `-arty` (`country USA`) carries; `-arty, side red` used to spawn a blue battery.
function TestVeafSpawnCore:_spawnedOptions(command)
  local seen = nil
  veafSpawn.registerCommandHandler("unit", "OPEN", function(_, options)
    seen = { side = options.side, country = options.country }
    return nil
  end)
  veafSpawn.executeCommand({ x = 0, y = 0, z = 0 }, command, 2, nil, true)
  return seen
end

function TestVeafSpawnCore:test_a_written_side_drops_the_country_of_the_other_side()
  local seen = self:_spawnedOptions("_spawn unit, name M-109, country USA, side red")
  luaunit.assertEquals(seen.side, 1)
  luaunit.assertEquals(veaf.getCoalitionForCountry(seen.country, true), 1)
end

function TestVeafSpawnCore:test_a_written_side_keeps_a_country_of_its_own_side()
  luaunit.assertEquals(self:_spawnedOptions("_spawn unit, name M-109, country USA, side blue"), { side = 2, country = "USA" })
end

function TestVeafSpawnCore:test_known_parameters_still_spawn()
  -- A valid command (no unknown parameter) still reaches its handler.
  local spawned = false
  veafSpawn.registerCommandHandler("unit", "OPEN", function()
    spawned = true
    return nil
  end)
  veafSpawn.executeCommand({ x = 0, y = 0, z = 0 }, "_spawn unit, name shilka, heading 90", 1, nil, true)
  luaunit.assertTrue(spawned)
end

function TestVeafSpawnCore:test_security_gate_blocks_handler_when_check_fails()
  local orig = veafSecurity.checkSecurity_MM
  veafSecurity.checkSecurity_MM = function()
    return false
  end
  local called = false
  veafSpawn.registerCommandHandler("mmGetFlag", "MM", function()
    called = true
  end)
  -- check fails -> handler must not run
  veafSpawn.executeCommand({ x = 0, y = 0, z = 0 }, "_mm getflag, name f", 2, 0, false, nil, nil, nil, nil, false)
  veafSecurity.checkSecurity_MM = orig
  luaunit.assertFalse(called)
end

function TestVeafSpawnCore:test_security_gate_allows_handler_when_check_passes()
  local orig = veafSecurity.checkSecurity_MM
  veafSecurity.checkSecurity_MM = function()
    return true
  end
  local called = false
  veafSpawn.registerCommandHandler("mmGetFlag", "MM", function()
    called = true
  end)
  veafSpawn.executeCommand({ x = 0, y = 0, z = 0 }, "_mm getflag, name f", 2, 0, false, nil, nil, nil, nil, false)
  veafSecurity.checkSecurity_MM = orig
  luaunit.assertTrue(called)
end

function TestVeafSpawnCore:test_security_gate_fail_closed_on_unknown_level()
  local called = false
  -- Registration refuses an unknown level outright now, so it is injected afterwards: this
  -- pins the *direction* of the dispatcher's fallback, which must deny rather than pass.
  veafSpawn.registerCommandHandler("mmGetFlag", "MM", function()
    called = true
  end)
  veafSpawn.commandHandlers[1].security = "BOGUS"
  veafSpawn.executeCommand({ x = 0, y = 0, z = 0 }, "_mm getflag, name f", 2, 0, false, nil, nil, nil, nil, false)
  luaunit.assertFalse(called)
end

function TestVeafSpawnCore:test_security_gate_bypassed_when_bypassSecurity()
  local orig = veafSecurity.checkSecurity_MM
  veafSecurity.checkSecurity_MM = function()
    return false
  end
  local called = false
  veafSpawn.registerCommandHandler("mmGetFlag", "MM", function()
    called = true
  end)
  -- bypassSecurity = true -> handler runs even though the check would fail
  veafSpawn.executeCommand({ x = 0, y = 0, z = 0 }, "_mm getflag, name f", 2, 0, true, nil, nil, nil, nil, false)
  veafSecurity.checkSecurity_MM = orig
  luaunit.assertTrue(called)
end

function TestVeafSpawnCore:test_executeCommand_nil_text()
  local result = veafSpawn.executeCommand({ x = 0, y = 0, z = 0 }, nil, 2, 0, true, nil, nil, nil, nil, false)
  luaunit.assertFalse(result)
end

function TestVeafSpawnCore:test_executeCommand_nonmatching_text()
  local result = veafSpawn.executeCommand({ x = 0, y = 0, z = 0 }, "hello world", 2, 0, true, nil, nil, nil, nil, false)
  luaunit.assertFalse(result)
end

function TestVeafSpawnCore:test_addPointToDrawing_no_name()
  veafSpawn.addPointToDrawing({ x = 0, y = 0, z = 0 }, nil, nil, nil, nil, false)
  luaunit.assertEquals(next(veafSpawn.drawings), nil)
end

function TestVeafSpawnCore:test_addPointToDrawing_creates()
  veafSpawn.addPointToDrawing({ x = 0, y = 0, z = 0 }, "MyLine", nil, nil, nil, false)
  luaunit.assertNotNil(veafSpawn.drawings["myline"])
end

function TestVeafSpawnCore:test_addPointToDrawing_twice()
  veafSpawn.addPointToDrawing({ x = 0, y = 0, z = 0 }, "MyLine", nil, nil, nil, false)
  veafSpawn.addPointToDrawing({ x = 10, y = 0, z = 10 }, "MyLine", nil, nil, nil, false)
  luaunit.assertNotNil(veafSpawn.drawings["myline"])
end

function TestVeafSpawnCore:test_drawCircle()
  veafSpawn.drawCircle({ x = 0, y = 0, z = 0 }, "C1", 3000, nil, nil, nil)
  luaunit.assertNotNil(veafSpawn.drawings["c1"])
end

function TestVeafSpawnCore:test_drawSquare()
  veafSpawn.drawSquare({ x = 0, y = 0, z = 0 }, "S1", 2000, nil, nil, nil)
  luaunit.assertNotNil(veafSpawn.drawings["s1"])
end

function TestVeafSpawnCore:test_eraseDrawing_nil_name()
  veafSpawn.eraseDrawing(nil)
  luaunit.assertTrue(true)
end

function TestVeafSpawnCore:test_eraseDrawing_not_found()
  veafSpawn.eraseDrawing("nonexistent")
  luaunit.assertTrue(true)
end

function TestVeafSpawnCore:test_eraseDrawing_existing()
  veafSpawn.drawCircle({ x = 0, y = 0, z = 0 }, "Erase1", 1000, nil, nil, nil)
  luaunit.assertNotNil(veafSpawn.drawings["erase1"])
  veafSpawn.eraseDrawing("Erase1")
  luaunit.assertNil(veafSpawn.drawings["erase1"])
end

function TestVeafSpawnCore:test_doSpawnGroup_string_not_found()
  -- veafUnits.findGroup returns nil → doSpawnGroup returns nil
  local result =
    veafSpawn.doSpawnGroup({ x = 0, y = 0, z = 0 }, 0, "NonExistentGroup", nil, "usa", 0, 0, 10, nil, true, false, false, false)
  luaunit.assertNil(result)
end

function TestVeafSpawnCore:test_doSpawnGroup_table()
  local grpDef = {
    groupName = "TestGrp",
    description = "Test ground group",
    units = {},
    naval = false,
    air = false,
  }
  local result = veafSpawn.doSpawnGroup({ x = 0, y = 0, z = 0 }, 0, grpDef, nil, "usa", 0, 0, 10, nil, true, false, false, false)
  luaunit.assertIsString(result)
end

function TestVeafSpawnCore:test_missionMasterSetMessagingMode()
  veafSpawn.missionMasterSetMessagingMode(false, 99)
  luaunit.assertFalse(veafSpawn.missionMasterRunnables.__silent)
  luaunit.assertEquals(veafSpawn.missionMasterRunnables.__toGroupId, 99)
end

function TestVeafSpawnCore:test_missionMasterAddRunnable()
  veafSpawn.missionMasterAddRunnable("MYCODE", function()
    return 42
  end, nil)
  luaunit.assertNotNil(veafSpawn.missionMasterRunnables["MYCODE"])
end

function TestVeafSpawnCore:test_missionMasterRun_empty_name()
  veafSpawn.missionMasterRun("")
  luaunit.assertTrue(true)
end

function TestVeafSpawnCore:test_missionMasterRun_not_found()
  veafSpawn.missionMasterRun("UNKNOWN")
  luaunit.assertTrue(true)
end

function TestVeafSpawnCore:test_missionMasterRun_success()
  veafSpawn.missionMasterAddRunnable("OK", function()
    return 99
  end, nil)
  veafSpawn.missionMasterRun("OK")
  luaunit.assertTrue(true)
end

function TestVeafSpawnCore:test_missionMasterRun_error()
  veafSpawn.missionMasterAddRunnable("ERR", function()
    error("boom")
  end, nil)
  veafSpawn.missionMasterRun("ERR")
  luaunit.assertTrue(true)
end

function TestVeafSpawnCore:test_missionMasterSetFlag_nil_name()
  veafSpawn.missionMasterSetFlag(nil, 0)
  luaunit.assertTrue(true)
end

function TestVeafSpawnCore:test_missionMasterSetFlag()
  veafSpawn.missionMasterSetFlag("F1", 5)
  luaunit.assertTrue(true)
end

function TestVeafSpawnCore:test_missionMasterGetFlag_nil_name()
  veafSpawn.missionMasterGetFlag(nil)
  luaunit.assertTrue(true)
end

function TestVeafSpawnCore:test_missionMasterGetFlag()
  veafSpawn.missionMasterGetFlag("F1")
  luaunit.assertTrue(true)
end

function TestVeafSpawnCore:test_missionMasterAddValueToFlag_nil_name()
  veafSpawn.missionMasterAddValueToFlag(nil, 1)
  luaunit.assertTrue(true)
end

function TestVeafSpawnCore:test_missionMasterAddValueToFlag()
  veafSpawn.missionMasterAddValueToFlag("F1", 3)
  luaunit.assertTrue(true)
end

function TestVeafSpawnCore:test_missionMasterIncrementFlag()
  veafSpawn.missionMasterIncrementFlagValue("F1")
  luaunit.assertTrue(true)
end

function TestVeafSpawnCore:test_missionMasterDecrementFlag()
  veafSpawn.missionMasterDecrementFlagValue("F1")
  luaunit.assertTrue(true)
end

-- ---------------------------------------------------------------------------
-- TestVeafSpawnGround
-- ---------------------------------------------------------------------------
TestVeafSpawnGround = {}

function TestVeafSpawnGround:setUp()
  dcs_mocks.reset()
  veaf.DO_NOT_EXPORT_JSON_FILES = true
  self._savedCtld = ctld
  self._savedConfig = veaf.config.ctld
end

function TestVeafSpawnGround:tearDown()
  ctld = self._savedCtld
  veaf.config.ctld = self._savedConfig
end

-- A FOB needs CTLD, and there are three ways not to have it. The v1 code knew only one
-- (veaf.ctld_initialized, set by the init wrapper); the module gate distinguishes them.

function TestVeafSpawnGround:test_spawnFob_without_the_ctld_script()
  ctld = nil
  local result = veafSpawn.spawnFob({ x = 0, y = 0, z = 0 }, 0, "TestFOB", "usa", "simple", 1, 0, 10, true, false)
  luaunit.assertNil(result)
end

function TestVeafSpawnGround:test_spawnFob_with_the_ctld_module_disabled()
  veaf.config.ctld = { enable = false }
  local result = veafSpawn.spawnFob({ x = 0, y = 0, z = 0 }, 0, "TestFOB", "usa", "simple", 1, 0, 10, true, false)
  luaunit.assertNil(result)
end

function TestVeafSpawnGround:test_spawnFob_with_ctld_loaded_but_never_started()
  -- The third state, and the one that used to crash rather than refuse: the script is there
  -- and the module is on, but nothing called veaf.ctld_initialize(), so CTLD's configuration
  -- was never read (FIX-CTLD-NEVER-INITIALIZED).
  CTLDConfig._instance.isLoaded = false
  local result = veafSpawn.spawnFob({ x = 0, y = 0, z = 0 }, 0, "TestFOB", "usa", "simple", 1, 0, 10, true, false)
  luaunit.assertNil(result)
  luaunit.assertEquals(#CTLDZoneManager._instance.calls, 0)
end

function TestVeafSpawnGround:test_spawnFarp_invisible()
  local result = veafSpawn.spawnFarp({ x = 0, y = 0, z = 0 }, 0, "FARP-Alpha", "usa", "invisible", 2, 0, 10, true, false, true)
  luaunit.assertEquals(result, "FARP-Alpha")
end

function TestVeafSpawnGround:test_spawnFarp_quad()
  local result = veafSpawn.spawnFarp({ x = 0, y = 0, z = 0 }, 0, "FARP-Quad", "usa", "quad", 2, 0, 10, true, false, true)
  luaunit.assertEquals(result, "FARP-Quad")
end

function TestVeafSpawnGround:test_spawnFarp_single()
  local result = veafSpawn.spawnFarp({ x = 0, y = 0, z = 0 }, 0, "FARP-Single", "usa", "single", 2, 0, 10, true, false, true)
  luaunit.assertEquals(result, "FARP-Single")
end

function TestVeafSpawnGround:test_spawnFarp_pad()
  local result = veafSpawn.spawnFarp({ x = 0, y = 0, z = 0 }, 0, "FARP-Pad", "usa", "pad", 2, 0, 10, true, false, true)
  luaunit.assertEquals(result, "FARP-Pad")
end

function TestVeafSpawnGround:test_spawnFarp_empty_name_generates_mgrs()
  -- coord.LLtoMGRS returns a table with MGRSDigraph="XX" etc.
  local result = veafSpawn.spawnFarp({ x = 0, y = 0, z = 0 }, 0, "", "usa", "invisible", 2, 0, 10, true, false, true)
  luaunit.assertIsString(result)
  luaunit.assertStrContains(result, "FARP")
end

function TestVeafSpawnGround:test_spawnInfantryGroup()
  local result = veafSpawn.spawnInfantryGroup({ x = 0, y = 0, z = 0 }, 0, nil, "usa", 2, 0, 10, 1, 0, 3, true, false)
  luaunit.assertIsString(result)
end

function TestVeafSpawnGround:test_spawnArmoredPlatoon()
  local result = veafSpawn.spawnArmoredPlatoon({ x = 0, y = 0, z = 0 }, 0, nil, "usa", 2, 0, 10, 1, 1, 3, true, false, false)
  luaunit.assertIsString(result)
end

function TestVeafSpawnGround:test_spawnAirDefenseBattery()
  local result = veafSpawn.spawnAirDefenseBattery({ x = 0, y = 0, z = 0 }, 0, nil, "usa", 2, 0, 10, 1, true, false, false)
  luaunit.assertIsString(result)
end

function TestVeafSpawnGround:test_spawnTransportCompany()
  local result = veafSpawn.spawnTransportCompany({ x = 0, y = 0, z = 0 }, 0, nil, "usa", 2, 0, 10, 1, 3, true, false, false)
  luaunit.assertIsString(result)
end

function TestVeafSpawnGround:test_spawnFullCombatGroup()
  local result = veafSpawn.spawnFullCombatGroup({ x = 0, y = 0, z = 0 }, 0, nil, "usa", 2, 0, 10, 1, 1, 3, true, false)
  luaunit.assertIsString(result)
end

--- FIX-DOC-REVIEW-6-44-LUA ticket 05: without `country`, a spawn takes the first country of its `side`,
--- instead of handing DCS a group with no country (nothing spawned).
function TestVeafSpawnGround:_countryOf(spawn)
  local added = {}
  local savedAddGroup = veaf.addGroup
  veaf.addGroup = function(group)
    table.insert(added, group.country)
  end
  spawn()
  veaf.addGroup = savedAddGroup
  luaunit.assertEquals(#added, 1, "nothing was handed to DCS")
  return added[1]
end

function TestVeafSpawnGround:test_dynamic_ground_spawns_without_country_take_the_country_of_their_side()
  local red = veaf.getCountryForCoalition(1)
  local blue = veaf.getCountryForCoalition(2)
  local p = { x = 0, y = 0, z = 0 }
  luaunit.assertEquals(
    self:_countryOf(function()
      veafSpawn.spawnInfantryGroup(p, 0, nil, nil, 2, 0, 10, 1, 0, 3, true, false)
    end),
    blue
  )
  luaunit.assertEquals(
    self:_countryOf(function()
      veafSpawn.spawnArmoredPlatoon(p, 0, nil, nil, 1, 0, 10, 1, 1, 3, true, false, false)
    end),
    red
  )
  luaunit.assertEquals(
    self:_countryOf(function()
      veafSpawn.spawnAirDefenseBattery(p, 0, nil, nil, 2, 0, 10, 1, true, false, false)
    end),
    blue
  )
  luaunit.assertEquals(
    self:_countryOf(function()
      veafSpawn.spawnTransportCompany(p, 0, nil, nil, 2, 0, 10, 1, 3, true, false, false)
    end),
    blue
  )
  luaunit.assertEquals(
    self:_countryOf(function()
      veafSpawn.spawnFullCombatGroup(p, 0, nil, nil, 1, 0, 10, 1, 1, 3, true, false)
    end),
    red
  )
end

function TestVeafSpawnGround:test_a_unit_without_country_nor_alt_spawns_red_on_the_ground()
  local origFind = veafUnits.findUnit
  veafUnits.findUnit = function()
    return { displayName = "T-72B", typeName = "T-72B", air = false, static = false, naval = false }
  end
  local country = self:_countryOf(function()
    veafSpawn.spawnUnit({ x = 0, y = 0, z = 0 }, 0, "T-72B", nil, nil, nil, 0, nil, nil, false, nil, nil, nil, true, false)
  end)
  veafUnits.findUnit = origFind
  luaunit.assertEquals(country, veaf.getCountryForCoalition(1))
end

-- ---------------------------------------------------------------------------
-- TestVeafSpawnGroundSceneryAware — FEAT-SCENERY-AWARE-SPAWN
--
-- The four dynamic ground spawners and the generic doSpawnGroup now pick their
-- group centre through veaf.findSpawnPoint instead of jittering once and using the
-- result unvalidated. What is pinned here is the wiring, not the search itself
-- (that lives in test_veaf.lua): the centre that reaches placeGroup, and the
-- single abort-with-one-message when no point works anywhere.
-- ---------------------------------------------------------------------------
TestVeafSpawnGroundSceneryAware = {}

function TestVeafSpawnGroundSceneryAware:setUp()
  dcs_mocks.reset()
  veaf.DO_NOT_EXPORT_JSON_FILES = true
  self._savedDisposition = Disposition
  self._savedGetSurfaceType = land.getSurfaceType
  self._savedGetRandPoint = veaf.getRandomPointInCircle
  self._savedPlaceGroup = veafUnits.placeGroup
  self._savedOptOut = veaf.doNotAvoidScenery
  self._savedGenerateCasGroup = veafCasMission.generateCasGroup
  Disposition = nil
  veaf.doNotAvoidScenery = false
  -- Record the centre every spawn hands to placeGroup, then delegate.
  self.centres = {}
  veafUnits.placeGroup = function(group, spawnPoint, spacing, hdg, hasDest)
    table.insert(self.centres, { x = spawnPoint.x, y = spawnPoint.y, z = spawnPoint.z })
    return self._savedPlaceGroup(group, spawnPoint, spacing, hdg, hasDest)
  end
  -- spawnFullCombatGroup does not go through placeGroup: it builds its units with
  -- veafCasMission.generateCasGroup and hands them straight to _createDcsUnits. Recorded
  -- separately so a spawner that reaches neither hook cannot pass by being invisible.
  self.casCentres = {}
  veafCasMission.generateCasGroup = function(groupName, spawnPoint, size, defense, armor, spacing, side)
    table.insert(self.casCentres, { x = spawnPoint.x, y = spawnPoint.y, z = spawnPoint.z })
    return self._savedGenerateCasGroup(groupName, spawnPoint, size, defense, armor, spacing, side)
  end
  -- Whether the group was offered to the rigid translation, and whether the caller claimed to own
  -- the placement. The centre hooks above say nothing about this, and the entry gate is exactly
  -- where the first cut of the lot went inert.
  self._savedSettleGroup = veafUnits.settleGroup
  self.settleCalls = {}
  veafUnits.settleGroup = function(units, honourDeclaredPosition)
    table.insert(self.settleCalls, { count = #units, honoured = honourDeclaredPosition })
    return 0
  end
end

function TestVeafSpawnGroundSceneryAware:tearDown()
  Disposition = self._savedDisposition
  land.getSurfaceType = self._savedGetSurfaceType
  veaf.getRandomPointInCircle = self._savedGetRandPoint
  veafUnits.placeGroup = self._savedPlaceGroup
  veafCasMission.generateCasGroup = self._savedGenerateCasGroup
  veafUnits.settleGroup = self._savedSettleGroup
  veaf.doNotAvoidScenery = self._savedOptOut
end

--- All water, so every tier is exhausted.
function TestVeafSpawnGroundSceneryAware:_allWater()
  land.getSurfaceType = function()
    return land.SurfaceType.WATER
  end
end

--- Jitter walks the given x offsets, one per call; water is decided by x.
function TestVeafSpawnGroundSceneryAware:_jitter(xs, waterXs)
  local water = {}
  for _, x in ipairs(waterXs or {}) do
    water[x] = true
  end
  land.getSurfaceType = function(vec2)
    if water[vec2.x] then
      return land.SurfaceType.WATER
    end
    return land.SurfaceType.LAND
  end
  local calls = 0
  veaf.getRandomPointInCircle = function(spot, _r)
    calls = calls + 1
    return { x = xs[calls] or xs[#xs], y = 0, z = spot.z or 0 }
  end
end

--- FIX-DEMO-MISSION-FINDINGS 05: `-cargoships` at open sea, measured in DCS 2026-10-05, created
--- no group and said nothing. The group centre was searched on land, for ships.
function TestVeafSpawnGroundSceneryAware:test_a_naval_group_spawns_at_sea()
  self:_allWater()
  -- The three shortcut groups as veaf-units.yaml declares them. veafUnits is stubbed in this suite
  -- (dcs_mocks.lua), so findGroup answers with what the real one returns — the database entry run
  -- through processGroup, `naval` set from its units — and placeGroup puts each unit at the centre.
  local groups = {
    ["cargoships"] = { "Dry-cargo ship-1", "Dry-cargo ship-2", "ELNYA" },
    ["cargoships-escorted"] = { "Dry-cargo ship-1", "Dry-cargo ship-2", "ELNYA", "MOLNIYA", "ALBATROS", "NEUSTRASH" },
    ["combatships"] = { "MOLNIYA", "ALBATROS", "NEUSTRASH" },
  }
  local savedFindGroup, savedFindUnit, savedPlaceGroup = veafUnits.findGroup, veafUnits.findUnit, veafUnits.placeGroup
  veafUnits.findGroup = function(alias)
    local types = groups[alias]
    if not types then
      return nil
    end
    local units = {}
    for _, typeName in ipairs(types) do
      table.insert(units, { displayName = typeName, typeName = typeName, naval = true, air = false, static = false })
    end
    return { groupName = alias, description = alias, disposition = { h = 20, w = 20 }, units = units, naval = true }
  end
  veafUnits.placeGroup = function(group, spawnPoint)
    for _, unit in ipairs(group.units) do
      unit.spawnPoint = { x = spawnPoint.x, y = spawnPoint.y, z = spawnPoint.z, hdg = 0 }
    end
    return group, {}
  end
  for _, name in ipairs({ "cargoships", "cargoships-escorted", "combatships" }) do
    local added = {}
    local savedAddGroup = veaf.addGroup
    veaf.addGroup = function(group)
      table.insert(added, group)
    end
    local result = veafSpawn.spawnGroup({ x = -250000, y = 0, z = 575000 }, 0, name, nil, "RUSSIA", 0, 0, 10, nil, true, false, false)
    veaf.addGroup = savedAddGroup
    luaunit.assertIsString(result, name)
    luaunit.assertEquals(#added, 1, name)
    luaunit.assertEquals(added[1].category, "SHIP", name)
    luaunit.assertTrue(#added[1].units > 0, name .. ": every ship was dropped")
  end
  veafUnits.findGroup, veafUnits.findUnit, veafUnits.placeGroup = savedFindGroup, savedFindUnit, savedPlaceGroup
end

--- The review of FIX-DEMO-MISSION-FINDINGS 05: a ship refuses shallow water (`checkPositionForUnit`
--- reads `veaf.OPEN_WATER`), so the group centre must be searched on open water too — otherwise a
--- centre "found" in the shallows hands every ship to a check that drops it.
function TestVeafSpawnGroundSceneryAware:test_a_naval_group_is_not_centred_in_the_shallows()
  land.getSurfaceType = function()
    return land.SurfaceType.SHALLOW_WATER
  end
  local savedFindGroup = veafUnits.findGroup
  veafUnits.findGroup = function(alias)
    return {
      groupName = alias,
      description = alias,
      disposition = { h = 20, w = 20 },
      naval = true,
      units = { { displayName = "ELNYA", typeName = "ELNYA", naval = true } },
    }
  end
  local added = 0
  local savedAddGroup = veaf.addGroup
  veaf.addGroup = function()
    added = added + 1
  end
  local result = veafSpawn.spawnGroup({ x = 0, y = 0, z = 0 }, 0, "cargoships", nil, "RUSSIA", 0, 0, 10, nil, true, false, false)
  veaf.addGroup = savedAddGroup
  veafUnits.findGroup = savedFindGroup
  luaunit.assertNil(result, "a ship group was centred in shallow water")
  luaunit.assertEquals(added, 0)
end

function TestVeafSpawnGroundSceneryAware:test_a_water_candidate_is_skipped_and_the_spawn_still_happens()
  -- Before this lot the first jitter was used as-is, so this spawn put its centre in
  -- the sea and every unit was dropped downstream one by one.
  self:_jitter({ 100, 700 }, { 100 })
  local result = veafSpawn.spawnInfantryGroup({ x = 0, y = 0, z = 0 }, 1000, nil, "usa", 2, 0, 10, 1, 0, 3, true, false)
  luaunit.assertIsString(result)
  luaunit.assertEquals(#self.centres, 1)
  luaunit.assertEquals(self.centres[1].x, 700, "the water candidate must not become the group centre")
end

function TestVeafSpawnGroundSceneryAware:test_a_spawn_with_the_default_radius_still_settles_its_group()
  -- Measured in DCS on GermanyCW-v6, 2026-09-25: 100 of the 118 spawn commands of one launch pass
  -- `radius 0` -- `sa10`, `sa11`, `sa15_squad`, `ewr`, `patriot`, `msta`, i.e. every air-defence
  -- group this lot exists for, `combatZone_Wittstock`'s S-300 (13 units of 14 under trees) included.
  -- An entry gate keyed on the radius would make the whole lot a no-op on the real mission while
  -- every unit test stayed green, because they all state a radius. This one states none, on purpose.
  --
  -- What is pinned is that the spawner hands `settleGroup` **no exemption at all**: passing the
  -- radius down, whatever its value, is precisely the defect. Whether the group then moves is
  -- `settleGroup`'s own business and is tested against the real function in test_veafUnits.lua.
  self:_jitter({ 0 })
  local result = veafSpawn.spawnInfantryGroup({ x = 0, y = 0, z = 0 }, 0, nil, "usa", 2, 0, 10, 1, 0, 3, true, false)
  luaunit.assertIsString(result)
  luaunit.assertEquals(#self.settleCalls, 1, "the group must be offered to the rigid translation")
  luaunit.assertNil(self.settleCalls[1].honoured, "a command that stated no radius exempts nothing")
end

function TestVeafSpawnGroundSceneryAware:test_the_full_combat_group_owns_its_placement()
  -- Its units are several groups already settled one by one by veafCasMission.placeGroup, so
  -- settling the flat list again would translate the whole combat group as one formation.
  self:_jitter({ 0 })
  veafSpawn.spawnFullCombatGroup({ x = 0, y = 0, z = 0 }, 1000, nil, "usa", 2, 0, 10, 1, 0, 1, true, false)
  for _, call in ipairs(self.settleCalls) do
    luaunit.assertEquals(call.honoured, true, "the full combat group declares it owns its placement")
  end
end

function TestVeafSpawnGroundSceneryAware:test_no_position_anywhere_aborts_before_placing_anything()
  self:_allWater()
  local result = veafSpawn.spawnInfantryGroup({ x = 0, y = 0, z = 0 }, 1000, nil, "usa", 2, 0, 10, 1, 0, 3, false, false)
  luaunit.assertNil(result)
  luaunit.assertEquals(#self.centres, 0, "placeGroup must not run when no centre was found")
  -- The suite loads veafI18n since FEAT-CONVOY-WAYPOINTS (its tests assert on the messages a convoy
  -- command gives the player), so `veaf.t` resolves rather than echoing the key. Matching on the
  -- rendered text keeps the assertion on what a player actually reads.
  luaunit.assertEquals(#dcs_mocks.messagesContaining(veaf.t("spawn.no_position_group")), 1, "exactly one message, not one per unit")
end

function TestVeafSpawnGroundSceneryAware:test_silent_failure_says_nothing_to_the_players()
  self:_allWater()
  local result = veafSpawn.spawnInfantryGroup({ x = 0, y = 0, z = 0 }, 1000, nil, "usa", 2, 0, 10, 1, 0, 3, true, false)
  luaunit.assertNil(result)
  luaunit.assertEquals(#dcs_mocks.messages, 0)
end

function TestVeafSpawnGroundSceneryAware:test_armored_platoon_aborts_the_same_way()
  self:_allWater()
  local result = veafSpawn.spawnArmoredPlatoon({ x = 0, y = 0, z = 0 }, 1000, nil, "usa", 2, 0, 10, 1, 1, 3, true, false, false)
  luaunit.assertNil(result)
  luaunit.assertEquals(#self.centres, 0)
end

function TestVeafSpawnGroundSceneryAware:test_air_defense_battery_aborts_the_same_way()
  self:_allWater()
  local result = veafSpawn.spawnAirDefenseBattery({ x = 0, y = 0, z = 0 }, 1000, nil, "usa", 2, 0, 10, 1, true, false, false)
  luaunit.assertNil(result)
  luaunit.assertEquals(#self.centres, 0)
end

function TestVeafSpawnGroundSceneryAware:test_transport_company_aborts_the_same_way()
  self:_allWater()
  local result = veafSpawn.spawnTransportCompany({ x = 0, y = 0, z = 0 }, 1000, nil, "usa", 2, 0, 10, 1, 3, true, false, false)
  luaunit.assertNil(result)
  luaunit.assertEquals(#self.centres, 0)
end

-- FIX-PLACEMENT-IGNORES-SCENERY ticket 01. The four spawners above were wired to
-- veaf.findSpawnPoint by FEAT-SCENERY-AWARE-SPAWN and this one was not — which is why there
-- was no test for it here either. It is a marker command
-- (registerCommandHandler("fullCombatGroup", …) on an eventPos), so it aborts and reports,
-- unlike the combat zone elements of ticket 02 which fall back instead.

function TestVeafSpawnGroundSceneryAware:test_full_combat_group_aborts_the_same_way()
  self:_allWater()
  local result = veafSpawn.spawnFullCombatGroup({ x = 0, y = 0, z = 0 }, 1000, nil, "usa", 2, 0, 10, 1, 1, 3, false, false)
  luaunit.assertNil(result)
  luaunit.assertEquals(#self.casCentres, 0, "no group must be generated when no centre was found")
  luaunit.assertEquals(#dcs_mocks.messagesContaining(veaf.t("spawn.no_position_group")), 1, "exactly one message, not one per unit")
end

function TestVeafSpawnGroundSceneryAware:test_full_combat_group_silent_failure_says_nothing()
  self:_allWater()
  local result = veafSpawn.spawnFullCombatGroup({ x = 0, y = 0, z = 0 }, 1000, nil, "usa", 2, 0, 10, 1, 1, 3, true, false)
  luaunit.assertNil(result)
  luaunit.assertEquals(#dcs_mocks.messages, 0)
end

function TestVeafSpawnGroundSceneryAware:test_full_combat_group_skips_a_water_candidate()
  -- Before this ticket the first jitter was used as-is, so a whole combat group could be
  -- centred in the sea: placePointOnLand only writes the terrain height, it does not reject water.
  self:_jitter({ 100, 700 }, { 100 })
  local result = veafSpawn.spawnFullCombatGroup({ x = 0, y = 0, z = 0 }, 1000, nil, "usa", 2, 0, 10, 1, 1, 3, true, false)
  luaunit.assertIsString(result)
  luaunit.assertEquals(#self.casCentres, 1)
  luaunit.assertEquals(self.casCentres[1].x, 700, "the water candidate must not become the group centre")
end

function TestVeafSpawnGroundSceneryAware:test_full_combat_group_passes_its_own_radius_through()
  -- A zero radius means "exactly here", and findSpawnPoint honours that by not consulting the
  -- scenery singleton at all. Asserting on Disposition rather than on the returned point is
  -- deliberate: the default mist mock returns the centre unjittered, so a point assertion would
  -- pass even if the spawner hardcoded a radius. What must be pinned is that the caller's radius
  -- reaches the search — which is this class's job, the search itself being covered in test_veaf.lua.
  local asked = false
  Disposition = {
    getSimpleZones = function()
      asked = true
      return {}
    end,
  }
  local result = veafSpawn.spawnFullCombatGroup({ x = 123, y = 0, z = 456 }, 0, nil, "usa", 2, 0, 10, 1, 1, 3, true, false)
  luaunit.assertIsString(result)
  luaunit.assertFalse(asked, "a zero radius must not consult the scenery singleton")
  luaunit.assertEquals(#self.casCentres, 1)
  luaunit.assertEquals(self.casCentres[1].x, 123)
  luaunit.assertEquals(self.casCentres[1].z, 456)
end

function TestVeafSpawnGroundSceneryAware:test_full_combat_group_takes_the_scenery_aware_point()
  Disposition = {
    getSimpleZones = function()
      return { { x = 420, y = 0, z = 77 } }
    end,
  }
  self:_jitter({ 100 })
  local result = veafSpawn.spawnFullCombatGroup({ x = 0, y = 0, z = 0 }, 1000, nil, "usa", 2, 0, 10, 1, 1, 3, true, false)
  luaunit.assertIsString(result)
  luaunit.assertEquals(self.casCentres[1].x, 420)
  luaunit.assertEquals(self.casCentres[1].z, 77)
end

function TestVeafSpawnGroundSceneryAware:test_scenery_aware_point_becomes_the_group_centre()
  -- Was written with a candidate at x=4200 for a 1000 m request, and passed — which is exactly
  -- the bug measured in a live DCS on 2026-08-06: Disposition's radius argument does not bound
  -- its answers, and tier 1 had no distance test, so a group could be placed kilometres from
  -- where it was asked for. The candidate is now inside the requested radius; the rejection is
  -- pinned by the test below.
  Disposition = {
    getSimpleZones = function()
      return { { x = 420, y = 0, z = 77 } }
    end,
  }
  self:_jitter({ 100 })
  local result = veafSpawn.spawnInfantryGroup({ x = 0, y = 0, z = 0 }, 1000, nil, "usa", 2, 0, 10, 1, 0, 3, true, false)
  luaunit.assertIsString(result)
  luaunit.assertEquals(self.centres[1].x, 420)
  luaunit.assertEquals(self.centres[1].z, 77)
end

function TestVeafSpawnGroundSceneryAware:test_a_far_scenery_point_does_not_become_the_group_centre()
  -- 4200 m for a 1000 m request. The whole group used to move there in silence.
  Disposition = {
    getSimpleZones = function()
      return { { x = 4200, y = 0, z = 77 } }
    end,
  }
  self:_jitter({ 100 })
  local result = veafSpawn.spawnInfantryGroup({ x = 0, y = 0, z = 0 }, 1000, nil, "usa", 2, 0, 10, 1, 0, 3, true, false)
  luaunit.assertIsString(result)
  luaunit.assertEquals(self.centres[1].x, 100, "out-of-range scenery point must give way to the jitter tier")
end

function TestVeafSpawnGroundSceneryAware:test_opt_out_ignores_the_singleton()
  local called = false
  Disposition = {
    getSimpleZones = function()
      called = true
      return { { x = 4200, y = 0, z = 77 } }
    end,
  }
  veaf.doNotAvoidScenery = true
  self:_jitter({ 100 })
  veafSpawn.spawnInfantryGroup({ x = 0, y = 0, z = 0 }, 1000, nil, "usa", 2, 0, 10, 1, 0, 3, true, false)
  luaunit.assertFalse(called)
  luaunit.assertEquals(self.centres[1].x, 100)
end

-- ---------------------------------------------------------------------------
-- TestVeafSpawnGroundExactPlacement — FIX-PLACEMENT-IGNORES-SCENERY ticket 05
--
-- The deliberate counterpart to the class above. Those spawners place something the *tooling*
-- chose to put somewhere — a group inside a radius — so they search for acceptable ground. A
-- FARP, a FOB and a CTLD beacon are placed by a person looking at the map, so they go exactly
-- where that person pointed (David, 2026-08-27).
--
-- Today's behaviour is already right, but only as a side effect of `local radius = radius or 0`:
-- nothing states the intent, and nothing fails if someone routes these three through
-- veaf.findSpawnPoint while wiring up their siblings. Which is exactly how the two spawners fixed
-- in tickets 01 and 02 were *missed* — no marker said they needed it. This class is the marker in
-- the other direction.
-- ---------------------------------------------------------------------------
TestVeafSpawnGroundExactPlacement = {}

function TestVeafSpawnGroundExactPlacement:setUp()
  dcs_mocks.reset()
  veaf.DO_NOT_EXPORT_JSON_FILES = true
  self._savedDynAddStatic = veaf.addStatic
  self._savedFindSpawnPoint = veaf.findSpawnPoint
  self._savedGetRandPoint = veaf.getRandomPointInCircle
  -- A static's mission-table position: x is the northing, y the easting. The runtime vec3 that
  -- built it had the easting in z — see docs/agents/dcs-coordinates.md.
  self.statics = {}
  veaf.addStatic = function(template)
    table.insert(self.statics, { x = template.x, y = template.y })
    return self._savedDynAddStatic(template)
  end
  self.searched = 0
  veaf.findSpawnPoint = function(vec3, radius, safeRadius)
    self.searched = self.searched + 1
    return self._savedFindSpawnPoint(vec3, radius, safeRadius)
  end
end

function TestVeafSpawnGroundExactPlacement:tearDown()
  veaf.addStatic = self._savedDynAddStatic
  veaf.findSpawnPoint = self._savedFindSpawnPoint
  veaf.getRandomPointInCircle = self._savedGetRandPoint
  dcs_mocks.reset()
end

function TestVeafSpawnGroundExactPlacement:test_a_farp_goes_exactly_where_it_was_asked_for()
  veafSpawn.spawnFarp({ x = 1234, y = 0, z = 5678 }, nil, "FARP-Exact", "usa", "invisible", 2, 0, 10, true, false, true)
  luaunit.assertEquals(#self.statics, 1)
  luaunit.assertEquals(self.statics[1].x, 1234)
  luaunit.assertEquals(self.statics[1].y, 5678, "the easting must arrive untouched")
  luaunit.assertEquals(self.searched, 0, "a FARP is never relocated to find clear ground")
end

function TestVeafSpawnGroundExactPlacement:test_a_fob_goes_exactly_where_it_was_asked_for()
  -- A FOB is two statics: the outpost, then a watchtower deliberately offset by TOWER_DISTANCE on
  -- the requested heading. The outpost is the one that must be exact; the tower's offset is a layout
  -- decision, not a jitter, and it is asserted here so the two cannot be confused later.
  veafSpawn.spawnFob({ x = 1234, y = 0, z = 5678 }, nil, "FOB-Exact", "usa", "", 1, 0, 0, true, false)
  luaunit.assertEquals(#self.statics, 2)
  luaunit.assertEquals(self.statics[1].x, 1234)
  luaunit.assertEquals(self.statics[1].y, 5678)
  luaunit.assertEquals(self.searched, 0, "a FOB is never relocated to find clear ground")
  -- Heading 0: the tower steps along x and stays on the outpost's easting.
  luaunit.assertTrue(self.statics[2].x > self.statics[1].x, "the watchtower steps out on the requested heading")
  luaunit.assertEquals(self.statics[2].y, self.statics[1].y)
end

function TestVeafSpawnGroundExactPlacement:test_a_beacon_goes_exactly_where_it_was_asked_for()
  veafSpawn.spawnBeacon({ x = 1234, y = 0, z = 5678 }, nil, "Beacon-Exact", "USA", coalition.side.BLUE, true)
  local point = CTLDBeaconManager._instance.calls[1].args[1]
  luaunit.assertEquals(point.x, 1234)
  luaunit.assertEquals(point.z, 5678)
  luaunit.assertEquals(self.searched, 0, "a beacon is never relocated to find clear ground")
end

function TestVeafSpawnGroundExactPlacement:test_a_farp_with_a_radius_still_jitters()
  -- The rule is "exactly where the user asked", not "never move". A caller-supplied radius is the
  -- user asking for the dispersion, so it must keep working.
  veaf.getRandomPointInCircle = function(_spot, _r)
    return { x = 999, y = 0, z = 888 }
  end
  veafSpawn.spawnFarp({ x = 1234, y = 0, z = 5678 }, 500, "FARP-Jitter", "usa", "invisible", 2, 0, 10, true, false, true)
  luaunit.assertEquals(self.statics[1].x, 999)
  luaunit.assertEquals(self.statics[1].y, 888)
  luaunit.assertEquals(self.searched, 0, "even with a radius, the point is the user's — not a search result")
end

-- ---------------------------------------------------------------------------
-- FIX-PLACEMENT-IGNORES-SCENERY ticket 04 — a `-farp` whose escort cannot be placed is refused
--
-- David, 2026-08-27: "les escortes (farp) doivent être placées intelligemment, ou le farp est refusé si
-- c'est pas possible (avec un message)". Only the command refuses: a marker has somebody standing there
-- to move it, the editor's static FARPs have nobody (ruling 3). The question is asked before the FARP
-- static exists, so a refused FARP leaves nothing behind.
-- ---------------------------------------------------------------------------
TestVeafSpawnFarpRefusal = {}

function TestVeafSpawnFarpRefusal:setUp()
  dcs_mocks.reset()
  veaf.DO_NOT_EXPORT_JSON_FILES = true
  self._savedAddStatic = veaf.addStatic
  self._savedOccupied = veafGrass.isSpotOccupied
  self.statics = {}
  veaf.addStatic = function(template)
    table.insert(self.statics, template)
    return self._savedAddStatic(template)
  end
end

function TestVeafSpawnFarpRefusal:tearDown()
  veaf.addStatic = self._savedAddStatic
  veafGrass.isSpotOccupied = self._savedOccupied
  dcs_mocks.reset()
end

function TestVeafSpawnFarpRefusal:_occupied(everywhere)
  veafGrass.isSpotOccupied = function()
    return everywhere
  end
end

function TestVeafSpawnFarpRefusal:test_a_farp_whose_escort_has_nowhere_to_go_is_refused_and_creates_nothing()
  self:_occupied(true)
  local result = veafSpawn.spawnFarp({ x = 0, y = 0, z = 0 }, 0, "FARP-Crowded", "usa", "invisible", 2, 0, 10, false, false, true)
  luaunit.assertNil(result, "a refused FARP returns no name")
  luaunit.assertEquals(#self.statics, 0, "a refused FARP creates nothing, not even its platform")
  local messages = dcs_mocks.messagesContaining("FARP-Crowded")
  luaunit.assertEquals(#messages, 1, "the player is told, once, and the FARP is named")
  luaunit.assertEquals(messages[1].text, veaf.t("spawn.farp_escort_unplaceable", "FARP-Crowded"))
end

--- #1557: a FARP laid by a trigger is silent, so nobody reads a refusal: it is built all the same.
function TestVeafSpawnFarpRefusal:test_a_scripted_farp_whose_escort_has_nowhere_to_go_is_built_anyway()
  self:_occupied(true)
  local result = veafSpawn.spawnFarp({ x = 0, y = 0, z = 0 }, 0, "FARP-Quiet", "usa", "invisible", 2, 0, 10, true, false, true)
  luaunit.assertEquals(result, "FARP-Quiet")
  luaunit.assertTrue(#self.statics >= 1, "the platform must be created")
  luaunit.assertEquals(#dcs_mocks.messagesContaining("FARP-Quiet"), 0, "a script never spams the players")
end

--- The scenery probe can say "no room" on open grass (disposition-small-query-blocks-open-grass). A
--- scripted FARP then takes the bearing that no unit, static or building occupies.
function TestVeafSpawnFarpRefusal:_escortPlacementWithBlindSceneryProbe(silent)
  local savedDisposition, savedBuild, savedGetByName = Disposition, veafGrass.buildFarpUnits, StaticObject.getByName
  -- the platform just added is found by its name, as in DCS
  StaticObject.getByName = function(name)
    return { name = name }
  end
  Disposition = {
    getSimpleZones = function()
      return {}
    end,
  }
  -- everything north of the FARP is taken, the requested heading (0) included
  veafGrass.isSpotOccupied = function(position)
    return position.x > 50
  end
  local built, placement = false, nil
  veafGrass.buildFarpUnits = function(_, _, _, _, _, _, _, _, escortPlacement, ignoreTrees)
    built, placement = true, escortPlacement
    self.ignoreTrees = ignoreTrees
  end
  local ok, result = pcall(veafSpawn.spawnFarp, { x = 0, y = 0, z = 0 }, 0, "FARP-Grass", "usa", "invisible", 2, 0, 10, silent, false, true)
  Disposition, veafGrass.buildFarpUnits, StaticObject.getByName = savedDisposition, savedBuild, savedGetByName
  luaunit.assertTrue(ok, tostring(result))
  return result, built, placement
end

function TestVeafSpawnFarpRefusal:test_a_scripted_farp_ignores_the_tree_probe_when_it_refuses_everything()
  local result, built, placement = self:_escortPlacementWithBlindSceneryProbe(true)
  luaunit.assertEquals(result, "FARP-Grass")
  luaunit.assertTrue(built)
  luaunit.assertNotNil(placement, "a bearing nothing occupies was available")
  luaunit.assertTrue(math.cos(math.rad(placement.angle)) * 150 <= 50, "the escort must not stand on the occupied side")
  luaunit.assertEquals(placement.scale, 1)
  luaunit.assertTrue(self.ignoreTrees, "the tents and props must not ask the tree probe again")
end

function TestVeafSpawnFarpRefusal:test_a_marker_farp_is_still_refused_in_the_trees()
  local result, built = self:_escortPlacementWithBlindSceneryProbe(false)
  luaunit.assertNil(result)
  luaunit.assertFalse(built)
  luaunit.assertEquals(#self.statics, 0)
  luaunit.assertEquals(#dcs_mocks.messagesContaining("FARP-Grass"), 1)
end

function TestVeafSpawnFarpRefusal:test_a_farp_on_open_ground_is_not_refused()
  -- The non-regression half, as 6.15.33 proved it: a FARP with nothing around it is built as before.
  self:_occupied(false)
  local result = veafSpawn.spawnFarp({ x = 0, y = 0, z = 0 }, 0, "FARP-Open", "usa", "invisible", 2, 0, 10, false, false, true)
  luaunit.assertEquals(result, "FARP-Open")
  luaunit.assertEquals(#self.statics, 1)
  luaunit.assertEquals(#dcs_mocks.messagesContaining("FARP-Open"), 0, "nothing to report when nothing was refused")
end

function TestVeafSpawnGround:test_stopClosestConvoy_nil_unit()
  -- pass a string so string.format doesn't crash; veafRadio.getHumanUnitOrWingman returns nil
  veafSpawn.stopClosestConvoy("TestUnit")
  luaunit.assertTrue(true)
end

function TestVeafSpawnGround:test_moveClosestConvoy_nil_unit()
  veafSpawn.moveClosestConvoy("TestUnit")
  luaunit.assertTrue(true)
end

function TestVeafSpawnGround:test_markClosestConvoyWithSmoke_nil_unit()
  veafSpawn.markClosestConvoyWithSmoke("TestUnit")
  luaunit.assertTrue(true)
end

function TestVeafSpawnGround:test_markClosestConvoyRouteWithSmoke_nil_unit()
  veafSpawn.markClosestConvoyRouteWithSmoke("TestUnit")
  luaunit.assertTrue(true)
end

function TestVeafSpawnGround:test_infoOnAllConvoys_no_convoys()
  -- empty spawnedConvoys → "No convoy found"
  veafSpawn.infoOnAllConvoys("TestUnit")
  luaunit.assertTrue(true)
end

function TestVeafSpawnGround:test_cleanupAllConvoys_empty()
  veafSpawn.cleanupAllConvoys()
  luaunit.assertTrue(true)
end

function TestVeafSpawnGround:test_spawnGroup()
  -- Spawns a named group via the spawnGroup wrapper → doSpawnGroup
  veafSpawn.spawnGroup({ x = 0, y = 0, z = 0 }, 0, "US infgroup", nil, "usa", 0, 0, 10, nil, true, false, false)
  luaunit.assertTrue(true)
end

function TestVeafSpawnGround:test_spawnFob_with_ctld()
  local result = veafSpawn.spawnFob({ x = 0, y = 0, z = 0 }, 0, "TestFOB2", "usa", "", 1, 0, 0, true, false)
  luaunit.assertIsString(result)
  luaunit.assertStrContains(result, "TestFOB2")
end

function TestVeafSpawnGround:test_spawnFob_registers_a_logistic_zone_and_a_beacon()
  -- The v1 code pushed the name into three CTLD tables and numbered the beacon itself;
  -- both are the managers' business now.
  dcs_mocks.reset()
  veafSpawn.spawnFob({ x = 0, y = 0, z = 0 }, 0, "TestFOB3", "usa", "", 1, 0, 0, true, false)

  local zoneCalls = CTLDZoneManager.getInstance().calls
  luaunit.assertEquals(#zoneCalls, 1)
  luaunit.assertEquals(zoneCalls[1].method, "registerFOBAsLogistic")
  luaunit.assertStrContains(zoneCalls[1].args[1], "TestFOB3")

  local beaconCalls = CTLDBeaconManager.getInstance().calls
  luaunit.assertEquals(#beaconCalls, 1)
  luaunit.assertEquals(beaconCalls[1].method, "createAtPoint")
  -- isFOB: a FOB beacon never runs out of battery, as the v1 call said with -1.
  luaunit.assertTrue(beaconCalls[1].args[4].isFOB)
end

--- FIX-DOC-REVIEW-6-44-LUA ticket 08: `spacing`, `silent` and `hiddenOnMFD` were read and never used.
function TestVeafSpawnGround:_fobStatics(spacing, silent, hiddenOnMFD)
  dcs_mocks.reset()
  local statics, told = {}, 0
  local savedAddStatic, savedOut = veaf.addStatic, trigger.action.outTextForCoalition
  veaf.addStatic = function(static)
    table.insert(statics, static)
  end
  trigger.action.outTextForCoalition = function()
    told = told + 1
  end
  veafSpawn.spawnFob({ x = 0, y = 0, z = 0 }, 0, "FOB-Options", "usa", "", 1, 0, spacing, silent, hiddenOnMFD)
  veaf.addStatic, trigger.action.outTextForCoalition = savedAddStatic, savedOut
  return statics, told
end

function TestVeafSpawnGround:test_spawnFob_spacing_widens_the_layout()
  local narrow = self:_fobStatics(1, true, false)
  local wide = self:_fobStatics(3, true, false)
  luaunit.assertEquals(narrow[2].x - narrow[1].x, 20)
  luaunit.assertEquals(wide[2].x - wide[1].x, 60)
end

function TestVeafSpawnGround:test_spawnFob_silent_tells_nobody()
  local _, told = self:_fobStatics(1, true, false)
  luaunit.assertEquals(told, 0)
  _, told = self:_fobStatics(1, false, false)
  luaunit.assertEquals(told, 1)
end

function TestVeafSpawnGround:test_spawnFob_hiddenOnMFD_reaches_its_statics()
  local statics = self:_fobStatics(1, true, true)
  luaunit.assertEquals({ statics[1].hiddenOnMFD, statics[2].hiddenOnMFD }, { true, true })
end

-- ---------------------------------------------------------------------------
-- TestVeafSpawnAircraft
-- ---------------------------------------------------------------------------
TestVeafSpawnAircraft = {}

function TestVeafSpawnAircraft:setUp()
  dcs_mocks.reset()
  veaf.DO_NOT_EXPORT_JSON_FILES = true
  veafSpawn.airUnitTemplates = {}
  veafSpawn.AFAC.numberSpawned[coalition.side.BLUE] = nil
  veafSpawn.AFAC.numberSpawned[coalition.side.RED] = nil
end

function TestVeafSpawnAircraft:test_airUnitTemplate_new()
  local t = VeafAirUnitTemplate:new()
  luaunit.assertNotNil(t)
  luaunit.assertNil(t:getName())
  luaunit.assertNil(t:getCoalition())
end

function TestVeafSpawnAircraft:test_airUnitTemplate_setGetName()
  local t = VeafAirUnitTemplate:new()
  t:setName("ALPHA")
  luaunit.assertEquals(t:getName(), "ALPHA")
end

function TestVeafSpawnAircraft:test_airUnitTemplate_setGetCoalition()
  local t = VeafAirUnitTemplate:new()
  t:setCoalition(coalition.side.BLUE)
  luaunit.assertEquals(t:getCoalition(), coalition.side.BLUE)
end

function TestVeafSpawnAircraft:test_airUnitTemplate_setGetGroupData()
  local t = VeafAirUnitTemplate:new()
  local gd = { units = {}, country = "usa" }
  t:setGroupData(gd)
  luaunit.assertEquals(t:getGroupData(), gd)
end

function TestVeafSpawnAircraft:test_airUnitTemplate_chaining()
  local t = VeafAirUnitTemplate:new():setName("BRAVO"):setCoalition(coalition.side.RED)
  luaunit.assertEquals(t:getName(), "BRAVO")
  luaunit.assertEquals(t:getCoalition(), coalition.side.RED)
end

function TestVeafSpawnAircraft:test_initializeAirUnitTemplates_empty()
  -- coalition.getGroups returns {} → no templates added
  veafSpawn.initializeAirUnitTemplates()
  luaunit.assertEquals(next(veafSpawn.airUnitTemplates), nil)
end

function TestVeafSpawnAircraft:test_listAllCAP_empty()
  -- empty airUnitTemplates → "No CAP available for spawn"
  veafSpawn.listAllCAP(nil)
  luaunit.assertTrue(true)
end

function TestVeafSpawnAircraft:test_dumpSpawnablePlanesList_empty()
  -- DO_NOT_EXPORT_JSON_FILES=true → exportAsJson skipped, just sorts empty table
  veafSpawn.dumpSpawnablePlanesList(nil)
  luaunit.assertTrue(true)
end

function TestVeafSpawnAircraft:test_JTACAutoLase()
  -- Goes to the v2 manager, not the legacy ctld.JTACAutoLase wrapper: that one logs a
  -- DEPRECATED line on every call, and a mission spawns JTACs often.
  dcs_mocks.reset()
  veafSpawn.JTACAutoLase("JTAC1", 1688, nil)
  local calls = CTLDJTACManager.getInstance().calls
  luaunit.assertEquals(#calls, 1)
  luaunit.assertEquals(calls[1].method, "autoLase")
  luaunit.assertEquals(calls[1].args[1], "JTAC1")
  luaunit.assertEquals(calls[1].args[2], 1688)
end

function TestVeafSpawnAircraft:test_afacWatchdog_nil_group_name()
  -- afacGroupName=nil → else branch ("AFAC is alive") → schedules watchdog
  veafSpawn.AFAC.numberSpawned[coalition.side.BLUE] = 1
  veafSpawn.afacWatchdog(nil, 1, coalition.side.BLUE, nil)
  luaunit.assertTrue(true)
end

function TestVeafSpawnAircraft:test_afacWatchdog_group_kia()
  -- afacGroupName set but not in registry (Group.getByName=nil) → if branch
  veafSpawn.AFAC.numberSpawned[coalition.side.BLUE] = 1
  veafSpawn.afacWatchdog("KIA-AFAC-01", 1, coalition.side.BLUE, nil)
  luaunit.assertEquals(veafSpawn.AFAC.numberSpawned[coalition.side.BLUE], 0)
  luaunit.assertFalse(veafSpawn.AFAC.callsigns[coalition.side.BLUE][1].taken)
end

function TestVeafSpawnAircraft:test_findSpawnableAircraftGroupname_not_found()
  local result = veafSpawn.findSpawnableAircraftGroupname("NonExistentTemplate")
  luaunit.assertNil(result)
end

function TestVeafSpawnAircraft:test_findSpawnableAircraftGroupname_nil_name()
  -- nil name → regex ".*" matches all, but empty templates → no match → returns nil
  local result = veafSpawn.findSpawnableAircraftGroupname(nil)
  luaunit.assertNil(result)
end

--- #240: a red `-cap` drew F-15Cs, because the templates of both sides went into one pool. These
--- register one template per side the way the mission does. `math.random` is deterministic under the
--- mocks, so the draw is driven explicitly: with the first and the second candidate drawn in turn, a
--- side-blind pick hands both sides the same template and fails.
local function addAirTemplate(name, side)
  dcs_mocks.addGroup(name, {
    _coalition = side,
    getCoalition = function()
      return side
    end,
  })
end

function TestVeafSpawnAircraft:test_initializeAirUnitTemplates_records_each_template_side()
  addAirTemplate("veafSpawn-MiG-29", coalition.side.RED)
  addAirTemplate("veafSpawn-F-15C", coalition.side.BLUE)
  veafSpawn.initializeAirUnitTemplates()
  luaunit.assertEquals(veafSpawn.airUnitTemplates["VEAFSPAWN-MIG-29"]:getCoalition(), coalition.side.RED)
  luaunit.assertEquals(veafSpawn.airUnitTemplates["VEAFSPAWN-F-15C"]:getCoalition(), coalition.side.BLUE)
end

function TestVeafSpawnAircraft:test_findSpawnableAircraftGroupname_draws_only_from_the_requested_side()
  addAirTemplate("veafSpawn-MiG-29", coalition.side.RED)
  addAirTemplate("veafSpawn-F-15C", coalition.side.BLUE)
  veafSpawn.initializeAirUnitTemplates()
  for _, draw in ipairs({ 0, 0.6 }) do
    dcs_mocks.setRandomSequence({ draw })
    luaunit.assertEquals(veafSpawn.findSpawnableAircraftGroupname(nil, coalition.side.RED), "veafSpawn-MiG-29")
    luaunit.assertEquals(veafSpawn.findSpawnableAircraftGroupname("", coalition.side.BLUE), "veafSpawn-F-15C")
  end
  dcs_mocks.setRandomSequence(nil)
end

function TestVeafSpawnAircraft:test_findSpawnableAircraftGroupname_offers_neutral_templates_to_every_side()
  -- Mission makers park templates on the neutral side: 61 of a reference mission's 117 (2026-09-01).
  -- Belonging to nobody, they serve whoever asks — and never let the other side's templates back in.
  addAirTemplate("veafSpawn-MiG-29", coalition.side.NEUTRAL)
  addAirTemplate("veafSpawn-F-15C", coalition.side.BLUE)
  veafSpawn.initializeAirUnitTemplates()
  local seenByBlue = {}
  for _, draw in ipairs({ 0, 0.6 }) do
    dcs_mocks.setRandomSequence({ draw })
    luaunit.assertEquals(veafSpawn.findSpawnableAircraftGroupname(nil, coalition.side.RED), "veafSpawn-MiG-29")
    seenByBlue[veafSpawn.findSpawnableAircraftGroupname(nil, coalition.side.BLUE)] = true
  end
  dcs_mocks.setRandomSequence(nil)
  luaunit.assertTrue(seenByBlue["veafSpawn-MiG-29"] and seenByBlue["veafSpawn-F-15C"])
end

function TestVeafSpawnAircraft:test_findSpawnableAircraftGroupname_falls_back_when_the_side_has_none()
  -- A mission that placed its templates on one side only keeps spawning them for both.
  addAirTemplate("veafSpawn-F-15C", coalition.side.BLUE)
  veafSpawn.initializeAirUnitTemplates()
  luaunit.assertEquals(veafSpawn.findSpawnableAircraftGroupname(nil, coalition.side.RED), "veafSpawn-F-15C")
end

function TestVeafSpawnAircraft:test_findSpawnableAircraftGroupname_without_side_keeps_every_template()
  addAirTemplate("veafSpawn-MiG-29", coalition.side.RED)
  addAirTemplate("veafSpawn-F-15C", coalition.side.BLUE)
  veafSpawn.initializeAirUnitTemplates()
  local seen = {}
  for _, draw in ipairs({ 0, 0.6 }) do
    dcs_mocks.setRandomSequence({ draw })
    seen[veafSpawn.findSpawnableAircraftGroupname(nil)] = true
  end
  dcs_mocks.setRandomSequence(nil)
  luaunit.assertTrue(seen["veafSpawn-MiG-29"] and seen["veafSpawn-F-15C"])
end

function TestVeafSpawnAircraft:test_cap_and_afac_ask_for_their_own_side()
  local sides = {}
  local original = veafSpawn.findSpawnableAircraftGroupname
  veafSpawn.findSpawnableAircraftGroupname = function(_, side)
    table.insert(sides, side)
    return nil
  end
  veafSpawn.spawnCombatAirPatrol({ x = 0, y = 0, z = 0 }, 0, nil, "russia", 0, 0, 0, 20, nil, 60, "random", true, false)
  veafSpawn.spawnAFAC({ x = 0, y = 0, z = 0 }, nil, "usa", 15000, 300, 0, 130000000, "AM", 1688, false, true, false)
  veafSpawn.findSpawnableAircraftGroupname = original
  luaunit.assertEquals(sides, { coalition.side.RED, coalition.side.BLUE })
end

--- FIX-DOC-REVIEW-6-44-LUA ticket 05: a CAP or an AFAC without `country` is red (it has no `side`), instead of
--- stopping on "No country/coalition"
function TestVeafSpawnAircraft:test_a_cap_or_afac_without_country_looks_for_a_red_template()
  local sides = {}
  local original = veafSpawn.findSpawnableAircraftGroupname
  veafSpawn.findSpawnableAircraftGroupname = function(_, side)
    table.insert(sides, side)
    return nil
  end
  veafSpawn.spawnCombatAirPatrol({ x = 0, y = 0, z = 0 }, 0, nil, nil, 0, 0, 0, 20, nil, 60, "random", true, false)
  veafSpawn.spawnAFAC({ x = 0, y = 0, z = 0 }, nil, nil, 15000, 300, 0, 130000000, "AM", 1688, false, true, false)
  veafSpawn.findSpawnableAircraftGroupname = original
  luaunit.assertEquals(sides, { coalition.side.RED, coalition.side.RED })
end

function TestVeafSpawnAircraft:test_spawnAFAC_invalid_country()
  local result =
    veafSpawn.spawnAFAC({ x = 0, y = 0, z = 0 }, "AFAC1", "invalid_country", 15000, 300, 0, 130000000, "AM", 1688, false, true, false)
  luaunit.assertNil(result)
end

function TestVeafSpawnAircraft:test_spawnAFAC_no_template()
  local result = veafSpawn.spawnAFAC({ x = 0, y = 0, z = 0 }, "NoSuchAFAC", "usa", 15000, 300, 0, 130000000, "AM", 1688, false, true, false)
  luaunit.assertNil(result)
end

function TestVeafSpawnAircraft:test_spawnCombatAirPatrol_invalid_country()
  local result =
    veafSpawn.spawnCombatAirPatrol({ x = 0, y = 0, z = 0 }, 0, "MiG-29", "invalid_country", 0, 0, 0, 20, nil, 60, "random", true, false)
  luaunit.assertNil(result)
end

function TestVeafSpawnAircraft:test_spawnCombatAirPatrol_no_template()
  -- valid country but no templates loaded → findSpawnableAircraftGroupname returns nil
  local result = veafSpawn.spawnCombatAirPatrol({ x = 0, y = 0, z = 0 }, 0, "NoSuchCAP", "usa", 0, 0, 0, 20, nil, 60, "random", true, false)
  luaunit.assertNil(result)
end

function TestVeafSpawnAircraft:test_startCapWatchdog_nil_name()
  veafSpawn.startCapWatchdog(nil, coalition.side.BLUE, nil, nil, nil)
  luaunit.assertTrue(true)
end

function TestVeafSpawnAircraft:test_startCapWatchdog_nil_coalition()
  veafSpawn.startCapWatchdog("cap-alpha", nil, nil, nil, nil)
  luaunit.assertTrue(true)
end

function TestVeafSpawnAircraft:test_startCapWatchdog_group_not_found()
  -- Group.getByName returns nil → "stopping watchdog" early return
  veafSpawn.startCapWatchdog("cap-alpha", coalition.side.BLUE, nil, nil, nil)
  luaunit.assertTrue(true)
end

function TestVeafSpawnAircraft:test_startCapWatchdog_group_no_position()
  -- group found but getUnits returns {} → getAveragePosition=nil: a CAP shot down, which ends the
  -- watch quietly. It used to log an error, read as a defect in the 2026-10-29 server log.
  dcs_mocks.addGroup("cap-beta")
  dcs_mocks.logs = {}
  veafSpawn.startCapWatchdog("cap-beta", coalition.side.BLUE, nil, nil, nil)
  for _, entry in ipairs(dcs_mocks.logs) do
    luaunit.assertNotEquals(entry.level, "E", "a CAP with no unit left is no error: " .. entry.text)
  end
  luaunit.assertNil(veafSpawn.capWatchdogZones["cap-beta"])
end

function TestVeafSpawnAircraft:test_spawnUnit_not_found()
  local origFind = veafUnits.findUnit
  veafUnits.findUnit = function(name)
    return nil
  end
  local result = veafSpawn.spawnUnit({ x = 0, y = 0, z = 0 }, 0, "Unknown", nil, "usa", 0, 0, nil, nil, false, nil, nil, nil, true, false)
  veafUnits.findUnit = origFind
  luaunit.assertNil(result)
end

function TestVeafSpawnAircraft:test_spawnUnit_air_no_static()
  -- air unit with static=false → "Air units cannot be spawned" early return
  local origFind = veafUnits.findUnit
  veafUnits.findUnit = function(name)
    return { displayName = "F-16C", typeName = "F-16C_50", air = true, static = false, naval = false }
  end
  local result = veafSpawn.spawnUnit({ x = 0, y = 0, z = 0 }, 0, "F-16C_50", nil, "usa", 0, 0, nil, nil, false, nil, nil, nil, true, false)
  veafUnits.findUnit = origFind
  luaunit.assertNil(result)
end

function TestVeafSpawnAircraft:test_spawnUnit_ground_silent()
  -- ground unit, role=nil, silent=true → full spawn path, returns group name string
  local origFind = veafUnits.findUnit
  veafUnits.findUnit = function(name)
    return { displayName = "T-72B", typeName = "T-72B", air = false, static = false, naval = false }
  end
  local result = veafSpawn.spawnUnit({ x = 0, y = 0, z = 0 }, 0, "T-72B", nil, "usa", 0, 0, nil, nil, false, nil, nil, nil, true, false)
  veafUnits.findUnit = origFind
  luaunit.assertIsString(result)
end

function TestVeafSpawnAircraft:test_spawnUnit_jtac_role()
  -- role="jtac" with unitName=nil → JTAC name constructed from laser code digits
  -- Pre-register the expected group so Group.getByName succeeds after mist.dynAdd
  dcs_mocks.addGroup("JTAC 1 6 8 8")
  local origFind = veafUnits.findUnit
  veafUnits.findUnit = function(name)
    return { displayName = "M1128", typeName = "M1128", air = false, static = false, naval = false }
  end
  veafSpawn.spawnUnit({ x = 0, y = 0, z = 0 }, 0, "M1128", nil, "usa", 0, 0, nil, "jtac", false, 1688, 130000000, "AM", true, false)
  veafUnits.findUnit = origFind
  luaunit.assertTrue(true)
end

function TestVeafSpawnAircraft:test_spawnUnit_tacan_role()
  -- role="tacan" with unitName=nil → TACAN name constructed from freq+mod
  -- Pre-register the expected group so Group.getByName succeeds after mist.dynAdd
  dcs_mocks.addGroup("TACAN 99X")
  local origFind = veafUnits.findUnit
  veafUnits.findUnit = function(name)
    return { displayName = "M1128", typeName = "M1128", air = false, static = false, naval = false }
  end
  veafSpawn.spawnUnit({ x = 0, y = 0, z = 0 }, 0, "M1128", nil, "usa", 0, 0, nil, "tacan", false, 1688, 99, "X", true, false)
  veafUnits.findUnit = origFind
  luaunit.assertTrue(true)
end

function TestVeafSpawnAircraft:test_initializeAirUnitTemplates_with_planes()
  -- SpawnablePlanes table populated → templates indexed by upper-case name
  veafSpawn.SpawnablePlanes = { { name = "veafSpawn-ALPHA", units = {} } }
  veafSpawn.initializeAirUnitTemplates()
  veafSpawn.SpawnablePlanes = nil
  luaunit.assertNotNil(veafSpawn.airUnitTemplates["VEAFSPAWN-ALPHA"])
end

function TestVeafSpawnAircraft:test_listAllCAP_with_templates()
  -- populate a template so the non-empty path is exercised
  veafSpawn.SpawnablePlanes = { { name = "veafSpawn-ALPHA", units = {} } }
  veafSpawn.initializeAirUnitTemplates()
  veafSpawn.SpawnablePlanes = nil
  veafSpawn.listAllCAP("TestUnit")
  luaunit.assertTrue(true)
end

function TestVeafSpawnAircraft:test_dumpSpawnablePlanesList_with_templates()
  -- populate a template so the non-empty path is exercised
  veafSpawn.SpawnablePlanes = { { name = "veafSpawn-ALPHA", units = {} } }
  veafSpawn.initializeAirUnitTemplates()
  veafSpawn.SpawnablePlanes = nil
  veafSpawn.dumpSpawnablePlanesList(nil)
  luaunit.assertTrue(true)
end

function TestVeafSpawnAircraft:test_spawnAFAC_with_template()
  -- Populate templates so findSpawnableAircraftGroupname returns a valid name.
  -- mist.teleportToPoint returns nil → spawnAFAC logs error and returns nil.
  veafSpawn.SpawnablePlanes = { { name = "veafSpawn-ALPHA", units = {} } }
  veafSpawn.initializeAirUnitTemplates()
  veafSpawn.SpawnablePlanes = nil
  local result = veafSpawn.spawnAFAC({ x = 0, y = 0, z = 0 }, "ALPHA", "usa", 15000, 300, 0, 130000000, "AM", 1688, false, true, false)
  luaunit.assertNil(result)
end

function TestVeafSpawnAircraft:test_spawnCombatAirPatrol_with_template()
  -- Patch findSpawnableAircraftGroupname to return both name and non-nil data.
  -- mist.teleportToPoint returns nil → spawnCombatAirPatrol logs error and returns nil.
  local origFind = veafSpawn.findSpawnableAircraftGroupname
  veafSpawn.findSpawnableAircraftGroupname = function(name)
    return "veafSpawn-ALPHA", { groupId = 1, units = {}, route = nil }
  end
  local result = veafSpawn.spawnCombatAirPatrol({ x = 0, y = 0, z = 0 }, 0, "ALPHA", "usa", 0, 0, 0, 20, nil, 60, "random", true, false)
  veafSpawn.findSpawnableAircraftGroupname = origFind
  luaunit.assertNil(result)
end

-------------------------------------------------------------------------------------------------
-- SECREV-2 / ticket 07, Lua batch 3 — the spawn family
-------------------------------------------------------------------------------------------------

-------------------------------------------------------------------------------------------------
-- VMR-098 — no free AFAC callsign must refuse the spawn, not reuse a taken one
--
-- The callsign loop falls back to `callsigns[coalition][numberSpawned]` when it finds nothing
-- free, so a desynchronised counter handed out a callsign another live AFAC already answers to:
-- two aircraft on the same name, and the watchdog then frees a slot that is still flying.
--
-- The finding also asked for `>` → `>=` on the limit check. That one does NOT apply and was
-- deliberately left alone: `numberSpawned` is pre-incremented (set to 1 before the first spawn),
-- so `> maximumAmount` already refuses the 9th AFAC. `>=` would have capped missions at 7.
-------------------------------------------------------------------------------------------------

TestSecrev2AfacCallsigns = {}

function TestSecrev2AfacCallsigns:setUp()
  dcs_mocks.reset()
  veaf.DO_NOT_EXPORT_JSON_FILES = true
  veafSpawn.airUnitTemplates = {}
  veafSpawn.SpawnablePlanes = { { name = "veafSpawn-ALPHA", units = {} } }
  veafSpawn.initializeAirUnitTemplates()
  veafSpawn.SpawnablePlanes = nil
  for i = 1, veafSpawn.AFAC.maximumAmount do
    veafSpawn.AFAC.callsigns[coalition.side.BLUE][i].taken = false
  end
  veafSpawn.AFAC.numberSpawned[coalition.side.BLUE] = nil
end

function TestSecrev2AfacCallsigns:tearDown()
  for i = 1, veafSpawn.AFAC.maximumAmount do
    veafSpawn.AFAC.callsigns[coalition.side.BLUE][i].taken = false
  end
  veafSpawn.AFAC.numberSpawned[coalition.side.BLUE] = nil
end

local function _spawnAfac()
  return veafSpawn.spawnAFAC({ x = 0, y = 0, z = 0 }, "ALPHA", "usa", 15000, 300, 0, 130000000, "AM", 1688, false, true, false)
end

function TestSecrev2AfacCallsigns:test_every_callsign_taken_refuses_the_spawn()
  -- All 8 answered for, but the counter says there is room (what the watchdog leaves behind
  -- when it frees the counter without the callsign, or vice versa).
  for i = 1, veafSpawn.AFAC.maximumAmount do
    veafSpawn.AFAC.callsigns[coalition.side.BLUE][i].taken = true
  end
  veafSpawn.AFAC.numberSpawned[coalition.side.BLUE] = 1
  luaunit.assertFalse(_spawnAfac())
end

function TestSecrev2AfacCallsigns:test_refusing_leaves_the_taken_callsigns_alone()
  for i = 1, veafSpawn.AFAC.maximumAmount do
    veafSpawn.AFAC.callsigns[coalition.side.BLUE][i].taken = true
  end
  veafSpawn.AFAC.numberSpawned[coalition.side.BLUE] = 1
  _spawnAfac()
  for i = 1, veafSpawn.AFAC.maximumAmount do
    luaunit.assertTrue(veafSpawn.AFAC.callsigns[coalition.side.BLUE][i].taken, "callsign " .. i .. " was released by a refused spawn")
  end
end

-- The control. Without it the two tests above would also pass if spawnAFAC refused
-- everything, which is exactly the failure mode this ticket keeps running into.
function TestSecrev2AfacCallsigns:test_one_free_callsign_still_reaches_the_spawn()
  for i = 1, veafSpawn.AFAC.maximumAmount do
    veafSpawn.AFAC.callsigns[coalition.side.BLUE][i].taken = true
  end
  veafSpawn.AFAC.callsigns[coalition.side.BLUE][5].taken = false
  veafSpawn.AFAC.numberSpawned[coalition.side.BLUE] = 1
  -- mist.teleportToPoint returns nil in the mocks, so the spawn itself fails with nil —
  -- a different outcome from the `false` that means "refused before trying".
  luaunit.assertNil(_spawnAfac())
end

function TestSecrev2AfacCallsigns:test_the_limit_still_allows_eight_afacs()
  -- Guards the `>` the finding wanted turned into `>=`: with 7 AFACs flying the 8th is allowed.
  for i = 1, 7 do
    veafSpawn.AFAC.callsigns[coalition.side.BLUE][i].taken = true
  end
  veafSpawn.AFAC.numberSpawned[coalition.side.BLUE] = 8
  luaunit.assertNil(_spawnAfac())
end

function TestSecrev2AfacCallsigns:test_the_limit_still_refuses_the_ninth()
  for i = 1, veafSpawn.AFAC.maximumAmount do
    veafSpawn.AFAC.callsigns[coalition.side.BLUE][i].taken = true
  end
  veafSpawn.AFAC.numberSpawned[coalition.side.BLUE] = 9
  luaunit.assertFalse(_spawnAfac())
end

-------------------------------------------------------------------------------------------------
-- VMR-099 — `-showmfd` was inverted on the afac and cap commands
--
-- Every other handler passes `not options.showMFD` for the `hiddenOnMFD` parameter. These two
-- passed `options.showMFD` straight through, so the default (showMFD=false) left the aircraft
-- VISIBLE on every MFD and asking for it hid it. The finding named `afac` only; `cap` has it too.
-------------------------------------------------------------------------------------------------

TestSecrev2ShowMfd = {}

local function _handlerFor(key)
  for _, entry in ipairs(veafSpawn.commandHandlers) do
    if entry.key == key then
      return entry.fn
    end
  end
  return nil
end

function TestSecrev2ShowMfd:setUp()
  dcs_mocks.reset()
  self._savedAfac = veafSpawn.spawnAFAC
  self._savedCap = veafSpawn.spawnCombatAirPatrol
end

function TestSecrev2ShowMfd:tearDown()
  veafSpawn.spawnAFAC = self._savedAfac
  veafSpawn.spawnCombatAirPatrol = self._savedCap
end

--- Run a spawn command handler with the real spawner replaced by a recorder.
--- Returns the `hiddenOnMFD` argument the handler passed on.
local function _hiddenOnMfdFor(key, spawnerField, argIndex, showMFD)
  local captured
  veafSpawn[spawnerField] = function(...)
    captured = select(argIndex, ...)
    return "recorded-group"
  end
  _handlerFor(key)(
    { x = 0, y = 0, z = 0 },
    { [key] = true, showMFD = showMFD, country = "usa", mod = "fm" },
    coalition.side.BLUE,
    nil,
    true
  )
  return captured
end

function TestSecrev2ShowMfd:test_afac_handler_is_registered()
  luaunit.assertIsFunction(_handlerFor("afac"))
end

function TestSecrev2ShowMfd:test_afac_defaults_to_hidden_on_mfd()
  luaunit.assertTrue(_hiddenOnMfdFor("afac", "spawnAFAC", 12, false))
end

function TestSecrev2ShowMfd:test_afac_showmfd_shows_it()
  luaunit.assertFalse(_hiddenOnMfdFor("afac", "spawnAFAC", 12, true))
end

function TestSecrev2ShowMfd:test_cap_defaults_to_hidden_on_mfd()
  luaunit.assertTrue(_hiddenOnMfdFor("cap", "spawnCombatAirPatrol", 13, false))
end

function TestSecrev2ShowMfd:test_cap_showmfd_shows_it()
  luaunit.assertFalse(_hiddenOnMfdFor("cap", "spawnCombatAirPatrol", 13, true))
end

-------------------------------------------------------------------------------------------------
-- VMR-100 — the cargo weight computation must not write into the shared units database
--
-- `veafUnits.findDcsUnit` hands back the live `dcsUnits.DcsUnitsDatabase` entry, and the
-- min/max swap wrote both fields back into it. Every later reader of that type — the
-- dcsDataExport dump among them — saw the edited descriptor.
-------------------------------------------------------------------------------------------------

TestSecrev2CargoMass = {}

function TestSecrev2CargoMass:setUp()
  dcs_mocks.reset()
  veaf.DO_NOT_EXPORT_JSON_FILES = true
  self._savedFind = veafUnits.findDcsUnit
  self._savedDynAddStatic = veaf.addStatic
  -- A descriptor with the bounds the wrong way round: the branch the finding is about.
  self.shared = { type = "veaf_test_cargo", name = "VEAF test cargo", desc = { minMass = 100, maxMass = 50 } }
  veafUnits.findDcsUnit = function(name)
    return self.shared
  end
  self.spawned = {}
  veaf.addStatic = function(template)
    table.insert(self.spawned, template)
  end
end

function TestSecrev2CargoMass:tearDown()
  veafUnits.findDcsUnit = self._savedFind
  veaf.addStatic = self._savedDynAddStatic
end

function TestSecrev2CargoMass:test_the_shared_descriptor_is_left_untouched()
  veafSpawn.spawnCargo({ x = 0, y = 0, z = 0 }, 0, "veaf_test_cargo", "usa", 2, false, nil, true, false)
  luaunit.assertEquals(self.shared.desc.minMass, 100)
  luaunit.assertEquals(self.shared.desc.maxMass, 50)
end

-- The control: the mass must still be computed from the reordered bounds, otherwise the test
-- above would pass just as well on a function that gave up before reading them.
function TestSecrev2CargoMass:test_the_mass_is_still_computed_within_the_bounds()
  veafSpawn.spawnCargo({ x = 0, y = 0, z = 0 }, 0, "veaf_test_cargo", "usa", 2, false, nil, true, false)
  luaunit.assertEquals(#self.spawned, 1)
  local mass = self.spawned[1].mass
  luaunit.assertNotNil(mass)
  luaunit.assertTrue(mass >= 50 and mass <= 100, "mass " .. tostring(mass) .. " is outside the descriptor's bounds")
end

-------------------------------------------------------------------------------------------------
-- VMR-101 — one positionless convoy must not hide the others
--
-- `_findClosestConvoy` returned nil as soon as `veaf.getAveragePosition` failed for any single
-- convoy, so a despawned convoy still sitting in `spawnedConvoys` blinded "mark/stop/move
-- closest convoy" for every live one.
-------------------------------------------------------------------------------------------------

TestSecrev2ClosestConvoy = {}

function TestSecrev2ClosestConvoy:setUp()
  dcs_mocks.reset()
  self._savedGetAveragePosition = veaf.getAveragePosition
  self._savedGetHuman = veafRadio.getHumanUnitOrWingman
  veafRadio.getHumanUnitOrWingman = function(name)
    return {
      getPosition = function()
        return { p = { x = 0, y = 0, z = 0 } }
      end,
    }
  end
end

function TestSecrev2ClosestConvoy:tearDown()
  veaf.getAveragePosition = self._savedGetAveragePosition
  veafRadio.getHumanUnitOrWingman = self._savedGetHuman
end

--- Position every convoy but the ones named in `positionless`.
local function _positionConvoysExcept(positionless, positions)
  veaf.getAveragePosition = function(name)
    if positionless[name] then
      return nil
    end
    return positions[name]
  end
end

function TestSecrev2ClosestConvoy:test_a_positionless_convoy_does_not_hide_a_live_one()
  -- Both orders are exercised, since `pairs` gives no ordering guarantee: whichever way the
  -- table is walked, the live convoy must be the answer.
  veafSpawn.spawnedConvoys = { ["convoy-dead"] = {}, ["convoy-alive"] = {} }
  _positionConvoysExcept({ ["convoy-dead"] = true }, { ["convoy-alive"] = { x = 300, y = 0, z = 0 } })
  luaunit.assertEquals(veafSpawn._findClosestConvoy("player-1"), "convoy-alive")

  veafSpawn.spawnedConvoys = { ["aaa-dead"] = {}, ["zzz-alive"] = {} }
  _positionConvoysExcept({ ["aaa-dead"] = true }, { ["zzz-alive"] = { x = 300, y = 0, z = 0 } })
  luaunit.assertEquals(veafSpawn._findClosestConvoy("player-1"), "zzz-alive")
end

-- The control: with every convoy positioned, the closest one still wins.
function TestSecrev2ClosestConvoy:test_the_closest_positioned_convoy_still_wins()
  veafSpawn.spawnedConvoys = { ["convoy-far"] = {}, ["convoy-near"] = {} }
  _positionConvoysExcept({}, {
    ["convoy-far"] = { x = 9000, y = 0, z = 0 },
    ["convoy-near"] = { x = 120, y = 0, z = 0 },
  })
  luaunit.assertEquals(veafSpawn._findClosestConvoy("player-1"), "convoy-near")
end

function TestSecrev2ClosestConvoy:test_no_convoy_has_a_position_returns_nil()
  veafSpawn.spawnedConvoys = { ["convoy-dead"] = {} }
  _positionConvoysExcept({ ["convoy-dead"] = true }, {})
  luaunit.assertNil(veafSpawn._findClosestConvoy("player-1"))
end

-------------------------------------------------------------------------------------------------
-- FEAT-CONVOY-WAYPOINTS ticket 01/02 — a convoy walks an itinerary
--
-- `veafSpawn.advanceConvoy` moves a convoy onto the next leg of its itinerary, whether the arrival
-- watchdog or a player asked. A leg's route is generated from **where the convoy is now**, not from
-- the original spawn point: the convoy has driven since, and re-using the old origin would send it
-- back to the start before setting off again — the same defect
-- FIX-COMBATZONE-SPAWN-ROUTE-OFFSET fixed for combat zones.
-------------------------------------------------------------------------------------------------

TestConvoyItinerary = {}

function TestConvoyItinerary:setUp()
  dcs_mocks.reset()
  self._route = veaf.generateVehiclesRoute
  self._goRoute = veaf.goRoute
  self._avg = veaf.getAveragePosition
  self._outText = trigger.action.outText

  self.generated = {}
  veaf.generateVehiclesRoute = function(startPoint, destination, onRoad, speed, patrol, groupName)
    table.insert(self.generated, {
      startPoint = startPoint,
      destination = destination,
      onRoad = onRoad,
      speed = speed,
      patrol = patrol,
      groupName = groupName,
    })
    return { { name = "generated for " .. tostring(destination) } }
  end
  self.routed = {}
  veaf.goRoute = function(name, route)
    table.insert(self.routed, { name = name, route = route })
  end
  veaf.getAveragePosition = function()
    return { x = 500, y = 0, z = 600 }
  end
  trigger.action.outText = function() end

  veafSpawn.spawnedConvoys = {
    ["CONVOY-1"] = {
      name = "CONVOY-1",
      route = { { name = "initial" } },
      itinerary = { "KOBULETI", "BATUMI", "POTI" },
      legIndex = 1,
      speed = 40,
      offroad = false,
      patrol = false,
    },
  }
end

function TestConvoyItinerary:tearDown()
  veaf.generateVehiclesRoute = self._route
  veaf.goRoute = self._goRoute
  veaf.getAveragePosition = self._avg
  trigger.action.outText = self._outText
end

function TestConvoyItinerary:test_advancing_moves_to_the_next_point()
  luaunit.assertTrue(veafSpawn.advanceConvoy("CONVOY-1"))
  luaunit.assertEquals(veafSpawn.spawnedConvoys["CONVOY-1"].legIndex, 2)
  luaunit.assertEquals(self.generated[1].destination, "BATUMI")
end

-- The leg starts from where the convoy stands, not from where it was spawned.
function TestConvoyItinerary:test_the_new_leg_starts_from_the_convoys_current_position()
  veafSpawn.advanceConvoy("CONVOY-1")
  luaunit.assertEquals(self.generated[1].startPoint.x, 500)
  luaunit.assertEquals(self.generated[1].startPoint.z, 600)
end

function TestConvoyItinerary:test_the_route_is_issued_and_remembered()
  veafSpawn.advanceConvoy("CONVOY-1")
  luaunit.assertEquals(#self.routed, 1)
  luaunit.assertEquals(self.routed[1].name, "CONVOY-1")
  luaunit.assertEquals(veafSpawn.spawnedConvoys["CONVOY-1"].route, self.routed[1].route)
end

function TestConvoyItinerary:test_advancing_twice_walks_the_whole_itinerary()
  veafSpawn.advanceConvoy("CONVOY-1")
  veafSpawn.advanceConvoy("CONVOY-1")
  luaunit.assertEquals(self.generated[1].destination, "BATUMI")
  luaunit.assertEquals(self.generated[2].destination, "POTI")
  luaunit.assertEquals(veafSpawn.spawnedConvoys["CONVOY-1"].legIndex, 3)
end

-- The end of the itinerary is a refusal, not a crash and not a silent no-op: the caller has to be
-- able to tell "moved on" from "there is nowhere left to go", because the watchdog stops on it.
function TestConvoyItinerary:test_the_last_point_refuses_to_advance()
  veafSpawn.spawnedConvoys["CONVOY-1"].legIndex = 3
  luaunit.assertFalse(veafSpawn.advanceConvoy("CONVOY-1"))
  luaunit.assertEquals(#self.generated, 0)
  luaunit.assertEquals(veafSpawn.spawnedConvoys["CONVOY-1"].legIndex, 3)
end

function TestConvoyItinerary:test_an_unknown_convoy_is_refused()
  luaunit.assertFalse(veafSpawn.advanceConvoy("NO-SUCH-CONVOY"))
end

-- A convoy with no position left (every vehicle destroyed) cannot start a leg from nowhere.
function TestConvoyItinerary:test_a_convoy_with_no_position_is_refused()
  veaf.getAveragePosition = function()
    return nil
  end
  luaunit.assertFalse(veafSpawn.advanceConvoy("CONVOY-1"))
  luaunit.assertEquals(#self.generated, 0)
end

-- `patrol` belongs to the end of the itinerary. Patrolling between two waypoints would contradict
-- the itinerary, so intermediate legs are never patrols and the final one is.
function TestConvoyItinerary:test_patrol_applies_only_on_the_last_leg()
  veafSpawn.spawnedConvoys["CONVOY-1"].patrol = true
  veafSpawn.advanceConvoy("CONVOY-1") -- leg to BATUMI, not the last
  luaunit.assertFalse(self.generated[1].patrol)
  veafSpawn.advanceConvoy("CONVOY-1") -- leg to POTI, the last
  luaunit.assertTrue(self.generated[2].patrol)
end

-- `offroad` is stored as written and handed to the route builder inverted, as the spawn does.
function TestConvoyItinerary:test_offroad_is_honoured_on_a_later_leg()
  veafSpawn.spawnedConvoys["CONVOY-1"].offroad = true
  veafSpawn.advanceConvoy("CONVOY-1")
  luaunit.assertFalse(self.generated[1].onRoad)
end

function TestConvoyItinerary:test_the_speed_travels_to_the_next_leg()
  veafSpawn.advanceConvoy("CONVOY-1")
  luaunit.assertEquals(self.generated[1].speed, 40)
end

-- A one-point itinerary is what a single `dest` produces, and it has no next leg at all.
function TestConvoyItinerary:test_a_one_point_itinerary_never_advances()
  veafSpawn.spawnedConvoys["CONVOY-1"].itinerary = { "KOBULETI" }
  luaunit.assertFalse(veafSpawn.advanceConvoy("CONVOY-1"))
end

-------------------------------------------------------------------------------------------------
-- FEAT-CONVOY-WAYPOINTS ticket 02 — arrival advances the convoy
--
-- The watchdog reschedules itself and advances the convoy when it has reached the point it was
-- heading for. Modelled on `veaf.PatrolWatchdog`, which is proven in play, with one deliberate
-- difference: it reads the convoy's **average** position rather than its lead vehicle's.
--
-- That difference answers one of the two things the PRD said to measure — "what is arrival when the
-- lead vehicle is destroyed?" — by removing the question instead of answering it. An average has no
-- lead vehicle to lose, and it returns nil exactly when there is nothing left alive, which is the
-- signal to stop watching.
--
-- Time and positions are injected, so nothing here waits 30 seconds.
-------------------------------------------------------------------------------------------------

TestConvoyArrivalWatchdog = {}

function TestConvoyArrivalWatchdog:setUp()
  dcs_mocks.reset()
  self._avg = veaf.getAveragePosition
  self._schedule = veaf.scheduleFunction
  self._goRoute = veaf.goRoute
  self._route = veaf.generateVehiclesRoute
  self._getByName = Group.getByName
  self._outText = trigger.action.outText

  self.scheduled = {}
  veaf.scheduleFunction = function(fn, args, at)
    table.insert(self.scheduled, { fn = fn, args = args, at = at })
    return #self.scheduled
  end
  self.routed = {}
  veaf.goRoute = function(name, route)
    table.insert(self.routed, { name = name, route = route })
  end
  veaf.generateVehiclesRoute = function(_, destination)
    return { { x = 0, y = 0 }, { x = 0, y = 0 }, { x = 9000, y = 9000, name = tostring(destination) } }
  end
  Group.getByName = function()
    return {
      getName = function()
        return "CONVOY-1"
      end,
    }
  end
  trigger.action.outText = function() end

  -- the convoy is heading for a waypoint at mission-table (x=1000, y=2000) — note `y` is the easting
  veafSpawn.spawnedConvoys = {
    ["CONVOY-1"] = {
      name = "CONVOY-1",
      route = { { x = 0, y = 0 }, { x = 500, y = 500 }, { x = 1000, y = 2000, name = "END" } },
      itinerary = { "KOBULETI", "BATUMI" },
      legIndex = 1,
      speed = 40,
      offroad = false,
      patrol = false,
    },
  }
  self:_placeConvoyAt(0, 0)
end

function TestConvoyArrivalWatchdog:tearDown()
  veaf.getAveragePosition = self._avg
  veaf.scheduleFunction = self._schedule
  veaf.goRoute = self._goRoute
  veaf.generateVehiclesRoute = self._route
  Group.getByName = self._getByName
  trigger.action.outText = self._outText
end

--- Place the convoy at a runtime position: `x` northing, `z` easting.
function TestConvoyArrivalWatchdog:_placeConvoyAt(x, z)
  veaf.getAveragePosition = function()
    return { x = x, y = 0, z = z }
  end
end

function TestConvoyArrivalWatchdog:test_far_from_the_point_it_does_not_advance()
  self:_placeConvoyAt(0, 0)
  veafSpawn.convoyArrivalWatchdog("CONVOY-1")
  luaunit.assertEquals(veafSpawn.spawnedConvoys["CONVOY-1"].legIndex, 1)
  luaunit.assertEquals(#self.routed, 0)
end

-- The waypoint's `y` is the easting, so the convoy standing at runtime z = 2000 is *at* it. Getting
-- this backwards is the silent-coordinate mistake docs/agents/dcs-coordinates.md is about.
function TestConvoyArrivalWatchdog:test_on_the_point_it_advances()
  self:_placeConvoyAt(1000, 2000)
  veafSpawn.convoyArrivalWatchdog("CONVOY-1")
  luaunit.assertEquals(veafSpawn.spawnedConvoys["CONVOY-1"].legIndex, 2)
  luaunit.assertEquals(#self.routed, 1)
end

function TestConvoyArrivalWatchdog:test_it_reschedules_itself_while_the_convoy_lives()
  veafSpawn.convoyArrivalWatchdog("CONVOY-1")
  luaunit.assertEquals(#self.scheduled, 1)
  luaunit.assertEquals(self.scheduled[1].args[1], "CONVOY-1")
end

-- Reaching the last point ends the watch: nothing left to advance to, so nothing left to check.
function TestConvoyArrivalWatchdog:test_the_last_point_stops_the_watch()
  veafSpawn.spawnedConvoys["CONVOY-1"].legIndex = 2
  self:_placeConvoyAt(1000, 2000)
  veafSpawn.convoyArrivalWatchdog("CONVOY-1")
  luaunit.assertEquals(#self.scheduled, 0, "no point rescheduling a watch that can never act again")
end

function TestConvoyArrivalWatchdog:test_a_convoy_removed_from_the_registry_stops_the_watch()
  veafSpawn.spawnedConvoys = {}
  veafSpawn.convoyArrivalWatchdog("CONVOY-1")
  luaunit.assertEquals(#self.scheduled, 0)
end

-- Every vehicle destroyed: `getAveragePosition` returns nil, and the watch must end rather than
-- reschedule forever on a convoy that no longer exists.
function TestConvoyArrivalWatchdog:test_a_destroyed_convoy_stops_the_watch()
  veaf.getAveragePosition = function()
    return nil
  end
  veafSpawn.convoyArrivalWatchdog("CONVOY-1")
  luaunit.assertEquals(#self.scheduled, 0)
  luaunit.assertEquals(#self.routed, 0)
end

-- A player-stopped convoy is not advanced, but the watch stays alive: he may resume it.
function TestConvoyArrivalWatchdog:test_a_stopped_convoy_is_not_advanced_but_is_still_watched()
  veafSpawn.spawnedConvoys["CONVOY-1"].stopped = true
  self:_placeConvoyAt(1000, 2000)
  veafSpawn.convoyArrivalWatchdog("CONVOY-1")
  luaunit.assertEquals(veafSpawn.spawnedConvoys["CONVOY-1"].legIndex, 1)
  luaunit.assertEquals(#self.scheduled, 1)
end

-------------------------------------------------------------------------------------------------
-- FEAT-CONVOY-WAYPOINTS ticket 03 — advance, hold and stop as three different things
--
-- David's arbitration, and the part he was explicit about: `hold until further orders` lets the
-- current leg finish and parks at the next point; `stop` halts where it stands. "hold paces a
-- mission, stop rescues one going wrong; naming them alike would make the useful one unusable."
--
-- So the assertions below are as much about what each command *refuses* and what it *says* as about
-- what it sets: a hold that silently did nothing at the last point would be exactly the failure the
-- arbitration warns about.
-------------------------------------------------------------------------------------------------

TestConvoyHoldAndStop = {}

function TestConvoyHoldAndStop:setUp()
  dcs_mocks.reset()
  self._avg = veaf.getAveragePosition
  self._goRoute = veaf.goRoute
  self._route = veaf.generateVehiclesRoute
  self._outForUnit = veaf.outTextForUnit
  self._closest = veafSpawn._findClosestConvoy
  -- Two tests below override Group.getByName in their own body. Saving it here is not belt and braces:
  -- without it the binding leaked into TestVeafSpawnAircraft and broke three of its tests. Sourcery
  -- flagged exactly this risk on PR #780 and was right about the risk, if not about the mechanism —
  -- luaunit does run tearDown after a failure, but it cannot restore what tearDown never saved.
  self._getByName = Group.getByName

  self.said = {}
  veaf.outTextForUnit = function(unitName, text, duration)
    table.insert(self.said, text)
  end
  veaf.getAveragePosition = function()
    return { x = 0, y = 0, z = 0 }
  end
  veaf.goRoute = function() end
  veaf.generateVehiclesRoute = function()
    return { { x = 0, y = 0 }, { x = 1, y = 1 } }
  end
  veafSpawn._findClosestConvoy = function()
    return "CONVOY-1"
  end

  veafSpawn.spawnedConvoys = {
    ["CONVOY-1"] = {
      name = "CONVOY-1",
      route = { { x = 0, y = 0 }, { x = 1000, y = 2000 } },
      itinerary = { "KOBULETI", "BATUMI", "POTI" },
      legIndex = 1,
      speed = 40,
    },
  }
end

function TestConvoyHoldAndStop:tearDown()
  veaf.getAveragePosition = self._avg
  veaf.goRoute = self._goRoute
  veaf.generateVehiclesRoute = self._route
  veaf.outTextForUnit = self._outForUnit
  veafSpawn._findClosestConvoy = self._closest
  Group.getByName = self._getByName
end

local function convoy()
  return veafSpawn.spawnedConvoys["CONVOY-1"]
end

-- `hold` does NOT brake. It marks the convoy so that the *arrival* leaves it parked.
function TestConvoyHoldAndStop:test_hold_lets_the_current_leg_finish()
  veafSpawn.holdClosestConvoy("player-1")
  luaunit.assertTrue(convoy().holding)
  luaunit.assertNotEquals(convoy().stopped, true, "hold must not stop the convoy where it stands")
end

function TestConvoyHoldAndStop:test_hold_names_the_point_it_will_park_at()
  veafSpawn.holdClosestConvoy("player-1")
  luaunit.assertEquals(#self.said, 1)
  luaunit.assertStrContains(self.said[1], "KOBULETI")
end

-- The refusal the arbitration implies: on the last leg there is no next point to park at, and saying
-- nothing would leave a game master believing the convoy is under orders.
function TestConvoyHoldAndStop:test_hold_on_the_last_leg_says_so_instead_of_doing_nothing()
  convoy().legIndex = 3
  veafSpawn.holdClosestConvoy("player-1")
  luaunit.assertNotEquals(convoy().holding, true)
  luaunit.assertEquals(#self.said, 1, "the player is told why nothing happened")
end

function TestConvoyHoldAndStop:test_a_held_convoy_can_be_released_by_advancing_it()
  veafSpawn.holdClosestConvoy("player-1")
  veafSpawn.advanceClosestConvoy("player-1")
  luaunit.assertNotEquals(convoy().holding, true)
  luaunit.assertEquals(convoy().legIndex, 2)
end

-- advance is the radio half of "both advance a convoy": same implementation as the watchdog's.
function TestConvoyHoldAndStop:test_advance_starts_the_next_leg_now()
  veafSpawn.advanceClosestConvoy("player-1")
  luaunit.assertEquals(convoy().legIndex, 2)
  luaunit.assertEquals(#self.said, 1)
  luaunit.assertStrContains(self.said[1], "BATUMI")
end

function TestConvoyHoldAndStop:test_advance_at_the_end_of_the_itinerary_says_so()
  convoy().legIndex = 3
  veafSpawn.advanceClosestConvoy("player-1")
  luaunit.assertEquals(convoy().legIndex, 3)
  luaunit.assertEquals(#self.said, 1)
end

-- The pair that must stay distinguishable: the two commands leave different state AND say different
-- things. A test on the state alone would pass on two menu entries reading identically.
function TestConvoyHoldAndStop:test_hold_and_stop_are_not_the_same_command()
  veafSpawn.holdClosestConvoy("player-1")
  local heldMessage = self.said[1]
  veafSpawn.spawnedConvoys["CONVOY-1"].holding = false
  self.said = {}
  veafSpawn.stopClosestConvoy("player-1")
  luaunit.assertNotEquals(self.said[1], heldMessage, "hold and stop must not report the same thing")
end

-- The three cases the tickets' definitions of done name explicitly, and which the tests above did not
-- cover. Written rather than assumed: a ticked box with no test behind it is how
-- FIX-COMBATZONE-DEAD-SPAWN-RADIUS-DEFAULT lived for three years next to a test that asserted the
-- constant and never its application.

-- Ticket 01: a point name that resolves to nothing. `generateVehiclesRoute` warns the player and
-- returns nil, so the leg must be refused *without* moving the convoy onto it — otherwise the itinerary
-- silently loses a point and the convoy stops one leg early.
function TestConvoyItinerary:test_an_unresolvable_point_does_not_consume_the_leg()
  veaf.generateVehiclesRoute = function()
    return nil
  end
  luaunit.assertFalse(veafSpawn.advanceConvoy("CONVOY-1"))
  luaunit.assertEquals(veafSpawn.spawnedConvoys["CONVOY-1"].legIndex, 1, "the leg is not consumed")
  luaunit.assertEquals(#self.routed, 0)
end

-- Ticket 02: the convoy lost its lead vehicle. The watch reads the group's *average* position, so
-- there is no lead vehicle to lose — this pins that property rather than the arithmetic.
function TestConvoyArrivalWatchdog:test_losing_the_lead_vehicle_does_not_stop_the_advance()
  local asked = {}
  veaf.getAveragePosition = function(name)
    table.insert(asked, name)
    return { x = 1000, y = 0, z = 2000 }
  end
  Group.getByName = function()
    -- a group whose first unit is gone: getUnit(1) is the survivor, and nothing here asks for it
    return {
      getUnit = function()
        return nil
      end,
    }
  end
  veafSpawn.convoyArrivalWatchdog("CONVOY-1")
  luaunit.assertEquals(veafSpawn.spawnedConvoys["CONVOY-1"].legIndex, 2, "arrival is judged on the average, not the lead")
  luaunit.assertTrue(#asked > 0, "the average position is what was consulted")
end

-- Ticket 03: stop then resume, the pair that existed before this lot and must keep working.
function TestConvoyHoldAndStop:test_stop_then_resume_still_works()
  local pushed = {}
  Group.getByName = function()
    return {
      getController = function()
        return {
          pushTask = function(_, task)
            table.insert(pushed, task)
          end,
        }
      end,
    }
  end
  veafSpawn.stopClosestConvoy("player-1")
  luaunit.assertTrue(convoy().stopped)
  luaunit.assertEquals(#pushed, 1)
  luaunit.assertEquals(pushed[1].id, "Hold")

  veafSpawn.moveClosestConvoy("player-1")
  luaunit.assertFalse(convoy().stopped)
end

-- And the refusals: neither command may report success on a convoy already in that state.
function TestConvoyHoldAndStop:test_stopping_a_stopped_convoy_is_refused()
  convoy().stopped = true
  Group.getByName = function()
    return {
      getController = function()
        return { pushTask = function() end }
      end,
    }
  end
  luaunit.assertFalse(veafSpawn.stopClosestConvoy("player-1"))
end

-- Sourcery raised both of these on PR #781. Both readings were wrong, and both are now pinned by a
-- test rather than by an argument — the second one especially, because the "fix" it suggested would
-- have made the message name the wrong point.

-- Claim: `if not point or convoy.legIndex >= #convoy.itinerary` throws when `itinerary` is nil.
-- It does not: Lua short-circuits `or`, so with `point` nil the length operator is never reached.
-- A convoy with no itinerary is what a spawn that failed its destination leaves behind, so the path
-- is reachable and worth a test either way.
function TestConvoyHoldAndStop:test_holding_a_convoy_with_no_itinerary_is_refused_not_a_crash()
  convoy().itinerary = nil
  luaunit.assertFalse(veafSpawn.holdClosestConvoy("player-1"))
  luaunit.assertEquals(#self.said, 1, "the player is told, rather than nothing happening")
end

-- Claim: the hold message names the *current* leg while the docs promise the *next* point.
-- It names `itinerary[legIndex]`, and `legIndex` is the index of the point the convoy is **driving
-- toward** — set to 1 at spawn, when the route goes to `itinerary[1]`. So that IS the next point it
-- will reach, and the message is right. Naming `legIndex + 1` would name the point *after* the one it
-- parks at, which is why this is pinned: the suggested change looks like a fix and is a defect.
function TestConvoyHoldAndStop:test_hold_names_the_point_being_driven_to_not_the_one_after_it()
  convoy().legIndex = 2 -- driving toward BATUMI, having left KOBULETI
  veafSpawn.holdClosestConvoy("player-1")
  luaunit.assertStrContains(self.said[1], "BATUMI")
  luaunit.assertNotStrContains(self.said[1], "POTI", "POTI is where it goes next, not where it parks")
  luaunit.assertNotStrContains(self.said[1], "KOBULETI", "KOBULETI is behind it")
end

-- ---------------------------------------------------------------------------
-- FIX-CONVOY-MENU-NESTING — the convoy commands sit directly under the spawn root
--
-- Each of the six used to get its own submenu holding a single command of the same name, so a pilot
-- read the same sentence twice and spent two keystrokes on one item: "F4 - Arrêter le convoi le plus
-- proche sur place" then "F1 - Arrêter le convoi le plus proche sur place". Reported in game
-- 2026-08-22.
--
-- Nothing required it: `veafCarrierOperations` puts several USAGE_ForGroup commands in one shared
-- submenu, and `convoy_cleanup` in this very block always went straight to the root. The pattern
-- predated FEAT-CONVOY-WAYPOINTS, so all six moved rather than leaving the menu half-flat.
--
-- Pinned by capturing what buildRadioMenu() asks the radio for, not by reading the source: a test that
-- greps the file would pass on code that never runs.
-- ---------------------------------------------------------------------------
TestVeafSpawnConvoyMenuShape = {}

--- The six labels, resolved through the catalog so a renamed key fails here rather than silently.
local CONVOY_MENU_KEYS = {
  "menu.spawn.convoy_mark_route",
  "menu.spawn.convoy_mark",
  "menu.spawn.convoy_advance",
  "menu.spawn.convoy_hold",
  "menu.spawn.convoy_stop",
  "menu.spawn.convoy_move",
}

function TestVeafSpawnConvoyMenuShape:setUp()
  self._addSubMenu = veafRadio.addSubMenu
  self._addCommand = veafRadio.addCommandToSubmenu
  self.submenus = {}
  self.commands = {}
  local submenus, commands = self.submenus, self.commands
  veafRadio.addSubMenu = function(title, parent)
    table.insert(submenus, { title = title, parent = parent })
    return { title }
  end
  veafRadio.addCommandToSubmenu = function(title, parent, method, parameters, usage)
    table.insert(commands, { title = title, parent = parent, usage = usage })
  end
  veafSpawn.buildRadioMenu()
end

function TestVeafSpawnConvoyMenuShape:tearDown()
  veafRadio.addSubMenu = self._addSubMenu
  veafRadio.addCommandToSubmenu = self._addCommand
end

--- The command carrying `title`, or nil.
function TestVeafSpawnConvoyMenuShape:_command(title)
  for _, entry in ipairs(self.commands) do
    if entry.title == title then
      return entry
    end
  end
  return nil
end

function TestVeafSpawnConvoyMenuShape:test_each_convoy_command_hangs_off_the_spawn_root()
  for _, key in ipairs(CONVOY_MENU_KEYS) do
    local title = veaf.t(key)
    local command = self:_command(title)
    luaunit.assertNotNil(command, "no command registered for " .. key)
    luaunit.assertEquals(command.parent, veafSpawn.rootPath, key .. " is not on the spawn root")
  end
end

function TestVeafSpawnConvoyMenuShape:test_no_submenu_is_created_just_to_hold_one_of_them()
  -- The exact regression: a submenu whose title is a convoy command's own label.
  for _, key in ipairs(CONVOY_MENU_KEYS) do
    local title = veaf.t(key)
    for _, submenu in ipairs(self.submenus) do
      luaunit.assertNotEquals(submenu.title, title, "a submenu was created for " .. key)
    end
  end
end

function TestVeafSpawnConvoyMenuShape:test_they_stay_group_scoped()
  -- USAGE_ForGroup is what makes the command act on the caller's convoy. Losing it while flattening
  -- would break all six silently rather than visibly, which is worse than the nesting ever was.
  for _, key in ipairs(CONVOY_MENU_KEYS) do
    local command = self:_command(veaf.t(key))
    luaunit.assertEquals(command.usage, veafRadio.USAGE_ForGroup, key .. " lost its group scope")
  end
end

function TestVeafSpawnConvoyMenuShape:test_hold_and_stop_remain_adjacent()
  -- Their labels have to be readable against one another: that is where a game master confuses
  -- "finish the leg then wait" with "stop right here".
  local order = {}
  for index, entry in ipairs(self.commands) do
    order[entry.title] = index
  end
  local hold = order[veaf.t("menu.spawn.convoy_hold")]
  local stop = order[veaf.t("menu.spawn.convoy_stop")]
  luaunit.assertNotNil(hold)
  luaunit.assertNotNil(stop)
  luaunit.assertEquals(stop - hold, 1, "hold and stop drifted apart in the menu")
end

-- ===========================================================================
-- FEAT-RADIO-BEACONS — the `-beacon` marker command (#38 FM beacons, #192 through CTLD)
--
-- What these tests mostly guard is the **reporting**, not the spawning. CTLD draws all three frequencies
-- from internal pools and exposes no way to ask for one, so a beacon whose frequencies the pilot was
-- never told is not a usable beacon. `-tacan` — the command this one copies for its plumbing — emits no
-- message at all, and none of its i18n keys carry a frequency; copying that would have shipped a command
-- that works and cannot be used.
-- ===========================================================================
TestVeafSpawnBeacon = {}

function TestVeafSpawnBeacon:setUp()
  self._savedOutForCoalition = trigger.action.outTextForCoalition
  self._savedOutText = trigger.action.outText
  self.messages = {}
  trigger.action.outTextForCoalition = function(side, text, duration)
    table.insert(self.messages, { side = side, text = text })
  end
  trigger.action.outText = function(text, duration)
    table.insert(self.messages, { side = nil, text = text })
  end
  dcs_mocks.reset()
end

function TestVeafSpawnBeacon:tearDown()
  trigger.action.outTextForCoalition = self._savedOutForCoalition
  trigger.action.outText = self._savedOutText
  dcs_mocks.reset()
end

function TestVeafSpawnBeacon:_calls()
  return CTLDBeaconManager._instance.calls
end

-- ── it reaches CTLD's own API ───────────────────────────────────────────────

function TestVeafSpawnBeacon:test_it_goes_through_createAtPoint()
  -- Not through the CTLD 1 spawner the lot's PRD expected: `ctld.spawnRadioBeaconUnit` no longer exists
  -- anywhere in CTLD 2, and `createAtPoint` is the replacement built for scripted callers.
  veafSpawn.spawnBeacon({ x = 100, y = 0, z = 200 }, 0, "Alpha", "USA", coalition.side.BLUE, false)
  local calls = self:_calls()
  luaunit.assertEquals(#calls, 1)
  luaunit.assertEquals(calls[1].method, "createAtPoint")
end

function TestVeafSpawnBeacon:test_it_hands_over_the_position_the_coalition_and_the_country()
  veafSpawn.spawnBeacon({ x = 100, y = 0, z = 200 }, 0, "Alpha", "USA", coalition.side.RED, false)
  local args = self:_calls()[1].args
  luaunit.assertEquals(args[2], coalition.side.RED)
  luaunit.assertEquals(args[3], "USA")
end

function TestVeafSpawnBeacon:test_the_name_is_passed_but_not_invented()
  -- CTLD allocates "Beacon #N" itself. A VEAF-side counter would be a second numbering beside the
  -- manager's own, which is the mistake the FOB beacon had made.
  veafSpawn.spawnBeacon({ x = 0, y = 0, z = 0 }, 0, "Alpha", "USA", coalition.side.BLUE, false)
  luaunit.assertEquals(self:_calls()[1].args[4].name, "Alpha")

  dcs_mocks.reset()
  veafSpawn.spawnBeacon({ x = 0, y = 0, z = 0 }, 0, nil, "USA", coalition.side.BLUE, false)
  luaunit.assertNil(self:_calls()[1].args[4].name, "no name means CTLD names it")
end

function TestVeafSpawnBeacon:test_it_returns_nil_rather_than_a_group()
  -- The dispatcher reads a handler's return as a *group name* and then runs its own post-processing on
  -- it — alarm state, MFD hiding, platform registration. A beacon is three groups with CTLD's battery
  -- timer, removal and map layer on top; handing it one would let VEAF reconfigure what it does not own.
  luaunit.assertNil(veafSpawn.spawnBeacon({ x = 0, y = 0, z = 0 }, 0, "Alpha", "USA", coalition.side.BLUE, false))
end

-- ── what the pilot is told, which is the point ──────────────────────────────

function TestVeafSpawnBeacon:test_it_reports_all_three_frequencies()
  -- The mock returns 30000 Hz / 250000000 Hz / 30000000 Hz, so the message must read
  -- 30.00 kHz, 250.00 MHz and 30.00 MHz — one number per band, converted per band.
  veafSpawn.spawnBeacon({ x = 0, y = 0, z = 0 }, 0, "Alpha", "USA", coalition.side.BLUE, false)
  luaunit.assertEquals(#self.messages, 1)
  local text = self.messages[1].text
  luaunit.assertNotNil(text:find("30.00", 1, true), "the VHF frequency in kHz: " .. text)
  luaunit.assertNotNil(text:find("250.00", 1, true), "the UHF frequency in MHz: " .. text)
end

function TestVeafSpawnBeacon:test_the_message_names_FM()
  -- #38 asked for FM specifically. CTLD lights all three bands, so the ask is answered — but only if the
  -- pilot is told which number is the FM one.
  veafSpawn.spawnBeacon({ x = 0, y = 0, z = 0 }, 0, "Alpha", "USA", coalition.side.BLUE, false)
  luaunit.assertNotNil(self.messages[1].text:find("FM", 1, true))
end

function TestVeafSpawnBeacon:test_the_message_goes_to_the_beacons_coalition()
  veafSpawn.spawnBeacon({ x = 0, y = 0, z = 0 }, 0, "Alpha", "USA", coalition.side.RED, false)
  luaunit.assertEquals(self.messages[1].side, coalition.side.RED)
end

function TestVeafSpawnBeacon:test_silent_means_silent()
  -- The spawn still happens: `silent` mutes the player message, it does not cancel the command.
  veafSpawn.spawnBeacon({ x = 0, y = 0, z = 0 }, 0, "Alpha", "USA", coalition.side.BLUE, true)
  luaunit.assertEquals(#self.messages, 0)
  luaunit.assertEquals(#self:_calls(), 1)
end

-- ── when it cannot work ─────────────────────────────────────────────────────

function TestVeafSpawnBeacon:test_no_ctld_means_a_message_rather_than_a_crash()
  -- The state a mission built before FIX-CTLD-NEVER-INITIALIZED is in. The pilot dropped a marker and is
  -- waiting for something: telling him nothing is the worst of the three outcomes.
  CTLDConfig._instance.isLoaded = false
  luaunit.assertNil(veafSpawn.spawnBeacon({ x = 0, y = 0, z = 0 }, 0, "Alpha", "USA", coalition.side.BLUE, false))
  luaunit.assertEquals(#self.messages, 1)
  luaunit.assertEquals(#self:_calls(), 0, "and CTLD must not be called at all")
end

function TestVeafSpawnBeacon:test_a_refused_spawn_is_reported()
  -- `createAtPoint` returns nil on spawn failure. Reporting success on it would leave a pilot tuning a
  -- frequency nothing transmits on.
  local saved = CTLDBeaconManager._instance.createAtPoint
  CTLDBeaconManager._instance.createAtPoint = function()
    return nil
  end
  luaunit.assertNil(veafSpawn.spawnBeacon({ x = 0, y = 0, z = 0 }, 0, "Alpha", "USA", coalition.side.BLUE, false))
  CTLDBeaconManager._instance.createAtPoint = saved
  luaunit.assertEquals(#self.messages, 1)
  luaunit.assertNil(self.messages[1].text:find("FM", 1, true), "a failure must not read like a success")
end

-- ===========================================================================
-- FIX-SPAWN-BYPASSSECURITY-AS-SILENT — silence follows script-vs-player
--
-- Fourteen handlers used to forward `bypassSecurity` into a callee's `silent` parameter, so "this command
-- needed no password" and "do not tell the player" were the same bit. These tests pin the two apart at the
-- dispatcher, which is the one place that decides it for all fourteen at once.
-- ===========================================================================
TestSpawnSilenceIsNotSecurity = {}

function TestSpawnSilenceIsNotSecurity:setUp()
  dcs_mocks.reset()
  veaf.DO_NOT_EXPORT_JSON_FILES = true
  -- A registry holding this suite's one handler and nothing else, then put back: the handlers
  -- registered at module load belong to every other suite in this file.
  self._savedCommandHandlers = veafSpawn.commandHandlers
  veafSpawn.commandHandlers = {}
  self.seen = nil
  local test = self
  veafSpawn.registerCommandHandler("unit", "OPEN", function(_, options)
    test.seen = options
    return nil
  end)
end

function TestSpawnSilenceIsNotSecurity:tearDown()
  veafSpawn.commandHandlers = self._savedCommandHandlers
end

--- @param bypassSecurity boolean the 5th argument of executeCommand
--- @param scripted boolean|nil the 12th — "a script asked, not a person"
function TestSpawnSilenceIsNotSecurity:_run(bypassSecurity, scripted)
  veafSpawn.executeCommand(
    { x = 0, y = 0, z = 0 },
    "_spawn unit, name shilka",
    1,
    0,
    bypassSecurity,
    nil,
    nil,
    nil,
    nil,
    nil,
    nil,
    scripted
  )
  return self.seen
end

function TestSpawnSilenceIsNotSecurity:test_a_player_marker_is_never_silent()
  luaunit.assertEquals(self:_run(false, false).silent, false)
end

function TestSpawnSilenceIsNotSecurity:test_a_scripted_spawn_is_silent()
  -- A combat zone that spawns thirty groups must not print thirty messages. This is the behaviour the
  -- conflation happened to get right, and the reason it survived for years.
  luaunit.assertEquals(self:_run(true, true).silent, true)
end

function TestSpawnSilenceIsNotSecurity:test_bypassing_security_does_not_silence_a_player()
  -- THE defect. An alias like `-tacan` sets its own bypass flag, and a pilot who drops that marker is
  -- still a pilot waiting for an answer. Before the fix this returned true and `-tacan` said nothing.
  luaunit.assertEquals(self:_run(true, false).silent, false)
end

function TestSpawnSilenceIsNotSecurity:test_needing_a_password_does_not_make_a_script_speak()
  -- The other diagonal, so the two flags are pinned independently rather than as one renamed bit.
  luaunit.assertEquals(self:_run(false, true).silent, true)
end

function TestSpawnSilenceIsNotSecurity:test_silence_is_a_boolean_even_when_not_asked_about()
  -- `false`, not nil: fourteen callees test it, and a handler reading `options.silent` should not have to
  -- know that "absent" and "no" are spelled differently here.
  luaunit.assertEquals(self:_run(false, nil).silent, false)
end

-- ===========================================================================
-- FEAT-AIRCRAFT-ROLES ticket 04 — the command layer leaves an aircraft with a role alone
--
-- `readyForCombat` sets weapons free on every group a handler returns, which undoes the `PROHIBIT_AA` a
-- CAP's watchdog owns; and a route the caller passed was imposed even when the handler said
-- `routeDone`, so a `-cap` in a combat zone lost its patrol.
-- ===========================================================================
TestSpawnCommandLeavesARoleAlone = {}

function TestSpawnCommandLeavesARoleAlone:setUp()
  dcs_mocks.reset()
  veaf.DO_NOT_EXPORT_JSON_FILES = true
  self._savedCommandHandlers = veafSpawn.commandHandlers
  veafSpawn.commandHandlers = {}
  self._readyForCombat = veaf.readyForCombat
  self._goRoute = veaf.goRoute
  self.readied, self.routed = {}, {}
  local test = self
  veaf.readyForCombat = function(group)
    table.insert(test.readied, group:getName())
  end
  veaf.goRoute = function(group, route)
    table.insert(test.routed, { group = group:getName(), route = route })
    return true
  end
  dcs_mocks.addGroup("CAP-with-role", {})
  dcs_mocks.addGroup("Tanks-no-role", {})
  veafAircraftSpawn.groupRoles["CAP-with-role"] = "cap"
end

function TestSpawnCommandLeavesARoleAlone:tearDown()
  veafSpawn.commandHandlers = self._savedCommandHandlers
  veaf.readyForCombat = self._readyForCombat
  veaf.goRoute = self._goRoute
  dcs_mocks.reset()
end

function TestSpawnCommandLeavesARoleAlone:_run(groupName, routeDone)
  veafSpawn.registerCommandHandler("unit", "OPEN", function()
    return groupName, routeDone
  end)
  veafSpawn.executeCommand(
    { x = 0, y = 0, z = 0 },
    "_spawn unit, name f15",
    1,
    0,
    true,
    nil,
    nil,
    nil,
    { { x = 1, y = 2 } },
    nil,
    nil,
    true
  )
end

function TestSpawnCommandLeavesARoleAlone:test_an_aircraft_with_a_role_is_not_made_weapons_free()
  self:_run("CAP-with-role", true)
  luaunit.assertEquals(self.readied, {})
end

function TestSpawnCommandLeavesARoleAlone:test_an_aircraft_with_a_role_keeps_its_route()
  self:_run("CAP-with-role", true)
  dcs_mocks.runScheduled(veafSpawn.CONVOY_FIRST_ORDER_DELAY_SECONDS)
  luaunit.assertEquals(self.routed, {})
end

function TestSpawnCommandLeavesARoleAlone:test_a_group_without_a_role_is_still_made_ready_and_routed()
  self:_run("Tanks-no-role", false)
  luaunit.assertEquals(self.readied, { "Tanks-no-role" })
  -- routed once the first-order delay is over (FIX-SPAWN-GROUP-FIRST-ROUTE)
  dcs_mocks.runScheduled(veafSpawn.CONVOY_FIRST_ORDER_DELAY_SECONDS)
  luaunit.assertEquals(#self.routed, 1)
end

-- A spawn can be put off or repeated, and both re-enter executeCommand through mist. The silence has to
-- travel with them: a combat zone asking for a delayed spawn would otherwise come back chatty on the
-- second pass, which is the same defect one indirection further out.
TestSpawnSilenceSurvivesRescheduling = {}

function TestSpawnSilenceSurvivesRescheduling:setUp()
  dcs_mocks.reset()
  veaf.DO_NOT_EXPORT_JSON_FILES = true
  -- Same as above: this suite's own one-handler registry, restored in tearDown.
  self._savedCommandHandlers = veafSpawn.commandHandlers
  veafSpawn.commandHandlers = {}
  veafSpawn.registerCommandHandler("unit", "OPEN", function()
    return nil
  end)
  self.rescheduled = nil
  self._schedule = veaf.scheduleFunction
  local test = self
  veaf.scheduleFunction = function(fn, args, when)
    test.rescheduled = args
  end
end

function TestSpawnSilenceSurvivesRescheduling:tearDown()
  veaf.scheduleFunction = self._schedule
  veafSpawn.commandHandlers = self._savedCommandHandlers
end

--- `scripted` is the 12th argument, so it is the 12th entry of the table mist is handed.
function TestSpawnSilenceSurvivesRescheduling:_rescheduledSilence(text)
  veafSpawn.executeCommand({ x = 0, y = 0, z = 0 }, text, 1, 0, true, nil, nil, nil, nil, true, nil, true)
  luaunit.assertNotNil(self.rescheduled, "nothing was rescheduled for [" .. text .. "]")
  return self.rescheduled[12]
end

function TestSpawnSilenceSurvivesRescheduling:test_a_delayed_scripted_spawn_stays_silent()
  luaunit.assertEquals(self:_rescheduledSilence("_spawn unit, name shilka, delayed 30"), true)
end

function TestSpawnSilenceSurvivesRescheduling:test_a_repeated_scripted_spawn_stays_silent()
  luaunit.assertEquals(self:_rescheduledSilence("_spawn unit, name shilka, repeat 3"), true)
end

-- ===========================================================================
-- A TACAN reports its channel and band
-- ===========================================================================
TestSpawnTacanAnnouncesItself = {}

function TestSpawnTacanAnnouncesItself:setUp()
  dcs_mocks.reset()
  veaf.DO_NOT_EXPORT_JSON_FILES = true
  -- Both spellings: the group name is built from the band as typed, before the code upper-cases it for
  -- the beacon command, so `band x` produces a group called "TACAN 99x".
  dcs_mocks.addGroup("TACAN 99X")
  dcs_mocks.addGroup("TACAN 99x")
  dcs_mocks.addGroup("JTAC 1 6 8 8")
  self.messages = {}
  self._outText = trigger.action.outText
  local test = self
  trigger.action.outText = function(text)
    table.insert(test.messages, text)
  end
  self._findUnit = veafUnits.findUnit
  veafUnits.findUnit = function()
    return { displayName = "M1128", typeName = "M1128", air = false, static = false, naval = false }
  end
end

function TestSpawnTacanAnnouncesItself:tearDown()
  trigger.action.outText = self._outText
  veafUnits.findUnit = self._findUnit
end

--- @param silent boolean spawnUnit's 14th parameter
function TestSpawnTacanAnnouncesItself:_spawn(silent)
  veafSpawn.spawnUnit({ x = 0, y = 0, z = 0 }, 0, "M1128", nil, "usa", 0, 0, nil, "tacan", false, "T99", 99, "X", silent, false)
  return table.concat(self.messages, " | ")
end

function TestSpawnTacanAnnouncesItself:test_a_tacan_reports_its_channel_and_band()
  -- What `-tacan` gave a pilot before this lot: nothing at all. And even unsilenced it fell through to
  -- "a M1128 (usa) appeared", which never named the channel — half a feature.
  local said = self:_spawn(false)
  luaunit.assertNotNil(said:find("99", 1, true), "the channel: " .. said)
  luaunit.assertNotNil(said:find("X", 1, true), "the band: " .. said)
end

function TestSpawnTacanAnnouncesItself:test_the_band_is_shown_upper_case()
  -- It arrives as the pilot typed it (`band x`), and a TACAN is read aloud as 99X.
  veafSpawn.spawnUnit({ x = 0, y = 0, z = 0 }, 0, "M1128", nil, "usa", 0, 0, nil, "tacan", false, "T99", 99, "x", false, false)
  local said = table.concat(self.messages, " | ")
  luaunit.assertNotNil(said:find("99X", 1, true), "expected 99X, got: " .. said)
end

function TestSpawnTacanAnnouncesItself:test_a_scripted_tacan_stays_quiet()
  -- Deliberate, and recorded in the PRD: unlike a JTAC, a TACAN is not exempted, so this lot changes no
  -- behaviour it was not asked to change.
  luaunit.assertEquals(self:_spawn(true), "")
end

function TestSpawnTacanAnnouncesItself:test_a_jtac_speaks_even_when_scripted()
  -- The exemption at veafSpawnAircraft.lua, kept on purpose: the message carries the laser code and the
  -- frequency, which is what a pilot needs to *use* the JTAC.
  veafSpawn.spawnUnit({ x = 0, y = 0, z = 0 }, 0, "M1128", nil, "usa", 0, 0, nil, "jtac", false, 1688, 130000000, "AM", true, false)
  luaunit.assertNotEquals(table.concat(self.messages, " | "), "", "a scripted JTAC must still be announced")
end

-- ============================================================================
-- FIX-SPAWNAIRCRAFT-UNGUARDED-GROUP — the CAP spawn dereferenced a lookup it never checked
--
-- `spawnCombatAirPatrol()` submits the clone, then looks it up with `Group.getByName` and
-- dereferences the answer five times running. The `if not _spawnedGroup` above vouches for the
-- object `veaf.addGroup` built, not for what DCS answers a moment later, so an empty lookup raised
-- on the very next line.
--
-- This is the same defect PR #872 fixed in `veafCombatMission.lua`, but it is not a logging fix:
-- the fifth dereference is `getController()`, which is functional code. And it sits on the `-spawn`
-- path, so a player asking a marker for a CAP is what reaches it.
--
-- These tests drive the nil through the DCS mocks, which need no help to produce it: the mock
-- `coalition.addGroup` records the submission without registering the group, so `Group.getByName`
-- comes back empty exactly as DCS does when it does not know a group it was just given. The last
-- test registers the clone by hand, and is the normal path.
-- ============================================================================
TestVeafSpawnCapMissingSpawnedGroup = {}

--- The editor template the CAP is cloned from, and the name its first clone gets.
local CAP_TEMPLATE = "veafSpawn-LOSTCAP"
local CAP_CLONE = string.format("%s #%04d", CAP_TEMPLATE, 1)

function TestVeafSpawnCapMissingSpawnedGroup:setUp()
  dcs_mocks.reset()
  -- `spawnedNames` and `spawnedNamesIndex` both decide the clone's name, and `dcs_mocks.reset()`
  -- clears them now. The mission snapshot is this suite's own: one template group and nothing else.
  veafMissionDb.groupsByName = {}
  veafMissionDb.groupsByName[CAP_TEMPLATE] = {
    name = CAP_TEMPLATE,
    groupName = CAP_TEMPLATE,
    category = "plane",
    country = "USA",
    countryId = 2,
    units = { { name = CAP_TEMPLATE .. "-1", type = "F-15C", x = 0, y = 0, alt = 6000, heading = 0, skill = "Average" } },
  }

  -- The template lookup reads groups out of the running mission; patching it is how the existing
  -- CAP tests above get a template, and it keeps these tests about the lookup that follows.
  self._originalFind = veafSpawn.findSpawnableAircraftGroupname
  veafSpawn.findSpawnableAircraftGroupname = function(_)
    return CAP_TEMPLATE, { groupId = 1, units = {}, route = nil }
  end

  -- The CAP watchdog is what makes this a patrol rather than a group flying a straight line, so
  -- whether it was scheduled says whether the spawn was actually set up.
  self.scheduled = {}
  local scheduled = self.scheduled
  self._originalSchedule = veaf.scheduleFunction
  veaf.scheduleFunction = function(fn, args, time)
    table.insert(scheduled, { fn = fn, args = args, time = time })
    return 1
  end

  -- The warning comes from whichever module set the CAP up: `veafAircraftSpawn` since
  -- FEAT-AIRCRAFT-ROLES moved the spawn there, so both loggers are listened to.
  self._loggers = { veaf.loggers.get(veafSpawn.Id), veaf.loggers.get(veafAircraftSpawn.Id) }
  self._originalWarns = {}
  self.warned = {}
  local warned = self.warned
  for index, logger in ipairs(self._loggers) do
    self._originalWarns[index] = logger.warn
    logger.warn = function(_, text, ...)
      table.insert(warned, { text = tostring(text), args = { ... } })
    end
  end
end

function TestVeafSpawnCapMissingSpawnedGroup:tearDown()
  veafSpawn.findSpawnableAircraftGroupname = self._originalFind
  veaf.scheduleFunction = self._originalSchedule
  for index, logger in ipairs(self._loggers) do
    logger.warn = self._originalWarns[index]
  end
  veafMissionDb.groupsByName = {}
  dcs_mocks.reset()
end

--- Ask for the CAP the way the `cap` command handler does. `silent` is false so the pilot-facing
--- announcement is live and can be asserted on.
local function spawnTheCap()
  return veafSpawn.spawnCombatAirPatrol({ x = 0, y = 0, z = 0 }, 0, "LOSTCAP", "usa", 0, 0, 0, 20, nil, 60, "random", false, false)
end

--- Register the clone, so `Group.getByName` finds it as it does when DCS behaves.
local function registerTheClone()
  dcs_mocks.addGroup(CAP_CLONE, {
    getUnits = function()
      return { {
        getName = function()
          return CAP_CLONE .. " unit1"
        end,
      } }
    end,
    getController = function()
      return {
        setOption = function() end,
      }
    end,
  })
end

--- Does any captured warning mention this text?
local function anyCapWarningMentions(warnings, text)
  for _, warning in ipairs(warnings) do
    if warning.text:find(text, 1, true) then
      return true
    end
  end
  return false
end

-- The defect itself: DCS answers nil and the next line indexed it. Without the guard this raises
-- "attempt to index local '_dcsSpawnedGroup' (a nil value)".
function TestVeafSpawnCapMissingSpawnedGroup:test_a_lookup_that_comes_back_empty_does_not_raise()
  local ok, err = pcall(spawnTheCap)
  luaunit.assertTrue(ok, string.format("spawnCombatAirPatrol() raised when DCS could not find the spawned group: %s", tostring(err)))
end

-- The submission itself succeeded — only the lookup failed. The group must still have reached DCS,
-- or the test would be proving something else entirely.
function TestVeafSpawnCapMissingSpawnedGroup:test_the_group_still_reaches_dcs()
  pcall(spawnTheCap)
  luaunit.assertEquals(#dcs_mocks.groupsAdded, 1)
end

-- A group that vanished between submission and lookup is worth saying out loud, and the message has
-- to name it: a warning that does not say which group is one nobody can act on.
function TestVeafSpawnCapMissingSpawnedGroup:test_the_missing_group_is_warned_about_by_name()
  spawnTheCap()
  luaunit.assertTrue(anyCapWarningMentions(self.warned, CAP_CLONE), "the warning must name the group DCS could not find")
end

-- The decision this lot had to make. Everything past the guard needs the DCS object — the
-- controller sets PROHIBIT_AA, and the watchdog re-tasks the group onto targets — so there is no
-- half-CAP to hand back. `nil` is what the function's two failure branches above already return.
function TestVeafSpawnCapMissingSpawnedGroup:test_no_cap_name_is_handed_back()
  luaunit.assertNil(spawnTheCap())
end

-- And the early return is a real one, not a guard wrapped around the log lines: the watchdog is not
-- scheduled. It would have repeated this very lookup on its first tick and stopped anyway.
function TestVeafSpawnCapMissingSpawnedGroup:test_no_watchdog_is_scheduled()
  spawnTheCap()
  luaunit.assertEquals(#self.scheduled, 0, "no watchdog must be scheduled for a group DCS cannot find")
end

-- Nor is the pilot told a CAP appeared, which would be a claim DCS cannot back. The announcement is
-- matched on the CAP's name rather than on its wording, which is translated.
function TestVeafSpawnCapMissingSpawnedGroup:test_the_pilot_is_not_told_a_cap_appeared()
  spawnTheCap()
  luaunit.assertEquals(#dcs_mocks.messagesContaining("LOSTCAP"), 0)
end

-- The normal path is untouched: when DCS does know the clone, the name comes back, the watchdog is
-- scheduled, the pilot is told, and nothing is warned about.
function TestVeafSpawnCapMissingSpawnedGroup:test_a_group_dcs_knows_is_still_set_up()
  registerTheClone()
  luaunit.assertEquals(spawnTheCap(), CAP_CLONE)
  luaunit.assertEquals(#self.scheduled, 1, "the watchdog must still be scheduled on the normal path")
  luaunit.assertEquals(self.scheduled[1].fn, veafSpawn.startCapWatchdog)
  luaunit.assertEquals(#dcs_mocks.messagesContaining("LOSTCAP"), 1)
  luaunit.assertFalse(anyCapWarningMentions(self.warned, CAP_CLONE), "a group DCS found must not be warned about")
end

-- ============================================================================
-- FIX-GETGROUPDATA-SKIPS-NEUTRALS — the CAP refusal must name what it rejected
--
-- `spawnCombatAirPatrol` fails for two different reasons and used to describe both as the first
-- one: "could not find a template for mig29" — the pilot's own input, in a message that reads as
-- *that aircraft does not exist*. It did exist; fourteen templates matched it, and the mission data
-- behind the chosen one came back nil. The message sent every investigation to the template table
-- and the search pattern, which is why the defect lived from 2026-03-14 to 2026-09-01.
--
-- The two failures are asserted against each other on purpose: each test proves the other message
-- is not a catch-all that happens to contain the right word.
-- ============================================================================
TestVeafSpawnCapRefusalNamesTheTemplate = {}

--- A template whose mission data cannot be read — exactly the state a neutral template was in.
local UNREADABLE_TEMPLATE = "veafSpawn-MIG29-NEUTRAL"

function TestVeafSpawnCapRefusalNamesTheTemplate:setUp()
  dcs_mocks.reset()
  self._savedTemplates = veafSpawn.airUnitTemplates
  self._savedGroupsByName = veafMissionDb.groupsByName
  self._savedGroupsById = veafMissionDb.groupsById

  -- The template is known by name...
  veafSpawn.airUnitTemplates = { [UNREADABLE_TEMPLATE:upper()] = VeafAirUnitTemplate:new():setName(UNREADABLE_TEMPLATE) }
  -- ...and absent from the mission index, so `veaf.getGroupData` answers nil for it.
  veafMissionDb.groupsByName = {}
  veafMissionDb.groupsById = {}

  self._logger = veaf.loggers.get(veafSpawn.Id)
  self._originalError = self._logger.error
  self.errors = {}
  local errors = self.errors
  self._logger.error = function(_, text, ...)
    local args = { ... }
    local rendered = tostring(text)
    for _, arg in ipairs(args) do
      rendered = rendered .. " " .. tostring(arg)
    end
    table.insert(errors, rendered)
  end
end

function TestVeafSpawnCapRefusalNamesTheTemplate:tearDown()
  self._logger.error = self._originalError
  veafSpawn.airUnitTemplates = self._savedTemplates
  veafMissionDb.groupsByName = self._savedGroupsByName
  veafMissionDb.groupsById = self._savedGroupsById
  dcs_mocks.reset()
end

--- Everything the CAP refusal logged, as one string.
function TestVeafSpawnCapRefusalNamesTheTemplate:_loggedErrors()
  return table.concat(self.errors, "\n")
end

local function askForACap(name)
  return veafSpawn.spawnCombatAirPatrol({ x = 0, y = 0, z = 0 }, 0, name, "usa", 0, 0, 0, 20, nil, 60, "random", true, false)
end

--- The defect's own message. The template was chosen and then dropped, so the log has to say which
--- one: without the name, the next person to read it looks at the wrong thing, as happened.
function TestVeafSpawnCapRefusalNamesTheTemplate:test_a_template_dropped_for_want_of_data_is_named()
  askForACap("mig29")
  luaunit.assertStrContains(self:_loggedErrors(), UNREADABLE_TEMPLATE, false, "the refusal must name the template it rejected")
end

--- And it must say that the name *was* matched, rather than repeating "could not find" — the wrong
--- cause stated confidently is what cost six months here.
function TestVeafSpawnCapRefusalNamesTheTemplate:test_the_message_says_the_data_was_unreadable_not_that_nothing_matched()
  askForACap("mig29")
  local logged = self:_loggedErrors()
  luaunit.assertStrContains(logged, "no mission data", false)
  luaunit.assertNotStrContains(logged, "no aircraft template matches", false)
end

--- The other failure, which the old message described correctly by accident: nothing matched at all.
--- Here the pilot's input is the only thing there is to name, and no template name may appear.
function TestVeafSpawnCapRefusalNamesTheTemplate:test_a_name_that_matches_nothing_is_reported_as_such()
  askForACap("f14tomcat")
  local logged = self:_loggedErrors()
  luaunit.assertStrContains(logged, "no aircraft template matches", false)
  luaunit.assertStrContains(logged, "f14tomcat", false)
  luaunit.assertNotStrContains(logged, UNREADABLE_TEMPLATE, false)
end

--- A template the index does know is not refused at all — otherwise the two tests above would pass
--- against a spawn that always fails.
function TestVeafSpawnCapRefusalNamesTheTemplate:test_a_readable_template_is_not_refused()
  veafMissionDb.groupsByName[UNREADABLE_TEMPLATE] = {
    groupName = UNREADABLE_TEMPLATE,
    missionData = { groupId = 1, name = UNREADABLE_TEMPLATE, units = {}, route = nil },
  }
  askForACap("mig29")
  local logged = self:_loggedErrors()
  luaunit.assertNotStrContains(logged, "no mission data", false)
  luaunit.assertNotStrContains(logged, "no aircraft template matches", false)
end

-- ============================================================================
-- FIX-CLONE-KEEPS-UNIT-NAMES — the same template spawned twice removed the first group
--
-- Reported in game: *"on ne peut pas lancer 2 fois `-cap f15` — la seconde fois téléporte le groupe
-- existant"*. The group names were fine — the CAP and the AFAC both allocate a unique one — but the
-- **units** kept the template's names, because the spawner only renamed them when it had had to
-- rename the group itself. Two units under one name is something DCS resolves by removing the first,
-- which is what a teleport looks like from the cockpit.
--
-- Both templates below carry **two** units: an F-15 CAP is a pair, and a one-unit template would
-- hide the second half of the defect.
-- ============================================================================
TestVeafSpawnCloneUnitNames = {}

--- Every unit name handed to DCS so far, in submission order.
local function submittedUnitNames()
  local names = {}
  for _, entry in ipairs(dcs_mocks.groupsAdded) do
    for _, unit in ipairs(entry.group and entry.group.units or {}) do
      names[#names + 1] = unit.name
    end
  end
  return names
end

--- Fails when one unit name was submitted twice, which is what makes DCS drop the earlier group.
local function assertUnitNamesAreDistinct(names)
  luaunit.assertTrue(#names > 0, "nothing was submitted, so nothing is being asserted")
  local seen = {}
  for _, name in ipairs(names) do
    luaunit.assertNil(seen[name], string.format("unit name [%s] was submitted twice", tostring(name)))
    seen[name] = true
  end
end

local CLONE_CAP_TEMPLATE = "veafSpawn-TWICECAP"
local CLONE_AFAC_TEMPLATE = "veafSpawn-TWICEAFAC"

--- One two-ship editor group, in the shape `env.mission` holds it.
local function twoShipEditorGroup(templateName, groupId)
  return {
    name = templateName,
    groupId = groupId,
    units = {
      { name = templateName .. "-1", unitId = groupId * 10 + 1, type = "F-15C", x = 0, y = 0, alt = 6000, skill = "Average" },
      { name = templateName .. "-2", unitId = groupId * 10 + 2, type = "F-15C", x = 50, y = 0, alt = 6000, skill = "Average" },
    },
  }
end

--- Index both templates through `buildSnapshot`, rather than writing `groupsByName` by hand.
---
--- It matters here: a record built by the snapshot names its units `unitName`, and `addGroup` reads
--- `unit.unitName or unit.name`. A hand-written record with only `name` would make the CAP's own
--- rename look effective when in a real mission it is not — a green test for a defect still present.
local function placeTheTemplates()
  env.mission.coalition.blue.country = {
    [1] = {
      name = "USA",
      id = country.id.USA,
      plane = { group = { twoShipEditorGroup(CLONE_CAP_TEMPLATE, 71), twoShipEditorGroup(CLONE_AFAC_TEMPLATE, 72) } },
    },
  }
  veafMissionDb.buildSnapshot()
end

function TestVeafSpawnCloneUnitNames:setUp()
  dcs_mocks.reset()
  veaf.DO_NOT_EXPORT_JSON_FILES = true
  self._originalCountries = env.mission.coalition.blue.country
  placeTheTemplates()

  self._originalFind = veafSpawn.findSpawnableAircraftGroupname
  self._template = CLONE_CAP_TEMPLATE
  local suite = self
  veafSpawn.findSpawnableAircraftGroupname = function(_)
    return suite._template, { groupId = 1, units = {}, route = nil }
  end

  -- The CAP watchdog is not what is under test here, and it would re-enter DCS on its first tick.
  self._originalSchedule = veaf.scheduleFunction
  veaf.scheduleFunction = function()
    return 1
  end

  for i = 1, veafSpawn.AFAC.maximumAmount do
    veafSpawn.AFAC.callsigns[coalition.side.BLUE][i].taken = false
  end
  veafSpawn.AFAC.numberSpawned[coalition.side.BLUE] = nil
end

function TestVeafSpawnCloneUnitNames:tearDown()
  veafSpawn.findSpawnableAircraftGroupname = self._originalFind
  veaf.scheduleFunction = self._originalSchedule
  for i = 1, veafSpawn.AFAC.maximumAmount do
    veafSpawn.AFAC.callsigns[coalition.side.BLUE][i].taken = false
  end
  veafSpawn.AFAC.numberSpawned[coalition.side.BLUE] = nil
  env.mission.coalition.blue.country = self._originalCountries
  veafMissionDb.buildSnapshot()
  dcs_mocks.reset()
end

--- Register a group in the mocks, with the controller the two spawn paths dereference afterwards.
local function registerSpawnedGroup(groupName)
  dcs_mocks.addGroup(groupName, {
    getUnits = function()
      return {}
    end,
    getController = function()
      return {
        setOption = function() end,
        setCommand = function() end,
      }
    end,
  })
end

--- Ask for the CAP the way the `cap` command handler does.
local function spawnTheCapTwice()
  for index = 1, 2 do
    registerSpawnedGroup(string.format("%s #%04d", CLONE_CAP_TEMPLATE, index))
    veafSpawn.spawnCombatAirPatrol({ x = 0, y = 0, z = 0 }, 0, "TWICECAP", "usa", 0, 0, 0, 20, nil, 60, "random", true, false)
  end
end

--- Ask for the AFAC the way the `afac` command handler does. Two spawns take two callsigns.
local function spawnTheAfacTwice()
  registerSpawnedGroup("Enfield 9 1")
  registerSpawnedGroup("Springfield 9 1")
  for _ = 1, 2 do
    veafSpawn.spawnAFAC({ x = 0, y = 0, z = 0 }, "TWICEAFAC", "usa", 15000, 300, 0, 130000000, "AM", 1688, false, true, false)
  end
end

-- The CAP: the command David ran twice.
function TestVeafSpawnCloneUnitNames:test_two_caps_from_one_template_reach_dcs()
  spawnTheCapTwice()
  luaunit.assertEquals(#dcs_mocks.groupsAdded, 2, "both CAPs must reach DCS, or the rest asserts nothing")
end

function TestVeafSpawnCloneUnitNames:test_two_caps_from_one_template_do_not_share_unit_names()
  spawnTheCapTwice()
  assertUnitNamesAreDistinct(submittedUnitNames())
end

function TestVeafSpawnCloneUnitNames:test_a_cap_does_not_submit_the_template_unit_names()
  spawnTheCapTwice()
  for _, name in ipairs(submittedUnitNames()) do
    luaunit.assertNotEquals(name, CLONE_CAP_TEMPLATE .. "-1", "the template's own unit name reached DCS")
    luaunit.assertNotEquals(name, CLONE_CAP_TEMPLATE .. "-2", "the template's own unit name reached DCS")
  end
end

-- The AFAC: it overrides its **first** unit's name with the callsign, which is why the defect was
-- invisible on a single-seat template and real on any template with a wingman.
function TestVeafSpawnCloneUnitNames:test_two_afacs_from_one_template_reach_dcs()
  self._template = CLONE_AFAC_TEMPLATE
  spawnTheAfacTwice()
  luaunit.assertEquals(#dcs_mocks.groupsAdded, 2, "both AFACs must reach DCS, or the rest asserts nothing")
end

function TestVeafSpawnCloneUnitNames:test_two_afacs_from_one_template_do_not_share_unit_names()
  self._template = CLONE_AFAC_TEMPLATE
  spawnTheAfacTwice()
  assertUnitNamesAreDistinct(submittedUnitNames())
end

function TestVeafSpawnCloneUnitNames:test_an_afac_still_answers_to_its_callsign()
  -- The callsign is the AFAC's identity: the watchdog looks the group up by it, `veafMove` matches
  -- it to re-task the aircraft, and the first unit carries it. Renaming the clone's units must not
  -- take that away.
  self._template = CLONE_AFAC_TEMPLATE
  spawnTheAfacTwice()
  luaunit.assertEquals(dcs_mocks.groupsAdded[1].group.name, "Enfield 9 1")
  luaunit.assertEquals(dcs_mocks.groupsAdded[1].group.units[1].name, "Enfield 9 1")
  luaunit.assertEquals(dcs_mocks.groupsAdded[2].group.name, "Springfield 9 1")
  luaunit.assertEquals(dcs_mocks.groupsAdded[2].group.units[1].name, "Springfield 9 1")
end

-- ---------------------------------------------------------------------------
-- TestVeafSpawnCapTargetFilter — FIX-CAP-ENGAGES-PARACHUTES
--
-- What a spawned CAP is allowed to shoot at, and what the watchdog does when nothing on its radar is
-- worth shooting at. The tests go through `startCapWatchdog` and read the tasks and options that
-- reach the controller, not just the predicate: the defect these cover was never in a handler, it was
-- in what the watchdog did with the handler's answer.
-- ---------------------------------------------------------------------------
TestVeafSpawnCapTargetFilter = {}

local CAP_ZONE = { x = 0, y = 0, radius = 100000 }

--- A detected object, shaped the way `Controller.getDetectedTargets` hands one over.
---
--- Every field is a method, because that is how the real thing answers and because the filter has to
--- survive one of them raising.
local function detectedObject(spec)
  local object = {}
  object.getCategory = spec.getCategory or function()
    return spec.objectCategory or Object.Category.UNIT
  end
  object.getID = function()
    return spec.id or 1
  end
  object.getName = function()
    return spec.name or "target"
  end
  object.getTypeName = function()
    return spec.typeName or "F-14B"
  end
  object.isActive = function()
    return spec.active ~= false
  end
  object.inAir = function()
    return spec.inAir ~= false
  end
  object.getCoalition = function()
    return spec.coalition or coalition.side.BLUE
  end
  object.getGroup = function()
    return {
      getName = function()
        return spec.groupName or "Arco escort"
      end,
      getCategory = function()
        return spec.groupCategory or Group.Category.AIRPLANE
      end,
    }
  end
  object.getDesc = function()
    return { attributes = spec.attributes or {} }
  end
  object.getPosition = function()
    return { p = spec.point or { x = 0, y = 6000, z = 1000 } }
  end
  -- only when the spec gives one: an object without it is what the older tests describe
  if spec.velocity then
    object.getVelocity = function()
      return spec.velocity
    end
  end
  return object
end

--- An F-14B escort: the attributes are the ones the 2026-09-01 log printed for `Pilot #009`.
local function aFighter(id)
  return detectedObject({
    id = id or 33,
    name = "Pilot #009",
    typeName = "F-14B",
    attributes = { ["Air"] = true, ["All"] = true, ["Battle airplanes"] = true, ["Fighters"] = true },
  })
end

--- A man hanging under a parachute.
---
--- He keeps his aircraft's group, so the group category still says AIRPLANE, and he is `inAir()` —
--- the two things the old filter asked. What separates him is his own descriptor, which is not an
--- aircraft's. Item **R11** of `DCS-SESSION-TODO.md` is what confirms the descriptor DCS really hands
--- back for one; this test fixes the *shape* of the case, not ED's exact attribute list.
local function anEjectedPilot(id)
  return detectedObject({
    id = id or 90,
    name = "Pilot #006",
    typeName = "Ejected pilot",
    groupCategory = Group.Category.AIRPLANE,
    attributes = { ["All"] = true, ["Infantry"] = true, ["NonArmoredUnits"] = true },
  })
end

--- Put a two-tick-capable CAP in the sky, seeing exactly `detectedObjects`.
local function aCapSeeing(detectedObjects)
  local capController = {
    getDetectedTargets = function()
      return detectedObjects
    end,
  }
  dcs_mocks.addUnit("cap-1", {
    inAir = function()
      return true
    end,
    isActive = function()
      return true
    end,
    getPoint = function()
      return { x = 0, y = 8000, z = 0 }
    end,
    getController = function()
      return capController
    end,
  })
  local capUnit = Unit.getByName("cap-1")
  dcs_mocks.addGroup("cap", {
    getUnits = function()
      return { capUnit }
    end,
    getUnit = function()
      return capUnit
    end,
  })
  -- The patrol the role gave it: what the watchdog hands back once it has nothing left to engage.
  veafAircraftSpawn.groupRoutes["cap"] = {
    { x = -50000, y = -50000, alt = 8000, speed = 200, type = "TakeOff", action = "From Parking Area" },
    { x = -10000, y = 0, alt = 8000, speed = 220, type = "Turning Point", action = "Turning Point" },
    { x = 10000, y = 0, alt = 8000, speed = 220, type = "Turning Point", action = "Turning Point" },
  }
end

--- The Mission tasks the watchdog set on the CAP's controller: each one is a patrol handed back.
local function patrolsResumed()
  local missions = {}
  for _, set in ipairs(dcs_mocks.tasksSet) do
    if set.group == "cap" and set.task and set.task.id == "Mission" then
      table.insert(missions, set.task)
    end
  end
  return missions
end

--- The `EngageUnit` tasks the watchdog pushed onto the CAP's controller, in order.
local function engagedUnitIds()
  local ids = {}
  for _, pushed in ipairs(dcs_mocks.tasksPushed) do
    if pushed.task and pushed.task.id == "EngageUnit" then
      table.insert(ids, pushed.task.params.unitId)
    end
  end
  return ids
end

--- The last value the watchdog gave an option, or nil if it never set it.
local function lastOptionValue(optionId)
  local value = nil
  for _, option in ipairs(dcs_mocks.optionsSet) do
    if option.id == optionId then
      value = option.value
    end
  end
  return value
end

--- FEAT-AIRCRAFT-ROLES: an interceptor that starts on the ground is not "landed" before it has flown.
---
--- The watchdog destroys a CAP whose units are all on the ground, which is how a patrol that lands
--- is removed. Its first tick runs one second after the spawn, and a flight placed on a parking spot
--- is still there: it was destroyed before it had started its engines.
TestVeafSpawnCapWatchdogGroundStart = {}

function TestVeafSpawnCapWatchdogGroundStart:setUp()
  dcs_mocks.reset()
  self.airborne = false
  self.destroyed = false
  self._schedule = veaf.scheduleFunction
  self.rescheduled = 0
  local test = self
  veaf.scheduleFunction = function()
    test.rescheduled = test.rescheduled + 1
  end
  dcs_mocks.addUnit("parked-1", {
    inAir = function()
      return test.airborne
    end,
    isActive = function()
      return true
    end,
    getPoint = function()
      return { x = 0, y = 20, z = 0 }
    end,
    getController = function()
      return {
        getDetectedTargets = function()
          return {}
        end,
      }
    end,
  })
  local unit = Unit.getByName("parked-1")
  dcs_mocks.addGroup("parked", {
    getUnits = function()
      return { unit }
    end,
    destroy = function()
      test.destroyed = true
    end,
  })
end

function TestVeafSpawnCapWatchdogGroundStart:tearDown()
  veaf.scheduleFunction = self._schedule
  dcs_mocks.reset()
end

function TestVeafSpawnCapWatchdogGroundStart:test_a_flight_still_parked_is_waited_for()
  veafSpawn.capWatchdogZones["parked"] = { x = 0, y = 0, radius = 100000 }
  veafSpawn.startCapWatchdog("parked", coalition.side.RED, { x = 0, y = 0, radius = 100000 })
  luaunit.assertFalse(self.destroyed, "a flight that has not taken off yet is not a flight that landed")
  luaunit.assertEquals(self.rescheduled, 1, "the watchdog keeps watching it")
  luaunit.assertNotNil(veafSpawn.capWatchdogZones["parked"], "and keeps its zone")
end

function TestVeafSpawnCapWatchdogGroundStart:test_a_flight_that_flew_and_landed_is_removed()
  local zone = { x = 0, y = 0, radius = 100000 }
  veafSpawn.startCapWatchdog("parked", coalition.side.RED, zone)
  self.airborne = true
  veafSpawn.startCapWatchdog("parked", coalition.side.RED, zone)
  self.airborne = false
  veafSpawn.startCapWatchdog("parked", coalition.side.RED, zone)
  luaunit.assertTrue(self.destroyed)
  luaunit.assertNil(veafSpawn.capWatchdogFlown["parked"], "the registry forgets it")
end

--- FIX-AIRCRAFT-ROLE-REGISTRY-PURGE: the role registry is forgotten with the watchdog's own tables,
--- or it keeps one route per CAP for the whole server session.
function TestVeafSpawnCapWatchdogGroundStart:test_a_flight_that_landed_leaves_nothing_in_the_role_registry()
  local zone = { x = 0, y = 0, radius = 100000 }
  veafAircraftSpawn.groupRoles["parked"] = "cap"
  veafAircraftSpawn.groupOptions["parked"] = { id = "ComboTask" }
  veafAircraftSpawn.groupRoutes["parked"] = { {}, {} }
  veafSpawn.startCapWatchdog("parked", coalition.side.RED, zone)
  self.airborne = true
  veafSpawn.startCapWatchdog("parked", coalition.side.RED, zone)
  self.airborne = false
  veafSpawn.startCapWatchdog("parked", coalition.side.RED, zone)
  luaunit.assertTrue(self.destroyed)
  luaunit.assertNil(veafAircraftSpawn.getRole("parked"))
  luaunit.assertNil(veafAircraftSpawn.groupOptions["parked"])
  luaunit.assertNil(veafAircraftSpawn.groupRoutes["parked"])
end

function TestVeafSpawnCapWatchdogGroundStart:test_a_flight_gone_from_dcs_leaves_nothing_in_the_role_registry()
  veafAircraftSpawn.groupRoles["gone"] = "cap"
  veafAircraftSpawn.groupOptions["gone"] = { id = "ComboTask" }
  veafAircraftSpawn.groupRoutes["gone"] = { {}, {} }
  veafSpawn.startCapWatchdog("gone", coalition.side.RED, { x = 0, y = 0, radius = 100000 })
  luaunit.assertNil(veafAircraftSpawn.getRole("gone"))
  luaunit.assertNil(veafAircraftSpawn.groupOptions["gone"])
  luaunit.assertNil(veafAircraftSpawn.groupRoutes["gone"])
end

function TestVeafSpawnCapTargetFilter:setUp()
  dcs_mocks.reset()
end

function TestVeafSpawnCapTargetFilter:tearDown()
  dcs_mocks.reset()
end

-- --- the enumeration -------------------------------------------------------

--- The whole shipped unit database, not a handful of picked cases.
---
--- The filter's claim is that `Air` marks an aircraft and nothing else. That claim is checked against
--- every one of the 883 entries `dcsUnits` ships, so the day ED adds an aircraft without the attribute
--- — or a ground unit with it — this fails instead of a CAP quietly ignoring or chasing it.
function TestVeafSpawnCapTargetFilter:test_air_attribute_marks_exactly_the_aircraft()
  local mismatched = {}
  local aircraftSeen, groundSeen = 0, 0
  for unitType, unitData in pairs(dcsUnits.DcsUnitsDatabase) do
    local isAircraft = (unitData.kind == "air")
    local carriesAir = ((unitData.attribute or {})[veafSpawn.CAP_AIR_ATTRIBUTE] == true)
    if isAircraft then
      aircraftSeen = aircraftSeen + 1
    else
      groundSeen = groundSeen + 1
    end
    if isAircraft ~= carriesAir then
      table.insert(mismatched, tostring(unitType))
    end
  end
  luaunit.assertTrue(aircraftSeen > 100, "the database must hold aircraft, or this sweep proves nothing")
  luaunit.assertTrue(groundSeen > 100, "and it must hold non-aircraft too, or the sweep only proves half of it")
  luaunit.assertEquals(table.concat(mismatched, ", "), "", "Air must mark exactly the aircraft")
end

--- The object categories a radar can return are listed, not sampled.
function TestVeafSpawnCapTargetFilter:test_only_units_are_engageable_object_categories()
  for categoryName, isEngageable in pairs(veafSpawn.CAP_ENGAGEABLE_OBJECT_CATEGORY_NAMES) do
    local categoryValue = Object.Category[categoryName]
    luaunit.assertNotNil(categoryValue, "unknown Object.Category." .. categoryName)
    luaunit.assertEquals(veafSpawn.CAP_ENGAGEABLE_OBJECT_CATEGORIES[categoryValue] or false, isEngageable, categoryName)
  end
  luaunit.assertTrue(veafSpawn.CAP_ENGAGEABLE_OBJECT_CATEGORIES[Object.Category.UNIT])
  luaunit.assertFalse(veafSpawn.CAP_ENGAGEABLE_OBJECT_CATEGORIES[Object.Category.STATIC] or false)
end

-- --- the predicate ---------------------------------------------------------

function TestVeafSpawnCapTargetFilter:test_an_enemy_fighter_is_engageable()
  luaunit.assertTrue(veafSpawn.isCapEngageableTarget(aFighter(), coalition.side.RED))
end

function TestVeafSpawnCapTargetFilter:test_an_ejected_pilot_is_not_engageable()
  local engageable, reason = veafSpawn.isCapEngageableTarget(anEjectedPilot(), coalition.side.RED)
  luaunit.assertFalse(engageable)
  luaunit.assertEquals(reason, "not an aircraft")
end

function TestVeafSpawnCapTargetFilter:test_a_friendly_fighter_is_not_engageable()
  local engageable, reason = veafSpawn.isCapEngageableTarget(aFighter(), coalition.side.BLUE)
  luaunit.assertFalse(engageable)
  luaunit.assertEquals(reason, "not hostile")
end

function TestVeafSpawnCapTargetFilter:test_a_static_is_not_engageable()
  local object = detectedObject({ objectCategory = Object.Category.STATIC, attributes = { ["Air"] = true } })
  luaunit.assertFalse(veafSpawn.isCapEngageableTarget(object, coalition.side.RED))
end

function TestVeafSpawnCapTargetFilter:test_a_ship_is_not_engageable()
  local object = detectedObject({
    groupCategory = Group.Category.SHIP,
    attributes = { ["Ships"] = true },
    inAir = false,
  })
  luaunit.assertFalse(veafSpawn.isCapEngageableTarget(object, coalition.side.RED))
end

--- A detected object that raises must be refused, not propagated.
---
--- `getDetectedTargets` handed the 2026-09-01 session an object that answered *"Static doesn't
--- exist"*, twice. The watchdog re-arms itself from its own tail, so the raise did not cost one tick:
--- it stopped that CAP's watchdog for the rest of the mission.
function TestVeafSpawnCapTargetFilter:test_an_object_that_raises_is_refused_not_propagated()
  local exploding = detectedObject({
    getCategory = function()
      error("Static doesn't exist")
    end,
  })
  luaunit.assertFalse(veafSpawn.isCapEngageableTarget(exploding, coalition.side.RED))
end

-- --- the wiring ------------------------------------------------------------

--- The point of the whole lot: the parachute is on the radar, the fighter is on the radar, and only
--- the fighter is engaged.
function TestVeafSpawnCapTargetFilter:test_the_watchdog_engages_the_fighter_and_not_the_pilot()
  aCapSeeing({ { object = anEjectedPilot(90) }, { object = aFighter(33) } })
  veafSpawn.startCapWatchdog("cap", coalition.side.RED, CAP_ZONE)
  luaunit.assertEquals(engagedUnitIds(), { 33 }, "only the fighter must be engaged")
end

function TestVeafSpawnCapTargetFilter:test_the_watchdog_allows_air_to_air_when_it_engages()
  aCapSeeing({ { object = aFighter(33) } })
  veafSpawn.startCapWatchdog("cap", coalition.side.RED, CAP_ZONE)
  luaunit.assertFalse(lastOptionValue(AI.Option.Air.id.PROHIBIT_AA))
  luaunit.assertEquals(lastOptionValue(AI.Option.Air.id.ROE), AI.Option.Air.val.ROE.WEAPON_FREE)
end

--- Nothing worth engaging is not the same as nothing detected.
---
--- Four parachutes used to be enough to make the patrol "busy": the list was not empty, so the
--- watchdog reported targets, lifted `PROHIBIT_AA`, pushed no task, and skipped the branch that hands
--- the CAP back its patrol. It must now reach that branch.
function TestVeafSpawnCapTargetFilter:test_a_sky_full_of_parachutes_leaves_the_cap_on_patrol()
  aCapSeeing({ { object = anEjectedPilot(90) }, { object = anEjectedPilot(91) }, { object = anEjectedPilot(92) } })
  veafSpawn.startCapWatchdog("cap", coalition.side.RED, CAP_ZONE)
  luaunit.assertEquals(engagedUnitIds(), {}, "nothing worth engaging must be engaged")
  luaunit.assertTrue(lastOptionValue(AI.Option.Air.id.PROHIBIT_AA), "air-to-air must go back to prohibited")
  -- Prohibiting air-to-air while the CAP is inside its own zone is something only the "nothing worth
  -- engaging" branch does, so these two assertions *are* the proof that it was reached.
  luaunit.assertEquals(lastOptionValue(AI.Option.Air.id.ROE), AI.Option.Air.val.ROE.RETURN_FIRE)
end

--- One object that raises must not cost the CAP the target next to it, nor its watchdog.
function TestVeafSpawnCapTargetFilter:test_a_raising_object_costs_neither_the_target_nor_the_watchdog()
  local exploding = detectedObject({
    getCategory = function()
      error("Static doesn't exist")
    end,
  })
  aCapSeeing({ { object = exploding }, { object = aFighter(33) } })
  veafSpawn.startCapWatchdog("cap", coalition.side.RED, CAP_ZONE)
  luaunit.assertEquals(engagedUnitIds(), { 33 })
  -- The tick must have finished, which is what re-arms the watchdog. Before the fix the raise came out
  -- of `startCapWatchdog` itself, so this test would not even reach its assertions.
  luaunit.assertNotNil(next(dcs_mocks.scheduledTasks), "the watchdog must re-arm itself")
end

--- A target the CAP still has on radar must not expire.
---
--- `seenAt` was written once and never refreshed, so a contact tracked without interruption was
--- declared outdated `CAP_WATCHDOG_DELAY * 2` after it was first seen, thrown out of the list, and
--- registered again as brand new on the next tick. The log of 2026-09-01 is a wall of "new detection
--- of targetName=Pilot #009" for that reason. On the tick that throws it out the CAP engages nothing,
--- goes back to `PROHIBIT_AA` and gives back its tasks — with the enemy fighter still on its nose.
---
--- It used to be dropped, then it was engaged again on **every** tick: one `EngageUnit` pushed per
--- target per pass, which is the counter measured at 38, 43, 49 in game on 2026-10-03
--- (FIX-IN-GAME-SESSION-2026-10-03 ticket 04). A target still tracked keeps the one task it has.
function TestVeafSpawnCapTargetFilter:test_a_target_still_on_radar_does_not_expire()
  aCapSeeing({ { object = aFighter(33) } })
  veafSpawn.startCapWatchdog("cap", coalition.side.RED, CAP_ZONE) -- the first tick
  local moreTicks = dcs_mocks.runScheduled(veafSpawn.CAP_WATCHDOG_DELAY * 3 + 1)
  luaunit.assertEquals(moreTicks, 3, "the watchdog must have run past CAP_WATCHDOG_DELAY * 2, or this proves nothing")
  luaunit.assertEquals(#engagedUnitIds(), 1, "a target still on radar is engaged once, not once per tick")
  luaunit.assertEquals(#patrolsResumed(), 0, "and nothing changed, so the patrol is left alone")
  luaunit.assertFalse(lastOptionValue(AI.Option.Air.id.PROHIBIT_AA), "and air-to-air must stay allowed")
end

--- With nothing left to engage, the patrol is handed back whole, and nothing is popped.
---
--- The cleanup used to pop as many tasks as it had counted. DCS removes an `EngageUnit` itself once
--- its target is dead, so the count was always ahead of the queue, and the extra pops took the patrol
--- route out from under the CAP. `resetTask` was worse still: ED describes it as clearing **all**
--- tasks. Setting the route again is the one operation whose result does not depend on what DCS has
--- already removed.
function TestVeafSpawnCapTargetFilter:test_the_cleanup_hands_back_the_patrol_and_pops_nothing()
  local fighter = aFighter(33)
  local alive = true
  fighter.isActive = function()
    return alive
  end
  local sky = { { object = fighter } }
  aCapSeeing(sky)
  veafSpawn.startCapWatchdog("cap", coalition.side.RED, CAP_ZONE)
  luaunit.assertEquals(#engagedUnitIds(), 1, "a task must have been pushed, or the cleanup has nothing to undo")

  -- the fighter is shot down; the next tick has nothing worth engaging
  alive = false
  sky[1] = nil
  dcs_mocks.runScheduled(veafSpawn.CAP_WATCHDOG_DELAY + 1)

  luaunit.assertEquals(#dcs_mocks.tasksPopped, 0, "neither popTask nor resetTask: the count of what DCS kept is unknowable")
  luaunit.assertEquals(#patrolsResumed(), 1, "the patrol must be handed back")
  luaunit.assertTrue(lastOptionValue(AI.Option.Air.id.PROHIBIT_AA))
end

--- The patrol handed back starts where the CAP is, and goes on with the race-track it was given.
---
--- The stored route's first point is the spawn point — on the ground, for a QRA that took off. Flying
--- back to it in the middle of a patrol is not handing the patrol back.
function TestVeafSpawnCapTargetFilter:test_the_patrol_handed_back_starts_where_the_cap_is()
  local sky = { { object = aFighter(33) } }
  aCapSeeing(sky)
  veafSpawn.startCapWatchdog("cap", coalition.side.RED, CAP_ZONE)
  sky[1] = nil
  dcs_mocks.runScheduled(veafSpawn.CAP_WATCHDOG_DELAY * 3 + 1) -- past the target's expiry

  local points = patrolsResumed()[1].params.route.points
  luaunit.assertEquals(#points, 3, "the race-track keeps its three points, so its SwitchWaypoint still loops 3 -> 2")
  luaunit.assertEquals({ points[1].x, points[1].y }, { 0, 0 }, "from the leader's position (runtime x, z)")
  luaunit.assertEquals(points[1].type, "Turning Point", "an aircraft in flight does not take off again")
  luaunit.assertEquals(points[1].alt, 8000)
  luaunit.assertEquals({ points[2].x, points[3].x }, { -10000, 10000 }, "then the leg it was patrolling")
end

--- A change in what is worth engaging rebuilds the queue: the patrol, then one task per target.
---
--- Two fighters engaged, one of them leaves: its task cannot be taken out of the middle of the queue —
--- `popTask` only ever removes the top — so the queue is rebuilt rather than patched, and the one
--- still there is engaged again on top of a clean patrol.
function TestVeafSpawnCapTargetFilter:test_a_target_leaving_rebuilds_the_queue_around_the_one_left()
  local sky = { { object = aFighter(33) }, { object = aFighter(34) } }
  aCapSeeing(sky)
  veafSpawn.startCapWatchdog("cap", coalition.side.RED, CAP_ZONE)
  luaunit.assertEquals(#engagedUnitIds(), 2)

  sky[2] = nil
  dcs_mocks.runScheduled(veafSpawn.CAP_WATCHDOG_DELAY * 3 + 1)

  luaunit.assertEquals(#patrolsResumed(), 1, "the queue is rebuilt once, when the set changed")
  local ids = engagedUnitIds()
  luaunit.assertEquals(#ids, 3, "two at first, then the one still there, alone")
  luaunit.assertEquals(ids[3], 33)
end

--- A target arriving gets its own task, and the fight in progress is not cut by a route reset.
function TestVeafSpawnCapTargetFilter:test_a_target_arriving_is_added_without_resetting_the_queue()
  local sky = { { object = aFighter(33) } }
  aCapSeeing(sky)
  veafSpawn.startCapWatchdog("cap", coalition.side.RED, CAP_ZONE)
  sky[2] = { object = aFighter(34) }
  dcs_mocks.runScheduled(veafSpawn.CAP_WATCHDOG_DELAY + 1)

  luaunit.assertEquals(engagedUnitIds(), { 33, 34 }, "only the newcomer is pushed")
  luaunit.assertEquals(#patrolsResumed(), 0, "and the patrol is not set again")
end

--- With no patrol to hand back, a target leaving must not bring back the accumulation: the ones still
--- there are not pushed again.
function TestVeafSpawnCapTargetFilter:test_without_a_stored_patrol_nothing_is_pushed_twice()
  local sky = { { object = aFighter(33) }, { object = aFighter(34) } }
  aCapSeeing(sky)
  veafAircraftSpawn.groupRoutes["cap"] = nil
  veafSpawn.startCapWatchdog("cap", coalition.side.RED, CAP_ZONE)
  sky[2] = nil
  dcs_mocks.runScheduled(veafSpawn.CAP_WATCHDOG_DELAY * 3 + 1)

  luaunit.assertEquals(#engagedUnitIds(), 2, "the target still there keeps the task it has")
end

--- A CAP that has left its zone stops chasing.
---
--- The branch used to forbid air-to-air and leave every `EngageUnit` on the queue: the CAP held fire and
--- kept flying after its targets, which is what a race-track 30 to 64 km from its zone's centre looks
--- like (FIX-IN-GAME-SESSION-2026-10-03 ticket 06).
function TestVeafSpawnCapTargetFilter:test_a_cap_outside_its_zone_gives_up_the_chase()
  aCapSeeing({ { object = aFighter(33) } })
  veafSpawn.startCapWatchdog("cap", coalition.side.RED, CAP_ZONE)
  luaunit.assertEquals(#engagedUnitIds(), 1)

  veafSpawn.capWatchdogZones["cap"] = { x = 500000, y = 500000, radius = 1000 }
  dcs_mocks.runScheduled(veafSpawn.CAP_WATCHDOG_DELAY + 1)

  luaunit.assertEquals(#patrolsResumed(), 1, "the chase is dropped by handing the patrol back")
  luaunit.assertTrue(lastOptionValue(AI.Option.Air.id.PROHIBIT_AA))
  veafSpawn.capWatchdogZones["cap"] = nil
end

--- A target that is gone is removed — because the list now holds the target.
---
--- The list used to store the CAP's **own** detecting aeroplane in the `unit` field, so this check
--- asked whether the patrol was still flying instead of whether the enemy was still there.
function TestVeafSpawnCapTargetFilter:test_a_target_that_disappears_is_dropped()
  local fighter = aFighter(33)
  local alive = true
  fighter.isActive = function()
    return alive
  end
  local sky = { { object = fighter } }
  aCapSeeing(sky)
  veafSpawn.startCapWatchdog("cap", coalition.side.RED, CAP_ZONE)
  luaunit.assertEquals(#engagedUnitIds(), 1)

  -- it is shot down, and the radar no longer reports it
  alive = false
  sky[1] = nil
  dcs_mocks.runScheduled(veafSpawn.CAP_WATCHDOG_DELAY + 1)

  luaunit.assertEquals(#engagedUnitIds(), 1, "a dead target must not be engaged again")
  luaunit.assertTrue(lastOptionValue(AI.Option.Air.id.PROHIBIT_AA), "and the CAP must go back on patrol")
end

--- A template with no first-waypoint task is named, so the mission maker can repair it.
---
--- 12 of the reference mission's 117 `veafSpawn-` templates are in that state. They used to spawn in
--- silence, which is why nobody knew.
function TestVeafSpawnCapTargetFilter:test_a_template_without_a_first_waypoint_task_is_named()
  local originalFind = veafSpawn.findSpawnableAircraftGroupname
  veafSpawn.findSpawnableAircraftGroupname = function()
    return "veafSpawn-NOTASK", { groupId = 1, units = {}, route = { points = { [1] = {} } } }
  end
  veafSpawn.spawnCombatAirPatrol({ x = 0, y = 0, z = 0 }, 0, "NOTASK", "usa", 0, 0, 0, 20, nil, 60, "random", true, false)
  veafSpawn.findSpawnableAircraftGroupname = originalFind
  local warnings = dcs_mocks.findLog("has no usable task on its first waypoint")
  luaunit.assertTrue(#warnings > 0, "the template must be named")
  luaunit.assertStrContains(warnings[1].text, "veafSpawn-NOTASK")
end

-- ---------------------------------------------------------------------------
-- TestVeafSpawnCapAspect — FEAT-CAP-WATCHDOG ticket 03
--
-- Where the target points, relative to the CAP: hot, flanking or cold. The ranking weighs it, and a
-- cold target far enough away is not chased at all.
-- ---------------------------------------------------------------------------
TestVeafSpawnCapAspect = {}

function TestVeafSpawnCapAspect:setUp()
  dcs_mocks.reset()
end

function TestVeafSpawnCapAspect:tearDown()
  dcs_mocks.reset()
end

--- A velocity of 200 m/s whose track makes `degrees` with the line from the target to a CAP due north.
local function trackAt(degrees)
  local radians = math.rad(degrees)
  return { x = 200 * math.cos(radians), y = 0, z = 200 * math.sin(radians) }
end

local ORIGIN = { x = 0, y = 6000, z = 0 }
local CAP_NORTH = { x = 30000, y = 8000, z = 0 }

function TestVeafSpawnCapAspect:test_a_target_flying_at_the_cap_is_hot()
  luaunit.assertEquals(veafSpawn.targetAspect(ORIGIN, trackAt(0), CAP_NORTH), "hot")
end

function TestVeafSpawnCapAspect:test_a_target_flying_away_is_cold()
  luaunit.assertEquals(veafSpawn.targetAspect(ORIGIN, trackAt(180), CAP_NORTH), "cold")
end

function TestVeafSpawnCapAspect:test_a_target_crossing_is_flanking()
  luaunit.assertEquals(veafSpawn.targetAspect(ORIGIN, trackAt(90), CAP_NORTH), "flanking")
  luaunit.assertEquals(veafSpawn.targetAspect(ORIGIN, trackAt(-90), CAP_NORTH), "flanking", "either side")
end

--- One degree each side of both boundaries, so moving either constant shows here.
function TestVeafSpawnCapAspect:test_the_boundaries()
  local hot, cold = veafSpawn.CAP_ASPECT_HOT_MAX, veafSpawn.CAP_ASPECT_COLD_MIN
  luaunit.assertEquals(veafSpawn.targetAspect(ORIGIN, trackAt(hot - 1), CAP_NORTH), "hot")
  luaunit.assertEquals(veafSpawn.targetAspect(ORIGIN, trackAt(hot + 1), CAP_NORTH), "flanking")
  luaunit.assertEquals(veafSpawn.targetAspect(ORIGIN, trackAt(cold - 1), CAP_NORTH), "flanking")
  luaunit.assertEquals(veafSpawn.targetAspect(ORIGIN, trackAt(cold + 1), CAP_NORTH), "cold")
end

--- The vertical is not part of it: a target climbing straight at the CAP is still hot.
function TestVeafSpawnCapAspect:test_the_climb_does_not_count()
  luaunit.assertEquals(veafSpawn.targetAspect(ORIGIN, { x = 200, y = 150, z = 0 }, CAP_NORTH), "hot")
end

--- A hovering helicopter, or a velocity nobody could read, has no aspect: it is ranked as flanking,
--- the neutral weight.
function TestVeafSpawnCapAspect:test_no_track_is_flanking()
  luaunit.assertEquals(veafSpawn.targetAspect(ORIGIN, { x = 0, y = 0, z = 0 }, CAP_NORTH), "flanking")
  luaunit.assertEquals(veafSpawn.targetAspect(ORIGIN, nil, CAP_NORTH), "flanking")
end

--- A velocity that does not answer as a vector is no track; it must not raise.
function TestVeafSpawnCapAspect:test_a_malformed_velocity_is_flanking()
  luaunit.assertEquals(veafSpawn.targetAspect(ORIGIN, { x = 200 }, CAP_NORTH), "flanking")
  luaunit.assertEquals(veafSpawn.targetAspect(ORIGIN, "fast", CAP_NORTH), "flanking")
end

--- A fighter at `distance` metres north of the CAP (which sits on the origin), flying `track`.
local function aFighterNorth(id, distance, track)
  local fighter = detectedObject({
    id = id,
    typeName = "F-14B",
    attributes = { ["Air"] = true, ["Fighters"] = true },
    point = { x = distance, y = 6000, z = 0 },
    velocity = track,
  })
  return fighter
end

local INBOUND = { x = -200, y = 0, z = 0 }
local OUTBOUND = { x = 200, y = 0, z = 0 }

--- The EngageUnit priority the watchdog gave each target, by target id.
local function engagedPriorities()
  local priorities = {}
  for _, pushed in ipairs(dcs_mocks.tasksPushed) do
    if pushed.task and pushed.task.id == "EngageUnit" then
      priorities[pushed.task.params.unitId] = pushed.task.params.priority
    end
  end
  return priorities
end

--- Same type, same distance: the one coming at the CAP goes first (a lower number is a higher priority).
function TestVeafSpawnCapAspect:test_a_hot_target_outranks_a_cold_one_at_the_same_distance()
  aCapSeeing({ { object = aFighterNorth(33, 20000, OUTBOUND) }, { object = aFighterNorth(34, 20000, INBOUND) } })
  veafSpawn.startCapWatchdog("cap", coalition.side.RED, CAP_ZONE)
  local priorities = engagedPriorities()
  luaunit.assertNotNil(priorities[33], "a cold target inside the cut-off is still engaged")
  luaunit.assertTrue(priorities[34] < priorities[33], "the hot one first")
end

--- A cold target past the cut-off is leaving: the CAP stays on its zone.
function TestVeafSpawnCapAspect:test_a_cold_target_past_the_cutoff_is_not_engaged()
  local beyond = veafSpawn.CAP_COLD_CUTOFF + 5000
  aCapSeeing({ { object = aFighterNorth(33, beyond, OUTBOUND) } })
  veafSpawn.startCapWatchdog("cap", coalition.side.RED, CAP_ZONE)
  luaunit.assertEquals(engagedUnitIds(), {})
  luaunit.assertTrue(lastOptionValue(AI.Option.Air.id.PROHIBIT_AA), "nothing worth engaging: the CAP stays on patrol")
end

--- The cut-off is about leaving, not about distance: the same target, inbound, is engaged.
function TestVeafSpawnCapAspect:test_a_hot_target_at_the_same_distance_is_engaged()
  local beyond = veafSpawn.CAP_COLD_CUTOFF + 5000
  aCapSeeing({ { object = aFighterNorth(33, beyond, INBOUND) } })
  veafSpawn.startCapWatchdog("cap", coalition.side.RED, CAP_ZONE)
  luaunit.assertEquals(engagedUnitIds(), { 33 })
end

--- A target engaged inbound that turns away past the cut-off is given up on the tick it turns.
function TestVeafSpawnCapAspect:test_a_target_turning_cold_past_the_cutoff_is_given_up()
  local beyond = veafSpawn.CAP_COLD_CUTOFF + 5000
  local track = INBOUND
  local fighter = aFighterNorth(33, beyond, nil)
  fighter.getVelocity = function()
    return track
  end
  aCapSeeing({ { object = fighter } })
  veafSpawn.startCapWatchdog("cap", coalition.side.RED, CAP_ZONE)
  luaunit.assertEquals(engagedUnitIds(), { 33 })

  track = OUTBOUND
  dcs_mocks.runScheduled(veafSpawn.CAP_WATCHDOG_DELAY + 1)
  luaunit.assertEquals(#patrolsResumed(), 1, "the chase is dropped by handing the patrol back")
  luaunit.assertTrue(lastOptionValue(AI.Option.Air.id.PROHIBIT_AA))
end

--- A target past the cut-off beaming about the cold boundary does not flip in and out every tick.
---
--- Engaged inbound, it stays engaged just short of cold; once cold it is dropped, and turning back just
--- short of cold is not enough to be picked up again — only `CAP_COLD_CUTOFF_HYSTERESIS` further in.
function TestVeafSpawnCapAspect:test_a_target_about_the_cold_boundary_does_not_flap()
  local beyond = veafSpawn.CAP_COLD_CUTOFF + 5000
  -- the CAP is south of the target (towards -x): an angle of `degrees` from the line to it
  local function awayFromCapAt(degrees)
    local radians = math.rad(degrees)
    return { x = -200 * math.cos(radians), y = 0, z = 200 * math.sin(radians) }
  end
  local cold = veafSpawn.CAP_ASPECT_COLD_MIN
  local track = INBOUND
  local fighter = aFighterNorth(33, beyond, nil)
  fighter.getVelocity = function()
    return track
  end
  aCapSeeing({ { object = fighter } })
  veafSpawn.startCapWatchdog("cap", coalition.side.RED, CAP_ZONE)

  track = awayFromCapAt(cold - 5)
  dcs_mocks.runScheduled(veafSpawn.CAP_WATCHDOG_DELAY + 1)
  luaunit.assertEquals(#patrolsResumed(), 0, "tracked and not yet cold: kept")

  track = awayFromCapAt(cold + 5)
  dcs_mocks.runScheduled(veafSpawn.CAP_WATCHDOG_DELAY * 2 + 1)
  luaunit.assertEquals(#patrolsResumed(), 1, "cold: dropped")

  track = awayFromCapAt(cold - 5)
  dcs_mocks.runScheduled(veafSpawn.CAP_WATCHDOG_DELAY * 3 + 1)
  luaunit.assertEquals(#engagedUnitIds(), 1, "just short of cold is not enough to be picked up again")

  track = awayFromCapAt(cold - veafSpawn.CAP_COLD_CUTOFF_HYSTERESIS - 5)
  dcs_mocks.runScheduled(veafSpawn.CAP_WATCHDOG_DELAY * 4 + 1)
  luaunit.assertEquals(#engagedUnitIds(), 2, "turned well in: engaged again")
end

-- ---------------------------------------------------------------------------
-- TestVeafSpawnCapSpread — FEAT-CAP-WATCHDOG ticket 02
--
-- With several targets, each aircraft of the CAP is given its own, on its own controller. The group
-- keeps its tasks as before; whether DCS lets the unit's task win is the in-game check of the lot.
-- ---------------------------------------------------------------------------
TestVeafSpawnCapSpread = {}

function TestVeafSpawnCapSpread:setUp()
  dcs_mocks.reset()
  self.unitTasks = {}
  self.grounded = {}
  self.away = {}
  self.firstId = nil
  -- module state, not a mock: a spread left by the previous test would read as "unchanged"
  veafSpawn.capWatchdogAssignments = {}
end

function TestVeafSpawnCapSpread:tearDown()
  dcs_mocks.reset()
  veafSpawn.capWatchdogAssignments = {}
end

--- A CAP of `count` aircraft, all seeing `detectedObjects`; what reaches each aircraft's own
--- controller is recorded in `test.unitTasks`, as `{ unit = name, task = task }` or
--- `{ unit = name, reset = true }`. `test.grounded[name]` takes an aircraft out of the air,
--- `test.firstId` numbers the units (a respawn has new ids).
local function aCapOfSeeing(test, count, detectedObjects)
  local units = {}
  test.grounded = test.grounded or {}
  for index = 1, count do
    local unitName = "cap-" .. index
    local controller = {
      getDetectedTargets = function()
        return detectedObjects
      end,
      setTask = function(_self, task)
        table.insert(test.unitTasks, { unit = unitName, task = task })
      end,
      resetTask = function()
        table.insert(test.unitTasks, { unit = unitName, reset = true })
      end,
    }
    dcs_mocks.addUnit(unitName, {
      _id = (test.firstId or 100) + index,
      inAir = function()
        return not test.grounded[unitName]
      end,
      isActive = function()
        return true
      end,
      getPoint = function()
        if test.away and test.away[unitName] then
          return { x = 500000, y = 8000, z = 500000 }
        end
        return { x = 0, y = 8000, z = 100 * index }
      end,
      getController = function()
        return controller
      end,
    })
    table.insert(units, Unit.getByName(unitName))
  end
  dcs_mocks.addGroup("cap", {
    getUnits = function()
      return units
    end,
    getUnit = function(_self, index)
      return units[index]
    end,
  })
  veafAircraftSpawn.groupRoutes["cap"] = {
    { x = -10000, y = 0, alt = 8000, speed = 220, type = "Turning Point", action = "Turning Point" },
    { x = -10000, y = 0, alt = 8000, speed = 220, type = "Turning Point", action = "Turning Point" },
    { x = 10000, y = 0, alt = 8000, speed = 220, type = "Turning Point", action = "Turning Point" },
  }
end

--- The target each aircraft was last given on its own controller; `false` for one that was reset.
local function unitTargets(test)
  local targets = {}
  for _, entry in ipairs(test.unitTasks) do
    if entry.reset then
      targets[entry.unit] = false
    else
      targets[entry.unit] = entry.task.params.unitId
    end
  end
  return targets
end

function TestVeafSpawnCapSpread:test_the_spread_goes_round_the_targets_in_priority_order()
  local spread = veafSpawn.spreadCapTargets({ "a", "b", "c", "d" }, { { targetId = 1 }, { targetId = 2 } })
  luaunit.assertEquals(spread, { a = 1, b = 2, c = 1, d = 2 })
end

function TestVeafSpawnCapSpread:test_one_target_or_one_aircraft_is_not_spread()
  luaunit.assertEquals(veafSpawn.spreadCapTargets({ "a", "b" }, { { targetId = 1 } }), {})
  luaunit.assertEquals(veafSpawn.spreadCapTargets({ "a" }, { { targetId = 1 }, { targetId = 2 } }), {})
end

--- More targets than aircraft: the aircraft take the most important ones.
function TestVeafSpawnCapSpread:test_more_targets_than_aircraft()
  local spread = veafSpawn.spreadCapTargets({ "a", "b" }, { { targetId = 1 }, { targetId = 2 }, { targetId = 3 } })
  luaunit.assertEquals(spread, { a = 1, b = 2 })
end

--- The acceptance of the ticket: a two-ship facing two bandits sends one at each.
function TestVeafSpawnCapSpread:test_a_two_ship_facing_two_bandits_goes_for_both()
  aCapOfSeeing(self, 2, { { object = aFighter(33) }, { object = aFighter(34) } })
  veafSpawn.startCapWatchdog("cap", coalition.side.RED, CAP_ZONE)
  local targets = unitTargets(self)
  luaunit.assertNotNil(targets["cap-1"])
  luaunit.assertNotNil(targets["cap-2"])
  luaunit.assertNotEquals(targets["cap-1"], targets["cap-2"], "not both on the same one")
  luaunit.assertEquals(#engagedUnitIds(), 2, "the group keeps its own tasks, as before")
end

--- The other half of the acceptance: one bandit, nothing on the aircraft's own controllers.
function TestVeafSpawnCapSpread:test_one_bandit_leaves_the_aircraft_controllers_alone()
  aCapOfSeeing(self, 2, { { object = aFighter(33) } })
  veafSpawn.startCapWatchdog("cap", coalition.side.RED, CAP_ZONE)
  luaunit.assertEquals(#self.unitTasks, 0)
  luaunit.assertEquals(engagedUnitIds(), { 33 })
end

--- A spread that does not change touches nothing: the accumulation of 2026-10-03, at unit level.
function TestVeafSpawnCapSpread:test_an_unchanged_spread_is_not_set_again()
  aCapOfSeeing(self, 2, { { object = aFighter(33) }, { object = aFighter(34) } })
  veafSpawn.startCapWatchdog("cap", coalition.side.RED, CAP_ZONE)
  dcs_mocks.runScheduled(veafSpawn.CAP_WATCHDOG_DELAY * 3 + 1)
  luaunit.assertEquals(#self.unitTasks, 2, "one task per aircraft, once")
end

--- Down to one bandit: the aircraft give their own task back and follow the group's again.
function TestVeafSpawnCapSpread:test_down_to_one_bandit_the_aircraft_are_reset()
  local sky = { { object = aFighter(33) }, { object = aFighter(34) } }
  aCapOfSeeing(self, 2, sky)
  veafSpawn.startCapWatchdog("cap", coalition.side.RED, CAP_ZONE)
  sky[2] = nil
  dcs_mocks.runScheduled(veafSpawn.CAP_WATCHDOG_DELAY * 3 + 1)
  luaunit.assertEquals(unitTargets(self), { ["cap-1"] = false, ["cap-2"] = false })
end

--- A rebuild sets the group's task anew; the aircraft are given theirs again on top of it, even
--- unchanged, in case the group's task took them back.
function TestVeafSpawnCapSpread:test_a_rebuild_sets_the_spread_again()
  local sky = { { object = aFighter(33) }, { object = aFighter(34) }, { object = aFighter(35) } }
  aCapOfSeeing(self, 2, sky)
  veafSpawn.startCapWatchdog("cap", coalition.side.RED, CAP_ZONE)
  luaunit.assertEquals(#self.unitTasks, 2)
  sky[3] = nil -- the least important one leaves: the spread does not change, the group is rebuilt
  dcs_mocks.runScheduled(veafSpawn.CAP_WATCHDOG_DELAY * 3 + 1)
  luaunit.assertEquals(#patrolsResumed(), 1)
  luaunit.assertEquals(#self.unitTasks, 4, "both aircraft given their target again, once")
end

--- A wingman that lands while the leader fights is reset, not left on its old target.
function TestVeafSpawnCapSpread:test_a_wingman_that_lands_is_reset()
  aCapOfSeeing(self, 3, { { object = aFighter(33) }, { object = aFighter(34) } })
  veafSpawn.startCapWatchdog("cap", coalition.side.RED, CAP_ZONE)
  self.grounded["cap-3"] = true
  dcs_mocks.runScheduled(veafSpawn.CAP_WATCHDOG_DELAY + 1)
  luaunit.assertEquals(unitTargets(self)["cap-3"], false)
end

--- An aircraft out of the zone while the others are in it is given no target of its own.
function TestVeafSpawnCapSpread:test_an_aircraft_out_of_the_zone_gets_no_target()
  self.away["cap-3"] = true
  aCapOfSeeing(self, 3, { { object = aFighter(33) }, { object = aFighter(34) } })
  veafSpawn.startCapWatchdog("cap", coalition.side.RED, CAP_ZONE)
  local targets = unitTargets(self)
  luaunit.assertNil(targets["cap-3"])
  luaunit.assertNotEquals(targets["cap-1"], targets["cap-2"])
end

--- A group respawned under the same names has new aircraft: they are given their targets.
function TestVeafSpawnCapSpread:test_a_group_respawned_under_the_same_names_gets_its_targets()
  local sky = { { object = aFighter(33) }, { object = aFighter(34) } }
  aCapOfSeeing(self, 2, sky)
  veafSpawn.startCapWatchdog("cap", coalition.side.RED, CAP_ZONE)
  luaunit.assertEquals(#self.unitTasks, 2)
  self.firstId = 200
  aCapOfSeeing(self, 2, sky)
  dcs_mocks.runScheduled(veafSpawn.CAP_WATCHDOG_DELAY + 1)
  luaunit.assertEquals(#self.unitTasks, 4, "the new aircraft are given their targets")
end

--- Out of its zone, nobody chases: the aircraft's own tasks go too.
function TestVeafSpawnCapSpread:test_out_of_its_zone_the_aircraft_are_reset()
  aCapOfSeeing(self, 2, { { object = aFighter(33) }, { object = aFighter(34) } })
  veafSpawn.startCapWatchdog("cap", coalition.side.RED, CAP_ZONE)
  veafSpawn.capWatchdogZones["cap"] = { x = 500000, y = 500000, radius = 1000 }
  dcs_mocks.runScheduled(veafSpawn.CAP_WATCHDOG_DELAY + 1)
  luaunit.assertEquals(unitTargets(self), { ["cap-1"] = false, ["cap-2"] = false })
  veafSpawn.capWatchdogZones["cap"] = nil
end

--- Unit names handed to DCS by `_createDcsUnits` (FIX-DUPLICATE-UNIT-NAMES).
-- Two units of one type used to share a name: DCS then resolves neither by name, and `-menage`
-- (`_destroy` by radius, keyed by name) left both alive.
TestVeafSpawnUnitNames = {}

function TestVeafSpawnUnitNames:setUp()
  self._savedAddGroup = veaf.addGroup
  self._savedCheckPosition = veafUnits.checkPositionForUnit
  self._savedSettleGroup = veafUnits.settleGroup
  self._savedHideType = veafSpawn.HideTypeFromGroupNames
  self.added = {}
  veaf.addGroup = function(group)
    table.insert(self.added, group)
  end
  veafUnits.checkPositionForUnit = function()
    return true
  end
  veafUnits.settleGroup = function()
    return 0
  end
end

function TestVeafSpawnUnitNames:tearDown()
  veaf.addGroup = self._savedAddGroup
  veafUnits.checkPositionForUnit = self._savedCheckPosition
  veafUnits.settleGroup = self._savedSettleGroup
  veafSpawn.HideTypeFromGroupNames = self._savedHideType
end

local function aTank(x)
  return { typeName = "T-72B", displayName = "MBT T-72B", spawnPoint = { x = x, y = 0, z = 0, hdg = 0 } }
end

function TestVeafSpawnUnitNames:_spawnedNames()
  veafSpawn._createDcsUnits("RUSSIA", { aTank(0), aTank(20) }, "[r]-Armored Platoon#10344", false, false, true)
  luaunit.assertEquals(#self.added, 1)
  local names = {}
  for _, unit in ipairs(self.added[1].units) do
    table.insert(names, unit.name)
  end
  return names
end

function TestVeafSpawnUnitNames:test_two_units_of_one_type_get_distinct_names()
  veafSpawn.HideTypeFromGroupNames = false
  luaunit.assertEquals(self:_spawnedNames(), {
    "[r]-Armored Platoon#10344 - MBT T-72B #1",
    "[r]-Armored Platoon#10344 - MBT T-72B #2",
  })
end

function TestVeafSpawnUnitNames:test_names_stay_distinct_when_the_type_is_hidden()
  veafSpawn.HideTypeFromGroupNames = true
  luaunit.assertEquals(self:_spawnedNames(), {
    "[r]-Armored Platoon#10344 #1",
    "[r]-Armored Platoon#10344 #2",
  })
end

-- ---------------------------------------------------------------------------
-- FIX-ASSAULT-CONVOY-FINDINGS ticket 04 — a convoy given its armour types brings exactly those
-- ---------------------------------------------------------------------------
TestVeafSpawnConvoyArmorTypes = {}

function TestVeafSpawnConvoyArmorTypes:setUp()
  dcs_mocks.reset()
  self.saved = {
    getPoint = veafNamedPoints.getPoint,
    platoon = veafCasMission.generateArmorPlatoon,
    createDcsUnits = veafSpawn._createDcsUnits,
  }
  veafNamedPoints.getPoint = function()
    return { x = 5000, y = 0, z = 0 }
  end
  self.platoons = 0
  veafCasMission.generateArmorPlatoon = function()
    self.platoons = self.platoons + 1
    return { disposition = { h = 4, w = 4 }, units = { { "Generated", random = true } } }
  end
  veafSpawn._createDcsUnits = function(_, units)
    self.created = units
  end
end

function TestVeafSpawnConvoyArmorTypes:tearDown()
  veafNamedPoints.getPoint = self.saved.getPoint
  veafCasMission.generateArmorPlatoon = self.saved.platoon
  veafSpawn._createDcsUnits = self.saved.createDcsUnits
end

function TestVeafSpawnConvoyArmorTypes:_spawn(armorTypes)
  return veafSpawn.spawnConvoy(
    { x = 0, y = 0, z = 0 },
    "Assault",
    nil,
    0,
    2,
    coalition.side.RED,
    0,
    5,
    nil,
    false,
    false,
    "CAMPAIGN Poti",
    1,
    2,
    1,
    true,
    false,
    nil,
    armorTypes
  )
end

function TestVeafSpawnConvoyArmorTypes:test_the_armour_types_given_replace_the_generated_platoon()
  luaunit.assertEquals(self:_spawn({ "T-72B", "BMP-2", "BMP-2" }), "Assault")
  luaunit.assertEquals(self.platoons, 0)
  local types = {}
  for _, unit in ipairs(self.created) do
    table.insert(types, unit[1])
  end
  luaunit.assertEquals(types, { "T-72B", "BMP-2", "BMP-2" })
end

function TestVeafSpawnConvoyArmorTypes:test_without_them_the_platoon_is_generated_as_before()
  self:_spawn(nil)
  luaunit.assertEquals(self.platoons, 1)
end

-- FIX-GROUNDAI-CLOSE-IN-REACHABLE ticket 02: an order given in the frame a group is created is lost, 3 times out of 3,
-- and taken 5 s later (measured 2026-11, dcs-cartographie).

--- The routes set on the convoy's controller.
local function routesSetOn(groupName)
  local count = 0
  for _, set in ipairs(dcs_mocks.tasksSet) do
    if set.group == groupName and set.task.id == "Mission" then
      count = count + 1
    end
  end
  return count
end

function TestVeafSpawnConvoyArmorTypes:test_the_first_route_comes_5_s_after_the_convoy_is_created()
  dcs_mocks.addGroup("Assault", {})
  self:_spawn(nil)
  luaunit.assertEquals(routesSetOn("Assault"), 0, "not in the frame of its creation")
  dcs_mocks.runScheduled(veafSpawn.CONVOY_FIRST_ORDER_DELAY_SECONDS - 1)
  luaunit.assertEquals(routesSetOn("Assault"), 0)
  dcs_mocks.runScheduled(veafSpawn.CONVOY_FIRST_ORDER_DELAY_SECONDS)
  luaunit.assertEquals(routesSetOn("Assault"), 1)
  veafSpawn.spawnedConvoys["Assault"] = nil
end

function TestVeafSpawnConvoyArmorTypes:test_a_convoy_stopped_before_its_first_route_keeps_its_orders()
  dcs_mocks.addGroup("Assault", {})
  self:_spawn(nil)
  -- in contact at once: the convoy watch stopped its itinerary and gave its own orders
  veafSpawn.spawnedConvoys["Assault"].stopped = true
  dcs_mocks.runScheduled(veafSpawn.CONVOY_FIRST_ORDER_DELAY_SECONDS)
  luaunit.assertEquals(routesSetOn("Assault"), 0)
  veafSpawn.spawnedConvoys["Assault"] = nil
end

-------------------------------------------------------------------------------------------------
-- FIX-SPAWN-GROUP-FIRST-ROUTE: a group `veafSpawnCore` spawns with a destination (or a route) gets that route
-- `CONVOY_FIRST_ORDER_DELAY_SECONDS` after its creation, not in the frame it was created, where the order is lost.
-------------------------------------------------------------------------------------------------

TestSpawnGroupFirstRoute = {}

function TestSpawnGroupFirstRoute:setUp()
  dcs_mocks.reset()
  self._handlers = veafSpawn.commandHandlers
  self._route = veaf.generateVehiclesRoute
  self._ready = veaf.readyForCombat
  veaf.readyForCombat = function() end
  self.generated = {}
  veaf.generateVehiclesRoute = function(startPoint, destination, onRoad)
    table.insert(self.generated, { startPoint = startPoint, destination = destination, onRoad = onRoad })
    return { { name = "to " .. tostring(destination) } }
  end
  veafSpawn.commandHandlers = {}
  veafSpawn.registerCommandHandler("group", "OPEN", function()
    return "Spawned-1"
  end)
end

function TestSpawnGroupFirstRoute:tearDown()
  veafSpawn.commandHandlers = self._handlers
  veaf.generateVehiclesRoute = self._route
  veaf.readyForCombat = self._ready
end

--- Create the group the handler "spawned", standing at (100, 0, 200).
local function addSpawnedGroup(name)
  dcs_mocks.addGroup(name, {
    getUnit = function()
      return {
        getPosition = function()
          return { p = { x = 100, y = 0, z = 200 } }
        end,
      }
    end,
  })
end

--- The routes set on a group's controller, in order.
local function routesOf(groupName)
  local routes = {}
  for _, set in ipairs(dcs_mocks.tasksSet) do
    if set.group == groupName and set.task.id == "Mission" then
      table.insert(routes, set.task.params.route.points)
    end
  end
  return routes
end

local function spawnCommand(text, route)
  veafSpawn.executeCommand({ x = 0, y = 0, z = 0 }, text, coalition.side.BLUE, 0, true, nil, nil, nil, route)
end

function TestSpawnGroupFirstRoute:test_the_route_to_the_destination_comes_5_s_after_the_birth()
  addSpawnedGroup("Spawned-1")
  spawnCommand("_spawn group, name x, dest KOBULETI")
  luaunit.assertEquals(#routesOf("Spawned-1"), 0, "not in the frame of its creation")
  dcs_mocks.runScheduled(veafSpawn.CONVOY_FIRST_ORDER_DELAY_SECONDS - 1)
  luaunit.assertEquals(#routesOf("Spawned-1"), 0)
  dcs_mocks.runScheduled(veafSpawn.CONVOY_FIRST_ORDER_DELAY_SECONDS)
  luaunit.assertEquals(routesOf("Spawned-1"), { { { name = "to KOBULETI" } } })
  -- generated from where the group stands, on the road unless `offroad`
  luaunit.assertEquals(self.generated[1].startPoint, { x = 100, y = 0, z = 200 })
  luaunit.assertTrue(self.generated[1].onRoad)
end

function TestSpawnGroupFirstRoute:test_a_route_passed_with_the_command_comes_5_s_after_the_birth_too()
  addSpawnedGroup("Spawned-1")
  spawnCommand("_spawn group, name x", { { name = "given" } })
  luaunit.assertEquals(#routesOf("Spawned-1"), 0)
  dcs_mocks.runScheduled(veafSpawn.CONVOY_FIRST_ORDER_DELAY_SECONDS)
  luaunit.assertEquals(routesOf("Spawned-1"), { { { name = "given" } } })
end

function TestSpawnGroupFirstRoute:test_no_route_when_the_group_is_gone_by_then()
  addSpawnedGroup("Spawned-1")
  spawnCommand("_spawn group, name x, dest KOBULETI")
  dcs_mocks.removeGroup("Spawned-1")
  dcs_mocks.runScheduled(veafSpawn.CONVOY_FIRST_ORDER_DELAY_SECONDS)
  luaunit.assertEquals(#routesOf("Spawned-1"), 0)
end

function TestSpawnGroupFirstRoute:test_a_group_destroyed_but_still_registered_gets_no_route()
  addSpawnedGroup("Spawned-1")
  spawnCommand("_spawn group, name x, dest KOBULETI")
  Group.getByName("Spawned-1").isExist = function()
    return false
  end
  dcs_mocks.runScheduled(veafSpawn.CONVOY_FIRST_ORDER_DELAY_SECONDS)
  luaunit.assertEquals(#routesOf("Spawned-1"), 0)
end

function TestSpawnGroupFirstRoute:test_a_group_spawned_again_under_its_name_gets_only_its_own_route()
  addSpawnedGroup("Spawned-1")
  spawnCommand("_spawn group, name x, dest KOBULETI")
  dcs_mocks.runScheduled(2)
  spawnCommand("_spawn group, name x, dest BATUMI")
  dcs_mocks.runScheduled(2 + veafSpawn.CONVOY_FIRST_ORDER_DELAY_SECONDS)
  luaunit.assertEquals(routesOf("Spawned-1"), { { { name = "to BATUMI" } } }, "the last order wins")
end

function TestSpawnGroupFirstRoute:test_an_offroad_spawn_still_asks_for_an_offroad_route()
  addSpawnedGroup("Spawned-1")
  spawnCommand("_spawn group, name x, dest KOBULETI, offroad")
  dcs_mocks.runScheduled(veafSpawn.CONVOY_FIRST_ORDER_DELAY_SECONDS)
  luaunit.assertFalse(self.generated[1].onRoad)
  luaunit.assertEquals(#routesOf("Spawned-1"), 1)
end

-- The road entry the ticket asked for is already how `generateVehiclesRoute` starts an on-road route: off road from
-- where the group stands to the nearest road point (`T_STA`), on the road from there (`STA`), on the road to the road
-- point nearest the destination (`END`), and off it to the destination itself (`T_END`). Pinned here, since a route
-- whose first `On Road` point lies away from the road fails whole (from DCS's code, dcs-cartographie; not measured).
TestVehiclesRouteRoadEntry = {}

function TestVehiclesRouteRoadEntry:setUp()
  dcs_mocks.reset()
  self._roads = land.getClosestPointOnRoads
  self._namedPoints = veafNamedPoints
  -- the road runs north-south along x = 0
  land.getClosestPointOnRoads = function(_, x, z)
    return 0, z
  end
  veafNamedPoints = {
    getPoint = function()
      return { x = 3000, y = 0, z = 5000 }
    end,
  }
end

function TestVehiclesRouteRoadEntry:tearDown()
  land.getClosestPointOnRoads = self._roads
  veafNamedPoints = self._namedPoints
end

function TestVehiclesRouteRoadEntry:test_an_off_road_start_drives_off_road_to_the_road_first()
  local route = veaf.generateVehiclesRoute({ x = 400, y = 0, z = 1000 }, "KOBULETI", true)
  luaunit.assertEquals({ route[1].name, route[1].action, route[1].x, route[1].y }, { "T_STA", "Off Road", 400, 1000 })
  luaunit.assertEquals({ route[2].name, route[2].action, route[2].x, route[2].y }, { "STA", "On Road", 0, 1000 })
  luaunit.assertEquals({ route[3].name, route[3].action, route[3].x, route[3].y }, { "END", "On Road", 0, 5000 })
  luaunit.assertEquals({ route[4].name, route[4].action, route[4].x, route[4].y }, { "T_END", "Diamond", 3000, 5000 })
end

function TestVehiclesRouteRoadEntry:test_an_offroad_route_has_no_on_road_point()
  local route = veaf.generateVehiclesRoute({ x = 400, y = 0, z = 1000 }, "KOBULETI", false)
  luaunit.assertEquals(#route, 3)
  for _, point in ipairs(route) do
    luaunit.assertNotEquals(point.action, "On Road")
  end
end

os.exit(luaunit.LuaUnit.run())
