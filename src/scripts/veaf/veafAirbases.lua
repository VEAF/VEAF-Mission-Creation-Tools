------------------------------------------------------------------
-- VEAF airbases information
-- By Flogas (2024)
--
-- Features:
-- ---------
-- * Extraction and normalization of airbase an runway data from DCS APIs
------------------------------------------------------------------
veafAirbases = {}

-------------------------------------------------------------------------------------------------------------------------------------------------------------
-- Global module settings
-------------------------------------------------------------------------------------------------------------------------------------------------------------

--- Identifier. All output in DCS.log will start with this.
veafAirbases.Id = "AIRBASES"

-- trace level, specific to this module
--veafAirbases.LogLevel = "trace"
veaf.loggers.new(veafAirbases.Id, veafAirbases.LogLevel)

veafAirbases.Airbases = nil

--- The mission's own channel for an airfield, by DCS airdrome id: `{ alias, title, uhf?, vhf?, fm? }`, the
--- `bases` channel of the mission's `presets.yaml` that names it. Written by the build into veaf-config.lua,
--- which loads after this file; left empty when the mission has no `bases` collection.
veafAirbases.MissionChannels = {}

-------------------------------------------------------------------------------------------------------------------------------------------------------------
-- Local constants
-------------------------------------------------------------------------------------------------------------------------------------------------------------
--- Runways DCS lists but that are closed, by airfield name: the runway numbers that must never be announced.
local _closedRunways = {
  ["Minakh"] = { [4] = true, [22] = true }, -- Syria: the runway laid on 042° is closed
}

--- A runway name further than this, in degrees, from both of its runway's directions is another runway's.
local _NAME_TOLERANCE_DEG = 40
--- Two runways whose axes are within this, in degrees, are parallel: one's name numbers the other.
local _PARALLEL_TOLERANCE_DEG = 2

-------------------------------------------------------------------------------------------------------------------------------------------------------------
---  Static methods
-------------------------------------------------------------------------------------------------------------------------------------------------------------
function veafAirbases.initialize(bReset)
  bReset = bReset or false

  if bReset then
    veafAirbases.Airbases = nil
  end

  if veafAirbases.Airbases then
    return
  end

  veafAirbases.Airbases = {}

  local dcsAirBases = world.getAirbases()
  for i = 1, #dcsAirBases do
    local dcsAirbase = dcsAirBases[i]
    --[[
        local s = string.format("%s  %s  %s  %s",
        veaf.p(dcsAirbase:getCallsign()), veaf.p(dcsAirbase:getUnit()), veaf.p(dcsAirbase:getID()), veaf.p(dcsAirbase:getCategoryEx())
        )
        veaf.loggers.get(veafAirbases.Id):trace(s)
        veaf.loggers.get(veafAirbases.Id):trace(veaf.lp(dcsAirbase:getDesc()))
]]
    local veafAirbase = veafAirbase:create(dcsAirbase)
    if veafAirbase then
      table.insert(veafAirbases.Airbases, veafAirbase)
    end
  end
  veaf.loggers.get(veafAirbases.Id):trace("Airbases and runways initialized for theater " .. env.mission.theatre)
  veaf.loggers.get(veafAirbases.Id):info(veaf.loggers.get(veafAirbases.Id):getVersionInfo())
end

function veafAirbases.getAirbaseByName(sAirbaseName)
  veafAirbases.initialize()

  for _, veafAirbase in pairs(veafAirbases.Airbases) do
    if veafAirbase.Name == sAirbaseName then
      return veafAirbase
    end
  end

  return nil
end

function veafAirbases.getAirbaseFromDcsAirbase(dcsAirbase)
  if dcsAirbase == nil then
    return nil
  end

  return veafAirbases.getAirbaseByName(dcsAirbase:getName())
end

--- The DCS airdrome id of an airfield, or nil for anything that is not one.
---
--- A ship's or a FARP's `getID()` is a unit id, which can be any number — 22 would read as Batumi — so
--- only an airdrome is looked up. The category is the one `veafAirbase:create` corrected (a FARP DCS
--- reports as a ship).
local function _airdromeId(veafAirbase)
  if not veafAirbase or veafAirbase.Category ~= Airbase.Category.AIRDROME or not veafAirbase.DcsAirbase then
    return nil
  end
  return veafAirbase.DcsAirbase:getID()
end

