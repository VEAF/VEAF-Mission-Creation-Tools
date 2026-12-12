-- In-game check of FEAT-CAMPAIGN-SITAC-ENEMY-AIRCRAFT tickets 01 and 02. Not shipped.
--
-- Driven by `in-game-check.py` through the VEAF bridge (ADR 0024), in the mission scripting state of a VEAF mission that is
-- not a campaign, running in DCS. Each call loads this file with `dofile`, then runs one step:
-- `neutralise` (removes every group of both sides that holds no human, and says which blue ones carried a radar),
-- `setup` (loads this branch's veafCampaign.lua, spawns a blue E-3A, a red MiG-29A CAP and a late-activated one),
-- `read`, `kill_awacs`, `cap` (a fresh CAP when the last one is gone), `ewr`, `sam` (a lone Patriot search radar),
-- `sam_ecs` (the same radar with its Patriot ECS), `raw` (what the SAM's controller reports, its range and line of sight to
-- the CAP), `far`, `many` (60 more radar groups, for the cost) and `unmany`.
-- Every test group is immortal and holds its fire, so a case never ends because something was shot down. Ground groups
-- are set to alarm state RED, so their radars emit.
-- Every step but `neutralise` returns one line: `t=<game seconds>|radars=<blue radar groups, / separated>` then, per enemy
-- aircraft listed, `;<unit name>,<detected>,<x>,<z>,<altitude>,<heading>,<speed>`.
enemyAircraftCheck = {}

local BRANCH =
  [[D:\dev\_VEAF\VEAF-Mission-Creation-Tools\.claude\worktrees\feat-campaign-air-threat-3a3cc8\src\scripts\veaf\veafCampaign.lua]]

local function anchor()
  for _, airbase in ipairs(coalition.getAirbases(coalition.side.BLUE) or {}) do
    if airbase:getDesc().category == Airbase.Category.AIRDROME then
      return airbase:getPoint(), airbase:getName()
    end
  end
  local airbase = world.getAirbases()[1]
  return airbase:getPoint(), airbase:getName()
end

-- Immortal, and holding its fire: nothing in the check shoots anything down.
local function harmless(group)
  local controller = group and group:getController()
  if not controller then
    return group
  end
  controller:setCommand({ id = "SetImmortal", params = { value = true } })
  if group:getCategory() == Group.Category.GROUND then
    controller:setOption(AI.Option.Ground.id.ROE, AI.Option.Ground.val.ROE.WEAPON_HOLD)
    controller:setOption(AI.Option.Ground.id.ALARM_STATE, AI.Option.Ground.val.ALARM_STATE.RED)
  else
    controller:setOption(AI.Option.Air.id.ROE, AI.Option.Air.val.ROE.WEAPON_HOLD)
    controller:setOption(AI.Option.Air.id.REACTION_ON_THREAT, AI.Option.Air.val.REACTION_ON_THREAT.NO_REACTION)
  end
  return group
end

local function groundGroup(name, typeNames, x, z)
  local units = {}
  for index, typeName in ipairs(typeNames) do
    table.insert(units, { name = name .. "-" .. index, type = typeName, x = x + (index - 1) * 60, y = z, heading = 0, skill = "High" })
  end
  return harmless(coalition.addGroup(country.id.USA, Group.Category.GROUND, { name = name, units = units }))
end

local function destroyGroup(name)
  local group = Group.getByName(name)
  if group then
    group:destroy()
  end
end

local function hasRadar(group)
  for _, unit in ipairs(group:getUnits() or {}) do
    local ok, radar = pcall(unit.hasSensors, unit, Unit.SensorType.RADAR)
    if ok and radar then
      return true
    end
  end
  return false
end

local function hasHuman(group)
  for _, unit in ipairs(group:getUnits() or {}) do
    local ok, player = pcall(unit.getPlayerName, unit)
    if ok and player then
      return true
    end
  end
  return false
end

local CATEGORIES = { Group.Category.AIRPLANE, Group.Category.HELICOPTER, Group.Category.GROUND, Group.Category.SHIP }

-- The blue groups carrying a radar, as the readings list them: a stray one means the case is not clean.
local function blueRadars()
  local names = {}
  for _, category in ipairs(CATEGORIES) do
    for _, group in ipairs(coalition.getGroups(coalition.side.BLUE, category) or {}) do
      if group:isExist() and hasRadar(group) then
        table.insert(names, group:getName())
      end
    end
  end
  table.sort(names)
  return table.concat(names, "/")
end

local function neutralise()
  local removed, radars = 0, {}
  for _, side in ipairs({ coalition.side.BLUE, coalition.side.RED }) do
    for _, category in ipairs(CATEGORIES) do
      for _, group in ipairs(coalition.getGroups(side, category) or {}) do
        if group:isExist() and not hasHuman(group) then
          if side == coalition.side.BLUE and hasRadar(group) then
            local unit = group:getUnit(1)
            local point = unit and unit:getPoint() or { x = 0, z = 0 }
            table.insert(radars, string.format("%s (%.0f, %.0f)", group:getName(), point.x, point.z))
          end
          group:destroy()
          removed = removed + 1
        end
      end
    end
  end
  return string.format("removed %d groups; blue radar groups among them: %s", removed, table.concat(radars, ", "))
end

local function airGroup(country, name, typeName, x, z, alt, task, late)
  local group = coalition.addGroup(country, Group.Category.AIRPLANE, {
    name = name,
    task = task,
    lateActivation = late,
    route = {
      points = {
        {
          x = x,
          y = z,
          alt = alt,
          alt_type = "BARO",
          type = "Turning Point",
          action = "Turning Point",
          speed = 200,
          task = {
            id = "ComboTask",
            params = { tasks = { { id = "Orbit", params = { pattern = "Circle", altitude = alt, speed = 200 } } } },
          },
        },
      },
    },
    units = { { name = name .. "-1", type = typeName, x = x, y = z, alt = alt, speed = 200, heading = 0, skill = "High" } },
  })
  if late then
    return group
  end
  return harmless(group)
end

local function readout()
  local lines = { string.format("t=%.0f|radars=%s", timer.getTime(), blueRadars()) }
  veafCampaign.radarDetection = nil
  for _, ref in ipairs(veafCampaign.sitacAircraftRefs()) do
    local record = veafCampaign.sitacUnitRecordOf(ref)
    if record then
      table.insert(
        lines,
        string.format(
          "%s,%s,%.0f,%.0f,%.0f,%.0f,%.0f",
          record.name,
          tostring(record.detected),
          record.x,
          record.z,
          record.altitude or -1,
          record.heading or -1,
          record.speed or -1
        )
      )
    end
  end
  return table.concat(lines, ";")
end

-- What the lone SAM's controller reports, unfiltered and radar only, and the geometry to the CAP.
local function raw()
  local group = Group.getByName("Check SAM") or Group.getByName("Check SAM ECS")
  local radar = group and group:getUnit(1)
  local cap = Unit.getByName("Check red CAP-1")
  if not (radar and cap) then
    return "raw: no SAM or no CAP"
  end
  local from, to = radar:getPoint(), cap:getPoint()
  local eye = { x = from.x, y = from.y + 10, z = from.z }
  local function summary(...)
    local ok, targets = pcall(group:getController().getDetectedTargets, group:getController(), ...)
    if not ok then
      return "error " .. tostring(targets)
    end
    local seen = {}
    for _, target in ipairs(targets or {}) do
      local okName, targetName = pcall(target.object.getName, target.object)
      table.insert(
        seen,
        string.format("%s(visible=%s,type=%s)", okName and targetName or "?", tostring(target.visible), tostring(target.type))
      )
    end
    return #seen .. " [" .. table.concat(seen, " ") .. "]"
  end
  local okSensors, sensors = pcall(radar.getSensors, radar)
  local okRadar, emitting = pcall(radar.getRadar, radar)
  return string.format(
    "raw %s: %.0f km to the CAP, CAP at %.0f m, line of sight %s, radar emitting %s, sensors %s; all %s; radar %s",
    group:getName(),
    math.sqrt((to.x - from.x) ^ 2 + (to.z - from.z) ^ 2) / 1000,
    to.y,
    tostring(land.isVisible(eye, to)),
    okRadar and tostring(emitting) or "?",
    okSensors and type(sensors) == "table" and tostring(sensors[Unit.SensorType.RADAR] ~= nil) or "?",
    summary(),
    summary(Controller.Detection.RADAR)
  )
end

local function capAlive()
  local group = Group.getByName("Check red CAP")
  local unit = group and group:getUnit(1)
  return unit and unit:isExist() and unit:getLife() > 1
end

local function newCap(p)
  local group = Group.getByName("Check red CAP")
  if group then
    group:destroy()
  end
  airGroup(country.id.RUSSIA, "Check red CAP", "MiG-29A", p.x + 100000, p.z, 7000, "CAP")
end

function enemyAircraftCheck.step(name)
  local p = anchor()
  if name == "neutralise" then
    return neutralise()
  elseif name == "setup" then
    dofile(BRANCH)
    airGroup(country.id.USA, "Check AWACS", "E-3A", p.x, p.z, 9000, "AWACS")
    newCap(p)
    airGroup(country.id.RUSSIA, "Check red late", "MiG-29A", p.x + 90000, p.z, 7000, "CAP", true)
    return readout()
  elseif name == "read" then
    return readout()
  elseif name == "kill_awacs" then
    Group.getByName("Check AWACS"):destroy()
    return readout()
  elseif name == "cap" then
    if not capAlive() then
      newCap(p)
    end
    return readout()
  elseif name == "ewr" then
    groundGroup("Check EWR", { "55G6 EWR" }, p.x + 500, p.z + 500)
    return readout()
  elseif name == "sam" then
    -- the EWR gone, a lone SAM radar: any radar of the side counts (David, 2026-12-12, option a)
    destroyGroup("Check EWR")
    groundGroup("Check SAM", { "Patriot str" }, p.x - 500, p.z - 500)
    return readout()
  elseif name == "sam_ecs" then
    -- a real Patriot site: does its search radar need the ECS to detect?
    destroyGroup("Check SAM")
    groundGroup("Check SAM ECS", { "Patriot str", "Patriot ECS" }, p.x - 500, p.z - 500)
    return readout()
  elseif name == "raw" then
    return raw()
  elseif name == "far" then
    local cap = Group.getByName("Check red CAP")
    if cap then
      cap:destroy()
    end
    airGroup(country.id.RUSSIA, "Check red far", "Su-27", p.x + 300000, p.z, 2500, "CAP")
    return readout()
  elseif name == "many" then
    -- 60 more radar groups, for the cost of a pass with many sensors; run last, and removed by `unmany`
    for index = 1, 60 do
      groundGroup("Check radar " .. index, { "Hawk sr" }, p.x + index * 300, p.z - 3000)
    end
    return readout()
  elseif name == "unmany" then
    for index = 1, 60 do
      local group = Group.getByName("Check radar " .. index)
      if group then
        group:destroy()
      end
    end
    return readout()
  end
  return "unknown step " .. tostring(name)
end
