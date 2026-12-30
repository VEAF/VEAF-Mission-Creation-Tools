------------------------------------------------------------------
-- VEAF persistent campaign: credits, shop, task board, intelligence
-- By Zip (2026)
--
-- Features (FEAT-DYNAMIC-CAMPAIGN tickets 06 to 08):
-- ---------
-- * Coalition credits for the players' side, earned by kills, captures, deliveries and tasks.
-- * A small shop of effects VEAF already has: JTAC drone, illumination, smoke, friendly CAP, tanker,
--   intel, a capture helicopter, a resupply helicopter.
-- * A task board of a few tasks drawn from the situation, each with a map mark and a reward.
-- * Intelligence: the players do not see an enemy garrison's strength until they reveal it — an
--   overflight, a JTAC drone, bought intel, or a CTLD 2 spy team walking into the zone.
-- * In the V1.5: a bomber raid in the shop, and an intercept task when the enemy's bombers are out
--   (ticket 17).
--
-- Runs inside veafCampaign's single loop, and only in a persistent campaign.
--
-- See the documentation : https://veaf.github.io/documentation/
------------------------------------------------------------------
veafCampaignEconomy = {}

--- Identifier. All output in DCS.log will start with this.
veafCampaignEconomy.Id = "CAMPAIGNECO"

-- trace level, specific to this module
--veafCampaignEconomy.LogLevel = "trace"
veaf.loggers.new(veafCampaignEconomy.Id, veafCampaignEconomy.LogLevel)

--- What each shop item costs when `economy.prices` does not say.
veafCampaignEconomy.PRICES = {
  jtac = 300,
  illumination = 50,
  smoke = 50,
  cap = 400,
  barcap = 400,
  tanker = 300,
  intel = 150,
  capture = 250,
  resupply = 200,
  bomber = 1300, -- the raid package without escort, 220 points at 6 credits a point (David, 2026-11-16)
  -- the bomber alone, no BARCAP and no SEAD: its 100 points at the same rate (FIX-CAMPAIGN-RAID-EFFECTIVENESS 01)
  bomber_alone = 600,
  assault = 300, -- the players' assault order (Campaign > Assault), a purchase in a persistent campaign
  escort = 300, -- two fighters covering the buyer's own group, helicopter or airplane (David, 2026-11-16)
  -- an AI attack flight against an enemy zone, next to the CAP's 400 (FEAT-CAMPAIGN-SHOP-UPGRADES 02); estimates
  cas = 500,
  sead = 600,
}

