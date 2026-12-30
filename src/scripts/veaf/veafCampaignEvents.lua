------------------------------------------------------------------
-- VEAF persistent campaign: the friendly assaults and the events
-- By Zip (2026)
--
-- Features (FEAT-CAMPAIGN-REX-FEEDBACK-2026-12-12 tickets 04 and 05):
-- ---------
-- * A friendly assault: when the players' side is listed in `attacks`, its assault convoys leave on their own, and an
--   `escort` task asks the players to cover each. Bound by the rule on every automatic sortie: a
--   budget per hour, the reserve kept, a back-off after losses, one at a time per target, a log line per sortie and per
--   refusal.
-- * A convoy calling for support: a friendly convoy under fire while players fly posts a `support` task, paid when the
--   convoy gets out of it, and costing the side credits when it is destroyed.
-- * A JTAC near an objective: while players attack an enemy zone, a drone joins them over it for a while, one at a time.
--
-- Runs inside veafCampaign's single loop, and only in a persistent campaign.
--
-- See the documentation : https://veaf.github.io/documentation/
------------------------------------------------------------------
veafCampaignEvents = {}

--- Identifier. All output in DCS.log will start with this.
veafCampaignEvents.Id = "CAMPAIGNEVT"

-- trace level, specific to this module
--veafCampaignEvents.LogLevel = "trace"
veaf.loggers.new(veafCampaignEvents.Id, veafCampaignEvents.LogLevel)

--- A convoy is under fire when it fired or was hit less than this many seconds ago: two beats of the campaign's loop.
veafCampaignEvents.UNDER_FIRE_SECONDS = 20

--- The laser code of the event's drone, not the one of the drone bought in the shop (`veafCampaignEconomy.JTAC_CODE`).
veafCampaignEvents.JTAC_CODE = 1687

--- The type the drone is paid as, from the air stock.
veafCampaignEvents.JTAC_TYPE = "MQ-9 Reaper"

--- The drone over an objective: `{ name, zone, leavesAt }`, nil when there is none. Not saved: it does not outlive the
--- mission.
veafCampaignEvents.jtac = nil

--- The mission time from which another drone may come.
veafCampaignEvents.nextJtacAt = 0

local function logger()
  return veaf.loggers.get(veafCampaignEvents.Id)
end

--- Write why something is not sent, once until the reason changes: it is looked at again at every beat.
--- @param key string what is refused
--- @param reason string what the comparison reads: no figure that moves at every beat
--- @param text string|nil the line, `reason` when nil
local function refuse(key, reason, text)
  if veafCampaign.toldOnce[key] ~= reason then
    veafCampaign.toldOnce[key] = reason
    logger():info("%s", text or reason)
  end
end

--- The players of the players' side in the air now.
--- @return table the units
function veafCampaignEvents.airbornePlayers()
  local flying = {}
  for _, unit in ipairs(coalition.getPlayers(veafCampaign.SIDES[veafCampaign.playerSide()]) or {}) do
    if unit and unit:isExist() and unit:inAir() then
      table.insert(flying, unit)
    end
  end
  return flying
end

--- Why an automatic sortie of the players' side may not be paid now, or nil: the hour's budget, then the reserve.
--- @param side string
--- @param price number points
--- @param pool string "ground" or "air"
--- @param now number the mission time
--- @return string|nil the reason, with no figure that moves
--- @return string|nil the same with its figures, for the log
local function unpayable(side, price, pool, now)
  local left = veafCampaignOps.autoBudgetLeft(side, now, pool)
  if price > left then
    return "over budget",
      string.format(
        "its automatic sorties spent their %d%% of the %s stock this hour (%d points left, this costs %d)",
        veafCampaign.setting("resources", "auto_share"),
        pool,
        math.max(0, math.floor(left)),
        price
      )
  elseif not veafCampaign.canPay(side, price, nil, pool) then
    return "under reserve", string.format("%d points would take its %s stock under the reserve", price, pool)
  end
  return nil
