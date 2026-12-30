------------------------------------------------------------------
-- VEAF persistent campaign: the mission's objectives
-- By Zip (2026)
--
-- Features (FEAT-CAMPAIGN-CHAINED-MISSIONS ticket 01):
-- ---------
-- * A persistent mission declares objectives besides holding its zones, judged here at run time (a persistent
--   mission has no `apply`): destroy a factory or a depot, capture a zone, intercept N enemy convoys, shoot down N
--   bomber raids, destroy a zone's long-range battery, spare a zone.
-- * An objective met or failed is announced to the players and written into the save. A failed objective stays failed
--   and the campaign goes on (FIX-CAMPAIGN-DIRECTED-FOLLOWUPS 03, David, 2026-12-20: one quiet evening must not end a
--   campaign meant to last weeks). The mission ends once every objective is met or failed: won when at least one
--   other than a zone to spare is met; lost otherwise. A zone spared is met only as things stand: it is a constraint, so it
--   is not announced as met, is not ticked before the end, and never wins the mission by itself (#1570).
-- * What is destroyed, intercepted or shot down counts for good: a rebuilt factory does not take the objective back.
--   A capture is judged as it stands: a zone retaken by the enemy is not held any more.
--
-- Runs inside veafCampaign's single loop, and only in a persistent campaign whose data table lists objectives.
--
-- See the documentation : https://veaf.github.io/documentation/
------------------------------------------------------------------
veafCampaignObjectives = {}

--- Identifier. All output in DCS.log will start with this.
veafCampaignObjectives.Id = "CAMPAIGNOBJ"

-- trace level, specific to this module
--veafCampaignObjectives.LogLevel = "trace"
veaf.loggers.new(veafCampaignObjectives.Id, veafCampaignObjectives.LogLevel)

--- Whether the mission has objectives to judge.
veafCampaignObjectives.active = false

--- The state of each objective, in the data table's order: `{ met, failed, count }`. `met` is what the mission
--- judges as it stands, `done` what it has already announced, `count` what a counting objective has seen so far.
veafCampaignObjectives.states = {}

local function logger()
  return veaf.loggers.get(veafCampaignObjectives.Id)
end

--- The objectives of the data table.
--- @return table
function veafCampaignObjectives.list()
  local data = veafCampaign.data
  return data and type(data.objectives) == "table" and data.objectives or {}
end

--- The objective's text for the players, with the zones by the name they read.
--- @param index number the objective, in the data table
--- @return string
function veafCampaignObjectives.label(index)
  local objective = veafCampaignObjectives.list()[index]
  if not objective then
    return ""
  end
  local key = "campaign.objective." .. tostring(objective.kind)
  local text
  if objective.count then
    text = veaf.t(key, objective.count)
  elseif objective.target then
    -- a group, a humanitarian convoy, an area (FEAT-CAMPAIGN-DIRECTED-OBJECTIVES); an area's text says how long too
    text = veaf.t(key, objective.target, math.floor((objective.hold_seconds or 0) / 60))
  else
    local titles = {}
    for _, name in ipairs(objective.zones or {}) do
      table.insert(titles, veafCampaign.zoneTitle(name))
    end
    if objective.kind == "defend_site" then
      text = veaf.t(key, table.concat(titles, ", "), math.floor((objective.hold_seconds or 0) / 60))
    elseif objective.kind == "capture" and objective.hold_seconds then
      text = veaf.t("campaign.objective.capture_held", table.concat(titles, ", "), math.floor(objective.hold_seconds / 60))
    else
      text = veaf.t(key, table.concat(titles, ", "))
    end
  end
  -- the situation report's list puts its own dash
  return (text:gsub("^%- ", ""))
end

--- The objective as the situation report lists it: ticked when met, struck when failed, with a count's progress. A zone to
--- spare is `[-]`, held so far, until the mission is over.
--- @param index number
--- @return string
function veafCampaignObjectives.situationLine(index)
  local state = veafCampaignObjectives.states[index]
  local objective = veafCampaignObjectives.list()[index]
  if not state or not objective then
    return "- " .. veafCampaignObjectives.label(index)
  end
  local heldSoFar = objective.kind == "spare" and not veafCampaign.over
  local mark = (state.failed and "[!] ") or (heldSoFar and "[-] ") or (state.met and "[x] ") or "[ ] "
  local progress = ""
  if objective.count and not state.met then
    progress = veaf.t("campaign.objective.progress", state.count or 0, objective.count)
  elseif objective.hold_seconds and not (state.met or state.failed) then
    progress = veaf.t("campaign.objective.held", math.floor((state.held or 0) / 60), math.floor(objective.hold_seconds / 60))
  end
  if objective.kind == "deny_area" and not (state.met or state.failed) then
    progress = progress .. veaf.t("campaign.objective.area_entries", state.count or 0, objective.limit or 0)
  end
  if objective.kind == "defend_site" and not (state.met or state.failed) then
    progress = progress .. veaf.t("campaign.objective.site_losses", veafCampaignObjectives.siteLosses(objective), objective.limit or 0)
  end
  return "- " .. mark .. veafCampaignObjectives.label(index) .. progress
end

--- Whether the zone's long-range battery is gone: its group dead, or the zone lost its whole garrison.
--- @param zone table
--- @return boolean
local function batteryGone(zone)
  local entry = zone.entry
  if entry.garrison == nil then
    return entry.owner == "neutral"
  end
  local name = zone.name .. " long-range SAM"
  for _, group in ipairs(entry.garrison) do
    if group.name == name then
      for _, unit in ipairs(group.units) do
        if unit.alive then
          return false
        end
      end
      return true
    end
  end
  return false
end

--- Count how long a condition has held in a row, in mission time (FEAT-CAMPAIGN-DIRECTED-OBJECTIVES 06): what it held
--- is kept in the save, so a restart of the mission goes on from there; a moment it does not hold starts it again.
--- @param state table the objective's state: `held` seconds, `heldAt` the last time counted
--- @param holding boolean whether the condition holds now
--- @param seconds number how long it must hold
--- @return boolean whether it has held that long
function veafCampaignObjectives.holdFor(state, holding, seconds)
  local now = timer.getTime()
  if holding then
    state.held = (state.held or 0) + (state.heldAt and math.max(0, now - state.heldAt) or 0)
    state.heldAt = now
  else
    state.held, state.heldAt = 0, nil
  end
  return state.held >= seconds
end

--- How many buildings of a `defend_site` objective's site are down: a civilian site is never rebuilt.
--- @param objective table
--- @return number
function veafCampaignObjectives.siteLosses(objective)
  local zone = objective.zones and veafCampaign.zones[objective.zones[1]]
  if not zone then
    return 0
  end
  local standing, total = zone:structuresStanding()
  return total - standing
end

--- Judge one objective against the campaign as it stands now.
--- @param index number
--- @param objective table
--- @param state table
--- @return boolean met
--- @return boolean|nil failed
local function judge(index, objective, state)
  local kind = objective.kind
  local zone = objective.zones and objective.zones[1] and veafCampaign.zones[objective.zones[1]]
  if kind == "capture" then
    local player, holding = veafCampaign.playerSide(), true
    for _, name in ipairs(objective.zones or {}) do
      local held = veafCampaign.zones[name]
      if not held or held.entry.owner ~= player then
        holding = false
      end
    end
    if objective.hold_seconds then
      -- held that long, it is met for good
      return state.met or veafCampaignObjectives.holdFor(state, holding, objective.hold_seconds)
    end
    return holding
  elseif kind == "destroy" then
    if state.met then
      return true
    end
    local standing, total = 0, 0
    if zone then
      standing, total = zone:structuresStanding()
    end
    return total > 0 and standing == 0
  elseif kind == "destroy_battery" then
    return state.met or (zone ~= nil and batteryGone(zone))
  elseif kind == "defend_site" then
    -- held that long, it is met for good; captured or past its losses first, it failed for good
    if state.met or state.failed then
      return state.met, state.failed
    end
    if
      not zone
      or zone.entry.owner ~= veafCampaign.playerSide()
      or veafCampaignObjectives.siteLosses(objective) > (objective.limit or 0)
    then
      return false, true
    end
    return veafCampaignObjectives.holdFor(state, true, objective.hold_seconds or 0)
  elseif kind == "deny_area" then
    -- held that long with few enough entries, it is met for good; past its entries first, it failed for good
    if state.met or state.failed then
      return state.met, state.failed
    end
    state.seen = state.seen or {}
    local entries = veafCampaignDirected ~= nil
        and veafCampaignDirected.countEntries(objective.target, objective.ground ~= false, objective.ceiling, state.seen)
      or 0
    state.count = (state.count or 0) + entries
    if state.count > (objective.limit or 0) then
      return false, true
    end
    return veafCampaignObjectives.holdFor(state, true, objective.hold_seconds or 0)
  elseif kind == "escort_convoy" then
    -- arrived with enough vehicles, it is met; destroyed, too few left or late, it failed; either for good
    if state.met or state.failed then
      return state.met, state.failed
    end
    local convoy = veafCampaignDirected ~= nil and veafCampaignDirected.convoys[objective.target]
    local need = objective.limit or 1
    if not convoy then
      return false
    elseif convoy.status == "arrived" then
      return (convoy.arrived or 0) >= need, (convoy.arrived or 0) < need
    elseif convoy.status == "lost" then
      return false, true
    elseif convoy.status == "road" then
      local late = (convoy.elapsed or 0) > veafCampaignDirected.convoyDeadline(convoy)
      return false, late or (convoy.alive or 0) < need
    end
    return false
  elseif kind == "destroy_group" then
    return state.met or (veafCampaignDirected ~= nil and veafCampaignDirected.groupDestroyed(objective.target))
  elseif kind == "intercept_convoys" or kind == "intercept_raids" then
    return (state.count or 0) >= (objective.count or 1)
  elseif kind == "spare" then
    if zone and zone.lastLossAt then
      return true, true
    end
    return not state.failed, state.failed
  end
  logger():warn("objective #%d has an unknown kind [%s]: it is never met", index, tostring(kind))
  return false
end

--- Whether an objective aims at a directed attack's target: a zone it names, the humanitarian convoy of an
--- `escort_convoy`, the area of a `deny_area`.
local function aimsAt(objective, target)
  if target.zone then
    for _, name in ipairs(objective.zones or {}) do
      if name == target.zone then
        return true
      end
    end
    return false
  end
  return (target.convoy ~= nil and objective.kind == "escort_convoy" and objective.target == target.convoy)
    or (target.area ~= nil and objective.kind == "deny_area" and objective.target == target.area)
end

--- Whether every objective on a directed attack's target is settled for good, met or failed, and at least one aims at
--- it (FIX-CAMPAIGN-DIRECTED-FOLLOWUPS 04). A zone to spare and a capture with no time to hold are met only as things
--- stand: they never settle while met.
--- @param target table the attack's `target`: `{ zone }`, `{ convoy }` or `{ area }`
--- @return boolean
function veafCampaignObjectives.targetSettled(target)
  if not veafCampaignObjectives.active or type(target) ~= "table" then
    return false
  end
  local any = false
  for index, objective in ipairs(veafCampaignObjectives.list()) do
    if aimsAt(objective, target) then
      local state = veafCampaignObjectives.states[index] or {}
      local metForGood = state.met and objective.kind ~= "spare" and not (objective.kind == "capture" and not objective.hold_seconds)
      if not (state.failed or metForGood) then
        return false
      end
      any = true
    end
  end
  return any
end

--- Tell the players an objective is met.
local function announceMet(index)
  veafCampaign.announce(
    veafCampaign.playerSide(),
    veafCampaign.playerSide(),
    veaf.t("campaign.objective.met", veafCampaignObjectives.label(index)),
    20
  )
end

--- Judge every objective, announce what turned met or failed, and end the mission once every objective is met or
--- failed: a victory when one other than a zone to spare is met, a defeat when one failed otherwise
--- (FIX-CAMPAIGN-DIRECTED-FOLLOWUPS 03). A failed objective alone ends nothing, and neither do zones only to spare (#1570).
--- @return string|nil the outcome, when the mission ended now
function veafCampaignObjectives.evaluate()
  if not veafCampaignObjectives.active or veafCampaign.over then
    return nil
  end
  local allSettled, anyFailed, anyAchieved = true, false, false
  for index, objective in ipairs(veafCampaignObjectives.list()) do
    local state = veafCampaignObjectives.states[index]
    local met, failed = judge(index, objective, state)
    if failed and not state.failed then
      state.failed = true
      logger():info("objective #%d [%s] failed", index, tostring(objective.kind))
      veafCampaign.announce(
        veafCampaign.playerSide(),
        veafCampaign.playerSide(),
        veaf.t("campaign.objective.failed", veafCampaignObjectives.label(index)),
        20
      )
    end
    state.met = met and not state.failed
    if state.met and not state.announced and objective.kind ~= "spare" then
      state.announced = true
      logger():info("objective #%d [%s] met", index, tostring(objective.kind))
      announceMet(index)
    elseif not state.met and objective.kind == "capture" and not objective.hold_seconds then
      state.announced = nil -- a zone lost again is announced again when it is retaken
    end
    allSettled = allSettled and (state.met or state.failed)
    anyFailed = anyFailed or state.failed
    anyAchieved = anyAchieved or (state.met and objective.kind ~= "spare")
  end
  local outcome = allSettled and ((anyAchieved and "victory") or (anyFailed and "defeat")) or nil
  if outcome then
    veafCampaign.endCampaign(outcome)
  end
  return outcome
end

--- An enemy convoy was destroyed (`veafCampaign.refreshConvoy`).
local function onConvoyDestroyed(record)
  if not veafCampaignObjectives.active or record.side ~= veafCampaign.enemyOf(veafCampaign.playerSide()) then
    return
  end
  for index, objective in ipairs(veafCampaignObjectives.list()) do
    if objective.kind == "intercept_convoys" then
      local state = veafCampaignObjectives.states[index]
      state.count = (state.count or 0) + 1
    end
  end
  veafCampaignObjectives.evaluate()
end

--- An enemy bomber raid was shot down (`veafCampaignOps.followRaid`).
local function onRaidDestroyed(raid)
  if not veafCampaignObjectives.active or raid.side ~= veafCampaign.enemyOf(veafCampaign.playerSide()) then
    return
  end
  for index, objective in ipairs(veafCampaignObjectives.list()) do
    if objective.kind == "intercept_raids" then
      local state = veafCampaignObjectives.states[index]
      state.count = (state.count or 0) + 1
    end
  end
  veafCampaignObjectives.evaluate()
end

--- The beat of the single loop.
function veafCampaignObjectives.beat()
  veafCampaignObjectives.evaluate()
end

--- What the save keeps: what each objective has seen, in the data table's order.
--- @return table
function veafCampaignObjectives.save()
  local kept = {}
  for index, state in ipairs(veafCampaignObjectives.states) do
    kept[index] = {
      met = state.met or false,
      failed = state.failed or false,
      count = state.count or 0,
      announced = state.announced or false,
      held = state.held or 0,
    }
  end
  return { objectives = kept }
end

--- Take back what the save kept, objective by objective, when the list of the data table is the one it was written for.
--- @param saved table|nil
function veafCampaignObjectives.load(saved)
  local kept = type(saved) == "table" and type(saved.objectives) == "table" and saved.objectives or nil
  if not kept or #kept ~= #veafCampaignObjectives.list() then
    return
  end
  for index, entry in ipairs(kept) do
    local state = veafCampaignObjectives.states[index]
    if type(entry) == "table" and state then
      state.met = entry.met == true
      state.failed = entry.failed == true
      state.announced = entry.announced == true
      state.count = tonumber(entry.count) or 0
      state.held = tonumber(entry.held) or 0
    end
  end
end

--- Start the objectives of a persistent campaign. Called by veafCampaign.initialize.
function veafCampaignObjectives.initialize()
  logger():info("Initializing module")
  veafCampaignObjectives.active = false
  veafCampaignObjectives.states = {}
  if not veafCampaign.isPersistent() or #veafCampaignObjectives.list() == 0 then
    return true
  end
  veafCampaignObjectives.active = true
  for index = 1, #veafCampaignObjectives.list() do
    veafCampaignObjectives.states[index] = { met = false, failed = false, count = 0 }
  end
  veafCampaignObjectives.load(veafCampaign.savedPart("objectives"))
  veafCampaign.saveParts.objectives = { save = veafCampaignObjectives.save }
  table.insert(veafCampaign.beatHooks, veafCampaignObjectives.beat)
  veafCampaign.listen("convoy_destroyed", onConvoyDestroyed)
  veafCampaign.listen("raid_destroyed", onRaidDestroyed)
  veafCampaign.listen("neutral", veafCampaignObjectives.evaluate)
  veafCampaign.listen("captured", veafCampaignObjectives.evaluate)
  veafCampaign.listen("structure_lost", veafCampaignObjectives.evaluate)
  veafCampaign.listen("group_destroyed", veafCampaignObjectives.evaluate)
  veafCampaign.listen("humanitarian_ended", veafCampaignObjectives.evaluate)
  return true
end

logger():info(logger():getVersionInfo())
