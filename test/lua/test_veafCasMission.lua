--- Tests for veafCasMission.lua — constants and TRANSPORT_TYPES structure.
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
-- FIX-PLATOON-UNITS: the type tables below are hand-written, and the point of the sweep at the end
-- of this file is to check every entry against the generated DCS database. That needs the real
-- databases, not stubs.
dofile(src .. "/dcsUnits.lua")
dofile(src .. "/veafUnits.lua")
dofile(src .. "/veafCasMission.lua")

-- ---------------------------------------------------------------------------
-- TestVeafCasMissionConstants
-- ---------------------------------------------------------------------------
TestVeafCasMissionConstants = {}

function TestVeafCasMissionConstants:test_keyphrase()
  luaunit.assertEquals(veafCasMission.Keyphrase, "_cas")
end

function TestVeafCasMissionConstants:test_id()
  luaunit.assertEquals(veafCasMission.Id, "CASMISSION")
end

function TestVeafCasMissionConstants:test_secondsBetweenWatchdogChecks()
  luaunit.assertEquals(veafCasMission.SecondsBetweenWatchdogChecks, 15)
end

function TestVeafCasMissionConstants:test_secondsBetweenSmokeRequests()
  luaunit.assertEquals(veafCasMission.SecondsBetweenSmokeRequests, 180)
end

function TestVeafCasMissionConstants:test_secondsBetweenFlareRequests()
  luaunit.assertEquals(veafCasMission.SecondsBetweenFlareRequests, 120)
end

-- ---------------------------------------------------------------------------
-- TestVeafCasTransportTypes
-- ---------------------------------------------------------------------------
TestVeafCasTransportTypes = {}

function TestVeafCasTransportTypes:test_transport_types_is_table()
  luaunit.assertIsTable(veafCasMission.TRANSPORT_TYPES)
end

