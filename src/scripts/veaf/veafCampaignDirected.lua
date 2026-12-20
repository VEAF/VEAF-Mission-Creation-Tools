------------------------------------------------------------------
-- VEAF persistent campaign: the attacks the campaign aims, and what they aim at
-- By Zip (2026)
--
-- Features (FEAT-CAMPAIGN-DIRECTED-OBJECTIVES):
-- ---------
-- * A directed attack (ticket 01): the campaign sends the AI's assault convoy, CAS strike or bomber raid at a target
--   it names in `campaign.yaml` — a zone, a humanitarian convoy, an area — at a time or at an interval, rather than at
--   the target the AI would pick. Paid from the side's stocks like any sortie, and bound by the rule on every automatic
--   sortie (David, 2026-12-13): a budget per hour, the reserve kept, a back-off after losses, one at a time per target,
--   a log line per sortie and per refusal.
-- * Declared groups (ticket 05): a radar site, a command post, aircraft on the ground, ships in a port, placed from
--   `campaign.yaml` as vehicles or statics; what dies stays dead across restarts, for the `destroy_group` objective.
-- * Areas (ticket 04): a circle or a polygon the enemy must not enter, for the `deny_area` objective; each entry of
--   an enemy group is counted and told to the players with its position, a convoy detected as by a low pass.
-- * Humanitarian convoys (ticket 02): a convoy of the players' side that leaves a zone for another at its time, under a
--   peacekeeping flag when the mission has one, for the `escort_convoy` objective. Outside the supply network and the
--   AI's convoys: no `convoy_timeout`, no refund to a reserve; a convoy on the road when the server stops leaves again
--   from where it stood with what was left of it.
--
-- Runs inside veafCampaign's single loop, and only in a persistent campaign whose data table declares something.
--
-- See the documentation : https://veaf.github.io/documentation/
------------------------------------------------------------------
veafCampaignDirected = {}

--- Identifier. All output in DCS.log will start with this.
veafCampaignDirected.Id = "CAMPAIGNDIR"

-- trace level, specific to this module
--veafCampaignDirected.LogLevel = "trace"
veaf.loggers.new(veafCampaignDirected.Id, veafCampaignDirected.LogLevel)

--- Whether the mission declares anything this module runs.
veafCampaignDirected.active = false

--- Each directed attack's state, in the data table's order: `{ nextAt, done, sorties }`. `nextAt` is the mission time it
--- is due, nil while it waits for its target (a convoy not yet on the road); `done` once a single attack has gone.
veafCampaignDirected.attacks = {}

--- What the directed attacks spent in the past hour, by side: `{ { at, points, pool } }`.
veafCampaignDirected.spent = {}

--- Each declared group, by name: `{ entry, alive = { true|false per unit } }` (ticket 05).
veafCampaignDirected.groups = {}

--- The declared groups' units, by DCS name: `{ group, index }`.
veafCampaignDirected.unitIndex = {}

--- Each humanitarian convoy, by name (ticket 02): `{ entry, name, kind, status, types, sent, alive, arrived, elapsed,
--- point, groupName, departedAt, axisId }`, `status` one of `waiting`, `road`, `arrived`, `lost`; `alive` and `arrived`
--- count vehicles, `elapsed` its seconds on the road.
veafCampaignDirected.convoys = {}

--- The country a humanitarian convoy flies by default: DCS's United Nations Peacekeepers (id 82), used when the mission
--- puts it in the players' coalition.
veafCampaignDirected.HUMANITARIAN_COUNTRY = "UN_PEACEKEEPERS"

--- Each declared area, by name: `{ entry, center = { x, z }, radius, polygon }` (ticket 04).
veafCampaignDirected.areaIndex = {}

--- Metres between two units of a declared group, in a row across its heading.
veafCampaignDirected.GROUP_SPACING = 40

--- The mission-table category of a static, by the DCS unit database's category; a vehicle keeps its own.
veafCampaignDirected.STATIC_CATEGORIES = {
  Fortification = "Fortifications",
  Warehouse = "Warehouses",
  Cargo = "Cargos",
  Plane = "Planes",
  Helicopter = "Helicopters",
  Ship = "Ships",
}

local function logger()
  return veaf.loggers.get(veafCampaignDirected.Id)
end

--- The directed attacks of the data table.
--- @return table
function veafCampaignDirected.list()
  local data = veafCampaign.data
  return data and type(data.directed_attacks) == "table" and data.directed_attacks or {}
end

--- The side that sends the directed attacks: the players' enemy.
local function attacker()
  return veafCampaign.enemyOf(veafCampaign.playerSide())
end

-------------------------------------------------------------------------------------------------------------------------------------------------------------
-- The target
-------------------------------------------------------------------------------------------------------------------------------------------------------------

--- A target that is no zone, shaped as one for the sorties' code: a name, a radius, a centre.
--- @param name string
--- @param point table `{ x, y, z }`
--- @param radius number metres
--- @return table
function veafCampaignDirected.pointTarget(name, point, radius)
  return {
    name = name,
    entry = { radius = radius },
    getCenter = function()
      return { x = point.x, y = point.y or 0, z = point.z }
    end,
  }
end

