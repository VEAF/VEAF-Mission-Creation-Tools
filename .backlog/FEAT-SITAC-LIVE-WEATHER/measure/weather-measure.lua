--- FEAT-SITAC-LIVE-WEATHER 01: the Lua cost and the size of the live weather message, on the test mocks.
--- Run from the repository's root with a Lua 5.1 (DCS's `bin/luae.exe` is one):
---   luae .backlog/FEAT-SITAC-LIVE-WEATHER/measure/weather-measure.lua
--- The mocks answer at once: this is the cost of OUR code (the real `veafWeather.sitacWeather`), not of DCS's own
--- functions, whose calls are counted instead. The cost in DCS is item R68 of DCS-SESSION-TODO.md.
dofile("test/lua/dcs_mocks.lua")
for _, name in ipairs({ "veaf", "veafScheduler", "veafMath", "veafGeo", "veafMissionDb", "veafDcsSpawner", "veafTime", "veafI18n", "veafEventHandler", "veafAirbases", "veafWeather", "dcsUnits", "veafLive" }) do
  dofile("src/scripts/veaf/" .. name .. ".lua")
end

local calls = 0
local function counting(owner, name)
  local original = owner[name]
  owner[name] = function(...)
    calls = calls + 1
    return original(...)
  end
end
atmosphere.getTemperatureAndPressure = function(p)
  return p.y == 0 and 288.15 or 280, p.y == 0 and 101580 or 97000
end
atmosphere.getWind = function()
  return { x = 0, y = 0, z = -7.7 }
end
atmosphere.getWindWithTurbulence = atmosphere.getWind
land.getHeight = function()
  return 350
end
env.mission.theatre = "Syria"
env.mission.date = { Day = 21, Month = 6, Year = 2024 }
env.mission.weather = { clouds = { preset = "Preset10", density = 0, base = 2500, iprecptns = 0 }, enable_dust = false }
for _, name in ipairs({ "getTemperatureAndPressure", "getWind", "getWindWithTurbulence" }) do
  counting(atmosphere, name)
end
counting(land, "getHeight")

-- Syria has the most airfields of the theatres VEAF flies: about seventy
local AIRFIELDS = 70
local airbases = {}
for id = 1, AIRFIELDS do
  table.insert(airbases, {
    getDesc = function()
      return { category = Airbase.Category.AIRDROME }
    end,
    getID = function()
      return id
    end,
    getName = function()
      return "Airfield number " .. id
    end,
    getCoalition = function()
      return coalition.side.BLUE
    end,
  })
end
world.getAirbases = function()
  return airbases
end
Airbase.getByName = function()
  return {
    getPoint = function()
      return { x = 1000, y = 350, z = 2000 }
    end,
  }
end
local runway = setmetatable({ Name = "x", Runways = { setmetatable({ { Number = 9, Heading = 90 }, { Number = 27, Heading = 270 } }, veafAirbaseRunway) } }, veafAirbase)
veafAirbases.getAirbaseByName = function()
  return runway
end

local sent
dcsbot = {
  sendBotTable = function(tbl)
    if tbl.command == "campaignLiveWeather" then
      sent = tbl
    end
  end,
}

-- one airfield's reading
calls = 0
local start, runs = os.clock(), 200
for _ = 1, runs do
  veafLive.sitacAirfieldWeather("Airfield number 1")
end
local perAirfield = (os.clock() - start) / runs * 1000
local callsPerAirfield = calls / runs

-- the whole message, ticks included
veafLive.reset()
start = os.clock()
veafLive.lease(300, true)
dcs_mocks.runScheduled(60)
local whole = (os.clock() - start) * 1000

--- A rough JSON writer, for the size only.
local function json(value)
  if type(value) == "table" then
    local parts, isList = {}, #value > 0
    for key, item in pairs(value) do
      table.insert(parts, (isList and "" or ('"' .. tostring(key) .. '":')) .. json(item))
    end
    return (isList and "[" or "{") .. table.concat(parts, ",") .. (isList and "]" or "}")
  elseif type(value) == "string" then
    return '"' .. value .. '"'
  end
  return tostring(value)
end

print(string.format("one airfield: %.3f ms of our Lua, %.0f DCS calls", perAirfield, callsPerAirfield))
print(string.format("a tick of %d airfields: %.3f ms of our Lua", veafLive.WEATHER_AIRFIELDS_PER_TICK, perAirfield * veafLive.WEATHER_AIRFIELDS_PER_TICK))
print(string.format("%d airfields, the whole lease included: %.1f ms", AIRFIELDS, whole))
print(string.format("message: %d airfields, about %.1f KB of JSON", sent and #sent.airfields or 0, sent and #json(sent) / 1024 or 0))