function TestVeafCasTransportTypes:test_transport_types_has_two_entries()
  luaunit.assertEquals(#veafCasMission.TRANSPORT_TYPES, 2)
end

function TestVeafCasTransportTypes:test_each_entry_has_modern_key()
  for _, entry in ipairs(veafCasMission.TRANSPORT_TYPES) do
    luaunit.assertNotNil(entry.MODERN)
  end
end

function TestVeafCasTransportTypes:test_each_entry_has_ww2_key()
  for _, entry in ipairs(veafCasMission.TRANSPORT_TYPES) do
    luaunit.assertNotNil(entry.WW2)
  end
end

function TestVeafCasTransportTypes:test_each_entry_has_cold_war_key()
  for _, entry in ipairs(veafCasMission.TRANSPORT_TYPES) do
    luaunit.assertNotNil(entry.COLD_WAR)
  end
end

-- ---------------------------------------------------------------------------
-- TestVeafCasMarkTextAnalysis
-- ---------------------------------------------------------------------------
TestVeafCasMarkTextAnalysis = {}

function TestVeafCasMarkTextAnalysis:test_matching_keyphrase_returns_table()
  local r = veafCasMission.markTextAnalysis("_cas")
  luaunit.assertIsTable(r)
end

function TestVeafCasMarkTextAnalysis:test_non_matching_returns_nil()
  local r = veafCasMission.markTextAnalysis("_spawn")
  luaunit.assertNil(r)
end

function TestVeafCasMarkTextAnalysis:test_cas_field_set()
  local r = veafCasMission.markTextAnalysis("_cas")
  luaunit.assertNotNil(r)
  luaunit.assertTrue(r.casmission)
end

-- ---------------------------------------------------------------------------
-- TestVeafCasMarkTextAnalysisKeywords
-- ---------------------------------------------------------------------------
TestVeafCasMarkTextAnalysisKeywords = {}

function TestVeafCasMarkTextAnalysisKeywords:test_password_keyword()
  local r = veafCasMission.markTextAnalysis("_cas, password secret")
  luaunit.assertNotNil(r)
  luaunit.assertEquals(r.password, "secret")
end

function TestVeafCasMarkTextAnalysisKeywords:test_size_keyword()
  local r = veafCasMission.markTextAnalysis("_cas, size 3")
  luaunit.assertNotNil(r)
  luaunit.assertEquals(r.size, 3)
end

function TestVeafCasMarkTextAnalysisKeywords:test_defense_keyword()
  local r = veafCasMission.markTextAnalysis("_cas, defense 2")
  luaunit.assertNotNil(r)
  luaunit.assertEquals(r.defense, 2)
end

function TestVeafCasMarkTextAnalysisKeywords:test_armor_keyword()
  local r = veafCasMission.markTextAnalysis("_cas, armor 4")
  luaunit.assertNotNil(r)
  luaunit.assertEquals(r.armor, 4)
end

function TestVeafCasMarkTextAnalysisKeywords:test_spacing_keyword()
  local r = veafCasMission.markTextAnalysis("_cas, spacing 2")
  luaunit.assertNotNil(r)
  luaunit.assertEquals(r.spacing, 2)
end

function TestVeafCasMarkTextAnalysisKeywords:test_side_blue()
  local r = veafCasMission.markTextAnalysis("_cas, side BLUE")
  luaunit.assertNotNil(r)
  luaunit.assertEquals(r.side, veafCasMission.SIDE_BLUE)
end

function TestVeafCasMarkTextAnalysisKeywords:test_side_non_blue_is_red()
  local r = veafCasMission.markTextAnalysis("_cas, side RED")
  luaunit.assertNotNil(r)
  luaunit.assertEquals(r.side, veafCasMission.SIDE_RED)
end

function TestVeafCasMarkTextAnalysisKeywords:test_disperse_with_value()
  local r = veafCasMission.markTextAnalysis("_cas, disperse 30")
  luaunit.assertNotNil(r)
  luaunit.assertEquals(r.disperseOnAttack, 30)
end

-- ---------------------------------------------------------------------------
-- TestVeafCasMarkTextAnalysisBadParameters
--
-- FIX-MARKER-PARAM-CRASHES: a parameter the pilot mistyped costs that parameter,
-- never the command. `side` was the one site VMR-019 missed here: it fixed the four
-- `string.format("%d", val)` keywords and left this one's `%s`, which raises on nil
-- just the same, with `val:upper()` on the next line waiting behind it.
-- ---------------------------------------------------------------------------
TestVeafCasMarkTextAnalysisBadParameters = {}

function TestVeafCasMarkTextAnalysisBadParameters:test_side_without_value_does_not_raise()
  local r = veafCasMission.markTextAnalysis("_cas, side")
  luaunit.assertNotNil(r)
  luaunit.assertTrue(r.casmission)
end

-- A valueless `side` must leave the field unset, not fall through to RED: executeCommand
-- then derives the side from the marker's own coalition, which is the intended path.
function TestVeafCasMarkTextAnalysisBadParameters:test_side_without_value_leaves_side_unset()
  local r = veafCasMission.markTextAnalysis("_cas, side")
  luaunit.assertNotNil(r)
  luaunit.assertNil(r.side)
end

function TestVeafCasMarkTextAnalysisBadParameters:test_size_without_value_keeps_default()
  local r = veafCasMission.markTextAnalysis("_cas, size")
  luaunit.assertNotNil(r)
  luaunit.assertEquals(r.size, 1)
end

function TestVeafCasMarkTextAnalysisBadParameters:test_size_non_numeric_keeps_default()
  local r = veafCasMission.markTextAnalysis("_cas, size banana")
  luaunit.assertNotNil(r)
  luaunit.assertEquals(r.size, 1)
end

-- ---------------------------------------------------------------------------
-- TestVeafCasCharacterisation
--
-- REFACTOR-MARKER-PARSER ticket 01: what this parser does TODAY, measured against the live
-- parser. Anything here that looks wrong is recorded rather than fixed; the ticket's inventory
-- separates the deliberate quirks from the accidental ones.
-- ---------------------------------------------------------------------------
TestVeafCasCharacterisation = {}

-- Bounds are asymmetric on purpose: size and spacing start at 1, defense and armor at 0.
function TestVeafCasCharacterisation:test_size_and_spacing_reject_zero()
  luaunit.assertEquals(veafCasMission.markTextAnalysis("_cas, size 0").size, 1)
  luaunit.assertEquals(veafCasMission.markTextAnalysis("_cas, spacing 0").spacing, 1)
end

function TestVeafCasCharacterisation:test_defense_and_armor_accept_zero()
  luaunit.assertEquals(veafCasMission.markTextAnalysis("_cas, defense 0").defense, 0)
  luaunit.assertEquals(veafCasMission.markTextAnalysis("_cas, armor 0").armor, 0)
end

-- Out of range is ignored, not clamped — the value stays at its default.
function TestVeafCasCharacterisation:test_above_the_maximum_is_ignored_not_clamped()
  luaunit.assertEquals(veafCasMission.markTextAnalysis("_cas, size 6").size, 1)
end

-- No integer requirement: a decimal inside the bounds is accepted as-is.
function TestVeafCasCharacterisation:test_a_decimal_inside_the_bounds_is_accepted()
  luaunit.assertEquals(veafCasMission.markTextAnalysis("_cas, size 2.5").size, 2.5)
end

-- The keyword loop applies every occurrence in order, so a repeated keyword ends on the last.
function TestVeafCasCharacterisation:test_a_repeated_keyword_keeps_the_last_value()
  luaunit.assertEquals(veafCasMission.markTextAnalysis("_cas, size 3, size 4").size, 4)
end

-- Any value that is not exactly "BLUE" after upper-casing means RED. Deliberate.
function TestVeafCasCharacterisation:test_side_is_case_insensitive()
  luaunit.assertEquals(veafCasMission.markTextAnalysis("_cas, side blue").side, veafCasMission.SIDE_BLUE)
end

function TestVeafCasCharacterisation:test_any_other_side_value_means_red()
  luaunit.assertEquals(veafCasMission.markTextAnalysis("_cas, side banana").side, veafCasMission.SIDE_RED)
end

-- DEFECT, recorded not fixed: only the FIRST space separates key from value, so a second
-- space becomes part of the value — and " BLUE" is not "BLUE", so a pilot who typed two
-- spaces silently gets the enemy side.
function TestVeafCasCharacterisation:test_a_double_space_before_BLUE_silently_yields_red()
  luaunit.assertEquals(veafCasMission.markTextAnalysis("_cas, side  BLUE").side, veafCasMission.SIDE_RED)
end

-- FIXED (ticket 03): `disperse` alone was written to mean "after 15 seconds"
-- (`if val ~= "" then tonumber(val) else 15 end`), but veaf.breakString returns nil for a
-- valueless keyword and never "", so the `else` was unreachable and the option stayed false.
-- The declared parameter now treats both nil and "" as "the pilot asked for the default".
function TestVeafCasCharacterisation:test_bare_disperse_means_15_seconds()
  luaunit.assertEquals(veafCasMission.markTextAnalysis("_cas, disperse").disperseOnAttack, 15)
end

function TestVeafCasCharacterisation:test_disperse_accepts_zero()
  luaunit.assertEquals(veafCasMission.markTextAnalysis("_cas, disperse 0").disperseOnAttack, 0)
end

function TestVeafCasCharacterisation:test_non_numeric_disperse_keeps_the_default()
  luaunit.assertFalse(veafCasMission.markTextAnalysis("_cas, disperse banana").disperseOnAttack)
end

-- Whitespace: veaf.trim runs before the split, so a trailing space is not a value, and a
-- missing space after the comma is fine.
function TestVeafCasCharacterisation:test_a_trailing_space_is_not_a_value()
  luaunit.assertNil(veafCasMission.markTextAnalysis("_cas, password ").password)
end

function TestVeafCasCharacterisation:test_a_comma_needs_no_following_space()
  luaunit.assertEquals(veafCasMission.markTextAnalysis("_cas,size 3").size, 3)
end

function TestVeafCasCharacterisation:test_extra_whitespace_around_the_comma_is_tolerated()
  luaunit.assertEquals(veafCasMission.markTextAnalysis("_cas ,  size 3").size, 3)
end

-- The keyphrase is searched anywhere in the text, not anchored, and case-insensitively.
function TestVeafCasCharacterisation:test_the_keyphrase_is_found_mid_sentence()
  luaunit.assertNotNil(veafCasMission.markTextAnalysis("please _cas here"))
end

function TestVeafCasCharacterisation:test_the_keyphrase_is_case_insensitive()
  luaunit.assertNotNil(veafCasMission.markTextAnalysis("_CAS"))
end

-- FEAT-SPAWN-OPTION-VALIDATION renamed this: an unknown keyword is no longer ignored, it is
-- collected so the caller can name it to the pilot and abort. What the original test proved and
-- this one still proves: the **recognised** options are untouched by the presence of a bad one.
function TestVeafCasCharacterisation:test_an_unknown_keyword_is_collected_not_ignored()
  local r = veafCasMission.markTextAnalysis("_cas, banana 3")
  luaunit.assertNotNil(r)
  luaunit.assertEquals(r.size, 1)
  luaunit.assertEquals(r.unknownParameters[1].key, "banana")
  luaunit.assertEquals(#r.unknownParameters, 1)
end

function TestVeafCasCharacterisation:test_empty_text_returns_nil()
  luaunit.assertNil(veafCasMission.markTextAnalysis(""))
end

-- SECREV-007: generateAirDefenseGroup must return nil (not dereference a nil
-- group) when the underlying group definition cannot be found.
TestVeafCasMissionAirDefense = {}

function TestVeafCasMissionAirDefense:test_returns_nil_when_group_not_found()
  local savedVeafUnits = veafUnits
  veafUnits = {
    findGroup = function()
      return nil
    end,
  }
  local result = veafCasMission.generateAirDefenseGroup("AD-1", 1, veafCasMission.SIDE_RED)
  veafUnits = savedVeafUnits
  luaunit.assertNil(result)
end

-------------------------------------------------------------------------------------------------
-- SECREV-2 / VMR-019 — a valueless numeric keyword must not take the handler down
--
-- `_cas, size` (no value) reached `string.format("Keyword size = %d", nil)` and then
-- `tonumber(nil) <= 5`. Either one raises, and the marker handler dies with it -- so a typo
-- silently killed the command instead of ignoring one parameter.
-------------------------------------------------------------------------------------------------

TestVeafCasMissionNumericKeywords = {}

function TestVeafCasMissionNumericKeywords:_analyse(text)
  return veafCasMission.markTextAnalysis(text)
end

function TestVeafCasMissionNumericKeywords:test_valueless_size_does_not_crash()
  local ok, result = pcall(function()
    return self:_analyse("_cas, size")
  end)
  luaunit.assertTrue(ok, "a valueless size keyword must not raise")
  luaunit.assertNotNil(result)
end

function TestVeafCasMissionNumericKeywords:test_valueless_defense_does_not_crash()
  local ok = pcall(function()
    return self:_analyse("_cas, defense")
  end)
  luaunit.assertTrue(ok)
end

function TestVeafCasMissionNumericKeywords:test_valueless_armor_does_not_crash()
  local ok = pcall(function()
    return self:_analyse("_cas, armor")
  end)
  luaunit.assertTrue(ok)
end

function TestVeafCasMissionNumericKeywords:test_valueless_spacing_does_not_crash()
  local ok = pcall(function()
    return self:_analyse("_cas, spacing")
  end)
  luaunit.assertTrue(ok)
end

function TestVeafCasMissionNumericKeywords:test_garbage_size_does_not_crash()
  local ok = pcall(function()
    return self:_analyse("_cas, size banana")
  end)
  luaunit.assertTrue(ok)
end

function TestVeafCasMissionNumericKeywords:test_a_valid_size_is_still_honoured()
  -- Guard: the crash fix must not stop the parameter working.
  local result = self:_analyse("_cas, size 3")
  luaunit.assertEquals(result.size, 3)
end

function TestVeafCasMissionNumericKeywords:test_out_of_range_size_is_still_ignored()
  -- Behaviour deliberately preserved: an out-of-range value is ignored, not clamped.
  local result = self:_analyse("_cas, size 9")
  luaunit.assertNotEquals(result.size, 9)
end

-- ============================================================================
-- FIX-PLATOON-UNITS — every hand-written type must exist in the generated database
--
-- #296: the Currenthill units live in `dcsUnits`, kept fresh by `update-dcs-data`, while a platoon
-- composition is a hand-written table here. So the data pipeline gains units and the spawner never sees
-- them — and, worse, an entry can rot without anyone noticing: a type DCS renames or drops simply stops
-- spawning, silently, because `veafUnits.findUnit` logs and returns nil.
--
-- This sweep is **enumerated, not sampled**: every entry of every table, so a typo cannot hide behind
-- the ones that happen to be checked. It is the part of this lot that stops the problem recurring —
-- adding units fixes today, this fails the build tomorrow.
-- ============================================================================
TestVeafCasMissionTypesExist = {}

local TYPE_TABLES = {
  TRANSPORT_TYPES = veafCasMission.TRANSPORT_TYPES,
  ARMOR_TYPES = veafCasMission.ARMOR_TYPES,
  INFANTRY_TYPES = veafCasMission.INFANTRY_TYPES,
  INFANTRY_IFV_TYPES = veafCasMission.INFANTRY_IFV_TYPES,
}

--- Walk a nested table of type-name lists, calling `visit(typeName, path)` on every string leaf.
local function walkTypes(node, path, visit)
  if type(node) == "string" then
    visit(node, path)
    return
  end
  if type(node) ~= "table" then
    return
  end
  for key, child in pairs(node) do
    walkTypes(child, path .. "[" .. tostring(key) .. "]", visit)
  end
end

function TestVeafCasMissionTypesExist:test_every_type_in_every_table_is_known_to_the_database()
  local missing = {}
  local checked = 0
  for tableName, tbl in pairs(TYPE_TABLES) do
    walkTypes(tbl, tableName, function(typeName, path)
      checked = checked + 1
      if not veafUnits.findDcsUnit(typeName) then
        table.insert(missing, path .. " = " .. typeName)
      end
    end)
  end
  luaunit.assertTrue(checked > 100, "the sweep found only " .. checked .. " types; it is not reaching the tables")
  luaunit.assertEquals(missing, {}, "types no unit database knows:\n  " .. table.concat(missing, "\n  "))
end

-- FIX-OPEN-TRAINING-NORMANDY-FINDINGS ticket 04: the WW2 tables of the infantry and the IFV were the modern ones (a
-- `Soldier M4 GRG`, a `M-2 Bradley` in front of a Tiger), and the sweep above only asks whether a type EXISTS, so it
-- let them through. A WW2 entry must now be a type of the era: this list is the allow-list, and it is short on purpose,
-- so a unit added to a WW2 table has to be named here by someone who knows it flew before 1946.
local WW2_ALLOWED = {
  -- trucks and cars
  "Blitz_36-6700A",
  "Horch_901_typ_40_kfz_21",
  "Kubelwagen_82",
  "Sd_Kfz_7",
  "Sd_Kfz_2",
  "Bedford_MWD",
  "CCKW_353",
  "Willys_MB",
  -- armour, half-tracks, armoured cars
  "Sd_Kfz_251",
  "Sd_Kfz_234_2_Puma",
  "Elefant_SdKfz_184",
  "Pz_IV_H",
  "Tiger_I",
  "Tiger_II_H",
  "Stug_III",
  "Stug_IV",
  "JagdPz_IV",
  "Jagdpanther_G1",
  "Pz_V_Panther_G",
  "M30_CC",
  "M10_GMC",
  "Centaur_IV",
  "Churchill_VII",
  "Cromwell_IV",
  "M4_Sherman",
  "M4A4_Sherman_FF",
  "M2A1_halftrack",
  "M8_Greyhound",
  "Daimler_AC",
  -- infantry
  "soldier_wwii_us",
  "soldier_wwii_br_01",
  "soldier_mauser98",
}

function TestVeafCasMissionTypesExist:test_every_ww2_entry_is_a_type_of_the_era()
  local allowed = {}
  for _, typeName in ipairs(WW2_ALLOWED) do
    allowed[typeName] = true
  end
  local anachronisms = {}
  local checked = 0
  for tableName, tbl in pairs(TYPE_TABLES) do
    for side, byEra in pairs(tbl) do
      walkTypes(byEra[veaf.ERA.WW2], tableName .. "[" .. tostring(side) .. "][WW2]", function(typeName, path)
        checked = checked + 1
        local unit = veafUnits.findDcsUnit(typeName)
        if not (unit and allowed[unit.type]) then
          table.insert(anachronisms, path .. " = " .. typeName)
        end
      end)
    end
  end
  table.sort(anachronisms)
  luaunit.assertTrue(checked > 40, "the sweep found only " .. checked .. " WW2 entries; it is not reaching the tables")
  luaunit.assertEquals(anachronisms, {}, "WW2 entries that are not types of the era:\n  " .. table.concat(anachronisms, "\n  "))
end

-- The units #296 asked for, named rather than assumed present: this is what the lot promised.
function TestVeafCasMissionTypesExist:test_the_units_296_asked_for_can_be_spawned()
  local wanted = { "CHAP_T84OplotM", "CHAP_T90M", "CHAP_BMPT" }
  for _, typeName in ipairs(wanted) do
    luaunit.assertNotNil(veafUnits.findDcsUnit(typeName), typeName .. " must exist in the database")
    local found = false
    walkTypes(veafCasMission.ARMOR_TYPES, "ARMOR_TYPES", function(candidate)
      if candidate == typeName then
        found = true
      end
    end)
    luaunit.assertTrue(found, typeName .. " must appear in an armour tier, or it can never be spawned")
  end
end

--- Is this node a flat list of type names, rather than a table of tiers?
---
--- The two shapes coexist on purpose: `INFANTRY_TYPES` is side → era → names, while the other three are
--- side → era → tier → names. Telling them apart matters more than it looks — a traversal that assumed
--- tiers everywhere did **not** raise on the flat one (Lua's `#` on a string is its length, so
--- `#"Soldier RPG" > 0` is happily true) and quietly asserted nothing at all about infantry.
local function isFlatTypeList(node)
  if type(node) ~= "table" or #node == 0 then
    return false
  end
  for _, value in ipairs(node) do
    if type(value) ~= "string" then
      return false
    end
  end
  return true
end

-- A tier is drawn from at random, so an empty one above tier 0 would spawn nothing at all. The flat
-- shape has the same requirement without the tier: an empty list spawns nothing either.
function TestVeafCasMissionTypesExist:test_no_list_a_spawn_draws_from_is_empty()
  local checkedTiers, checkedFlat = 0, 0
  for tableName, tbl in pairs(TYPE_TABLES) do
    for side, byEra in pairs(tbl) do
      for era, node in pairs(byEra) do
        local where = string.format("%s[%s][%s]", tableName, tostring(side), tostring(era))
        if isFlatTypeList(node) then
          checkedFlat = checkedFlat + 1
          luaunit.assertTrue(#node > 0, where .. " is empty: it would spawn nothing")
        else
          for tier, types in pairs(node) do
            if type(tier) == "number" and tier > 0 then
              checkedTiers = checkedTiers + 1
              luaunit.assertEquals(type(types), "table", string.format("%s[%d] is not a list of types", where, tier))
              luaunit.assertTrue(#types > 0, string.format("%s[%d] is empty: it would spawn nothing", where, tier))
            end
          end
        end
      end
    end
  end
  -- Both shapes must actually have been visited, or this test passes by never looking. Which is what it
  -- used to do for the flat one.
  luaunit.assertTrue(checkedTiers > 20, "only " .. checkedTiers .. " tiers visited")
  luaunit.assertTrue(checkedFlat >= 6, "only " .. checkedFlat .. " flat lists visited; INFANTRY_TYPES has 6")
end

-- The guard in `veafUnits.findDcsUnit` exists because DCS ships two units whose display name has a
-- trailing space. If a regeneration ever cleaned them up, that guard would become dead code rather than
-- wrong — better to be told than to keep carrying it for no reason.
function TestVeafCasMissionTypesExist:test_the_database_still_has_the_padded_names_the_lookup_guards()
  local padded = {}
  for _, u in pairs(dcsUnits.DcsUnitsDatabase) do
    if type(u) == "table" and type(u.name) == "string" and u.name ~= veaf.trim(u.name) then
      table.insert(padded, u.type)
    end
  end
  luaunit.assertTrue(#padded > 0, "no padded name left in the database; the trim in findDcsUnit can go")
end

-- ============================================================================
-- FIX-UNGUARDED-DCS-LOOKUPS — the CAS mission that crashed on its own spawn
--
-- `generateCasMission` submitted the target group and then wrote
--
--     local controller = Group.getByName(veafCasMission.casGroupName):getController()
--
-- with the return of `veaf.addGroup` right above it **discarded** — yet that function answers `false`
-- on an unknown country or an empty unit list, which is precisely when the lookup below it comes back
-- empty. Two ways to reach the same nil, neither checked.
--
-- The mocks reproduce it exactly as DCS does: `coalition.addGroup` does not put anything into the
-- registry `Group.getByName` reads, so a group that was just submitted is not found — the same
-- situation that forced #872's tests to register their clone by hand.
-- ============================================================================
TestVeafCasMissionUnfoundGroup = {}

function TestVeafCasMissionUnfoundGroup:setUp()
  dcs_mocks.reset()
  veafCasMission.groupAliveCheckTaskID = "none"
  self._logger = veaf.loggers.get(veafCasMission.Id)
  self._originalWarn = self._logger.warn
  self.warned = {}
  local warned = self.warned
  self._logger.warn = function(_, text, ...)
    table.insert(warned, tostring(text))
  end
  -- Everything past the lookup belongs to other modules, absent from this suite's minimal load. If the
  -- guard ever stops stopping, these stubs are what turns that into a plain failure rather than a
  -- confusing "attempt to index a nil value" three modules away.
  self._reached = false
  local test = self
  veafSpawn = veafSpawn or {}
  self._savedSpawnAfac = veafSpawn.spawnAFAC
  veafSpawn.spawnAFAC = function()
    test._reached = true
    return nil
  end
end

function TestVeafCasMissionUnfoundGroup:tearDown()
  self._logger.warn = self._originalWarn
  veafSpawn.spawnAFAC = self._savedSpawnAfac
  veafCasMission.groupAliveCheckTaskID = "none"
  dcs_mocks.reset()
end

--- Run a CAS mission generation over a spot the mocks accept, red side, smallest size.
function TestVeafCasMissionUnfoundGroup:_generate()
  return pcall(veafCasMission.generateCasMission, { x = 0, y = 0, z = 0 }, 1, 1, 1, 100, false, coalition.side.RED)
end

-- The defect itself: without the guard this raises on `:getController()`.
function TestVeafCasMissionUnfoundGroup:test_a_group_dcs_does_not_answer_for_does_not_raise()
  local ok, err = self:_generate()
  luaunit.assertTrue(ok, string.format("generateCasMission raised when DCS did not answer for the group: %s", tostring(err)))
end

-- And it stops there. Everything after that line — the AFAC, the radio menus, the watchdog — is built
-- around a group that does not exist, so carrying on would only move the crash.
function TestVeafCasMissionUnfoundGroup:test_nothing_is_built_around_a_group_that_is_not_there()
  self:_generate()
  luaunit.assertFalse(self._reached, "the mission must stop at the failed lookup, not spawn an AFAC for it")
end

function TestVeafCasMissionUnfoundGroup:test_the_warning_names_the_group()
  self:_generate()
  local named = false
  for _, warning in ipairs(self.warned) do
    if warning:find(veafCasMission.casGroupName, 1, true) then
      named = true
    end
  end
  luaunit.assertTrue(named, "the warning must name the CAS group that could not be created")
end

-- The other half of the same defect: `veaf.addGroup` refusing the group outright. Its return was
-- discarded, so the code walked straight into the lookup that could not possibly succeed.
function TestVeafCasMissionUnfoundGroup:test_a_refused_spawn_stops_the_mission_too()
  local saved = veaf.addGroup
  veaf.addGroup = function()
    return false
  end
  local ok = self:_generate()
  veaf.addGroup = saved
  luaunit.assertTrue(ok, "a refused spawn must not raise")
  luaunit.assertFalse(self._reached, "a refused spawn must not go on to build the rest of the mission")
end

-- The group name follows the side on every generation. A blue CAS used to switch it to
-- `BlueCasGroupName` for good, and every later red group was named « Blue CAS Group »
-- (FIX-DEMO-RECETTE-FINDINGS 03).
function TestVeafCasMissionUnfoundGroup:test_a_red_cas_after_a_blue_one_is_named_red()
  pcall(veafCasMission.generateCasMission, { x = 0, y = 0, z = 0 }, 1, 1, 1, 100, false, coalition.side.BLUE)
  luaunit.assertEquals(veafCasMission.casGroupName, veafCasMission.BlueCasGroupName)
  veafCasMission.groupAliveCheckTaskID = "none"
  self:_generate()
  local name = veafCasMission.casGroupName
  veafCasMission.casGroupName = veafCasMission.RedCasGroupName
  luaunit.assertEquals(name, veafCasMission.RedCasGroupName)
end

-- ============================================================================
-- FIX-UNGUARDED-DCS-LOOKUPS — the target report and the missing bullseye
--
-- `reportTargetInformation` read the coalition's bullseye out of the mission and handed it to
-- `veaf.makeVec3`, which indexes `vec.z` on its first line. `veaf.getBullseye` answers nil for a side
-- the mission declares no bullseye for, so the report raised there — one line *before* the
-- `---@diagnostic disable-next-line: need-check-nil` that was silencing the linter about it.
--
-- The mocks define no `env.mission`, so the bullseye is absent here exactly as it would be in such a
-- mission. The other three lines of the report — lat/lon, DMS, MGRS — need no bullseye, and the fix is
-- that only the bullseye line is dropped.
-- ============================================================================
TestVeafCasMissionReportWithoutBullseye = {}

local REPORTED_GROUP = "CAS-REPORT-GROUP"

function TestVeafCasMissionReportWithoutBullseye:setUp()
  dcs_mocks.reset()
  self._savedGroupName = veafCasMission.casGroupName
  veafCasMission.casGroupName = REPORTED_GROUP
  veafCasMission.afacName = nil
  -- a CAS mission is running: its watchdog is scheduled
  self._savedWatchdog = veafCasMission.groupAliveCheckTaskID
  veafCasMission.groupAliveCheckTaskID = 1

  dcs_mocks.addUnit(REPORTED_GROUP .. "-1", {
    getPosition = function()
      return { p = { x = 1000, y = 0, z = 2000 } }
    end,
    -- `countInfantryAndVehicles`, the first thing the report does, asks every unit its type.
    getTypeName = function()
      return "BTR-80"
    end,
  })
  dcs_mocks.addGroup(REPORTED_GROUP, {
    getUnits = function()
      return { Unit.getByName(REPORTED_GROUP .. "-1") }
    end,
  })

  -- veafWeatherData belongs to a module this suite does not load; the report appends its string at the
  -- end, well past the line under test.
  self._hadWeather = veafWeatherData ~= nil
  self._savedWeather = veafWeatherData
  veafWeatherData = {
    getWeatherString = function()
      return "WEATHER: test"
    end,
  }

  self.messages = {}
  local messages = self.messages
  self._savedOutForGroup = veaf.outTextForGroup
  veaf.outTextForGroup = function(_, text, _)
    table.insert(messages, tostring(text))
  end
end

function TestVeafCasMissionReportWithoutBullseye:tearDown()
  veaf.outTextForGroup = self._savedOutForGroup
  veafWeatherData = self._savedWeather
  veafCasMission.casGroupName = self._savedGroupName
  veafCasMission.groupAliveCheckTaskID = self._savedWatchdog
  dcs_mocks.reset()
end

-- The defect itself: without the guard this raises inside `veaf.makeVec3`.
function TestVeafCasMissionReportWithoutBullseye:test_the_report_does_not_raise()
  local ok, err = pcall(veafCasMission.reportTargetInformation, REPORTED_GROUP .. "-1")
  luaunit.assertTrue(ok, string.format("reportTargetInformation raised with no bullseye declared: %s", tostring(err)))
end

-- The pilot still gets his report: only the bullseye line is gone.
function TestVeafCasMissionReportWithoutBullseye:test_the_pilot_still_gets_the_rest_of_the_report()
  veafCasMission.reportTargetInformation(REPORTED_GROUP .. "-1")
  luaunit.assertEquals(#self.messages, 1, "the report must still be sent")
  luaunit.assertNotNil(self.messages[1]:find("mgrs", 1, true), "the MGRS line must survive the missing bullseye")
  luaunit.assertNil(self.messages[1]:find("bullseye_value", 1, true), "the bullseye line has nothing to say and is dropped")
end

-- ============================================================================
-- FIX-SCRATCH-MISSION-FINDINGS 12 — the air-defense levels and the section escorts follow the era
-- ============================================================================
TestVeafCasMissionAirDefenseEra = {}

-- the 1980 reference of the COLD_WAR armor tables; service dates are estimates, not sourced
local AFTER_1980 = {
  ["M1097 Avenger"] = true,
  ["M6 Linebacker"] = true,
  ["Tor 9A331"] = true,
  ["2S6 Tunguska"] = true,
  ["CHAP_TorM2"] = true,
  ["CHAP_PantsirS1"] = true,
  ["HQ-7_LN_EO"] = true,
  ["HQ-7_LN_SP"] = true,
  ["SA-18 Igla-S comm"] = true,
  ["SA-18 Igla-S manpad"] = true,
}

function TestVeafCasMissionAirDefenseEra:setUp()
  self.era, self.ww2, self.random, self.findGroup = veaf.config.era, veaf.config.ww2, math.random, veafUnits.findGroup
  self.asked = {}
  local this = self
  veafUnits.findGroup = function(name)
    table.insert(this.asked, name)
    if name == "generateAirDefenseGroup-BLUE-3" or name == "generateAirDefenseGroup-BLUE-COLD_WAR-3" then
      return { units = {}, name = name }
    end
    return nil
  end
end

function TestVeafCasMissionAirDefenseEra:tearDown()
  veaf.config.era, veaf.config.ww2, math.random, veafUnits.findGroup = self.era, self.ww2, self.random, self.findGroup
end

-- the ±1 roll lands on the level asked for with a dice between 21 and 80
local function noRoll(a, b)
  if a == 100 and b == nil then
    return 50
  end
  return b or a
end

function TestVeafCasMissionAirDefenseEra:test_the_era_variant_is_used_when_there_is_one()
  veaf.config.era = veaf.ERA.COLD_WAR
  math.random = noRoll
  local group = veafCasMission.generateAirDefenseGroup("AD", 3, veafCasMission.SIDE_BLUE)
  luaunit.assertEquals(group.name, "generateAirDefenseGroup-BLUE-COLD_WAR-3")
end

function TestVeafCasMissionAirDefenseEra:test_the_generic_level_is_used_when_the_era_has_no_variant()
  veaf.config.era = veaf.ERA.MODERN
  math.random = noRoll
  local group = veafCasMission.generateAirDefenseGroup("AD", 3, veafCasMission.SIDE_BLUE)
  luaunit.assertEquals(group.name, "generateAirDefenseGroup-BLUE-3")
  luaunit.assertEquals(self.asked, { "generateAirDefenseGroup-BLUE-MODERN-3", "generateAirDefenseGroup-BLUE-3" })
end

-- The escorts are written in Lua, not in veaf-units.yaml, so their sweep lives here: every level the
-- roll can reach (0-6), both sides, vehicles and manpads.
function TestVeafCasMissionAirDefenseEra:test_a_cold_war_escort_places_nothing_from_after_1980()
  veaf.config.era = veaf.ERA.COLD_WAR
  local found = {}
  for _, side in ipairs({ veafCasMission.SIDE_BLUE, veafCasMission.SIDE_RED }) do
    for _, dice in ipairs({ 10, 50, 90 }) do
      math.random = function(a, b)
        if a == 100 and b == nil then
          return dice
        end
        return b or a
      end
      for defense = 0, 5 do
        local groups = {
          veafCasMission.generateArmorPlatoon("A", defense, 3, side, 4),
          veafCasMission.generateInfantryGroup("I", defense, 3, side, 4),
        }
        for _, group in ipairs(groups) do
          for _, unit in ipairs(group.units) do
            if AFTER_1980[unit[1]] then
              found[unit[1]] = true
            end
          end
        end
      end
    end
  end
  luaunit.assertEquals(found, {})
end

-- `veaf.config.ww2` is what the escorts tested, and v6 never sets it: a WW2 mission got modern escorts.
function TestVeafCasMissionAirDefenseEra:test_a_ww2_mission_gets_no_modern_escort()
  veaf.config.era = veaf.ERA.WW2
  veaf.config.ww2 = nil
  math.random = noRoll
  local group = veafCasMission.generateArmorPlatoon("A", 5, 3, veafCasMission.SIDE_RED, 4)
  for _, unit in ipairs(group.units) do
    luaunit.assertNil(AFTER_1980[unit[1]], unit[1])
    luaunit.assertNotEquals(unit[1], "Osa 9A33 ln")
  end
end

TestVeafCasMissionLongRange = {}

function TestVeafCasMissionLongRange:setUp()
  self.era, self.random, self.findGroup = veaf.config.era, math.random, veafUnits.findGroup
  self.asked = {}
  local this = self
  veafUnits.findGroup = function(name)
    table.insert(this.asked, name)
    return { units = {}, name = name }
  end
end

function TestVeafCasMissionLongRange:tearDown()
  veaf.config.era, math.random, veafUnits.findGroup = self.era, self.random, self.findGroup
end

local function drawnFor(self, era, side)
  veaf.config.era = era
  local drawn = {}
  for pick = 1, 2 do
    math.random = function(a, b)
      return math.min(pick, b or a)
    end
    local group = veafCasMission.generateLongRangeAirDefenseGroup("LR", side)
    drawn[group.name] = true
    luaunit.assertEquals(group.groupName, "LR")
  end
  return drawn
end

function TestVeafCasMissionLongRange:test_red_cold_war_draws_sa2_or_sa5_never_sa10()
  luaunit.assertEquals(drawnFor(self, veaf.ERA.COLD_WAR, veafCasMission.SIDE_RED), { sa2 = true, sa5 = true })
end

function TestVeafCasMissionLongRange:test_red_modern_draws_sa10_or_sa5()
  luaunit.assertEquals(drawnFor(self, veaf.ERA.MODERN, veafCasMission.SIDE_RED), { sa10 = true, sa5 = true })
end

-- nothing longer than the Hawk before the Patriot (1984), and DCS has no Nike Hercules
function TestVeafCasMissionLongRange:test_blue_cold_war_draws_the_hawk()
  luaunit.assertEquals(drawnFor(self, veaf.ERA.COLD_WAR, veafCasMission.SIDE_BLUE), { hawk = true })
end

function TestVeafCasMissionLongRange:test_blue_modern_draws_the_patriot()
  luaunit.assertEquals(drawnFor(self, veaf.ERA.MODERN, veafCasMission.SIDE_BLUE), { patriot = true })
end

function TestVeafCasMissionLongRange:test_ww2_places_the_heaviest_flak_unrolled()
  luaunit.assertEquals(drawnFor(self, veaf.ERA.WW2, veafCasMission.SIDE_RED), { ["generateAirDefenseGroup-RED-WW2-5"] = true })
end

-- the Hawk template carries an Avenger (1989): a COLD_WAR battery gets a Vulcan instead
function TestVeafCasMissionLongRange:test_a_cold_war_battery_swaps_its_point_defense()
  veaf.config.era = veaf.ERA.COLD_WAR
  veafUnits.findGroup = function(name)
    return { name = name, units = { { typeName = "Hawk ln" }, { typeName = "M1097 Avenger" } } }
  end
  local group = veafCasMission.generateLongRangeAirDefenseGroup("LR", veafCasMission.SIDE_BLUE)
  luaunit.assertEquals(group.units[1].typeName, "Hawk ln")
  luaunit.assertEquals(group.units[2].typeName, "Vulcan")
end

-- like generateAirDefenseGroup: any side that is not red is blue, and an unknown era is MODERN
function TestVeafCasMissionLongRange:test_a_neutral_side_or_an_unknown_era_still_draws_a_battery()
  luaunit.assertEquals(drawnFor(self, veaf.ERA.MODERN, coalition.side.NEUTRAL), { patriot = true })
  luaunit.assertEquals(drawnFor(self, nil, veafCasMission.SIDE_RED), { sa10 = true, sa5 = true })
end

function TestVeafCasMissionLongRange:test_a_missing_template_returns_nil()
  veafUnits.findGroup = function()
    return nil
  end
  luaunit.assertNil(veafCasMission.generateLongRangeAirDefenseGroup("LR", veafCasMission.SIDE_RED))
end

-- ---------------------------------------------------------------------------
-- What a CAS marker spawned (FEAT-SPAWN-OWNERSHIP-DESPAWN): the target and its AFAC, collected so that
-- the pilot who asked can remove them.
-- ---------------------------------------------------------------------------
TestVeafCasSpawnedGroups = {}

function TestVeafCasSpawnedGroups:setUp()
  self.saved = { generate = veafCasMission.generateCasMission, task = veafCasMission.groupAliveCheckTaskID }
  veafCasMission.groupAliveCheckTaskID = "none"
  veafCasMission.generateCasMission = function()
    if veafCasMission.groupAliveCheckTaskID ~= "none" then
      return
    end
    veafCasMission.casGroupName = "Blue CAS"
    veafCasMission.afacName = "Blue AFAC"
    veafCasMission.groupAliveCheckTaskID = 1
  end
end

function TestVeafCasSpawnedGroups:tearDown()
  veafCasMission.generateCasMission = self.saved.generate
  veafCasMission.groupAliveCheckTaskID = self.saved.task
end

function TestVeafCasSpawnedGroups:test_a_started_mission_hands_over_its_groups()
  local groups = {}

  veafCasMission.executeCommand({ x = 0, y = 0, z = 0 }, "_cas", coalition.side.RED, nil, true, groups)

  luaunit.assertEquals(groups, { "Blue CAS", "Blue AFAC" })
end

function TestVeafCasSpawnedGroups:test_a_refused_mission_hands_over_nothing()
  veafCasMission.groupAliveCheckTaskID = 1
  local groups = {}

  veafCasMission.executeCommand({ x = 0, y = 0, z = 0 }, "_cas", coalition.side.RED, nil, true, groups)

  luaunit.assertEquals(groups, {}, "the mission already running is not this marker's")
end

--- FIX-DOC-REVIEW-6-44-LUA ticket 07: `country` was read from the options but never parsed, so `_cas, country X`
--- was refused as an unknown parameter; it now picks the targets' side and country.
function TestVeafCasSpawnedGroups:test_a_country_gives_the_targets_side_and_country()
  local asked = nil
  veafCasMission.generateCasMission = function(_, _, _, _, _, _, side, country)
    asked = { side = side, country = country }
  end
  veafCasMission.executeCommand({ x = 0, y = 0, z = 0 }, "_cas, country russia", coalition.side.BLUE, nil, true, {})
  luaunit.assertEquals(asked, { side = coalition.side.RED, country = "RUSSIA" })
end

--- #1572: DCS takes a group's coalition from its country, so `side red, country usa` spawned blue targets.
function TestVeafCasSpawnedGroups:test_a_written_side_wins_over_a_country_of_the_other_side()
  local asked = nil
  veafCasMission.generateCasMission = function(_, _, _, _, _, _, side, country)
    asked = { side = side, country = country }
  end
  veafCasMission.executeCommand({ x = 0, y = 0, z = 0 }, "_cas, side red, country usa", coalition.side.BLUE, nil, true, {})
  luaunit.assertEquals(asked.side, coalition.side.RED)
  luaunit.assertEquals(veaf.getCoalitionForCountry(asked.country, true), coalition.side.RED)
end

function TestVeafCasSpawnedGroups:test_a_country_of_the_written_side_is_kept()
  local asked = nil
  veafCasMission.generateCasMission = function(_, _, _, _, _, _, side, country)
    asked = { side = side, country = country }
  end
  veafCasMission.executeCommand({ x = 0, y = 0, z = 0 }, "_cas, side red, country russia", coalition.side.BLUE, nil, true, {})
  luaunit.assertEquals(asked, { side = coalition.side.RED, country = "RUSSIA" })
end

-- FEAT-CAMPAIGN-AIR-DEFENCE-VARIETY 02: the medium-range batteries a zone's `medium_range_sam` draws, by side and era
TestVeafCasMissionMediumRange = {}

function TestVeafCasMissionMediumRange:setUp()
  self.era, self.random, self.findGroup = veaf.config.era, math.random, veafUnits.findGroup
  veafUnits.findGroup = function(name)
    return { units = { { typeName = "M1097 Avenger" } }, name = name }
  end
end

function TestVeafCasMissionMediumRange:tearDown()
  veaf.config.era, math.random, veafUnits.findGroup = self.era, self.random, self.findGroup
end

local function mediumDrawnFor(era, side)
  veaf.config.era = era
  local drawn = {}
  for pick = 1, 3 do
    math.random = function(a, b)
      return math.min(pick, b or a)
    end
    local group = veafCasMission.generateMediumRangeAirDefenseGroup("MR", side)
    drawn[group.name] = true
    luaunit.assertEquals(group.groupName, "MR")
  end
  return drawn
end

function TestVeafCasMissionMediumRange:test_red_modern_draws_an_sa11_an_sa6_or_an_sa3()
  luaunit.assertEquals(mediumDrawnFor(veaf.ERA.MODERN, veafCasMission.SIDE_RED), { sa11 = true, sa6 = true, sa3 = true })
end

function TestVeafCasMissionMediumRange:test_red_cold_war_draws_an_sa6_or_an_sa3()
  luaunit.assertEquals(mediumDrawnFor(veaf.ERA.COLD_WAR, veafCasMission.SIDE_RED), { sa6 = true, sa3 = true })
end

function TestVeafCasMissionMediumRange:test_blue_draws_a_hawk_or_a_nasams_and_the_hawk_alone_in_the_cold_war()
  luaunit.assertEquals(mediumDrawnFor(veaf.ERA.MODERN, veafCasMission.SIDE_BLUE), { hawk = true, nasams = true })
  luaunit.assertEquals(mediumDrawnFor(veaf.ERA.COLD_WAR, veafCasMission.SIDE_BLUE), { hawk = true })
end

function TestVeafCasMissionMediumRange:test_ww2_places_flak_and_an_unknown_era_is_modern()
  luaunit.assertEquals(mediumDrawnFor(veaf.ERA.WW2, veafCasMission.SIDE_RED), { ["generateAirDefenseGroup-RED-WW2-4"] = true })
  luaunit.assertEquals(mediumDrawnFor(nil, veafCasMission.SIDE_RED), { sa11 = true, sa6 = true, sa3 = true })
end

function TestVeafCasMissionMediumRange:test_a_cold_war_battery_swaps_its_point_defense()
  veaf.config.era = veaf.ERA.COLD_WAR
  local group = veafCasMission.generateMediumRangeAirDefenseGroup("MR", veafCasMission.SIDE_BLUE)
  luaunit.assertEquals(group.units[1].typeName, "Vulcan")
end

-- the aliases are looked up at run time: one the spawn data does not have would spawn nothing, silently
function TestVeafCasMissionMediumRange:test_every_battery_named_exists_in_the_spawn_data()
  local units, groups = veafUnits.UnitsDatabase, veafUnits.GroupsDatabase
  veafUnits.findGroup = self.findGroup
  dofile(_base .. "/fixtures/veaf-spawn-data.lua")
  local missing = {}
  for _, byEra in pairs(veafCasMission.MEDIUM_RANGE_AIR_DEFENSE_GROUPS) do
    for _, aliases in pairs(byEra) do
      for _, alias in ipairs(aliases) do
        local group = veafUnits.findGroup(alias)
        if not group or #group.units == 0 then
          table.insert(missing, alias)
        end
      end
    end
  end
  veafUnits.UnitsDatabase, veafUnits.GroupsDatabase = units, groups
  luaunit.assertEquals(missing, {})
end

function TestVeafCasMissionMediumRange:test_a_missing_template_returns_nil()
  veafUnits.findGroup = function()
    return nil
  end
  luaunit.assertNil(veafCasMission.generateMediumRangeAirDefenseGroup("MR", veafCasMission.SIDE_RED))
end

-- FEAT-CAMPAIGN-AIR-DEFENCE-VARIETY 01: the Tor M2 and the Pantsir S1 of the Currenthill pack, drawn in a MODERN mission
-- in place of a Tor M1 or a Tunguska, one unit at a time, and never in another era.
TestVeafCasMissionNewerShortRange = {}

function TestVeafCasMissionNewerShortRange:setUp()
  self.era, self.random, self.findGroup = veaf.config.era, math.random, veafUnits.findGroup
  veafUnits.findGroup = function(name)
    if name == "generateAirDefenseGroup-RED-5" then
      return { name = name, units = { { typeName = "Tor 9A331" }, { typeName = "2S6 Tunguska" }, { typeName = "Strela-10M3" } } }
    end
    return nil
  end
end

function TestVeafCasMissionNewerShortRange:tearDown()
  veaf.config.era, math.random, veafUnits.findGroup = self.era, self.random, self.findGroup
end

--- math.random answering `pick` for every draw among `n` (capped at n), and 50 to the ±1 roll of the level.
local function always(pick)
  return function(a, b)
    if a == 100 and b == nil then
      return 50
    end
    return math.min(pick, b or a)
  end
end

local function typesOf(group, field)
  local types = {}
  for _, unit in ipairs(group.units) do
    table.insert(types, unit[field])
  end
  return types
end

function TestVeafCasMissionNewerShortRange:test_every_newer_type_is_known_to_the_database()
  local checked = 0
  for _, byType in pairs(veafCasMission.AIR_DEFENSE_TYPES_DRAWN_BY_ERA) do
    for older, choices in pairs(byType) do
      luaunit.assertNotNil(veafUnits.findDcsUnit(older), older)
      for _, typeName in ipairs(choices) do
        checked = checked + 1
        luaunit.assertNotNil(veafUnits.findDcsUnit(typeName), typeName)
      end
    end
  end
  luaunit.assertTrue(checked >= 4)
end

function TestVeafCasMissionNewerShortRange:test_a_modern_level_can_draw_the_tor_m2_and_the_pantsir()
  veaf.config.era = veaf.ERA.MODERN
  math.random = always(2)
  local group = veafCasMission.generateAirDefenseGroup("AD", 5, veafCasMission.SIDE_RED)
  luaunit.assertEquals(typesOf(group, "typeName"), { "CHAP_TorM2", "CHAP_PantsirS1", "Strela-10M3" })
end

function TestVeafCasMissionNewerShortRange:test_a_modern_level_can_keep_the_older_ones()
  veaf.config.era = veaf.ERA.MODERN
  math.random = always(1)
  local group = veafCasMission.generateAirDefenseGroup("AD", 5, veafCasMission.SIDE_RED)
  luaunit.assertEquals(typesOf(group, "typeName"), { "Tor 9A331", "2S6 Tunguska", "Strela-10M3" })
end

function TestVeafCasMissionNewerShortRange:test_another_era_never_draws_them()
  for _, era in ipairs({ veaf.ERA.COLD_WAR, veaf.ERA.WW2 }) do
    veaf.config.era = era
    math.random = always(2)
    local group = veafCasMission.generateAirDefenseGroup("AD", 5, veafCasMission.SIDE_RED)
    luaunit.assertEquals(typesOf(group, "typeName"), { "Tor 9A331", "2S6 Tunguska", "Strela-10M3" }, era)
  end
end

function TestVeafCasMissionNewerShortRange:test_a_modern_escort_can_draw_them()
  veaf.config.era = veaf.ERA.MODERN
  -- level 5 rolled up to 6: the second of { Tunguska, Tor, Tor } is a Tor, and the second choice draws the Tor M2
  math.random = function(a, b)
    if a == 100 and b == nil then
      return 90
    end
    return math.min(2, b or a)
  end
  local found = {}
  for _, unit in ipairs(veafCasMission.generateArmorPlatoon("A", 5, 3, veafCasMission.SIDE_RED, 4).units) do
    found[unit[1]] = true
  end
  luaunit.assertTrue(found["CHAP_TorM2"] ~= nil, "no Tor M2 in a level 6 escort")
end

function TestVeafCasMissionNewerShortRange:test_the_cold_war_swaps_them_like_the_tor_and_the_tunguska()
  local swaps = veafCasMission.ESCORT_TYPES_REPLACED_BY_ERA[veaf.ERA.COLD_WAR]
  luaunit.assertEquals(swaps["CHAP_TorM2"], "Osa 9A33 ln")
  luaunit.assertEquals(swaps["CHAP_PantsirS1"], "ZSU-23-4 Shilka")
end

-- ---------------------------------------------------------------------------
-- TestVeafCasMissionTypeTables: a campaign's `garrison_types` replace the tables a garrison is drawn from
-- (FEAT-CAMPAIGN-CHAINED-MISSIONS 05)
-- ---------------------------------------------------------------------------
TestVeafCasMissionTypeTables = {}

function TestVeafCasMissionTypeTables:setUp()
  local function copy(value)
    if type(value) ~= "table" then
      return value
    end
    local out = {}
    for key, inner in pairs(value) do
      out[key] = copy(inner)
    end
    return out
  end
  self.saved = {}
  for _, name in ipairs({
    "ARMOR_TYPES",
    "INFANTRY_TYPES",
    "INFANTRY_IFV_TYPES",
    "LONG_RANGE_AIR_DEFENSE_GROUPS",
    "MEDIUM_RANGE_AIR_DEFENSE_GROUPS",
  }) do
    self.saved[name] = copy(veafCasMission[name])
  end
  self.era = veaf.config.era
  veaf.config.era = veaf.ERA.MODERN
end

function TestVeafCasMissionTypeTables:tearDown()
  for name, value in pairs(self.saved) do
    veafCasMission[name] = value
  end
  veafCasMission.AIR_DEFENSE_STYLE = {}
  veaf.config.era = self.era
end

function TestVeafCasMissionTypeTables:test_a_level_of_armour_is_replaced_and_the_others_kept()
  local before = veafCasMission.ARMOR_TYPES[veafCasMission.SIDE_RED][veaf.ERA.MODERN][2]
  local changed = veafCasMission.applyTypeTables({ red = { armor = { [5] = { "Merkava_Mk4", "M-1 Abrams" } } } })
  luaunit.assertTrue(changed)
  luaunit.assertEquals(veafCasMission.ARMOR_TYPES[veafCasMission.SIDE_RED][veaf.ERA.MODERN][5], { "Merkava_Mk4", "M-1 Abrams" })
  luaunit.assertEquals(veafCasMission.ARMOR_TYPES[veafCasMission.SIDE_RED][veaf.ERA.MODERN][2], before)
end

function TestVeafCasMissionTypeTables:test_the_other_side_is_left_alone()
  local blue = veafCasMission.ARMOR_TYPES[veafCasMission.SIDE_BLUE][veaf.ERA.MODERN][5]
  veafCasMission.applyTypeTables({ red = { armor = { [5] = { "Merkava_Mk4" } } } })
  luaunit.assertEquals(veafCasMission.ARMOR_TYPES[veafCasMission.SIDE_BLUE][veaf.ERA.MODERN][5], blue)
end

function TestVeafCasMissionTypeTables:test_only_the_missions_era_is_replaced()
  local coldWar = veafCasMission.ARMOR_TYPES[veafCasMission.SIDE_RED][veaf.ERA.COLD_WAR][5]
  veafCasMission.applyTypeTables({ red = { armor = { [5] = { "Merkava_Mk4" } } } })
  luaunit.assertEquals(veafCasMission.ARMOR_TYPES[veafCasMission.SIDE_RED][veaf.ERA.COLD_WAR][5], coldWar)
end

function TestVeafCasMissionTypeTables:test_infantry_ifv_and_batteries_are_replaced()
  veafCasMission.applyTypeTables({
    red = {
      infantry = { "Soldier M4 GRG" },
      infantry_ifv = { [0] = { "Land_Rover_109_S3" } },
      long_range_sam = { "patriot" },
      medium_range_sam = { "hawk", "nasams" },
    },
  })
  local red, era = veafCasMission.SIDE_RED, veaf.ERA.MODERN
  luaunit.assertEquals(veafCasMission.INFANTRY_TYPES[red][era], { "Soldier M4 GRG" })
  luaunit.assertEquals(veafCasMission.INFANTRY_IFV_TYPES[red][era][0], { "Land_Rover_109_S3" })
  luaunit.assertEquals(veafCasMission.LONG_RANGE_AIR_DEFENSE_GROUPS[red][era], { "patriot" })
  luaunit.assertEquals(veafCasMission.MEDIUM_RANGE_AIR_DEFENSE_GROUPS[red][era], { "hawk", "nasams" })
end

--- Run `body` with `veafUnits.findGroup` recording the aliases asked for and answering an empty group.
local function recordingGroups(body)
  local asked = {}
  local saved = veafUnits.findGroup
  veafUnits.findGroup = function(alias)
    table.insert(asked, alias)
    return { units = {}, description = "", groupName = "" }
  end
  local ok, err = pcall(body, asked)
  veafUnits.findGroup = saved
  if not ok then
    error(err, 0)
  end
end

function TestVeafCasMissionTypeTables:test_a_long_range_battery_is_drawn_from_the_declared_aliases()
  veafCasMission.applyTypeTables({ red = { long_range_sam = { "patriot" } } })
  recordingGroups(function(asked)
    local group = veafCasMission.generateLongRangeAirDefenseGroup("Battery", veafCasMission.SIDE_RED)
    luaunit.assertNotNil(group)
    luaunit.assertEquals(group.groupName, "Battery")
    luaunit.assertEquals(asked, { "patriot" })
  end)
end

function TestVeafCasMissionTypeTables:test_an_armour_platoon_is_drawn_from_the_declared_types()
  veafCasMission.applyTypeTables({ red = { armor = { [3] = { "Merkava_Mk4" } } } })
  local found = {}
  for _, unit in ipairs(veafCasMission.generateArmorPlatoon("A", 0, 3, veafCasMission.SIDE_RED, 4).units) do
    found[unit[1]] = true
  end
  luaunit.assertTrue(found["Merkava_Mk4"] ~= nil, "no declared type in the platoon")
  luaunit.assertNil(found["T-72B"])
end

function TestVeafCasMissionTypeTables:test_a_side_can_draw_the_other_sides_short_range_air_defence()
  veafCasMission.applyTypeTables({ red = { air_defense_like = "blue" } })
  luaunit.assertEquals(veafCasMission.AIR_DEFENSE_STYLE[veafCasMission.SIDE_RED], veafCasMission.SIDE_BLUE)
  recordingGroups(function(asked)
    veafCasMission.generateAirDefenseGroup("AD", 5, veafCasMission.SIDE_RED)
    luaunit.assertNotEquals(#asked, 0)
    for _, alias in ipairs(asked) do
      luaunit.assertStrContains(alias, "BLUE")
    end
  end)
end

function TestVeafCasMissionTypeTables:test_without_it_red_draws_its_own_short_range_air_defence()
  recordingGroups(function(asked)
    veafCasMission.generateAirDefenseGroup("AD", 5, veafCasMission.SIDE_RED)
    for _, alias in ipairs(asked) do
      luaunit.assertStrContains(alias, "RED")
    end
  end)
end

function TestVeafCasMissionTypeTables:test_no_spec_changes_nothing()
  luaunit.assertFalse(veafCasMission.applyTypeTables(nil))
  luaunit.assertFalse(veafCasMission.applyTypeTables({}))
  luaunit.assertFalse(veafCasMission.applyTypeTables({ red = { armor = { [5] = {} }, long_range_sam = {} } }))
end

function TestVeafCasMissionTypeTables:test_an_unknown_side_or_level_is_ignored()
  luaunit.assertFalse(veafCasMission.applyTypeTables({ green = { armor = { [5] = { "Merkava_Mk4" } } } }))
  luaunit.assertFalse(veafCasMission.applyTypeTables({ red = { armor = { high = { "Merkava_Mk4" } } } }))
end

os.exit(luaunit.LuaUnit.run())