--- What an attack's target is now, or why it has none: a zone (placed), a humanitarian convoy on the road (where it is
--- now), an area (its centre).
--- @param attack table the attack, as the data table declares it
--- @return table|nil the target, a zone or shaped as one
--- @return string|nil why there is none
function veafCampaignDirected.resolveTarget(attack)
  local target = attack.target or {}
  if target.zone then
    local zone = veafCampaign.zones[target.zone]
    if zone and zone.placed then
      return zone
    end
    return nil, "no zone " .. tostring(target.zone)
  elseif target.convoy then
    local point = veafCampaignDirected.convoyPoint and veafCampaignDirected.convoyPoint(target.convoy)
    if not point then
      return nil, "the convoy " .. tostring(target.convoy) .. " is not on the road"
    end
    return veafCampaignDirected.pointTarget(target.convoy, point, veafCampaign.setting("directed", "strike_radius"))
  elseif target.area then
    local area = veafCampaignDirected.areaCenter and veafCampaignDirected.areaCenter(target.area)
    if not area then
      return nil, "no area " .. tostring(target.area)
    end
    return veafCampaignDirected.pointTarget(target.area, area.point, area.radius)
  end
  return nil, "no target declared"
end

--- The name the back-off and the logs know a target by.
local function targetName(attack)
  local target = attack.target or {}
  return tostring(target.zone or target.convoy or target.area)
end

--- What an attack aims at, its kind with its name: two attacks on the same zone share it.
local function targetKey(attack)
  local target = attack.target or {}
  local kind = target.zone and "zone" or target.convoy and "convoy" or "area"
  return kind .. ":" .. targetName(attack)
end

-------------------------------------------------------------------------------------------------------------------------------------------------------------
-- The budget
-------------------------------------------------------------------------------------------------------------------------------------------------------------

--- What a side's directed attacks may still spend this hour from one of its stocks, in points: `resources.auto_share`
--- percent of that stock as it stood before the past hour's attacks and of an hour of its production, less what they
--- spent — the friendly CAP's rule (FEAT-CAMPAIGN-REX-FEEDBACK-2026-12-12), with a ledger of its own. Unbounded when
--- nothing counts the stocks.
--- @param side string
--- @param pool string "ground" or "air"
--- @param now number the mission time
--- @return number points
function veafCampaignDirected.budgetLeft(side, pool, now)
  local logistics = veafCampaignLogistics
  if not (logistics and logistics.active) then
    return math.huge
  end
  local spent, kept = 0, {}
  for _, entry in ipairs(veafCampaignDirected.spent[side] or {}) do
    if now - entry.at < 3600 then
      table.insert(kept, entry)
      if entry.pool == pool then
        spent = spent + entry.points
      end
    end
  end
  veafCampaignDirected.spent[side] = kept
  local share = veafCampaign.setting("resources", "auto_share") / 100
  return share * (logistics.stock(side, pool) + spent + logistics.productionPerHour(side, pool)) - spent
end

--- Book what a directed sortie cost against the hour's budget.
local function book(side, pool, points, now)
  veafCampaignDirected.spent[side] = veafCampaignDirected.spent[side] or {}
  table.insert(veafCampaignDirected.spent[side], { at = now, points = points, pool = pool })
end

--- What an assault convoy from a zone is priced at before it leaves: its armour, drawn here and handed to `sendConvoy`
--- so that what leaves is what was priced, its trucks, and its air defence at the price of a short-range SAM, the
--- dearest it may bring; `sendConvoy` pays what really left, never more.
--- @param side string
--- @param from table the zone it leaves from
--- @return number|nil points, nil when the era has no armour to draw: the platoon `spawnConvoy` would generate instead
---   has no price known before it leaves, and a directed sortie never risks the reserve
--- @return table|nil the armour's types
function veafCampaignDirected.convoyEstimate(side, from)
  local size = from.entry.size or { defense = 1, armor = 1 }
  local armor = veafCampaign.composeAssaultArmor(veafCampaign.SIDES[side], size)
  if not armor then
    return nil
  end
  local prices = veafCampaign.UNIT_PRICES
  local price = veafCampaign.unitsPrice(armor)
    + veafCampaign.ASSAULT_TRUCKS * prices.unarmed
    + math.min(veafCampaign.ASSAULT_DEFENSE, size.defense or 1) * prices.sam_short
  return price, armor
end

-------------------------------------------------------------------------------------------------------------------------------------------------------------
-- The sorties
-------------------------------------------------------------------------------------------------------------------------------------------------------------

--- The flight record of a group the AI flies, or nil.
local function flightRecord(name)
  for _, flight in ipairs(veafCampaignOps.flights or {}) do
    if flight.name == name then
      return flight
    end
  end
  return nil
end

--- Whether a sortie of an attack is still out.
--- @param sortie table `{ kind, record | name | raid }`
--- @return boolean
local function sortieOut(sortie)
  if sortie.kind == "convoy" then
    return not sortie.record.ended
  elseif sortie.kind == "raid" then
    return not sortie.raid.done
  end
  local flight = flightRecord(sortie.name)
  return flight ~= nil and not flight.done
end