--- The tower frequencies (MHz) and TACAN DCS gives an airfield — what its F10 view shows.
---
--- The mission scripts have no API for them: `DCS.getATCradiosData` lives in the GUI environment and
--- `Airbase` has no frequency getter. They come from `veafAirfieldFrequencies`, rendered at build time
--- from the reference the tools captured from DCS.
---
--- @param veafAirbase table the airbase
--- @return table|nil `{ uhf?, vhf?, fm?, tacan? }`, or nil for a ship, a FARP or a field the table lacks
function veafAirbases.getAtcFrequencies(veafAirbase)
  local iId = _airdromeId(veafAirbase)
  local theatre = iId and veafAirfieldFrequencies and veafAirfieldFrequencies[env.mission.theatre]
  return theatre and theatre[iId] or nil
end

--- The mission's own channel for an airfield (see `veafAirbases.MissionChannels`).
---
--- @param veafAirbase table the airbase
--- @return table|nil `{ alias, title, uhf?, vhf?, fm? }`, or nil when the mission's radio plan has none
function veafAirbases.getMissionChannel(veafAirbase)
  local iId = _airdromeId(veafAirbase)
  return iId and veafAirbases.MissionChannels and veafAirbases.MissionChannels[iId] or nil
end

--- FIX-UNGUARDED-DCS-LOOKUPS: `dcsUnit` is dereferenced below without a check, on purpose.
--- Both callers in the code base vouch for it -- `veafWeather.buildWelcomeBrief` always has, and
--- `veafWeather.messageAtcClosestAirbase` does since this lot, its `Unit.getByName` having been the
--- one unchecked link on the way here. A caller with no unit has no question to ask.
function veafAirbases.getNearestAirbaseList(dcsUnit, iCount)
  veafAirbases.initialize()

  iCount = iCount or 1
  local vec3Unit = dcsUnit:getPoint()
  local iMinDistance = nil
  local nearestList = {}

  local function Sort(a, b)
    if a == nil and b == nil then
      return false
    elseif a == nil then
      return false
    elseif b == nil then
      return true
    else
      return a[2] < b[2]
    end
  end

  for _, veafAirbase in pairs(veafAirbases.Airbases) do
    if not veafAirbase.DcsAirbase or not veafAirbase.DcsAirbase:isExist() then
      -- skip stale/destroyed airbase references (e.g. sunk carriers)
    else
      local vec3Airbase = veafAirbase.DcsAirbase:getPoint()
      local iDistance = veaf.get2DDist(vec3Unit, vec3Airbase)
      local bAdded = false

      -- first fill all the nil positions
      for i = 1, iCount, 1 do
        if nearestList[i] == nil then
          nearestList[i] = { veafAirbase, iDistance }
          bAdded = true
          break
        end
      end

      if not bAdded then
        -- then, replace the farthest one if the current one is closer
        for i = iCount, 1, -1 do
          if iDistance < nearestList[i][2] then
            nearestList[i] = { veafAirbase, iDistance }
            bAdded = true
            break
          end
        end
      end

      if bAdded then
        table.sort(nearestList, Sort)
      end
    end -- end of isExist() guard
  end

  return nearestList
end

function veafAirbases.getNearestAirbase(dcsUnit)
  local nearestList = veafAirbases.getNearestAirbaseList(dcsUnit, 1)
  if nearestList and #nearestList >= 1 then
    local veafAirbase = nearestList[1][1]
    veaf.loggers
      .get(veafAirbases.Id)
      :trace(string.format("Nearest airbase for [ %s ]: [ %s ] at %dm", dcsUnit:getName(), veafAirbase:toString(), nearestList[1][2]))
    return nearestList[1][1]
  else
    veaf.loggers.get(veafAirbases.Id):trace(string.format("No near airbase for [ %s ]", dcsUnit:getName()))
    return nil
  end
end

---------------------------------------------------------------------------------------------------
---------------------------------------------------------------------------------------------------
---  Airbase descriptor class
---  Holds normalized information describing a DCS airbase
---------------------------------------------------------------------------------------------------
---------------------------------------------------------------------------------------------------
veafAirbase = {}
veafAirbase.__index = veafAirbase

