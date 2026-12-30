--- Unit tests for veafWeather.lua
---
--- Run:  lua test/lua/test_veafWeather.lua
---
--- Covers:
---   - veafWeatherUnitSystem.defaultForTypeName  (per-aircraft unit system selection)
---   - veafWeatherUnitSystem.defaultForTheatre   (per-theatre unit system selection)
---   - veafWeatherData:appendString              (string building helper)
---   - veafWeatherData:toStringTemperature       (temperature formatting)
---   - veafWeatherData:getNormalizedWindDirection (true/magnetic normalisation)
---   - veafWeatherData:toStringWind              (wind speed/direction formatting)
---   - veafWeatherData:toStringPressure          (pressure formatting, all unit systems)
---   - veafWeatherData:isCavok                   (CAVOK determination)
---   - veafWeatherData:getCarrierCase            (Case I/II/III determination)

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
dofile(src .. "/veafTime.lua")
dofile(src .. "/veafI18n.lua")
-- veafWeather reaches into veafAirbases for the welcome brief (the nearest airbase and its runway
-- in service), and veafEventHandler for the slot-entry callback. Loaded here rather than stubbed:
-- the brief's only real risk is calling the runway lookup wrongly, and a stub would hide that.
dofile(src .. "/veafEventHandler.lua")
dofile(src .. "/veafAirbases.lua")
-- the real level rules: the chat's fog command is judged by them
dofile(src .. "/veafSecurity.lua")
dofile(src .. "/veafRemote.lua")
dofile(src .. "/veafWeather.lua")

-- The rendering assertions below pin the English wording; the weather report is
-- now localized (FR is the default language) so force English for these tests.
-- FR coverage of the weather catalog lives in test_veafI18n.lua.
veaf.config.language = "en"

-- ----------------------------------------------------------------------------
-- Helpers
-- ----------------------------------------------------------------------------

--- Build a minimal veafWeatherData instance without calling :create().
local function weatherInstance(fields)
  return setmetatable(fields, veafWeatherData)
end

-- ============================================================================
-- TestVeafWeatherUnitSystem
-- ============================================================================
TestVeafWeatherUnitSystem = {}

function TestVeafWeatherUnitSystem:setUp()
  dcs_mocks.reset()
  env.mission.date = { Day = 1, Month = 1, Year = 2024 }
  env.mission.theatre = "Caucasus"
end

-- -----------------------------------------------------------------------
-- defaultForTypeName — known aircraft families
-- -----------------------------------------------------------------------
function TestVeafWeatherUnitSystem:test_typeName_FA18_is_Faa()
  luaunit.assertEquals(veafWeatherUnitSystem.defaultForTypeName("FA-18C_hornet"), veafWeatherUnitSystem.Systems.Faa)
end
function TestVeafWeatherUnitSystem:test_typeName_A10C_is_Faa()
  luaunit.assertEquals(veafWeatherUnitSystem.defaultForTypeName("A-10C"), veafWeatherUnitSystem.Systems.Faa)
end
function TestVeafWeatherUnitSystem:test_typeName_F16_is_Faa()
  luaunit.assertEquals(veafWeatherUnitSystem.defaultForTypeName("F-16C_50"), veafWeatherUnitSystem.Systems.Faa)
end
function TestVeafWeatherUnitSystem:test_typeName_UH1H_is_Faa()
  luaunit.assertEquals(veafWeatherUnitSystem.defaultForTypeName("UH-1H"), veafWeatherUnitSystem.Systems.Faa)
end

function TestVeafWeatherUnitSystem:test_typeName_Ka50_is_MetricEastern()
  luaunit.assertEquals(veafWeatherUnitSystem.defaultForTypeName("Ka-50"), veafWeatherUnitSystem.Systems.MetricEastern)
end
function TestVeafWeatherUnitSystem:test_typeName_Mi24_is_MetricEastern()
  luaunit.assertEquals(veafWeatherUnitSystem.defaultForTypeName("Mi-24P"), veafWeatherUnitSystem.Systems.MetricEastern)
end
function TestVeafWeatherUnitSystem:test_typeName_Su27_is_MetricEastern()
  luaunit.assertEquals(veafWeatherUnitSystem.defaultForTypeName("Su-27"), veafWeatherUnitSystem.Systems.MetricEastern)
end

function TestVeafWeatherUnitSystem:test_typeName_SA342L_is_Metric()
  luaunit.assertEquals(veafWeatherUnitSystem.defaultForTypeName("SA342L"), veafWeatherUnitSystem.Systems.Metric)
end
function TestVeafWeatherUnitSystem:test_typeName_SA342M_is_Metric()
  luaunit.assertEquals(veafWeatherUnitSystem.defaultForTypeName("SA342M"), veafWeatherUnitSystem.Systems.Metric)
end

function TestVeafWeatherUnitSystem:test_typeName_AH64_is_FaaMetric()
  luaunit.assertEquals(veafWeatherUnitSystem.defaultForTypeName("AH-64D_BLK_II"), veafWeatherUnitSystem.Systems.FaaMetric)
end

-- unknown type falls back to the default (Icao)
function TestVeafWeatherUnitSystem:test_typeName_unknown_is_default()
  luaunit.assertEquals(veafWeatherUnitSystem.defaultForTypeName("SomeFutureJet"), veafWeatherUnitSystem.DefaultUnitSystem)
end

-- -----------------------------------------------------------------------
-- defaultForTheatre — theatre-based unit system
-- -----------------------------------------------------------------------
function TestVeafWeatherUnitSystem:test_theatre_Nevada_is_Faa()
  env.mission.theatre = "Nevada"
  luaunit.assertEquals(veafWeatherUnitSystem.defaultForTheatre(), veafWeatherUnitSystem.Systems.Faa)
end

function TestVeafWeatherUnitSystem:test_theatre_MarianaIslands_is_Faa()
  env.mission.theatre = "MarianaIslands"
  luaunit.assertEquals(veafWeatherUnitSystem.defaultForTheatre(), veafWeatherUnitSystem.Systems.Faa)
end

function TestVeafWeatherUnitSystem:test_theatre_Caucasus_is_IcaoMetric()
  env.mission.theatre = "Caucasus"
  luaunit.assertEquals(veafWeatherUnitSystem.defaultForTheatre(), veafWeatherUnitSystem.Systems.IcaoMetric)
end

function TestVeafWeatherUnitSystem:test_theatre_Syria_is_default()
  env.mission.theatre = "Syria"
  luaunit.assertEquals(veafWeatherUnitSystem.defaultForTheatre(), veafWeatherUnitSystem.DefaultUnitSystem)
end

function TestVeafWeatherUnitSystem:test_theatre_PersianGulf_is_default()
  env.mission.theatre = "PersianGulf"
  luaunit.assertEquals(veafWeatherUnitSystem.defaultForTheatre(), veafWeatherUnitSystem.DefaultUnitSystem)
end

-- -----------------------------------------------------------------------
-- Unit system contents validation
-- -----------------------------------------------------------------------
function TestVeafWeatherUnitSystem:test_Faa_has_kts_wind()
  luaunit.assertTrue(veaf.tableContains(veafWeatherUnitSystem.Systems.Faa.WindSpeeds, veafWeatherUnitSystem.Units.Kts))
end

function TestVeafWeatherUnitSystem:test_IcaoMetric_has_mps_wind()
  luaunit.assertTrue(veaf.tableContains(veafWeatherUnitSystem.Systems.IcaoMetric.WindSpeeds, veafWeatherUnitSystem.Units.Mps))
end

function TestVeafWeatherUnitSystem:test_every_system_lists_hpa_and_inHg()
  -- the QNH reaches every pilot in hPa and inHg, whatever the aircraft or the theatre
  for sName, unitSystem in pairs(veafWeatherUnitSystem.Systems) do
    luaunit.assertTrue(veaf.tableContains(unitSystem.Pressures, veafWeatherUnitSystem.Units.Hpa), sName .. " lacks Hpa")
    luaunit.assertTrue(veaf.tableContains(unitSystem.Pressures, veafWeatherUnitSystem.Units.InHg), sName .. " lacks InHg")
  end
end

function TestVeafWeatherUnitSystem:test_MetricEastern_pressure_is_mmHg()
  luaunit.assertTrue(veaf.tableContains(veafWeatherUnitSystem.Systems.MetricEastern.Pressures, veafWeatherUnitSystem.Units.MmHg))
end

-- ============================================================================
-- TestVeafWeatherAppendString
-- ============================================================================
TestVeafWeatherAppendString = {}

function TestVeafWeatherAppendString:test_nil_and_string()
  luaunit.assertEquals(veafWeatherData:appendString(nil, "hello"), "hello")
end

function TestVeafWeatherAppendString:test_empty_and_string()
  luaunit.assertEquals(veafWeatherData:appendString("", "world"), "world")
end

function TestVeafWeatherAppendString:test_string_and_nil()
  luaunit.assertEquals(veafWeatherData:appendString("hello", nil), "hello")
end

function TestVeafWeatherAppendString:test_string_and_empty()
  luaunit.assertEquals(veafWeatherData:appendString("hello", ""), "hello")
end

function TestVeafWeatherAppendString:test_two_strings_joined_with_pipe()
  luaunit.assertEquals(veafWeatherData:appendString("hello", "world"), "hello|world")
end

function TestVeafWeatherAppendString:test_both_nil()
  luaunit.assertEquals(veafWeatherData:appendString(nil, nil), "")
end

-- ============================================================================
-- TestVeafWeatherTemperature
-- ============================================================================
TestVeafWeatherTemperature = {}

function TestVeafWeatherTemperature:test_positive_integer()
  luaunit.assertEquals(veafWeatherData:toStringTemperature(15), "15°C")
end

function TestVeafWeatherTemperature:test_zero()
  luaunit.assertEquals(veafWeatherData:toStringTemperature(0), "0°C")
end

function TestVeafWeatherTemperature:test_negative()
  luaunit.assertEquals(veafWeatherData:toStringTemperature(-5), "-5°C")
end

function TestVeafWeatherTemperature:test_rounds_up()
  luaunit.assertEquals(veafWeatherData:toStringTemperature(15.7), "16°C")
end

function TestVeafWeatherTemperature:test_rounds_at_half()
  luaunit.assertEquals(veafWeatherData:toStringTemperature(15.5), "16°C")
end

function TestVeafWeatherTemperature:test_rounds_down()
  luaunit.assertEquals(veafWeatherData:toStringTemperature(15.2), "15°C")
end

-- ============================================================================
-- TestVeafWeatherWindDirection
-- ============================================================================
TestVeafWeatherWindDirection = {}

function TestVeafWeatherWindDirection:setUp()
  env.mission.theatre = "Caucasus" -- declination = 6
end

function TestVeafWeatherWindDirection:test_normal_direction_unchanged()
  luaunit.assertEquals(veafWeatherData:getNormalizedWindDirection(270, false), 270)
end

function TestVeafWeatherWindDirection:test_zero_normalized_to_360()
  luaunit.assertEquals(veafWeatherData:getNormalizedWindDirection(0, false), 360)
end

function TestVeafWeatherWindDirection:test_360_unchanged()
  luaunit.assertEquals(veafWeatherData:getNormalizedWindDirection(360, false), 360)
end

function TestVeafWeatherWindDirection:test_magnetic_subtracts_declination()
  -- Caucasus declination = 6; 90 - 6 = 84
  luaunit.assertEquals(veafWeatherData:getNormalizedWindDirection(90, true), 84)
end

function TestVeafWeatherWindDirection:test_magnetic_wraps_below_zero()
  -- 3 - 6 = -3 → +360 = 357
  luaunit.assertEquals(veafWeatherData:getNormalizedWindDirection(3, true), 357)
end

function TestVeafWeatherWindDirection:test_magnetic_zero_result_becomes_360()
  -- 6 - 6 = 0 → normalized to 360
  luaunit.assertEquals(veafWeatherData:getNormalizedWindDirection(6, true), 360)
end

function TestVeafWeatherWindDirection:test_magnetic_wraps_above_360_with_a_west_declination()
  -- Normandy declination = -10: 355 + 10 = 365 → 005
  env.mission.theatre = "Normandy"
  luaunit.assertEquals(veafWeatherData:getNormalizedWindDirection(355, true), 5)
end

function TestVeafWeatherWindDirection:test_magnetic_is_whole_degrees_truncated_as_the_atis_prints_them()
  -- Sinai declination = 4.8: 91 - 4.8 = 86.2 reads 086, as the ATIS's `%03d` truncates; the map shows the same
  env.mission.theatre = "SinaiMap"
  luaunit.assertEquals(veafWeatherData:getNormalizedWindDirection(91, true), 86)
  luaunit.assertEquals(veafWeatherData:getNormalizedWindDirection(5, true), 360) -- 0.2 → 0 → 360
end

-- ============================================================================
-- TestVeafWeatherWind
-- ============================================================================
TestVeafWeatherWind = {}

function TestVeafWeatherWind:setUp()
  env.mission.theatre = "Caucasus"
end

function TestVeafWeatherWind:test_calm_at_low_speed()
  luaunit.assertEquals(veafWeatherData:toStringWind(veafWeatherUnitSystem.Systems.Icao, 270, 0.2, false), "calm")
end

function TestVeafWeatherWind:test_calm_at_exactly_half_knot()
  luaunit.assertEquals(veafWeatherData:toStringWind(veafWeatherUnitSystem.Systems.Icao, 270, 0.5, false), "calm")
end

function TestVeafWeatherWind:test_icao_kts_format()
  -- 10 m/s * 1.94384 = 19.4384 kts → %d → 19
  luaunit.assertEquals(veafWeatherData:toStringWind(veafWeatherUnitSystem.Systems.Icao, 270, 10, false), "270°T @ 19kts")
end

function TestVeafWeatherWind:test_zero_direction_normalized_to_360()
  luaunit.assertEquals(veafWeatherData:toStringWind(veafWeatherUnitSystem.Systems.Icao, 0, 10, false), "360°T @ 19kts")
end

function TestVeafWeatherWind:test_icaometric_mps_format()
  -- IcaoMetric uses Mps
  luaunit.assertEquals(veafWeatherData:toStringWind(veafWeatherUnitSystem.Systems.IcaoMetric, 180, 5, false), "180°T @ 5m/s")
end

function TestVeafWeatherWind:test_full_system_kts_and_mps_joined()
  -- Full system has both Kts and Mps
  local result = veafWeatherData:toStringWind(veafWeatherUnitSystem.Systems.Full, 90, 10, false)
  luaunit.assertEquals(result, "090°T @ 19kts|10m/s")
end

function TestVeafWeatherWind:test_magnetic_direction_suffix()
  local result = veafWeatherData:toStringWind(veafWeatherUnitSystem.Systems.Icao, 270, 10, true)
  -- 270 - 6 (Caucasus) = 264
  luaunit.assertStrContains(result, "264°M")
end

function TestVeafWeatherWind:test_three_digit_direction_format()
  -- Direction 45 → "045°T"
  local result = veafWeatherData:toStringWind(veafWeatherUnitSystem.Systems.Icao, 45, 5, false)
  luaunit.assertStrContains(result, "045°T")
end

-- ============================================================================
-- TestVeafWeatherPressure
-- ============================================================================
TestVeafWeatherPressure = {}

function TestVeafWeatherPressure:test_every_system_shows_hpa_and_inHg()
  -- 1013 * 0.02953 = 29.91389 -> "29.91inHg"; 1013 * 0.75006375541921 ~ 759.81 -> "760mmHg"
  local expected = {
    Full = "1013Hpa|29.91inHg|760mmHg",
    Icao = "1013Hpa|29.91inHg",
    IcaoMetric = "1013Hpa|29.91inHg",
    Faa = "1013Hpa|29.91inHg",
    FaaMetric = "1013Hpa|29.91inHg",
    FaaNavy = "1013Hpa|29.91inHg",
    Metric = "1013Hpa|29.91inHg",
    MetricEastern = "1013Hpa|29.91inHg|760mmHg",
  }
  for sName, unitSystem in pairs(veafWeatherUnitSystem.Systems) do
    luaunit.assertEquals(veafWeatherData:toStringPressure(unitSystem, 1013), expected[sName], sName)
  end