end

-------------------------------------------------------------------------------------------------------------------------------------------------------------
-- The friendly assaults (ticket 04)
-------------------------------------------------------------------------------------------------------------------------------------------------------------

--- Send an assault convoy of the players' side that nobody ordered, and post its `escort` task.
--- @param side string the players' side
--- @param from table the zone it leaves from
--- @param to table the zone it goes to
--- @return table|nil the convoy's record
--- @return boolean|nil true when it only waits for points: worth trying again later
function veafCampaignEvents.sendAssault(side, from, to)
  local key = "friendly assault " .. to.name
  local price, armor = veafCampaignDirected.convoyEstimate(side, from)
  if not price then
    refuse(key, "no armour", string.format("%s sends no assault on [%s]: no armour of the era to price", side, to.name))
    return nil
  end
  local now = timer.getTime()
  local reason, why = unpayable(side, price, "ground", now)
  if reason then
    refuse(key, reason, string.format("%s sends no assault on [%s]: %s", side, to.name, why))
    return nil, true
  end
  local record = veafCampaign.sendConvoy(side, from, to, nil, armor)
  if not record then
    return nil
  end
  veafCampaign.forgetTold(key)
  record.auto = true
  local spent = veafCampaign.unitsPrice(record.sent)
  veafCampaignOps.bookAuto(side, spent, "ground", now)
  logger():info("%s sends an assault on its own: [%s] from [%s] to [%s], %d points", side, record.name, from.name, to.name, spent)
  veafCampaignEconomy.post({ kind = "escort", zone = to.name, convoy = record })
  return record
end

--- Whether a convoy was destroyed on the road: ended, neither the garrison of the zone it took nor taken off the road.
--- @param record table the convoy's record
--- @return boolean
function veafCampaignEvents.convoyLost(record)
  return record.ended == true and not record.retired and #(record.absorbed or {}) == 0
end

--- Judge the automatic assaults that ended: one that took its zone clears the target's failures, one destroyed is a
--- failure, and two in a row give the target up for `route_failure_seconds`. One that never arrived or fell back was
--- counted when it was told to leave (`veafCampaign.checkConvoyGoal`).
--- @param side string the players' side
function veafCampaignEvents.reviewAssaults(side)
  for _, record in ipairs(veafCampaign.convoys) do
    if record.auto and record.ended and not record.reviewed then
      record.reviewed = true
      if #(record.absorbed or {}) > 0 then
        veafCampaign.recordSuccess("convoy", side, record.to)
      elseif veafCampaignEvents.convoyLost(record) and not record.retiring then
        veafCampaign.recordFailure("convoy", side, record.from, record.to, "destroyed")
      end
    end
  end
end

-------------------------------------------------------------------------------------------------------------------------------------------------------------
-- A convoy calling for support (ticket 05)
-------------------------------------------------------------------------------------------------------------------------------------------------------------

--- Post a `support` task for each friendly convoy, assault or supply, that comes under fire while players fly. A convoy
--- calls once.
--- @param side string the players' side
--- @param now number the mission time
function veafCampaignEvents.callForSupport(side, now)
  if veafCampaign.setting("events", "convoy_support") ~= true or #veafCampaignEvents.airbornePlayers() == 0 then
    return
  end
  for _, record in ipairs(veafCampaign.convoys) do
    local lastFire = record.side == side and not record.ended and not record.calledAt and veafCampaign.convoyLastFire(record)
    if lastFire and now - lastFire <= veafCampaignEvents.UNDER_FIRE_SECONDS then
      record.calledAt = now
      logger():info("convoy [%s] to [%s] calls for support", record.name, record.to)
      veafCampaign.announce(
        side,
        side,
        veaf.t(
          "campaign.event.convoy_support",
          veafCampaign.zoneTitle(record.from),
          veafCampaign.zoneTitle(record.to),
          veafCampaign.setting("events", "support_penalty")
        ),
        20
      )
      veafCampaignEconomy.post({ kind = "support", zone = record.to, convoy = record })
    end
  end
