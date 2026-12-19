--- FEAT-SITAC-LIVE-GAPS 01: the Lua cost of the weapons in flight, outside a campaign, on the test mocks.
--- Run from the repository's root with a Lua 5.1 (DCS's `bin/luae.exe` is one):
---   luae .backlog/FEAT-SITAC-LIVE-GAPS/measure/weapons-measure.lua
--- The mocks answer at once: this is the cost of OUR code, not of DCS's own functions, whose calls are counted instead.
dofile("test/lua/dcs_mocks.lua")
for _, name in ipairs({ "veaf", "veafI18n", "veafScheduler", "veafMath", "veafGeo", "veafMissionDb", "veafEventHandler", "dcsUnits", "veafLive" }) do
  dofile("src/scripts/veaf/" .. name .. ".lua")
end

local calls = 0
local function counted(value)
  return function()
    calls = calls + 1
    return value
  end
end
coord.LOtoLL = function(point)
  calls = calls + 1
  return 42 + point.x / 111000, 41 + point.z / 82000, 0
end

local shooter = { getName = counted("SA-6-1"), getTypeName = counted("Kub 2P25 ln"), getPlayerName = counted(nil), getCoalition = counted(1) }
local function weapon(id)
  local x, z = 1000 * id, 500 * id
  return {
    id_ = id,
    isExist = counted(true),
    getPoint = counted({ x = x, y = 5000, z = z }),
    getPosition = counted({ p = { x = x, y = 5000, z = z }, x = { x = 0.6, y = 0, z = 0.8 } }),
    getVelocity = counted({ x = 480, y = 0, z = 640 }),
    getDesc = counted({ category = Weapon.Category.MISSILE, displayName = "3M9M (SA-6 Gainful)" }),
    getTypeName = counted("SA3M9M"),
    getCoalition = counted(1),
  }
end

--- Rough JSON size of a list of flat entries.
local function jsonSize(list)
  local size = 2
  for _, entry in ipairs(list) do
    size = size + 3
    for key, value in pairs(entry) do
      size = size + #key + #tostring(value) + (type(value) == "string" and 6 or 4)
    end
  end
  return size
end

--- Milliseconds `body` takes, over `runs` runs.
local function ms(runs, body)
  collectgarbage("collect")
  local start = os.clock()
  for _ = 1, runs do
    body()
  end
  return (os.clock() - start) * 1000 / runs
end

veafLive.loop = {}
print("weapons fired | followed | liveWeapons, ms | worst of 200 batches of 10, ms | DCS calls a tick | JSON, bytes")
for _, fired in ipairs({ 0, 10, 50, 100, 500, 1000 }) do
  veafLive.weaponsInFlight = {}
  for id = 1, fired do
    veafLive.onWeaponShot({ weapon = weapon(id), dcsInitiator = shooter })
  end
  local mean = ms(2000, veafLive.liveWeapons)
  local worst = 0
  for _ = 1, 200 do
    worst = math.max(worst, ms(10, veafLive.liveWeapons))
  end
  calls = 0
  local sent = veafLive.liveWeapons()
  print(string.format("%13d | %8d | %15.3f | %29.3f | %16d | %d", fired, #sent, mean, worst, calls, jsonSize(sent)))
end

local extra = { weapon = weapon(5000), dcsInitiator = shooter }
print(string.format("a shot beyond the cap: %.4f ms", ms(200000, function()
  veafLive.onWeaponShot(extra)
end)))
veafLive.loop = nil
print(string.format("a shot while nobody watches: %.5f ms", ms(1000000, function()
  veafLive.onWeaponShot(extra)
end)))