--- Whether a finished sortie was lost with nothing to show: a convoy with nobody left, a flight that lost an aircraft
--- and shot nothing, a raid shot down.
--- @param sortie table
--- @return boolean
local function sortieLost(sortie)
  if sortie.kind == "convoy" then
    return #(sortie.record.alive or {}) == 0
  elseif sortie.kind == "raid" then
    return sortie.raid.outcome == "destroyed"
  end
  local flight = flightRecord(sortie.name)
  return veafCampaignOps.deaths[sortie.name] == true and not (flight and (flight.kills or 0) > 0)
end

--- Judge an attack's sorties that ended: a loss is a failure (`veafCampaign.recordFailure`), and two in a row give the
--- target up for `route_failure_seconds`; anything else clears the failures. The sorties still out are kept.
--- @param attack table
--- @param state table
function veafCampaignDirected.reviewSorties(attack, state)
  local side, name = attacker(), targetName(attack)
  veafCampaignOps.flightsUp(side) -- marks the flights that no longer fly as done
  local out = {}
  for _, sortie in ipairs(state.sorties) do
    if sortieOut(sortie) then
      table.insert(out, sortie)
    elseif sortieLost(sortie) then
      veafCampaign.recordFailure("directed", side, sortie.from, name, sortie.kind .. " lost")
    else
      veafCampaign.recordSuccess("directed", side, name)
    end
  end
  state.sorties = out
end

--- Send one sortie of an attack, or say why not, in the log.
--- @param kind string "convoy", "strike" or "raid"
--- @param side string
--- @param target table the target, a zone or shaped as one
--- @param attack table
--- @param now number
--- @return table|nil the sortie
function veafCampaignDirected.sendSortie(kind, side, target, attack, now)
  local name = targetName(attack)
  local pool = kind == "convoy" and "ground" or "air"
  local from, price, armor
  if kind == "convoy" then
    from = veafCampaignOps.nearestOwnZone(side, target, false)
    if from then
      price, armor = veafCampaignDirected.convoyEstimate(side, from)
    end
  elseif kind == "raid" then
    from = target.placed and veafCampaignOps.raidOrigin(side, target)
    price = from and veafCampaignOps.raidPrice(side, veafCampaignOps.coveringAirDefence(target) ~= nil)
  else
    from = veafCampaignOps.nearestOwnZone(side, target, true, "cas")
    price = from and veafCampaignOps.flightPrice(side, "cas")
  end
  local refusal
  if not from then
    refusal = kind == "convoy" and "no zone to leave from" or "no airfield to leave from"
  elseif not price then
    refusal = "no armour of the era to price"
  elseif price > veafCampaignDirected.budgetLeft(side, pool, now) then
    refusal = string.format("%d points, over its hour's budget of %d", price, math.floor(veafCampaignDirected.budgetLeft(side, pool, now)))
  elseif not veafCampaign.canPay(side, price, nil, pool) then
    refusal = string.format("%d points would take its %s stock under its reserve", price, pool)
  end
  if refusal then
    logger():info("%s sends no directed %s at [%s]: %s", side, kind, name, refusal)
    return nil
  end
  local sortie
  if kind == "convoy" then
    local record = veafCampaign.sendConvoy(side, from, target, nil, armor)
    if record then
      record.directed = true
      price = veafCampaign.unitsPrice(record.sent)
      sortie = { kind = kind, record = record }
    end
  elseif kind == "raid" then
    local raid = veafCampaignOps.sendRaid(side, target)
    sortie = raid and { kind = kind, raid = raid }
  else
    local flight = veafCampaignOps.paidSortie(side, price, "a directed cas strike", function()
      return veafCampaignOps.spawnStrike(side, "cas", target, from)
    end)
    sortie = flight and { kind = kind, name = flight }
  end
  if not sortie then
    logger():info("%s sends no directed %s at [%s]: it could not be spawned", side, kind, name)
    return nil
  end
  sortie.from = from.name
  book(side, pool, price, now)
  logger():info("%s sends a directed %s at [%s] from [%s], %d points", side, kind, name, from.name, price)
  return sortie
end

--- Whether an attack may go now, and why not: players on the server (unless `players_only` is false), no sortie
--- still out at its target, from this attack or another one declared on the same target (one attack at a time per
--- target, David, 2026-12-13), its target not given up after its losses.
--- @return string|nil the reason it waits
local function waitReason(attack, state)
  local side = attacker()
  if attack.players_only ~= false and #veafCampaign.playerPoints(veafCampaign.playerSide()) == 0 then
    return "no player on the server"
  end
  if #state.sorties > 0 then
    return "its last one is still out"
  end
  local key = targetKey(attack)
  for index, other in ipairs(veafCampaignDirected.list()) do
    local otherState = veafCampaignDirected.attacks[index]
    if otherState ~= state and otherState and #otherState.sorties > 0 and targetKey(other) == key then
      return "another attack at the same target is still out"
    end
  end
  if veafCampaign.givenUp("directed", side, targetName(attack)) then
    return "given up after its losses, for now"
  end
  return nil
end