end

--- Where a convoy's task stands. An `escort` is done once the zone is taken, withdrawn when the convoy ends otherwise. A
--- `support` is done once nothing was fired for `retire_quiet_seconds` or the convoy arrived; destroyed, it is failed, or
--- withdrawn when no player flies any more; taken off the road before it arrived, it is withdrawn.
--- @param task table
--- @return string|nil "done", "failed", "withdrawn" or nil
function veafCampaignEvents.taskState(task)
  local record = task.convoy
  local lost = veafCampaignEvents.convoyLost(record)
  local held = veafCampaign.zones[record.to].entry.owner == record.side
  if task.kind == "escort" then
    if not lost and held then
      return "done"
    end
    return record.ended and "withdrawn" or nil
  end
  if lost then
    return #veafCampaignEvents.airbornePlayers() > 0 and "failed" or "withdrawn"
  end
  if record.ended then
    -- a supply convoy goes to a zone its side already holds: only its delivery counts
    local arrived = record.arrived or #(record.absorbed or {}) > 0 or (record.kind ~= "supply" and held)
    return arrived and "done" or "withdrawn"
  end
  local quietSince = math.max(record.calledAt, veafCampaign.convoyLastFire(record) or 0)
  local quiet = timer.getTime() - quietSince >= veafCampaign.setting("retire_quiet_seconds")
  return quiet and "done" or nil
end

-------------------------------------------------------------------------------------------------------------------------------------------------------------
-- A JTAC over the objective the players attack (ticket 05)
-------------------------------------------------------------------------------------------------------------------------------------------------------------

--- The enemy zone the players attack: the last one to lose a unit or a building, less than `network.under_fire_seconds`
--- ago, with a player flying within `events.jtac_range`. A zone with a living drone bought in the shop is left out, and
--- one where the drones were lost.
--- @param now number the mission time
--- @return table|nil the zone
function veafCampaignEvents.attackedZone(now)
  local own = veafCampaign.playerSide()
  local players = veafCampaignEvents.airbornePlayers()
  local range = veafCampaign.setting("events", "jtac_range")
  local best = nil
  for _, zone in ipairs(veafCampaign.zoneList) do
    local attacked = zone.placed
      and zone.entry.owner == veafCampaign.enemyOf(own)
      and zone.lastLossAt
      and zone.lastLossOwner == zone.entry.owner -- not what we lost there before the enemy took it
      and now - zone.lastLossAt < veafCampaign.setting("network", "under_fire_seconds")
      and (best == nil or zone.lastLossAt > best.lastLossAt)
      and not veafCampaignEconomy.droneOver(zone)
      and not veafCampaign.givenUp("jtac", own, zone.name)
    if attacked then
      local center = zone:getCenter()
      for _, unit in ipairs(players) do
        local point = unit:getPoint()
        if (point.x - center.x) ^ 2 + (point.z - center.z) ^ 2 <= range ^ 2 then
          best = zone
          break
        end
      end
    end
  end
  return best
end

--- Whether the mission has the drone's template: without it, `veafSpawn` tells every player it is missing.
local function hasDrone()
  for name in pairs(veafSpawn and veafSpawn.airUnitTemplates or {}) do
    if name:upper():find("MQ9", 1, true) then
      return true
    end
  end
  return false
end