end

function TestVeafWeatherPressure:test_default_system_shows_hpa_and_inHg()
  luaunit.assertEquals(veafWeatherData:toStringPressure(nil, 1013), "1013Hpa|29.91inHg")
end

-- ============================================================================
-- TestVeafWeatherCavok
-- ============================================================================
TestVeafWeatherCavok = {}

function TestVeafWeatherCavok:test_no_clouds_good_vis_is_cavok()
  -- A clear sky has no cloud below 5000 ft either
  local wd = weatherInstance({ Clouds = nil, AltitudeMeter = 0, VisibilityMeters = 10000, Precipitation = false, Dust = false })
  luaunit.assertTrue(wd:isCavok())
end

function TestVeafWeatherCavok:test_no_clouds_low_visibility_returns_false()
  -- Also the fog: it lowers VisibilityMeters
  local wd = weatherInstance({ Clouds = nil, AltitudeMeter = 0, VisibilityMeters = 9999, Precipitation = false, Dust = false })
  luaunit.assertFalse(wd:isCavok())
end

function TestVeafWeatherCavok:test_no_clouds_precipitation_returns_false()
  -- `create` reads the precipitation whatever the cloud density
  local wd = weatherInstance({ Clouds = nil, AltitudeMeter = 0, VisibilityMeters = 10000, Precipitation = true, Dust = false })
  luaunit.assertFalse(wd:isCavok())
end

function TestVeafWeatherCavok:test_no_clouds_dust_returns_false()
  -- Dust alone is enough to lose CAVOK
  local wd = weatherInstance({ Clouds = nil, AltitudeMeter = 0, VisibilityMeters = 10000, Precipitation = false, Dust = true })
  luaunit.assertFalse(wd:isCavok())
end

function TestVeafWeatherCavok:test_zero_density_is_cavok()
  -- Density <= 0 → getNormalizedCloudBaseMeters returns nil: a clear sky
  local wd = weatherInstance({
    Clouds = { Density = 0, BaseMeters = 3000 },
    AltitudeMeter = 0,
    VisibilityMeters = 10000,
    Precipitation = false,
    Dust = false,
  })
  luaunit.assertTrue(wd:isCavok())
end

function TestVeafWeatherCavok:test_clouds_above_5000ft_good_vis_is_cavok()
  -- 3000m AGL → 9842 ft > 5000 ft, vis >= 10000, no precip, no dust → CAVOK
  local wd = weatherInstance({
    Clouds = { Density = 4, BaseMeters = 3000 },
    AltitudeMeter = 0,
    VisibilityMeters = 10000,
    Precipitation = false,
    Dust = false,
  })
  luaunit.assertTrue(wd:isCavok())
end

function TestVeafWeatherCavok:test_clouds_below_5000ft_returns_false()
  -- 1000m → 3280 ft < 5000 ft → false
  local wd = weatherInstance({
    Clouds = { Density = 4, BaseMeters = 1000 },
    AltitudeMeter = 0,
    VisibilityMeters = 10000,
    Precipitation = false,
    Dust = false,
  })
  luaunit.assertFalse(wd:isCavok())
end

function TestVeafWeatherCavok:test_altitude_reduces_agl_height()
  -- Cloud ASL 3000, airfield at 2000 → AGL height = 1000m = 3280ft < 5000ft → false
  local wd = weatherInstance({
    Clouds = { Density = 4, BaseMeters = 3000 },
    AltitudeMeter = 2000,
    VisibilityMeters = 10000,
    Precipitation = false,
    Dust = false,
  })
  luaunit.assertFalse(wd:isCavok())
end

function TestVeafWeatherCavok:test_low_visibility_returns_false()
  local wd = weatherInstance({
    Clouds = { Density = 4, BaseMeters = 3000 },
    AltitudeMeter = 0,
    VisibilityMeters = 8000,
    Precipitation = false,
    Dust = false,
  })
  luaunit.assertFalse(wd:isCavok())
end

function TestVeafWeatherCavok:test_precipitation_returns_false()
  local wd = weatherInstance({
    Clouds = { Density = 4, BaseMeters = 3000 },
    AltitudeMeter = 0,
    VisibilityMeters = 10000,
    Precipitation = true,
    Dust = false,
  })
  luaunit.assertFalse(wd:isCavok())
end

function TestVeafWeatherCavok:test_dust_returns_false()
  local wd = weatherInstance({
    Clouds = { Density = 4, BaseMeters = 3000 },
    AltitudeMeter = 0,
    VisibilityMeters = 10000,
    Precipitation = false,
    Dust = true,
  })
  luaunit.assertFalse(wd:isCavok())
end

-- ============================================================================
-- TestVeafWeatherCarrierCase
-- ============================================================================
TestVeafWeatherCarrierCase = {}

function TestVeafWeatherCarrierCase:setUp()
  dcs_mocks.reset()
  env.mission.date = { Day = 1, Month = 1, Year = 2024 }
  env.mission.theatre = "Caucasus"
end

-- AbsTime = 0 → midnight UTC at equator → aeronautical night → Case III
function TestVeafWeatherCarrierCase:test_night_always_case3()
  local wd = weatherInstance({
    Vec3 = { x = 0, y = 0, z = 0 },
    AbsTime = 0,
    Clouds = nil,
    VisibilityMeters = 20000,
  })
  luaunit.assertEquals(wd:getCarrierCase(), 3)
end

-- AbsTime = 43200 (noon UTC at equator, Jan 1) → daytime
-- No effective clouds (density ≤ 4), good vis → Case I
function TestVeafWeatherCarrierCase:test_day_good_conditions_case1()
  local wd = weatherInstance({
    Vec3 = { x = 0, y = 0, z = 0 },
    AbsTime = 43200,
    Clouds = { Density = 3, BaseMeters = 2000 }, -- density ≤ 4, not counted
    VisibilityMeters = 20000,
  })
  luaunit.assertEquals(wd:getCarrierCase(), 1)
end

-- Daytime, clouds with density 5 at 600m (> feetToMeters(1000)=305m but < feetToMeters(3000)=914m) → Case II
function TestVeafWeatherCarrierCase:test_day_mid_clouds_case2()
  local wd = weatherInstance({
    Vec3 = { x = 0, y = 0, z = 0 },
    AbsTime = 43200,
    Clouds = { Density = 5, BaseMeters = 600 }, -- 600m > 305 but < 914
    VisibilityMeters = 15000, -- > NMToMeters(5) = 9260m
  })
  luaunit.assertEquals(wd:getCarrierCase(), 2)
end

-- Daytime, poor visibility → Case III
function TestVeafWeatherCarrierCase:test_day_poor_vis_case3()
  local wd = weatherInstance({
    Vec3 = { x = 0, y = 0, z = 0 },
    AbsTime = 43200,
    Clouds = { Density = 3, BaseMeters = 2000 },
    VisibilityMeters = 5000, -- < NMToMeters(5) = 9260m
  })
  luaunit.assertEquals(wd:getCarrierCase(), 3)
end

-- Daytime, clouds low (below feetToMeters(1000) = 305m) → Case III
function TestVeafWeatherCarrierCase:test_day_low_clouds_case3()
  local wd = weatherInstance({
    Vec3 = { x = 0, y = 0, z = 0 },
    AbsTime = 43200,
    Clouds = { Density = 5, BaseMeters = 200 }, -- 200m < 305m → Case III
    VisibilityMeters = 20000,
  })
  luaunit.assertEquals(wd:getCarrierCase(), 3)
end

-- Daytime, no clouds at all (nil) → vis OK → Case I
function TestVeafWeatherCarrierCase:test_day_no_clouds_case1()
  local wd = weatherInstance({
    Vec3 = { x = 0, y = 0, z = 0 },
    AbsTime = 43200,
    Clouds = nil,
    VisibilityMeters = 20000,
  })
  luaunit.assertEquals(wd:getCarrierCase(), 1)
end

-- ============================================================================
-- TestVeafWeatherGetWind
-- ============================================================================
TestVeafWeatherGetWind = {}

function TestVeafWeatherGetWind:setUp()
  dcs_mocks.reset()
end

-- Helper: override atmosphere.getWind to return a fixed vector
local function setWind(x, z)
  atmosphere.getWind = function(_)
    return { x = x, y = 0, z = z }
  end
  atmosphere.getWindWithTurbulence = function(_)
    return { x = x, y = 0, z = z }
  end
end

-- No wind → direction 0 (calm), speed 0
function TestVeafWeatherGetWind:test_calm_wind()
  setWind(0, 0)
  local dir, spd = veafWeather.getWind({ x = 0, y = 0, z = 0 }, 0)
  luaunit.assertEquals(spd, 0)
  -- direction is undefined for calm wind; just check it's an integer in [1,360]
  luaunit.assertTrue(dir >= 1 and dir <= 360)
end

-- Wind blowing toward north (x=1, z=0) → "from" direction should be south = 180
function TestVeafWeatherGetWind:test_wind_toward_north_from_south()
  setWind(1, 0)
  local dir, _ = veafWeather.getWind({ x = 0, y = 0, z = 0 }, 0)
  luaunit.assertEquals(dir, 180)
end

-- Wind blowing toward east (x=0, z=1) → "from" direction should be west = 270
function TestVeafWeatherGetWind:test_wind_toward_east_from_west()
  setWind(0, 1)
  local dir, _ = veafWeather.getWind({ x = 0, y = 0, z = 0 }, 0)
  luaunit.assertEquals(dir, 270)
end

-- Wind blowing toward south (x=-1, z=0) → "from" direction should be north = 360
function TestVeafWeatherGetWind:test_wind_toward_south_from_north()
  setWind(-1, 0)
  local dir, _ = veafWeather.getWind({ x = 0, y = 0, z = 0 }, 0)
  luaunit.assertEquals(dir, 360)
end

-- Wind blowing toward west (x=0, z=-1) → "from" direction should be east = 90
function TestVeafWeatherGetWind:test_wind_toward_west_from_east()
  setWind(0, -1)
  local dir, _ = veafWeather.getWind({ x = 0, y = 0, z = 0 }, 0)
  luaunit.assertEquals(dir, 90)
end

-- Result direction must be integer in [1, 360]
function TestVeafWeatherGetWind:test_direction_is_integer_in_range()
  setWind(1, 1)
  local dir, _ = veafWeather.getWind({ x = 0, y = 0, z = 0 }, 0)
  luaunit.assertEquals(dir, math.floor(dir)) -- integer
  luaunit.assertTrue(dir >= 1 and dir <= 360)
end

-- Speed matches the 2D magnitude of the wind vector
function TestVeafWeatherGetWind:test_speed_matches_magnitude()
  setWind(3, 4)
  local _, spd = veafWeather.getWind({ x = 0, y = 0, z = 0 }, 0)
  luaunit.assertAlmostEquals(spd, 5.0, 1e-6) -- sqrt(9+16)
end

-- bTurbulence flag routes to getWindWithTurbulence
function TestVeafWeatherGetWind:test_turbulence_flag()
  local called = false
  atmosphere.getWindWithTurbulence = function(_)
    called = true
    return { x = 1, y = 0, z = 0 }
  end
  atmosphere.getWind = function(_)
    return { x = 0, y = 0, z = 0 }
  end
  veafWeather.getWind({ x = 0, y = 0, z = 0 }, 0, true)
  luaunit.assertTrue(called)
end

-- nil vec3 guard → returns 0, 0 without error
function TestVeafWeatherGetWind:test_nil_vec3_returns_zero()
  local dir, spd = veafWeather.getWind(nil, 0)
  luaunit.assertEquals(dir, 0)
  luaunit.assertEquals(spd, 0)
end

-- ============================================================================
-- TestVeafWeatherCloudBase
-- ============================================================================
TestVeafWeatherCloudBase = {}

function TestVeafWeatherCloudBase:setUp()
  dcs_mocks.reset()
  env.mission.date = { Day = 1, Month = 1, Year = 2024 }
  env.mission.theatre = "Caucasus"
end

function TestVeafWeatherCloudBase:test_nil_clouds_returns_nil()
  local w = weatherInstance({ Clouds = nil, AltitudeMeter = 0 })
  luaunit.assertNil(w:getNormalizedCloudBaseMeters(false))
end

function TestVeafWeatherCloudBase:test_zero_density_returns_nil()
  local w = weatherInstance({ Clouds = { Density = 0, BaseMeters = 2000 }, AltitudeMeter = 0 })
  luaunit.assertNil(w:getNormalizedCloudBaseMeters(false))
end

function TestVeafWeatherCloudBase:test_with_clouds_returns_base()
  local w = weatherInstance({ Clouds = { Density = 3, BaseMeters = 2000 }, AltitudeMeter = 0 })
  local base = w:getNormalizedCloudBaseMeters(false)
  luaunit.assertNotNil(base)
  luaunit.assertTrue(base > 0)
end

function TestVeafWeatherCloudBase:test_height_mode_subtracts_altitude()
  local w = weatherInstance({ Clouds = { Density = 3, BaseMeters = 2000 }, AltitudeMeter = 500 })
  local asl = w:getNormalizedCloudBaseMeters(false)
  local agl = w:getNormalizedCloudBaseMeters(true)
  luaunit.assertEquals(agl, asl - 500)
end

-- ============================================================================
-- TestVeafWeatherCloudDensity
-- ============================================================================
TestVeafWeatherCloudDensity = {}

function TestVeafWeatherCloudDensity:setUp()
  dcs_mocks.reset()
end

function TestVeafWeatherCloudDensity:test_nil_clouds_returns_zero()
  local w = weatherInstance({ Clouds = nil })
  luaunit.assertEquals(w:getNormalizedCloudsDensity(), 0)
end

function TestVeafWeatherCloudDensity:test_zero_density_returns_zero()
  local w = weatherInstance({ Clouds = { Density = 0, BaseMeters = 2000 } })
  luaunit.assertEquals(w:getNormalizedCloudsDensity(), 0)
end

function TestVeafWeatherCloudDensity:test_density3_maps_to_scattered()
  -- DCS density 3 → _cloudDensityOktas maps to Scattered (2)
  local w = weatherInstance({ Clouds = { Density = 3, BaseMeters = 2000 } })
  luaunit.assertEquals(w:getNormalizedCloudsDensity(), 2)
end

-- ============================================================================
-- TestVeafWeatherCloudsString
-- ============================================================================
TestVeafWeatherCloudsString = {}

function TestVeafWeatherCloudsString:setUp()
  dcs_mocks.reset()
end

function TestVeafWeatherCloudsString:test_clear_clouds()
  local w = weatherInstance({ Clouds = { Density = 0, BaseMeters = 0 }, AltitudeMeter = 0 })
  luaunit.assertStrContains(w:toStringClouds(veafWeatherUnitSystem.Systems.Faa, false), "No clouds")
end

function TestVeafWeatherCloudsString:test_scattered_clouds_asl()
  -- DCS density=3 → Scattered, base=2000m
  local w = weatherInstance({ Clouds = { Density = 3, BaseMeters = 2000 }, AltitudeMeter = 0 })
  local s = w:toStringClouds(veafWeatherUnitSystem.Systems.Faa, false)
  luaunit.assertStrContains(s, "Scattered")
  luaunit.assertStrContains(s, "ASL")
end

function TestVeafWeatherCloudsString:test_broken_clouds()
  -- DCS density=5 → _cloudDensityOktas maps to Broken (3)
  local w = weatherInstance({ Clouds = { Density = 5, BaseMeters = 2000 }, AltitudeMeter = 0 })
  luaunit.assertStrContains(w:toStringClouds(veafWeatherUnitSystem.Systems.Faa, false), "Broken")
end

