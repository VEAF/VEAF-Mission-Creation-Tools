------------------------------------------------------------------
-- VEAF persistent campaign: resources, supply network, paid spawns, sappers, warehouses
-- By Zip (2026)
--
-- Features (FEAT-DYNAMIC-CAMPAIGN V1.5, tickets 12 to 16):
-- ---------
-- * Resources for the AI: two stocks of points per side (FEAT-CAMPAIGN-AIR-ECONOMY). The ground stock is made by a
--   background production and by the side's factories, and pays what drives or stands; the air stock is made by the
--   side's airbases, up to a ceiling, and pays everything the AI flies.
-- * The supply network: factories feed the side's zones hop by hop along the connections, a segment
--   touching a depot at half time; a damaged zone is reinforced after its delay, paid from the stock.
-- * VEAF spawn commands paid: in credits for the players' side, from the resources for the other.
-- * Demolition teams: CTLD 2 sappers who blow up an enemy factory's buildings.
-- * Weapon stocks per warehouse: restored after a restart, moved by players from one airfield to another.
--
-- Runs inside veafCampaign's single loop, and only in a persistent campaign.
--
-- See the documentation : https://veaf.github.io/documentation/
------------------------------------------------------------------
veafCampaignLogistics = {}

--- Identifier. All output in DCS.log will start with this.
veafCampaignLogistics.Id = "CAMPAIGNLOG"

-- trace level, specific to this module
--veafCampaignLogistics.LogLevel = "trace"
veaf.loggers.new(veafCampaignLogistics.Id, veafCampaignLogistics.LogLevel)

--- Whether the resources are counted: a persistent campaign with `resources.enabled`.
veafCampaignLogistics.active = false

--- The VEAF spawn commands that put units into play, and are paid for the units they made (ticket 14). Every
--- other one — smoke, flares, drawings, destroy, teleport, mission master — is free.
veafCampaignLogistics.SPAWN_COMMANDS = {
  unit = true,
  group = true,
  infantryGroup = true,
  armoredPlatoon = true,
  airDefenseBattery = true,
  transportCompany = true,
  fullCombatGroup = true,
  convoy = true,
  cap = true,
  afac = true,
  awacs = true,
  escort = true,
  farp = true,
  fob = true,
  cargo = true,
  logistic = true,
}

--- The markers a persistent campaign reserves to admins: what would be cheating there — explosions, destroying,
--- teleporting, broadcasting, activating designed content, free illumination the shop sells (David,
--- 2026-11-16). Aliases by name, commands by their first words.
veafCampaignLogistics.ADMIN_MARKERS = {
  ["-shell"] = true,
  ["-cesar"] = true,
  ["-flak"] = true,
  ["-destroy"] = true,
  ["-tanker"] = true,
  ["-tankerhere"] = true,
  ["-zonestart"] = true,
  ["-zonestop"] = true,
  ["-airstart"] = true,
  ["-airstop"] = true,
  ["-send"] = true,
  ["-play"] = true,
  ["-light"] = true,
  ["_spawn bomb"] = true,
  ["_spawn flare"] = true,
  ["_destroy"] = true,
  ["_teleport"] = true,
  ["_radio"] = true,
}

--- The markers a persistent campaign turns off: a dynamic CAS training zone makes no sense in it (David,
--- 2026-11-16).
veafCampaignLogistics.DISABLED_MARKERS = {
  ["-cas"] = true,
  ["_cas"] = true,
}

--- How near the buildings' row the sappers plant their charges, in metres.
veafCampaignLogistics.PLANT_DISTANCE = 200

--- The least power of a sapper's charge; a building with more life gets as much as its life.
veafCampaignLogistics.CHARGE_POWER = 200

--- A credit for a building destroyed is the sappers' when it falls this long after their charges blew.
veafCampaignLogistics.BLAST_CREDIT_SECONDS = 30

--- A warehouse count this high is DCS's unlimited, never moved nor restored.
veafCampaignLogistics.UNLIMITED = 1000000

--- Each side's ground stock of resource points: what pays what drives or stands (FEAT-CAMPAIGN-AIR-ECONOMY).
veafCampaignLogistics.stocks = {}

--- Each side's air stock of resource points: made by its airbases, it pays everything the AI flies
--- (FEAT-CAMPAIGN-AIR-ECONOMY). A point of one stock never pays for the other.
veafCampaignLogistics.airStocks = {}

--- The VEAF spawn commands that put aircraft into play: before it runs, a person's spawn is let through on the air
--- stock's balance for these, on the ground stock's for the others; once spawned, it is charged to the stock of what
--- it made.
veafCampaignLogistics.AIR_SPAWN_COMMANDS = { cap = true, afac = true, awacs = true, escort = true }

--- The supply network's deliveries on their way: `{ side, zone, at, cost, source }`.
veafCampaignLogistics.deliveries = {}

--- When a zone may be ordered a delivery again after its convoy was lost, by zone name: a convoy destroyed on the way is not sent
--- again at once, the zone waits for a later round (`network.hop_seconds`).
veafCampaignLogistics.retryAt = {}

--- A depot's store, by zone name: how many deliveries it can still start once cut from its factories.
veafCampaignLogistics.depotStores = {}

--- The groups spawned by a paid command: `{ name, side }`.
veafCampaignLogistics.paidSpawns = {}

--- The demolition teams, by group name: `{ zone, dropPoint, plantedAt, charges, blownAt }`.
veafCampaignLogistics.sappers = {}

--- The weapons aboard a player's aircraft, by unit name: `{ from, items = { [name] = count } }`.
veafCampaignLogistics.cargo = {}

--- The airfields each player's aircraft has delivered weapons to in this life, by unit name: a second
--- delivery to one of them pays nothing.
veafCampaignLogistics.delivered = {}

veafCampaignLogistics.counters = {}

local function logger()
  return veaf.loggers.get(veafCampaignLogistics.Id)
end

local SIDE_NAMES = { "blue", "red" }

local function playerCoalition()
  return veafCampaign.SIDES[veafCampaign.playerSide()]
end

local function tell(key, ...)
  trigger.action.outTextForCoalition(playerCoalition(), veaf.t(key, ...), 15)
end

--- Answer the person who asked for a spawn: their coalition when it is known, everybody otherwise.
local function answerRequester(requester, text)
  if requester then
    trigger.action.outTextForCoalition(requester, text, 15)
  else
    trigger.action.outText(text, 15)
  end
end

local function distance2d(a, b)
  return math.sqrt((a.x - b.x) ^ 2 + (a.z - b.z) ^ 2)
end

--- The side's name of a DCS coalition number, or nil for the neutral one.
local function sideName(coalitionId)
  for name, id in pairs(veafCampaign.SIDES) do
    if id == coalitionId then
      return name
    end
  end
  return nil
end

-------------------------------------------------------------------------------------------------------------------------------------------------------------
-- Resources (ticket 12)
-------------------------------------------------------------------------------------------------------------------------------------------------------------

--- The table of a pool's stocks, by side.
--- @param pool string|nil "air", or "ground" when nil
local function stocksOf(pool)
  if pool == "air" then
    return veafCampaignLogistics.airStocks
  end
  return veafCampaignLogistics.stocks
end

--- The account a pool's flows are written under in the session's books (`veafCampaignEconomy.book`): the side's name
--- for its ground stock, `<side> air` for its air stock.
function veafCampaignLogistics.account(side, pool)
  if pool == "air" then
    return side .. " air"
  end
  return side
end

--- A side's stock, in points.
--- @param side string
--- @param pool string|nil "air" or "ground"; "ground" when nil
function veafCampaignLogistics.stock(side, pool)
  return stocksOf(pool)[side] or 0
end

--- Whether a side can pay `cost` from one of its stocks: a sortie keeps `resources.reserve` after paying, an
--- "essential" spending goes down to zero, a "partial" one pays whatever is there, and a "debt" — a person's spawn,
--- charged after the fact (ticket 14) — the whole of it, below zero if need be. A stock in debt pays nothing else.
--- @param side string
--- @param cost number
--- @param mode string|nil nil, "essential", "partial" or "debt"
--- @param pool string|nil "air" or "ground"; "ground" when nil
function veafCampaignLogistics.canPay(side, cost, mode, pool)
  if mode == "partial" or mode == "debt" then
    return true
  end
  local after = veafCampaignLogistics.stock(side, pool) - cost
  if mode == "essential" then
    return after >= 0
  end
  return after >= veafCampaign.setting("resources", "reserve")
end

--- Pay `cost` from one of a side's stocks, if it can (see `canPay`).
--- @param what string|nil what for, for the log
--- @param kind string|nil what for, for the session's books (`veafCampaignEconomy.book`), `other` when nil
--- @param pool string|nil "air" or "ground"; "ground" when nil
--- @return boolean whether it was paid
function veafCampaignLogistics.pay(side, cost, mode, what, kind, pool)
  if not veafCampaignLogistics.canPay(side, cost, mode, pool) then
    veafCampaignLogistics.counters.refused[side] = (veafCampaignLogistics.counters.refused[side] or 0) + 1
    logger():info(
      "%s cannot pay %s (%d points, %d in its %s stock)",
      side,
      tostring(what or "a sortie"),
      cost,
      veafCampaignLogistics.stock(side, pool),
      pool or "ground"
    )
    return false
  end
  local paid = cost
  if mode ~= "debt" then
    paid = math.max(0, math.min(cost, veafCampaignLogistics.stock(side, pool)))
  end
  stocksOf(pool)[side] = veafCampaignLogistics.stock(side, pool) - paid
  veafCampaignLogistics.counters.spent[side] = (veafCampaignLogistics.counters.spent[side] or 0) + paid
  if veafCampaignEconomy and veafCampaignEconomy.book then
    veafCampaignEconomy.book(veafCampaignLogistics.account(side, pool), "spent", kind or "other", paid)
  end
  logger():debug(
    "%s pays %d for %s, %d left in its %s stock",
    side,
    paid,
    tostring(what or "a sortie"),
    veafCampaignLogistics.stock(side, pool),
    pool or "ground"
  )
  return true
end

--- Add points to one of a side's stocks: production, or what comes home.
--- @param kind string|nil what it is, for the session's books (`veafCampaignEconomy.book`): `refund`; nil books nothing
--- @param pool string|nil "air" or "ground"; "ground" when nil
function veafCampaignLogistics.credit(side, points, kind, pool)
  stocksOf(pool)[side] = veafCampaignLogistics.stock(side, pool) + points
  if kind and veafCampaignEconomy and veafCampaignEconomy.book then
    veafCampaignEconomy.book(veafCampaignLogistics.account(side, pool), "earned", kind, points)
  end
end