--- Send an attack that is due, or put it off by `directed.retry_seconds` and say why.
--- @param attack table
--- @param state table
--- @param now number
function veafCampaignDirected.launch(attack, state, now)
  local side, name = attacker(), targetName(attack)
  local target, missing = veafCampaignDirected.resolveTarget(attack)
  local reason = waitReason(attack, state) or missing
  if not reason and target.entry.owner == side then
    reason = "its target is its side's already"
  end
  if reason then
    logger():info("%s sends no directed attack at [%s]: %s", side, name, reason)
    state.nextAt = now + veafCampaign.setting("directed", "retry_seconds")
    return
  end
  for _, kind in ipairs(attack.by or {}) do
    local sortie = veafCampaignDirected.sendSortie(kind, side, target, attack, now)
    if sortie then
      table.insert(state.sorties, sortie)
    end
  end
  if #state.sorties == 0 then
    state.nextAt = now + veafCampaign.setting("directed", "retry_seconds")
  elseif attack.every then
    state.nextAt = now + attack.every
  else
    state.done, state.nextAt = true, nil
  end
end

--- The moment a waiting attack becomes due: its `at` from the start, or from its convoy's departure.
--- @param attack table
--- @param state table
local function schedule(attack, state)
  if state.nextAt or state.done then
    return
  end
  local convoy = attack.target and attack.target.convoy
  if convoy then
    local departed = veafCampaignDirected.convoyDeparture and veafCampaignDirected.convoyDeparture(convoy)
    if departed then
      state.nextAt = departed + (attack.at or 0)
    end
  else
    state.nextAt = attack.at or 0
  end
end

--- The beat of the directed attacks.
--- @param now number the mission time
function veafCampaignDirected.beatAttacks(now)
  if veafCampaign.over then
    return
  end
  for index, attack in ipairs(veafCampaignDirected.list()) do
    local state = veafCampaignDirected.attacks[index]
    veafCampaignDirected.reviewSorties(attack, state)
    schedule(attack, state)
    -- FIX-CAMPAIGN-DIRECTED-FOLLOWUPS 04: an attack whose target's objectives are all settled stops, unless it says not
    if
      not state.done
      and attack.stop_when_settled ~= false
      and veafCampaignObjectives ~= nil
      and veafCampaignObjectives.targetSettled(attack.target)
    then
      state.done, state.nextAt = true, nil
      logger():info("%s sends no more directed attack at [%s]: every objective on it is settled", attacker(), targetName(attack))
    end
    if not state.done and state.nextAt and now >= state.nextAt then
      veafCampaignDirected.launch(attack, state, now)
    end
  end
end

-------------------------------------------------------------------------------------------------------------------------------------------------------------
-- Declared groups (ticket 05)
-------------------------------------------------------------------------------------------------------------------------------------------------------------

--- The declared groups of the data table.
--- @return table
function veafCampaignDirected.groupList()
  local data = veafCampaign.data
  return data and type(data.groups) == "table" and data.groups or {}
end

--- The DCS name of a declared group's unit: stable from one load to the next, so a death saved designates it again.
function veafCampaignDirected.groupUnitName(groupName, index)
  return string.format("%s #%d", groupName, index)
end

--- Where a declared group's units stand: a row `GROUP_SPACING` apart across its heading, centred on its position.
--- @param entry table the group, as the data table declares it
--- @return table `{ { x, z } }`, one per unit
function veafCampaignDirected.groupPoints(entry)
  local center = coord.LLtoLO(entry.lat, entry.lon, 0)
  local across = math.rad((entry.heading or 0) + 90)
  local points, count = {}, #entry.units
  for index = 1, count do
    local offset = (index - (count + 1) / 2) * veafCampaignDirected.GROUP_SPACING
    table.insert(points, { x = center.x + math.cos(across) * offset, z = center.z + math.sin(across) * offset })
  end
  return points
end

--- The mission-table category a type stands under as a static.
--- @param typeName string
--- @return string
function veafCampaignDirected.staticCategory(typeName)
  local unit = dcsUnits and dcsUnits.DcsUnitsDatabase and dcsUnits.DcsUnitsDatabase[typeName]
  local category = unit and unit.category or "Fortification"
  return veafCampaignDirected.STATIC_CATEGORIES[category] or category
end

--- Put a declared group in the world: its statics standing or as wrecks, or its live vehicles in one group.
--- @param group table `{ entry, alive }`
--- @return boolean whether something was submitted
function veafCampaignDirected.spawnGroup(group)
  local entry = group.entry
  local country = veaf.getCountryForCoalition(veafCampaign.SIDES[entry.side])
  local heading = math.rad(entry.heading or 0)
  local units = {}
  for index, point in ipairs(veafCampaignDirected.groupPoints(entry)) do
    local typeName, name = entry.units[index], veafCampaignDirected.groupUnitName(entry.name, index)
    if entry.static then
      veafDcsSpawner.addStatic({
        country = country,
        category = veafCampaignDirected.staticCategory(typeName),
        type = typeName,
        name = name,
        x = point.x,
        y = point.z,
        heading = heading,
        dead = not group.alive[index],
      })
    elseif group.alive[index] then
      table.insert(units, { type = typeName, name = name, x = point.x, y = point.z, heading = heading })
    end
    if group.alive[index] then
      veafCampaignDirected.unitIndex[name] = { group = entry.name, index = index }
    end
  end
  if not entry.static and #units > 0 then
    veafDcsSpawner.addGroup({ country = country, category = "vehicle", name = entry.name, units = units })
  end
  return entry.static or #units > 0
end

--- Whether every unit of a declared group is dead.
--- @param name string the group's name
--- @return boolean
function veafCampaignDirected.groupDestroyed(name)
  local group = veafCampaignDirected.groups[name]
  if not group then
    return false
  end
  for _, alive in ipairs(group.alive) do
    if alive then
      return false
    end
  end
  return true
