-- In-game check of FEAT-CAMPAIGN-SITAC-ENEMY-AIRCRAFT tickets 01 and 02. Not shipped.
--
-- Driven by `in-game-check.py` through the VEAF bridge (ADR 0024), in the mission scripting state of a VEAF mission that is
-- not a campaign, running in DCS. Each call loads this file with `dofile`, then runs one step:
-- `setup` (loads this branch's veafCampaign.lua, spawns a blue E-3A, a red MiG-29A CAP and a late-activated one),
-- `read`, `kill_awacs`, `ewr`, `sam`, `many` (60 more radar groups, for the cost) and `far`.
-- Every step returns one line: `t=<game seconds>` then, per enemy aircraft listed,
-- `;<unit name>,<detected>,<x>,<z>,<altitude>,<heading>,<speed>`.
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

local function airGroup(country, name, typeName, x, z, alt, task, late)
  return coalition.addGroup(country, Group.Category.AIRPLANE, {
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
end

local function readout()
  local lines = { string.format("t=%.0f", timer.getTime()) }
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

function enemyAircraftCheck.step(name)
  local p = anchor()
  if name == "setup" then
    dofile(BRANCH)
    airGroup(country.id.USA, "Check AWACS", "E-3A", p.x, p.z, 9000, "AWACS")
    airGroup(country.id.RUSSIA, "Check red CAP", "MiG-29A", p.x + 100000, p.z, 7000, "CAP")
    airGroup(country.id.RUSSIA, "Check red late", "MiG-29A", p.x + 90000, p.z, 7000, "CAP", true)
    return readout()
  elseif name == "read" then
    return readout()
  elseif name == "kill_awacs" then
    Group.getByName("Check AWACS"):destroy()
    return readout()
  elseif name == "ewr" then
    coalition.addGroup(country.id.USA, Group.Category.GROUND, {
      name = "Check EWR",
      units = { { name = "Check EWR-1", type = "55G6 EWR", x = p.x + 500, y = p.z + 500, heading = 0, skill = "High" } },
    })
    return readout()
  elseif name == "sam" then
    -- the EWR gone, a lone SAM radar: any radar of the side counts (David, 2026-12-12, option a)
    Group.getByName("Check EWR"):destroy()
    coalition.addGroup(country.id.USA, Group.Category.GROUND, {
      name = "Check SAM",
      units = { { name = "Check SAM-1", type = "Patriot str", x = p.x - 500, y = p.z - 500, heading = 0, skill = "High" } },
    })
    return readout()
  elseif name == "many" then
    -- 60 more radar groups, for the cost of a pass with many sensors
    for index = 1, 60 do
      coalition.addGroup(country.id.USA, Group.Category.GROUND, {
        name = "Check radar " .. index,
        units = {
          { name = "Check radar " .. index .. "-1", type = "Hawk sr", x = p.x + index * 300, y = p.z - 3000, heading = 0, skill = "High" },
        },
      })
    end
    return readout()
  elseif name == "far" then
    local cap = Group.getByName("Check red CAP")
    if cap then
      cap:destroy()
    end
    airGroup(country.id.RUSSIA, "Check red far", "Su-27", p.x + 300000, p.z, 2500, "CAP")
    return readout()
  end
  return "unknown step " .. tostring(name)
end