--- Whether a zone is an airbase: an airfield zone, which makes its owner's air stock.
local function isAirbase(zone)
  return zone.entry.airbase ~= nil
end

--- What one of a side's zones makes for a pool in an hour: a factory its ground share, an airbase its air share, by
--- the share of its buildings standing — whole for an airbase that has none.
--- @param side string
--- @param zone table
--- @param pool string|nil "air" or "ground"
--- @return number points per hour
function veafCampaignLogistics.zoneProductionPerHour(side, zone, pool)
  local standing, buildings = zone:structuresStanding()
  if pool == "air" then
    if not isAirbase(zone) then
      return 0
    end
    local perBase = veafCampaign.sideSetting("air", "per_base_per_hour", side) or 0
    return buildings > 0 and perBase * standing / buildings or perBase
  end
  if zone:isFactory() and buildings > 0 then
    return veafCampaign.setting("factory", "per_hour") * standing / buildings
  end
  return 0
end

--- What a side makes in an hour for one of its stocks: for the ground stock, the background production and each of
--- its factories by the share of its buildings standing; for the air stock, `air.per_base_per_hour` for each airbase it
--- holds, by the share of its buildings standing when it has any (FEAT-CAMPAIGN-AIR-ECONOMY). A captured airbase makes
--- for its new owner from the capture on.
--- @param side string
--- @param pool string|nil "air" or "ground"; "ground" when nil
--- @return number points per hour
function veafCampaignLogistics.productionPerHour(side, pool)
  local total = pool == "air" and 0 or veafCampaign.sideSetting("resources", "background_per_hour", side)
  for _, zone in ipairs(veafCampaign.zoneList) do
    if zone.placed and zone.entry.owner == side then
      total = total + veafCampaignLogistics.zoneProductionPerHour(side, zone, pool)
    end
  end
  return total
end

--- What a side's CAP costs, for the air stock's defaults: nothing when no CAP is declared.
local function capPrice(side)
  return veafCampaignOps and veafCampaignOps.flightPrice and veafCampaignOps.flightPrice(side, "cap") or 0
end