---------------------------------------------------------------------------------------------------
---  CTOR
function veafAirbase:create(dcsAirbase)
  if dcsAirbase == nil then
    return nil
  end

  local sDisplayName = dcsAirbase:getName()
  local iCategory = dcsAirbase:getCategoryEx()
  local sTypeName = dcsAirbase:getTypeName()
  if iCategory == Airbase.Category.SHIP and string.find(sTypeName, "FARP") then
    iCategory = Airbase.Category.HELIPAD -- remediation for "FARP_SINGLE_01" or "VAP FARP" which are miscategorized
  end

  if iCategory == Airbase.Category.SHIP then
    local sShipType = sTypeName
    local dcsUnit = dcsAirbase:getUnit()
    if dcsUnit then
      local dcsUnitDesc = dcsUnit:getDesc()
      local sDcsUnitType = dcsUnit:getTypeName()

      if dcsUnitDesc and not veaf.isNullOrEmpty(dcsUnitDesc.displayName) then
        sShipType = dcsUnitDesc.displayName
      elseif not veaf.isNullOrEmpty(sDcsUnitType) then
        sShipType = sDcsUnitType
      end
    end

    sDisplayName = string.format("%s(%s)", sDisplayName, sShipType)
    --[[       
        if (dcsUnit) then
            local dcsUnitName = dcsUnit:getName()
            local dcsUnitType = dcsUnit:getTypeName()
            veaf.loggers.get(veafAirbases.Id):trace(string.format(">>>>>>> unit - %s - type=%s", dcsUnitName, dcsUnitType))
            veaf.loggers.get(veafAirbases.Id):trace(veaf.lp(dcsUnit:getDesc()))
            local desc = dcsUnit:getDesc()
            veaf.loggers.get(veafAirbases.Id):trace(desc.Kmax)
            veaf.loggers.get(veafAirbases.Id):trace(desc.displayName)
        end
        ]]
  elseif iCategory == Airbase.Category.HELIPAD then
    sDisplayName = sDisplayName .. "(FARP)"
  end

  veaf.loggers
    .get(veafAirbases.Id)
    :trace(string.format(">> Airbase - %s created with display name  %s", dcsAirbase:getName(), sDisplayName))

  local veafRunways = {}
  if iCategory == Airbase.Category.AIRDROME then
    local dcsRunways = dcsAirbase:getRunways() or {}
    local ownNames = veafAirbases.ownRunwayNames(dcsRunways)
    for iRunway, dcsRunway in ipairs(dcsRunways) do
      local veafRunway = veafAirbaseRunway:create(dcsAirbase, dcsRunway, ownNames[iRunway])
      if veafRunway then
        table.insert(veafRunways, veafRunway)
      end
    end
  end

  local this = {
    Name = dcsAirbase:getName(),
    DisplayName = sDisplayName,
    Category = iCategory,
    DcsAirbase = dcsAirbase,
    Runways = veafRunways,
  }

  setmetatable(this, veafAirbase)

  return this
end

---------------------------------------------------------------------------------------------------
---  Methods
function veafAirbase:getRunwayInService(iWindDirectionTrue)
  local function _getHeadwind(iWindDirection, nRunwayHeading)
    local nAngle = math.abs(iWindDirection - nRunwayHeading)

    if nAngle > 180 then
      nAngle = 360 - nAngle
    end

    return math.cos(math.rad(nAngle))
  end

  local bestRunwayEnd = nil
  local nBestHeadwind = -math.huge -- Start with lowest possible value

  for i, veafRunway in ipairs(self.Runways) do
    for _, veafRunwayEnd in ipairs(veafRunway) do
      local nHeadwind = _getHeadwind(iWindDirectionTrue, veafRunwayEnd.Heading)

      if nHeadwind > nBestHeadwind then
        nBestHeadwind = nHeadwind
        bestRunwayEnd = veafRunwayEnd
      end
    end
  end

  local sLog = string.format("Runway in service for [ %s ] with wind from [ %03dT ] -->", self:toString(), iWindDirectionTrue)
  if bestRunwayEnd then
    sLog = sLog .. string.format(" [ %02d ]", bestRunwayEnd.Number)
  else
    sLog = sLog .. " none identified"
  end

  veaf.loggers.get(veafAirbases.Id):trace(sLog)
  return bestRunwayEnd
end

function veafAirbase:getRunwayInServiceString(iWindDirectionTrue)
  local veafRunwayEnd = self:getRunwayInService(iWindDirectionTrue)
  if veafRunwayEnd then
    return string.format("%02d", veafRunwayEnd.Number)
  else
    return nil
  end
end

function veafAirbase:toString()
  local s = self.Name

  for _, veafRunway in pairs(self.Runways) do
    s = s .. string.format(" | %s", veafRunway:toString())
  end

  return s
end

---------------------------------------------------------------------------------------------------
---------------------------------------------------------------------------------------------------
---  Runway descriptor class
---  Holds normalized information describing a DCS airbase runway
---------------------------------------------------------------------------------------------------
---------------------------------------------------------------------------------------------------
veafAirbaseRunway = {}
veafAirbaseRunway.__index = veafAirbaseRunway

---------------------------------------------------------------------------------------------------
---  Static methods

--- The heading of a `getRunways` element, in degrees: DCS gives its course in radians, counted the other way round.
--- @param dcsRunway table
--- @return number
local function _runwayHeading(dcsRunway)
  return math.deg(-dcsRunway.course) % 360
end

--- The angle between two axes, in degrees, whatever their directions (0 to 90).
local function _axisAngle(nHeading1, nHeading2)
  local nAngle = math.abs(nHeading1 - nHeading2) % 180
  return math.min(nAngle, 180 - nAngle)