function TestVeafWeatherCloudsString:test_overcast_clouds()
  -- DCS density=7 → Overcast (4)
  local w = weatherInstance({ Clouds = { Density = 7, BaseMeters = 2000 }, AltitudeMeter = 0 })
  luaunit.assertStrContains(w:toStringClouds(veafWeatherUnitSystem.Systems.Faa, false), "Overcast")
end

function TestVeafWeatherCloudsString:test_few_clouds()
  -- DCS density=1 → Few (1)
  local w = weatherInstance({ Clouds = { Density = 1, BaseMeters = 2000 }, AltitudeMeter = 0 })
  luaunit.assertStrContains(w:toStringClouds(veafWeatherUnitSystem.Systems.Faa, false), "Few")
end

function TestVeafWeatherCloudsString:test_height_mode_shows_agl()
  local w = weatherInstance({ Clouds = { Density = 3, BaseMeters = 2000 }, AltitudeMeter = 0 })
  luaunit.assertStrContains(w:toStringClouds(veafWeatherUnitSystem.Systems.Faa, true), "AGL")
end

-- ============================================================================
-- TestVeafWeatherVisibility
-- ============================================================================
TestVeafWeatherVisibility = {}

function TestVeafWeatherVisibility:setUp()
  dcs_mocks.reset()
end