--- A side's air stock at the start of a campaign: `air.start`, or when it is left out the reserve and the dearest of
--- two of its CAP and its SEAD (FEAT-CAMPAIGN-AIR-ECONOMY 07: two CAP alone would sit under the reserve and pay
--- nothing, and on Oronte a SEAD costs 200 against 120 for two CAP: red could not answer the players' first SAM).
--- @param side string
--- @return number points
function veafCampaignLogistics.airStart(side)
  local declared = veafCampaign.sideSetting("air", "start", side)
  if type(declared) == "number" then
    return declared
  end
  local dearest = 2 * capPrice(side)
  if veafCampaignOps and veafCampaignOps.flightPrice then
    dearest = math.max(dearest, veafCampaignOps.flightPrice(side, "sead") or 0)
  end
  return veafCampaign.setting("resources", "reserve") + dearest
end

--- The most a side's air stock holds, so that a side does not hoard while nobody plays and loose ten flights when the
--- players arrive: `air.stock_max`, or when it is left out the reserve and the dearest of three CAP and a raid
--- package with its SEAD (FEAT-CAMPAIGN-AIR-ECONOMY 07: three CAP alone sat under the package, and no raid would ever fly).
--- @param side string
--- @return number points
function veafCampaignLogistics.airCeiling(side)
  local declared = veafCampaign.sideSetting("air", "stock_max", side)
  if type(declared) == "number" then
    return declared
  end
  -- three CAP, or every CAP the side keeps up when it wants more: a ceiling under them would keep a side short of
  -- air concentrated for good, its stock never reaching what its concentration waits for (review of #1492)
  local caps = 3
  if veafCampaignOps and veafCampaignOps.capsToPay then
    caps = math.max(caps, veafCampaignOps.capsToPay(side))
  end
  local dearest = caps * capPrice(side)
  if veafCampaign.setting("bombers", "enabled") and veafCampaignOps and veafCampaignOps.raidPrice then
    dearest = math.max(dearest, veafCampaignOps.raidPrice(side, veafCampaignOps.aircraft(side, "sead") ~= nil))
  end
  return veafCampaign.setting("resources", "reserve") + dearest
end

--- Run the production for `seconds`: each side's ground stock and air stock; what the air stock makes above its
--- ceiling is lost, and counted.
function veafCampaignLogistics.produce(seconds)
  for _, side in ipairs(SIDE_NAMES) do
    local made = veafCampaignLogistics.productionPerHour(side) * seconds / 3600
    veafCampaignLogistics.credit(side, made)
    veafCampaignLogistics.counters.produced[side] = (veafCampaignLogistics.counters.produced[side] or 0) + made
    local flown = veafCampaignLogistics.productionPerHour(side, "air") * seconds / 3600
    local room = math.max(0, veafCampaignLogistics.airCeiling(side) - veafCampaignLogistics.stock(side, "air"))
    local kept = math.min(flown, room)
    veafCampaignLogistics.credit(side, kept, nil, "air")
    if flown > kept then
      veafCampaignLogistics.counters.airLost[side] = (veafCampaignLogistics.counters.airLost[side] or 0) + flown - kept
    end
    if veafCampaignEconomy and veafCampaignEconomy.book then
      veafCampaignEconomy.book(side, "earned", "production", made, true)
      veafCampaignEconomy.book(veafCampaignLogistics.account(side, "air"), "earned", "production", kept, true)
      veafCampaignEconomy.book(veafCampaignLogistics.account(side, "air"), "lost", "ceiling", flown - kept, true)
    end
  end
end

-------------------------------------------------------------------------------------------------------------------------------------------------------------
-- The supply network (ticket 13)
-------------------------------------------------------------------------------------------------------------------------------------------------------------

--- Seconds one hop between two zones takes: `network.hop_seconds`, half of it when either is a depot.
function veafCampaignLogistics.hopSeconds(a, b)
  local hop = veafCampaign.setting("network", "hop_seconds")
  if a:isWorkingDepot() or b:isWorkingDepot() then
    return hop / 2
  end
  return hop
end

--- The shortest delay from a set of sources to every zone of a side, through the side's zones only.
--- @param side string
--- @param sources table `{ { zone, kind, start } }`, `start` being the seconds the source waits before it sends anything
--- @return table by zone name, `{ delay, start, source = zone name, kind }`
function veafCampaignLogistics.shortestDelays(side, sources)
  local best, done = {}, {}
  for _, source in ipairs(sources) do
    local start = source.start or 0
    best[source.zone.name] = { delay = start, start = start, source = source.zone.name, kind = source.kind }
  end
  while true do
    local current, currentName = nil, nil
    for _, zone in ipairs(veafCampaign.zoneList) do
      local route = best[zone.name]
      if route and not done[zone.name] and (not current or route.delay < best[currentName].delay) then
        current, currentName = zone, zone.name
      end
    end
    if not current then
      return best
    end
    done[currentName] = true
    for _, neighbour in ipairs(veafCampaign.neighbours(currentName)) do
      if neighbour.entry.owner == side and not done[neighbour.name] then
        local delay = best[currentName].delay + veafCampaignLogistics.hopSeconds(current, neighbour)
        if not best[neighbour.name] or delay < best[neighbour.name].delay then
          best[neighbour.name] = {
            delay = delay,
            start = best[currentName].start,
            source = best[currentName].source,
            kind = best[currentName].kind,
          }
        end
      end
    end
  end
end

--- The side's factories that make something: a building standing. A damaged factory starts late: `network.damaged_factory_seconds`
--- for each building destroyed (FEAT-CAMPAIGN-SUPPLY-STAGING 02).
local function workingFactories(side)
  local sources = {}
  for _, zone in ipairs(veafCampaign.zoneList) do
    if zone.placed and zone.entry.owner == side and zone:isFactory() and zone:structuresStanding() > 0 then
      local standing, total = zone:structuresStanding()
      local start = (total - standing) * veafCampaign.setting("network", "damaged_factory_seconds")
      table.insert(sources, { zone = zone, kind = "factory", start = start })
    end
  end
  return sources
end

--- What the supply delays depend on and that changes during a mission: each zone's owner, its buildings standing, and
--- whether it has something in store.
--- @return string
local function supplySignature()
  local parts = {
    tostring(veafCampaign.setting("network", "hop_seconds")),
    tostring(veafCampaign.setting("network", "damaged_factory_seconds")),
  }
  for _, zone in ipairs(veafCampaign.zoneList) do
    local standing, total = zone:structuresStanding()
    local stored = (veafCampaignLogistics.depotStores[zone.name] or 0) > 0
    table.insert(
      parts,
      string.format("%s %s %d/%d %s", tostring(zone.entry.owner), tostring(zone.placed), standing, total, tostring(stored))
    )
  end
  return table.concat(parts, "|")
end

--- The supply delays by side, `{ signature, delays, filled = zone names }`: the F10 map asks for them at every beat (#1569).
veafCampaignLogistics.delaysCache = {}

--- Every zone's supply delay for a side: from its working factories, and from its depots that still have
--- something in store. A depot a factory reaches is full again first. Computed again only when `supplySignature` changed.
--- @param side string
--- @return table by zone name, `{ delay, source, kind }`; a zone absent is cut off. Shared between the callers: read only
function veafCampaignLogistics.supplyDelays(side)
  local cached = veafCampaignLogistics.delaysCache[side]
  if cached and cached.signature == supplySignature() then
    for _, name in ipairs(cached.filled) do
      veafCampaignLogistics.depotStores[name] = veafCampaign.setting("network", "depot_store")
    end
    return cached.delays
  end
  local filled = {}
  local factories = workingFactories(side)
  local fromFactories = veafCampaignLogistics.shortestDelays(side, factories)
  local sources = factories
  for _, zone in ipairs(veafCampaign.zoneList) do
    if zone.placed and zone.entry.owner == side and zone:isWorkingDepot() then
      if fromFactories[zone.name] then
        veafCampaignLogistics.depotStores[zone.name] = veafCampaign.setting("network", "depot_store")
        table.insert(filled, zone.name)
      end
      if (veafCampaignLogistics.depotStores[zone.name] or 0) > 0 then
        table.insert(sources, { zone = zone, kind = "depot" })
      end
    end
  end
  local delays = veafCampaignLogistics.shortestDelays(side, sources)
  -- signed once the depots are filled: signed before, the next call would compute it all again
  veafCampaignLogistics.delaysCache[side] = { signature = supplySignature(), delays = delays, filled = filled }
  return delays
end

--- The zones a working factory feeds: those of its side whose supply comes from it, the nearest first, itself left out
--- (FEAT-CAMPAIGN-SUPPLY-CONVOYS 02).
--- @param factory table the factory's zone
--- @return table the zones' titles
function veafCampaignLogistics.fedBy(factory)
  local side = factory.entry.owner
  if not (factory.placed and (side == "blue" or side == "red")) or factory:structuresStanding() == 0 then
    return {}
  end
  local delays = veafCampaignLogistics.supplyDelays(side)
  local fed = {}
  for index, zone in ipairs(veafCampaign.zoneList) do
    local route = delays[zone.name]
    if zone ~= factory and zone.placed and zone.entry.owner == side and route and route.source == factory.name then
      table.insert(fed, { zone = zone, delay = route.delay, index = index })
    end
  end
  table.sort(fed, function(a, b)
    if a.delay ~= b.delay then
      return a.delay < b.delay
    end
    return a.index < b.index
  end)
  local titles = {}
  for _, entry in ipairs(fed) do
    table.insert(titles, veafCampaign.zoneTitle(entry.zone.name))
  end
  return titles
end

--- The dead units of a zone's first damaged group, which a delivery brings back.
local function missingUnits(zone)
  for _, group in ipairs(zone.entry.garrison or {}) do
    local dead = {}
    for _, unit in ipairs(group.units) do
      if not unit.alive then
        table.insert(dead, unit.type)
      end
    end
    if #dead > 0 then
      return dead
    end
  end
  return {}
end

--- Whether a delivery is already on its way to that zone.
local function deliveryUnderway(zoneName)
  for _, delivery in ipairs(veafCampaignLogistics.deliveries) do
    if delivery.zone == zoneName then
      return true
    end
  end
  return false
end

--- How many of a side's deliveries are on their way.
function veafCampaignLogistics.deliveriesUnderway(side)
  local count = 0
  for _, delivery in ipairs(veafCampaignLogistics.deliveries) do
    if delivery.side == side then
      count = count + 1
    end
  end
  return count
end

--- Whether the source of a route that drives to a zone still holds its departure: a damaged factory sends nothing to its neighbours
--- before the delay of its destroyed buildings has elapsed since its last loss (FEAT-CAMPAIGN-SUPPLY-STAGING 02).
--- @param route table|nil the zone's route in `supplyDelays`
--- @param zone table the zone the route is for
--- @param now number the mission time
--- @return boolean
local function departureHeld(route, zone, now)
  if not route or route.source == zone.name or (route.start or 0) <= 0 then
    return false
  end
  local source = veafCampaign.zones[route.source]
  return source ~= nil and source.lastLossAt ~= nil and now < source.lastLossAt + route.start
end

--- The zones in the order a side serves them: its priority base first while it concentrates its defence
--- (FEAT-CAMPAIGN-AIR-ECONOMY 05), then the campaign's order.
--- @param side string
--- @return table zones
function veafCampaignLogistics.supplyOrder(side)
  local base = veafCampaignOps and veafCampaignOps.priorityBase and veafCampaignOps.priorityBase(side)
  if not base then
    return veafCampaign.zoneList
  end
  local ordered = { veafCampaign.zones[base] }
  for _, zone in ipairs(veafCampaign.zoneList) do
    if zone.name ~= base then
      table.insert(ordered, zone)
    end
  end
  return ordered
end

--- Order the deliveries the side's damaged zones need, paid at the order, on their way for the zone's delay
--- (a zone no source reaches is not repaired, unless `network.isolated_seconds` is set), `network.max_deliveries` at once. Both sides,
--- the players' too: many players never fly logistics, and the network keeps their zones alive; those who do
--- bring crates, troops and helicopters on top of it, which reinforce at once (David, 2026-11-16).
--- @param now number the mission time
function veafCampaignLogistics.dispatchDeliveries(now)
  for _, side in ipairs(SIDE_NAMES) do
    local delays = veafCampaignLogistics.supplyDelays(side)
    for _, zone in ipairs(veafCampaignLogistics.supplyOrder(side)) do
      if veafCampaignLogistics.deliveriesUnderway(side) >= veafCampaign.setting("network", "max_deliveries") then
        break
      end
      if
        zone.placed
        and zone.entry.owner == side
        and zone:garrisonDamaged()
        and not deliveryUnderway(zone.name)
        and now >= (veafCampaignLogistics.retryAt[zone.name] or 0)
        and not departureHeld(delays[zone.name], zone, now)
      then
        local route = delays[zone.name]
        -- a convoy carries a capped load from the zone that feeds this one; a zone fed by itself, or a cut-off one, has
        -- nothing to drive: the previous delivery, a timer then a spawn in place (ticket 03)
        local cap = veafCampaign.setting("network", "convoy_units") or 0
        local drives = cap > 0 and route ~= nil and route.source ~= zone.name and veafSpawn ~= nil and veafSpawn.spawnConvoy ~= nil
        local carried = missingUnits(zone)
        if drives then
          carried = veafCampaign.convoyLoad(carried, cap)
        end
        local cost = veafCampaign.unitsPrice(carried)
        local isolated = veafCampaign.setting("network", "isolated_seconds")
        if not route and not isolated then
          -- no source reaches it: it stays damaged (FEAT-CAMPAIGN-SUPPLY-CONVOYS 02), told once
          veafCampaign.debugOnce(
            "cut off " .. zone.name,
            "cut",
            "SUPPLY",
            "[%s] is cut off from every factory and depot: the network does not repair it",
            zone.name
          )
        elseif veafCampaignLogistics.pay(side, cost, "essential", "the supply of " .. zone.name, "reinforcement") then
          veafCampaign.forgetTold("cut off " .. zone.name)
          local delay = route and route.delay or isolated
          -- nothing reappears by a timer: a zone that supplies itself, or one repaired anyway for lack of a source, gets a static
          -- convoy that stands in view for `network.staging_seconds`, the floor of its delay (FEAT-CAMPAIGN-SUPPLY-STAGING 01)
          local staged = (route == nil or route.source == zone.name) and veaf.addGroup ~= nil
          if staged then
            delay = delay + veafCampaign.setting("network", "staging_seconds")
          elseif route and route.source ~= zone.name and not drives then
            delay = delay - (route.start or 0) -- the departure was held for the slope already (`departureHeld`)
          end
          local delivery = {
            side = side,
            zone = zone.name,
            at = now + delay,
            delay = delay,
            staged = staged or nil,
            cost = cost,
            source = route and route.source,
          }
          if drives then
            delivery.convoy = veafCampaign.sendSupplyConvoy(side, veafCampaign.zones[route.source], zone, carried, cost)
            if delivery.convoy then
              delivery.at = now
            end
          end
          table.insert(veafCampaignLogistics.deliveries, delivery)
          if route and route.kind == "depot" and route.source ~= zone.name then
            local store = veafCampaignLogistics.depotStores[route.source] or 0
            veafCampaignLogistics.depotStores[route.source] = math.max(0, store - 1)
          end
          veafCampaignLogistics.counters.ordered = veafCampaignLogistics.counters.ordered + 1
          local how = delivery.convoy and ("a convoy of " .. #delivery.convoy.sent .. " vehicle(s)") or ("there in " .. delay .. " s")
          veafCampaign.debug(
            "SUPPLY",
            "%s orders the supply of [%s]: %d points, from [%s], %s",
            side,
            zone.name,
            cost,
            tostring(route and route.source or "cut off"),
            how
          )
          logger():info(
            "%s supply for [%s] from [%s]: %d points, %s",
            side,
            zone.name,
            tostring(route and route.source or "cut off"),
            cost,
            how
          )
        end
      end
    end
  end
end

--- The distance from a zone's centre to the nearest living vehicle of an enemy convoy within `network.threat_radius`,
--- or nil when none stands that near. The campaign's own convoys only, no world search: on 2026-11-22 Menagh was
--- repaired in a lull of its losses while the red assault convoy stood 1.1 to 4.3 km out, and destroyed again at once
--- (FIX-CAMPAIGN-SIXTH-SERVER-FLIGHT ticket 02).
--- @param zone table the zone
--- @param side string the zone's side
--- @return number|nil metres
function veafCampaignLogistics.enemyAtTheGates(zone, side)
  local radius = veafCampaign.setting("network", "threat_radius")
  local center = zone:getCenter()
  local nearest = nil
  for _, record in ipairs(veafCampaign.convoys) do
    if not record.ended and record.side ~= side and record.kind ~= "supply" then
      for _, unit in ipairs(veafCampaign.convoyUnits(record)) do
        local point = unit:getPoint()
        local distance = math.sqrt((point.x - center.x) ^ 2 + (point.z - center.z) ^ 2)
        if distance <= radius and (not nearest or distance < nearest) then
          nearest = distance
        end
      end
    end
  end
  return nearest
end

--- Whether a delivery that is due waits: `veafCampaign.canBeSupplied` refuses its zone (FEAT-CAMPAIGN-SUPPLY-STAGING 04), the one rule of
--- the network, the helicopters, the crates and the troops. Said once for each reason, in the log.
--- @param delivery table
--- @param zone table the zone it is for
--- @param now number the mission time
--- @return boolean
local function mustWait(delivery, zone, now)
  local ok, reason, detail = veafCampaign.canBeSupplied(zone, delivery.side, now)
  if ok then
    return false
  end
  delivery.told = delivery.told or {}
  if not delivery.told[reason] then
    delivery.told[reason] = true
    if reason == "under_fire" then
      logger():info(
        "the %s supply for [%s] waits: the zone lost a unit or a building %d s ago, under fire",
        delivery.side,
        delivery.zone,
        detail
      )
    elseif reason == "enemy_convoy" then
      logger():info("the %s supply for [%s] waits: an enemy convoy %.1f km away", delivery.side, delivery.zone, detail / 1000)
    else
      logger():info("the %s supply for [%s] waits: an enemy unit stands in the zone", delivery.side, delivery.zone)
    end
  end
  return true
end

--- Bring what a delivery pays for, `points`, to its zone; the points the zone does not spend — all of them when nothing is
--- missing any more — go back to the side's stock (ticket 09: "lost: the zone is no longer theirs" was also said of a zone
--- with nothing to repair).
--- @param delivery table
--- @param zone table
--- @param points number
local function bringBack(delivery, zone, points)
  local reinforced, spent = zone:reinforce(points)
  local unspent = math.max(0, points - (spent or 0))
  if unspent > 0 then
    veafCampaignLogistics.credit(delivery.side, unspent, "refund")
  end
  if reinforced then
    veafCampaignLogistics.counters.arrived = veafCampaignLogistics.counters.arrived + 1
    veafCampaign.debug("SUPPLY", "the %s supply reaches [%s]", delivery.side, delivery.zone)
    if delivery.side == veafCampaign.playerSide() then
      veafCampaign.announce(delivery.side, delivery.side, veaf.t("campaign.network.arrived", veafCampaign.zoneTitle(zone.name)))
    end
  else
    veafCampaignLogistics.counters.unneeded = veafCampaignLogistics.counters.unneeded + 1
    logger():info(
      "the %s supply for [%s] has nothing to repair there: its %d point(s) go back to the stock",
      delivery.side,
      delivery.zone,
      unspent
    )
  end
end

--- Metres beyond a zone's radius at which its supply convoy has arrived: the assault convoys of 2026-10-08 halted 2.04 to 2.08 km
--- from the centre of a 2 000 m zone, where their road ended.
veafCampaignLogistics.ARRIVAL_MARGIN = 500

--- Whether a supply convoy has reached its zone: a living vehicle within the zone's radius, and the margin.
--- @param record table the convoy's record
--- @param zone table the zone it drives to
--- @return boolean
function veafCampaignLogistics.convoyArrived(record, zone)
  local center = zone:getCenter()
  local reach = (zone.entry.radius or 2000) + veafCampaignLogistics.ARRIVAL_MARGIN
  for _, unit in ipairs(veafCampaign.convoyUnits(record)) do
    local point = unit:getPoint()
    if math.sqrt((point.x - center.x) ^ 2 + (point.z - center.z) ^ 2) <= reach then
      return true
    end
  end
  return false
end

--- Follow a delivery that drives as a convoy (ticket 03): it ends when its convoy was destroyed or retired, or turns back when
--- its zone is no longer the side's, and arrives when the convoy is at the zone and nothing holds it.
--- @param delivery table
--- @param zone table|nil the zone it is for
--- @param now number the mission time
--- @return boolean true while it is still on its way
local function followConvoyDelivery(delivery, zone, now)
  local record = delivery.convoy
  if not record.ended and (not zone or zone.entry.owner ~= delivery.side) then
    veafCampaign.retireConvoy(record, "its target is no longer its side's")
  end
  if record.ended then
    local lost = delivery.cost - (record.refunded or 0)
    veafCampaignLogistics.retryAt[delivery.zone] = now + veafCampaign.setting("network", "hop_seconds")
    veafCampaignLogistics.counters.lost = veafCampaignLogistics.counters.lost + 1
    veafCampaign.debug("SUPPLY", "the %s supply convoy for [%s] is lost", delivery.side, delivery.zone)
    logger():info(
      "the %s supply convoy for [%s] %s: %d point(s) lost",
      delivery.side,
      delivery.zone,
      record.retired and ("turned back (" .. record.retired .. ")") or "was destroyed on the way",
      lost
    )
    return false
  end
  if not veafCampaignLogistics.convoyArrived(record, zone) or mustWait(delivery, zone, now) then
    return true
  end
  local worth = veafCampaign.convoyWorth(delivery.cost, #record.sent, #veafCampaign.convoyUnits(record))
  record.arrived = true
  veafCampaign.retireConvoy(record, "arrived")
  bringBack(delivery, zone, worth)
  return false
end

--- When a timer delivery is due: after its delay, which starts once its zone has been quiet for `network.under_fire_seconds`
--- (model B, FEAT-CAMPAIGN-SUPPLY-STAGING 02): the quiet period and the delay add up.
--- @param delivery table
--- @return number the mission time
function veafCampaignLogistics.dueAt(delivery)
  local zone = veafCampaign.zones[delivery.zone]
  local due = delivery.at
  if zone and zone.lastLossAt then
    due = math.max(due, zone.lastLossAt + veafCampaign.setting("network", "under_fire_seconds") + (delivery.delay or 0))
  end
  return due
end

--- The living vehicles of a staged convoy.
--- @param stage table `{ name, sent }`
--- @return number
local function stagedAlive(stage)
  local group = Group.getByName(stage.name)
  if not group then
    return 0
  end
  local ok, units = pcall(group.getUnits, group)
  local alive = 0
  for _, unit in ipairs(ok and units or {}) do
    if unit:isExist() and unit:getLife() >= 1 then
      alive = alive + 1
    end
  end
  return alive
end

--- Take a staged convoy out of the world. It is no convoy of the campaign's: nothing watches it, so this reads as no loss.
local function removeStaged(stage)
  local group = Group.getByName(stage.name)
  if group then
    pcall(group.destroy, group)
  end
end

--- Make a staged convoy's vehicles run their engines, so that a targeting pod sees them hot. NOT MEASURED in DCS: all that is known is
--- that an AI group is switched on; whether a stationary one keeps its engines running is the flight check of
--- FEAT-CAMPAIGN-SUPPLY-STAGING 01.
local function keepEnginesRunning(group)
  local spawned = Group.getByName(group.name)
  if spawned then
    pcall(function()
      spawned:getController():setOnOff(true)
    end)
  end
end

--- Spawn a delivery's static convoy next to its zone's buildings: trucks, one for each unit missing, at most `network.convoy_units`
--- (6 when that is 0), the types a supply convoy is made of and none of the units it carries. No marker, no record in the campaign's
--- convoys: the players have to find it.
--- @param delivery table
--- @param zone table
--- @param now number the mission time
--- @return table|nil `{ name, sent, endAt }`, nil when it could not be spawned
local function spawnStagedConvoy(delivery, zone, now)
  local coalitionId = veafCampaign.SIDES[delivery.side]
  local trucks = veafCasMission.TRANSPORT_TYPES[coalitionId][veaf.config.era][0]
  local cap = veafCampaign.setting("network", "convoy_units") or 0
  local count = math.max(1, math.min(#missingUnits(zone), cap > 0 and cap or 6))
  local center = zone:structuresCenter()
  local spot = veaf.findSpawnPoint(center, 250, 15) or { x = center.x + 60, y = 0, z = center.z }
  local name = veafCampaign.uniqueConvoyName(zone.name .. " supply staging")
  local units = {}
  for index = 1, count do
    table.insert(units, {
      x = spot.x + (index - 1) * 12,
      y = spot.z,
      type = trucks[math.random(#trucks)],
      name = string.format("%s #%d", name, index),
      speed = 0,
      skill = "Random",
      heading = 0,
    })
  end
  veaf.addGroup({ country = veaf.getCountryForCoalition(coalitionId), category = "GROUND_UNIT", name = name, hidden = false, units = units })
  keepEnginesRunning({ name = name })
  local stage = {
    name = name,
    sent = count,
    endAt = now + veafCampaign.setting("network", "staging_seconds"),
    spot = { x = spot.x, z = spot.z },
  }
  if stagedAlive(stage) == 0 then
    logger():error("the staged convoy [%s] for [%s] has no vehicle in the world", name, zone.name)
    return nil
  end
  logger():info("%s staged convoy [%s] for [%s]: %d truck(s) at x=%d z=%d", delivery.side, name, zone.name, count, spot.x, spot.z)
  return stage
end

--- Follow a delivery that is staged: once its zone is calm and its delay has elapsed but for the staging, a static convoy stands
--- next to the zone's buildings and the players' side is told; after `network.staging_seconds` the convoy is removed and the zone
--- reinforced in proportion to the vehicles that survive. All of them destroyed, the delivery is lost. A zone attacked meanwhile
--- waits for a new calm, the convoy staying where it is. (FEAT-CAMPAIGN-SUPPLY-STAGING 01)
--- @param delivery table
--- @param zone table|nil the zone it is for
--- @param now number the mission time
--- @return boolean true while it is still on its way
local function followStagedDelivery(delivery, zone, now)
  local stage = delivery.stage
  if not zone or zone.entry.owner ~= delivery.side then
    if stage then
      removeStaged(stage)
    end
    veafCampaignLogistics.counters.lost = veafCampaignLogistics.counters.lost + 1
    veafCampaign.debug("SUPPLY", "the %s supply for [%s] is lost", delivery.side, delivery.zone)
    logger():info("the %s supply for [%s] is lost: the zone is no longer theirs", delivery.side, delivery.zone)
    return false
  end
  if not stage then
    local staging = veafCampaign.setting("network", "staging_seconds")
    if now < veafCampaignLogistics.dueAt(delivery) - staging or mustWait(delivery, zone, now) then
      return true
    end
    stage = spawnStagedConvoy(delivery, zone, now)
    if not stage then
      veafCampaignLogistics.credit(delivery.side, delivery.cost or 0, "refund")
      veafCampaignLogistics.retryAt[delivery.zone] = now + veafCampaign.setting("network", "hop_seconds")
      return false
    end
    delivery.stage = stage
    if veafCampaign.playerSide() then
      veafCampaign.announce(
        veafCampaign.playerSide(),
        veafCampaign.playerSide(),
        veaf.t("campaign.network.staged", veafCampaign.zoneTitle(zone.name), math.ceil(staging / 60)),
        20
      )
    end
    return true
  end
  local alive = stagedAlive(stage)
  if alive == 0 then
    removeStaged(stage)
    veafCampaignLogistics.retryAt[delivery.zone] = now + veafCampaign.setting("network", "hop_seconds")
    veafCampaignLogistics.counters.lost = veafCampaignLogistics.counters.lost + 1
    veafCampaign.debug("SUPPLY", "the %s staged convoy for [%s] is destroyed", delivery.side, delivery.zone)
    logger():info("the %s staged convoy for [%s] was destroyed: %d point(s) lost", delivery.side, delivery.zone, delivery.cost or 0)
    return false
  end
  if now < stage.endAt or mustWait(delivery, zone, now) then
    return true
  end
  local worth = veafCampaign.convoyWorth(delivery.cost, stage.sent, alive)
  removeStaged(stage)
  bringBack(delivery, zone, worth)
  return false
end

--- Bring the deliveries that are due. A delivery that drives is due when its convoy arrives (`followConvoyDelivery`); the
--- others, a timer, after their delay. A zone no longer the side's loses them; a zone that is under fire or besieged waits
--- for them (`mustWait`); otherwise the zone gets back what the delivery pays for.
--- @param now number the mission time
function veafCampaignLogistics.arriveDeliveries(now)
  local underway = {}
  for _, delivery in ipairs(veafCampaignLogistics.deliveries) do
    local zone = veafCampaign.zones[delivery.zone]
    if delivery.staged then
      if followStagedDelivery(delivery, zone, now) then
        table.insert(underway, delivery)
      end
    elseif delivery.convoy then
      if followConvoyDelivery(delivery, zone, now) then
        table.insert(underway, delivery)
      end
    elseif veafCampaignLogistics.dueAt(delivery) > now then
      table.insert(underway, delivery)
    elseif not zone or zone.entry.owner ~= delivery.side then
      veafCampaignLogistics.counters.lost = veafCampaignLogistics.counters.lost + 1
      veafCampaign.debug("SUPPLY", "the %s supply for [%s] is lost", delivery.side, delivery.zone)
      logger():info("the %s supply for [%s] is lost: the zone is no longer theirs", delivery.side, delivery.zone)
    elseif mustWait(delivery, zone, now) then
      table.insert(underway, delivery)
    else
      bringBack(delivery, zone, delivery.cost or 0)
    end
  end
  veafCampaignLogistics.deliveries = underway
end

--- The supply network, as the players' side reads it: its stock, what it makes, each of its zones' delay.
function veafCampaignLogistics.networkText(side)
  local lines = {
    veaf.t(
      "campaign.network.header",
      math.floor(veafCampaignLogistics.stock(side)),
      math.floor(veafCampaignLogistics.productionPerHour(side)),
      math.floor(veafCampaignLogistics.stock(side, "air")),
      math.floor(veafCampaignLogistics.productionPerHour(side, "air"))
    ),
  }
  local delays = veafCampaignLogistics.supplyDelays(side)
  for _, zone in ipairs(veafCampaign.zoneList) do
    if zone.placed and zone.entry.owner == side then
      local route = delays[zone.name]
      local title = veafCampaign.zoneTitle(zone.name)
      local line
      if zone:isFactory() then
        local fed = veafCampaignLogistics.fedBy(zone)
        line = zone:structuresStanding() == 0 and veaf.t("campaign.network.factory_down", title)
          or #fed == 0 and veaf.t("campaign.network.factory_alone", title)
          or veaf.t("campaign.network.factory", title, table.concat(fed, ", "))
      elseif route then
        local source = veafCampaign.zoneTitle(route.source)
        line = route.kind == "factory" and veaf.t("campaign.network.zone_factory", title, math.floor(route.delay / 60), source)
          or veaf.t("campaign.network.zone", title, math.floor(route.delay / 60), source)
      else
        line = veaf.t("campaign.network.cut", title)
        if not veafCampaign.setting("network", "isolated_seconds") then
          line = line .. veaf.t("campaign.network.stays")
        end
      end
      if deliveryUnderway(zone.name) then
        line = line .. veaf.t("campaign.network.underway")
      end
      table.insert(lines, line)
    end
  end
  return table.concat(lines, "\n")
end

--- The seconds a delivery still has to wait, whole and never negative.
local function secondsUntil(at, now)
  return math.max(0, math.floor(at - now + 0.5))
end

--- Where a delivery stands in its journey, for the web map (FEAT-CAMPAIGN-SITAC-UNITS 05): `waiting_calm` while its zone cannot be
--- supplied (under fire, an enemy convoy near, an enemy on the ground), `waiting_delay` while the supply delay runs, `staged` once its
--- convoy stands in view, `on_road` while a convoy drives. `eta` is the seconds left when it can be told: for a road convoy, the
--- straight line to its zone at `supply_speed` (an under-estimate); none while the zone cannot be supplied for a reason other than a
--- recent loss.
--- @param delivery table
--- @param zone table|nil the zone it is for
--- @param now number the mission time
--- @return string phase
--- @return number|nil eta seconds
function veafCampaignLogistics.deliveryPhase(delivery, zone, now)
  if delivery.stage then
    -- the convoy stands, but its units wait for calm once the staging is over
    if now >= delivery.stage.endAt and zone and not veafCampaign.canBeSupplied(zone, delivery.side, now) then
      return "waiting_calm", nil
    end
    return "staged", secondsUntil(delivery.stage.endAt, now)
  end
  if delivery.convoy then
    local lead = veafCampaign.convoyUnits(delivery.convoy)[1]
    if not (lead and zone) then
      return "on_road", nil
    end
    -- arrived: it brings its units at the next beat, unless the zone cannot be supplied
    if veafCampaignLogistics.convoyArrived(delivery.convoy, zone) then
      if veafCampaign.canBeSupplied(zone, delivery.side, now) then
        return "on_road", 0
      end
      return "waiting_calm", nil
    end
    local point, center = lead:getPoint(), zone:getCenter()
    local metres = math.sqrt((point.x - center.x) ^ 2 + (point.z - center.z) ^ 2)
    return "on_road", math.floor(metres / (veafCampaign.convoySpeed("supply") / 3.6) + 0.5)
  end
  local due = veafCampaignLogistics.dueAt(delivery)
  if zone then
    local ok, reason = veafCampaign.canBeSupplied(zone, delivery.side, now)
    if not ok then
      return "waiting_calm", reason == "under_fire" and secondsUntil(due, now) or nil
    end
  end
  return "waiting_delay", secondsUntil(due, now)
end

--- A delivery's path as `[lat, lon]` pairs: a staged convoy's is the one point where it stands; a road convoy's the axis the F10 map
--- draws, the same as its entry in `units`; a delivery not yet started runs from its source to its zone, a zone that supplies itself
--- being one point.
--- @param delivery table
--- @param zone table|nil
--- @return table
local function deliveryRoute(delivery, zone)
  if delivery.stage and delivery.stage.spot then
    return { veafCampaign.latLonPair(delivery.stage.spot) }
  end
  local axis = delivery.convoy and veafCampaign.convoyAxis(delivery.convoy)
  if axis then
    return axis
  end
  local source = delivery.source and delivery.source ~= delivery.zone and veafCampaign.zones[delivery.source]
  local route = {}
  if source then
    table.insert(route, veafCampaign.latLonPair(source:getCenter()))
  end
  if zone then
    table.insert(route, veafCampaign.latLonPair(zone:getCenter()))
  end
  return route
end

--- One side's supply network as the state file's `sitac` block carries it (FEAT-CAMPAIGN-SITAC-UNITS 05): `{ stock, per_hour,
--- factories = { { zone, standing, total } }, routes = { { zone, source, kind, delay } }, deliveries = { { zone, source, how,
--- phase, eta, cost, route } } }`. Delays and ETAs are seconds, `cost` the resource points the delivery was paid, `route` its path
--- as `[lat, lon]` pairs. A zone no source reaches is a route with `cut_off = true` and no source. The deliveries are the network's
--- (`how` = `convoy` when a road convoy exists, `staged` when a staged convoy stands, `timer` when nothing physical exists, only the delay) and the side's supply helicopters (`how` = `helicopter`, phase
--- `in_the_air` or `landed`). Every list is a sequence with no hole, so that it survives a conversion to JSON.
--- @param side string "blue" or "red"
--- @return table
function veafCampaignLogistics.sitacSupply(side)
  local now = timer.getTime()
  local delays = veafCampaignLogistics.supplyDelays(side)
  local factories, routes, deliveries = {}, {}, {}
  for _, zone in ipairs(veafCampaign.zoneList) do
    if zone.placed and zone.entry.owner == side then
      if zone:isFactory() then
        local standing, total = zone:structuresStanding()
        table.insert(factories, { zone = zone.name, standing = standing, total = total })
      end
      local route = delays[zone.name]
      if route then
        table.insert(routes, { zone = zone.name, source = route.source, kind = route.kind, delay = math.floor(route.delay) })
      else
        table.insert(routes, { zone = zone.name, cut_off = true })
      end
    end
  end
  for _, delivery in ipairs(veafCampaignLogistics.deliveries) do
    if delivery.side == side then
      local zone = veafCampaign.zones[delivery.zone]
      local phase, eta = veafCampaignLogistics.deliveryPhase(delivery, zone, now)
      table.insert(deliveries, {
        zone = delivery.zone,
        source = delivery.source,
        how = delivery.stage and "staged" or delivery.convoy and "convoy" or "timer",
        phase = phase,
        eta = eta,
        cost = delivery.cost,
        route = deliveryRoute(delivery, zone),
      })
    end
  end
  for _, record in ipairs(veafCampaignOps and veafCampaignOps.helicopters or {}) do
    -- a capture helicopter takes a zone, it supplies nothing
    if record.side == side and record.kind == "resupply" and not record.done then
      local route = {}
      local from, to = veafCampaign.zones[record.from], veafCampaign.zones[record.to]
      local start = record.start or (from and from:getCenter())
      local landing = record.landing or (to and to:getCenter())
      if start then
        table.insert(route, veafCampaign.latLonPair(start))
      end
      if landing then
        table.insert(route, veafCampaign.latLonPair(landing))
      end
      table.insert(deliveries, {
        zone = record.to,
        source = record.from,
        how = "helicopter",
        phase = record.landedAt and "landed" or "in_the_air",
        eta = veafCampaignOps.helicopterSecondsLeft(record),
        cost = record.cost,
        route = route,
      })
    end
  end
  return {
    stock = math.floor(veafCampaignLogistics.stock(side)),
    per_hour = math.floor(veafCampaignLogistics.productionPerHour(side)),
    air_stock = math.floor(veafCampaignLogistics.stock(side, "air")),
    air_per_hour = math.floor(veafCampaignLogistics.productionPerHour(side, "air")),
    factories = factories,
    routes = routes,
    deliveries = deliveries,
  }
end

--- Radio command: the players' side's supply network.
function veafCampaignLogistics.reportNetwork()
  trigger.action.outTextForCoalition(playerCoalition(), veafCampaignLogistics.networkText(veafCampaign.playerSide()), 30)
end

-------------------------------------------------------------------------------------------------------------------------------------------------------------
-- Paid spawns (ticket 14)
-------------------------------------------------------------------------------------------------------------------------------------------------------------

--- Whether a VEAF spawn command puts units into play, and so is paid.
function veafCampaignLogistics.isPaidSpawn(key)
  return veafCampaignLogistics.SPAWN_COMMANDS[key] == true
end

--- What a paid spawn costs its side: the points of the units it made, in credits for the players' side
--- (`economy.credits_per_point` credits a point), in resource points for the other, from its air stock for aircraft
--- and its ground stock for the rest (FEAT-CAMPAIGN-AIR-ECONOMY).
--- @param side string
--- @param points number
--- @param pool string|nil "air" or "ground"
--- @return number the cost
--- @return number what the side has
--- @return string "credits" or "resources"
local function spawnBill(side, points, pool)
  if side == veafCampaign.playerSide() then
    local credits = veafCampaignEconomy and veafCampaignEconomy.credits or 0
    return points * veafCampaign.setting("economy", "credits_per_point"), credits, "credits"
  end
  return points, veafCampaignLogistics.stock(side, pool), "resources"
end

--- Whether a DCS type is an aeroplane or a helicopter, as veafUnits knows it.
local function isAircraftType(typeName)
  local unit = veafUnits and veafUnits.findDcsUnit and typeName and veafUnits.findDcsUnit(typeName)
  return unit ~= nil and (unit.category == "Plane" or unit.category == "Helicopter")
end

--- The stock a spawn of these types is charged to: the air stock when it made an aircraft, the ground one otherwise.
--- @param types table DCS type names
--- @return string "air" or "ground"
function veafCampaignLogistics.spawnPool(types)
  for _, typeName in ipairs(types) do
    if isAircraftType(typeName) then
      return "air"
    end
  end
  return "ground"
end

--- Whether the side a spawn is for pays for it: a paid command, a side of the campaign, the campaign not over,
--- and for the other side, its resources counted.
local function payingSide(key, options)
  local side = sideName(options.side)
  if not veafCampaignLogistics.isPaidSpawn(key) or not side or veafCampaign.over then
    return nil
  end
  if side ~= veafCampaign.playerSide() and not veafCampaignLogistics.active then
    return nil
  end
  return side
end

--- Asked by veafSpawn before a person's spawn command runs, once for all its copies. What it will cost is only
--- known once its units exist — a random group draws them —, so the rule is the balance: a side with nothing,
--- or in debt, spawns nothing more until it is above zero again; anything else may run (David, 2026-11-16).
--- @param key string the command, as veafSpawn registers its handler
--- @param options table the parsed command: `side` the coalition it spawns for
--- @param requester number|nil the coalition to answer
--- @return boolean whether it may run
function veafCampaignLogistics.spawnGate(key, options, requester)
  local side = payingSide(key, options)
  if not side then
    return true
  end
  local _, balance, currency = spawnBill(side, 0, veafCampaignLogistics.AIR_SPAWN_COMMANDS[key] and "air" or "ground")
  if balance <= 0 then
    veafCampaignLogistics.counters.spawnsRefused = veafCampaignLogistics.counters.spawnsRefused + 1
    answerRequester(requester, veaf.t("campaign.spawn.refused_" .. currency, key, veaf.t("campaign.side." .. side), math.floor(balance)))
    return false
  end
  return true
end

--- The DCS type of every unit a spawn made: a group's units, or the static itself. The pathfinding vehicle a
--- convoy carries for its first seconds is not one of them.
local function spawnedTypes(name)
  local types = {}
  local group = Group.getByName(name)
  if group and group:isExist() then
    for _, unit in ipairs(group:getUnits() or {}) do
      local typeName = unit and unit:isExist() and unit:getTypeName()
      if typeName and not (veafUnits and typeName == veafUnits.DefaultPathfindingUnitType) then
        table.insert(types, typeName)
      end
    end
    return types
  end
  local static = StaticObject.getByName(name)
  if static then
    table.insert(types, static:getTypeName())
  end
  return types
end

--- Told by veafSpawn once a paid command spawned a group: the price of its units, unit by unit
--- (`veafCampaign.unitPrice`, David 2026-11-16), is charged in full — into debt when the balance is short, so
--- that a spawn is never cut in part; the side spawns nothing more while it is in debt. A group paid is
--- remembered: its survivors come home at the next load.
function veafCampaignLogistics.spawnPaid(key, options, groupName, requester)
  local side = payingSide(key, options)
  if not side then
    return
  end
  local types = spawnedTypes(groupName)
  local pool = veafCampaignLogistics.spawnPool(types)
  local cost, _, currency = spawnBill(side, veafCampaign.unitsPrice(types), pool)
  local balance
  if currency == "credits" then
    veafCampaignEconomy.credits = veafCampaignEconomy.credits - cost
    veafCampaignEconomy.book("credits", "spent", "spawn", cost)
    balance = veafCampaignEconomy.credits
    answerRequester(requester, veaf.t("campaign.spawn.paid_credits", key, #types, cost, balance))
  else
    veafCampaignLogistics.pay(side, cost, "debt", "spawn " .. key, "spawn", pool)
    balance = veafCampaignLogistics.stock(side, pool)
  end
  if balance < 0 then
    answerRequester(requester, veaf.t("campaign.spawn.in_debt_" .. currency, veaf.t("campaign.side." .. side), math.floor(balance)))
  end
  veafCampaignLogistics.counters.spawnsCharged = veafCampaignLogistics.counters.spawnsCharged + 1
  table.insert(veafCampaignLogistics.paidSpawns, { name = groupName, side = side, pool = pool })
  logger():info("spawn [%s] for %s paid %d for %d unit(s), balance %d: group [%s]", key, side, cost, #types, balance, tostring(groupName))
end

--- What the paid spawns still in the world are worth, by side: `{ [side] = ground points }`, and the aircraft's by side
--- in the second table.
function veafCampaignLogistics.paidSurvivors()
  local worth, airWorth = {}, {}
  for _, spawn in ipairs(veafCampaignLogistics.paidSpawns) do
    local group = Group.getByName(spawn.name)
    if group and group:isExist() then
      local types = {}
      for _, unit in ipairs(group:getUnits() or {}) do
        if unit and unit:isExist() and unit:getLife() >= 1 then
          table.insert(types, unit:getTypeName())
        end
      end
      local book = spawn.pool == "air" and airWorth or worth
      book[spawn.side] = (book[spawn.side] or 0) + veafCampaign.unitsPrice(types)
    end
  end
  return worth, airWorth
end

--- The policy a persistent campaign sets on the players' markers (`veafCommands.markerPolicy`): "disabled",
--- "ADMIN", or nil for the module's own level. An alias is its first word (veafShortcuts reads one only
--- there); a command is found anywhere in the text, as its module finds it — `_x _spawn bomb` is a bomb.
--- `_spawn` counts with its kind, `_move` only when it teleports.
--- @param text string the marker's text
--- @return string|nil
function veafCampaignLogistics.markerPolicy(text)
  local lower = type(text) == "string" and text:lower() or ""
  local alias = lower:match("^%s*(%-[%w_]+)")
  local commands = {}
  for word in lower:gmatch("(_[%w_]+)") do
    commands[word] = true
  end
  for kind in lower:gmatch("_spawn%s+([%w]+)") do
    commands["_spawn " .. kind] = true
  end
  local function listed(list)
    if alias and list[alias] then
      return true
    end
    for command in pairs(commands) do
      if list[command] then
        return true
      end
    end
    return false
  end
  if listed(veafCampaignLogistics.DISABLED_MARKERS) then
    return "disabled"
  end
  if listed(veafCampaignLogistics.ADMIN_MARKERS) or (commands["_move"] and lower:find("teleport", 1, true)) then
    return "ADMIN"
  end
  return nil
end

-------------------------------------------------------------------------------------------------------------------------------------------------------------
-- Demolition teams (ticket 15)
-------------------------------------------------------------------------------------------------------------------------------------------------------------

--- The nearest enemy factory with a building standing whose buildings are within `demolition.range`.
local function sapperTarget(point)
  local enemy, best, bestDistance = veafCampaign.enemyOf(veafCampaign.playerSide()), nil, nil
  for _, zone in ipairs(veafCampaign.zoneList) do
    if zone.placed and zone.entry.owner == enemy and zone:isFactory() and zone:structuresStanding() > 0 then
      local d = distance2d(zone:structuresCenter(), point)
      if d <= veafCampaign.setting("demolition", "range") and (not bestDistance or d < bestDistance) then
        best, bestDistance = zone, d
      end
    end
  end
  return best
end

local function walk(group, from, to)
  local route = {
    { x = from.x, y = from.z, type = "Turning Point", action = "Off Road", speed = 5 },
    { x = to.x, y = to.z, type = "Turning Point", action = "Off Road", speed = 5 },
  }
  group:getController():setTask({ id = "Mission", params = { route = { points = route } } })
end

--- Follow one demolition team: sent to its factory the first time it is seen, plants its charges on every
--- standing building when it reaches their row, and walks back to where it was dropped.
--- @param groupName string
--- @param now number the mission time
function veafCampaignLogistics.followSapper(groupName, now)
  local group = Group.getByName(groupName)
  local unit = group and group:isExist() and group:getUnits()[1]
  if not unit then
    return
  end
  local point = unit:getPoint()
  local team = veafCampaignLogistics.sappers[groupName]
  if not team then
    local target = sapperTarget(point)
    team = { zone = target and target.name, dropPoint = { x = point.x, z = point.z } }
    veafCampaignLogistics.sappers[groupName] = team
    if not target then
      tell("campaign.demolition.no_target", veafCampaign.setting("demolition", "range") / 1000)
      return
    end
    veafCampaignLogistics.counters.teams = veafCampaignLogistics.counters.teams + 1
    walk(group, point, target:structuresCenter())
    tell("campaign.demolition.sent", veafCampaign.zoneLabel(target.name))
    return
  end
  local zone = team.zone and veafCampaign.zones[team.zone]
  if not zone or team.plantedAt then
    return
  end
  if distance2d(point, zone:structuresCenter()) <= veafCampaignLogistics.PLANT_DISTANCE then
    team.plantedAt = now
    team.charges = {}
    for index, structure in ipairs(zone.entry.structures or {}) do
      if structure.alive then
        table.insert(team.charges, index)
      end
    end
    walk(group, point, team.dropPoint)
    tell("campaign.demolition.planted", veafCampaign.zoneLabel(zone.name), #team.charges, veafCampaign.setting("demolition", "fuse"))
  end
end

--- Blow the charges whose fuse has burnt, whether their team is still alive or not.
--- @param now number the mission time
function veafCampaignLogistics.blowCharges(now)
  for _, team in pairs(veafCampaignLogistics.sappers) do
    if team.plantedAt and not team.blownAt and now >= team.plantedAt + veafCampaign.setting("demolition", "fuse") then
      team.blownAt = now
      local zone = veafCampaign.zones[team.zone]
      for _, index in ipairs(team.charges or {}) do
        local structure = zone and zone.entry.structures[index]
        if structure and structure.alive then
          local static = StaticObject.getByName(veafCampaign.structureName(zone, index))
          local life = static and static.getLife and static:getLife() or 0
          local position = { x = structure.x, y = land.getHeight({ x = structure.x, y = structure.z }), z = structure.z }
          trigger.action.explosion(position, math.max(veafCampaignLogistics.CHARGE_POWER, life))
          veafCampaignLogistics.counters.charges = veafCampaignLogistics.counters.charges + 1
        end
      end
      logger():info("the sappers' charges blow in [%s]", tostring(team.zone))
    end
  end
end

--- A building fell: if sappers' charges blew in its zone just before, it is theirs, and the side is paid.
function veafCampaignLogistics.onStructureLost(zone)
  for _, team in pairs(veafCampaignLogistics.sappers) do
    if team.zone == zone.name and team.blownAt and timer.getTime() - team.blownAt <= veafCampaignLogistics.BLAST_CREDIT_SECONDS then
      veafCampaignLogistics.counters.demolished = veafCampaignLogistics.counters.demolished + 1
      if veafCampaignEconomy and veafCampaignEconomy.earn then
        veafCampaignEconomy.earn(
          veafCampaign.setting("economy", "demolition"),
          "campaign.credits.demolition",
          veafCampaign.zoneLabel(zone.name)
        )
      end
      return
    end
  end
end

--- The demolition teams the players' side has dropped, followed each beat.
function veafCampaignLogistics.followSappers(now)
  if CTLDTroopManager and CTLDTroopManager.getInstance then
    local ok, manager = pcall(CTLDTroopManager.getInstance)
    local dropped = ok and manager and manager._droppedGroups and manager._droppedGroups[playerCoalition()]
    local template = veafCampaign.setting("demolition", "troops")
    for _, groupName in ipairs(dropped or {}) do
      if veafCampaign.ctldTroopTemplate(groupName) == template then
        veafCampaignLogistics.followSapper(groupName, now)
      end
    end
  end
  veafCampaignLogistics.blowCharges(now)
end

-------------------------------------------------------------------------------------------------------------------------------------------------------------
-- Warehouse stocks (ticket 16)
-------------------------------------------------------------------------------------------------------------------------------------------------------------

--- The DCS warehouse of an airfield zone, or nil.
local function warehouseOf(zone)
  local airbase = zone.entry.airbase and Airbase.getByName(zone.entry.airbase)
  if not (airbase and airbase.getWarehouse) then
    return nil
  end
  local ok, warehouse = pcall(airbase.getWarehouse, airbase)
  return ok and warehouse or nil
end

--- The airfield a cargo goes back to in the save: the one it was loaded at, or the first other one the players' side
--- holds when the enemy took that one meanwhile.
--- @param cargo table
--- @return string|nil the zone's name, nil when the players' side has no airfield left
local function cargoHome(cargo)
  local side = veafCampaign.playerSide()
  local origin = veafCampaign.zones[cargo.from]
  if origin and origin.entry.owner == side then
    return cargo.from
  end
  for _, zone in ipairs(veafCampaign.zoneList) do
    if zone.entry.owner == side and warehouseOf(zone) then
      return zone.name
    end
  end
  return nil
end

--- An airfield zone's inventory as the save keeps it: with the weapons aboard the aircraft that go back there
--- (`cargoHome`), since a restart restores neither the aircraft nor its cargo.
--- @param zoneName string
--- @param inventory table|nil what its warehouse holds now, left as it is
--- @return table|nil the inventory to save
function veafCampaignLogistics.warehouseWithCargo(zoneName, inventory)
  local weapons = nil
  for _, cargo in pairs(inventory and veafCampaignLogistics.cargo or {}) do
    if cargoHome(cargo) == zoneName then
      weapons = weapons or veaf.deepCopy(inventory.weapon or {})
      for name, count in pairs(cargo.items) do
        weapons[name] = (weapons[name] or 0) + count
      end
    end
  end
  if not weapons then
    return inventory
  end
  local saved = {}
  for key, value in pairs(inventory) do
    saved[key] = value
  end
  saved.weapon = weapons
  return saved
end

--- Set each airfield zone's weapon counts back to what the save read: a count of DCS's unlimited is left.
--- @return number the warehouses restored
function veafCampaignLogistics.restoreWarehouses()
  local restored = 0
  for _, zone in ipairs(veafCampaign.zoneList) do
    local saved = zone.entry.saved_warehouse
    local warehouse = type(saved) == "table" and type(saved.weapon) == "table" and warehouseOf(zone)
    if warehouse then
      for name, count in pairs(saved.weapon) do
        if type(count) == "number" and count < veafCampaignLogistics.UNLIMITED then
          pcall(warehouse.setItem, warehouse, name, count)
        end
      end
      restored = restored + 1
    end
    zone.entry.saved_warehouse = nil
  end
  veafCampaignLogistics.counters.warehousesRestored = restored
  return restored
end

--- The players' airfield zone a unit is on the ground at, or nil.
local function airfieldUnder(unit)
  if unit:inAir() then
    return nil
  end
  local point = unit:getPoint()
  for _, zone in ipairs(veafCampaign.zoneList) do
    if zone.placed and zone.entry.airbase and zone.entry.owner == veafCampaign.playerSide() then
      if distance2d(point, zone:getCenter()) <= (zone.entry.radius or 2000) then
        return zone
      end
    end
  end
  return nil
end

--- Whether a unit can carry weapons from one warehouse to another: a helicopter, or a transport aircraft.
local function isTransport(unit)
  local desc = unit:getDesc() or {}
  return desc.category == Unit.Category.HELICOPTER or (desc.attributes and desc.attributes["Transports"]) == true
end

--- The player's unit a radio command of the group menu comes from, and how to answer it. veafRadio hands
--- a command registered without parameters the unit name alone, and `{ parameters, unitName }` otherwise.
local function caller(parameters)
  local unitName = parameters
  if type(parameters) == "table" then
    unitName = parameters[2]
  end
  local unit = unitName and Unit.getByName(unitName)
  if not unit then
    return nil
  end
  local group = unit:getGroup()
  local groupId = group and group:getID()
  return unit, unitName, function(key, ...)
    trigger.action.outTextForGroup(groupId, veaf.t(key, ...), 15)
  end
end

--- Radio command: take `warehouse.load` of each weapon the airfield holds into the aircraft.
function veafCampaignLogistics.loadWeapons(parameters)
  local unit, unitName, answer = caller(parameters)
  if not unit then
    return
  end
  local zone = airfieldUnder(unit)
  local warehouse = zone and warehouseOf(zone)
  if not isTransport(unit) then
    return answer("campaign.warehouse.not_transport")
  elseif not warehouse then
    return answer("campaign.warehouse.not_here")
  elseif veafCampaignLogistics.cargo[unitName] then
    return answer("campaign.warehouse.already_loaded")
  end
  local ok, inventory = pcall(warehouse.getInventory, warehouse)
  local wanted, items, total = veafCampaign.setting("warehouse", "load"), {}, 0
  for name, count in pairs(ok and type(inventory) == "table" and inventory.weapon or {}) do
    if type(count) == "number" and count > 0 and count < veafCampaignLogistics.UNLIMITED then
      local take = math.min(count, wanted)
      pcall(warehouse.removeItem, warehouse, name, take)
      items[name], total = take, total + take
    end
  end
  if total == 0 then
    return answer("campaign.warehouse.empty", veafCampaign.zoneLabel(zone.name))
  end
  veafCampaignLogistics.cargo[unitName] = { from = zone.name, items = items, total = total }
  veafCampaignLogistics.counters.loads = veafCampaignLogistics.counters.loads + 1
  answer("campaign.warehouse.loaded", total, veafCampaign.zoneLabel(zone.name))
end

--- Radio command: unload the aircraft's weapons into the warehouse of another airfield of the side.
function veafCampaignLogistics.unloadWeapons(parameters)
  local unit, unitName, answer = caller(parameters)
  if not unit then
    return
  end
  local cargo = veafCampaignLogistics.cargo[unitName]
  local zone = airfieldUnder(unit)
  local warehouse = zone and warehouseOf(zone)
  if not cargo then
    return answer("campaign.warehouse.nothing_aboard")
  elseif not warehouse or zone.name == cargo.from then
    return answer("campaign.warehouse.not_there")
  end
  for name, count in pairs(cargo.items) do
    pcall(warehouse.addItem, warehouse, name, count)
  end
  veafCampaignLogistics.cargo[unitName] = nil
  veafCampaignLogistics.counters.unloads = veafCampaignLogistics.counters.unloads + 1
  answer("campaign.warehouse.unloaded", cargo.total, veafCampaign.zoneLabel(zone.name))
  -- paid once per airfield and per life of the aircraft: weapons carried back and forth earn nothing more
  local delivered = veafCampaignLogistics.delivered[unitName] or {}
  veafCampaignLogistics.delivered[unitName] = delivered
  local paid = not delivered[zone.name]
  delivered[zone.name] = true
  if paid and veafCampaignEconomy and veafCampaignEconomy.earnBy then
    local unit = Unit.getByName(unitName)
    local ok, pilot = false, nil
    if unit and unit.getPlayerName then
      ok, pilot = pcall(unit.getPlayerName, unit)
    end
    veafCampaignEconomy.earnBy(
      ok and pilot or nil,
      veafCampaign.setting("economy", "warehouse_delivery"),
      "campaign.credits.warehouse",
      zone.name
    )
  end
end

--- Radio command: what the aircraft carries.
function veafCampaignLogistics.reportCargo(parameters)
  local unit, unitName, answer = caller(parameters)
  if not unit then
    return
  end
  local cargo = veafCampaignLogistics.cargo[unitName]
  if not cargo then
    return answer("campaign.warehouse.nothing_aboard")
  end
  answer("campaign.warehouse.cargo", cargo.total, veafCampaign.zoneLabel(cargo.from))
end

--- A player's aircraft is lost, or a new one is born under its name: its cargo is gone.
function veafCampaignLogistics.onAircraftGone(event)
  local name = veafEventHandler.unitNameFromEvent(event)
  if name then
    veafCampaignLogistics.delivered[name] = nil
  end
  if name and veafCampaignLogistics.cargo[name] then
    veafCampaignLogistics.cargo[name] = nil
    logger():info("the weapons aboard [%s] are lost", name)
  end
end

-------------------------------------------------------------------------------------------------------------------------------------------------------------
-- Radio menu, loop, save, self-check, initialisation
-------------------------------------------------------------------------------------------------------------------------------------------------------------

--- The players' menus under Campaign: the supply network, and the warehouse commands of each aircraft.
function veafCampaignLogistics.buildRadioMenu()
  if not (veafRadio and veafCampaign.rootPath) then
    return
  end
  if veafCampaignLogistics.active then
    veafRadio.addCommandToSubmenu(
      veaf.t("menu.campaign.network"),
      veafCampaign.rootPath,
      veafCampaignLogistics.reportNetwork,
      nil,
      veafRadio.USAGE_ForAll
    )
  end
  if veafCampaign.setting("warehouse", "enabled") then
    local path = veafRadio.addSubMenu(veaf.t("menu.campaign.warehouse"), veafCampaign.rootPath, playerCoalition())
    veafRadio.addCommandToSubmenu(
      veaf.t("menu.campaign.warehouse_load"),
      path,
      veafCampaignLogistics.loadWeapons,
      nil,
      veafRadio.USAGE_ForGroup
    )
    veafRadio.addCommandToSubmenu(
      veaf.t("menu.campaign.warehouse_unload"),
      path,
      veafCampaignLogistics.unloadWeapons,
      nil,
      veafRadio.USAGE_ForGroup
    )
    veafRadio.addCommandToSubmenu(
      veaf.t("menu.campaign.warehouse_cargo"),
      path,
      veafCampaignLogistics.reportCargo,
      nil,
      veafRadio.USAGE_ForGroup
    )
  end
  veafRadio.refreshRadioMenu()
end

--- `, concentrated on [base]` while a side concentrates its defence (FEAT-CAMPAIGN-AIR-ECONOMY 05), else nothing.
local function priorityText(side)
  local base = veafCampaignOps and veafCampaignOps.priorityBase and veafCampaignOps.priorityBase(side)
  return base and (", concentrated on [" .. base .. "]") or ""
end

--- The campaign's state in one line, for the testing period's log: each side's stocks, production, zones,
--- deliveries on their way, flights up and raid out, and the players' credits.
function veafCampaignLogistics.statusText()
  local parts = {}
  for _, side in ipairs(SIDE_NAMES) do
    local zones = 0
    for _, zone in ipairs(veafCampaign.zoneList) do
      if zone.placed and zone.entry.owner == side then
        zones = zones + 1
      end
    end
    local flights = veafCampaignOps and veafCampaignOps.flightsUp and veafCampaignOps.flightsUp(side) or 0
    local raid = veafCampaignOps and veafCampaignOps.raidUnderway and veafCampaignOps.raidUnderway(side)
    table.insert(
      parts,
      string.format(
        "%s: %d zones, ground %d (+%d/h), air %d (+%d/h)%s, %d deliveries, %d flights up, raid %s",
        side,
        zones,
        math.floor(veafCampaignLogistics.stock(side)),
        math.floor(veafCampaignLogistics.productionPerHour(side)),
        math.floor(veafCampaignLogistics.stock(side, "air")),
        math.floor(veafCampaignLogistics.productionPerHour(side, "air")),
        priorityText(side),
        veafCampaignLogistics.deliveriesUnderway(side),
        flights,
        raid and ("on " .. raid.target) or "none"
      )
    )
  end
  local credits = veafCampaignEconomy and veafCampaignEconomy.credits or 0
  return table.concat(parts, " | ") .. string.format(" | players' credits %d", math.floor(credits))
end

--- One beat, inside veafCampaign's loop.
function veafCampaignLogistics.beat(now)
  local elapsed = now - (veafCampaignLogistics.lastBeat or now)
  veafCampaignLogistics.lastBeat = now
  if veafCampaign.over then
    return
  end
  if veafCampaignLogistics.active then
    veafCampaignLogistics.produce(elapsed)
    veafCampaignLogistics.arriveDeliveries(now)
    veafCampaignLogistics.dispatchDeliveries(now)
  end
  veafCampaignLogistics.followSappers(now)
  if veafCampaign.debugging() and now >= (veafCampaignLogistics.nextStatus or 0) then
    veafCampaignLogistics.nextStatus = now + veafCampaign.setting("debug_status_seconds")
    veafCampaign.debug("STATUS", "%s", veafCampaignLogistics.statusText())
  end
end

--- What the save keeps: the stocks and the depots' stores, and what is on its way or was bought and still
--- stands — paid back at the next load, since none of it is restored.
function veafCampaignLogistics.save()
  local away, airAway = veafCampaignLogistics.paidSurvivors()
  for _, delivery in ipairs(veafCampaignLogistics.deliveries) do
    -- a retired convoy is refunded already: its delivery only waits for the next beat to leave the list. Not `ended`:
    -- the save at the mission's end may find no unit left in the world, and that is no loss
    if not (delivery.convoy and delivery.convoy.retired) then
      away[delivery.side] = (away[delivery.side] or 0) + delivery.cost
    end
  end
  local stocks, airStocks = {}, {}
  for _, side in ipairs(SIDE_NAMES) do
    stocks[side] = math.floor(veafCampaignLogistics.stock(side))
    airStocks[side] = math.floor(veafCampaignLogistics.stock(side, "air"))
  end
  return {
    stocks = stocks,
    air_stocks = airStocks,
    depots = veafCampaignLogistics.depotStores,
    away = away,
    air_away = airAway,
  }
end

--- Take back what the save kept, and add what comes home.
function veafCampaignLogistics.load(saved)
  if type(saved) == "table" then
    for _, side in ipairs(SIDE_NAMES) do
      local stock = type(saved.stocks) == "table" and tonumber(saved.stocks[side])
      local airStock = type(saved.air_stocks) == "table" and tonumber(saved.air_stocks[side])
      if stock and not airStock then
        -- a save of the single stock (before FEAT-CAMPAIGN-AIR-ECONOMY): split by `resources.air_share`
        airStock = math.floor(stock * veafCampaign.setting("resources", "air_share") / 100 + 0.5)
        logger():info(
          "%s's single stock of %d points is split on load: %d to its air stock, %d to its ground stock (resources.air_share %s%%)",
          side,
          stock,
          airStock,
          stock - airStock,
          tostring(veafCampaign.setting("resources", "air_share"))
        )
        stock = stock - airStock
      end
      if stock then
        veafCampaignLogistics.stocks[side] = stock
      end
      if airStock then
        veafCampaignLogistics.airStocks[side] = airStock
      end
      local away = type(saved.away) == "table" and tonumber(saved.away[side])
      if away then
        veafCampaignLogistics.credit(side, away)
      end
      local airAway = type(saved.air_away) == "table" and tonumber(saved.air_away[side])
      if airAway then
        veafCampaignLogistics.credit(side, airAway, nil, "air")
      end
    end
    for name, store in pairs(type(saved.depots) == "table" and saved.depots or {}) do
      veafCampaignLogistics.depotStores[name] = tonumber(store)
    end
  end
  for side, worth in pairs(veafCampaign.homecoming or {}) do
    veafCampaignLogistics.credit(side, worth)
  end
end

--- The self-check's lines.
function veafCampaignLogistics.selfCheck(verdict)
  local c, lines = veafCampaignLogistics.counters, {}
  if veafCampaignLogistics.active then
    table.insert(
      lines,
      verdict(
        true,
        "campaign.check.resources",
        math.floor(veafCampaignLogistics.stock("blue")),
        math.floor(veafCampaignLogistics.productionPerHour("blue")),
        math.floor(veafCampaignLogistics.stock("blue", "air")),
        math.floor(veafCampaignLogistics.productionPerHour("blue", "air")),
        math.floor(veafCampaignLogistics.stock("red")),
        math.floor(veafCampaignLogistics.productionPerHour("red")),
        math.floor(veafCampaignLogistics.stock("red", "air")),
        math.floor(veafCampaignLogistics.productionPerHour("red", "air")),
        math.floor(c.spent.blue or 0),
        math.floor(c.spent.red or 0)
      )
    )
    local cut = {}
    for _, side in ipairs(SIDE_NAMES) do
      local delays = veafCampaignLogistics.supplyDelays(side)
      for _, zone in ipairs(veafCampaign.zoneList) do
        if zone.placed and zone.entry.owner == side and not delays[zone.name] then
          table.insert(cut, zone.name)
        end
      end
    end
    table.insert(
      lines,
      verdict(true, "campaign.check.network", #veafCampaignLogistics.deliveries, c.ordered, c.arrived, c.lost, table.concat(cut, ", "))
    )
  else
    table.insert(lines, verdict(true, "campaign.check.resources_off"))
  end
  table.insert(lines, verdict(true, "campaign.check.spawns", c.spawnsCharged, c.spawnsRefused))
  table.insert(lines, verdict(true, "campaign.check.demolition", c.teams, c.charges, c.demolished))
  if veafCampaign.setting("warehouse", "enabled") then
    table.insert(lines, verdict(true, "campaign.check.warehouse", c.warehousesRestored, c.loads, c.unloads))
  end
  return lines
end

--- Start the logistics of a persistent campaign. Called by veafCampaign.initialize, before the sorties and
--- the economy, which pay from it.
function veafCampaignLogistics.initialize()
  logger():info("Initializing module")
  veafCampaignLogistics.active = veafCampaign.setting("resources", "enabled") == true
  veafCampaignLogistics.stocks, veafCampaignLogistics.deliveries, veafCampaignLogistics.depotStores = {}, {}, {}
  veafCampaignLogistics.airStocks = {}
  veafCampaignLogistics.delaysCache = {}
  veafCampaignLogistics.paidSpawns, veafCampaignLogistics.sappers, veafCampaignLogistics.cargo = {}, {}, {}
  veafCampaignLogistics.delivered, veafCampaignLogistics.retryAt = {}, {}
  veafCampaignLogistics.lastBeat, veafCampaignLogistics.nextStatus = nil, nil
  veafCampaignLogistics.counters = {
    refused = {},
    spent = {},
    produced = {},
    airLost = {},
    ordered = 0,
    arrived = 0,
    lost = 0,
    unneeded = 0,
    spawnsCharged = 0,
    spawnsRefused = 0,
    teams = 0,
    charges = 0,
    demolished = 0,
    warehousesRestored = 0,
    loads = 0,
    unloads = 0,
  }
  for _, side in ipairs(SIDE_NAMES) do
    veafCampaignLogistics.stocks[side] = veafCampaign.sideSetting("resources", "start", side)
    veafCampaignLogistics.airStocks[side] = veafCampaignLogistics.airStart(side)
  end
  veafCampaignLogistics.load(veafCampaign.savedPart("logistics"))
  veafCampaign.saveParts.logistics = { save = veafCampaignLogistics.save }
  if veafCampaign.setting("warehouse", "enabled") then
    veafCampaignLogistics.restoreWarehouses()
  end
  if veafSpawn then
    veafSpawn.spawnGate = veafCampaignLogistics.spawnGate
    veafSpawn.spawnPaid = veafCampaignLogistics.spawnPaid
  end
  if veafCommands then
    veafCommands.markerPolicy = veafCampaignLogistics.markerPolicy
  end
  table.insert(veafCampaign.beatHooks, veafCampaignLogistics.beat)
  table.insert(veafCampaign.selfChecks, veafCampaignLogistics.selfCheck)
  veafCampaign.listen("structure_lost", veafCampaignLogistics.onStructureLost)
  veafEventHandler.addCallback(
    "veafCampaignLogistics.onAircraftGone",
    { "S_EVENT_DEAD", "S_EVENT_CRASH", "S_EVENT_PILOT_DEAD", "S_EVENT_EJECTION", "S_EVENT_BIRTH" },
    veafCampaignLogistics.onAircraftGone
  )
  veafCampaignLogistics.buildRadioMenu()
  return true
end

veaf.loggers.get(veafCampaignLogistics.Id):info(veaf.loggers.get(veafCampaignLogistics.Id):getVersionInfo())