--- Send a drone over the zone the players attack, paid from the side's air stock.
--- @param side string the players' side
--- @param now number the mission time
function veafCampaignEvents.sendJtac(side, now)
  local zone = veafCampaignEvents.attackedZone(now)
  if not zone then
    return
  end
  if not hasDrone() then
    refuse("event jtac", "no template", "no JTAC event: the mission has no MQ-9 template")
    return
  end
  local price = veafCampaign.unitPrice(veafCampaignEvents.JTAC_TYPE)
  -- the friendly CAP comes first: it spends the same hour's budget, and a drone must not keep it on the ground
  local kept = veafCampaign.sideListed("cap", side) and veafCampaignOps.flightPrice(side, "cap") or 0
  local reason, why = unpayable(side, price + kept, "air", now)
  if reason then
    refuse("event jtac", reason, string.format("%s sends no JTAC over [%s]: %s", side, zone.name, why))
    return
  end
  -- whatever comes of it, the next one waits
  veafCampaignEvents.nextJtacAt = now + veafCampaign.setting("events", "jtac_cooldown_seconds")
  local name = veafCampaignEconomy.launchDrone(zone, veafCampaignEvents.JTAC_CODE)
  if not name then
    logger():warn("the JTAC over [%s] could not be launched", zone.name)
    return
  end
  veafCampaign.forgetTold("event jtac")
  veafCampaign.pay(side, price, nil, "a JTAC", "flight", "air")
  veafCampaignOps.bookAuto(side, price, "air", now)
  local seconds = veafCampaign.setting("events", "jtac_seconds")
  veafCampaignEvents.jtac = { name = name, zone = zone.name, leavesAt = now + seconds }
  logger():info("JTAC [%s] over [%s] for %d s, %d points", name, zone.name, seconds, price)
  veafCampaign.announce(
    side,
    side,
    veaf.t("campaign.event.jtac", veafCampaign.zoneTitle(zone.name), veafCampaignEvents.JTAC_CODE, math.floor(seconds / 60 + 0.5)),
    20
  )
  veafCampaignEconomy.reveal(zone, seconds, "jtac")
end

--- Follow the drone: one lost is a failure over its zone, one whose time is up or whose zone fell goes home. The next one
--- waits `events.jtac_cooldown_seconds` from then.
--- @param side string the players' side
--- @param now number the mission time
function veafCampaignEvents.followJtac(side, now)
  local jtac = veafCampaignEvents.jtac
  local group = Group.getByName(jtac.name)
  local alive = group ~= nil and group:isExist()
  if alive and now < jtac.leavesAt and veafCampaign.zones[jtac.zone].entry.owner == veafCampaign.enemyOf(side) then
    return
  end
  veafCampaignEvents.jtac = nil
  veafCampaignEvents.nextJtacAt = now + veafCampaign.setting("events", "jtac_cooldown_seconds")
  if not alive then
    veafCampaign.recordFailure("jtac", side, "the air", jtac.zone, "lost")
    return
  end
  if veaf.isCtldReady() then
    CTLDJTACManager.getInstance():stopAutoLase(jtac.name)
  end
  group:destroy()
  veafCampaign.recordSuccess("jtac", side, jtac.zone)
  logger():info("JTAC [%s] over [%s] goes home", jtac.name, jtac.zone)
  veafCampaign.announce(side, side, veaf.t("campaign.event.jtac_leaves", veafCampaign.zoneTitle(jtac.zone)))
end

-------------------------------------------------------------------------------------------------------------------------------------------------------------
-- The module
-------------------------------------------------------------------------------------------------------------------------------------------------------------

--- One beat, inside veafCampaign's loop.
--- @param now number the mission time
function veafCampaignEvents.beat(now)
  if veafCampaign.over then
    return
  end
  local side = veafCampaign.playerSide()
  veafCampaignEvents.reviewAssaults(side)
  veafCampaignEvents.callForSupport(side, now)
  if veafCampaignEvents.jtac then
    veafCampaignEvents.followJtac(side, now)
  elseif veafCampaign.setting("events", "jtac") == true and now >= veafCampaignEvents.nextJtacAt then
    veafCampaignEvents.sendJtac(side, now)
  end
end

--- Start the module. Called by veafCampaign.initialize.
function veafCampaignEvents.initialize()
  logger():info("Initializing module")
  veafCampaignEvents.jtac, veafCampaignEvents.nextJtacAt = nil, 0
  table.insert(veafCampaign.beatHooks, veafCampaignEvents.beat)
  return true
end

logger():info(logger():getVersionInfo())