end

--- A unit died or was lost: if it belongs to a declared group, it is dead for good.
--- @param event table as veafEventHandler hands it over
function veafCampaignDirected.onUnitDead(event)
  local name = veafEventHandler.unitNameFromEvent(event)
  if not name and event and event.dcsInitiator and event.dcsInitiator.getName then
    name = event.dcsInitiator:getName()
  end
  local where = name and veafCampaignDirected.unitIndex[name]
  if not where then
    return
  end
  veafCampaignDirected.unitIndex[name] = nil
  local group = veafCampaignDirected.groups[where.group]
  group.alive[where.index] = false
  logger():info("declared group [%s]: unit %s destroyed", where.group, name)
  if veafCampaignDirected.groupDestroyed(where.group) then
    logger():info("declared group [%s] destroyed", where.group)
    veafCampaign.notify("group_destroyed", where.group)
  end
end

--- Read the declared groups, take back what the save says is dead, and put them in the world.
--- @param saved table|nil the save's `groups`, by name: one boolean per unit
local function startGroups(saved)
  veafCampaignDirected.groups, veafCampaignDirected.unitIndex = {}, {}
  for _, entry in ipairs(veafCampaignDirected.groupList()) do
    local kept = type(saved) == "table" and saved[entry.name]
    local alive = {}
    for index = 1, #entry.units do
      alive[index] = not (type(kept) == "table" and #kept == #entry.units and kept[index] == false)
    end
    local group = { entry = entry, alive = alive }
    veafCampaignDirected.groups[entry.name] = group
    veafCampaignDirected.spawnGroup(group)
  end
end

-------------------------------------------------------------------------------------------------------------------------------------------------------------
-- Areas (ticket 04)
-------------------------------------------------------------------------------------------------------------------------------------------------------------

--- Read the declared areas into map coordinates: a circle's centre and radius, a polygon's corners, its centre their mean
--- and its radius the farthest corner.
function veafCampaignDirected.readAreas()
  veafCampaignDirected.areaIndex = {}
  local data = veafCampaign.data
  for _, entry in ipairs(data and type(data.areas) == "table" and data.areas or {}) do
    local area = { entry = entry }
    if entry.points then
      local polygon, x, z = {}, 0, 0
      for _, corner in ipairs(entry.points) do
        local point = coord.LLtoLO(corner.lat, corner.lon, 0)
        table.insert(polygon, { x = point.x, y = 0, z = point.z })
        x, z = x + point.x, z + point.z
      end
      area.polygon, area.center, area.radius = polygon, { x = x / #polygon, z = z / #polygon }, 0
      for _, corner in ipairs(polygon) do
        area.radius = math.max(area.radius, math.sqrt((corner.x - area.center.x) ^ 2 + (corner.z - area.center.z) ^ 2))
      end
    else
      local point = coord.LLtoLO(entry.lat, entry.lon, 0)
      area.center, area.radius = { x = point.x, z = point.z }, entry.radius
    end
    veafCampaignDirected.areaIndex[entry.name] = area
  end
end

--- Where a strike on an area aims and how wide it searches: its centre, its radius.
--- @param name string
--- @return table|nil `{ point, radius }`
function veafCampaignDirected.areaCenter(name)
  local area = veafCampaignDirected.areaIndex[name]
  return area and { point = { x = area.center.x, y = 0, z = area.center.z }, radius = area.radius } or nil
end

--- Whether a point lies in an area, whatever its altitude.
--- @param area table as `readAreas` keeps it
--- @param point table a map point
--- @return boolean
function veafCampaignDirected.inArea(area, point)
  if area.polygon then
    return veafGeo.pointInPolygon({ x = point.x, y = 0, z = point.z }, area.polygon)
  end
  local dx, dz = point.x - area.center.x, point.z - area.center.z
  return dx * dx + dz * dz <= area.radius * area.radius
end

--- Where one of a group's units stands in the area and counts for a watch: a ground unit if it counts the ground, an
--- aircraft under its ceiling above the ground.
--- @return table|nil the point, nil when none does
--- @return boolean whether it is an aircraft
local function countedPoint(group, area, ground, ceiling)
  for _, unit in ipairs(group:getUnits() or {}) do
    -- a late-activated unit answers isExist() true where it stands, unseen: not there yet (dcs-runtime-traps)
    if unit:isExist() and (unit.isActive == nil or unit:isActive()) then
      local point, category = unit:getPoint(), unit:getDesc().category
      local air = category == Unit.Category.AIRPLANE or category == Unit.Category.HELICOPTER
      local counted
      if air then
        counted = ceiling ~= nil and point.y - land.getHeight({ x = point.x, y = point.z }) <= ceiling
      else
        counted = ground and category == Unit.Category.GROUND_UNIT
      end
      if counted and veafCampaignDirected.inArea(area, point) then
        return point, air
      end
    end
  end
  return nil, false
end

--- Tell the players an enemy group entered an area, with its position; a convoy of the campaign is detected as by a low
--- pass, its vehicles on the web map.
local function tellEntry(areaName, groupName, point, air)
  local lat, lon = coord.LOtoLL(point)
  local player = veafCampaign.playerSide()
  local kind = veaf.t(air and "campaign.area.air" or "campaign.area.ground")
  veafCampaign.announce(player, player, veaf.t("campaign.area.entry", areaName, kind, veafLive.mgrsOf(lat, lon)), 20)
  logger():info("area [%s]: enemy group [%s] entered", areaName, groupName)
  for _, record in ipairs(veafCampaign.convoys) do
    if record.name == groupName and not record.ended and veafCampaignEconomy and veafCampaignEconomy.detectConvoy then
      veafCampaignEconomy.detectConvoy(record)
    end
  end
end

--- Count the enemy groups that entered an area since the last look: a group seen outside it at an earlier look and
--- inside now is one entry, told to the players; one that left and comes back is another. A group first seen inside
--- does not count: a garrison that stands there, a zone woken up, the first look after a restart; nor does one that
--- vanished and spawned again there (a zone gone to sleep and woken), its last look being inside.
--- @param areaName string
--- @param ground boolean whether ground units count
--- @param ceiling number|nil metres above the ground under which aircraft count; nil counts none
--- @param seen table by group name, whether it was inside at its last look; kept by the caller and updated here
--- @return number the new entries
function veafCampaignDirected.countEntries(areaName, ground, ceiling, seen)
  local area = veafCampaignDirected.areaIndex[areaName]
  if not area then
    return 0
  end
  local enemy = veafCampaign.SIDES[veafCampaign.enemyOf(veafCampaign.playerSide())]
  local entries = 0
  for _, group in ipairs(coalition.getGroups(enemy) or {}) do
    if group:isExist() then
      local name = group:getName()
      local point, air = countedPoint(group, area, ground, ceiling)
      if point and seen[name] == false then
        entries = entries + 1
        tellEntry(areaName, name, point, air)
      end
      seen[name] = point ~= nil
    end
  end
  return entries
end

-------------------------------------------------------------------------------------------------------------------------------------------------------------
-- Humanitarian convoys (ticket 02)
-------------------------------------------------------------------------------------------------------------------------------------------------------------

--- The humanitarian convoys of the data table.
--- @return table
function veafCampaignDirected.convoyList()
  local data = veafCampaign.data
  return data and type(data.humanitarian_convoys) == "table" and data.humanitarian_convoys or {}
end

--- The country a humanitarian convoy spawns under: the one it names, or the peacekeepers, when the mission puts it in
--- the players' coalition; else the coalition's first country, with a log line saying so.
--- @param entry table the convoy, as the data table declares it
--- @return string
function veafCampaignDirected.humanitarianCountry(entry)
  local coalitionId = veafCampaign.SIDES[veafCampaign.playerSide()]
  local wanted = entry.country or veafCampaignDirected.HUMANITARIAN_COUNTRY
  if veaf.getCoalitionForCountry(wanted, true) == coalitionId then
    return wanted
  end
  local fallback = veaf.getCountryForCoalition(coalitionId)
  logger():warn("humanitarian convoy [%s]: %s is not in the players' coalition, it leaves as %s", entry.name, wanted, tostring(fallback))
  return fallback
end

--- The vehicles a humanitarian convoy brings: the types it lists, or as many of the side's first transport truck.
--- @param entry table the convoy, as the data table declares it
--- @return table the type names
function veafCampaignDirected.humanitarianTypes(entry)
  if type(entry.vehicles) == "table" then
    return { unpack(entry.vehicles) }
  end
  local coalitionId = veafCampaign.SIDES[veafCampaign.playerSide()]
  local trucks = veafCasMission.TRANSPORT_TYPES[coalitionId][veaf.config.era][0]
  local types = {}
  for _ = 1, tonumber(entry.vehicles) or 6 do
    table.insert(types, trucks[1])
  end
  return types
end

--- The live vehicles of a humanitarian convoy on the road, the pathfinding unit of its first seconds left out.
--- @return table the units
local function convoyUnits(convoy)
  local names = { convoy.groupName }
  -- under fire, the convoy watch respawns the unarmed vehicles of a convoy with armour in it under a new name
  -- (`veafGroundAI`, FEAT-CONVOY-UNDER-FIRE): its trucks are there too
  local handler = convoy.groupName
    and veafGroundAI
    and veafGroundAI.convoysByGroupName
    and veafGroundAI.convoysByGroupName[convoy.groupName]
  if handler and handler.unarmedGroupName then
    table.insert(names, handler.unarmedGroupName)
  end
  local units = {}
  for _, name in ipairs(names) do
    local group = Group.getByName(name)
    if group and group:isExist() then
      for _, unit in ipairs(group:getUnits() or {}) do
        local fixer = veafUnits and unit:getTypeName() == veafUnits.DefaultPathfindingUnitType
        if not fixer and unit:isExist() and unit:getLife() >= 1 then
          table.insert(units, unit)
        end
      end
    end
  end
  return units
end

--- Put a humanitarian convoy on the road: from its zone, or from where it stood when the server stopped, with the
--- vehicles it had left, toward its destination; the axis drawn and the players told.
--- @param convoy table
--- @return boolean whether it left
function veafCampaignDirected.launchConvoy(convoy)
  local entry = convoy.entry
  local from, to = veafCampaign.zones[entry.from], veafCampaign.zones[entry.to]
  if not (from and to) then
    logger():error("humanitarian convoy [%s]: no zone %s or %s", entry.name, tostring(entry.from), tostring(entry.to))
    convoy.status = "lost"
    return false
  end
  local side = veafCampaign.playerSide()
  local coalitionId = veafCampaign.SIDES[side]
  local destination = "CAMPAIGN " .. to.name
  local target = to:getCenter()
  veafNamedPoints.addPoint(destination, { x = target.x, y = target.y, z = target.z })
  local start = convoy.point and { x = convoy.point.x, y = 0, z = convoy.point.z } or from:getCenter()
  local groupName = veafSpawn.spawnConvoy(
    start,
    entry.name,
    nil,
    convoy.point and 100 or math.min(500, from.entry.radius or 2000),
    veafCampaignDirected.humanitarianCountry(entry),
    coalitionId,
    0,
    5,
    veafCampaign.convoySpeed("humanitarian"),
    false,
    false,
    destination,
    0,
    nil,
    nil,
    true,
    false,
    nil,
    convoy.types
  )
  if not groupName then
    logger():error("humanitarian convoy [%s] could not be spawned", entry.name)
    return false
  end
  convoy.groupName, convoy.status, convoy.departedAt = groupName, "road", timer.getTime()
  convoy.lastAt = convoy.departedAt
  convoy.alive = #convoy.types
  convoy.axisId = veaf.getUniqueIdentifier()
  trigger.action.lineToAll(coalitionId, convoy.axisId, from:getCenter(), target, veafCampaign.AXIS_COLORS[side], 1, true)
  veafCampaign.planConvoyTime(convoy, from, to)
  veafCampaign.announce(
    side,
    side,
    veaf.t("campaign.humanitarian.left", entry.name, veafCampaign.zoneTitle(from.name), veafCampaign.zoneTitle(to.name)),
    20
  )
  logger():info("humanitarian convoy [%s] left [%s] for [%s], %d vehicle(s)", entry.name, from.name, to.name, #convoy.types)
  return true
end

--- The convoy's time on the road after which it is late: its `deadline`, or the campaign's estimate half as long again.
--- @param convoy table
--- @return number seconds
function veafCampaignDirected.convoyDeadline(convoy)
  return convoy.entry.deadline or convoy.timeout or veafCampaign.setting("convoy_timeout")
end

--- A humanitarian convoy's journey is over: its axis taken off, the players told, the objectives judged.
local function endConvoy(convoy, status, key)
  convoy.status = status
  if convoy.axisId then
    trigger.action.removeMark(convoy.axisId)
    convoy.axisId = nil
  end
  local side = veafCampaign.playerSide()
  veafCampaign.announce(side, side, veaf.t(key, convoy.entry.name, convoy.arrived or 0, #convoy.types), 20)
  logger():info("humanitarian convoy [%s] %s, %d of %d vehicle(s)", convoy.entry.name, status, convoy.alive or 0, #convoy.types)
  veafCampaign.notify("humanitarian_ended", convoy)
end

--- Follow a humanitarian convoy: leave at its time, count its vehicles and its time on the road, arrive once one of
--- them is in its destination zone, end lost with the last one.
--- @param convoy table
--- @param now number the mission time
function veafCampaignDirected.followConvoy(convoy, now)
  if convoy.status == "waiting" then
    if now >= (convoy.entry.at or 0) then
      veafCampaignDirected.launchConvoy(convoy)
    end
    return
  end
  if convoy.status ~= "road" then
    return
  end
  convoy.elapsed = (convoy.elapsed or 0) + math.max(0, now - (convoy.lastAt or now))
  convoy.lastAt = now
  local units = convoyUnits(convoy)
  convoy.alive = #units
  if #units == 0 then
    endConvoy(convoy, "lost", "campaign.humanitarian.lost")
    return
  end
  local to = veafCampaign.zones[convoy.entry.to]
  local center, radius = to:getCenter(), to.entry.radius or 2000
  local x, z, types, arrived = 0, 0, {}, false
  for _, unit in ipairs(units) do
    local point = unit:getPoint()
    x, z = x + point.x, z + point.z
    table.insert(types, unit:getTypeName())
    if (point.x - center.x) ^ 2 + (point.z - center.z) ^ 2 <= radius * radius then
      arrived = true
    end
  end
  convoy.point, convoy.aliveTypes = { x = x / #units, z = z / #units }, types
  if arrived then
    convoy.arrived = #units
    endConvoy(convoy, "arrived", "campaign.humanitarian.arrived")
  end
end

--- Where a humanitarian convoy on the road stands now, for a strike aimed at it.
--- @param name string
--- @return table|nil the point
function veafCampaignDirected.convoyPoint(name)
  local convoy = veafCampaignDirected.convoys[name]
  if not (convoy and convoy.status == "road" and convoy.point) then
    return nil
  end
  return { x = convoy.point.x, y = 0, z = convoy.point.z }
end

--- When a humanitarian convoy left, in mission time, for an attack timed from its departure.
--- @param name string
--- @return number|nil
function veafCampaignDirected.convoyDeparture(name)
  local convoy = veafCampaignDirected.convoys[name]
  return convoy and convoy.departedAt
end

--- Read the humanitarian convoys, take back where the save left them, and put back on the road those that were on it.
--- @param saved table|nil the save's `convoys`, by name
local function startConvoys(saved)
  veafCampaignDirected.convoys = {}
  for _, entry in ipairs(veafCampaignDirected.convoyList()) do
    local kept = type(saved) == "table" and type(saved[entry.name]) == "table" and saved[entry.name] or {}
    local convoy = { entry = entry, name = entry.name, kind = "humanitarian", status = "waiting" }
    convoy.types = veafCampaignDirected.humanitarianTypes(entry)
    convoy.sent = #convoy.types
    if kept.status == "arrived" or kept.status == "lost" then
      convoy.status, convoy.arrived, convoy.alive = kept.status, tonumber(kept.arrived), tonumber(kept.alive)
    elseif kept.status == "road" and type(kept.vehicles) == "table" and #kept.vehicles > 0 then
      convoy.types, convoy.elapsed = kept.vehicles, tonumber(kept.elapsed) or 0
      convoy.point = type(kept.point) == "table" and kept.point or nil
      veafCampaignDirected.launchConvoy(convoy)
    end
    veafCampaignDirected.convoys[entry.name] = convoy
  end
end

-------------------------------------------------------------------------------------------------------------------------------------------------------------
-- The module
-------------------------------------------------------------------------------------------------------------------------------------------------------------

--- The beat of the single loop.
function veafCampaignDirected.beat(now)
  now = now or timer.getTime()
  for _, convoy in pairs(veafCampaignDirected.convoys) do
    veafCampaignDirected.followConvoy(convoy, now)
  end
  veafCampaignDirected.beatAttacks(now)
end

--- What the save keeps: each attack's wait and whether a single one went, the hour's spending as ages.
--- @return table
function veafCampaignDirected.save()
  local now = timer.getTime()
  local attacks, spent = {}, {}
  for index, state in ipairs(veafCampaignDirected.attacks) do
    attacks[index] = { done = state.done or false, wait = state.nextAt and math.max(0, state.nextAt - now) or -1 }
  end
  for side, entries in pairs(veafCampaignDirected.spent) do
    spent[side] = {}
    for _, entry in ipairs(entries) do
      table.insert(spent[side], { age = now - entry.at, points = entry.points, pool = entry.pool })
    end
  end
  local groups = {}
  for name, group in pairs(veafCampaignDirected.groups) do
    groups[name] = { unpack(group.alive) }
  end
  local convoys = {}
  for name, convoy in pairs(veafCampaignDirected.convoys) do
    convoys[name] = {
      status = convoy.status,
      arrived = convoy.arrived,
      alive = convoy.alive,
      vehicles = convoy.status == "road" and (convoy.aliveTypes or convoy.types) or nil,
      elapsed = convoy.elapsed,
      point = convoy.point,
    }
  end
  return { attacks = attacks, spent = spent, groups = groups, convoys = convoys }
end

--- Take back what the save kept, when the list of attacks is the one it was written for.
--- @param saved table|nil
function veafCampaignDirected.load(saved)
  if type(saved) ~= "table" then
    return
  end
  local now = timer.getTime()
  local kept = type(saved.attacks) == "table" and saved.attacks or {}
  if #kept == #veafCampaignDirected.list() then
    for index, entry in ipairs(kept) do
      local state = veafCampaignDirected.attacks[index]
      state.done = entry.done == true
      local wait = tonumber(entry.wait) or -1
      state.nextAt = (not state.done and wait >= 0) and now + wait or nil
    end
  end
  for side, entries in pairs(type(saved.spent) == "table" and saved.spent or {}) do
    veafCampaignDirected.spent[side] = {}
    for _, entry in ipairs(entries) do
      book(side, entry.pool, tonumber(entry.points) or 0, now - (tonumber(entry.age) or 0))
    end
  end
end

--- Start the module in a persistent campaign that declares something for it. Called by veafCampaign.initialize.
function veafCampaignDirected.initialize()
  logger():info("Initializing module")
  veafCampaignDirected.active = false
  veafCampaignDirected.attacks, veafCampaignDirected.spent = {}, {}
  veafCampaignDirected.groups, veafCampaignDirected.unitIndex, veafCampaignDirected.areaIndex = {}, {}, {}
  veafCampaignDirected.convoys = {}
  if not veafCampaign.isPersistent() then
    return true
  end
  veafCampaignDirected.readAreas()
  local declared = #veafCampaignDirected.list() + #veafCampaignDirected.groupList() + #veafCampaignDirected.convoyList()
  if declared == 0 then
    return true
  end
  veafCampaignDirected.active = true
  for index = 1, #veafCampaignDirected.list() do
    veafCampaignDirected.attacks[index] = { sorties = {} }
  end
  local saved = veafCampaign.savedPart("directed")
  veafCampaignDirected.load(saved)
  startGroups(type(saved) == "table" and saved.groups or nil)
  startConvoys(type(saved) == "table" and saved.convoys or nil)
  veafEventHandler.addCallback("veafCampaignDirected.onUnitDead", { "S_EVENT_DEAD", "S_EVENT_UNIT_LOST" }, veafCampaignDirected.onUnitDead)
  veafCampaign.saveParts.directed = { save = veafCampaignDirected.save }
  table.insert(veafCampaign.beatHooks, veafCampaignDirected.beat)
  return true
end

logger():info(logger():getVersionInfo())