function TestVeafWeatherVisibility:test_high_visibility_non_empty()
  local w = weatherInstance({ VisibilityMeters = 15000, VisibilityAffect = 0, Dust = false, Precipitation = false })
  local s = w:toStringVisibility(veafWeatherUnitSystem.Systems.Faa)
  luaunit.assertTrue(#s > 0)
end

function TestVeafWeatherVisibility:test_fog_suffix()
  -- VisibilityAffect=1 → Fog
  local w = weatherInstance({ VisibilityMeters = 1000, VisibilityAffect = 1, Dust = false, Precipitation = false })
  luaunit.assertStrContains(w:toStringVisibility(veafWeatherUnitSystem.Systems.Faa), "fog")
end

function TestVeafWeatherVisibility:test_haze_suffix()
  -- VisibilityAffect=3 → Haze
  local w = weatherInstance({ VisibilityMeters = 5000, VisibilityAffect = 3, Dust = false, Precipitation = false })
  luaunit.assertStrContains(w:toStringVisibility(veafWeatherUnitSystem.Systems.Faa), "haze")
end

function TestVeafWeatherVisibility:test_mist_suffix()
  -- VisibilityAffect=2 → Mist
  local w = weatherInstance({ VisibilityMeters = 3000, VisibilityAffect = 2, Dust = false, Precipitation = false })
  luaunit.assertStrContains(w:toStringVisibility(veafWeatherUnitSystem.Systems.Faa), "mist")
end

function TestVeafWeatherVisibility:test_dust_suffix()
  local w = weatherInstance({ VisibilityMeters = 2000, VisibilityAffect = 0, Dust = true, Precipitation = false })
  luaunit.assertStrContains(w:toStringVisibility(veafWeatherUnitSystem.Systems.Faa), "dust")
end

function TestVeafWeatherVisibility:test_precipitation_suffix()
  local w = weatherInstance({ VisibilityMeters = 5000, VisibilityAffect = 0, Dust = false, Precipitation = true })
  luaunit.assertStrContains(w:toStringVisibility(veafWeatherUnitSystem.Systems.Faa), "precipitations")
end

-- ============================================================================
-- TestVeafWeatherSunTime
-- ============================================================================
TestVeafWeatherSunTime = {}

function TestVeafWeatherSunTime:setUp()
  dcs_mocks.reset()
  env.mission.date = { Day = 1, Month = 1, Year = 2024 }
  env.mission.theatre = "Caucasus"
end

function TestVeafWeatherSunTime:test_bZulu_only()
  local w = weatherInstance({})
  local dt = { hour = 6, min = 30, sec = 0, day = 1, month = 1, year = 2024, yday = 1 }
  local s = w:toStringSunTime(dt, true, false)
  luaunit.assertStrContains(s, "06:30Z")
end

function TestVeafWeatherSunTime:test_neither_flag_returns_empty()
  local w = weatherInstance({})
  local dt = { hour = 6, min = 30, sec = 0, day = 1, month = 1, year = 2024, yday = 1 }
  local s = w:toStringSunTime(dt, false, false)
  luaunit.assertEquals(s, "")
end

function TestVeafWeatherSunTime:test_bZulu_and_bLocal()
  local w = weatherInstance({})
  local dt = { hour = 6, min = 30, sec = 0, day = 1, month = 1, year = 2024, yday = 1 }
  local s = w:toStringSunTime(dt, true, true)
  -- both flags: format is "<zulu>Z - <local>L"
  luaunit.assertStrContains(s, "Z")
  luaunit.assertStrContains(s, "L")
end

-- ============================================================================
-- TestVeafWeatherSlice
-- ============================================================================
TestVeafWeatherSlice = {}

function TestVeafWeatherSlice:setUp()
  dcs_mocks.reset()
end

function TestVeafWeatherSlice:test_toStringSlice_returns_nonempty()
  local w = weatherInstance({ MagneticDeclination = 0 })
  local slice = {
    AltitudeMeters = 3000,
    WindDirection = 270,
    WindSpeedMps = 12,
    TemperatureCelcius = 5,
    PressureHpa = 900,
  }
  local s = w:toStringSlice(slice, veafWeatherUnitSystem.Systems.Faa, false)
  luaunit.assertTrue(#s > 0)
end

-- ============================================================================
-- TestVeafWeatherToString
-- ============================================================================
TestVeafWeatherToString = {}

function TestVeafWeatherToString:setUp()
  dcs_mocks.reset()
  env.mission.date = { Day = 1, Month = 1, Year = 2024 }
  env.mission.theatre = "Caucasus"
end

function TestVeafWeatherToString:test_toString_returns_nonempty()
  local w = weatherInstance({
    WindDirection = 270,
    WindSpeedMps = 5,
    VisibilityMeters = 10000,
    VisibilityAffect = 0,
    Dust = false,
    Precipitation = false,
    Clouds = { Density = 3, BaseMeters = 2000 },
    AltitudeMeter = 0,
    TemperatureCelcius = 15,
    DewPointCelcius = 8,
    QnhHpa = 1013,
    QfeHpa = 1010,
    SunriseZulu = { hour = 5, min = 30, sec = 0, day = 1, month = 1, year = 2024, yday = 1 },
    SunsetZulu = { hour = 17, min = 30, sec = 0, day = 1, month = 1, year = 2024, yday = 1 },
    WeatherSlices = {},
    MagneticDeclination = 0,
  })
  local s = w:toString(veafWeatherUnitSystem.Systems.Faa, false)
  luaunit.assertTrue(#s > 0)
  luaunit.assertStrContains(s, "Wind")
  luaunit.assertStrContains(s, "Sunrise")
end

-- ============================================================================
-- TestVeafWeatherToStringAtis
-- ============================================================================
TestVeafWeatherToStringAtis = {}

function TestVeafWeatherToStringAtis:setUp()
  dcs_mocks.reset()
  env.mission.date = { Day = 1, Month = 1, Year = 2024 }
  env.mission.theatre = "Caucasus"
end

function TestVeafWeatherToStringAtis:test_cavok_path()
  -- CAVOK: visibility ≥ 10000m, no precipitation, no dust, cloud base ≥ 1524m (≥ 5000ft)
  local w = weatherInstance({
    WindDirection = 090,
    WindSpeedMps = 8,
    VisibilityMeters = 15000,
    VisibilityAffect = 0,
    Dust = false,
    Precipitation = false,
    Clouds = { Density = 3, BaseMeters = 2000 },
    AltitudeMeter = 0,
    TemperatureCelcius = 20,
    DewPointCelcius = 10,
    QnhHpa = 1013,
    SunriseZulu = { hour = 5, min = 30, sec = 0, day = 1, month = 1, year = 2024, yday = 1 },
    SunsetZulu = { hour = 17, min = 30, sec = 0, day = 1, month = 1, year = 2024, yday = 1 },
    Vec3 = { x = 0, y = 0, z = 0 },
    AbsTime = 43200,
    MagneticDeclination = 0,
  })
  local s = w:toStringAtis(veafWeatherUnitSystem.Systems.Faa)
  luaunit.assertStrContains(s, "CAVOK")
end

function TestVeafWeatherToStringAtis:test_non_cavok_path()
  -- Non-CAVOK: low cloud base (1000m ≈ 3280ft < 5000ft)
  local w = weatherInstance({
    WindDirection = 180,
    WindSpeedMps = 3,
    VisibilityMeters = 3000,
    VisibilityAffect = 0,
    Dust = false,
    Precipitation = false,
    Clouds = { Density = 3, BaseMeters = 1000 },
    AltitudeMeter = 0,
    TemperatureCelcius = 10,
    DewPointCelcius = 8,
    QnhHpa = 1005,
    SunriseZulu = { hour = 5, min = 30, sec = 0, day = 1, month = 1, year = 2024, yday = 1 },
    SunsetZulu = { hour = 17, min = 30, sec = 0, day = 1, month = 1, year = 2024, yday = 1 },
    Vec3 = { x = 0, y = 0, z = 0 },
    AbsTime = 43200,
    MagneticDeclination = 0,
  })
  local s = w:toStringAtis(veafWeatherUnitSystem.Systems.Faa)
  luaunit.assertNotStrContains(s, "CAVOK")
  luaunit.assertStrContains(s, "Wind")
end

-- ============================================================================
-- veafWeatherAtis — the vanished-airbase path (FIX-ATIS-NIL-MESSAGE)
--
-- Credit: MacFlorent, PR #303. His crash fix for issue #302 landed independently, but the idea kept
-- here is the other one: when the airbase's DCS object is gone there is no weather to report, and the
-- pilot must get a sentence rather than a nil travelling on into trigger.action.outTextForUnit.
--
-- This path had NO test coverage at all, which is how the gap survived a guard being added next to it.
-- ============================================================================
TestVeafWeatherAtisVanishedAirbase = {}

function TestVeafWeatherAtisVanishedAirbase:setUp()
  dcs_mocks.reset()
  veafWeatherAtis.ListInEffect = {}
  -- This suite deliberately loads the minimum (veaf, veafTime, veafI18n, veafWeather), so veafAirbases
  -- is absent. Stub it rather than pulling the module in: what is under test is what veafWeather does
  -- with the answer, not how the nearest airbase is found.
  self._hadAirbases = veafAirbases ~= nil
  self._savedAirbases = veafAirbases
  veafAirbases = veafAirbases or {}
  self._savedGetNearest = veafAirbases.getNearestAirbase
  dcs_mocks.addUnit("Player1", {})
end

function TestVeafWeatherAtisVanishedAirbase:tearDown()
  if self._hadAirbases then
    veafAirbases.getNearestAirbase = self._savedGetNearest
  else
    veafAirbases = self._savedAirbases
  end
  veafWeatherAtis.ListInEffect = {}
end

--- An airbase whose DCS object reports it no longer exists — a sunk carrier is the canonical case.
function TestVeafWeatherAtisVanishedAirbase:_vanished()
  return {
    Name = "CVN-75 Truman",
    DcsAirbase = {
      isExist = function()
        return false
      end,
      getPoint = function()
        error("getPoint on a destroyed airbase — exactly the crash issue #302 reported")
      end,
    },
  }
end

function TestVeafWeatherAtisVanishedAirbase:test_getAtis_returns_nil_rather_than_raising()
  local ok, result = pcall(veafWeatherAtis.getAtis, self:_vanished())
  luaunit.assertTrue(ok, "a vanished airbase must not raise out of getAtis")
  luaunit.assertNil(result)
end

function TestVeafWeatherAtisVanishedAirbase:test_getAtisString_returns_nil()
  luaunit.assertNil(veafWeatherAtis.getAtisString(self:_vanished()))
end

function TestVeafWeatherAtisVanishedAirbase:test_the_pilot_gets_words_not_nothing()
  -- The defect this pins: nil used to be handed to veaf.outTextForUnit and on to DCS, which raises.
  veafAirbases.getNearestAirbase = function()
    return self:_vanished()
  end
  local ok = pcall(veafWeather.messageAtcClosestAirbase, "Player1", true)
  luaunit.assertTrue(ok, "asking for ATIS at a vanished airbase must not raise")
  luaunit.assertEquals(#dcs_mocks.messages, 1, "the pilot must be told something")
  -- Plain find, not assertStrContains: the hyphen in "CVN-75" is a Lua pattern quantifier, and the
  -- assertion helper matches as a pattern — so it failed on a message that was in fact correct.
  luaunit.assertNotNil(
    string.find(dcs_mocks.messages[1].text, "CVN-75 Truman", 1, true),
    "the message must name the airbase, got: " .. tostring(dcs_mocks.messages[1].text)
  )
end

function TestVeafWeatherAtisVanishedAirbase:test_the_message_is_translated_not_hardcoded()
  -- MacFlorent's version hardcoded English. The key must resolve through the catalogue, so a missing
  -- entry shows up here rather than shipping the raw key to a pilot.
  local text = veaf.t("weather.atis_unavailable", "Batumi")
  luaunit.assertNotEquals(text, "weather.atis_unavailable", "the i18n key must exist in the catalogue")
  luaunit.assertNotNil(string.find(text, "Batumi", 1, true))
end

-- ============================================================================
-- TestVeafWeatherRemoteFogKey -- SECREV-2 / VMR-042
-- ============================================================================
--- The remote `fog` command indexes veafWeather with a key the pilot supplies. It was reported as a
--- missing whitelist; measured, `:upper()` already narrows the reachable keys to the all-caps ones,
--- and every all-caps key on veafWeather is a FOG_* preset -- so it was not exploitable as reported.
--- What these tests pin is the fragility underneath: the first all-caps constant that is not a fog
--- object would have turned the command into a Lua error on a pilot's request.
TestVeafWeatherRemoteFogKey = {}

function TestVeafWeatherRemoteFogKey:setUp()
  self.activated = nil
  self.pilot = { name = "Player1", level = veafSecurity.LEVEL_SENIOR_PILOT }
  self.originalSetAndActivateFog = veafWeather.setAndActivateFog
  veafWeather.setAndActivateFog = function(fogObject)
    self.activated = fogObject
  end
end

function TestVeafWeatherRemoteFogKey:tearDown()
  veafWeather.setAndActivateFog = self.originalSetAndActivateFog
  veafWeather.NOT_A_FOG = nil
  veaf.SecurityDisabled = false
end

function TestVeafWeatherRemoteFogKey:_run(command)
  return veafWeather.executeCommandFromRemote({ self.pilot, "Player1", "Unit1", command })
end

function TestVeafWeatherRemoteFogKey:test_a_known_preset_is_still_accepted()
  local handled = self:_run("fog fog_static_heavy")

  luaunit.assertTrue(handled, "a real preset must still be applied")
  luaunit.assertEquals(self.activated, veafWeather.FOG_STATIC_HEAVY)
end

--- FIX-DOC-REVIEW-CODE-DEFECTS ticket 03: any listed pilot changed the fog for everybody.
function TestVeafWeatherRemoteFogKey:test_a_pilot_below_the_menu_level_is_refused_and_told()
  self.pilot.level = veafSecurity.LEVEL_KNOWN_PILOT
  local savedAnswer, answers = veafRemote.answerPilot, {}
  veafRemote.answerPilot = function(unitName, message)
    table.insert(answers, { unitName, message })
  end
  local handled = self:_run("fog fog_static_heavy")
  veafRemote.answerPilot = savedAnswer

  luaunit.assertFalse(handled)
  luaunit.assertNil(self.activated)
  luaunit.assertEquals(answers, { { "Unit1", veaf.t("weather.fog_level_required", 10, 1) } })
end

--- In a group, the group's level counts as it does in the menu: its lowest pilot, or its elevation.
function TestVeafWeatherRemoteFogKey:test_the_group_level_applies_when_the_pilot_sits_in_a_unit()
  local savedGroup, savedLevel = veafSecurity.getGroupIdForUnit, veafSecurity.getEffectiveGroupLevel
  local groupLevel = veafSecurity.LEVEL_KNOWN_PILOT
  veafSecurity.getGroupIdForUnit = function()
    return 12
  end
  veafSecurity.getEffectiveGroupLevel = function()
    return groupLevel
  end
  local refused = self:_run("fog fog_static_heavy")
  groupLevel = veafSecurity.LEVEL_SENIOR_PILOT
  self.pilot.level = 0
  local accepted = self:_run("fog fog_static_heavy")
  veafSecurity.getGroupIdForUnit, veafSecurity.getEffectiveGroupLevel = savedGroup, savedLevel
  luaunit.assertFalse(refused)
  luaunit.assertTrue(accepted)
end

function TestVeafWeatherRemoteFogKey:test_security_switched_off_opens_the_fog()
  self.pilot.level = -1
  veaf.SecurityDisabled = true
  luaunit.assertTrue(self:_run("fog fog_static_heavy"))
end

function TestVeafWeatherRemoteFogKey:test_an_unknown_key_is_refused_without_activating_anything()
  local handled = self:_run("fog no_such_preset")

  luaunit.assertFalse(handled, "an unknown fog name must not be reported as handled")
  luaunit.assertNil(self.activated)
end

function TestVeafWeatherRemoteFogKey:test_an_all_caps_key_that_is_not_a_fog_object_is_refused()
  -- setAndActivateFog is stubbed here, so what this pins is that a non-fog value never *reaches* it
  -- -- which is the guard's job. The real function would call fogObject:enable() on whatever it got.
  veafWeather.NOT_A_FOG = { "some other constant" }

  local handled = self:_run("fog not_a_fog")

  luaunit.assertFalse(handled, "an all-caps key that is not a fog preset must not be reported handled")
  luaunit.assertNil(self.activated, "a non-fog value must never be passed on for activation")
end

-- ============================================================================
-- TestVeafWeatherFogMenuWiring -- FIX-DOCAUDIT-CODE 03
-- ============================================================================
--- The "animated NO fog" entries all passed `veafWeather.FOG_ANIMATED_5_NO` -- a constant that does
--- not exist, since the generated names carry the `M` (`FOG_ANIMATED_5M_NO`). So seven menu entries
--- handed `nil` to their handler, and even had the name been right, all seven would have applied the
--- 5-minute preset.
---
--- These assertions are **enumerated from the menu-building code**, not sampled: the real
--- `buildRadioMenu` runs against a recording stub, and every command it wires to
--- `setAndActivateFog` is checked. A future entry with a mistyped constant fails here by name.
TestVeafWeatherFogMenuWiring = {}

function TestVeafWeatherFogMenuWiring:setUp()
  self.commands = {}
  local recorded = self.commands
  local record = function(title, _path, method, parameters)
    table.insert(recorded, { title = title, method = method, parameters = parameters })
  end
  self.originalVeafRadio = veafRadio
  veafRadio = {
    USAGE_ForAll = 0,
    USAGE_ForGroup = 1,
    addMenu = function(title)
      return { title = title }
    end,
    addRootMenu = function(key, side)
      return veafRadio.addSubMenu(veaf.t(key), nil, side)
    end,
    addSubMenu = function(title)
      return { title = title }
    end,
    addCommandToSubmenu = record,
    addSecuredCommandToSubmenu = record,
  }
end

function TestVeafWeatherFogMenuWiring:tearDown()
  veafRadio = self.originalVeafRadio
  veafWeather.rootPath = nil
end

--- Every command wired to setAndActivateFog, with its declared parameter.
function TestVeafWeatherFogMenuWiring:_fogCommands()
  veafWeather.buildRadioMenu()
  local fogCommands = {}
  for _, command in ipairs(self.commands) do
    if command.method == veafWeather.setAndActivateFog then
      table.insert(fogCommands, command)
    end
  end
  return fogCommands
end

function TestVeafWeatherFogMenuWiring:test_the_menu_wires_fog_commands_at_all()
  -- A guard on the harness itself: if the stub stopped recording, the sweep below would pass
  -- vacuously. 6 static + 4 dynamic + 7 durations x 6 = 52 at the time of writing.
  luaunit.assertTrue(#self:_fogCommands() >= 40, "the fog menu must wire a fog preset per entry")
end

function TestVeafWeatherFogMenuWiring:test_every_fog_menu_entry_passes_an_existing_preset()
  for _, command in ipairs(self:_fogCommands()) do
    luaunit.assertNotNil(command.parameters, "fog menu entry '" .. tostring(command.title) .. "' passes nil")
  end
end

function TestVeafWeatherFogMenuWiring:test_every_fog_menu_entry_passes_the_preset_it_advertises()
  -- The entry's title is read off the preset, so a title that disagrees with the parameter's own
  -- name means the entry applies a *different* preset than the one the pilot clicked.
  for _, command in ipairs(self:_fogCommands()) do
    luaunit.assertEquals(
      command.parameters and command.parameters:getTitle(),
      command.title,
      "fog menu entry '" .. tostring(command.title) .. "' applies another preset"
    )
  end
end

-- ============================================================================
-- FIX-DEMO-RECETTE-FINDINGS 02 -- the fog commands were English literals in a French mission
-- ============================================================================
--- Enumerated from the real `buildRadioMenu`, like the wiring sweep above: every fog command and every
--- fog submenu, in both languages.
TestVeafWeatherFogMenuTranslation = {}

function TestVeafWeatherFogMenuTranslation:setUp()
  self.titles = {}
  self.fogCommands = {}
  local titles, fogCommands = self.titles, self.fogCommands
  local record = function(title, _path, method, parameters)
    table.insert(titles, title)
    if method == veafWeather.setAndActivateFog then
      table.insert(fogCommands, { title = title, parameters = parameters })
    end
  end
  self.originalVeafRadio = veafRadio
  self.originalLanguage = veaf.config.language
  veafRadio = {
    USAGE_ForAll = 0,
    USAGE_ForGroup = 1,
    addMenu = function(title)
      table.insert(titles, title)
      return { title = title }
    end,
    addRootMenu = function(key, side)
      return veafRadio.addSubMenu(veaf.t(key), nil, side)
    end,
    addSubMenu = function(title)
      table.insert(titles, title)
      return { title = title }
    end,
    addCommandToSubmenu = record,
    addSecuredCommandToSubmenu = record,
  }
end

function TestVeafWeatherFogMenuTranslation:tearDown()
  veafRadio = self.originalVeafRadio
  veaf.config.language = self.originalLanguage
  veafWeather.rootPath = nil
end

function TestVeafWeatherFogMenuTranslation:_build(language)
  veaf.config.language = language
  veafWeather.buildRadioMenu()
end

function TestVeafWeatherFogMenuTranslation:test_no_english_fog_title_is_left_in_french()
  self:_build("fr")
  luaunit.assertTrue(#self.fogCommands >= 40, "the harness must see the fog commands")
  for _, title in ipairs(self.titles) do
    luaunit.assertNil(title:lower():find("fog", 1, true), "English fog title in a French menu: " .. title)
  end
end

function TestVeafWeatherFogMenuTranslation:test_french_titles_read_as_french()
  self:_build("fr")
  local seen = {}
  for _, title in ipairs(self.titles) do
    seen[title] = true
  end
  luaunit.assertTrue(seen["Brouillard dynamique ÉPAIS"])
  luaunit.assertTrue(seen["Brouillard statique LÉGER BAS"])
  luaunit.assertTrue(seen["Brouillard animé MOYEN sur 5 minutes"])
  -- one minute, singular: the submenu used to say « sur 1 minutes »
  luaunit.assertTrue(seen["Brouillard animé sur 1 minute"])
  luaunit.assertTrue(seen["Brouillard animé ÉPAIS sur 1 minute"])
end

--- In English the titles stay the names the presets always had (now with « 1 minute » singular).
function TestVeafWeatherFogMenuTranslation:test_english_titles_are_the_preset_names()
  self:_build("en")
  for _, command in ipairs(self.fogCommands) do
    luaunit.assertEquals(command.title, command.parameters.name)
  end
  local seen = {}
  for _, title in ipairs(self.titles) do
    seen[title] = true
  end
  luaunit.assertTrue(seen["Animated fog over 1 minute"])
  luaunit.assertTrue(seen["Animated HEAVY fog over 1 minute"])
  luaunit.assertTrue(seen["Static NO fog"])
end

-- ============================================================================
-- Run
-- ============================================================================
-- ============================================================================
-- FEAT-SLOT-WELCOME-BRIEF — greeting a pilot who takes a slot (#301)
--
-- A correction to the lot's own PRD belongs here, because it is what these tests do *not* cover: the PRD
-- calls the runway-from-wind "the only real computation here" and says nothing decides it. It was already
-- written and shipped — `veafAirbase:getRunwayInService` picks the best-headwind runway end and the ATIS
-- has been using it. So there is nothing to test there, and what is tested is the part that was missing:
-- the trigger, the airbase, the message, and the switch.
-- ============================================================================
TestVeafWeatherWelcomeBrief = {}

function TestVeafWeatherWelcomeBrief:setUp()
  self._savedEnabled = veafWeather.welcomeBriefEnabled
  self._savedOutForGroup = trigger.action.outTextForGroup
  self._savedNearest = veafAirbases.getNearestAirbase
  self._savedCreate = veafWeatherData.create
  self._savedSchedule = veaf.scheduleFunction
  self._savedGetByName = Unit.getByName

  self.messages = {}
  self.scheduled = {}
  veafWeather.welcomeBriefEnabled = true
  -- Cleared between tests, or the once-per-slot rule makes the second test in a row see nothing.
  veafWeather.briefedUnits = {}
  -- `isHumanUnit` reads this table. Registering the pilot here is what makes a BIRTH event brief him,
  -- which is the path single player actually takes.
  self._savedHumans = veafMissionDb.humansByName
  veafMissionDb.humansByName = { Chevy11 = {}, Chevy21 = {} }

  trigger.action.outTextForGroup = function(groupId, text, duration)
    table.insert(self.messages, { groupId = groupId, text = text, duration = duration })
  end
  veaf.scheduleFunction = function(fn, args, when)
    table.insert(self.scheduled, { fn = fn, args = args, when = when })
  end
end

function TestVeafWeatherWelcomeBrief:tearDown()
  veafWeather.welcomeBriefEnabled = self._savedEnabled
  trigger.action.outTextForGroup = self._savedOutForGroup
  veafAirbases.getNearestAirbase = self._savedNearest
  veafWeatherData.create = self._savedCreate
  veaf.scheduleFunction = self._savedSchedule
  Unit.getByName = self._savedGetByName
  veafMissionDb.humansByName = self._savedHumans
end

--- A unit the player just took, with only what the brief touches.
function TestVeafWeatherWelcomeBrief:_unit(name)
  return {
    getName = function()
      return name or "Chevy11"
    end,
    isExist = function()
      return true
    end,
    getPoint = function()
      return { x = 0, y = 0, z = 0 }
    end,
    getGroup = function()
      return {
        getID = function()
          return 77
        end,
      }
    end,
  }
end

--- An airbase of the given category, answering a runway for whatever wind it is given.
function TestVeafWeatherWelcomeBrief:_airbase(category, runway)
  self.askedWind = nil
  local test = self
  return {
    Name = "Kobuleti",
    DisplayName = "Kobuleti",
    Category = category,
    DcsAirbase = {
      getPoint = function()
        return { x = 0, y = 0, z = 0 }
      end,
      getID = function()
        return 24
      end,
    },
    getRunwayInServiceString = function(_, wind)
      test.askedWind = wind
      return runway
    end,
  }
end

--- Stub the weather so the brief has something to report, with a known wind direction.
function TestVeafWeatherWelcomeBrief:_weather(windDirection)
  veafWeatherData.create = function()
    return {
      WindDirection = windDirection or 270,
      toStringAtis = function()
        return "WIND 270/10 QNH 1013"
      end,
    }
  end
end

function TestVeafWeatherWelcomeBrief:_arrange(category, runway, windDirection)
  local airbase = self:_airbase(category or Airbase.Category.AIRDROME, runway or "13")
  veafAirbases.getNearestAirbase = function()
    return airbase
  end
  self:_weather(windDirection)
  return airbase
end

-- ── the message ─────────────────────────────────────────────────────────────

function TestVeafWeatherWelcomeBrief:test_it_names_the_airbase_the_runway_and_the_weather()
  self:_arrange()
  local brief = veafWeather.buildWelcomeBrief(self:_unit())
  luaunit.assertNotNil(brief)
  luaunit.assertNotNil(brief:find("Kobuleti", 1, true))
  luaunit.assertNotNil(brief:lower():find("runway in service 13", 1, true), "the runway, named: " .. brief)
  luaunit.assertNotNil(brief:find("QNH 1013", 1, true), "the weather line must be in it: " .. brief)
end

function TestVeafWeatherWelcomeBrief:test_the_runway_is_chosen_from_the_wind()
  -- The one thing the brief must not get wrong: asking for the runway without the wind would return
  -- whichever end the airbase lists first, silently.
  self:_arrange(nil, "31", 130)
  veafWeather.buildWelcomeBrief(self:_unit())
  luaunit.assertEquals(self.askedWind, 130)
end

function TestVeafWeatherWelcomeBrief:test_a_carrier_gets_no_runway_line()
  -- A ship has no runway to be in service, and asking anyway logs a "none identified" for every carrier
  -- slot taken. Its own wording rather than an empty gap.
  self:_arrange(Airbase.Category.SHIP, "13")
  local brief = veafWeather.buildWelcomeBrief(self:_unit())
  luaunit.assertNotNil(brief)
  -- On the word, not on the digits: the first version of this searched for "13" and found it inside the
  -- QNH of "1013", failing on a brief that was perfectly correct.
  luaunit.assertNil(brief:lower():find("runway", 1, true), "a carrier brief must not name a runway: " .. brief)
end

function TestVeafWeatherWelcomeBrief:test_a_helipad_gets_no_runway_line_either()
  self:_arrange(Airbase.Category.HELIPAD, "13")
  local brief = veafWeather.buildWelcomeBrief(self:_unit())
  luaunit.assertNotNil(brief)
  luaunit.assertNil(brief:lower():find("runway", 1, true))
end

function TestVeafWeatherWelcomeBrief:test_an_airbase_with_no_runway_in_service_still_gets_a_brief()
  -- The weather is worth having even when no runway can be identified; dropping the whole brief would
  -- trade a missing line for a missing message.
  self:_arrange(Airbase.Category.AIRDROME, nil)
  local brief = veafWeather.buildWelcomeBrief(self:_unit())
  luaunit.assertNotNil(brief)
  luaunit.assertNotNil(brief:find("Kobuleti", 1, true))
end

-- ── a carrier keeps no runway ────────────────────────────────────────────────
-- David's point, and a domain one rather than a wording one: a carrier turns into the wind, so what a
-- pilot taking a deck slot needs is the ship's COURSE. The first version of this feature gave him
-- nothing at all and the tests were happy with that, which is why they now assert the course.

--- A ship airbase whose vessel reports `heading` radians.
function TestVeafWeatherWelcomeBrief:_ship(heading)
  local airbase = self:_airbase(Airbase.Category.SHIP, nil)
  airbase.Name = "CVN-73"
  airbase.DisplayName = "CVN-73"
  airbase.DcsAirbase.getUnit = function()
    return { isShipUnit = true }
  end
  self._savedMistHeading = self._savedMistHeading or veaf.getHeading
  self.headingArgs = nil
  local test = self
  veaf.getHeading = function(unit, raw)
    test.headingArgs = { unit = unit, raw = raw }
    return heading
  end
  return airbase
end

function TestVeafWeatherWelcomeBrief:test_the_heading_asked_for_is_the_true_one()
  -- The message says "(true)" / "(vrai)", so the code must ask for the heading corrected to true north, and
  -- not the raw one, which is read against the grid (FIX-DOC-REVIEW-CODE-DEFECTS ticket 09).
  local airbase = self:_ship(math.rad(45))
  veafAirbases.getNearestAirbase = function()
    return airbase
  end
  self:_weather()
  veafWeather.buildWelcomeBrief(self:_unit())
  veaf.getHeading = self._savedMistHeading
  luaunit.assertNotNil(self.headingArgs, "veaf.getHeading was never called")
  luaunit.assertFalse(self.headingArgs.raw or false, "raw is the grid heading, not the true one")
end

function TestVeafWeatherWelcomeBrief:test_a_carrier_announces_its_course()
  local airbase = self:_ship(math.rad(123))
  veafAirbases.getNearestAirbase = function()
    return airbase
  end
  self:_weather()
  local brief = veafWeather.buildWelcomeBrief(self:_unit())
  veaf.getHeading = self._savedMistHeading
  luaunit.assertNotNil(brief)
  luaunit.assertNotNil(brief:lower():find("heading", 1, true), "a carrier must be given its heading: " .. brief)
  luaunit.assertNotNil(brief:find("123", 1, true), "and the heading itself: " .. brief)
end

function TestVeafWeatherWelcomeBrief:test_the_course_is_read_as_three_digits()
  -- A heading is spoken and written as three digits; "cap 9" is not a heading.
  local airbase = self:_ship(math.rad(9))
  veafAirbases.getNearestAirbase = function()
    return airbase
  end
  self:_weather()
  local brief = veafWeather.buildWelcomeBrief(self:_unit())
  veaf.getHeading = self._savedMistHeading
  luaunit.assertNotNil(brief:find("009", 1, true), "expected a three-digit heading: " .. brief)
end

function TestVeafWeatherWelcomeBrief:test_a_carrier_is_never_given_a_runway()
  local airbase = self:_ship(math.rad(90))
  veafAirbases.getNearestAirbase = function()
    return airbase
  end
  self:_weather()
  local brief = veafWeather.buildWelcomeBrief(self:_unit())
  veaf.getHeading = self._savedMistHeading
  luaunit.assertNil(brief:lower():find("runway", 1, true), "a carrier has no runway to keep: " .. brief)
end

function TestVeafWeatherWelcomeBrief:test_an_unreadable_course_falls_back_rather_than_inventing_one()
  -- A course a pilot cannot trust is worse than no course: he would fly it.
  local airbase = self:_airbase(Airbase.Category.SHIP, nil)
  airbase.DcsAirbase.getUnit = function()
    return nil
  end
  veafAirbases.getNearestAirbase = function()
    return airbase
  end
  self:_weather()
  local brief = veafWeather.buildWelcomeBrief(self:_unit())
  luaunit.assertNotNil(brief, "the weather is still worth having")
  luaunit.assertNil(brief:lower():find("heading", 1, true))
end

function TestVeafWeatherWelcomeBrief:test_a_helipad_gets_neither_runway_nor_course()
  -- No runway to align with and no course to steer.
  self:_arrange(Airbase.Category.HELIPAD, "13")
  local brief = veafWeather.buildWelcomeBrief(self:_unit())
  luaunit.assertNotNil(brief)
  luaunit.assertNil(brief:lower():find("runway", 1, true))
  luaunit.assertNil(brief:lower():find("heading", 1, true))
end

-- ── when there is nothing to say ─────────────────────────────────────────────

function TestVeafWeatherWelcomeBrief:test_no_airbase_means_no_brief()
  veafAirbases.getNearestAirbase = function()
    return nil
  end
  self:_weather()
  luaunit.assertNil(veafWeather.buildWelcomeBrief(self:_unit()))
end

function TestVeafWeatherWelcomeBrief:test_no_weather_means_no_brief()
  self:_arrange()
  veafWeatherData.create = function()
    return nil
  end
  luaunit.assertNil(veafWeather.buildWelcomeBrief(self:_unit()))
end

function TestVeafWeatherWelcomeBrief:test_a_nil_unit_is_not_a_crash()
  luaunit.assertNil(veafWeather.buildWelcomeBrief(nil))
end

-- ── the trigger ─────────────────────────────────────────────────────────────

function TestVeafWeatherWelcomeBrief:test_taking_a_slot_schedules_the_brief()
  -- Not shown at once: a pilot entering a unit is still loading his cockpit, and a message at that
  -- instant is one he never reads.
  self:_arrange()
  veafWeather.onPlayerEnterUnit({ initiator = self:_unit() })
  luaunit.assertEquals(#self.scheduled, 1)
  luaunit.assertEquals(#self.messages, 0, "nothing is shown before the delay")
end

function TestVeafWeatherWelcomeBrief:test_it_is_scheduled_by_name_not_by_unit()
  -- The unit object may be stale by the time the timer fires; a name can be resolved again.
  self:_arrange()
  veafWeather.onPlayerEnterUnit({ initiator = self:_unit("Chevy21") })
  luaunit.assertEquals(self.scheduled[1].args[1], "Chevy21")
end

function TestVeafWeatherWelcomeBrief:test_the_setting_silences_it()
  -- A mission maker running his own briefing needs this off, which is why it is a setting and not a
  -- constant.
  self:_arrange()
  veafWeather.welcomeBriefEnabled = false
  veafWeather.onPlayerEnterUnit({ initiator = self:_unit() })
  luaunit.assertEquals(#self.scheduled, 0)
end

function TestVeafWeatherWelcomeBrief:test_an_event_without_an_initiator_is_ignored()
  self:_arrange()
  veafWeather.onPlayerEnterUnit({})
  veafWeather.onPlayerEnterUnit(nil)
  luaunit.assertEquals(#self.scheduled, 0)
end

-- ── which event actually arrives ─────────────────────────────────────────────
-- The brief said nothing at all in game, on an airfield and on a carrier alike, and this is why:
-- `S_EVENT_PLAYER_ENTER_UNIT` does not fire when a single-player pilot occupies his starting slot. DCS
-- raises a birth event for him. `veafGrass` and `veafQraCore` both take both events for this exact
-- reason; the brief now does too.

-- ── the shape of the initiator a real event carries ─────────────────────────
-- The tests above hand the handler a **DCS object mock**, with `getName`. The event handler does not:
-- `transformEvent` replaces the initiator with the data table `completeUnitFromName` returns —
-- `unitName` and no methods at all. Reading `getName` alone therefore returned early on every
-- ordinary slot, before even the log line, so the 6.16.0 brief was dead on servers while these tests
-- stayed green. Diagnosed from a dedicated-server log with three sessions and not one
-- "welcome brief" line, on a mission whose pilot had flown.
--
-- These fixtures use the runtime shape. The object-mock tests above are kept: that is exactly what a
-- dynamic-slot unit looks like, and both paths have to work.

--- The initiator a callback really receives for a slot declared in the mission.
function TestVeafWeatherWelcomeBrief:_eventInitiator(name)
  return { unitName = name or "Chevy11", unitType = "F-16C_50", unitCoalition = 2 }
end

function TestVeafWeatherWelcomeBrief:test_the_data_table_a_real_event_carries_schedules_the_brief()
  self:_arrange()
  veafWeather.onPlayerEnterUnit({ initiator = self:_eventInitiator() })
  luaunit.assertEquals(#self.scheduled, 1, "an ordinary slot must be briefed; this is the server case")
  luaunit.assertEquals(self.scheduled[1].args[1], "Chevy11")
end

function TestVeafWeatherWelcomeBrief:test_a_birth_event_on_an_ordinary_slot_is_enough()
  -- The path a dedicated server takes: BIRTH, with the initiator as a data table.
  self:_arrange()
  veafWeather.onPlayerEnterUnit({
    initiator = self:_eventInitiator("Chevy21"),
    type = { id = world.event.S_EVENT_BIRTH },
  })
  luaunit.assertEquals(#self.scheduled, 1)
  luaunit.assertEquals(self.scheduled[1].args[1], "Chevy21")
end

function TestVeafWeatherWelcomeBrief:test_an_initiator_with_neither_name_is_ignored()
  self:_arrange()
  veafWeather.onPlayerEnterUnit({ initiator = { unitType = "F-16C_50" } })
  luaunit.assertEquals(#self.scheduled, 0)
end

-- ============================================================================
-- TestVeafWeatherAtcFrequencies — the welcome brief and the ATIS say how to call the tower
-- (FEAT-AIRFIELD-FREQS-IN-ATIS). The table is a stand-in for veafAirfieldFrequencies.lua, so the
-- values under test are chosen here: an airfield with every band, one with VHF only, and the
-- frequencies whose third decimal a careless format would lose.
-- ============================================================================
TestVeafWeatherAtcFrequencies = {}

function TestVeafWeatherAtcFrequencies:setUp()
  dcs_mocks.reset()
  veafWeatherAtis.ListInEffect = {}
  env.mission.theatre = "Caucasus"
  self._savedTable = veafAirfieldFrequencies
  self._savedChannels = veafAirbases.MissionChannels
  self._savedNearest = veafAirbases.getNearestAirbase
  self._savedCreate = veafWeatherData.create
  veafAirfieldFrequencies = {
    Caucasus = {
      [22] = { uhf = 260.0, vhf = 131.0, fm = 40.4, tacan = "16X" },
      [30] = { vhf = 126.525 },
      [31] = { uhf = 250.55 },
    },
  }
  veafAirbases.MissionChannels = {}
  veafWeatherData.create = function()
    return {
      WindDirection = 270,
      toStringAtis = function()
        return "WIND 270/10 QNH 1013"
      end,
    }
  end
end

function TestVeafWeatherAtcFrequencies:tearDown()
  veafAirfieldFrequencies = self._savedTable
  veafAirbases.MissionChannels = self._savedChannels
  veafAirbases.getNearestAirbase = self._savedNearest
  veafWeatherData.create = self._savedCreate
  veafWeatherAtis.ListInEffect = {}
end

--- A real veafAirbase of `category` whose DCS object answers `id`, with no runway to report; `silent` is
--- what its getRadioSilentMode() answers (a mission that silenced ATC).
function TestVeafWeatherAtcFrequencies:_airbase(id, category, silent)
  return setmetatable({
    Name = "Batumi",
    DisplayName = "Batumi",
    Category = category or Airbase.Category.AIRDROME,
    Runways = {},
    DcsAirbase = {
      getID = function()
        return id
      end,
      getRadioSilentMode = function()
        return silent == true
      end,
      isExist = function()
        return true
      end,
      getPoint = function()
        return { x = 0, y = 0, z = 0 }
      end,
      getUnit = function()
        return nil
      end,
    },
  }, veafAirbase)
end

-- ── the line ────────────────────────────────────────────────────────────────

function TestVeafWeatherAtcFrequencies:test_every_band_in_the_order_a_pilot_dials_then_the_tacan()
  luaunit.assertEquals(veafWeather.getAtcFrequenciesString(self:_airbase(22)), "Tower 260.000 UHF / 131.000 VHF / 40.400 FM — TACAN 16X")
end

function TestVeafWeatherAtcFrequencies:test_a_vhf_only_field_names_only_its_vhf()
  luaunit.assertEquals(veafWeather.getAtcFrequenciesString(self:_airbase(30)), "Tower 126.525 VHF")
end

function TestVeafWeatherAtcFrequencies:test_the_third_decimal_is_kept()
  -- 250.55 must not read 250.6, nor 126.525 read 126.53: a pilot dials what he reads.
  luaunit.assertEquals(veafWeather.getAtcFrequenciesString(self:_airbase(31)), "Tower 250.550 UHF")
end

function TestVeafWeatherAtcFrequencies:test_nothing_rather_than_an_empty_or_invented_line()
  luaunit.assertNil(veafWeather.getAtcFrequenciesString(self:_airbase(999)), "a field the table lacks")
  luaunit.assertNil(veafWeather.getAtcFrequenciesString(self:_airbase(22, Airbase.Category.SHIP)), "a ship")
  luaunit.assertNil(veafWeather.getAtcFrequenciesString(self:_airbase(22, Airbase.Category.HELIPAD)), "a helipad")
end

-- ── the mission's own channel (ticket 03) ───────────────────────────────────

function TestVeafWeatherAtcFrequencies:test_a_mission_channel_that_differs_is_given_on_its_own_line()
  veafAirbases.MissionChannels = { [22] = { alias = "Base-Batumi", title = "Batumi / 16X", uhf = 270.3, vhf = 130.3 } }
  luaunit.assertEquals(
    veafWeather.getAtcFrequenciesString(self:_airbase(22)),
    "Tower 260.000 UHF / 131.000 VHF / 40.400 FM — TACAN 16X\nMission channel Batumi / 16X: 270.300 UHF / 130.300 VHF"
  )
end

function TestVeafWeatherAtcFrequencies:test_a_mission_channel_without_a_title_is_named_by_its_alias()
  veafAirbases.MissionChannels = { [22] = { alias = "Base-Batumi", uhf = 270.3 } }
  local s = veafWeather.getAtcFrequenciesString(self:_airbase(22))
  luaunit.assertNotNil(s:find("Mission channel Base-Batumi: 270.300 UHF", 1, true), s)
end

function TestVeafWeatherAtcFrequencies:test_a_mission_channel_that_repeats_the_tower_adds_nothing()
  -- Same frequencies, or a subset of them: one line, not two.
  veafAirbases.MissionChannels = { [22] = { alias = "Base-Batumi", title = "Batumi", uhf = 260.0, vhf = 131.0 } }
  luaunit.assertEquals(veafWeather.getAtcFrequenciesString(self:_airbase(22)), "Tower 260.000 UHF / 131.000 VHF / 40.400 FM — TACAN 16X")
end

function TestVeafWeatherAtcFrequencies:test_one_band_off_is_a_different_channel()
  veafAirbases.MissionChannels = { [22] = { alias = "Base-Batumi", title = "Batumi", uhf = 260.0, vhf = 131.5 } }
  local s = veafWeather.getAtcFrequenciesString(self:_airbase(22))
  luaunit.assertNotNil(s:find("Mission channel Batumi: 260.000 UHF / 131.500 VHF", 1, true), s)
end

-- ── a mission that silenced ATC (David, 2026-10-04) ─────────────────────────
-- A silenced tower answers nobody, so its frequency is not worth giving when the mission has its own
-- channel for the field; when it has none (the common case), the DCS frequency is all there is.

function TestVeafWeatherAtcFrequencies:test_a_silenced_tower_gives_way_to_the_mission_channel()
  veafAirbases.MissionChannels = { [22] = { alias = "Base-Batumi", title = "Batumi / 16X", uhf = 270.3, vhf = 130.3 } }
  luaunit.assertEquals(
    veafWeather.getAtcFrequenciesString(self:_airbase(22, nil, true)),
    "Mission channel Batumi / 16X: 270.300 UHF / 130.300 VHF"
  )
end

function TestVeafWeatherAtcFrequencies:test_a_silenced_tower_with_no_mission_channel_still_gives_the_dcs_frequency()
  luaunit.assertEquals(
    veafWeather.getAtcFrequenciesString(self:_airbase(22, nil, true)),
    "Tower 260.000 UHF / 131.000 VHF / 40.400 FM — TACAN 16X"
  )
end

function TestVeafWeatherAtcFrequencies:test_a_silenced_tower_whose_mission_channel_repeats_it_keeps_one_line()
  veafAirbases.MissionChannels = { [22] = { alias = "Base-Batumi", title = "Batumi", uhf = 260.0 } }
  luaunit.assertEquals(
    veafWeather.getAtcFrequenciesString(self:_airbase(22, nil, true)),
    "Tower 260.000 UHF / 131.000 VHF / 40.400 FM — TACAN 16X"
  )
end

-- ── where it is said ────────────────────────────────────────────────────────

function TestVeafWeatherAtcFrequencies:test_the_welcome_brief_says_it()
  local airbase = self:_airbase(22)
  veafAirbases.getNearestAirbase = function()
    return airbase
  end
  local brief = veafWeather.buildWelcomeBrief({
    getPoint = function()
      return { x = 0, y = 0, z = 0 }
    end,
  })
  luaunit.assertNotNil(brief)
  luaunit.assertNotNil(brief:find("\nTower 260.000 UHF / 131.000 VHF / 40.400 FM — TACAN 16X", 1, true), brief)
end

function TestVeafWeatherAtcFrequencies:test_the_atis_says_it()
  local atis = veafWeatherAtis.getAtisString(self:_airbase(22))
  luaunit.assertNotNil(atis)
  luaunit.assertNotNil(atis:find("\nTower 260.000 UHF / 131.000 VHF / 40.400 FM — TACAN 16X", 1, true), atis)
end

function TestVeafWeatherAtcFrequencies:test_an_atis_with_no_tower_has_no_tower_line()
  local atis = veafWeatherAtis.getAtisString(self:_airbase(999))
  luaunit.assertNotNil(atis)
  luaunit.assertNil(atis:find("Tower", 1, true), atis)
end

-- ── who is already flying ───────────────────────────────────────────────────
-- In single player the pilot occupies his slot before the mission's scripts load, so his birth event fires
-- before this module can subscribe to anything, which is what this sweep covers.
--
-- Historical note: this sweep was added believing the timing was the whole problem. It was not — the
-- handler also rejected every event it did get, for the reason described just above. The sweep is
-- still right for single player, and it is why the feature appeared to work there.
TestVeafWeatherAlreadyFlying = {}

function TestVeafWeatherAlreadyFlying:setUp()
  self._savedEnabled = veafWeather.welcomeBriefEnabled
  self._savedHumans = veafMissionDb.humansByName
  self._savedGetByName = Unit.getByName
  self._savedSend = veafWeather.sendWelcomeBrief

  self.briefed = {}
  veafWeather.welcomeBriefEnabled = true
  veafWeather.briefedUnits = {}
  local test = self
  veafWeather.sendWelcomeBrief = function(name)
    table.insert(test.briefed, name)
  end
end

function TestVeafWeatherAlreadyFlying:tearDown()
  veafWeather.welcomeBriefEnabled = self._savedEnabled
  veafMissionDb.humansByName = self._savedHumans
  Unit.getByName = self._savedGetByName
  veafWeather.sendWelcomeBrief = self._savedSend
end

--- @param slots table name -> the player sitting in it, or nil for an empty slot
function TestVeafWeatherAlreadyFlying:_world(slots)
  veafMissionDb.humansByName = {}
  for name, _ in pairs(slots) do
    veafMissionDb.humansByName[name] = {}
  end
  Unit.getByName = function(name)
    if slots[name] == nil then
      return nil
    end
    return {
      isExist = function()
        return true
      end,
      getPlayerName = function()
        return slots[name] ~= false and slots[name] or nil
      end,
    }
  end
end

function TestVeafWeatherAlreadyFlying:test_a_pilot_already_in_his_slot_is_briefed()
  -- The single-player case, and the whole reason this function exists.
  self:_world({ Chevy11 = "David" })
  veafWeather.briefEveryoneAlreadyFlying()
  luaunit.assertEquals(self.briefed, { "Chevy11" })
end

function TestVeafWeatherAlreadyFlying:test_an_empty_slot_is_not_briefed()
  -- A mission declares its human slots whether or not anybody is in them. Briefing all of them would send
  -- a message to nobody, once per slot.
  self:_world({ Chevy11 = false })
  veafWeather.briefEveryoneAlreadyFlying()
  luaunit.assertEquals(#self.briefed, 0)
end

function TestVeafWeatherAlreadyFlying:test_a_slot_that_does_not_exist_yet_is_skipped()
  veafMissionDb.humansByName = { Ghost = {} }
  Unit.getByName = function()
    return nil
  end
  veafWeather.briefEveryoneAlreadyFlying()
  luaunit.assertEquals(#self.briefed, 0)
end

function TestVeafWeatherAlreadyFlying:test_only_the_occupied_slots_among_several()
  self:_world({ Chevy11 = "David", Chevy12 = false, Chevy21 = "Zip" })
  veafWeather.briefEveryoneAlreadyFlying()
  table.sort(self.briefed)
  luaunit.assertEquals(self.briefed, { "Chevy11", "Chevy21" })
end

function TestVeafWeatherAlreadyFlying:test_a_pilot_already_briefed_is_left_alone()
  -- The sweep and the event can both name the same pilot; he must hear the runway once.
  self:_world({ Chevy11 = "David" })
  veafWeather.briefedUnits["Chevy11"] = true
  veafWeather.briefEveryoneAlreadyFlying()
  luaunit.assertEquals(#self.briefed, 0)
end

function TestVeafWeatherAlreadyFlying:test_the_sweep_marks_them_so_the_event_does_not_repeat()
  -- The other direction of the same rule: the sweep runs first, so it is what must write the mark.
  self:_world({ Chevy11 = "David" })
  veafWeather.briefEveryoneAlreadyFlying()
  luaunit.assertTrue(veafWeather.briefedUnits["Chevy11"])
end

function TestVeafWeatherAlreadyFlying:test_the_setting_silences_the_sweep_too()
  self:_world({ Chevy11 = "David" })
  veafWeather.welcomeBriefEnabled = false
  veafWeather.briefEveryoneAlreadyFlying()
  luaunit.assertEquals(#self.briefed, 0)
end

function TestVeafWeatherAlreadyFlying:test_it_survives_a_mission_with_no_human_slots()
  -- An empty roster, not a missing one: the roster is a table from the moment the module loads, where
  -- mist.DBs.humansByName could be nil before MiST had finished starting up.
  veafMissionDb.humansByName = {}
  veafWeather.briefEveryoneAlreadyFlying()
  luaunit.assertEquals(#self.briefed, 0)
end

-- The SUBSCRIPTION, not the handler. Every test below calls `onPlayerEnterUnit` directly, so none of them
-- can tell whether the module actually asks to be told. Reverting the fix to `S_EVENT_PLAYER_ENTER_UNIT`
-- alone passed all of them — the defect was one indirection outside what they cover.
function TestVeafWeatherWelcomeBrief:test_it_subscribes_to_both_events()
  local seen = nil
  local origAdd = veafEventHandler.addCallback
  local origMenu = veafWeather.buildRadioMenu
  local origAirbases = veafAirbases.initialize
  -- veafRemote is not loaded by this suite; initialize() calls into it, so it has to exist for the call
  -- to get as far as the subscription we are here to inspect.
  local hadRemote = veafRemote ~= nil
  veafRemote = veafRemote or {}
  local origRemote = veafRemote.registerRemoteModule
  veafEventHandler.addCallback = function(name, events, fn)
    if name == "veafWeather.onPlayerEnterUnit" then
      seen = events
    end
  end
  veafWeather.buildRadioMenu = function() end
  veafAirbases.initialize = function() end
  veafRemote.registerRemoteModule = function() end

  veafWeather.initialize(true)

  veafEventHandler.addCallback = origAdd
  veafWeather.buildRadioMenu = origMenu
  veafAirbases.initialize = origAirbases
  veafRemote.registerRemoteModule = origRemote
  if not hadRemote then
    veafRemote = nil
  end

  luaunit.assertNotNil(seen, "the brief must register a callback at all")
  local found = {}
  for _, e in ipairs(seen) do
    found[e] = true
  end
  luaunit.assertTrue(found["S_EVENT_BIRTH"], "a single-player pilot arrives as a birth event")
  luaunit.assertTrue(found["S_EVENT_PLAYER_ENTER_UNIT"], "a multiplayer pilot arrives as this one")
end

function TestVeafWeatherWelcomeBrief:test_initialize_also_sweeps_who_is_already_flying()
  -- The wiring again, and the third time today that a mutation found this same hole: every test of the
  -- sweep calls it directly, so none of them notices if nothing ever calls it. Removing the scheduling
  -- passed all eight.
  local scheduledFns = {}
  local origAdd = veafEventHandler.addCallback
  local origMenu = veafWeather.buildRadioMenu
  local origAirbases = veafAirbases.initialize
  local hadRemote = veafRemote ~= nil
  veafRemote = veafRemote or {}
  local origRemote = veafRemote.registerRemoteModule
  local origSchedule = veaf.scheduleFunction
  veafEventHandler.addCallback = function() end
  veafWeather.buildRadioMenu = function() end
  veafAirbases.initialize = function() end
  veafRemote.registerRemoteModule = function() end
  veaf.scheduleFunction = function(fn)
    table.insert(scheduledFns, fn)
  end

  veafWeather.initialize(true)

  veafEventHandler.addCallback = origAdd
  veafWeather.buildRadioMenu = origMenu
  veafAirbases.initialize = origAirbases
  veafRemote.registerRemoteModule = origRemote
  veaf.scheduleFunction = origSchedule
  if not hadRemote then
    veafRemote = nil
  end

  local found = false
  for _, fn in ipairs(scheduledFns) do
    if fn == veafWeather.briefEveryoneAlreadyFlying then
      found = true
    end
  end
  luaunit.assertTrue(found, "initialize must schedule the sweep, or single player is never briefed")
end

function TestVeafWeatherWelcomeBrief:test_the_setting_off_subscribes_to_nothing()
  -- The other half: silenced means not even listening, rather than listening and discarding.
  local seen = nil
  local origAdd = veafEventHandler.addCallback
  local origMenu = veafWeather.buildRadioMenu
  local origAirbases = veafAirbases.initialize
  -- veafRemote is not loaded by this suite; initialize() calls into it, so it has to exist for the call
  -- to get as far as the subscription we are here to inspect.
  local hadRemote = veafRemote ~= nil
  veafRemote = veafRemote or {}
  local origRemote = veafRemote.registerRemoteModule
  veafEventHandler.addCallback = function(name, events)
    if name == "veafWeather.onPlayerEnterUnit" then
      seen = events
    end
  end
  veafWeather.buildRadioMenu = function() end
  veafAirbases.initialize = function() end
  veafRemote.registerRemoteModule = function() end

  veafWeather.initialize(false)

  veafEventHandler.addCallback = origAdd
  veafWeather.buildRadioMenu = origMenu
  veafAirbases.initialize = origAirbases
  veafRemote.registerRemoteModule = origRemote
  if not hadRemote then
    veafRemote = nil
  end
  luaunit.assertNil(seen)
end

function TestVeafWeatherWelcomeBrief:test_a_birth_event_briefs_a_human()
  -- The single-player path, and the one that was missing entirely.
  self:_arrange()
  veafWeather.onPlayerEnterUnit({ initiator = self:_unit(), type = { id = world.event.S_EVENT_BIRTH } })
  luaunit.assertEquals(#self.scheduled, 1)
end

function TestVeafWeatherWelcomeBrief:test_a_birth_event_does_not_brief_an_ai()
  -- The cost of listening to births: every AI aircraft that spawns raises one. The human test is what
  -- keeps the brief from being sent to nobody, hundreds of times.
  self:_arrange()
  veafWeather.onPlayerEnterUnit({ initiator = self:_unit("Ai-Flight-1"), type = { id = world.event.S_EVENT_BIRTH } })
  luaunit.assertEquals(#self.scheduled, 0)
end

function TestVeafWeatherWelcomeBrief:test_player_enter_unit_briefs_even_without_the_human_table()
  -- The multiplayer path. A pilot joining a slot may not be in `humansByName` yet, so the event's own
  -- identity is taken as proof — the same exception `veafGrass` and `veafQraCore` make.
  self:_arrange()
  veafMissionDb.humansByName = {}
  veafWeather.onPlayerEnterUnit({
    initiator = self:_unit("Someone-New"),
    type = { id = world.event.S_EVENT_PLAYER_ENTER_UNIT },
  })
  luaunit.assertEquals(#self.scheduled, 1)
end

function TestVeafWeatherWelcomeBrief:test_one_brief_per_slot_even_when_both_events_arrive()
  -- Both events can name the same pilot. A runway announced twice, five seconds apart, reads as a bug.
  self:_arrange()
  veafWeather.onPlayerEnterUnit({ initiator = self:_unit(), type = { id = world.event.S_EVENT_BIRTH } })
  veafWeather.onPlayerEnterUnit({
    initiator = self:_unit(),
    type = { id = world.event.S_EVENT_PLAYER_ENTER_UNIT },
  })
  luaunit.assertEquals(#self.scheduled, 1)
end

function TestVeafWeatherWelcomeBrief:test_two_different_pilots_each_get_one()
  -- The de-duplication is per slot, not global: a second pilot must not be silenced by the first.
  self:_arrange()
  veafWeather.onPlayerEnterUnit({ initiator = self:_unit("Chevy11"), type = { id = world.event.S_EVENT_BIRTH } })
  veafWeather.onPlayerEnterUnit({ initiator = self:_unit("Chevy21"), type = { id = world.event.S_EVENT_BIRTH } })
  luaunit.assertEquals(#self.scheduled, 2)
end

-- ── sending it ──────────────────────────────────────────────────────────────

function TestVeafWeatherWelcomeBrief:test_it_goes_to_the_pilots_group_only()
  -- His airfield, his message. Broadcast to a coalition it becomes noise the moment two pilots take
  -- slots at different bases.
  self:_arrange()
  local unit = self:_unit()
  Unit.getByName = function()
    return unit
  end
  veafWeather.sendWelcomeBrief("Chevy11")
  luaunit.assertEquals(#self.messages, 1)
  luaunit.assertEquals(self.messages[1].groupId, 77)
end

function TestVeafWeatherWelcomeBrief:test_a_pilot_who_left_the_slot_gets_nothing()
  -- Ordinary rather than exceptional: the delay is long enough to jump back to spectator.
  self:_arrange()
  Unit.getByName = function()
    return nil
  end
  veafWeather.sendWelcomeBrief("Chevy11")
  luaunit.assertEquals(#self.messages, 0)
end

function TestVeafWeatherWelcomeBrief:test_nothing_to_say_sends_nothing()
  veafAirbases.getNearestAirbase = function()
    return nil
  end
  self:_weather()
  local unit = self:_unit()
  Unit.getByName = function()
    return unit
  end
  veafWeather.sendWelcomeBrief("Chevy11")
  luaunit.assertEquals(#self.messages, 0)
end

-- ============================================================================
-- FIX-UNGUARDED-DCS-LOOKUPS -- the ATC report on a pilot who is no longer there
--
-- `messageAtcClosestAirbase` took the unit name off an F10 menu entry, looked it up, and handed the
-- answer straight to `veafAirbases.getNearestAirbase`, which reads `dcsUnit:getPoint()` as its first
-- statement. Nothing checked the lookup. A pilot who died, respawned or slotted out between opening
-- the menu and choosing the item made the command raise.
--
-- Deliberately *not* stubbing `getNearestAirbase` here: the crash lives one call down, in veafAirbases,
-- and a stub would step over the very line under test.
-- ============================================================================
TestVeafWeatherAtcVanishedUnit = {}

function TestVeafWeatherAtcVanishedUnit:setUp()
  dcs_mocks.reset()
  self._logger = veaf.loggers.get(veafWeather.Id)
  self._originalWarn = self._logger.warn
  self.warned = {}
  local warned = self.warned
  self._logger.warn = function(_, text, ...)
    table.insert(warned, tostring(text))
  end
end

function TestVeafWeatherAtcVanishedUnit:tearDown()
  self._logger.warn = self._originalWarn
  dcs_mocks.reset()
end

-- The defect: `Unit.getByName` answers nil for a unit the mocks never registered, which is what DCS
-- does for a unit that is gone.
function TestVeafWeatherAtcVanishedUnit:test_a_unit_that_is_gone_does_not_raise()
  local ok, err = pcall(veafWeather.messageAtcClosestAirbase, "GhostPilot", true)
  luaunit.assertTrue(ok, string.format("messageAtcClosestAirbase raised on a unit that is gone: %s", tostring(err)))
end

function TestVeafWeatherAtcVanishedUnit:test_nobody_is_sent_a_report()
  veafWeather.messageAtcClosestAirbase("GhostPilot", true)
  luaunit.assertEquals(#dcs_mocks.messages, 0, "there is no pilot left to answer")
end

function TestVeafWeatherAtcVanishedUnit:test_the_warning_names_the_unit()
  veafWeather.messageAtcClosestAirbase("GhostPilot", true)
  local named = false
  for _, warning in ipairs(self.warned) do
    if warning:find("GhostPilot", 1, true) then
      named = true
    end
  end
  luaunit.assertTrue(named, "the warning must name the unit that could not be found")
end

-- ============================================================================
-- The documented `WEATHER.welcomeBrief: false` (FEAT-BFR-V6-SUPPORT ticket 13): the generated configuration writes
-- it with veaf.setConfig and calls initialize() without an argument, which used to ignore it.
-- ============================================================================
TestVeafWeatherWelcomeBriefSetting = {}

function TestVeafWeatherWelcomeBriefSetting:setUp()
  self.saved = {
    buildRadioMenu = veafWeather.buildRadioMenu,
    airbases = veafAirbases.initialize,
    setting = veaf.getConfig(veafWeather.Id).welcomeBrief,
    enabled = veafWeather.welcomeBriefEnabled,
  }
  self.hadRemote = veafRemote ~= nil
  veafRemote = veafRemote or {}
  self.savedRemote = veafRemote.registerRemoteModule
  veafRemote.registerRemoteModule = function() end
  veafWeather.buildRadioMenu = function() end
  veafAirbases.initialize = function() end
end

function TestVeafWeatherWelcomeBriefSetting:tearDown()
  veafWeather.buildRadioMenu = self.saved.buildRadioMenu
  veafAirbases.initialize = self.saved.airbases
  veaf.setConfig(veafWeather.Id, "welcomeBrief", self.saved.setting)
  veafWeather.welcomeBriefEnabled = self.saved.enabled
  veafRemote.registerRemoteModule = self.savedRemote
  if not self.hadRemote then
    veafRemote = nil
  end
end

function TestVeafWeatherWelcomeBriefSetting:test_the_mission_setting_switches_it_off()
  veaf.setConfig(veafWeather.Id, "welcomeBrief", false)
  veafWeather.initialize()
  luaunit.assertFalse(veafWeather.welcomeBriefEnabled)
end

function TestVeafWeatherWelcomeBriefSetting:test_without_a_setting_it_stays_on()
  veaf.setConfig(veafWeather.Id, "welcomeBrief", nil)
  veafWeather.initialize()
  luaunit.assertTrue(veafWeather.welcomeBriefEnabled)
end

function TestVeafWeatherWelcomeBriefSetting:test_an_argument_wins_over_the_setting()
  veaf.setConfig(veafWeather.Id, "welcomeBrief", false)
  veafWeather.initialize(true)
  luaunit.assertTrue(veafWeather.welcomeBriefEnabled)
end

-- ============================================================================
-- FEAT-MISSION-WIND-CHECK ticket 06: rounded speeds, the low-layer maximum, gusts as an option
-- ============================================================================
TestVeafWeatherWindCheck = {}

function TestVeafWeatherWindCheck:setUp()
  dcs_mocks.reset()
  env.mission.date = { Day = 1, Month = 1, Year = 2024 }
  env.mission.theatre = "Caucasus"
  veafWeather.announceGusts = false
end

function TestVeafWeatherWindCheck:tearDown()
  veafWeather.announceGusts = false
end

-- An airfield at 0 m with a 10 m/s surface wind from the west (blowing east).
local function atisWeather(nSurfaceMps)
  return weatherInstance({
    WindDirection = 270,
    WindSpeedMps = nSurfaceMps,
    VisibilityMeters = 15000,
    VisibilityAffect = 0,
    Dust = false,
    Precipitation = false,
    Clouds = { Density = 3, BaseMeters = 2000 },
    AltitudeMeter = 0,
    TemperatureCelcius = 20,
    DewPointCelcius = 10,
    QnhHpa = 1013,
    SunriseZulu = { hour = 5, min = 30, sec = 0, day = 1, month = 1, year = 2024, yday = 1 },
    SunsetZulu = { hour = 17, min = 30, sec = 0, day = 1, month = 1, year = 2024, yday = 1 },
    Vec3 = { x = 0, y = 0, z = 0 },
    AbsTime = 43200,
  })
end

-- A profile blowing east: nSurface at 10 m, peaking at nPeak 300 m above the ground, then back down.
local function setProfile(nSurfaceMps, nPeakMps)
  local function speedAt(y)
    if y <= 10 then
      return nSurfaceMps
    end
    local f = math.max(0, 1 - math.abs(y - 300) / 300)
    return nSurfaceMps + (nPeakMps - nSurfaceMps) * f
  end
  atmosphere.getWind = function(p)
    return { x = 0, y = 0, z = speedAt(p.y) }
  end
  atmosphere.getWindWithTurbulence = atmosphere.getWind
end

function TestVeafWeatherWindCheck:test_13_9_kt_reads_14()
  local nMps = 13.9 / veaf.mpsToKnots(1)
  luaunit.assertEquals(veafWeatherData:toStringWind(veafWeatherUnitSystem.Systems.Icao, 270, nMps, false), "270°T @ 14kts")
end

function TestVeafWeatherWindCheck:test_metres_per_second_round_too()
  luaunit.assertEquals(veafWeatherData:toStringWind(veafWeatherUnitSystem.Systems.IcaoMetric, 180, 4.6, false), "180°T @ 5m/s")
end

function TestVeafWeatherWindCheck:test_a_low_layer_peak_gives_the_max_wind_line_with_its_height()
  setProfile(10, 18.5) -- 19 kt at the surface, 36 kt 300 m (about 1000 ft) above it
  local s = atisWeather(10):toStringAtis(veafWeatherUnitSystem.Systems.Faa)
  luaunit.assertStrContains(s, "Max wind 0-2000 ft: ")
  luaunit.assertStrContains(s, "@ 36kts at 1000ft AGL")
end

function TestVeafWeatherWindCheck:test_the_max_wind_is_sampled_up_to_2000_ft()
  setProfile(10, 18.5)
  local iDirection, nSpeedMps, nHeightMeters = atisWeather(10):getLowLayerMaxWind()
  luaunit.assertEquals(iDirection, 270)
  luaunit.assertAlmostEquals(nSpeedMps, 18.5, 0.3)
  luaunit.assertAlmostEquals(nHeightMeters, 300, 20)
end

function TestVeafWeatherWindCheck:test_a_flat_profile_gives_no_max_wind_line()
  setProfile(10, 11)
  local s = atisWeather(10):toStringAtis(veafWeatherUnitSystem.Systems.Faa)
  luaunit.assertNotStrContains(s, "Max wind")
end

function TestVeafWeatherWindCheck:test_with_the_option_off_no_gust_is_announced()
  setProfile(5, 5)
  atmosphere.getWindWithTurbulence = function(_)
    return { x = 0, y = 0, z = 15 }
  end
  luaunit.assertNotStrContains(atisWeather(5):toStringAtis(veafWeatherUnitSystem.Systems.Faa), "gusting")
end

function TestVeafWeatherWindCheck:test_with_the_option_on_a_gust_shows_only_past_10_kt()
  veafWeather.announceGusts = true
  setProfile(5, 5)
  local n = 0
  atmosphere.getWindWithTurbulence = function(_)
    n = n + 1
    return { x = 0, y = 0, z = (n == 3) and 12 or 5 } -- one sample 7 m/s (14 kt) above the mean
  end
  luaunit.assertStrContains(atisWeather(5):toStringAtis(veafWeatherUnitSystem.Systems.Faa), "gusting 23kts")
  n = 0
  atmosphere.getWindWithTurbulence = function(_)
    n = n + 1
    return { x = 0, y = 0, z = (n == 3) and 9 or 5 } -- 4 m/s (8 kt) above the mean: not a gust
  end
  luaunit.assertNotStrContains(atisWeather(5):toStringAtis(veafWeatherUnitSystem.Systems.Faa), "gusting")
end

-- ----------------------------------------------------------------------------
-- veafWeather.getSurfaceWeather and veafWeather.sitacWeather (FEAT-CAMPAIGN-SITAC-WEATHER 01): the figures the
-- ATIS reads, for the campaign map. The two must never disagree, so the ATIS builds its own from the same function.
-- ----------------------------------------------------------------------------
TestVeafWeatherSitac = {}

function TestVeafWeatherSitac:setUp()
  dcs_mocks.reset()
  self.saved = {
    getWind = atmosphere.getWind,
    getWindWithTurbulence = atmosphere.getWindWithTurbulence,
    getTemperatureAndPressure = atmosphere.getTemperatureAndPressure,
    getHeight = land.getHeight,
    mission = env.mission,
  }
  self.pressurePoints = {}
  local points = self.pressurePoints
  -- an airfield 350 m above the sea: 15 °C and 1015.8 hPa at sea level under it, 6.85 °C and 970 hPa on the ground
  atmosphere.getTemperatureAndPressure = function(p)
    table.insert(points, p.y)
    if p.y == 0 then
      return 288.15, 101580
    end
    return 280, 97000
  end
  -- DCS gives the vector the air moves TO: here westward (z = east), so a wind FROM 090 true
  atmosphere.getWind = function(_)
    return { x = 0, y = 0, z = -7.7 }
  end
  atmosphere.getWindWithTurbulence = atmosphere.getWind
  land.getHeight = function(_)
    return 350
  end
  env.mission = {
    theatre = "Syria",
    date = { Day = 21, Month = 6, Year = 2024 },
    weather = { clouds = { preset = "", density = 0, base = 3000, iprecptns = 0 }, enable_dust = false },
  }
end

function TestVeafWeatherSitac:tearDown()
  atmosphere.getWind = self.saved.getWind
  atmosphere.getWindWithTurbulence = self.saved.getWindWithTurbulence
  atmosphere.getTemperatureAndPressure = self.saved.getTemperatureAndPressure
  land.getHeight = self.saved.getHeight
  env.mission = self.saved.mission
end

function TestVeafWeatherSitac:test_the_surface_weather_reads_qnh_at_sea_level_and_qfe_on_the_ground()
  local w = veafWeather.getSurfaceWeather({ x = 0, y = 0, z = 0 })
  luaunit.assertAlmostEquals(w.QnhHpa, 1015.8, 1e-9)
  luaunit.assertAlmostEquals(w.QfeHpa, 970, 1e-9)
  -- the ground is the land height plus the 1 m margin of veaf.getLandHeight
  luaunit.assertEquals(self.pressurePoints, { 351, 0 })
end

function TestVeafWeatherSitac:test_the_surface_weather_gives_the_sea_level_temperature_as_the_atis_does()
  local w = veafWeather.getSurfaceWeather({ x = 0, y = 0, z = 0 })
  luaunit.assertAlmostEquals(w.TemperatureCelcius, 15, 1e-9)
end

function TestVeafWeatherSitac:test_the_surface_wind_is_where_it_blows_from_in_true_degrees()
  local w = veafWeather.getSurfaceWeather({ x = 0, y = 0, z = 0 })
  luaunit.assertEquals(w.WindDirection, 90)
  luaunit.assertAlmostEquals(w.WindSpeedMps, 7.7, 1e-9)
end

function TestVeafWeatherSitac:test_the_atis_figures_are_the_surface_weather()
  local vec3 = { x = 0, y = 0, z = 0 }
  local w = veafWeather.getSurfaceWeather(vec3)
  local atis = veafWeatherData:create(vec3, 43200)
  luaunit.assertEquals(atis.QnhHpa, w.QnhHpa)
  luaunit.assertEquals(atis.QfeHpa, w.QfeHpa)
  luaunit.assertEquals(atis.TemperatureCelcius, w.TemperatureCelcius)
  luaunit.assertEquals(atis.WindDirection, w.WindDirection)
  luaunit.assertEquals(atis.WindSpeedMps, w.WindSpeedMps)
end

function TestVeafWeatherSitac:test_the_sitac_record_is_rounded_the_way_the_atis_prints_it()
  luaunit.assertEquals(veafWeather.sitacWeather({ x = 0, y = 0, z = 0 }), {
    qnh_hpa = 1016,
    qnh_inhg = 30.00,
    qfe_hpa = 970,
    qfe_inhg = 28.64,
    temperature_c = 15,
    wind_from_true = 90,
    wind_from_mag = 85, -- Syria: 5° east declination
    wind_kt = 15,
    wind_mps = 8,
    calm = false,
  })
end

function TestVeafWeatherSitac:test_the_sitac_record_matches_the_atis_text()
  local vec3 = { x = 0, y = 0, z = 0 }
  local record = veafWeather.sitacWeather(vec3)
  local atis = veafWeatherData:create(vec3, 43200):toStringAtis(veafWeatherUnitSystem.Systems.Icao)
  luaunit.assertStrContains(atis, string.format("%03d°M @ %dkts", record.wind_from_mag, record.wind_kt))
  luaunit.assertStrContains(atis, string.format("%dHpa", record.qnh_hpa))
  luaunit.assertStrContains(atis, string.format("%.2finHg", record.qnh_inhg))
  luaunit.assertStrContains(atis, string.format("%d°C", record.temperature_c))
  local metric = veafWeatherData:create(vec3, 43200):toStringAtis(veafWeatherUnitSystem.Systems.IcaoMetric)
  luaunit.assertStrContains(metric, string.format("%03d°M @ %dm/s", record.wind_from_mag, record.wind_mps))
end

function TestVeafWeatherSitac:test_a_wind_of_half_a_metre_per_second_is_calm_as_in_the_atis()
  atmosphere.getWind = function(_)
    return { x = 0, y = 0, z = 0.5 }
  end
  atmosphere.getWindWithTurbulence = atmosphere.getWind
  luaunit.assertTrue(veafWeather.sitacWeather({ x = 0, y = 0, z = 0 }).calm)
end

-- ----------------------------------------------------------------------------
-- FEAT-CAMPAIGN-SITAC-WEATHER 03: the runway in service and the clouds, as the ATIS gives them. The record is built
-- from the ATIS's own pieces (`veafAirbase:getRunwayInServiceString`, `veafWeatherData`), never a second computation.
-- ----------------------------------------------------------------------------
TestVeafWeatherSitacRunwayAndClouds = {}

function TestVeafWeatherSitacRunwayAndClouds:setUp()
  TestVeafWeatherSitac.setUp(self)
  self.airbase = setmetatable({
    Name = "Abu al-Duhur",
    Runways = { setmetatable({ { Number = 9, Heading = 90 }, { Number = 27, Heading = 270 } }, veafAirbaseRunway) },
  }, veafAirbase)
end

function TestVeafWeatherSitacRunwayAndClouds:tearDown()
  TestVeafWeatherSitac.tearDown(self)
end

function TestVeafWeatherSitacRunwayAndClouds:_calm()
  atmosphere.getWind = function(_)
    return { x = 0, y = 0, z = 0 }
  end
  atmosphere.getWindWithTurbulence = atmosphere.getWind
end

function TestVeafWeatherSitacRunwayAndClouds:_clouds(preset, density, base)
  env.mission.weather.clouds = { preset = preset, density = density, base = base, iprecptns = 0 }
end

function TestVeafWeatherSitacRunwayAndClouds:test_the_runway_is_the_one_the_atis_recommends()
  local vec3 = { x = 0, y = 0, z = 0 }
  local record = veafWeather.sitacWeather(vec3, self.airbase)
  local atis = veafWeatherData:create(vec3)
  luaunit.assertEquals(record.runway, self.airbase:getRunwayInServiceString(atis.WindDirection))
  luaunit.assertEquals(record.runway, "09") -- the wind blows from 090
end

function TestVeafWeatherSitacRunwayAndClouds:test_calm_wind_gives_the_runway_the_atis_gives()
  self:_calm()
  local vec3 = { x = 0, y = 0, z = 0 }
  local record = veafWeather.sitacWeather(vec3, self.airbase)
  local atis = veafWeatherData:create(vec3)
  luaunit.assertTrue(record.calm)
  luaunit.assertEquals(record.runway, self.airbase:getRunwayInServiceString(atis.WindDirection))
end

function TestVeafWeatherSitacRunwayAndClouds:test_no_airbase_or_no_runway_gives_no_runway()
  luaunit.assertNil(veafWeather.sitacWeather({ x = 0, y = 0, z = 0 }).runway)
  local bare = setmetatable({ Name = "Bare", Runways = {} }, veafAirbase)
  luaunit.assertNil(veafWeather.sitacWeather({ x = 0, y = 0, z = 0 }, bare).runway)
end

function TestVeafWeatherSitacRunwayAndClouds:test_no_clouds_gives_no_clouds_key()
  -- the ATIS says CAVOK under a clear sky; the `sitac` block still leaves `clouds` out, as its readers expect
  luaunit.assertTrue(veafWeatherData:create({ x = 0, y = 0, z = 0 }):isCavok())
  luaunit.assertNil(veafWeather.sitacWeather({ x = 0, y = 0, z = 0 }, self.airbase).clouds)
end

function TestVeafWeatherSitacRunwayAndClouds:test_clouds_give_the_atis_coverage_and_height_above_the_ground()
  -- manual layer: density 6/10 -> 5 oktas -> broken; base 1722 m above the sea, the ground is 351 m (1371 m: 4500 ft)
  self:_clouds("", 6, 1722)
  local vec3 = { x = 0, y = 0, z = 0 }
  local record = veafWeather.sitacWeather(vec3, self.airbase)
  local atis = veafWeatherData:create(vec3)
  luaunit.assertStrContains(atis:toStringClouds(veafWeatherUnitSystem.Systems.Faa, true), "Broken clouds @ 4500ft AGL")
  luaunit.assertEquals(record.clouds, { coverage = "BKN", base_ft = 4500 })
end

function TestVeafWeatherSitacRunwayAndClouds:test_every_coverage_the_atis_words_has_its_code()
  local codes = { [1] = "FEW", [3] = "SCT", [5] = "BKN", [7] = "OVC" }
  for oktas, code in pairs(codes) do
    self:_clouds("", oktas * 10 / 8, 1265)
    local record = veafWeather.sitacWeather({ x = 0, y = 0, z = 0 }, self.airbase)
    luaunit.assertEquals(record.clouds.coverage, code)
    luaunit.assertEquals(record.clouds.base_ft, 3000)
  end
end

function TestVeafWeatherSitacRunwayAndClouds:test_a_preset_keeps_its_coverage()
  -- the bot's density is 0 with a preset; the ATIS takes the coverage from the preset (O2, BKN, 420 to 4200 m)
  self:_clouds("Preset22", 0, 1265)
  local record = veafWeather.sitacWeather({ x = 0, y = 0, z = 0 }, self.airbase)
  luaunit.assertEquals(record.clouds, { coverage = "BKN", base_ft = 3000 })
end

function TestVeafWeatherSitacRunwayAndClouds:test_an_airfield_above_the_cloud_base_gets_the_coverage_without_a_height()
  -- issue 1571: the base is 300 m above the sea, the ground 351 m; the ATIS gives no height either
  self:_clouds("", 6, 300)
  local vec3 = { x = 0, y = 0, z = 0 }
  local atis = veafWeatherData:create(vec3):toStringClouds(veafWeatherUnitSystem.Systems.Faa, true)
  luaunit.assertStrContains(atis, "Broken clouds")
  luaunit.assertNotStrContains(atis, "ft")
  luaunit.assertEquals(veafWeather.sitacWeather(vec3, self.airbase).clouds, { coverage = "BKN" })
  -- the base at the very height of the ground, too
  self:_clouds("", 6, veafWeatherData:create(vec3).AltitudeMeter)
  luaunit.assertEquals(veafWeather.sitacWeather(vec3, self.airbase).clouds, { coverage = "BKN" })
  -- the whole mission's weather is above the sea: it keeps its base
  self:_clouds("", 6, 300)
  luaunit.assertEquals(veafWeather.sitacMissionWeather(vec3).clouds, { coverage = "BKN", base_ft = 1000 })
end

function TestVeafWeatherSitacRunwayAndClouds:test_when_the_atis_says_cavok_the_clouds_say_cavok()
  self:_clouds("", 2, 3000) -- a high layer (2650 m above the ground, 8700 ft)
  local vec3 = { x = 0, y = 0, z = 0 }
  luaunit.assertTrue(veafWeatherData:create(vec3):isCavok())
  luaunit.assertEquals(veafWeather.sitacWeather(vec3, self.airbase).clouds, { coverage = "CAVOK" })
end

function TestVeafWeatherSitacRunwayAndClouds:test_the_atis_clouds_text_is_unchanged()
  self:_clouds("", 6, 1265)
  local w = veafWeatherData:create({ x = 0, y = 0, z = 0 })
  luaunit.assertEquals(w:toStringClouds(veafWeatherUnitSystem.Systems.Icao, true), "Broken clouds @ 3000ft AGL")
  luaunit.assertEquals(w:toStringClouds(veafWeatherUnitSystem.Systems.Icao, false), "Broken clouds @ 4000ft ASL")
end

-- ----------------------------------------------------------------------------
-- FEAT-CAMPAIGN-SITAC-WEATHER 04 and 05: the mission's weather for the weather panel, at a sea-level point, from the
-- same ATIS pieces as an airfield's weather; the cloud base is above SEA LEVEL.
-- ----------------------------------------------------------------------------
TestVeafWeatherSitacMissionWeather = {}

function TestVeafWeatherSitacMissionWeather:setUp()
  TestVeafWeatherSitac.setUp(self)
  self.savedFog = { thickness = world.weather.getFogThickness, visibility = world.weather.getFogVisibilityDistance }
end

function TestVeafWeatherSitacMissionWeather:tearDown()
  world.weather.getFogThickness = self.savedFog.thickness
  world.weather.getFogVisibilityDistance = self.savedFog.visibility
  TestVeafWeatherSitac.tearDown(self)
end

function TestVeafWeatherSitacMissionWeather:_clouds(preset, density, base)
  env.mission.weather.clouds = { preset = preset, density = density, base = base, iprecptns = 0 }
end

function TestVeafWeatherSitacMissionWeather:_fog(thickness, visibility)
  world.weather.getFogThickness = function()
    return thickness
  end
  world.weather.getFogVisibilityDistance = function()
    return visibility
  end
end

function TestVeafWeatherSitacMissionWeather:test_the_record_is_rounded_the_way_the_atis_prints_it()
  luaunit.assertEquals(veafWeather.sitacMissionWeather({ x = 0, y = 0, z = 0 }), {
    qnh_hpa = 1016,
    qnh_inhg = 30.00,
    temperature_c = 15,
    wind_from_true = 90,
    wind_from_mag = 85, -- Syria: 5° east declination
    wind_kt = 15,
    wind_mps = 8,
    calm = false,
    visibility_m = 10000,
  })
end

function TestVeafWeatherSitacMissionWeather:test_it_is_read_at_sea_level()
  local heights = {}
  atmosphere.getWind = function(p)
    table.insert(heights, p.y)
    return { x = 0, y = 0, z = -7.7 }
  end
  veafWeather.sitacMissionWeather({ x = 0, y = 0, z = 0 })
  -- the surface wind 10 m above a point at 1 m (the margin of `veaf.getLandHeight`), not above the ground (351 m)
  luaunit.assertEquals(heights[1], 11)
end

function TestVeafWeatherSitacMissionWeather:test_the_record_matches_the_atis_text_at_sea_level()
  local vec3 = { x = 0, y = 0, z = 0 }
  local record = veafWeather.sitacMissionWeather(vec3)
  local atis = veafWeatherData:create(vec3, 43200, 1):toStringAtis(veafWeatherUnitSystem.Systems.Icao)
  luaunit.assertStrContains(atis, string.format("%03d°M @ %dkts", record.wind_from_mag, record.wind_kt))
  luaunit.assertStrContains(atis, string.format("%dHpa", record.qnh_hpa))
  luaunit.assertStrContains(atis, string.format("%d°C", record.temperature_c))
end

function TestVeafWeatherSitacMissionWeather:test_a_calm_wind_is_calm_as_in_the_atis()
  atmosphere.getWind = function(_)
    return { x = 0, y = 0, z = 0.5 }
  end
  luaunit.assertTrue(veafWeather.sitacMissionWeather({ x = 0, y = 0, z = 0 }).calm)
end

function TestVeafWeatherSitacMissionWeather:test_a_fog_gives_its_visibility_rounded_as_the_atis_rounds_it()
  self:_fog(200, 1234)
  local vec3 = { x = 0, y = 0, z = 0 }
  luaunit.assertEquals(veafWeather.sitacMissionWeather(vec3).visibility_m, 1200)
  luaunit.assertStrContains(veafWeatherData:create(vec3, 43200, 1):toStringVisibility(veafWeatherUnitSystem.Systems.Icao), "1200m")
  self:_fog(200, 75)
  luaunit.assertEquals(veafWeather.sitacMissionWeather(vec3).visibility_m, 100) -- under 100 m: to 50 m, as the ATIS
end

function TestVeafWeatherSitacMissionWeather:test_no_clouds_gives_no_clouds_key()
  luaunit.assertTrue(veafWeatherData:create({ x = 0, y = 0, z = 0 }, 43200, 1):isCavok())
  luaunit.assertNil(veafWeather.sitacMissionWeather({ x = 0, y = 0, z = 0 }).clouds)
end

function TestVeafWeatherSitacMissionWeather:test_under_a_clear_sky_the_atis_says_cavok()
  local atis = veafWeatherData:create({ x = 0, y = 0, z = 0 }, 43200, 1):toStringAtis(veafWeatherUnitSystem.Systems.Icao)
  luaunit.assertStrContains(atis, "CAVOK")
  luaunit.assertNotStrContains(atis, "No clouds")
end

function TestVeafWeatherSitacMissionWeather:test_under_a_clear_sky_a_fog_is_not_cavok()
  self:_fog(200, 1234)
  local atis = veafWeatherData:create({ x = 0, y = 0, z = 0 }, 43200, 1):toStringAtis(veafWeatherUnitSystem.Systems.Icao)
  luaunit.assertNotStrContains(atis, "CAVOK")
  luaunit.assertStrContains(atis, "1200m")
  luaunit.assertStrContains(atis, "No clouds")
end

function TestVeafWeatherSitacMissionWeather:test_the_base_is_above_the_sea_not_the_ground()
  -- base 1100 m above the sea = 3609 ft -> 3500 ft; the ground (351 m) must not be taken off (it would give 2500 ft)
  self:_clouds("", 6, 1100)
  luaunit.assertEquals(veafWeather.sitacMissionWeather({ x = 0, y = 0, z = 0 }).clouds, { coverage = "BKN", base_ft = 3500 })
end

function TestVeafWeatherSitacMissionWeather:test_a_preset_keeps_its_coverage_with_a_density_of_zero()
  self:_clouds("Preset22", 0, 1265) -- O2, BKN, 420 to 4200 m
  luaunit.assertEquals(veafWeather.sitacMissionWeather({ x = 0, y = 0, z = 0 }).clouds, { coverage = "BKN", base_ft = 4000 })
end

function TestVeafWeatherSitacMissionWeather:test_a_preset_base_below_its_range_is_read_at_the_range_s_bottom()
  -- the Campagne mission, 2026-12-12: Preset1 at base 0, which the panel read "FEW 0 ft"; 840 m = 2756 ft -> 3000 ft
  self:_clouds("Preset1", 0, 0)
  luaunit.assertEquals(veafWeather.sitacMissionWeather({ x = 0, y = 0, z = 0 }).clouds, { coverage = "FEW", base_ft = 3000 })
end

function TestVeafWeatherSitacMissionWeather:test_cavok_when_the_atis_would_say_cavok()
  self:_clouds("", 2, 3000)
  luaunit.assertEquals(veafWeather.sitacMissionWeather({ x = 0, y = 0, z = 0 }).clouds, { coverage = "CAVOK" })
end

-- ----------------------------------------------------------------------------
-- FEAT-CAMPAIGN-SITAC-WEATHER 05: a cloud preset's base is kept inside the preset's range, as the Mission Editor keeps
-- it. The Campagne mission had Preset1 at base 0; the ATIS said its clouds were 1000 ft under Taftanaz.
-- ----------------------------------------------------------------------------
TestVeafWeatherCloudBaseRange = {}

function TestVeafWeatherCloudBaseRange:setUp()
  TestVeafWeatherSitac.setUp(self)
end

function TestVeafWeatherCloudBaseRange:tearDown()
  TestVeafWeatherSitac.tearDown(self)
end

function TestVeafWeatherCloudBaseRange:test_a_base_below_the_range_gives_the_range_s_bottom()
  luaunit.assertEquals(veafWeather.cloudBaseInPresetRange("Preset1", 0), 840)
end

function TestVeafWeatherCloudBaseRange:test_a_base_inside_the_range_is_kept()
  luaunit.assertEquals(veafWeather.cloudBaseInPresetRange("Preset1", 2000), 2000)
  luaunit.assertEquals(veafWeather.cloudBaseInPresetRange("Preset17", 0), 0) -- B5 goes down to the sea
end

function TestVeafWeatherCloudBaseRange:test_a_base_above_the_range_gives_the_range_s_top()
  luaunit.assertEquals(veafWeather.cloudBaseInPresetRange("Preset1", 5000), 4200)
end

function TestVeafWeatherCloudBaseRange:test_an_unknown_preset_keeps_the_base()
  luaunit.assertEquals(veafWeather.cloudBaseInPresetRange("Preset99", 0), 0)
  luaunit.assertEquals(veafWeather.cloudBaseInPresetRange("NEWRAINPRESET4", 0), 0) -- not in the table read on the server
end

function TestVeafWeatherCloudBaseRange:test_no_base_stays_no_base()
  -- `getNormalizedCloudsDensity` reads a nil base as no clouds: the clamp must not raise on it
  luaunit.assertNil(veafWeather.cloudBaseInPresetRange("Preset1", nil))
end

function TestVeafWeatherCloudBaseRange:test_every_preset_the_atis_knows_has_a_range_but_one()
  for _, preset in ipairs({ "Preset1", "Preset27", "RainyPreset1", "RainyPreset6" }) do
    luaunit.assertNotEquals(veafWeather.cloudBaseInPresetRange(preset, -1), -1, preset)
  end
end

function TestVeafWeatherCloudBaseRange:test_the_atis_reads_the_base_inside_the_range()
  env.mission.weather.clouds = { preset = "Preset1", density = 0, base = 0, iprecptns = 0 }
  local w = veafWeatherData:create({ x = 0, y = 0, z = 0 }, 43200)
  luaunit.assertEquals(w.Clouds.BaseMeters, 840)
  -- 840 m above the sea, 351 m of ground: 489 m (1604 ft) above it -> 1500 ft, where it said -1000 ft
  luaunit.assertEquals(w:toStringClouds(veafWeatherUnitSystem.Systems.Icao, true), "Few clouds @ 1500ft AGL")
end

function TestVeafWeatherCloudBaseRange:test_without_a_preset_the_base_is_unchanged()
  env.mission.weather.clouds = { preset = "", density = 6, base = 300, iprecptns = 0 }
  luaunit.assertEquals(veafWeatherData:create({ x = 0, y = 0, z = 0 }, 43200).Clouds.BaseMeters, 300)
end

os.exit(luaunit.LuaUnit.run())
