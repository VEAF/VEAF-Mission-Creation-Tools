-- In-game check of FEAT-CAMPAIGN-SITAC-ENEMY-AIRCRAFT tickets 01 and 02, driven through the fiddle hook.
--
-- Not shipped: run in the mission environment of any VEAF mission running in DCS (single player is fine), on any map
-- with a blue airfield. Load it with `dofile`, then call one step at a time and read what it returns:
--
--   dofile([[<this file>]]); return enemyAircraftCheck.step("setup")      -- loads this branch's veafCampaign.lua and spawns
--   return enemyAircraftCheck.step("read")                               -- the enemy aircraft as the sitac lists them
--   return enemyAircraftCheck.step("kill_awacs")                         -- case: the AWACS dies
--   return enemyAircraftCheck.step("ewr")                                -- case: an EWR, no AWACS
--   return enemyAircraftCheck.step("far")                                -- case: the CAP out of every radar's range
--
-- Each case has a time limit of 5 minutes of game time, set before it starts: read every 30 s, compare the CAP's position
-- with the previous reading, and stop at the limit. The CPU cost is measured from the GUI environment (`os.clock` is
-- sanitised in the mission one): see `cost` below.
enemyAircraftCheck = {}

local BRANCH = [[D:\dev\_VEAF\VEAF-Mission-Creation-Tools\.claude\worktrees\feat-campaign-air-threat-3a3cc8\src\scripts\veaf\veafCampaign.lua]]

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
          "%s %s detected=%s x=%.0f z=%.0f alt=%.0f hdg=%.0f spd=%.0f",
          record.name,
          record.type,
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
  return table.concat(lines, "\n")
end

function enemyAircraftCheck.step(name)
  local p = anchor()
  if name == "setup" then
    dofile(BRANCH)
    airGroup(country.id.USA, "Check AWACS", "E-3A", p.x, p.z, 9000, "AWACS")
    airGroup(country.id.RUSSIA, "Check red CAP", "MiG-29A", p.x + 100000, p.z, 7000, "CAP")
    airGroup(country.id.RUSSIA, "Check red late", "MiG-29A", p.x + 90000, p.z, 7000, "CAP", true)
    return "spawned around " .. select(2, anchor()) .. "; expect the red CAP listed, the late one not\n" .. readout()
  elseif name == "read" then
    return readout()
  elseif name == "kill_awacs" then
    Group.getByName("Check AWACS"):destroy()
    return "AWACS destroyed; expect detected=false at the next pass"
  elseif name == "ewr" then
    coalition.addGroup(country.id.USA, Group.Category.GROUND, {
      name = "Check EWR",
      units = { { name = "Check EWR-1", type = "55G6 EWR", x = p.x + 500, y = p.z + 500, heading = 0, skill = "High" } },
    })
    return "EWR spawned; expect detected=true within the 5 minutes"
  elseif name == "far" then
    local cap = Group.getByName("Check red CAP")
    if cap then
      cap:destroy()
    end
    airGroup(country.id.RUSSIA, "Check red far", "Su-27", p.x + 450000, p.z, 300, "CAP")
    return "a low Su-27 450 km away; expect it listed, detected=false"
  end
  return "unknown step " .. tostring(name)
end

-- The cost, run in the GUI environment (fiddle port 12081): 50 radar passes, CPU time per pass.
--   local t = os.clock()
--   net.dostring_in("mission", "for i = 1, 50 do veafCampaign.radarDetection = nil; veafCampaign.radarDetectedNames() end")
--   return string.format("%.3f ms per pass", (os.clock() - t) / 50 * 1000)