--- The zone upgrades (FEAT-CAMPAIGN-SHOP-UPGRADES 01, after Foothold's): a group bought on one of the players' zones,
--- which joins its garrison. Each is a group of veaf-units.yaml (`group`), or drawn as the garrison draws its own
--- (`draw`), or a list of DCS types (`units`); `eras` the eras it is offered in, all of them when absent; `once` at
--- most one per zone. Service dates as `veafCasMission.LONG_RANGE_AIR_DEFENSE_GROUPS` takes them, the 1980 reference
--- for the cold war: no Patriot (1984), NASAMS, IRIS-T SLM (2022) or Avenger then; the Rapier (1971) in both. Its
--- price is its units' spawn price, in credits: one rule (FIX-CAMPAIGN-ECONOMY-BALANCE 05), which
--- `veafCampaign.TYPE_PRICES` sets near Foothold's prices.
veafCampaignEconomy.UPGRADES = {
  { id = "hawk", group = "hawk", eras = { veaf.ERA.COLD_WAR, veaf.ERA.MODERN } },
  { id = "nasams", group = "nasams", eras = { veaf.ERA.MODERN } },
  -- FEAT-CAMPAIGN-AIR-DEFENCE-VARIETY 03: the Currenthill pack's IRIS-T SLM, and the Rapier with its Blindfire radar
  { id = "iristslm", group = "iristslm", eras = { veaf.ERA.MODERN } },
  { id = "patriot", group = "patriot", eras = { veaf.ERA.MODERN }, once = true },
  { id = "avenger", group = "avenger_squad", eras = { veaf.ERA.MODERN } },
  { id = "rapier", group = "rapier_radar", eras = { veaf.ERA.COLD_WAR, veaf.ERA.MODERN } },
  -- veaf-units.yaml has no group of its own for the Gepard: the platoon the blue air defence groups carry
  { id = "gepard", units = { "Gepard", "Gepard", "Gepard", "M 818" }, eras = { veaf.ERA.COLD_WAR, veaf.ERA.MODERN } },
  { id = "infantry", draw = "infantry" },
  { id = "armor", draw = "armor" },
}

--- The size and armour levels of `veafCasMission`'s generators an infantry section and an armour platoon are
--- drawn at: a garrison's middle class, with no air defence of its own (the air defence is bought apart).
veafCampaignEconomy.UPGRADE_DRAW = { defense = 0, armor = 3 }

--- How often an escort covering a helicopter moves its circle over it, in seconds, and how far the
--- helicopter must have gone for the circle to move, in metres.
veafCampaignEconomy.ESCORT_FOLLOW_SECONDS = 60
veafCampaignEconomy.ESCORT_FOLLOW_DISTANCE = 8000

--- The shop's items, in the menu's order, with the zones each applies to: "enemy", "own", "neutral",
--- "any", or none for an item that needs no zone.
veafCampaignEconomy.ITEMS = {
  { id = "jtac", zones = "enemy" },
  { id = "illumination", zones = "any" },
  { id = "smoke", zones = "enemy" },
  { id = "intel", zones = "enemy" },
  { id = "cap", zones = "own" },
  { id = "barcap", zones = "enemy" },
  { id = "capture", zones = "neutral" },
  { id = "resupply", zones = "own" },
  { id = "bomber", zones = "enemy" },
  { id = "bomber_alone", zones = "enemy" },
  { id = "cas", zones = "enemy" },
  { id = "sead", zones = "enemy" },
  { id = "escort" },
  { id = "tanker" },
}

--- What a task is worth when `tasks.rewards` does not say.
veafCampaignEconomy.REWARDS =
  { attack = 300, capture = 300, resupply = 200, air = 200, intercept = 400, defend = 300, free = 200, escort = 300, support = 200 }

--- The laser code and frequency of a JTAC drone bought in the shop.
veafCampaignEconomy.JTAC_CODE = 1688

--- The players' side's credits.
veafCampaignEconomy.credits = 0

--- The task board: `{ id, kind, zone, reward, markId, kills }`; a game master's task carries `by = "gm"`, a `defend`
--- its `ends` (mission time) and `threatened` (not saved), a `free` one its `text` and its target, a `group` name
--- (`friendly` when it is the side's own) or a `point` (`{ x, z }`) (FEAT-CAMPAIGN-SITAC-GAME-MASTER); an `escort` or a
--- `support` its `convoy`, the campaign's record (`veafCampaignEvents`).
veafCampaignEconomy.tasks = {}

--- The last id a task took: the game master closes a task by it.
veafCampaignEconomy.lastTaskId = 0

--- The spy teams under way, by group name: `{ zone, revealed }`.
veafCampaignEconomy.spies = {}

veafCampaignEconomy.counters = {}

local function logger()
  return veaf.loggers.get(veafCampaignEconomy.Id)
end

local function playerCoalition()
  return veafCampaign.SIDES[veafCampaign.playerSide()]
end

--- Tell the players' side; the text told, for who needs it too.
local function tell(key, ...)
  local text = veaf.t(key, ...)
  trigger.action.outTextForCoalition(playerCoalition(), text, 15)
  return text
end

-------------------------------------------------------------------------------------------------------------------------------------------------------------
-- Credits (ticket 06)
-------------------------------------------------------------------------------------------------------------------------------------------------------------

--- What each pilot has earned, by player name: `{ total, reasons = { [reason] = credits } }`, kept in the save for
--- the debrief (FIX-CAMPAIGN-SECOND-SERVER-FLIGHT 10: 400 credits earned around 21:35 on 2026-11-17 could not
--- be told to anyone). The gains nobody flew for (a capture, a task, a delivery by the network) go to `TEAM`.
veafCampaignEconomy.pilots = {}

--- The gains since the last summary of the session, by pilot; nil when there are none.
veafCampaignEconomy.sessionGains = nil

--- The same gains by pilot and reason, `{ [who] = { [reason] = credits } }`, what "My earnings" reads; nil with
--- `sessionGains` (FEAT-CAMPAIGN-PILOT-EARNINGS-MENU 01).
veafCampaignEconomy.sessionReasons = nil

--- Who a gain nobody flew for is written against.
veafCampaignEconomy.TEAM = "team"

--- The ranking figure a gain of that reason counts one more of, by Foothold's name (FIX-CAMPAIGN-THIRD-SERVER-FLIGHT 03).
veafCampaignEconomy.STAT_OF_REASON = { warehouse = "Warehouse delivery" }

--- A pilot's books, made when it has none: `{ total, reasons, stats }`, `stats` the ranking's figures by Foothold's
--- names (`Air`, `Deaths`…). A save written before them has none.
local function booksOf(who)
  local books = veafCampaignEconomy.pilots[who] or { total = 0, reasons = {} }
  books.stats = books.stats or {}
  veafCampaignEconomy.pilots[who] = books
  return books
end

--- Count one more of a ranking figure for a pilot.
--- @param pilot string|nil the player's name; nothing is counted without one
--- @param stat string the figure, by Foothold's name
function veafCampaignEconomy.count(pilot, stat)
  if not pilot then
    return
  end
  local stats = booksOf(pilot).stats
  stats[stat] = (stats[stat] or 0) + 1
end

--- Add credits (or take them, with a negative amount; never below zero), and tell the side. A gain pays a debt
--- off before it adds anything: a balance of -50 earning 10 is -40 (ticket 14).
--- @param amount number
--- @param reasonKey string|nil the i18n key of why, nil to say nothing
function veafCampaignEconomy.earn(amount, reasonKey, ...)
  veafCampaignEconomy.earnBy(nil, amount, reasonKey, ...)
end

--- Take credits from the side for something it lost, never below zero, and tell it.
--- @param amount number
--- @param kind string what the session's books write it under
--- @param reasonKey string the i18n key of why
function veafCampaignEconomy.lose(amount, kind, reasonKey, ...)
  local taken = math.min(amount, math.max(0, veafCampaignEconomy.credits))
  veafCampaignEconomy.credits = veafCampaignEconomy.credits - taken
  veafCampaignEconomy.book("credits", "spent", kind, taken)
  logger():info("CREDITS -%d (%s): %d for the side", taken, kind, veafCampaignEconomy.credits)
  tell("campaign.credits.lost", taken, veaf.t(reasonKey, ...), veafCampaignEconomy.credits)
end

-------------------------------------------------------------------------------------------------------------------------------------------------------------
-- An evening's balance (FIX-CAMPAIGN-ECONOMY-BALANCE 03)
-------------------------------------------------------------------------------------------------------------------------------------------------------------

--- The session's books, to tune the prices from the log: what each account earned and spent, by kind, from the first
--- beat a player sits in a slot to the session's summary; nil while closed. By account — `credits`, the players' side's,
--- and each side's resources when they are counted: its ground stock by the side's name, its air stock as `<side> air`
--- (FEAT-CAMPAIGN-AIR-ECONOMY) —: `{ start, earned = { [kind] = { amount, count } }, spent = { … }, lost = { … } }`, `lost`
--- what the air stock's ceiling threw away; `order` the accounts, `openedAt` the mission time it opened. Not saved.
veafCampaignEconomy.ledger = nil

--- Whether the sides' resources are counted (a persistent campaign's logistics).
local function resourcesCounted()
  return veafCampaignLogistics ~= nil and veafCampaignLogistics.active == true
end

local function balanceOf(account)
  if account == "credits" then
    return veafCampaignEconomy.credits
  end
  local side = account:match("^(%w+) air$")
  if side then
    return veafCampaignLogistics.stock(side, "air")
  end
  return veafCampaignLogistics.stock(account)
end

--- Open the session's books at the balances of now: the players' credits, then the enemy's resources and the players'
--- side's own, when they are counted.
function veafCampaignEconomy.openLedger()
  local accounts = { "credits" }
  if resourcesCounted() then
    local own = veafCampaign.playerSide()
    local enemy = veafCampaign.enemyOf(own)
    table.insert(accounts, enemy)
    table.insert(accounts, enemy .. " air")
    table.insert(accounts, own)
    table.insert(accounts, own .. " air")
  end
  local ledger = { order = accounts, openedAt = timer.getTime() }
  for _, account in ipairs(accounts) do
    ledger[account] = { start = balanceOf(account), earned = {}, spent = {}, lost = {} }
  end
  veafCampaignEconomy.ledger = ledger
end

--- Write a flow in the session's books, when they are open.
--- @param account string "credits", a side's name for its ground stock, `<side> air` for its air stock
--- @param direction string "earned", "spent" or "lost"
--- @param kind string what for: `capture`, `kill_air`, `shop cap`, `upgrade hawk`, `spawn`, `production`, `flight`…
--- @param amount number
--- @param uncounted boolean|nil true for a flow that is not one event: the production, a kill's held share
function veafCampaignEconomy.book(account, direction, kind, amount, uncounted)
  local books = veafCampaignEconomy.ledger and veafCampaignEconomy.ledger[account]
  if not books or not amount or amount <= 0 then
    return
  end
  local entry = books[direction][kind] or { amount = 0, count = 0 }
  entry.amount = entry.amount + amount
  if not uncounted then
    entry.count = entry.count + 1
  end
  books[direction][kind] = entry
end

--- One direction of an account, for its summary line: the total, and each kind, the largest first.
local function flowText(entries)
  local kinds, total = {}, 0
  for kind, entry in pairs(entries) do
    table.insert(kinds, kind)
    total = total + entry.amount
  end
  table.sort(kinds, function(a, b)
    if entries[a].amount ~= entries[b].amount then
      return entries[a].amount > entries[b].amount
    end
    return a < b
  end)
  local parts = {}
  for _, kind in ipairs(kinds) do
    local entry = entries[kind]
    local count = entry.count > 0 and string.format(" (x%d)", entry.count) or ""
    table.insert(parts, string.format("%s %d%s", kind, math.floor(entry.amount + 0.5), count))
  end
  return math.floor(total + 0.5), #parts > 0 and table.concat(parts, ", ") or "nothing"
end

--- Write the session's books as one block of `ECONOMY SUMMARY` lines, and close them.
local function summarizeLedger(why)
  local ledger = veafCampaignEconomy.ledger
  veafCampaignEconomy.ledger = nil
  local minutes = math.floor((timer.getTime() - ledger.openedAt) / 60 + 0.5)
  logger():info("ECONOMY SUMMARY (%s): %d min of play", why, minutes)
  for _, account in ipairs(ledger.order) do
    local books = ledger[account]
    local label = account
    if account == "credits" then
      label = veafCampaign.playerSide() .. " credits"
    elseif not account:match(" air$") then
      label = account .. " resources"
    end
    local start, finish = math.floor(books.start + 0.5), math.floor(balanceOf(account) + 0.5)
    logger():info("ECONOMY SUMMARY %s: %d at the start, %d at the end", label, start, finish)
    logger():info("ECONOMY SUMMARY %s earned %d: %s", label, flowText(books.earned))
    logger():info("ECONOMY SUMMARY %s spent %d: %s", label, flowText(books.spent))
    if next(books.lost) then
      logger():info("ECONOMY SUMMARY %s lost %d: %s", label, flowText(books.lost))
    end
  end
end

--- `earn`, written against a pilot: one `CREDITS` line in dcs.log per gain, and the pilot's totals.
--- @param pilot string|nil the player's name; nil for a gain of the whole side
--- @param amount number
--- @param reasonKey string|nil the i18n key of why
function veafCampaignEconomy.earnBy(pilot, amount, reasonKey, ...)
  veafCampaignEconomy.earnAs(nil, pilot, amount, reasonKey, ...)
end

--- `earnBy`, with the kind the session's books write it under when it is not its reason: a kill's reward
--- (`kill_air`…), or the kinds a landing banks, `{ [kind] = credits }`.
--- @param kind string|table|nil
--- @param pilot string|nil
--- @param amount number
--- @param reasonKey string|nil
function veafCampaignEconomy.earnAs(kind, pilot, amount, reasonKey, ...)
  if amount < 0 then
    veafCampaignEconomy.credits = math.max(0, veafCampaignEconomy.credits + amount)
  else
    veafCampaignEconomy.credits = veafCampaignEconomy.credits + amount
  end
  if amount > 0 then
    local who = pilot or veafCampaignEconomy.TEAM
    local reason = reasonKey and (reasonKey:gsub("^campaign%.credits%.", "")) or "other"
    local books = booksOf(who)
    books.total = books.total + amount
    books.reasons[reason] = (books.reasons[reason] or 0) + amount
    if pilot and veafCampaignEconomy.STAT_OF_REASON[reason] then
      veafCampaignEconomy.count(pilot, veafCampaignEconomy.STAT_OF_REASON[reason])
    end
    veafCampaignEconomy.sessionGains = veafCampaignEconomy.sessionGains or {}
    veafCampaignEconomy.sessionGains[who] = (veafCampaignEconomy.sessionGains[who] or 0) + amount
    veafCampaignEconomy.sessionReasons = veafCampaignEconomy.sessionReasons or {}
    local sessionReasons = veafCampaignEconomy.sessionReasons[who] or {}
    sessionReasons[reason] = (sessionReasons[reason] or 0) + amount
    veafCampaignEconomy.sessionReasons[who] = sessionReasons
    logger():info("CREDITS %s +%d (%s): %d for the side", who, amount, reason, veafCampaignEconomy.credits)
    if type(kind) == "table" then
      for each, credits in pairs(kind) do
        veafCampaignEconomy.book("credits", "earned", each, credits, true)
      end
    else
      veafCampaignEconomy.book("credits", "earned", kind or reason, amount)
    end
  end
  if reasonKey and amount ~= 0 then
    tell("campaign.credits.earned", amount, veaf.t(reasonKey, ...), veafCampaignEconomy.credits)
  end
end

--- Write who earned what since the last summary: one `CREDITS SUMMARY` line per pilot, best first, and the side's
--- total; then the session's books, earned and spent by kind for both sides (`ECONOMY SUMMARY`), when a player sat in a
--- slot. Said at the mission's end, and when nobody is left in a slot.
--- @param why string what ends the session
--- @return boolean whether there was anything to say
function veafCampaignEconomy.summarizeSession(why)
  local said = veafCampaignEconomy.summarizeGains(why)
  if veafCampaignEconomy.ledger then
    summarizeLedger(why)
    said = true
  end
  return said
end

--- The `CREDITS SUMMARY` lines of `summarizeSession`.
--- @param why string what ends the session
--- @return boolean whether there was anything to say
function veafCampaignEconomy.summarizeGains(why)
  local gains = veafCampaignEconomy.sessionGains
  if not gains then
    return false
  end
  local names, total = {}, 0
  for name, amount in pairs(gains) do
    table.insert(names, name)
    total = total + amount
  end
  table.sort(names, function(a, b)
    if gains[a] ~= gains[b] then
      return gains[a] > gains[b]
    end
    return a < b
  end)
  logger():info("CREDITS SUMMARY (%s): %d earned by the side, %d for the side now", why, total, veafCampaignEconomy.credits)
  for _, name in ipairs(names) do
    local books = veafCampaignEconomy.pilots[name]
    logger():info("CREDITS SUMMARY %s: %d this session, %d in the campaign", name, gains[name], books and books.total or gains[name])
  end
  veafCampaignEconomy.sessionGains, veafCampaignEconomy.sessionReasons = nil, nil
  return true
end

--- Whether a player sits in a slot of either side.
local function anyPlayer()
  for _, side in ipairs({ coalition.side.BLUE, coalition.side.RED }) do
    local ok, players = pcall(coalition.getPlayers, side)
    if ok and type(players) == "table" and #players > 0 then
      return true
    end
  end
  return false
end

--- What each pilot's aircraft holds until it lands, by unit name: `{ player, amount }`. Not saved: like the aircraft,
--- it does not outlive a restart.
veafCampaignEconomy.held = {}

--- The name of an event's initiator, from the data table veafEventHandler makes or the DCS object.
local function initiatorName(event)
  local name = event and event.initiator and event.initiator.unitName
  if name == nil and event and event.dcsInitiator and event.dcsInitiator.getName then
    local ok, value = pcall(event.dcsInitiator.getName, event.dcsInitiator)
    name = ok and value or nil
  end
  return name
end

--- What the credits a pilot held were when he ejected, by unit name: the sitac shows them next to the pilot on the
--- ground (FIX-CAMPAIGN-THIRD-SERVER-FLIGHT 04). Lost at the ejection: a rescue does not give them back. Not saved.
veafCampaignEconomy.lostAtEjection = {}

--- Whether a DCS unit has an attribute; false when it cannot be asked.
local function hasAttribute(unit, attribute)
  if not (unit and unit.hasAttribute) then
    return false
  end
  local ok, value = pcall(unit.hasAttribute, unit, attribute)
  return ok and value == true
end

--- The ranking figure a kill counts under, by Foothold's name: `Air`, `Helo`, `Infantry`, `SAM` or `Ground Units`.
--- @param kill table what `veafCampaign.readPlayerKill` read
--- @param target table the event's target, as veafEventHandler hands it
--- @return string
function veafCampaignEconomy.killStat(kill, target)
  if kill.category == Unit.Category.AIRPLANE then
    return "Air"
  elseif kill.category == Unit.Category.HELICOPTER then
    return "Helo"
  end
  -- a ground unit destroyed is often no longer found by name: its DCS object is asked next, then its type's
  -- attributes, when the campaign's records know its type (FIX-CAMPAIGN-GROUND-KILLS-UNPAID 01)
  local unit = target and target.unitName and Unit.getByName(target.unitName)
  local function has(attribute)
    if unit then
      return hasAttribute(unit, attribute)
    end
    if hasAttribute(kill.object, attribute) then
      return true
    end
    if kill.typeName and Unit.getDescByName then
      local ok, desc = pcall(Unit.getDescByName, kill.typeName)
      return ok and type(desc) == "table" and type(desc.attributes) == "table" and desc.attributes[attribute] ~= nil
    end
    return false
  end
  -- a MANPAD team is `Infantry` AND a SAM: its shooters carry `MANPADS`, its C2 post `MANPADS AUX`. Measured on
  -- `dcsUnits.lua` (2026-12-06): of the 23 `Infantry` types, only these 8 also carry `SAM related`/`Air Defence`,
  -- and every one has one of the two MANPAD attributes, so the test spares riflemen (FIX-CAMPAIGN-MANPAD-KILL-REWARD)
  if has("MANPADS") or has("MANPADS AUX") then
    return "SAM"
  elseif has("Infantry") then
    return "Infantry"
  elseif has("SAM related") or has("Air Defence") then
    return "SAM"
  end
  return "Ground Units"
end

--- The `economy` setting a kill pays, by its ranking figure (FIX-CAMPAIGN-ECONOMY-BALANCE 01, Foothold's rewards);
--- `kill_ground` for any other.
veafCampaignEconomy.REWARD_OF_STAT = { Air = "kill_air", Helo = "kill_air", SAM = "kill_sam", Structure = "kill_building" }

--- A building of a campaign zone the enemy holds, destroyed by a player of the players' side: one more `Structure`.
--- veafEventHandler cannot read a static object's side, so `readPlayerKill` never sees it.
--- @return string|nil the player, when it is one
local function countStructure(event)
  local name = event and event.target and event.target.unitName
  local building = name and veafCampaign.structureIndex and veafCampaign.structureIndex[name]
  if not building then
    return nil
  end
  local unit, player = veafCampaign.playerUnitOf(event)
  if not player then
    return nil
  end
  local own = veafCampaign.playerSide()
  local ok, side = pcall(unit.getCoalition, unit)
  if ok and side == veafCampaign.SIDES[own] and building.zone.entry.owner ~= own then
    veafCampaignEconomy.count(player, "Structure")
    return player
  end
  return nil
end

--- Pay a pilot's kill: `economy.landing_share` of its credits is held until the pilot lands at a friendly airfield,
--- FARP or carrier (`onPilotEvent`); the rest is earned at once.
--- @param event table the S_EVENT_KILL
--- @param player string
--- @param stat string the kill's ranking figure, which says its reward (`REWARD_OF_STAT`)
local function payKill(event, player, stat)
  local kind = veafCampaignEconomy.REWARD_OF_STAT[stat] or "kill_ground"
  local amount = veafCampaign.setting("economy", kind)
  local share = math.max(0, math.min(100, veafCampaign.setting("economy", "landing_share") or 0))
  local unitName = initiatorName(event)
  local held = unitName and math.floor(amount * share / 100 + 0.5) or 0
  if held > 0 then
    local books = veafCampaignEconomy.held[unitName] or { player = player, amount = 0, kinds = {} }
    books.amount = books.amount + held
    books.kinds[kind] = (books.kinds[kind] or 0) + held
    veafCampaignEconomy.held[unitName] = books
    veafCampaignEconomy.earnAs(kind, player, amount - held, "campaign.credits.kill_held", player, books.amount)
  else
    veafCampaignEconomy.earnAs(kind, player, amount, "campaign.credits.kill", player)
  end
end

--- A kill: a player of the players' side destroyed an enemy unit, or a building of a zone the enemy holds.
function veafCampaignEconomy.onKill(event)
  if not veafCampaign.over then
    local player = countStructure(event)
    if player then
      payKill(event, player, "Structure")
    end
  end
  local kill = veafCampaign.readPlayerKill(event)
  if veafCampaign.over or not kill then
    return
  end
  local stat = veafCampaignEconomy.killStat(kill, event.target)
  veafCampaignEconomy.count(kill.player, stat)
  payKill(event, kill.player, stat)
  if kill.air then
    for _, task in ipairs(veafCampaignEconomy.tasks) do
      if task.kind == "air" then
        task.kills = task.kills + 1
      end
    end
  end
end

--- Whether an aircraft landed at a place of the players' side: an airfield, a FARP or a ship. veafEventHandler's data
--- table says an airbase is neutral (it reads `Unit.getByName`), so the airbase is asked first.
local function friendlyPlace(event)
  local name = event and event.place and event.place.unitName
  if not name then
    return false -- a landing in the open banks nothing
  end
  local side = nil
  for _, lookup in ipairs({ Airbase.getByName, Unit.getByName }) do
    local ok, object = pcall(lookup, name)
    if ok and object and object.getCoalition then
      side = object:getCoalition()
      break
    end
  end
  return side ~= nil and side == playerCoalition()
end

--- What happens to the credits a pilot's aircraft holds: earned when it lands at a friendly airfield, FARP or carrier,
--- lost when the pilot ejects, dies, crashes or leaves the aircraft.
function veafCampaignEconomy.onPilotEvent(event)
  local id = event and (event.type and event.type.id or event.id)
  if id == world.event.S_EVENT_PILOT_DEAD then
    local unit, player = veafCampaign.playerUnitOf(event)
    local ok, side = false, nil
    if player then
      ok, side = pcall(unit.getCoalition, unit)
    end
    if ok and side == veafCampaign.SIDES[veafCampaign.playerSide()] then
      veafCampaignEconomy.count(player, "Deaths")
    end
  end
  local unitName = initiatorName(event)
  local books = unitName and veafCampaignEconomy.held[unitName]
  if not books then
    return
  end
  if id == world.event.S_EVENT_LAND then
    if friendlyPlace(event) then
      veafCampaignEconomy.held[unitName] = nil
      veafCampaignEconomy.earnAs(books.kinds, books.player, books.amount, "campaign.credits.landed", books.player)
    end
    return
  end
  veafCampaignEconomy.held[unitName] = nil
  if id == world.event.S_EVENT_EJECTION then
    veafCampaignEconomy.lostAtEjection[unitName] = books.amount
  end
  logger():info("%s loses the %d credits held in [%s]", tostring(books.player), books.amount, unitName)
  veafCampaign.announce(
    veafCampaign.playerSide(),
    veafCampaign.playerSide(),
    veaf.t("campaign.credits.held_lost", books.player, books.amount)
  )
end

--- Pay a pilot of the players' side for the downed pilots his helicopter has just delivered to a MASH: `economy.rescue`
--- each, in full — he is on the ground already (FIX-CAMPAIGN-ECONOMY-BALANCE 01, Foothold's 200). The AI's rescues pay
--- nothing.
--- @param heli table the helicopter, as the CSAR module hands it to `csar.rescuePilots`
--- @param pilots number the downed pilots it carried
local function payRescue(heli, pilots)
  if pilots == 0 or veafCampaign.over then
    return
  end
  local okPlayer, player = pcall(heli.getPlayerName, heli)
  local okSide, side = pcall(heli.getCoalition, heli)
  if not (okPlayer and player and okSide and side == playerCoalition()) then
    return
  end
  veafCampaignEconomy.earnBy(player, pilots * veafCampaign.setting("economy", "rescue"), "campaign.credits.rescue", player, pilots)
end

--- Pay the CSAR rescues: wrap the CSAR module's `csar.rescuePilots`, which delivers a helicopter's downed pilots once it
--- has landed by a MASH, and empties `csar.inTransitGroups` for it. Wrapped once, however often it is called.
--- @return boolean whether the CSAR module is there to watch
function veafCampaignEconomy.watchRescues()
  if not (csar and type(csar.rescuePilots) == "function") then
    logger():info("no CSAR module: a rescue pays nothing")
    return false
  end
  if csar.rescuePilots == veafCampaignEconomy.rescueWrapper then
    return true
  end
  local deliver = csar.rescuePilots
  veafCampaignEconomy.rescueWrapper = function(heli)
    local okName, name = pcall(heli.getName, heli)
    local carried = okName and type(csar.inTransitGroups) == "table" and csar.inTransitGroups[name]
    local pilots = 0
    for _ in pairs(type(carried) == "table" and carried or {}) do
      pilots = pilots + 1
    end
    deliver(heli)
    payRescue(heli, pilots)
  end
  csar.rescuePilots = veafCampaignEconomy.rescueWrapper
  return true
end

--- Take a price from the credits for a purchase made outside the shop — the assault order: refused, and
--- told, when the side cannot pay.
--- @param price number
--- @param label string what is bought, as the players read it
--- @param kind string|nil what the session's books write it under, `purchase` when nil
--- @return boolean whether it was paid
function veafCampaignEconomy.charge(price, label, kind)
  if veafCampaignEconomy.credits < price then
    tell("campaign.shop.too_expensive", label, price, veafCampaignEconomy.credits)
    logger():info("refused [%s]: costs %d, %d credits left", label, price, veafCampaignEconomy.credits)
    return false
  end
  veafCampaignEconomy.credits = veafCampaignEconomy.credits - price
  veafCampaignEconomy.book("credits", "spent", kind or "purchase", price)
  veafCampaignEconomy.counters.purchases = veafCampaignEconomy.counters.purchases + 1
  tell("campaign.shop.bought", label, "-", price, veafCampaignEconomy.credits)
  return true
end

-------------------------------------------------------------------------------------------------------------------------------------------------------------
-- Intelligence (ticket 08)
-------------------------------------------------------------------------------------------------------------------------------------------------------------

--- The reveals that see each unit, the « detected » level; the others only inform (FEAT-CAMPAIGN-SITAC-ENEMY-VISIBILITY).
local DETECTING = { overflight = true, jtac = true }

--- Reveal an enemy zone to the players' side for a while: its strength on the map, its composition in
--- the Intel menu. A low pass and a JTAC (a drone is one) detect it too: its units go on the web map.
--- @param zone table
--- @param seconds number|nil the default is `intel.seconds`
--- @param how string the i18n key's last part: "overflight", "jtac", "purchase", "spy"
function veafCampaignEconomy.reveal(zone, seconds, how)
  local now = timer.getTime()
  local untilTime = now + (seconds or veafCampaign.setting("intel", "seconds"))
  local informed = veafCampaign.isRevealed(zone)
  local detecting = DETECTING[how] and not veafCampaign.isDetected(zone)
  if DETECTING[how] then
    zone.detectedUntil = math.max(zone.detectedUntil or 0, untilTime)
  end
  zone.revealedUntil = math.max(zone.revealedUntil or 0, untilTime)
  zone:draw()
  local by = veaf.t("campaign.intel.by_" .. how)
  if not informed then
    -- a reveal counts the zone once, whatever level it gives
    veafCampaignEconomy.counters.reveals = veafCampaignEconomy.counters.reveals + 1
    tell("campaign.intel.revealed", veafCampaign.zoneTitle(zone.name), by)
    logger():info("zone [%s] revealed by %s", zone.name, how)
  elseif detecting then
    -- the garrison was known already: what is new is each unit, on the web map
    tell("campaign.intel.detected", veafCampaign.zoneTitle(zone.name), by)
    logger():info("zone [%s] detected by %s", zone.name, how)
  end
end

--- The composition of a zone's live garrison, air defence first: one line per type, with its count.
function veafCampaignEconomy.compositionText(zone)
  local lines = { veaf.t("campaign.intel.report", veafCampaign.zoneTitle(zone.name), zone:strengthPercent()) }
  for _, line in ipairs(veafCampaign.garrisonComposition(zone)) do
    table.insert(lines, string.format("- %s x%d", line.type, line.count))
  end
  return table.concat(lines, "\n")
end

--- Radio command: what is known of the enemy zones revealed now.
function veafCampaignEconomy.reportIntel()
  local reports = {}
  for _, zone in ipairs(veafCampaign.zoneList) do
    if zone.placed and zone.entry.owner == veafCampaign.enemyOf(veafCampaign.playerSide()) and veafCampaign.isRevealed(zone) then
      table.insert(reports, veafCampaignEconomy.compositionText(zone))
    end
  end
  if #reports == 0 then
    table.insert(reports, veaf.t("campaign.intel.none"))
  end
  trigger.action.outTextForCoalition(playerCoalition(), table.concat(reports, "\n\n"), 30)
end

--- Where each player's unit was at the last check, by unit name: `{ x, y, z, at }`.
veafCampaignEconomy.lastPlaces = {}

--- Metres per second above which a unit did not fly from its last place: its slot was taken again somewhere else.
veafCampaignEconomy.MAX_PATH_SPEED = 1000

--- The path each player flew since the last check, `{ from, to }`; `from` is nil when it is not known. An aircraft at
--- 330 m/s is in and out of a convoy's circle 2.5 km abeam between two beats: its places alone would miss the pass.
--- @param players table the units
--- @return table a list
local function playerPaths(players)
  local now, places, paths = timer.getTime(), {}, {}
  for _, unit in ipairs(players) do
    if unit and unit:isExist() then
      local point = unit:getPoint()
      local here = { x = point.x, y = point.y, z = point.z, at = now }
      local okName, name = pcall(unit.getName, unit)
      local last = okName and name and veafCampaignEconomy.lastPlaces[name] or nil
      if last then
        local elapsed = now - last.at
        local flown = math.sqrt((here.x - last.x) ^ 2 + (here.z - last.z) ^ 2)
        if elapsed <= 0 or elapsed > 2 * veafCampaign.BEAT_SECONDS or flown > elapsed * veafCampaignEconomy.MAX_PATH_SPEED then
          last = nil
        end
      end
      if okName and name then
        places[name] = here
      end
      table.insert(paths, { from = last, to = here })
    end
  end
  veafCampaignEconomy.lastPlaces = places
  return paths
end

--- Whether a place is within `range` of a point and lower than `ceiling` above the ground under it.
local function lowOver(place, point, range, ceiling)
  return (place.x - point.x) ^ 2 + (place.z - point.z) ^ 2 <= range ^ 2
    and place.y - land.getHeight({ x = place.x, y = place.z }) <= ceiling
end

--- Whether a path is a low pass over a point: from where it ends, or from its nearest place to the point.
local function passesOver(path, point, range, ceiling)
  local from, to = path.from, path.to
  if lowOver(to, point, range, ceiling) then
    return true
  end
  if not from then
    return false
  end
  local dx, dz = to.x - from.x, to.z - from.z
  local length2 = dx * dx + dz * dz
  local share = length2 > 0 and math.max(0, math.min(1, ((point.x - from.x) * dx + (point.z - from.z) * dz) / length2)) or 0
  local nearest = { x = from.x + share * dx, y = from.y + share * (to.y - from.y), z = from.z + share * dz }
  return lowOver(nearest, point, range, ceiling)
end

--- An enemy convoy is detected by a low pass, for `intel.convoy_seconds` from now: each of its vehicles goes on the web
--- map where it stands, and the Tasks menu details it. One not reported yet is reported by the same message.
--- @param record table the convoy's record
function veafCampaignEconomy.detectConvoy(record)
  local news = not veafCampaign.isDetected(record)
  record.detectedUntil = timer.getTime() + veafCampaign.setting("intel", "convoy_seconds")
  if not record.reported then
    veafCampaign.markConvoyReported(record)
  end
  if news then
    tell(
      "campaign.intel.convoy_detected",
      veafCampaign.zoneTitle(record.from),
      veafCampaign.zoneTitle(record.to),
      veaf.t("campaign.intel.by_overflight")
    )
    logger():info("convoy [%s] detected by overflight", record.name)
  end
end

--- A low pass detects an enemy convoy on the road: a player's path since the last check within `intel.convoy_range` of one
--- of its living vehicles (FEAT-CAMPAIGN-CONVOY-OVERFLIGHT). As for a zone, a player on the ground there counts.
--- @param players table the units of the players' side
--- @param ceiling number metres above the ground
local function checkConvoyOverflights(players, ceiling)
  if veafCampaign.setting("intel", "hidden") ~= true then
    return
  end
  local onTheRoad = {}
  for _, record in ipairs(veafCampaign.convoys) do
    if record.side ~= veafCampaign.playerSide() and not record.ended then
      table.insert(onTheRoad, record)
    end
  end
  if #onTheRoad == 0 then
    return
  end
  local paths = playerPaths(players)
  local range = veafCampaign.setting("intel", "convoy_range")
  local function flownOver(record)
    for _, vehicle in ipairs(veafCampaign.convoyUnits(record)) do
      local point = vehicle:getPoint()
      for _, path in ipairs(paths) do
        if passesOver(path, point, range, ceiling) then
          return true
        end
      end
    end
    return false
  end
  for _, record in ipairs(onTheRoad) do
    if flownOver(record) then
      veafCampaignEconomy.detectConvoy(record)
    end
  end
end

--- An overflight reveals an awake enemy zone: a player aircraft of the side within its circle, lower than
--- `intel.overflight_altitude` above the ground. It detects an enemy convoy too (`checkConvoyOverflights`).
function veafCampaignEconomy.checkOverflights()
  local players = coalition.getPlayers(playerCoalition()) or {}
  if #players == 0 then
    return
  end
  local ceiling = veafCampaign.setting("intel", "overflight_altitude")
  checkConvoyOverflights(players, ceiling)
  for _, zone in ipairs(veafCampaign.zoneList) do
    if zone.placed and zone.awake and veafCampaign.hidesFrom(zone, veafCampaign.playerSide(), true) then
      local center = zone:getCenter()
      for _, unit in ipairs(players) do
        if unit and unit:isExist() then
          local point = unit:getPoint()
          local inside = (point.x - center.x) ^ 2 + (point.z - center.z) ^ 2 <= (zone.entry.radius or 2000) ^ 2
          if inside and point.y - land.getHeight({ x = point.x, y = point.z }) <= ceiling then
            veafCampaignEconomy.reveal(zone, nil, "overflight")
            break
          end
        end
      end
    end
  end
end

--- Spy teams: a CTLD 2 troop group of the `intel.spy_troops` template, deployed by the players' side,
--- walks to the nearest enemy zone within `intel.spy_range`, and reveals it on arrival.
function veafCampaignEconomy.followSpies()
  if not (CTLDTroopManager and CTLDTroopManager.getInstance) then
    return
  end
  local ok, manager = pcall(CTLDTroopManager.getInstance)
  local dropped = ok and manager and manager._droppedGroups and manager._droppedGroups[playerCoalition()]
  if not dropped then
    return
  end
  local template = veafCampaign.setting("intel", "spy_troops")
  for _, groupName in ipairs(dropped) do
    if veafCampaign.ctldTroopTemplate(groupName) == template then
      veafCampaignEconomy.followSpy(groupName)
    end
  end
end

--- Follow one spy team: send it on its way the first time it is seen, reveal its zone when it is there.
function veafCampaignEconomy.followSpy(groupName)
  local group = Group.getByName(groupName)
  local unit = group and group:isExist() and group:getUnits()[1]
  if not unit then
    return
  end
  local point = unit:getPoint()
  local spy = veafCampaignEconomy.spies[groupName]
  if not spy then
    local enemy, best, bestDistance = veafCampaign.enemyOf(veafCampaign.playerSide()), nil, nil
    for _, zone in ipairs(veafCampaign.zoneList) do
      if zone.placed and zone.entry.owner == enemy then
        local center = zone:getCenter()
        local d = math.sqrt((center.x - point.x) ^ 2 + (center.z - point.z) ^ 2)
        if d <= veafCampaign.setting("intel", "spy_range") + (zone.entry.radius or 2000) and (not bestDistance or d < bestDistance) then
          best, bestDistance = zone, d
        end
      end
    end
    spy = { zone = best and best.name }
    veafCampaignEconomy.spies[groupName] = spy
    if not best then
      tell("campaign.intel.spy_no_zone", veafCampaign.setting("intel", "spy_range") / 1000)
      return
    end
    local center = best:getCenter()
    local route = {
      { x = point.x, y = point.z, type = "Turning Point", action = "Off Road", speed = 5 },
      { x = center.x, y = center.z, type = "Turning Point", action = "Off Road", speed = 5 },
    }
    group:getController():setTask({ id = "Mission", params = { route = { points = route } } })
    tell("campaign.intel.spy_sent", veafCampaign.zoneLabel(best.name))
    return
  end
  local zone = spy.zone and veafCampaign.zones[spy.zone]
  if zone and not spy.revealed then
    local center = zone:getCenter()
    if (point.x - center.x) ^ 2 + (point.z - center.z) ^ 2 <= (zone.entry.radius or 2000) ^ 2 then
      spy.revealed = true
      veafCampaignEconomy.counters.spies = veafCampaignEconomy.counters.spies + 1
      veafCampaignEconomy.reveal(zone, 3600, "spy")
    end
  end
end

-------------------------------------------------------------------------------------------------------------------------------------------------------------
-- Shop (ticket 06)
-------------------------------------------------------------------------------------------------------------------------------------------------------------

--- What an item costs.
function veafCampaignEconomy.price(itemId)
  local prices = veafCampaign.setting("economy", "prices") or {}
  return prices[itemId] or veafCampaignEconomy.PRICES[itemId]
end

--- Whether a zone suits an item's `zones` rule.
--- The tankers the shop sells: `economy.tanker`, one name or a list of names (a boom and a basket).
--- @return table the names
function veafCampaignEconomy.tankers()
  local setting = veafCampaign.setting("economy", "tanker")
  if type(setting) == "string" then
    return { setting }
  end
  return type(setting) == "table" and setting or {}
end

--- How each tanker type refuels (`veaf_libs/tankers.py` holds the same lists): the KC-10 does both.
veafCampaignEconomy.BOOM_TANKERS = { ["KC-135"] = true, ["KC-10A"] = true }
veafCampaignEconomy.BASKET_TANKERS = {
  ["KC135MPRS"] = true,
  ["KC130"] = true,
  ["KC130J"] = true,
  ["S-3B Tanker"] = true,
  ["IL-78M"] = true,
  ["KC-10A"] = true,
}

--- A tanker's name and how it refuels, "Tanker Arco (panier)" (David, 2026-11-17); the name alone when its
--- group is not in the mission or its type is no tanker known here.
function veafCampaignEconomy.tankerTitle(name)
  local group = Group.getByName(name)
  local unit = group and group.getUnit and group:getUnit(1)
  local typeName = unit and unit:getTypeName()
  local boom, basket = veafCampaignEconomy.BOOM_TANKERS[typeName], veafCampaignEconomy.BASKET_TANKERS[typeName]
  local kind = (boom and basket and "both") or (boom and "boom") or (basket and "basket")
  if not kind then
    return name
  end
  return string.format("%s (%s)", name, veaf.t("tanker.kind." .. kind))
end

local function zoneSuits(rule, zone)
  local own, owner = veafCampaign.playerSide(), zone.entry.owner
  return (rule == "any")
    or (rule == "own" and owner == own)
    or (rule == "neutral" and owner == "neutral")
    or (rule == "enemy" and owner == veafCampaign.enemyOf(own))
end

--- A CAS or SEAD flight of the players' side against an enemy zone (FEAT-CAMPAIGN-SHOP-UPGRADES 02): the enemy AI's own
--- strike (`veafCampaignOps.spawnStrike`), from the side's airfield nearest the zone that the role may take off from.
--- One flight of each kind in the air at a time, as Foothold.
--- @param zone table the enemy zone
--- @param role string "cas" or "sead"
--- @return boolean whether it was sent
--- @return string the i18n key of why not
local function sendStrike(zone, role)
  local side = veafCampaign.playerSide()
  if veafCampaignOps.flightsUp(side, role) > 0 then
    return false, "campaign.shop.refused_flight_up"
  end
  local origin = veafCampaignOps.nearestOwnZone(side, zone, true, role)
  if not origin then
    return false, "campaign.shop.refused_no_airfield"
  end
  local spawned = veafCampaignOps.spawnStrike(side, role, zone, origin)
  if spawned then
    tell(
      "campaign.shop.strike",
      veaf.t("campaign.shop.item." .. role),
      veafCampaign.zoneLabel(origin.name),
      veafCampaign.zoneTitle(zone.name)
    )
  end
  return spawned ~= nil, "campaign.shop.refused_spawn"
end

--- The last drone launched over each zone, by zone name: its group's name.
veafCampaignEconomy.drones = {}

--- Launch a JTAC drone over an enemy zone.
--- @param zone table
--- @param code number its laser code
--- @return string|nil its group's name, nil when it could not be launched
function veafCampaignEconomy.launchDrone(zone, code)
  local center = zone:getCenter()
  local name = veafSpawn.spawnAFAC(
    { x = center.x, y = land.getHeight({ x = center.x, y = center.z }), z = center.z },
    "mq9",
    veaf.getCountryForCoalition(playerCoalition()),
    nil,
    nil,
    nil,
    veafSpawn.convertLaserToFreq(code),
    "FM",
    code,
    true,
    false,
    false
  ) or nil
  -- the callsign of a drone that is gone names the next one: it is over this zone only
  for other, known in pairs(veafCampaignEconomy.drones) do
    if known == name then
      veafCampaignEconomy.drones[other] = nil
    end
  end
  veafCampaignEconomy.drones[zone.name] = name
  return name
end

--- Whether a drone launched over a zone is still there.
--- @param zone table
--- @return boolean
function veafCampaignEconomy.droneOver(zone)
  local name = veafCampaignEconomy.drones[zone.name]
  local group = name and Group.getByName(name)
  return group ~= nil and group:isExist()
end

--- What each item does. Each returns true when done, or false and the i18n key of why not; a refusal
--- costs nothing.
veafCampaignEconomy.effects = {
  jtac = function(zone)
    if not veafCampaignEconomy.launchDrone(zone, veafCampaignEconomy.JTAC_CODE) then
      return false, "campaign.shop.refused_jtac"
    end
    veafCampaignEconomy.reveal(zone, nil, "jtac")
    return true
  end,
  illumination = function(zone)
    local center = zone:getCenter()
    veafSpawn.spawnIlluminationFlare({ x = center.x, y = land.getHeight({ x = center.x, y = center.z }), z = center.z }, 500, 4)
    return true
  end,
  smoke = function(zone)
    local placed = 0
    for _, group in ipairs(zone.entry.garrison or {}) do
      for index, unit in ipairs(group.units) do
        local where = unit.alive and placed < 3 and zone:unitPoint(group, index)
        if where then
          placed = placed + 1
          veafSpawn.spawnSmoke({ x = where.x, y = land.getHeight({ x = where.x, y = where.z }), z = where.z }, trigger.smokeColor.Red, 20)
        end
      end
    end
    if placed == 0 then
      return false, "campaign.shop.refused_nothing"
    end
    return true
  end,
  intel = function(zone)
    veafCampaignEconomy.reveal(zone, nil, "purchase")
    return true
  end,
  cap = function(zone)
    local side = veafCampaign.playerSide()
    local origin = veafCampaignOps.canTakeOffFrom(side, zone) and zone or veafCampaignOps.nearestOwnZone(side, zone, true)
    if not origin then
      return false, "campaign.shop.refused_no_airfield"
    end
    local center = zone:getCenter()
    local spawned = veafCampaignOps.spawnFlight(
      side,
      "cap",
      origin,
      "zone_defense",
      { zone = { x = center.x, y = center.z, radius = veafCampaignOps.CAP_RADIUS } },
      veafCampaignOps.CAP_ALTITUDE
    )
    return spawned ~= nil, "campaign.shop.refused_spawn"
  end,
  barcap = function(zone)
    local side = veafCampaign.playerSide()
    local station, origin, distance, reach, measured = veafCampaignOps.barcapStation(side, zone)
    if not station then
      return false, "campaign.shop.refused_no_airfield"
    end
    local spawned = veafCampaignOps.spawnFlight(side, "cap", origin, "zone_defense", { zone = station }, veafCampaignOps.CAP_ALTITUDE)
    if spawned then
      tell(
        measured and "campaign.shop.barcap" or "campaign.shop.barcap_assumed",
        veafCampaign.zoneLabel(zone.name),
        math.floor(distance / 1000),
        math.floor(reach / 1000),
        veafCampaign.zoneLabel(origin.name)
      )
    end
    return spawned ~= nil, "campaign.shop.refused_spawn"
  end,
  capture = function(zone)
    local sent = veafCampaignOps.sendHelicopter(veafCampaign.playerSide(), zone, "capture")
    return sent ~= nil, "campaign.shop.refused_spawn"
  end,
  resupply = function(zone)
    if not zone:isRepairable() then
      return false, "campaign.shop.refused_nothing"
    end
    local sent = veafCampaignOps.sendHelicopter(veafCampaign.playerSide(), zone, "resupply")
    return sent ~= nil, "campaign.shop.refused_spawn"
  end,
  bomber = function(zone)
    local raid = veafCampaignOps.sendRaid(veafCampaign.playerSide(), zone, true)
    return raid ~= nil, "campaign.shop.refused_no_bomber"
  end,
  bomber_alone = function(zone)
    local raid = veafCampaignOps.sendRaid(veafCampaign.playerSide(), zone, true, true)
    return raid ~= nil, "campaign.shop.refused_no_bomber"
  end,
  cas = function(zone)
    return sendStrike(zone, "cas")
  end,
  sead = function(zone)
    return sendStrike(zone, "sead")
  end,
  tanker = function(_, name)
    -- one item per tanker of `economy.tanker`: the boom and the basket are bought apart (David, 2026-11-17)
    local known = false
    for _, tanker in ipairs(veafCampaignEconomy.tankers()) do
      known = known or tanker == name
    end
    if not (known and veafAssets and veafAssets.respawn) then
      return false, "campaign.shop.refused_no_tanker"
    end
    -- back on its Mission Editor orbit, its group id unchanged: the SUPPORT module sees its units born again and
    -- places it out of reach
    veafAssets.respawn(name)
    return true
  end,
}

--- The players' airfield zone nearest a point that aircraft may leave from, or nil.
local function nearestAirfield(side, point)
  local best, bestDistance = nil, nil
  for _, zone in ipairs(veafCampaign.zoneList) do
    if zone.placed and zone.entry.owner == side and zone.entry.airbase and veafCampaignOps.canTakeOffFrom(side, zone) then
      local center = zone:getCenter()
      local d = math.sqrt((center.x - point.x) ^ 2 + (center.z - point.z) ^ 2)
      if not bestDistance or d < bestDistance then
        best, bestDistance = zone, d
      end
    end
  end
  return best
end

--- Keep an escort's circle over the helicopter it covers: re-aimed when the helicopter has moved far enough,
--- until either group is gone.
function veafCampaignEconomy.followHelicopter(parameters)
  local escortName, escortedName, last = parameters[1], parameters[2], parameters[3]
  local escort, escorted = Group.getByName(escortName), Group.getByName(escortedName)
  if not (escort and escort:isExist() and escorted and escorted:isExist()) then
    logger():info("escort [%s] stops following [%s]", escortName, escortedName)
    return
  end
  local unit = escorted:getUnit(1)
  local point = unit and unit:getPoint()
  if point and math.sqrt((point.x - last.x) ^ 2 + (point.z - last.z) ^ 2) >= veafCampaignEconomy.ESCORT_FOLLOW_DISTANCE then
    local zone = { x = point.x, y = point.z, radius = veafCampaignOps.ESCORT_HELICOPTER_RADIUS }
    if veafAircraftSpawn.assignRole(escortName, "zone_defense", { zone = zone }) then
      last = { x = point.x, z = point.z }
    end
  end
  veaf.scheduleFunction(
    veafCampaignEconomy.followHelicopter,
    { escortName, escortedName, last },
    timer.getTime() + veafCampaignEconomy.ESCORT_FOLLOW_SECONDS
  )
end

--- Radio command: two fighters to escort the caller's own group, bought with the coalition's credits.
---
--- An airplane gets the DCS `Escort` task; a helicopter, too slow for fighters to stay with, gets a CAP
--- circle over it that moves with it. The fighters start in the air over the players' airfield nearest the
--- caller, so that they join quickly; refused with nothing charged when none can leave or none is declared.
--- @param parameters table|string the caller's unit name, as `USAGE_ForGroup` passes it
--- @return boolean whether it was bought
function veafCampaignEconomy.buyEscort(parameters)
  local unitName = type(parameters) == "table" and parameters[2] or parameters
  local unit = unitName and Unit.getByName(unitName)
  local group = unit and unit:getGroup()
  if not group or veafCampaign.over then
    return false
  end
  local label, price = veaf.t("campaign.shop.item.escort"), veafCampaignEconomy.price("escort")
  local function answer(key, ...)
    trigger.action.outTextForGroup(group:getID(), veaf.t(key, ...), 15)
  end
  if veafCampaignEconomy.credits < price then
    answer("campaign.shop.too_expensive", label, price, veafCampaignEconomy.credits)
    logger():info("refused [escort] for [%s]: costs %d, %d credits left", group:getName(), price, veafCampaignEconomy.credits)
    return false
  end
  local side = veafCampaign.playerSide()
  local point = unit:getPoint()
  local origin = nearestAirfield(side, point)
  if not origin then
    answer("campaign.shop.refused", label, veaf.t("campaign.shop.refused_no_airfield"))
    logger():info("refused [escort] for [%s]: campaign.shop.refused_no_airfield", group:getName())
    return false
  end
  local helicopter = unit:hasAttribute("Helicopters")
  local ok, spawned = pcall(function()
    if helicopter then
      local zone = { x = point.x, y = point.z, radius = veafCampaignOps.ESCORT_HELICOPTER_RADIUS }
      return veafCampaignOps.spawnFlight(side, "cap", origin, "zone_defense", { zone = zone }, veafCampaignOps.CAP_ALTITUDE, true)
    end
    return veafCampaignOps.spawnFlight(
      side,
      "cap",
      origin,
      "air_escort",
      { escorted = group:getName() },
      veafCampaignOps.CAP_ALTITUDE,
      true
    )
  end)
  if not ok or not spawned then
    logger():error("escort for [%s] failed: %s", group:getName(), tostring(spawned))
    answer("campaign.shop.refused", label, veaf.t("campaign.shop.refused_spawn"))
    return false
  end
  if helicopter then
    veaf.scheduleFunction(
      veafCampaignEconomy.followHelicopter,
      { spawned, group:getName(), { x = point.x, z = point.z } },
      timer.getTime() + veafCampaignEconomy.ESCORT_FOLLOW_SECONDS
    )
  end
  veafCampaignEconomy.credits = veafCampaignEconomy.credits - price
  veafCampaignEconomy.book("credits", "spent", "shop escort", price)
  veafCampaignEconomy.counters.purchases = veafCampaignEconomy.counters.purchases + 1
  trigger.action.outTextForCoalition(
    playerCoalition(),
    veaf.t("campaign.shop.escort", group:getName(), veafCampaign.zoneLabel(origin.name), price, veafCampaignEconomy.credits),
    15
  )
  logger():info(
    "bought an escort [%s] for [%s] (%s), %d credits",
    spawned,
    group:getName(),
    helicopter and "helicopter" or "airplane",
    price
  )
  return true
end

--- Buy an item, for a zone or none: refused with no credit taken when the side cannot pay, the zone no
--- longer suits, or the effect cannot be had.
--- @param parameters table `{ itemId, zoneName }`
--- @return boolean whether it was bought
--- @return string|nil why not, as told to the side (the website shows it, FEAT-CAMPAIGN-SITAC-GAME-MASTER 06)
function veafCampaignEconomy.buy(parameters)
  local itemId, zoneName = parameters[1], parameters[2]
  local price = veafCampaignEconomy.price(itemId)
  local item
  for _, candidate in ipairs(veafCampaignEconomy.ITEMS) do
    if candidate.id == itemId then
      item = candidate
    end
  end
  if not item or veafCampaign.over then
    return false
  end
  -- from here on, every refusal is logged as well as told: on 2026-12-12 a refused click said it on screen only, and dcs.log could
  -- not tell it from a click that never reached the shop (FEAT-CAMPAIGN-REX-FEEDBACK-2026-12-12 01)
  if veafCampaignEconomy.credits < price then
    local told = tell("campaign.shop.too_expensive", veaf.t("campaign.shop.item." .. itemId), price, veafCampaignEconomy.credits)
    logger():info("refused [%s] for [%s]: costs %d, %d credits left", itemId, tostring(zoneName), price, veafCampaignEconomy.credits)
    return false, told
  end
  local zone = zoneName and veafCampaign.zones[zoneName]
  if item.zones and not (zone and zone.placed and zoneSuits(item.zones, zone)) then
    local told = tell("campaign.shop.refused", veaf.t("campaign.shop.item." .. itemId), veaf.t("campaign.shop.refused_zone"))
    logger():info("refused [%s] for [%s]: campaign.shop.refused_zone", itemId, tostring(zoneName))
    return false, told
  end
  local flightsBefore, helicoptersBefore = #veafCampaignOps.flights, #veafCampaignOps.helicopters
  local ok, done, why = pcall(veafCampaignEconomy.effects[itemId], zone, zoneName)
  if not ok then
    logger():error("shop item [%s] failed: %s", itemId, tostring(done))
    done, why = false, "campaign.shop.refused_spawn"
  end
  if not done then
    why = why or "campaign.shop.refused_spawn"
    local told = tell("campaign.shop.refused", veaf.t("campaign.shop.item." .. itemId), veaf.t(why))
    logger():info("refused [%s] for [%s]: %s", itemId, tostring(zoneName), why)
    return false, told
  end
  veafCampaignEconomy.credits = veafCampaignEconomy.credits - price
  veafCampaignEconomy.book("credits", "spent", "shop " .. itemId, price)
  veafCampaignEconomy.counters.purchases = veafCampaignEconomy.counters.purchases + 1
  -- the flights the item put in the world, so that one stuck on the ground gives the credits back
  local purchase = { item = itemId, price = price }
  for index = flightsBefore + 1, #veafCampaignOps.flights do
    veafCampaignOps.flights[index].purchase = purchase
  end
  -- and the helicopter, so that one lost before it got away gives them back (FEAT-CAMPAIGN-REX-FEEDBACK-2026-12-12 01)
  for index = helicoptersBefore + 1, #veafCampaignOps.helicopters do
    veafCampaignOps.helicopters[index].purchase = purchase
  end
  tell(
    "campaign.shop.bought",
    veaf.t("campaign.shop.item." .. itemId),
    zoneName and veafCampaign.zoneLabel(zoneName) or "-",
    price,
    veafCampaignEconomy.credits
  )
  logger():info("bought [%s] for [%s], %d credits", itemId, tostring(zoneName), price)
  veafCampaign.debug("SHOP", "%s bought on [%s] for %d credits, %d left", itemId, tostring(zoneName), price, veafCampaignEconomy.credits)
  return true
end

--- Give a purchase's credits back, once, when a flight it put in the world could not take off: taken away by
--- `veafCampaignOps.followFlights` (FIX-CAMPAIGN-BOUGHT-FLIGHT-STUCK 01); or when its helicopter was lost before it got
--- away from its start, by `veafCampaignOps.followHelicopter` (FEAT-CAMPAIGN-REX-FEEDBACK-2026-12-12 01).
--- @param purchase table `{ item, price, refunded }`, shared by the flights of one purchase
--- @param origin string the name of the zone the flight could not leave
--- @param key string|nil the message told, `campaign.shop.refund_grounded` when nil
--- @return number the credits given back, 0 when already given
function veafCampaignEconomy.refund(purchase, origin, key)
  if purchase.refunded then
    return 0
  end
  purchase.refunded = true
  veafCampaignEconomy.credits = veafCampaignEconomy.credits + purchase.price
  veafCampaignEconomy.book("credits", "earned", "refund " .. purchase.item, purchase.price)
  tell(
    key or "campaign.shop.refund_grounded",
    veaf.t("campaign.shop.item." .. purchase.item),
    veafCampaign.zoneTitle(origin),
    purchase.price,
    veafCampaignEconomy.credits
  )
  logger():info("[%s] could not get away from [%s]: %d credits back", purchase.item, origin, purchase.price)
  return purchase.price
end

-------------------------------------------------------------------------------------------------------------------------------------------------------------
-- Zone upgrades (FEAT-CAMPAIGN-SHOP-UPGRADES 01)
-------------------------------------------------------------------------------------------------------------------------------------------------------------

--- What each upgrade places, by id, once drawn: see `upgradeOffer`.
veafCampaignEconomy.offers = {}

local function upgradeOf(upgradeId)
  for _, upgrade in ipairs(veafCampaignEconomy.UPGRADES) do
    if upgrade.id == upgradeId then
      return upgrade
    end
  end
  return nil
end

--- The upgrades the shop offers in the campaign's era, in the menu's order.
--- @return table the entries of `UPGRADES`
function veafCampaignEconomy.availableUpgrades()
  local available = {}
  for _, upgrade in ipairs(veafCampaignEconomy.UPGRADES) do
    local offered = upgrade.eras == nil
    for _, era in ipairs(upgrade.eras or {}) do
      offered = offered or era == veaf.config.era
    end
    if offered then
      table.insert(available, upgrade)
    end
  end
  return available
end

--- The group an upgrade places, drawn once a mission and kept: the price the menu shows and the group a purchase
--- places are then the same units, where a template's random counts would draw another group at each call.
--- @param upgradeId string
--- @return table|nil the group, as `veafUnits.processGroup` hands it back; nil when it cannot be had
function veafCampaignEconomy.upgradeOffer(upgradeId)
  local offer = veafCampaignEconomy.offers[upgradeId]
  local upgrade = upgradeOf(upgradeId)
  if offer or not upgrade then
    return offer
  end
  local side, name = playerCoalition(), "upgrade " .. upgradeId
  local draw = veafCampaignEconomy.UPGRADE_DRAW
  if upgrade.group then
    offer = veafUnits.findGroup(upgrade.group)
  else
    local definition
    if upgrade.draw == "infantry" then
      definition = veafCasMission.generateInfantryGroup(name, draw.defense, draw.armor, side)
    elseif upgrade.draw == "armor" then
      definition = veafCasMission.generateArmorPlatoon(name, draw.defense, draw.armor, side)
    else
      definition = { disposition = { h = 4, w = 4 }, units = {}, description = name, groupName = name }
      for _, typeName in ipairs(upgrade.units) do
        table.insert(definition.units, { typeName, random = true })
      end
    end
    offer = veafUnits.processGroup(definition)
  end
  if not (offer and offer.units and #offer.units > 0) then
    logger():error("the upgrade [%s] cannot be drawn: it is left out of the shop", upgradeId)
    return nil
  end
  veafCampaignEconomy.offers[upgradeId] = offer
  return offer
end

--- What an upgrade costs: its `economy.prices` entry, else its units' spawn price in credits — a Hawk battery costs
--- what spawning one costs, and the two never drift apart.
--- @param upgradeId string
--- @return number|nil credits; nil when the upgrade cannot be had
function veafCampaignEconomy.upgradePrice(upgradeId)
  local override = (veafCampaign.setting("economy", "prices") or {})[upgradeId]
  if override then
    return override
  end
  local offer = veafCampaignEconomy.upgradeOffer(upgradeId)
  if not offer then
    return nil
  end
  local types = {}
  for _, unit in ipairs(offer.units) do
    table.insert(types, unit.typeName)
  end
  return veafCampaign.unitsPrice(types) * veafCampaign.setting("economy", "credits_per_point")
end

--- Why an upgrade cannot be bought on a zone now, or nil: the zone is not the players' any more, holds
--- `economy.upgrades_per_zone` bought upgrades already, or an upgrade it may hold only one of.
--- @return string|nil the i18n key
--- @return any the key's argument
local function upgradeRefusal(upgrade, zone)
  if not (zone and zone.placed and zone.entry.owner == veafCampaign.playerSide() and zone.entry.garrison) then
    return "campaign.shop.refused_zone"
  end
  local bought, limit = zone:upgrades(), veafCampaign.setting("economy", "upgrades_per_zone")
  if #bought >= limit then
    return "campaign.shop.refused_upgrades_full", limit
  end
  for _, group in ipairs(bought) do
    if upgrade.once and group.upgrade == upgrade.id then
      return "campaign.shop.refused_upgrade_once"
    end
  end
  return nil
end

--- Radio command: buy an upgrade on one of the players' zones. Refused with no credit taken when the side cannot pay,
--- the zone no longer suits, or the group cannot be placed.
--- @param parameters table `{ upgradeId, zoneName }`
--- @return boolean whether it was bought
--- @return string|nil why not, as told to the side
function veafCampaignEconomy.buyUpgrade(parameters)
  local upgradeId, zoneName = parameters[1], parameters[2]
  local upgrade = upgradeOf(upgradeId)
  -- the campaign's era only, as the menu offers (an order from the website names any id)
  local offered = false
  for _, available in ipairs(veafCampaignEconomy.availableUpgrades()) do
    offered = offered or available == upgrade
  end
  if not upgrade or not offered or veafCampaign.over then
    return false
  end
  local label = veaf.t("campaign.shop.upgrade." .. upgradeId)
  local price = veafCampaignEconomy.upgradePrice(upgradeId)
  if not price then
    local told = tell("campaign.shop.refused", label, veaf.t("campaign.shop.refused_spawn"))
    logger():info("refused upgrade [%s] for [%s]: no price", upgradeId, tostring(zoneName))
    return false, told
  end
  if veafCampaignEconomy.credits < price then
    local told = tell("campaign.shop.too_expensive", label, price, veafCampaignEconomy.credits)
    logger():info(
      "refused upgrade [%s] for [%s]: costs %d, %d credits left",
      upgradeId,
      tostring(zoneName),
      price,
      veafCampaignEconomy.credits
    )
    return false, told
  end
  local zone = veafCampaign.zones[zoneName]
  local why, argument = upgradeRefusal(upgrade, zone)
  local group = not why and zone:addUpgrade(upgradeId, veafCampaignEconomy.upgradeOffer(upgradeId))
  if not group then
    local told = tell("campaign.shop.refused", label, veaf.t(why or "campaign.shop.refused_placed", argument))
    logger():info("refused upgrade [%s] for [%s]: %s", upgradeId, tostring(zoneName), why or "campaign.shop.refused_placed")
    return false, told
  end
  veafCampaignEconomy.credits = veafCampaignEconomy.credits - price
  veafCampaignEconomy.book("credits", "spent", "upgrade " .. upgradeId, price)
  veafCampaignEconomy.counters.purchases = veafCampaignEconomy.counters.purchases + 1
  tell("campaign.shop.bought", label, veafCampaign.zoneTitle(zoneName), price, veafCampaignEconomy.credits)
  logger():info("bought the upgrade [%s] for [%s], %d unit(s), %d credits", upgradeId, zoneName, #group.units, price)
  veafCampaign.debug(
    "SHOP",
    "upgrade %s bought on [%s] (%s, %d units) for %d credits, %d left",
    upgradeId,
    zoneName,
    group.name,
    #group.units,
    price,
    veafCampaignEconomy.credits
  )
  return true
end

--- Radio command: the balance.
function veafCampaignEconomy.reportCredits()
  tell("campaign.credits.balance", veafCampaignEconomy.credits)
end

--- The words "My earnings" gives a gain's reason, by the reason the books write: the part of a kill paid at once and
--- the kill paid in full are both kills. Any other reason is `other`.
veafCampaignEconomy.EARNINGS_REASON = { kill = "kill", kill_held = "kill", landed = "landed", rescue = "rescue", warehouse = "warehouse" }

--- The ranking figures "My earnings" lists, in its order: `{ Foothold's name, the i18n key's last part }`.
veafCampaignEconomy.EARNINGS_STATS = {
  { "Air", "air" },
  { "Helo", "helo" },
  { "SAM", "sam" },
  { "Ground Units", "ground" },
  { "Infantry", "infantry" },
  { "Structure", "structure" },
  { "Warehouse delivery", "warehouse" },
  { "Deaths", "deaths" },
}

--- A pilot's rank among the pilots of the campaign by his total, and their number; the team is no pilot. Pilots with
--- the same total share a rank.
local function rankOf(player, total)
  local rank, count, listed = 1, 0, false
  for name, books in pairs(veafCampaignEconomy.pilots) do
    if name ~= veafCampaignEconomy.TEAM then
      count = count + 1
      listed = listed or name == player
      if (books.total or 0) > total then
        rank = rank + 1
      end
    end
  end
  return rank, listed and count or count + 1
end

--- What "My earnings" tells a pilot (FEAT-CAMPAIGN-PILOT-EARNINGS-MENU 01): his gains since the last session summary,
--- by reason; what his aircraft holds until it lands; his campaign total and rank; his score; and the team's gains.
--- "This session" is the period of the `CREDITS SUMMARY`: it is written only once nobody is left in a slot, so it
--- never restarts under a pilot who is flying, and the message says so.
--- @param player string the pilot's name
--- @param unitName string|nil his unit, whose held credits are his
--- @return string
function veafCampaignEconomy.earningsText(player, unitName)
  local books = veafCampaignEconomy.pilots[player]
  local stats = books and books.stats or {}
  local sessionGain = veafCampaignEconomy.sessionGains and veafCampaignEconomy.sessionGains[player] or 0
  local held = unitName and veafCampaignEconomy.held[unitName]
  local heldAmount = held and held.player == player and held.amount or 0
  local scored = false
  for _, stat in ipairs(veafCampaignEconomy.EARNINGS_STATS) do
    scored = scored or (stats[stat[1]] or 0) > 0
  end
  if sessionGain == 0 and heldAmount == 0 and (books and books.total or 0) == 0 and not scored then
    return veaf.t("campaign.earnings.nothing", player)
  end
  local lines = { veaf.t("campaign.earnings.header", player), veaf.t("campaign.earnings.session", sessionGain) }
  local byLabel, labels = {}, {}
  local reasons = veafCampaignEconomy.sessionReasons and veafCampaignEconomy.sessionReasons[player] or {}
  for reason, amount in pairs(reasons) do
    local label = veaf.t("campaign.earnings.reason." .. (veafCampaignEconomy.EARNINGS_REASON[reason] or "other"))
    if not byLabel[label] then
      table.insert(labels, label)
    end
    byLabel[label] = (byLabel[label] or 0) + amount
  end
  table.sort(labels, function(a, b)
    if byLabel[a] ~= byLabel[b] then
      return byLabel[a] > byLabel[b]
    end
    return a < b
  end)
  for _, label in ipairs(labels) do
    table.insert(lines, veaf.t("campaign.earnings.reason_line", label, byLabel[label]))
  end
  if heldAmount > 0 then
    table.insert(lines, veaf.t("campaign.earnings.held", heldAmount))
  else
    table.insert(lines, veaf.t("campaign.earnings.held_none"))
  end
  local total = books and books.total or 0
  table.insert(lines, veaf.t("campaign.earnings.campaign", total, rankOf(player, total)))
  local score = {}
  for _, stat in ipairs(veafCampaignEconomy.EARNINGS_STATS) do
    local value = stats[stat[1]] or 0
    if value > 0 then
      table.insert(score, string.format("%s %d", veaf.t("campaign.earnings.stat." .. stat[2]), value))
    end
  end
  if #score > 0 then
    table.insert(lines, veaf.t("campaign.earnings.score", table.concat(score, ", ")))
  end
  local team = veafCampaignEconomy.sessionGains and veafCampaignEconomy.sessionGains[veafCampaignEconomy.TEAM] or 0
  table.insert(lines, veaf.t("campaign.earnings.team", team))
  return table.concat(lines, "\n")
end

--- Radio command "My earnings": the caller's own figures, to him alone.
--- @param parameters table|string the caller's unit name, as `USAGE_ForGroup` passes it
function veafCampaignEconomy.reportEarnings(parameters)
  local unitName = type(parameters) == "table" and parameters[#parameters] or parameters
  local unit = type(unitName) == "string" and Unit.getByName(unitName)
  if not unit then
    return
  end
  local ok, player = pcall(unit.getPlayerName, unit)
  if not (ok and player) then
    return
  end
  veaf.outTextForUnit(unitName, veafCampaignEconomy.earningsText(player, unitName), 30)
end

-------------------------------------------------------------------------------------------------------------------------------------------------------------
-- Task board (ticket 07)
-------------------------------------------------------------------------------------------------------------------------------------------------------------

--- What a task of that kind is worth.
function veafCampaignEconomy.reward(kind)
  local rewards = veafCampaign.setting("tasks", "rewards") or {}
  return rewards[kind] or veafCampaignEconomy.REWARDS[kind]
end

--- Whether a task is posted on a zone; a convoy's task is on the convoy, whatever zone it drives to.
local function zonePosted(zoneName)
  for _, task in ipairs(veafCampaignEconomy.tasks) do
    if task.zone == zoneName and not task.convoy then
      return true
    end
  end
  return false
end

local function kindPosted(kind)
  for _, task in ipairs(veafCampaignEconomy.tasks) do
    if task.kind == kind then
      return true
    end
  end
  return false
end

--- A task's title, as the F10 mark, the menu and the announcements give it: a free task's text, else its zone.
--- @param task table
--- @param zoneLabel string|nil how the zone is named, `veafCampaign.zoneLabel` by default
--- @return string
local function taskTitle(task, zoneLabel)
  if task.kind == "free" then
    return veaf.t("campaign.task.free", task.text or "-", task.reward)
  end
  return veaf.t("campaign.task." .. task.kind, zoneLabel or task.zone and veafCampaign.zoneLabel(task.zone) or "-", task.reward)
end

--- The first living unit of a group, or nil when the group is gone or has no unit left.
local function livingUnit(groupName)
  local group = groupName and Group.getByName(groupName)
  if not (group and group:isExist()) then
    return nil
  end
  for _, unit in ipairs(group:getUnits() or {}) do
    if unit and unit:isExist() and (unit:getLife() or 0) > 0 then
      return unit
    end
  end
  return nil
end

--- The unit a task follows: its convoy's or its group's first living one; nil for a task with neither.
local function taskUnit(task)
  if task.convoy then
    return veafCampaign.convoyUnits(task.convoy)[1]
  end
  return livingUnit(task.group)
end

--- Where a task's mark stands: its zone's centre, its convoy's or group's first living unit, or its point; nil for a task
--- with none (air superiority).
--- @param task table
--- @return table|nil vec3
local function taskPoint(task)
  if task.convoy then
    local unit = taskUnit(task)
    return unit and unit:getPoint() or nil
  end
  if task.kind == "free" then
    local unit = livingUnit(task.group)
    if unit then
      return unit:getPoint()
    end
    return task.point and { x = task.point.x, y = 0, z = task.point.z } or nil
  end
  local zone = task.zone and veafCampaign.zones[task.zone]
  return zone and zone:getCenter() or nil
end

--- Put a task's mark on the F10 map of the players' side, where `taskPoint` says; none when it has no place.
--- @param task table
local function placeMark(task)
  local point = taskPoint(task)
  if not point then
    return
  end
  task.markId = veaf.getUniqueIdentifier()
  task.markedAt = { x = point.x, z = point.z }
  trigger.action.markToCoalition(task.markId, taskTitle(task), point, playerCoalition(), true)
end

--- The tasks the situation offers now, in the order they are posted: attack the weakest enemy zone on
--- the front, capture a neutral zone we border, resupply our most damaged zone, then air superiority.
--- Targets already posted are left out.
function veafCampaignEconomy.candidateTasks()
  local own = veafCampaign.playerSide()
  local candidates = {}
  -- the enemy's bombers out come first: they will not wait (ticket 17)
  local raid = veafCampaignOps and veafCampaignOps.raidUnderway and veafCampaignOps.raidUnderway(veafCampaign.enemyOf(own))
  if raid and not kindPosted("intercept") then
    table.insert(candidates, { kind = "intercept", zone = raid.target, raid = raid })
  end
  local attack = veafCampaign.attackTarget(own, true)
  if attack and not zonePosted(attack.name) then
    table.insert(candidates, { kind = "attack", zone = attack.name })
  end
  local capture = nil
  for _, zone in ipairs(veafCampaign.zoneList) do
    if not capture and zone.placed and zone.entry.owner == "neutral" and not zonePosted(zone.name) then
      for _, neighbour in ipairs(veafCampaign.neighbours(zone.name)) do
        if neighbour.entry.owner == own then
          capture = zone
          break
        end
      end
    end
  end
  if capture then
    table.insert(candidates, { kind = "capture", zone = capture.name })
  end
  local worst = veafCampaign.repairTarget(own, function(zone)
    return zonePosted(zone.name)
  end)
  if worst then
    table.insert(candidates, { kind = "resupply", zone = worst.name })
  end
  if not kindPosted("air") then
    table.insert(candidates, { kind = "air" })
  end
  return candidates
end

--- Post a task: on the board, on the map for the side, and told to it.
--- A game master's task keeps the reward he set (FEAT-CAMPAIGN-SITAC-GAME-MASTER 01).
function veafCampaignEconomy.post(task)
  task.reward = task.reward or veafCampaignEconomy.reward(task.kind)
  task.kills = 0
  veafCampaignEconomy.lastTaskId = veafCampaignEconomy.lastTaskId + 1
  task.id = veafCampaignEconomy.lastTaskId
  placeMark(task)
  table.insert(veafCampaignEconomy.tasks, task)
  veafCampaignEconomy.counters.posted = veafCampaignEconomy.counters.posted + 1
  local side = veafCampaign.playerSide()
  veafCampaign.announce(side, side, veaf.t("campaign.task.posted", taskTitle(task, task.zone and veafCampaign.zoneTitle(task.zone))))
end

--- Fill the board's empty places. A game master's task and a convoy's take none: the board fills them around them.
function veafCampaignEconomy.refreshTasks()
  for _, candidate in ipairs(veafCampaignEconomy.candidateTasks()) do
    local automatic = 0
    for _, task in ipairs(veafCampaignEconomy.tasks) do
      if task.by ~= "gm" and not task.convoy then
        automatic = automatic + 1
      end
    end
    -- an interception does not wait for a place: the bombers are out now (ticket 17)
    if candidate.kind == "intercept" or automatic < veafCampaign.setting("tasks", "count") then
      veafCampaignEconomy.post(candidate)
    end
  end
end

--- Whether a task is done, lost, given up, or still open: "done", "failed", "withdrawn" or nil.
function veafCampaignEconomy.taskState(task)
  if task.convoy then
    return veafCampaignEvents.taskState(task)
  end
  local own = veafCampaign.playerSide()
  local zone = task.zone and veafCampaign.zones[task.zone]
  if task.kind == "air" then
    return task.kills >= veafCampaign.setting("tasks", "air_kills") and "done" or nil
  elseif task.kind == "intercept" then
    if not task.raid.done then
      return nil
    end
    return task.raid.outcome == "destroyed" and "done" or "withdrawn"
  elseif task.kind == "attack" then
    return zone.entry.owner ~= veafCampaign.enemyOf(own) and "done" or nil
  elseif task.kind == "capture" then
    return (zone.entry.owner == own and "done") or (zone.entry.owner ~= "neutral" and "withdrawn") or nil
  elseif task.kind == "resupply" then
    return (zone.entry.owner ~= own and "withdrawn") or (not zone:isRepairable() and "done") or nil
  elseif task.kind == "defend" then
    return veafCampaignEconomy.defendState(task, zone)
  elseif task.kind == "free" then
    -- a point, or a group the mission cannot judge, waits for the game master to close it
    return task.group and not task.friendly and not livingUnit(task.group) and "done" or nil
  end
  return nil
end

--- A `defend` task (FEAT-CAMPAIGN-SITAC-GAME-MASTER 02): withdrawn when the zone falls; done when its time runs out
--- with the zone still ours, or, with no time, once an enemy assault convoy that headed for the zone is no longer on
--- the road (destroyed or turned back).
--- @param task table
--- @param zone table
--- @return string|nil "done", "withdrawn" or nil
function veafCampaignEconomy.defendState(task, zone)
  local own = veafCampaign.playerSide()
  if zone.entry.owner ~= own then
    return "withdrawn"
  end
  if task.ends then
    return timer.getTime() >= task.ends and "done" or nil
  end
  local enemy = veafCampaign.enemyOf(own)
  for _, record in ipairs(veafCampaign.convoys) do
    if record.side == enemy and record.to == task.zone and not record.ended and record.kind ~= "supply" then
      task.threatened = true
      return nil
    end
  end
  return task.threatened and "done" or nil
end

--- Close what is done or given up: reward, mark removed, told.
function veafCampaignEconomy.checkTasks()
  local open = {}
  for _, task in ipairs(veafCampaignEconomy.tasks) do
    local state = veafCampaignEconomy.taskState(task)
    if state then
      if task.markId then
        trigger.action.removeMark(task.markId)
      end
      local title = taskTitle(task)
      if state == "done" then
        veafCampaignEconomy.counters.completed = veafCampaignEconomy.counters.completed + 1
        veafCampaignEconomy.earn(task.reward, "campaign.credits.task", title)
      elseif state == "failed" then
        veafCampaignEconomy.lose(veafCampaign.setting("events", "support_penalty"), "convoy lost", "campaign.credits.task_failed", title)
      else
        veafCampaign.announce(veafCampaign.playerSide(), veafCampaign.playerSide(), veaf.t("campaign.task.withdrawn", title))
      end
    else
      veafCampaignEconomy.followTaskMark(task)
      table.insert(open, task)
    end
  end
  veafCampaignEconomy.tasks = open
end

--- Metres a free task's group goes before its mark is put again where it is: DCS cannot move a mark.
veafCampaignEconomy.MARK_FOLLOW_METRES = 1000

--- Move a group's or a convoy's task's mark to where it is now, once it went far enough (FEAT-CAMPAIGN-SITAC-GAME-MASTER 03).
--- @param task table
function veafCampaignEconomy.followTaskMark(task)
  if not task.markedAt then
    return
  end
  local unit = taskUnit(task)
  if not unit then
    return
  end
  local point = unit:getPoint()
  local dx, dz = point.x - task.markedAt.x, point.z - task.markedAt.z
  if math.sqrt(dx * dx + dz * dz) < veafCampaignEconomy.MARK_FOLLOW_METRES then
    return
  end
  trigger.action.removeMark(task.markId)
  placeMark(task)
end

--- The sitac's ranking (FIX-CAMPAIGN-THIRD-SERVER-FLIGHT 03): each pilot's figures by Foothold's names, `Points` the
--- credits he earned. The team, which earns what nobody flew for (a capture, a task), is no pilot and is left out.
--- @return table by player name
function veafCampaignEconomy.sitacStats()
  local ranking = {}
  for name, books in pairs(veafCampaignEconomy.pilots) do
    if name ~= veafCampaignEconomy.TEAM then
      local entry = { Points = books.total or 0 }
      for stat, value in pairs(books.stats or {}) do
        entry[stat] = value
      end
      ranking[name] = entry
    end
  end
  return ranking
end

--- The sitac's task board (FIX-CAMPAIGN-THIRD-SERVER-FLIGHT 05), in Foothold's `missions` shape: each open task's
--- title as the F10 menu gives it, an air task's progress as its description, and its kind, zone and reward.
--- @return table a list
function veafCampaignEconomy.sitacTasks()
  local missions = {}
  for _, task in ipairs(veafCampaignEconomy.tasks) do
    local description = ""
    if task.kind == "air" then
      description = string.format("%d/%d", task.kills or 0, veafCampaign.setting("tasks", "air_kills"))
    end
    -- a free task's place is its target, the group where it is now or the point (FEAT-CAMPAIGN-SITAC-GAME-MASTER 04); a
    -- convoy's task is where the convoy is
    local target = nil
    if task.kind == "free" or task.convoy then
      local point = taskPoint(task)
      target = point and veafCampaign.latLonPair(point) or nil
    end
    table.insert(missions, {
      id = task.id,
      title = taskTitle(task, task.zone and veafCampaign.zoneTitle(task.zone)),
      description = description,
      isRunning = true,
      isEscortMission = false,
      kind = task.kind,
      zone = task.zone,
      reward = task.reward,
      by = task.by,
      text = task.text,
      target = target,
      ends = task.ends,
    })
  end
  return missions
end

--- What the side knows of an enemy convoy it was told of: the reminder's line and, while the convoy is detected (a low
--- pass, or a radar that sees one of its vehicles now), its living vehicles, where its first one is, and the minutes left
--- of a low pass.
--- @param record table the convoy's record
--- @return string
local function convoyText(record)
  local text = veafCampaign.convoyLine(record)
  local vehicles = veafCampaign.convoyUnits(record)
  local flownOver = veafCampaign.isDetected(record)
  local detected = flownOver
  local types = {}
  for _, vehicle in ipairs(vehicles) do
    table.insert(types, vehicle:getTypeName())
    detected = detected or veafCampaign.radarDetectedNames()[vehicle:getName()] == true
  end
  if not detected or #vehicles == 0 then
    return text
  end
  local counts = {}
  for _, line in ipairs(veafCampaign.compositionOf(types)) do
    table.insert(counts, string.format("%s x%d", line.type, line.count))
  end
  local point = vehicles[1]:getPoint()
  local lat, lon = coord.LOtoLL(point)
  local place = "MGRS " .. veaf.toStringMGRS(coord.LLtoMGRS(lat, lon), 3)
  local bullseye = veaf.getBullseye(veafCampaign.playerSide())
  if bullseye then
    local from = veaf.makeVec3(bullseye, 0)
    local bearing = veaf.round(math.deg(veaf.getDir(veaf.vecSub(point, from), from)), 0)
    local distance = veaf.get2DDist(point, from)
    place = veaf.t("campaign.convoy_bullseye", bearing, veaf.round(distance / 1000, 0), veaf.round(veaf.metersToNM(distance), 0)) .. place
  end
  text = text .. "\n  " .. table.concat(counts, ", ") .. veaf.t("campaign.convoy_position", place)
  if flownOver then
    text = text .. veaf.t("campaign.convoy_time_left", math.ceil((record.detectedUntil - timer.getTime()) / 60))
  end
  return text
end

--- Radio command: the board, then the enemy convoys the side was told of, which are no tasks
--- (FEAT-CAMPAIGN-CONVOY-OVERFLIGHT 03).
function veafCampaignEconomy.reportTasks()
  local lines = { veaf.t("campaign.task.header") }
  for _, task in ipairs(veafCampaignEconomy.tasks) do
    local line = "- " .. taskTitle(task)
    if task.kind == "air" then
      line = line .. string.format(" (%d/%d)", task.kills, veafCampaign.setting("tasks", "air_kills"))
    end
    table.insert(lines, line)
  end
  local convoys = {}
  for _, record in ipairs(veafCampaign.convoys) do
    if veafCampaign.convoyKnownTo(record, veafCampaign.playerSide()) then
      table.insert(convoys, convoyText(record))
    end
  end
  if #convoys > 0 then
    table.insert(lines, "\n" .. veafCampaign.convoysHeading() .. table.concat(convoys))
  end
  trigger.action.outTextForCoalition(playerCoalition(), table.concat(lines, "\n"), 30)
end

-------------------------------------------------------------------------------------------------------------------------------------------------------------
-- The game master's tasks: the `_task` marker command (FEAT-CAMPAIGN-SITAC-GAME-MASTER 01 to 03)
-------------------------------------------------------------------------------------------------------------------------------------------------------------

--- The marker command's keyword.
veafCampaignEconomy.TaskKeyphrase = "_task"

--- How far from the marker `nearest` looks for a group, in metres.
veafCampaignEconomy.NEAREST_GROUP_METRES = 10000

--- Which zones a kind takes: the enemy's, a neutral one, or ours.
local TASK_ZONES = { attack = "enemy", capture = "neutral", resupply = "own", defend = "own" }

--- The kinds a game master posts.
local TASK_KINDS = { attack = true, capture = true, resupply = true, air = true, intercept = true, defend = true, free = true }

--- The zone a name gives (its name, its label or its title, any case), or nil. A name wins over a label: two zones may
--- share a label, or one bear the name of another.
local function zoneNamed(name)
  local wanted = name:lower()
  local byLabel = nil
  for _, zone in ipairs(veafCampaign.zoneList) do
    -- a zone left out of the mission has no place (`getCenter` has no x)
    if zone.placed then
      if zone.name:lower() == wanted then
        return zone
      end
      if veafCampaign.zoneLabel(zone.name):lower() == wanted or veafCampaign.zoneTitle(zone.name):lower() == wanted then
        byLabel = byLabel or zone
      end
    end
  end
  return byLabel
end

--- The zone whose centre is nearest a point, or nil.
local function zoneNearest(point)
  local best, bestDistance = nil, nil
  for _, zone in ipairs(veafCampaign.zoneList) do
    if zone.placed then
      local center = zone:getCenter()
      local dx, dz = center.x - point.x, center.z - point.z
      local distance = dx * dx + dz * dz
      if not bestDistance or distance < bestDistance then
        best, bestDistance = zone, distance
      end
    end
  end
  return best
end

--- The ground group nearest a point within `NEAREST_GROUP_METRES`, of either side, or nil.
local function groupNearest(point)
  local best, bestDistance = nil, veafCampaignEconomy.NEAREST_GROUP_METRES ^ 2
  for _, side in ipairs({ coalition.side.RED, coalition.side.BLUE }) do
    for _, group in ipairs(coalition.getGroups(side, Group.Category.GROUND) or {}) do
      local unit = livingUnit(group:getName())
      if unit then
        local p = unit:getPoint()
        local dx, dz = p.x - point.x, p.z - point.z
        if dx * dx + dz * dz < bestDistance then
          best, bestDistance = group:getName(), dx * dx + dz * dz
        end
      end
    end
  end
  return best
end

--- The `_task` text read: its verb and options. Options come after commas, a word then a value (`zone Senaki`,
--- `reward 500`, `minutes 30`, `group Red convoy`, `id 3`) or a word alone (`nearest`, `paid`, `cancel`); `text`
--- takes the rest of the marker, commas included, so it comes last.
--- @param text string
--- @return string|nil the verb
--- @return table the options
local function parseTask(text)
  local _, keywordEnd = text:lower():find("^%s*" .. veafCampaignEconomy.TaskKeyphrase)
  local body = keywordEnd and text:sub(keywordEnd + 1) or ""
  local options = {}
  local before, free = body:match("^(.-),%s*[Tt][Ee][Xx][Tt]%s+(.+)$")
  if before then
    options.text = free:match("^(.-)%s*$")
    body = before
  end
  local verb = nil
  for part in (body .. ","):gmatch("([^,]*),") do
    part = part:match("^%s*(.-)%s*$")
    if part ~= "" then
      if not verb then
        verb = part:lower()
      else
        local key, value = part:match("^(%S+)%s+(.+)$")
        if key then
          options[key:lower()] = value
        else
          options[part:lower()] = true
        end
      end
    end
  end
  return verb, options
end

--- The open task of that id, and its place on the board.
local function taskById(id)
  for index, task in ipairs(veafCampaignEconomy.tasks) do
    if task.id == id then
      return task, index
    end
  end
  return nil, nil
end

--- Close a task by hand: paid to the side, or cancelled; its mark goes, and the side is told.
--- @param id number
--- @param paid boolean
--- @return boolean whether the task was found
function veafCampaignEconomy.closeTask(id, paid)
  local task, index = taskById(id)
  if not task then
    return false
  end
  table.remove(veafCampaignEconomy.tasks, index)
  if task.markId then
    trigger.action.removeMark(task.markId)
  end
  local title = taskTitle(task)
  if paid then
    veafCampaignEconomy.counters.completed = veafCampaignEconomy.counters.completed + 1
    veafCampaignEconomy.earn(task.reward, "campaign.credits.task", title)
  else
    local side = veafCampaign.playerSide()
    veafCampaign.announce(side, side, veaf.t("campaign.task.cancelled", title))
  end
  return true
end

--- The task a `_task <kind>` describes, or nil and why not.
local function taskFrom(kind, options, point)
  local own = veafCampaign.playerSide()
  local task = { kind = kind, by = "gm" }
  -- a word that takes a value, given alone, is read as `true`
  for _, key in ipairs({ "zone", "group", "text", "reward", "minutes" }) do
    if options[key] == true then
      return nil, veaf.t("campaign.gm_task.bad_value", key, "")
    end
  end
  if options.reward then
    task.reward = tonumber(options.reward)
    if not task.reward or task.reward < 0 then
      return nil, veaf.t("campaign.gm_task.bad_value", "reward", tostring(options.reward))
    end
    task.reward = math.floor(task.reward)
  end
  if kind == "free" then
    if not options.text then
      return nil, veaf.t("campaign.gm_task.no_text")
    end
    task.text = options.text
    if options.group then
      task.group = options.group
    elseif options.nearest then
      task.group = groupNearest(point)
    else
      task.point = { x = point.x, z = point.z }
    end
    if (options.group or options.nearest) and not (task.group and livingUnit(task.group)) then
      return nil, veaf.t("campaign.gm_task.no_group", tostring(options.group or "nearest"))
    end
    -- the loss of one of the side's own groups (an escort) is no success: the game master closes that task
    local group = task.group and Group.getByName(task.group)
    task.friendly = group and group:getCoalition() == playerCoalition() or nil
    return task
  end
  if kind == "air" then
    return task
  end
  if kind == "intercept" then
    local raid = veafCampaignOps and veafCampaignOps.raidUnderway and veafCampaignOps.raidUnderway(veafCampaign.enemyOf(own))
    if not raid then
      return nil, veaf.t("campaign.gm_task.no_raid")
    end
    task.zone, task.raid = raid.target, raid
    return task
  end
  local zone = options.zone and zoneNamed(options.zone) or (not options.zone and zoneNearest(point))
  if not zone then
    return nil, veaf.t("campaign.gm_task.no_zone", tostring(options.zone))
  end
  local wanted = TASK_ZONES[kind]
  local owner = zone.entry.owner
  local suits = (wanted == "enemy" and owner == veafCampaign.enemyOf(own))
    or (wanted == "neutral" and owner == "neutral")
    or (wanted == "own" and owner == own)
  if not suits then
    return nil, veaf.t("campaign.gm_task.zone_refused", kind, veafCampaign.zoneTitle(zone.name))
  end
  task.zone = zone.name
  if kind == "defend" and options.minutes then
    local minutes = tonumber(options.minutes)
    if not minutes or minutes <= 0 then
      return nil, veaf.t("campaign.gm_task.bad_value", "minutes", tostring(options.minutes))
    end
    task.ends = timer.getTime() + minutes * 60
  end
  return task
end

--- The board with each task's id, as `_task list` gives it.
local function listTasks()
  local lines = { veaf.t("campaign.task.header") }
  for _, task in ipairs(veafCampaignEconomy.tasks) do
    local line = string.format("#%d %s", task.id or 0, taskTitle(task))
    if task.by == "gm" then
      line = line .. " (GM)"
    end
    table.insert(lines, line)
  end
  return table.concat(lines, "\n")
end

--- Run a `_task` marker command for the players' side: post a task (`_task <kind>`), list the board (`_task list`),
--- close one (`_task close, id <n>, paid|cancel`). The game master's level is the marker handler's, not checked here.
--- @param text string the marker's text
--- @param point table vec3 where the marker stands
--- @return boolean whether it was done
--- @return string what to tell the game master
function veafCampaignEconomy.taskCommand(text, point)
  local verb, options = parseTask(text)
  if verb == "list" then
    return true, listTasks()
  elseif verb == "close" then
    local id = tonumber(options.id)
    if not id or not (options.paid or options.cancel) then
      return false, veaf.t("campaign.gm_task.help")
    end
    if not veafCampaignEconomy.closeTask(id, options.paid == true) then
      return false, veaf.t("campaign.gm_task.no_task", id)
    end
    return true, veaf.t(options.paid and "campaign.gm_task.closed_paid" or "campaign.gm_task.closed_cancelled", id)
  elseif not (verb and TASK_KINDS[verb]) then
    return false, veaf.t("campaign.gm_task.help")
  end
  if veafCampaign.over then
    return false, veaf.t("campaign.gm_task.over")
  end
  local task, why = taskFrom(verb, options, point)
  if not task then
    return false, why
  end
  veafCampaignEconomy.post(task)
  return true, veaf.t("campaign.gm_task.posted", task.id, taskTitle(task))
end

--- The marker handler of `_task`, at the admin's level: runs the command, tells its author, logs it.
function veafCampaignEconomy.onTaskMarker(pos, event)
  local text = event and event.text
  if type(text) ~= "string" or not text:lower():match("^%s*" .. veafCampaignEconomy.TaskKeyphrase .. "%f[^%w_]") then
    return false
  end
  local ok, message = veafCampaignEconomy.taskCommand(text, pos)
  logger():info("[%s] by [%s]: %s", text, tostring(event.author), ok and "done" or message)
  -- the website hears a refusal too: this handler answers "handled" either way
  veafCommands.answerDelegated(event, ok, message)
  veaf.reportToPilot(message, 20, veaf.getRequesterCoalition(event))
  return true
end

-------------------------------------------------------------------------------------------------------------------------------------------------------------
-- The website's actions (FEAT-CAMPAIGN-SITAC-GAME-MASTER 06): what a user of the campaign map does in the mission,
-- through the functions a pilot reaches in game. DCSServerBot's campaign plugin checks the user's role and rate,
-- computes his level, and hands the request over in the mission environment.
-------------------------------------------------------------------------------------------------------------------------------------------------------------

--- The shop for the website's campaign panel: each item with its title, price and the targets it applies to now (zones,
--- or tankers), the zone upgrades with the players' zones that take them, and the assault orders. An escort is left
--- out: it covers the buyer's own group, and a website user has none.
--- @return table `{ items, upgrades, upgrade_zones, assaults }`
function veafCampaignEconomy.sitacShop()
  local items = {}
  for _, item in ipairs(veafCampaignEconomy.ITEMS) do
    if item.id ~= "escort" then
      local entry = { id = item.id, title = veaf.t("campaign.shop.item." .. item.id), price = veafCampaignEconomy.price(item.id) }
      if item.zones then
        entry.targets = {}
        for _, zone in ipairs(veafCampaign.zoneList) do
          if zone.placed and zoneSuits(item.zones, zone) then
            table.insert(entry.targets, { name = zone.name, title = veafCampaign.zoneTitle(zone.name) })
          end
        end
      elseif item.id == "tanker" then
        entry.targets = {}
        for _, name in ipairs(veafCampaignEconomy.tankers()) do
          table.insert(entry.targets, { name = name, title = veafCampaignEconomy.tankerTitle(name) })
        end
      end
      table.insert(items, entry)
    end
  end
  local upgrades = {}
  for _, upgrade in ipairs(veafCampaignEconomy.availableUpgrades()) do
    local price = veafCampaignEconomy.upgradePrice(upgrade.id)
    if price then
      table.insert(upgrades, { id = upgrade.id, title = veaf.t("campaign.shop.upgrade." .. upgrade.id), price = price })
    end
  end
  local upgradeZones = {}
  for _, zone in ipairs(veafCampaign.zoneList) do
    if zone.placed and zoneSuits("own", zone) then
      table.insert(upgradeZones, { name = zone.name, title = veafCampaign.zoneTitle(zone.name) })
    end
  end
  -- the assault order is blue's (`veafCampaign.orderAssault`)
  local assaults = nil
  if veafCampaign.playerSide() == "blue" and veafCampaign.orderAssault then
    assaults = { price = veafCampaignEconomy.price("assault"), orders = {} }
    for _, zone in ipairs(veafCampaign.zoneList) do
      if zone.placed and zone.entry.owner == "blue" then
        for _, neighbour in ipairs(veafCampaign.neighbours(zone.name)) do
          if neighbour.entry.owner ~= "blue" then
            table.insert(assaults.orders, { from = zone.name, to = neighbour.name })
          end
        end
      end
    end
  end
  return { items = items, upgrades = upgrades, upgrade_zones = upgradeZones, assaults = assaults }
end

--- The campaign menu's actions the website may run: the shop function each calls, which answers whether it was done and
--- why not, what the side is told the user buys, and the level it asks, as its radio menu entry does (a known pilot's
--- when the entry is open to every player).
local CAMPAIGN_ACTIONS = {
  buy = {
    run = function(request)
      return veafCampaignEconomy.buy({ request.item, request.target })
    end,
    label = function(request)
      return veaf.t("campaign.shop.item." .. tostring(request.item))
    end,
  },
  upgrade = {
    run = function(request)
      return veafCampaignEconomy.buyUpgrade({ request.upgrade, request.zone })
    end,
    label = function(request)
      return veaf.t("campaign.shop.upgrade." .. tostring(request.upgrade))
    end,
  },
  assault = {
    run = function(request)
      return veafCampaign.orderAssault({ request.from, request.to })
    end,
    label = function()
      return veaf.t("campaign.shop.item.assault")
    end,
    -- blue's order only (`veafCampaign.buildAssaultMenu`); open to every player where it is paid, a secured command (a
    -- senior pilot's) where it is free
    allowed = function(level)
      if veafCampaign.playerSide() ~= "blue" then
        return false
      end
      return veafCampaign.isPersistent() or level >= veafSecurity.LEVEL_SENIOR_PILOT
    end,
  },
}

--- What `websiteAction` runs, for a level of 0 at least (the base pilot: the shop and the open commands).
--- @return boolean ok
--- @return string|nil reason
--- @return string|nil message
local function runWebsiteAction(request, level, author)
  local side = playerCoalition()
  if request.kind == "marker" then
    return veafLive.runMarkerCommand(request, level, author, side)
  end
  local action = request.kind == "campaign" and CAMPAIGN_ACTIONS[request.action]
  if not action then
    return false, "bad_request", nil
  end
  if action.allowed and not action.allowed(level) then
    return false, "level", veaf.t("campaign.website.refused_level")
  end
  -- said before the purchase: the shop tells the side its outcome after it, as for a pilot's
  trigger.action.outTextForCoalition(side, veaf.t("campaign.website.action", author, action.label(request)), 15)
  local ok, done, told = pcall(action.run, request)
  if not ok then
    logger():error("website action [%s] raised: %s", tostring(request.action), tostring(done))
    return false, "error", nil
  end
  if done then
    return true, nil, nil
  end
  return false, "refused", told
end

--- Run an action a website user asked for, on behalf of the players' side, and answer the bot: a VEAF marker command at
--- a map point (`kind = "marker"`, `lat`, `lon`, `text`), through the marker handlers at the level the bot computed and
--- never above the admin's; or an action of the campaign menu (`kind = "campaign"`, `action` `buy` with `item` and
--- `target`, `upgrade` with `upgrade` and `zone`, `assault` with `from` and `to`), paid from the side's credits.
--- Logged with the user's name and role, told to the side as a pilot's action is, and answered to the bot
--- (`campaignActionResult`).
--- @param request table `{ id, user, role, level, kind, ... }`
--- @return table `{ id, ok, reason, message }`, reason one of "bad_request", "level", "policy", "unknown", "not_run",
--- "refused", "error"
function veafCampaignEconomy.websiteAction(request)
  request = type(request) == "table" and request or {}
  local level = math.min(tonumber(request.level) or -1, veafSecurity.LEVEL_ADMIN)
  local author = string.format("%s (site)", tostring(request.user or "?"))
  local described = request.kind == "marker" and tostring(request.text) or tostring(request.action)
  local ok, reason, message
  if veafCampaign.over then
    ok, reason, message = false, "refused", veaf.t("campaign.gm_task.over")
  elseif level < 0 then
    -- no level, or a negative one: acts on nothing, even a command open to all (the bot refuses a visitor first).
    -- Level 0 is the website's base pilot (FEAT-CAMPAIGN-SITAC-ACCESS): it runs what a player with no level runs in
    -- game, the shop and the open marker commands; each secured command checks its own level in `executeAs`.
    ok, reason, message = false, "level", veaf.t("campaign.website.refused_level")
  else
    ok, reason, message = runWebsiteAction(request, level, author)
  end
  logger():info(
    "website action [%s] by [%s] (%s, level %d): %s",
    described,
    tostring(request.user),
    tostring(request.role),
    level,
    ok and "done" or ("refused, " .. tostring(reason))
  )
  local result = { command = "campaignActionResult", id = request.id, ok = ok, reason = reason, message = message }
  veafCampaign.sendToBot(result)
  return result
end

-------------------------------------------------------------------------------------------------------------------------------------------------------------
-- Radio menu, loop, save, self-check
-------------------------------------------------------------------------------------------------------------------------------------------------------------

--- The players' side's menus under Campaign: Credits, My earnings, Shop, Tasks, Intel. The shop lists, under each
--- item, the zones it applies to now; it is rebuilt when a zone changes hands.
function veafCampaignEconomy.buildRadioMenu()
  if not (veafRadio and veafCampaign.rootPath) then
    return
  end
  local side = playerCoalition()
  if not veafCampaignEconomy.menuBuilt then
    veafCampaignEconomy.menuBuilt = true
    veafRadio.addCommandToSubmenu(
      veaf.t("menu.campaign.credits"),
      veafCampaign.rootPath,
      veafCampaignEconomy.reportCredits,
      nil,
      veafRadio.USAGE_ForAll
    )
    -- split per pilot: in a group of several player slots, a per-group command would carry the first pilot's unit
    -- name only, and every pilot of the group would read the first one's figures
    local earnings = veafRadio.addSubMenuPerPilot(veaf.t("menu.campaign.earnings"), veafCampaign.rootPath, nil, side)
    veafRadio.addCommandToSubmenu(
      veaf.t("menu.campaign.earnings_show"),
      earnings,
      veafCampaignEconomy.reportEarnings,
      nil,
      veafRadio.USAGE_ForGroup
    )
    veafRadio.addCommandToSubmenu(
      veaf.t("menu.campaign.tasks"),
      veafCampaign.rootPath,
      veafCampaignEconomy.reportTasks,
      nil,
      veafRadio.USAGE_ForAll
    )
    veafRadio.addCommandToSubmenu(
      veaf.t("menu.campaign.intel"),
      veafCampaign.rootPath,
      veafCampaignEconomy.reportIntel,
      nil,
      veafRadio.USAGE_ForAll
    )
    veafCampaignEconomy.shopPath = veafRadio.addSubMenu(veaf.t("menu.campaign.shop"), veafCampaign.rootPath, side)
  else
    veafRadio.clearSubmenu(veafCampaignEconomy.shopPath)
  end
  for _, item in ipairs(veafCampaignEconomy.ITEMS) do
    local title = veaf.t("menu.campaign.shop_item", veaf.t("campaign.shop.item." .. item.id), veafCampaignEconomy.price(item.id))
    if item.zones then
      local path = veafRadio.addSubMenu(title, veafCampaignEconomy.shopPath, side)
      for _, zone in ipairs(veafCampaign.zoneList) do
        if zone.placed and zoneSuits(item.zones, zone) then
          veafRadio.addCommandToSubmenu(
            veafCampaign.zoneTitle(zone.name),
            path,
            veafCampaignEconomy.buy,
            { item.id, zone.name },
            veafRadio.USAGE_ForAll
          )
        end
      end
    elseif item.id == "escort" then
      -- for the caller's own group: each player's menu carries it
      veafRadio.addCommandToSubmenu(title, veafCampaignEconomy.shopPath, veafCampaignEconomy.buyEscort, nil, veafRadio.USAGE_ForGroup)
    elseif item.id == "tanker" then
      for _, name in ipairs(veafCampaignEconomy.tankers()) do
        local tankerTitle = veaf.t("menu.campaign.shop_item", veafCampaignEconomy.tankerTitle(name), veafCampaignEconomy.price(item.id))
        veafRadio.addCommandToSubmenu(
          tankerTitle,
          veafCampaignEconomy.shopPath,
          veafCampaignEconomy.buy,
          { item.id, name },
          veafRadio.USAGE_ForAll
        )
      end
    else
      veafRadio.addCommandToSubmenu(title, veafCampaignEconomy.shopPath, veafCampaignEconomy.buy, { item.id }, veafRadio.USAGE_ForAll)
    end
  end
  veafCampaignEconomy.buildUpgradesMenu(side)
  veafRadio.refreshRadioMenu()
end

--- The shop's zone upgrades (FEAT-CAMPAIGN-SHOP-UPGRADES 01): Shop > Zone upgrades > one of the players' zones > the
--- upgrades of the campaign's era, each with its price. A zone full is listed all the same: the purchase says why not.
--- @param side number the players' DCS coalition
function veafCampaignEconomy.buildUpgradesMenu(side)
  local upgrades = {}
  for _, upgrade in ipairs(veafCampaignEconomy.availableUpgrades()) do
    local price = veafCampaignEconomy.upgradePrice(upgrade.id)
    if price then
      table.insert(upgrades, { id = upgrade.id, price = price })
    end
  end
  if #upgrades == 0 then
    return
  end
  local path = veafRadio.addSubMenu(veaf.t("menu.campaign.upgrades"), veafCampaignEconomy.shopPath, side)
  for _, zone in ipairs(veafCampaign.zoneList) do
    if zone.placed and zoneSuits("own", zone) then
      local zonePath = veafRadio.addSubMenu(veafCampaign.zoneTitle(zone.name), path, side)
      for _, upgrade in ipairs(upgrades) do
        veafRadio.addCommandToSubmenu(
          veaf.t("menu.campaign.shop_item", veaf.t("campaign.shop.upgrade." .. upgrade.id), upgrade.price),
          zonePath,
          veafCampaignEconomy.buyUpgrade,
          { upgrade.id, zone.name },
          veafRadio.USAGE_ForAll
        )
      end
    end
  end
end

--- A player takes a slot: a pilot of the players' side gets his books at once, so the sitac's ranking lists every pilot
--- who flew, with zero points if he earned nothing (FIX-CAMPAIGN-GROUND-KILLS-UNPAID 02). An enemy pilot is left out,
--- as the ranking leaves him out; a game master or a spectator has no unit, and no event comes here.
--- @param event table the S_EVENT_BIRTH or S_EVENT_PLAYER_ENTER_UNIT as veafEventHandler hands it over
function veafCampaignEconomy.onPlayerEnter(event)
  local unit, player = veafCampaign.playerUnitOf(event)
  if not player then
    return
  end
  local ok, side = pcall(unit.getCoalition, unit)
  if ok and side == playerCoalition() then
    booksOf(player)
  end
end

--- Whether a player sits in a slot of either side, the unit `leaving` aside.
--- @param leaving string|nil the name of a unit whose player is leaving it
local function anyPlayerBut(leaving)
  for _, side in ipairs({ coalition.side.BLUE, coalition.side.RED }) do
    local ok, players = pcall(coalition.getPlayers, side)
    for _, unit in ipairs(ok and type(players) == "table" and players or {}) do
      local named, name = false, nil
      if type(unit) == "table" and unit.getName then
        named, name = pcall(unit.getName, unit)
      end
      if not (named and leaving and name == leaving) then
        return true
      end
    end
  end
  return false
end

--- A player leaves his unit, by his will, his death or his departure: the last one closes the session's summary at
--- once (FIX-CAMPAIGN-GROUND-KILLS-UNPAID 03). DCS pauses the mission in the same second the last player quits the
--- server (measured 2026-11-21 on the Campagne server), and a paused mission runs no beat: the summary waiting for
--- the next beat was never written. The beat stays the fallback.
--- @param event table the S_EVENT_PLAYER_LEAVE_UNIT, S_EVENT_PILOT_DEAD, S_EVENT_EJECTION or S_EVENT_CRASH
function veafCampaignEconomy.onPlayerLeave(event)
  if veafCampaign.over or not (veafCampaignEconomy.sessionGains or veafCampaignEconomy.ledger) then
    return
  end
  local _, player = veafCampaign.playerUnitOf(event)
  local id = event and (event.type and event.type.id or event.id)
  -- a player leaving his unit may already have no name on it; a death or an ejection is a player's only when it says so
  if not player and id ~= world.event.S_EVENT_PLAYER_LEAVE_UNIT then
    return
  end
  if not anyPlayerBut(initiatorName(event)) then
    veafCampaignEconomy.summarizeSession("the last player left his slot")
  end
end

--- One beat, inside veafCampaign's loop.
function veafCampaignEconomy.beat(now)
  if veafCampaign.over then
    return
  end
  local playing = anyPlayer()
  if playing and not veafCampaignEconomy.ledger then
    veafCampaignEconomy.openLedger()
  elseif not playing and (veafCampaignEconomy.sessionGains or veafCampaignEconomy.ledger) then
    veafCampaignEconomy.summarizeSession("nobody left in a slot")
  end
  veafCampaignEconomy.checkOverflights()
  veafCampaignEconomy.followSpies()
  veafCampaignEconomy.checkTasks()
  if now >= (veafCampaignEconomy.nextTasks or 0) then
    veafCampaignEconomy.nextTasks = now + veafCampaign.setting("tasks", "refresh_seconds")
    veafCampaignEconomy.refreshTasks()
  end
end

--- The board as the save keeps it (FEAT-CAMPAIGN-SITAC-GAME-MASTER 01): each task but an interception and a convoy's,
--- whose raid and convoy do not outlive the mission; a `defend`'s end as seconds left; a group target's place now, for when the group
--- does not come back with the mission.
local function savedTasks()
  local now, saved = timer.getTime(), {}
  for _, task in ipairs(veafCampaignEconomy.tasks) do
    if task.kind ~= "intercept" and not task.convoy then
      local point = task.kind == "free" and taskPoint(task) or nil
      table.insert(saved, {
        id = task.id,
        kind = task.kind,
        zone = task.zone,
        reward = task.reward,
        kills = task.kills,
        by = task.by,
        text = task.text,
        group = task.group,
        friendly = task.friendly,
        point = point and { x = point.x, z = point.z } or nil,
        seconds_left = task.ends and math.max(0, math.floor(task.ends - now)) or nil,
      })
    end
  end
  return saved
end

--- Put back the board the save kept, marks included, without announcing it again.
local function loadTasks(saved)
  local now = timer.getTime()
  for _, entry in ipairs(saved) do
    if type(entry) == "table" and TASK_KINDS[entry.kind] and (entry.zone == nil or veafCampaign.zones[entry.zone]) then
      local task = {
        id = tonumber(entry.id),
        kind = entry.kind,
        zone = entry.zone,
        reward = tonumber(entry.reward) or veafCampaignEconomy.reward(entry.kind),
        kills = tonumber(entry.kills) or 0,
        by = entry.by,
        text = entry.text,
        group = entry.group,
        friendly = entry.friendly == true or nil,
        point = type(entry.point) == "table" and entry.point or nil,
        ends = tonumber(entry.seconds_left) and now + tonumber(entry.seconds_left) or nil,
        -- not `threatened`: the assault's convoy is not restored, and a defence read as held would be paid at once
      }
      -- a group the restarted mission has not (a convoy is spawned again under another name) leaves its last place:
      -- judged by the mission it would be "destroyed" and paid at once, so the game master closes it instead
      if task.group and not livingUnit(task.group) then
        task.group = nil
      end
      if not task.id then
        veafCampaignEconomy.lastTaskId = veafCampaignEconomy.lastTaskId + 1
        task.id = veafCampaignEconomy.lastTaskId
      end
      veafCampaignEconomy.lastTaskId = math.max(veafCampaignEconomy.lastTaskId, task.id)
      placeMark(task)
      table.insert(veafCampaignEconomy.tasks, task)
    end
  end
end

--- What the save keeps: the credits, the intelligence still valid, as seconds left, and the task board.
function veafCampaignEconomy.save()
  local now, revealed, detected = timer.getTime(), {}, {}
  for _, zone in ipairs(veafCampaign.zoneList) do
    if (zone.revealedUntil or 0) > now then
      revealed[zone.name] = math.floor(zone.revealedUntil - now)
    end
    if (zone.detectedUntil or 0) > now then
      detected[zone.name] = math.floor(zone.detectedUntil - now)
    end
  end
  return {
    credits = veafCampaignEconomy.credits,
    revealed = revealed,
    detected = detected,
    pilots = veafCampaignEconomy.pilots,
    tasks = savedTasks(),
  }
end

--- Take back what the save kept.
function veafCampaignEconomy.load(saved)
  if type(saved) ~= "table" then
    return
  end
  veafCampaignEconomy.credits = tonumber(saved.credits) or veafCampaignEconomy.credits
  if type(saved.pilots) == "table" then
    veafCampaignEconomy.pilots = saved.pilots
  end
  if type(saved.tasks) == "table" then
    loadTasks(saved.tasks)
  end
  for name, seconds in pairs(type(saved.revealed) == "table" and saved.revealed or {}) do
    local zone = veafCampaign.zones[name]
    if zone and tonumber(seconds) then
      zone.revealedUntil = timer.getTime() + tonumber(seconds)
    end
  end
  for name, seconds in pairs(type(saved.detected) == "table" and saved.detected or {}) do
    local zone = veafCampaign.zones[name]
    if zone and tonumber(seconds) then
      zone.detectedUntil = timer.getTime() + tonumber(seconds)
    end
  end
end

--- The self-check's lines.
function veafCampaignEconomy.selfCheck(verdict)
  local c = veafCampaignEconomy.counters
  return {
    verdict(true, "campaign.check.credits", veafCampaignEconomy.credits, c.purchases),
    -- an empty board is wrong once it has been drawn, not before the first beat draws it
    verdict(
      #veafCampaignEconomy.tasks > 0 or veafCampaignEconomy.nextTasks == nil,
      "campaign.check.tasks",
      #veafCampaignEconomy.tasks,
      c.posted,
      c.completed
    ),
    verdict(true, "campaign.check.intel", c.reveals, c.spies),
  }
end

--- Start credits, shop, tasks and intelligence. Called by veafCampaign.initialize.
function veafCampaignEconomy.initialize()
  logger():info("Initializing module")
  veafCampaignEconomy.credits = veafCampaign.setting("economy", "start_credits")
  veafCampaignEconomy.pilots, veafCampaignEconomy.sessionGains, veafCampaignEconomy.ledger = {}, nil, nil
  veafCampaignEconomy.sessionReasons = nil
  veafCampaignEconomy.tasks, veafCampaignEconomy.spies, veafCampaignEconomy.nextTasks = {}, {}, nil
  veafCampaignEconomy.lastTaskId, veafCampaignEconomy.lastPlaces = 0, {}
  veafCampaignEconomy.drones = {}
  veafCampaignEconomy.menuBuilt, veafCampaignEconomy.shopPath, veafCampaignEconomy.offers = false, nil, {}
  veafCampaignEconomy.counters = { purchases = 0, posted = 0, completed = 0, reveals = 0, spies = 0 }
  veafCampaignEconomy.load(veafCampaign.savedPart("economy"))
  veafCampaign.saveParts.economy = { save = veafCampaignEconomy.save }
  table.insert(veafCampaign.beatHooks, veafCampaignEconomy.beat)
  table.insert(veafCampaign.selfChecks, veafCampaignEconomy.selfCheck)
  veafCampaign.listen("captured", function(zone, side)
    if side == veafCampaign.playerSide() then
      veafCampaignEconomy.earn(veafCampaign.setting("economy", "capture"), "campaign.credits.capture", veafCampaign.zoneTitle(zone.name))
    end
    veafCampaignEconomy.buildRadioMenu()
  end)
  veafCampaign.listen("neutral", function()
    veafCampaignEconomy.buildRadioMenu()
  end)
  veafCampaign.listen("raid", function(raid)
    if raid.side ~= veafCampaign.playerSide() then
      veafCampaignEconomy.refreshTasks()
    end
  end)
  veafCampaign.listen("delivered", function(zone, side)
    if side == veafCampaign.playerSide() then
      veafCampaignEconomy.earn(veafCampaign.setting("economy", "delivery"), "campaign.credits.delivery", veafCampaign.zoneTitle(zone.name))
    end
  end)
  veafEventHandler.addCallback("veafCampaignEconomy.onKill", { "S_EVENT_KILL" }, veafCampaignEconomy.onKill)
  veafEventHandler.addCallback("veafCampaignEconomy.onMissionEnd", { "S_EVENT_MISSION_END" }, function()
    veafCampaignEconomy.summarizeSession("the mission ends")
  end)
  veafCampaignEconomy.held, veafCampaignEconomy.lostAtEjection = {}, {}
  veafEventHandler.addCallback(
    "veafCampaignEconomy.onPilotEvent",
    { "S_EVENT_LAND", "S_EVENT_EJECTION", "S_EVENT_PILOT_DEAD", "S_EVENT_CRASH", "S_EVENT_DEAD", "S_EVENT_PLAYER_LEAVE_UNIT" },
    veafCampaignEconomy.onPilotEvent
  )
  veafEventHandler.addCallback(
    "veafCampaignEconomy.onPlayerEnter",
    { "S_EVENT_BIRTH", "S_EVENT_PLAYER_ENTER_UNIT" },
    veafCampaignEconomy.onPlayerEnter
  )
  veafEventHandler.addCallback(
    "veafCampaignEconomy.onPlayerLeave",
    { "S_EVENT_PLAYER_LEAVE_UNIT", "S_EVENT_PILOT_DEAD", "S_EVENT_EJECTION", "S_EVENT_CRASH" },
    veafCampaignEconomy.onPlayerLeave
  )
  veafCampaignEconomy.watchRescues()
  veafCampaignEconomy.buildRadioMenu()
  -- once: a handler registered twice would run each `_task` twice
  local registered = false
  for _, entry in ipairs(veafCommands and veafCommands.commandHandlers or {}) do
    registered = registered or entry.fn == veafCampaignEconomy.onTaskMarker
  end
  if veafCommands and veafCommands.registerCommandHandler and not registered then
    veafCommands.registerCommandHandler(
      veafCampaignEconomy.onTaskMarker,
      veafCommands.PRIORITY_RADIO,
      "ADMIN",
      veafCampaignEconomy.TaskKeyphrase
    )
  end
  return true
end

veaf.loggers.get(veafCampaignEconomy.Id):info(veaf.loggers.get(veafCampaignEconomy.Id):getVersionInfo())