end

--- The angle between two directions, in degrees (0 to 180).
local function _angle(nHeading1, nHeading2)
  local nAngle = math.abs(nHeading1 - nHeading2) % 360
  return math.min(nAngle, 360 - nAngle)
end

--- Give each element of `Airbase:getRunways()` the name of its own runway, as the build's airfield diagrams do.
--- At a field with several runways, element k carries the name of runway ceil(k / 2), end by end (known
--- limitation `getrunways-mixup`, measured 2026-12-14 on ten theatres): element 2k - 1 names runway k. A runway
--- whose element 2k - 1 does not exist takes a parallel runway's name, or none, its course then numbering it.
--- @param dcsRunways table the airfield's `getRunways()` list, in DCS's order
--- @return table one name per element, nil when it has none of its own
function veafAirbases.ownRunwayNames(dcsRunways)
  local names = {}
  for k = 1, #dcsRunways do
    local element = dcsRunways[2 * k - 1]
    names[k] = element and element.Name or nil
  end
  for i = 1, #dcsRunways do
    if not names[i] and dcsRunways[i].course then
      for j = 1, #dcsRunways do
        local other = dcsRunways[j]
        if names[j] and other.course and _axisAngle(_runwayHeading(dcsRunways[i]), _runwayHeading(other)) <= _PARALLEL_TOLERANCE_DEG then
          names[i] = names[j]
          break
        end
      end
    end
  end
  return names
end

---------------------------------------------------------------------------------------------------
---  CTOR

--- Build a runway from one `getRunways()` element and the name of its own runway.
--- The end an aircraft landing on the element's heading starts from takes the name's number when the name
--- matches one of the runway's two directions; otherwise the heading numbers it.
--- @param dcsAirbase table
--- @param dcsRunway table the `getRunways()` element: its course is its own
--- @param sOwnName string|nil its runway's name (`veafAirbases.ownRunwayNames`)
--- @return table|nil the runway's two ends, lowest number first; nil for a closed runway
function veafAirbaseRunway:create(dcsAirbase, dcsRunway, sOwnName)
  if dcsAirbase == nil or dcsRunway == nil or dcsRunway.course == nil then
    return nil
  end

  local function _normalizeNumber(iNumber)
    iNumber = iNumber % 36
    if iNumber == 0 then
      iNumber = 36
    end
    return iNumber
  end

  local function _normalizeHeading(nHeading)
    nHeading = nHeading % 360
    if nHeading == 0 then
      nHeading = 360
    end
    return nHeading
  end

  local nHeading = _normalizeHeading(_runwayHeading(dcsRunway))
  local nOppositeHeading = _normalizeHeading(nHeading + 180)

  -- the end landed on `nHeading` first
  local iNumber = _normalizeNumber(veaf.round(nHeading / 10))
  local iNamed = tonumber(sOwnName)
  if iNamed then
    if _angle(iNamed * 10, nHeading) <= _NAME_TOLERANCE_DEG then
      iNumber = _normalizeNumber(iNamed)
    elseif _angle(iNamed * 10, nOppositeHeading) <= _NAME_TOLERANCE_DEG then
      iNumber = _normalizeNumber(iNamed + 18)
    end
  end
  local iOppositeNumber = _normalizeNumber(iNumber + 18)

  local closed = _closedRunways[dcsAirbase:getName()]
  if closed and (closed[iNumber] or closed[iOppositeNumber]) then
    return nil
  end

  local end1 = { Number = iNumber, Heading = nHeading }
  local end2 = { Number = iOppositeNumber, Heading = nOppositeHeading }
  if iNumber > iOppositeNumber then
    end1, end2 = end2, end1
  end

  local this = { [1] = end1, [2] = end2 }

  setmetatable(this, veafAirbaseRunway)

  return this
end

---------------------------------------------------------------------------------------------------
---  Methods
function veafAirbaseRunway:toString()
  return string.format("RWY %02d(%.2fT) / %02d(%.2fT)", self[1].Number, self[1].Heading, self[2].Number, self[2].Heading)
end

veaf.registerModule(veafAirbases.Id, veafAirbases.initialize, { enable = true }, 200)

---------------------------------------------------------------------------------------------------
---------------------------------------------------------------------------------------------------
---  MODULE TESTS
---------------------------------------------------------------------------------------------------
---------------------------------------------------------------------------------------------------
--[[
veafAirbases.initialize()
veaf.loggers.get(veafAirbases.Id):trace("Airbases and runways initialized for theater " .. env.mission.theatre)
for _, veafAirbase in pairs(veafAirbases.Airbases) do
    veaf.loggers.get(veafAirbases.Id):trace(veafAirbase:toString())
end
]]
