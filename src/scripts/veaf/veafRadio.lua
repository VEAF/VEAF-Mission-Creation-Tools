------------------------------------------------------------------
-- VEAF radio menu script library for DCS World
-- By zip (2018)
--
-- Features:
-- ---------
-- * Manage the VEAF radio menus in the F10 - Other menu
--
-- See the documentation : https://veaf.github.io/documentation/
------------------------------------------------------------------

--- veafRadio Table.
veafRadio = {}

-------------------------------------------------------------------------------------------------------------------------------------------------------------
-- Global settings. Stores the script constants
-------------------------------------------------------------------------------------------------------------------------------------------------------------

--- Identifier. All output in DCS.log will start with this.
veafRadio.Id = "RADIO"

-- trace level, specific to this module
--veafRadio.LogLevel = "trace"

veaf.loggers.new(veafRadio.Id, veafRadio.LogLevel)

veafRadio.RadioMenuName = "menu.radio.root"

-- constants used to determine how the radio menu is set up
veafRadio.USAGE_ForAll = 0
veafRadio.USAGE_ForGroup = 1
veafRadio.USAGE_ForUnit = 2

-- DCS truncates an F10 submenu past this many items; menus over it are paginated
-- automatically at render time (ADR 0013), a "Next page" submenu taking one slot.
veafRadio.MENU_PAGE_SIZE = 10

-- The root menus in the order pilots use them, the same in every language (FEAT-RADIO-MENU-ORDER,
-- decided with David on 2026-11-10). Sorted by label, "ZONES DE COMBAT" came last in French and could
-- land on page 2 of an Open Training. A root entry this list does not name sorts after it, by label,
-- and the CAS menu comes last: it stays there all mission long, even with no CAS mission running.
veafRadio.ROOT_MENU_ORDER = {
  "menu.campaign.root",
  "menu.combatzone.root",
  "menu.weather.root",
  "menu.assets.root",
  "menu.combatmission.root",
  "menu.carrier.root",
  "menu.transportmission.root",
  "menu.spawn.root",
  "menu.skynet.root",
  "menu.move.root",
  "menu.namedpoints.root",
  "menu.missileguardian.root",
  "menu.opposition.root",
}
veafRadio.ROOT_MENU_LAST = "menu.casmission.root"
veafRadio.ROOT_RANK_UNLISTED = 100

-- A group id no player can hold. DCS gives the id of a removed menu entry to the next entry created,
-- and a player whose F10 screen still shows the removed entry fires that new one (measured 2026-10-09,
-- `f10-menu-entry-id-is-recycled`). An inert command added for this group right after each removal
-- takes the freed id instead, and nobody sees it (FIX-RADIO-MENU-ID-RECYCLING).
veafRadio.PARKING_GROUP_ID = 999999

-- delay for the actual refresh
veafRadio.refreshRadioMenu_DELAY = 1

--- Key phrase to look for in the mark text which triggers the command.
veafRadio.Keyphrase = "_radio"

--- number of seconds between beacons checks
veafRadio.BEACONS_SCHEDULE = 5

--- When DCSServerBot runs the server (`dcsbot.sendBotTable` exists), SRS messages go to its `srsgateway`
--- plugin, which hands them to the VEAF SRS gateway; DCS-SR-ExternalAudio.exe is not started.
--- Set to false to always start the exe, as before (a server whose bot has no `srsgateway` plugin).
veafRadio.SRS_VIA_DCSSERVERBOT = true

-------------------------------------------------------------------------------------------------------------------------------------------------------------
-- Do not change anything below unless you know what you are doing!
-------------------------------------------------------------------------------------------------------------------------------------------------------------
veafRadio.skipHelpMenus = true

--- Humans Units (associative array unitName => unit)
veafRadio.humanUnits = {}
veafRadio.humanGroups = {}

--- This structure contains all the radio menus
veafRadio.radioMenu = {}
-- The title is set in initialize(), not here: `veaf.config.language` is assigned after this file
-- loads, so resolving the key now would pin every server to French with no error to show for it.
veafRadio.radioMenu.title = nil
veafRadio.radioMenu.dcsRadioMenu = nil
veafRadio.radioMenu.subMenus = {}
veafRadio.radioMenu.commands = {}

--- Counts the size of the radio menu
veafRadio.radioMenuSize = {}

veafRadio.beacons = {}
-------------------------------------------------------------------------------------------------------------------------------------------------------------
-- Utility methods
-------------------------------------------------------------------------------------------------------------------------------------------------------------

-------------------------------------------------------------------------------------------------------------------------------------------------------------
-- Event handler functions.
-------------------------------------------------------------------------------------------------------------------------------------------------------------

function veafRadio.onBirthEvent(event)
  veaf.loggers.get(veafRadio.Id):trace("veafRadio.onBirthEvent(%s)", event)

  -- find the originator unit
  local unitName = event and event.initiator and event.initiator.unitName
  if not unitName and event and event.initiator and event.initiator.getName then
    -- dynamic slot units are DCS objects without mist table properties
    unitName = event.initiator:getName()
  end
  if not unitName then
    return
  end
  veaf.loggers.get(veafRadio.Id):trace("unitName=%s", unitName)
  local isHumanUnit = veaf.mist.isHumanUnit(unitName) or (event.type and event.type.id == world.event.S_EVENT_PLAYER_ENTER_UNIT)
  if isHumanUnit then -- it's a human unit
    veaf.loggers.get(veafRadio.Id):trace("veafRadio.humanUnits=%s", veafRadio.humanUnits)
    veaf.loggers.get(veafRadio.Id):trace("unitName %s is a human unit", unitName)
    if not veafRadio.humanUnits[unitName] then
      -- add the unit to the human units list and rebuild the radio menu
      veaf.loggers.get(veafRadio.Id):trace("Adding human unit %s", unitName)
      local groupId = event and event.initiator and event.initiator.unitGroupId
      if not groupId and event and event.initiator and event.initiator.getGroup then
        -- dynamic slot: get group ID via DCS API
        local grp = event.initiator:getGroup()
        if grp then
          groupId = grp:getID()
        end
      end
      -- VMR-023: both resolution paths can come back empty on a dynamic slot, and `groupId` then
      -- reaches `veafRadio.humanGroups[groupId] = {}` a few lines below — assigning at a nil index
      -- raises "table index is nil" and takes the birth handler down. Without a group there is no
      -- per-group radio menu to build anyway, so this unit is skipped rather than half-registered.
      if not groupId then
        veaf.loggers.get(veafRadio.Id):warn("no group id for human unit %s, skipping its radio menu", unitName)
        return
      end
      local callsign = event and event.initiator and event.initiator.unitPilotName
      if not callsign then
        callsign = event and event.initiator and event.initiator.unitCallsign
      end
      if not callsign and event and event.initiator and event.initiator.getPlayerName then
        -- dynamic slot: get player name via DCS API
        callsign = event.initiator:getPlayerName()
      end
      -- `units[callsign]` below cannot take a nil index.
      callsign = callsign or unitName
      -- The server hook's name is the player's; anything else may be the DCS callsign, and the menu
      -- asks DCS for the player's name when it renders (#1304).
      local hasPlayerName = event and event.initiator and event.initiator.unitPilotName ~= nil
      local unitObject = { name = unitName, spawned = true, groupId = groupId, callsign = callsign, hasPlayerName = hasPlayerName }
      veafRadio.humanUnits[unitName] = {}
      veafRadio.humanUnits[unitName].spawned = true
      veafRadio.humanUnits[unitName] = unitObject

      veaf.loggers.get(veafRadio.Id):trace("veafRadio.humanGroups=%s", veafRadio.humanGroups)
      if not veafRadio.humanGroups[groupId] then
        veafRadio.humanGroups[groupId] = {}
        veafRadio.humanGroups[groupId].callsigns = {}
        veafRadio.humanGroups[groupId].units = {}
      end
      -- The group's side, needed to keep a per-group command inside a coalition-scoped
      -- submenu from being attached for a group that cannot see it
      -- (FEAT-COMBATZONE-MENU-COALITION). Left nil when DCS gives us no coalition.
      -- The initiator veafEventHandler passes is a data table: its side is `unitCoalition`, and it has
      -- no `getCoalition`. Reading the method alone left every group's side nil, so every side guard
      -- let every group through (#1317).
      if not veafRadio.humanGroups[groupId].coalition then
        veafRadio.humanGroups[groupId].coalition = event.initiator.unitCoalition
          or (event.initiator.getCoalition and event.initiator:getCoalition())
      end

      table.insert(veafRadio.humanGroups[groupId].callsigns, callsign)
      veaf.loggers.get(veafRadio.Id):trace("veafRadio.humanGroups=%s", veafRadio.humanGroups)
      veafRadio.humanGroups[groupId].units[callsign] = unitObject

      -- sort callsigns for each group
      for _, groupData in pairs(veafRadio.humanGroups) do
        table.sort(groupData.callsigns)
      end

      -- refresh the radio menu
      veaf.loggers
        .get(veafRadio.Id)
        :debug("refreshRadioMenu() following event %s of human unit %s", event.type and event.type.name, unitName)
      veafRadio.refreshRadioMenu()
    end
  end
end

--- Forget a human unit whose pilot is gone, so that its group's commands bind to a pilot still there
--- (FEAT-BFR-V6-SUPPORT ticket 03). `spawned` was never reset and nothing handled a departure: when the
--- first pilot of a group left, the group's commands stayed bound to his unit and his wingmen's clicks went
--- nowhere. His return is a new birth, which registers him again.
--- @return boolean true when the unit was known
function veafRadio.forgetHumanUnit(unitName)
  local unitObject = unitName and veafRadio.humanUnits[unitName]
  if not unitObject then
    return false
  end
  veafRadio.humanUnits[unitName] = nil
  local groupData = veafRadio.humanGroups[unitObject.groupId]
  if groupData then
    for index = #groupData.callsigns, 1, -1 do
      local callsign = groupData.callsigns[index]
      if groupData.units[callsign] == unitObject then
        table.remove(groupData.callsigns, index)
        groupData.units[callsign] = nil
      end
    end
    if #groupData.callsigns == 0 then
      veafRadio.humanGroups[unitObject.groupId] = nil
    end
  end
  return true
end

--- A pilot left his unit: left the slot, died, crashed or ejected.
function veafRadio.onLeaveEvent(event)
  local unitName = veafEventHandler.unitNameFromEvent(event)
  -- An event about an older object of the same name says nothing of the pilot in that slot now: the aircraft a
  -- pilot ejected from crashes after he took the slot again, and its crash carries the slot's unit name.
  local current = unitName and Unit.getByName(unitName)
  local eventObject = event and event.dcsInitiator
  if current and eventObject and current.id_ and eventObject.id_ and current.id_ ~= eventObject.id_ then
    return
  end
  if veafRadio.forgetHumanUnit(unitName) then
    veaf.loggers.get(veafRadio.Id):debug("refreshRadioMenu() following event %s of human unit %s", event.type and event.type.name, unitName)
    veafRadio.refreshRadioMenu()
  end
end

function veafRadio.executeCommand(eventPos, eventText, eventCoalition, bypassSecurity)
  veaf.loggers.get(veafRadio.Id):trace(string.format("veafRadio.executeCommand(%s)", eventText))

  -- Check if marker has a text and the veafRadio.keyphrase keyphrase.
  if eventText ~= nil and eventText:lower():find(veafRadio.Keyphrase) then
    -- Analyse the mark point text and extract the keywords.
    local options = veafRadio.markTextAnalysis(eventText)

    if options then
      -- A typo aborts — see veaf.reportUnknownParameters. The event coalition is the requester's here.
      if veaf.reportUnknownParameters(options, veafRadio.Id, eventCoalition) then
        return false
      end
      veaf.loggers.get(veafRadio.Id):trace(string.format("options.path=%s", veaf.p(options.path)))
      -- Check options commands
      if options.transmit and options.message and options.frequencies and options.name then
        -- transmit a radio message via SRS
        veafRadio.transmitMessage(
          options.message,
          options.frequencies,
          options.modulations,
          options.name,
          eventCoalition,
          eventPos,
          options.quiet
        )
        return true
      elseif options.playmp3 and options.path and options.frequencies and options.name then
        -- play a MP3 file via SRS
        veafRadio.playToRadio(options.path, options.frequencies, options.modulations, options.name, eventCoalition, eventPos, options.quiet)
        return true
      end
    else
      -- None of the keywords matched.
      return false
    end
  end
  return false
end

-------------------------------------------------------------------------------------------------------------------------------------------------------------
-- Analyse the mark text and extract keywords.
-------------------------------------------------------------------------------------------------------------------------------------------------------------

--- The radio module's marker specification, read by `veaf.parseMarkerText`.
---
--- REFACTOR-MARKER-PARSER ticket 03, first migration. Two things ticket 01 pinned are reproduced
--- deliberately rather than tidied up on the way past:
---
---   * `valueWhenAbsent` stays nil, because this parser read `str[2]` with no `or ""`. That is what
---     makes a valueless `freq` destroy the "251" default — a recorded defect, fixed in its own
---     commit so the behaviour change is visible on its own rather than buried in a move.
---   * the original chained its keywords with `elseif`, so at most one rule fired per key. Ticket 01
---     measured that as **unobservable** — no key is claimed by two live branches — which is what
---     makes the permissive shared loop behaviour-preserving here. The chain's duplicate second
---     `path` branch is gone rather than translated: it was unreachable and never ran.
veafRadio.MarkerSpec = {
  reportUnknownKeys = true,

  defaults = function(options)
    options.transmit = false
    options.playmp3 = false
    options.message = nil
    options.frequencies = "251"
    options.modulations = "AM"
    options.name = "SRS"
    options.quiet = false
    options.path = nil
  end,
  commands = {
    {
      match = veafRadio.Keyphrase .. " transmit",
      init = function(options)
        options.transmit = true
      end,
    },
    {
      match = veafRadio.Keyphrase .. " play",
      init = function(options)
        options.playmp3 = true
      end,
    },
  },
  parameters = {
    -- `message` and `path` default to nil, so there is nothing for a valueless keyword to destroy.
    { keys = { "message" }, apply = veaf.markerRules.text("message") },
    { keys = { "path" }, apply = veaf.markerRules.text("path") },
    -- These three carry defaults that must survive a mistyped keyword: `executeCommand` requires
    -- `frequencies` and `name`, so clearing either made the command do nothing, silently.
    { keys = { "name" }, apply = veaf.markerRules.textKeepingDefault("name") },
    { keys = { "quiet" }, apply = veaf.markerRules.flag("quiet") },
    { keys = { "freq", "freqs", "frequency", "frequencies" }, apply = veaf.markerRules.textKeepingDefault("frequencies") },
    { keys = { "mod", "mods", "modulation", "modulations" }, apply = veaf.markerRules.textKeepingDefault("modulations") },
  },
  valueWhenAbsent = nil,
}

--- Extract keywords from mark text.
function veafRadio.markTextAnalysis(text)
  veaf.loggers.get(veafRadio.Id):trace(string.format("markTextAnalysis(%s)", text))
  return veaf.parseMarkerText(text, veafRadio.MarkerSpec)
end

-------------------------------------------------------------------------------------------------------------------------------------------------------------
-- Main event handler (used for PLAYER ENTER UNIT events)
-------------------------------------------------------------------------------------------------------------------------------------------------------------

-------------------------------------------------------------------------------------------------------------------------------------------------------------
-- Radio menu methods
-------------------------------------------------------------------------------------------------------------------------------------------------------------

--- Run a secured menu command, or refuse it, based on **the group the entry was posted for**.
---
--- REVIEW-SECURITY-LAYER ticket 01. This used to consult `veafSecurity.isAuthenticated()` — one
--- boolean for the entire server — and had no idea who was asking, because `missionCommands`
--- passes only the argument fixed at registration. The identity is therefore captured *at
--- registration*: the group id travels inside `parameters`, and the check compares that group's
--- effective level (the lowest of its occupants, or an active temporary elevation) against what
--- the command requires.
---
--- No group means no identity, and that is refused rather than waved through: a secured command
--- may only be posted per group, never for a whole coalition.
function veafRadio._proxyMethod(parameters)
  veaf.loggers.get(veafRadio.Id):trace("parameters=%s", veaf.lp(parameters))
  -- A **named** table, not a positional one. `veaf.safeUnpack` is `unpack`, which stops at the
  -- first hole, so `{method, nil, groupId, level}` — a secured command that takes no parameters,
  -- which is common — would have dropped the group id and been refused for lack of identity.
  -- Caught by a test before it shipped.
  local realMethod = parameters and parameters.method
  local realParameters = parameters and parameters.parameters
  local groupId = parameters and parameters.groupId
  local requiredLevel = parameters and parameters.level
  veaf.loggers.get(veafRadio.Id):trace("realMethod=%s", veaf.lp(realMethod))
  veaf.loggers.get(veafRadio.Id):trace("realParameters=%s", veaf.lp(realParameters))
  veaf.loggers.get(veafRadio.Id):trace("groupId=%s requiredLevel=%s", veaf.lp(groupId), veaf.lp(requiredLevel))

  if veaf.SecurityDisabled then
    realMethod(realParameters)
    return
  end

  local _required = requiredLevel or veafSecurity.LEVEL_SENIOR_PILOT
  if not groupId then
    veaf.loggers.get(veafRadio.Id):warn("refusing a secured command posted without a group")
    -- No group, so nobody to address it to: everybody. It used to say the radio "has to be authenticated",
    -- which sent pilots to `/secu login` for what is a mission error.
    trigger.action.outText(veaf.t("radio.no_group"), 5)
    return
  end

  local _level = veafSecurity.getEffectiveGroupLevel(groupId)
  if _level >= _required then
    realMethod(realParameters)
  else
    -- `debug`, not `warn`: a refused click is player-driven and repeatable at will, so a pilot
    -- tapping the menu would flood a busy server's log with something entirely benign. The pilot
    -- already gets the on-screen message, which is the feedback that matters. The *misconfigured*
    -- case above stays at `warn` — that one is a mission bug and happens once.
    veaf.loggers
      .get(veafRadio.Id)
      :debug(string.format("group %s is level %s, %s required", veaf.p(groupId), veaf.p(_level), veaf.p(_required)))
    -- Both numbers, and to this group only: the `+` in the title cannot tell a pilot whether their group
    -- holds the level, so this is the one place they can learn it (FIX-SECU-VERB-AND-LOG-NOISE ticket 05).
    -- -1 is the hook's "not in veaf-pilots.txt", a convention rather than a level worth showing
    trigger.action.outTextForGroup(groupId, veaf.t("radio.level_required", _required, math.max(_level, 0)), 10)
  end
end

--- Upper-cases a UTF-8 menu label, accented letters included.
--- string.upper only knows ASCII, so "Météo" would come out "MéTéO". The Latin-1 letters à..þ
--- are encoded C3 A0..C3 BE, 0x20 above their capitals (÷, C3 B7, has none); œ is C5 93.
--- @param text string
--- @treturn string
function veafRadio.toUpperCase(text)
  local upper = string.upper(text)
  upper = upper:gsub("\195([\160-\190])", function(byte)
    if byte == "\183" then
      return nil
    end
    return "\195" .. string.char(byte:byte() - 32)
  end)
  upper = upper:gsub("\197\147", "\197\146")
  return upper
end

-------------------------------------------------------------------------------------------------------------------------------------------------------------
-- RadioMenuBuilder — encapsulates DCS missionCommands tree building
-------------------------------------------------------------------------------------------------------------------------------------------------------------

veafRadio.RadioMenuBuilder = {}
veafRadio.RadioMenuBuilder.__index = veafRadio.RadioMenuBuilder

--- Creates a new RadioMenuBuilder bound to the given root node.
--- @param root table  root menu node (must have .title, .subMenus, .commands)
function veafRadio.RadioMenuBuilder:new(root)
  local instance = setmetatable({}, self)
  instance._root = root
  return instance
end

--- Creates a submenu node under parent (or root when nil) and returns it.
--- When coalitionSide is given (coalition.side.RED / BLUE), the node and everything
--- below it render through the DCS ForCoalition menu API, so only that side sees them
--- (FEAT-COMBATZONE-MENU-COALITION).
function veafRadio.RadioMenuBuilder:addMenu(label, parent, coalitionSide)
  local subMenu = {
    title = label,
    dcsRadioMenu = nil,
    subMenus = {},
    commands = {},
    coalition = coalitionSide,
  }
  local menu = parent or self._root
  table.insert(menu.subMenus, subMenu)
  return subMenu
end

--- Creates a root menu named after its i18n key, ranked by veafRadio.ROOT_MENU_ORDER (see veafRadio.addRootMenu).
function veafRadio.RadioMenuBuilder:addRootMenu(i18nKey, coalitionSide, rankKey)
  local subMenu = self:addMenu(veaf.t(i18nKey), nil, coalitionSide)
  subMenu.rootRank = veafRadio.rootRank(rankKey or i18nKey)
  return subMenu
end

--- Creates a command node under parent (or root when nil) and returns it.
--- The caller may set `groupFilter` on the returned node (see _placeCommandOnMenu) and
--- `sortKey` to override its alphabetical position (see _buildSubtree).
function veafRadio.RadioMenuBuilder:addCommand(label, parent, method, parameters, usage, isSecured)
  local command = {
    title = label,
    method = method,
    parameters = parameters,
    isSecured = isSecured or false,
    usage = usage or veafRadio.USAGE_ForAll,
  }
  local menu = parent or self._root
  table.insert(menu.commands, command)
  return command
end

--- Renders the tree again, touching in DCS only what changed since the last render.
---
--- It used to remove the root and recreate everything, on every player join. DCS gives the id of a
--- removed entry to the next one created and does not refresh an F10 screen that stays open, so a
--- player reading the menu across a rebuild fired another command than the one shown — B fired C,
--- measured 2026-10-09 (FIX-RADIO-MENU-ID-RECYCLING). Now an entry rendered again with the same
--- place, label, callback and parameters keeps its DCS entry, and only what disappeared is removed.
function veafRadio.RadioMenuBuilder:rebuild()
  self._seen = {}
  self._seenNodes = {}
  self._alive = {}
  self:build()
  self._alive = nil
  local seen = self._seen
  self._seen = nil
  -- forget the pages of the menus no longer rendered
  for nodeKey in pairs(self._pagesByNode or {}) do
    if not self._seenNodes[nodeKey] then
      self._pagesByNode[nodeKey] = nil
    end
  end
  self._seenNodes = nil
  local gone = {}
  for key, entry in pairs(self._rendered or {}) do
    if not seen[key] then
      table.insert(gone, entry)
    end
  end
  -- Children before their parent: each removal frees one id, which gets parked.
  table.sort(gone, function(a, b)
    return a.depth > b.depth
  end)
  for _, entry in ipairs(gone) do
    self:_removeEntry(entry)
  end
  self:_reportStats()
end

--- (internal) With `RADIO.menu_stats` on, logs what the menu changed since the last report and how
--- big it is now, by audience. Parked ids pile up for the whole mission; their cost is not
--- measurable in single player, but what a server sends its clients is not measured, so a real
--- mission can turn this on to watch it (FEAT-RADIO-MENU-WATCH).
function veafRadio.RadioMenuBuilder:_reportStats()
  local stats = self._stats or { added = 0, removed = 0 }
  self._stats = { added = 0, removed = 0 }
  if not veaf.getConfig("RADIO").menu_stats then
    return
  end
  local everyone, coalitions, groups, groupIds, groupCount = 0, 0, 0, {}, 0
  for _, entry in pairs(self._rendered or {}) do
    if entry.groupId then
      groups = groups + 1
      if not groupIds[entry.groupId] then
        groupIds[entry.groupId] = true
        groupCount = groupCount + 1
      end
    elseif entry.coalitionSide then
      coalitions = coalitions + 1
    else
      everyone = everyone + 1
    end
  end
  veaf.loggers.get(veafRadio.Id):info(
    "radio menu stats: %d added, %d removed since the last report; %d live entries (everyone %d, coalitions %d, groups %d across %d groups); %d ids parked in all",
    stats.added,
    stats.removed,
    everyone + coalitions + groups,
    everyone,
    coalitions,
    groups,
    groupCount,
    self._parked or 0
  )
end

--- (internal) True when two callback parameters are the same: the same value, or plain tables
--- holding the same values. A table with a metatable is an object and only equals itself, except
--- a DCS object (`Unit`, `Group`…), which `getByName` hands out as a new table every time: two of
--- them are the same when they share their class and their DCS `id_`.
function veafRadio.RadioMenuBuilder._sameValue(a, b, depth)
  if a == b then
    return true
  end
  depth = depth or 0
  if type(a) ~= "table" or type(b) ~= "table" or depth > 4 then
    return false
  end
  if getmetatable(a) or getmetatable(b) then
    return getmetatable(a) == getmetatable(b) and a.id_ ~= nil and a.id_ == b.id_
  end
  for k, v in pairs(a) do
    if not veafRadio.RadioMenuBuilder._sameValue(v, b[k], depth + 1) then
      return false
    end
  end
  for k in pairs(b) do
    if a[k] == nil then
      return false
    end
  end
  return true
end

--- (internal) The key of an entry: its parent's key, its audience (everyone, a coalition, a group), its kind and its
--- label. The kind is part of the key: a submenu turned into a command of the same label must leave through the
--- end-of-rebuild removal, children first, never through the inline replacement in _render, which parks only one id.
function veafRadio.RadioMenuBuilder:_keyOf(kind, groupId, coalitionSide, label, parentPath)
  local parentKey = parentPath and self._keysByPath[parentPath] or ""
  local audience = groupId and ("G" .. groupId) or (coalitionSide and ("C" .. coalitionSide)) or "A"
  return parentKey .. "\n" .. audience .. ":" .. kind .. ":" .. tostring(label)
end

--- (internal) Renders one DCS entry, or reuses the one rendered last time.
--- An entry is keyed by its parent, its audience (everyone, a coalition, a group) and its label;
--- a command is reused only when its callback and parameters are unchanged too.
--- @return table the DCS path of the entry, to pass as parent to its children
function veafRadio.RadioMenuBuilder:_render(kind, groupId, coalitionSide, label, parentPath, method, parameters)
  self._rendered = self._rendered or {}
  self._keysByPath = self._keysByPath or {}
  local parentKey = parentPath and self._keysByPath[parentPath] or ""
  local key = self:_keyOf(kind, groupId, coalitionSide, label, parentPath)
  -- The same label twice under one parent is two entries in DCS.
  if self._seen and self._seen[key] then
    local n = 2
    while self._seen[key .. "#" .. n] do
      n = n + 1
    end
    key = key .. "#" .. n
  end

  local existing = self._rendered[key]
  if existing and existing.method == method and veafRadio.RadioMenuBuilder._sameValue(existing.parameters, parameters) then
    if self._seen then
      self._seen[key] = true
    end
    return existing.path
  end
  if existing then
    self:_removeEntry(existing)
  end

  local path
  if kind == "menu" then
    if groupId then
      path = missionCommands.addSubMenuForGroup(groupId, label, parentPath)
    elseif coalitionSide then
      path = missionCommands.addSubMenuForCoalition(coalitionSide, label, parentPath)
    else
      path = missionCommands.addSubMenu(label, parentPath)
    end
  elseif groupId then
    path = missionCommands.addCommandForGroup(groupId, label, parentPath, method, parameters)
  elseif coalitionSide then
    path = missionCommands.addCommandForCoalition(coalitionSide, label, parentPath, method, parameters)
  else
    path = missionCommands.addCommand(label, parentPath, method, parameters)
  end
  self._stats = self._stats or { added = 0, removed = 0 }
  self._stats.added = self._stats.added + 1
  -- DCS lists a menu's entries in the order they were created: one created now goes below the "Next page" of
  -- its page, if that link is already there (see _renewNextPageIfOvertaken).
  if parentPath then
    self._createdUnder = self._createdUnder or {}
    self._createdUnder[parentPath] = true
  end
  local parentEntry = parentKey ~= "" and self._rendered[parentKey]
  self._rendered[key] = {
    key = key,
    kind = kind,
    groupId = groupId,
    coalitionSide = coalitionSide,
    path = path,
    method = method,
    parameters = parameters,
    depth = parentEntry and parentEntry.depth + 1 or 0,
  }
  if path then
    self._keysByPath[path] = key
  end
  if self._seen then
    self._seen[key] = true
  end
  return path
end

--- (internal) Removes one rendered entry from DCS, then parks the id it freed on an inert command
--- for veafRadio.PARKING_GROUP_ID, before anything else can be created and take it.
function veafRadio.RadioMenuBuilder:_removeEntry(entry)
  veaf.loggers.get(veafRadio.Id):trace("removing radio entry %s", veaf.p(entry.key))
  if entry.groupId then
    missionCommands.removeItemForGroup(entry.groupId, entry.path)
  elseif entry.coalitionSide then
    missionCommands.removeItemForCoalition(entry.coalitionSide, entry.path)
  else
    missionCommands.removeItem(entry.path)
  end
  self._rendered[entry.key] = nil
  if entry.path then
    self._keysByPath[entry.path] = nil
  end
  self._stats = self._stats or { added = 0, removed = 0 }
  self._stats.removed = self._stats.removed + 1
  self._parked = (self._parked or 0) + 1
  missionCommands.addCommandForGroup(veafRadio.PARKING_GROUP_ID, "parked " .. self._parked, nil, veafRadio._parkedCommand, self._parked)
end

--- The callback of a parked id: a click on an entry that was removed while its F10 screen stayed open.
function veafRadio._parkedCommand(number)
  veaf.loggers.get(veafRadio.Id):debug("click on a removed radio entry (parked id %s)", veaf.p(number))
end

--- Builds the DCS menu tree from the root node without clearing first.
function veafRadio.RadioMenuBuilder:build()
  -- `_seen` tells two entries sharing a label apart; rebuild() owns it when it calls us.
  local ownsSeen = not self._seen
  if ownsSeen then
    self._seen = {}
  end
  self:_buildSubtree(nil, self._root)
  if ownsSeen then
    self._seen = nil
  end
end

--- (internal) True if the node carries a USAGE_ForUnit command.
--- ForUnit is the only usage that multiplies a single logical command into
--- several DCS entries (one per callsign), so a global page split cannot bound
--- a group's item count — such a node opts out of pagination (see _buildSubtree).
function veafRadio.RadioMenuBuilder:_hasForUnit(node)
  for _, command in ipairs(node.commands) do
    if command.usage == veafRadio.USAGE_ForUnit then
      return true
    end
  end
  return false
end

--- (internal) True when the unit of a registered human is still in the game. Looked up once per unit
--- and per rebuild, whatever the number of commands placed for it (FEAT-BFR-V6-SUPPORT ticket 03).
function veafRadio.RadioMenuBuilder:_isAlive(unitName)
  local cache = self._alive
  if cache and cache[unitName] ~= nil then
    return cache[unitName]
  end
  local unit = Unit.getByName(unitName)
  local alive = unit ~= nil and unit:isExist() == true
  if cache then
    cache[unitName] = alive
  end
  return alive
end

--- (internal) The label of a pilot's own menu: the name the server hook gave, else the player's name
--- DCS knows now, else the callsign cached at birth (#1304). Without the VEAF hook the cached name is
--- the DCS callsign ("Enfield11"), which tells two pilots of a group apart but not who they are.
function veafRadio.pilotLabel(unitData, callsign)
  if unitData and not unitData.hasPlayerName and unitData.name then
    local unit = Unit.getByName(unitData.name)
    local ok, playerName = pcall(function()
      return unit and unit.getPlayerName and unit:getPlayerName()
    end)
    if ok and type(playerName) == "string" and playerName ~= "" then
      return playerName
    end
  end
  return callsign
end

--- (internal) The pilots of a group still in their unit, in callsign order: `{ { callsign, unitName } }`.
function veafRadio.RadioMenuBuilder:_livePilots(groupData)
  local pilots = {}
  for _, callsign in ipairs(groupData and groupData.callsigns or {}) do
    local unitData = groupData.units[callsign]
    local unitName = unitData and unitData.name
    local humanUnit = unitName and veafRadio.humanUnits[unitName]
    if humanUnit and humanUnit.spawned and self:_isAlive(unitName) then
      table.insert(pilots, { callsign = veafRadio.pilotLabel(unitData, callsign), unitName = unitName })
    end
  end
  return pilots
end

--- (internal) Runs a `groupFilter(unitName, groupId)`. One that throws counts as false and is logged: it
--- must not take the whole menu rebuild down with it.
local function passesGroupFilter(filter, unitName, groupId, title)
  if not filter then
    return true
  end
  local ok, result = pcall(filter, unitName, groupId)
  if not ok then
    veaf.loggers.get(veafRadio.Id):warn("groupFilter for %s failed: %s", veaf.p(title), veaf.p(result))
  end
  return ok and result == true
end

--- (internal) A per-group or per-unit command's parameters: the registered ones, then the unit name.
local function withUnitName(parameters, unitName)
  if parameters == nil then
    return unitName
  end
  return { parameters, unitName }
end

--- (internal) Places a single logical command onto the given DCS menu, handling
--- the ForAll (global) and per-group / per-unit dispatch. Extracted from
--- _buildSubtree so pagination can target a specific page's DCS menu.
---
--- A command may carry an optional `groupFilter(unitName, groupId) -> boolean`, consulted
--- once per candidate unit: false leaves the entry out for that group. It is what lets a
--- module offer an entry only to the pilots it applies to — an aircraft type that has a
--- checklist, a pilot with a session running — instead of showing everyone an item that
--- answers "nothing for you" (veafAssist). Only per-group / per-unit commands are
--- filtered: a ForAll command has no unit to decide on.
---
--- A per-group or per-unit command is bound to a pilot still in his unit (FEAT-BFR-V6-SUPPORT ticket 03).
---
--- `label`, when given, is shown instead of `command.title` (the first level's capitals).
--- `scope`, under a menu reserved to some groups or split per pilot, is `{ groupId [, unitName] }`: the
--- command is placed for that group only — a ForAll one too — and, with a unit name, bound to that pilot.
function veafRadio.RadioMenuBuilder:_placeCommandOnMenu(command, dcsMenu, coalitionSide, label, scope)
  label = label or command.title
  veaf.loggers.get(veafRadio.Id):trace(string.format("command=%s", veaf.p(command)))
  if not command.usage then
    command.usage = veafRadio.USAGE_ForAll
  end
  -- Under a pilot's own menu (FEAT-BFR-V6-SUPPORT ticket 05): once, for his group, with his unit name. No
  -- callsign prefix for a ForUnit command: the menu above already names him.
  if scope and scope.unitName then
    if passesGroupFilter(command.groupFilter, scope.unitName, scope.groupId, command.title) then
      local parameters = command.parameters
      if command.usage ~= veafRadio.USAGE_ForAll then
        parameters = withUnitName(command.parameters, scope.unitName)
      end
      self:_addDcsCommand(scope.groupId, label, dcsMenu, command, parameters, coalitionSide)
    end
    return
  end
  -- A secured command needs a group: it is the only identity `_proxyMethod` will ever receive
  -- (see _addDcsCommand). Posted for all, it refused every click while security was on — no
  -- non-training combat zone could be activated on private1, 2026-09-29. So a secured ForAll
  -- command goes out once per group, like ForGroup. With security disabled `_proxyMethod` runs
  -- anything, and posting for all keeps it within reach of a game master, who has no group.
  local securedForAll = command.usage == veafRadio.USAGE_ForAll and command.isSecured and not veaf.SecurityDisabled
  if command.usage ~= veafRadio.USAGE_ForAll or securedForAll or scope then
    for groupId, groupData in pairs(veafRadio.humanGroups) do
      veaf.loggers.get(veafRadio.Id):trace(string.format("groupId=%s", veaf.p(groupId)))
      -- In a coalition-scoped subtree, a per-group command must not be attached for a group
      -- of the other side: it cannot see the parent path (FEAT-COMBATZONE-MENU-COALITION).
      -- A group whose coalition DCS never gave us is left in, as before.
      -- Skip the whole group rather than iterate an empty table: this runs for every human
      -- group on every menu rebuild.
      local onThisSide = coalitionSide == nil or groupData.coalition == nil or groupData.coalition == coalitionSide
      if onThisSide and (scope == nil or groupId == scope.groupId) then
        local placed = false
        for _, pilot in ipairs(self:_livePilots(groupData)) do
          if passesGroupFilter(command.groupFilter, pilot.unitName, groupId, command.title) then
            veaf.loggers.get(veafRadio.Id):debug(string.format("add radio command for player unit %s", veaf.p(pilot.unitName)))
            -- A ForAll method takes its parameters as registered: no unit name appended.
            local parameters = command.parameters
            if command.usage ~= veafRadio.USAGE_ForAll then
              parameters = withUnitName(command.parameters, pilot.unitName)
            end
            local _title = label
            if command.usage == veafRadio.USAGE_ForUnit then
              _title = pilot.callsign .. " - " .. label
            end
            if not placed or command.usage == veafRadio.USAGE_ForUnit then
              self:_addDcsCommand(groupId, _title, dcsMenu, command, parameters, coalitionSide)
            end
            placed = true
          end
        end
      end
    end
  else
    self:_addDcsCommand(nil, label, dcsMenu, command, command.parameters, coalitionSide)
  end
end

--- (internal) Renders a menu reserved to some groups, or split per pilot, once for each group that may
--- see it: a group of the menu's side with a pilot in his unit who passes the menu's `groupFilter`
--- (FEAT-BFR-V6-SUPPORT tickets 04 and 05).
function veafRadio.RadioMenuBuilder:_buildSubtreeForGroups(parentNode, node, coalitionSide)
  local groupIds = {}
  for groupId in pairs(veafRadio.humanGroups) do
    table.insert(groupIds, groupId)
  end
  table.sort(groupIds)
  for _, groupId in ipairs(groupIds) do
    local groupData = veafRadio.humanGroups[groupId]
    local onThisSide = coalitionSide == nil or groupData.coalition == nil or groupData.coalition == coalitionSide
    local visible = false
    if onThisSide then
      for _, pilot in ipairs(self:_livePilots(groupData)) do
        if passesGroupFilter(node.groupFilter, pilot.unitName, groupId, node.title) then
          visible = true
          break
        end
      end
    end
    if visible then
      self:_buildSubtree({
        dcsRadioMenu = parentNode and parentNode.dcsRadioMenu,
        coalition = coalitionSide,
        isRoot = parentNode and (parentNode.isRoot or parentNode == self._root),
        scope = { groupId = groupId },
      }, node)
    end
  end
end

--- (internal) Recursively builds DCS submenus and commands for a node.
--- Menus with more than veafRadio.MENU_PAGE_SIZE children are paginated at
--- render time: the overflow is distributed across "Next page" submenus created
--- on the fly in the DCS projection only — the logical tree is untouched, so the
--- references modules hold stay valid (ADR 0013). Opt out with
--- veafRadio.doNotPaginate(menu); a node with a ForUnit command opts out
--- automatically (see _hasForUnit).
function veafRadio.RadioMenuBuilder:_buildSubtree(parentNode, node)
  veaf.loggers.get(veafRadio.Id):debug("RadioMenuBuilder:_buildSubtree %s", veaf.lp(veaf.ifnn(node, "title")))

  if not node or not node.title then
    return
  end

  -- A coalition-scoped node scopes everything below it: a global child under a scoped
  -- parent has no coherent meaning in DCS (FEAT-COMBATZONE-MENU-COALITION).
  local coalitionSide = node.coalition or (parentNode and parentNode.coalition)
  -- Under a menu reserved to some groups or split per pilot, everything is rendered for one group.
  local scope = parentNode and parentNode.scope
  if (node.groupFilter or node.perPilot) and not scope then
    self:_buildSubtreeForGroups(parentNode, node, coalitionSide)
    return
  end
  -- Rendered for one group, a node of the other side is skipped: its coalition holds at any depth
  -- (#1298). A group whose coalition DCS never gave us is left in, as everywhere else.
  if scope and coalitionSide then
    local groupData = veafRadio.humanGroups[scope.groupId]
    if groupData and groupData.coalition ~= nil and groupData.coalition ~= coalitionSide then
      return
    end
  end
  -- Nested under a menu already rendered for one group, a filtered menu still asks its own filter: for
  -- the pilot the parent is bound to, or else for the pilots of the group (security-audits#147).
  local pilots
  if scope and scope.unitName then
    if not passesGroupFilter(node.groupFilter, scope.unitName, scope.groupId, node.title) then
      return
    end
  elseif scope and (node.groupFilter or node.perPilot) then
    pilots = {}
    for _, pilot in ipairs(self:_livePilots(veafRadio.humanGroups[scope.groupId])) do
      if passesGroupFilter(node.groupFilter, pilot.unitName, scope.groupId, node.title) then
        table.insert(pilots, pilot)
      end
    end
    if #pilots == 0 then
      return
    end
  end

  local parentDcsMenu = parentNode and parentNode.dcsRadioMenu
  local label = node.title
  -- `isRoot` marks the page tables built below; the root itself comes in through refreshRadioSubmenu.
  if parentNode and (parentNode.isRoot or parentNode == self._root) then
    label = veafRadio.toUpperCase(label)
  end
  node.dcsRadioMenu = self:_render("menu", scope and scope.groupId, coalitionSide, label, parentDcsMenu)

  -- One submenu per pilot of the group, named after him, each holding the menu's entries bound to him
  -- (FEAT-BFR-V6-SUPPORT ticket 05). A pilot alone in his group gets the entries directly.
  if node.perPilot and scope and not scope.unitName then
    local nodeMenu = node.dcsRadioMenu
    if #pilots == 1 then
      self:_buildChildren(node, nodeMenu, coalitionSide, { groupId = scope.groupId, unitName = pilots[1].unitName })
    else
      for _, pilot in ipairs(pilots) do
        local pilotMenu = self:_render("menu", scope.groupId, coalitionSide, pilot.callsign, nodeMenu)
        self:_buildChildren(node, pilotMenu, coalitionSide, { groupId = scope.groupId, unitName = pilot.unitName })
      end
    end
    return
  end

  self:_buildChildren(node, node.dcsRadioMenu, coalitionSide, scope)
end

--- (internal) Builds the entries of `node` under the DCS menu `dcsMenu`.
function veafRadio.RadioMenuBuilder:_buildChildren(node, dcsMenu, coalitionSide, scope)
  -- Entries render in alphabetical order, which is the right default when a menu is a
  -- list to browse. A module whose entries have an intended sequence — veafAssist's
  -- "confirm the step" before "skip the step" — sets `sortKey` on them instead, so the
  -- order does not depend on how the labels happen to sort, in French or in any other
  -- language they get translated to.
  local function compareByOrder(a, b)
    local left = a.sortKey or a.title
    local right = b.sortKey or b.title
    if left and right then
      return left < right
    else
      return false
    end
  end
  table.sort(node.commands, compareByOrder)
  table.sort(node.subMenus, compareByOrder)
  local isRoot = node == self._root

  -- Pagination decision (ADR 0013): each command / submenu counts as one item.
  local total = #node.commands + #node.subMenus
  local paginate = total > veafRadio.MENU_PAGE_SIZE and not node.noPagination
  if paginate and self:_hasForUnit(node) then
    veaf.loggers.get(veafRadio.Id):warn(
      "radio menu '%s' has ForUnit commands and more than %d items; pagination disabled (would overflow per group)",
      node.title,
      veafRadio.MENU_PAGE_SIZE
    )
    paginate = false
  end

  -- Children in sorted order, commands first (except at the root, sorted by rank below), each with an id that survives a module rebuilding
  -- its nodes: kind and title, numbered when a title repeats.
  local items = {}
  local occurrences = {}
  local function collect(kind, child)
    local id = kind .. ":" .. tostring(child.title)
    occurrences[id] = (occurrences[id] or 0) + 1
    if occurrences[id] > 1 then
      id = id .. "#" .. occurrences[id]
    end
    table.insert(items, { kind = kind, child = child, id = id })
  end
  for _, command in ipairs(node.commands) do
    collect("command", command)
  end
  for _, subMenu in ipairs(node.subMenus) do
    collect("menu", subMenu)
  end
  -- An entry with `sortLast` goes after every other one, commands and submenus alike, in its own
  -- `sortKey` order: the "(admin)" commands of the Campaign menu, which must fall to its last page
  -- whatever their labels sort to in any language (FIX-CAMPAIGN-SECOND-SERVER-FLIGHT ticket 11).
  local regular, last = {}, {}
  for _, item in ipairs(items) do
    table.insert(item.child.sortLast and last or regular, item)
  end
  if #last > 0 then
    items = regular
    for _, item in ipairs(last) do
      table.insert(items, item)
    end
  end
  -- The root mixes commands and menus in one order, by rank first (FEAT-RADIO-MENU-ORDER).
  if isRoot then
    local position = {}
    for index, item in ipairs(items) do
      position[item] = index
    end
    table.sort(items, function(a, b)
      local left = a.child.rootRank or veafRadio.ROOT_RANK_UNLISTED
      local right = b.child.rootRank or veafRadio.ROOT_RANK_UNLISTED
      if left ~= right then
        return left < right
      end
      local leftKey = a.child.sortKey or a.child.title or ""
      local rightKey = b.child.sortKey or b.child.title or ""
      if leftKey ~= rightKey then
        return leftKey < rightKey
      end
      return position[a] < position[b]
    end)
  end

  -- Stable pages (FIX-RADIO-MENU-ID-RECYCLING): an entry already shown stays on its page, a new one
  -- goes to the last page. Moving an entry to another page means recreating it, and a player reading
  -- the old page would lose it; worse, an entry added on page 1 would land after its "Next page".
  -- A full page holds (MENU_PAGE_SIZE - 1) items plus the "Next page" entry.
  self._pagesByNode = self._pagesByNode or {}
  local nodeKey = dcsMenu and self._keysByPath[dcsMenu] or tostring(node.title)
  -- A menu back under the page size goes back to a single page.
  local previousPages = paginate and self._pagesByNode[nodeKey] or {}
  local capacity = paginate and (veafRadio.MENU_PAGE_SIZE - 1) or math.huge
  local pageOf, countOnPage, lastPage = {}, {}, 1
  -- the regular entries keep their page; a `sortLast` entry keeps its page only while it is still
  -- the last one, and moves to the end otherwise
  for _, item in ipairs(items) do
    local page = not item.child.sortLast and previousPages[item.id]
    if page and (countOnPage[page] or 0) < capacity then
      pageOf[item.id] = page
      countOnPage[page] = (countOnPage[page] or 0) + 1
      lastPage = math.max(lastPage, page)
    end
  end
  for _, item in ipairs(items) do
    if not pageOf[item.id] and not item.child.sortLast then
      while (countOnPage[lastPage] or 0) >= capacity do
        lastPage = lastPage + 1
      end
      pageOf[item.id] = lastPage
      countOnPage[lastPage] = (countOnPage[lastPage] or 0) + 1
    end
  end
  for _, item in ipairs(items) do
    local page = item.child.sortLast and previousPages[item.id]
    if page and page >= lastPage and (countOnPage[page] or 0) < capacity then
      pageOf[item.id] = page
      countOnPage[page] = (countOnPage[page] or 0) + 1
      lastPage = math.max(lastPage, page)
    end
  end
  for _, item in ipairs(items) do
    if not pageOf[item.id] then
      while (countOnPage[lastPage] or 0) >= capacity do
        lastPage = lastPage + 1
      end
      pageOf[item.id] = lastPage
      countOnPage[lastPage] = (countOnPage[lastPage] or 0) + 1
    end
  end
  -- A page whose entries are all gone is dropped and the next ones move up: a page holding nothing
  -- but its "Next page" is a click for nothing. The entries that move are recreated, ids parked.
  local renumbered, used = {}, 0
  for page = 1, lastPage do
    if countOnPage[page] then
      used = used + 1
      renumbered[page] = used
    end
  end
  for id, page in pairs(pageOf) do
    pageOf[id] = renumbered[page]
  end
  lastPage = math.max(used, 1)
  self._pagesByNode[nodeKey] = pageOf
  if self._seenNodes then
    self._seenNodes[nodeKey] = true
  end

  -- Every entry directly under the VEAF root is shown in capitals, whichever module added it
  -- and on whichever page it lands; the logical titles are left as written, since modules
  -- find their entries again by title (delCommand, delSubmenu).
  local currentDcsMenu = dcsMenu
  for page = 1, lastPage do
    if currentDcsMenu and self._createdUnder then
      self._createdUnder[currentDcsMenu] = nil
    end
    for _, item in ipairs(items) do
      if pageOf[item.id] == page then
        if item.kind == "command" then
          self:_placeCommandOnMenu(
            item.child,
            currentDcsMenu,
            coalitionSide,
            isRoot and veafRadio.toUpperCase(item.child.title) or nil,
            scope
          )
        else
          self:_buildSubtree({ dcsRadioMenu = currentDcsMenu, coalition = coalitionSide, isRoot = isRoot, scope = scope }, item.child)
        end
      end
    end
    if page < lastPage then
      -- A page of a scoped menu must be scoped too, or the overflow would be world-visible.
      local groupId = scope and scope.groupId
      self:_renewNextPageIfOvertaken(groupId, coalitionSide, currentDcsMenu)
      currentDcsMenu = self:_render("menu", groupId, coalitionSide, veaf.t("radio.next_page"), currentDcsMenu)
    end
  end
end

--- (internal) "Next page" is the last entry of its page (FIX-RADIO-NEXT-PAGE-IN-F10). DCS lists a menu's entries in
--- the order they were created, so an entry created on a page whose "Next page" link already exists shows below it:
--- a per-group entry rendered when its pilot joins, under a link rendered for everyone before (the Campaign menu
--- and its shop, Campagne server, 2026-11-22), or an entry recreated because its parameters changed. Then the link
--- goes, with the pages under it, children first and every id parked, and the caller renders it again, after the
--- page's entries. A page where nothing was created keeps its link and what follows untouched.
function veafRadio.RadioMenuBuilder:_renewNextPageIfOvertaken(groupId, coalitionSide, pagePath)
  if not (pagePath and self._createdUnder and self._createdUnder[pagePath]) then
    return
  end
  self._createdUnder[pagePath] = nil
  local linkKey = self:_keyOf("menu", groupId, coalitionSide, veaf.t("radio.next_page"), pagePath)
  local link = self._rendered and self._rendered[linkKey]
  if not link then
    return
  end
  local prefix = linkKey .. "\n"
  local gone = { link }
  for key, entry in pairs(self._rendered) do
    if key:sub(1, #prefix) == prefix then
      table.insert(gone, entry)
    end
  end
  table.sort(gone, function(a, b)
    return a.depth > b.depth
  end)
  for _, entry in ipairs(gone) do
    self:_removeEntry(entry)
  end
end

--- (internal) Adds a single DCS command, handling secured and per-group / per-coalition dispatch.
function veafRadio.RadioMenuBuilder:_addDcsCommand(groupId, title, dcsParent, command, parameters, coalitionSide)
  if not command.method then
    veaf.loggers.get(veafRadio.Id):error("ERROR - missing method for command " .. title)
  end
  local _title = title
  local _method = command.method
  local _parameters = parameters
  if command.isSecured then
    veaf.loggers.get(veafRadio.Id):trace("adding secured command")
    -- The group id is captured **here**, at registration, because that is the only identity the
    -- DCS menu API will ever carry: `missionCommands` hands the callback the argument fixed now
    -- and nothing about who clicked. A secured command therefore only makes sense per group —
    -- posting one for a whole coalition would leave `_proxyMethod` unable to say who is asking,
    -- and it refuses in that case (REVIEW-SECURITY-LAYER ticket 01).
    -- _placeCommandOnMenu posts a secured ForAll command per group for that reason; reaching here
    -- without one while security is on is a bug, said when the menu is built rather than per click.
    if groupId == nil and not veaf.SecurityDisabled then
      veaf.loggers.get(veafRadio.Id):warn("secured command %s posted without a group: it will refuse every click", veaf.p(title))
    end
    _method = veafRadio._proxyMethod
    _parameters = {
      method = command.method,
      parameters = _parameters,
      groupId = groupId,
      level = command.securityLevel or veafSecurity.LEVEL_SENIOR_PILOT,
    }
    _title = "+" .. title
  end
  veaf.loggers.get(veafRadio.Id):trace("_title=%s", veaf.lp(_title))
  veaf.loggers.get(veafRadio.Id):trace("_parameters=%s", veaf.lp(_parameters))
  -- Per-group wins over per-coalition: it is the narrower scope, and the group has already
  -- been filtered to the right side by _placeCommandOnMenu.
  if groupId then
    veaf.loggers.get(veafRadio.Id):trace("adding for group %s command %s", groupId or "", _title or "")
    self:_render("command", groupId, nil, _title, dcsParent, _method, _parameters)
  elseif coalitionSide then
    veaf.loggers.get(veafRadio.Id):trace("adding for coalition %s command %s", coalitionSide, _title or "")
    self:_render("command", nil, coalitionSide, _title, dcsParent, _method, _parameters)
  else
    veaf.loggers.get(veafRadio.Id):trace("adding for all command %s", _title or "")
    self:_render("command", nil, nil, _title, dcsParent, _method, _parameters)
  end
end

veafRadio._builder = veafRadio.RadioMenuBuilder:new(veafRadio.radioMenu)

--- Refresh the radio menu, based on stored information
--- This is called from another method that has first changed the radio menu information by adding or removing elements
function veafRadio.refreshRadioMenu(dontDelay)
  veaf.loggers.get(veafRadio.Id):debug(string.format("veafRadio.refreshRadioMenu()"))

  -- delay the refresh if possible
  if not dontDelay then
    if not veafRadio.refreshRadioMenuDelayedScheduling then
      veafRadio.refreshRadioMenuDelayedScheduling =
        veaf.scheduleFunction(veafRadio._refreshRadioMenu, {}, timer.getTime() + veafRadio.refreshRadioMenu_DELAY)
    end
  else
    veafRadio._refreshRadioMenu()
  end
end

--- actually refresh the radio menu, based on stored information
function veafRadio._refreshRadioMenu()
  veaf.loggers.get(veafRadio.Id):debug(string.format("veafRadio._refreshRadioMenu()"))
  if not veafRadio.dontCreateMenus then
    veafRadio.refreshRadioMenuDelayedScheduling = nil
    veafRadio._builder:rebuild()
  end
end

function veafRadio.refreshRadioSubmenu(parentRadioMenu, radioMenu)
  local builder = veafRadio._builder
  local ownsSeen = not builder._seen
  if ownsSeen then
    builder._seen = {}
  end
  builder:_buildSubtree(parentRadioMenu, radioMenu)
  if ownsSeen then
    builder._seen = nil
  end
end

function veafRadio.addCommandToMainMenu(title, method)
  return veafRadio._addCommandToMainMenu(title, method, false)
end

function veafRadio.addSecuredCommandToMainMenu(title, method)
  return veafRadio._addCommandToMainMenu(title, method, true)
end

function veafRadio._addCommandToMainMenu(title, method, isSecured)
  return veafRadio._addCommandToSubmenu(title, nil, method, nil, nil, isSecured)
end

function veafRadio.addCommandToSubmenu(title, radioMenu, method, parameters, usage)
  return veafRadio._addCommandToSubmenu(title, radioMenu, method, parameters, usage, false)
end

function veafRadio.addSecuredCommandToSubmenu(title, radioMenu, method, parameters, usage)
  return veafRadio._addCommandToSubmenu(title, radioMenu, method, parameters, usage, true)
end

function veafRadio._addCommandToSubmenu(title, radioMenu, method, parameters, usage, isSecured)
  veaf.loggers.get(veafRadio.Id):debug(string.format("_addCommandToSubmenu(%s)", veaf.p(title)))
  return veafRadio._builder:addCommand(title, radioMenu, method, parameters, usage, isSecured)
end

function veafRadio.delCommand(radioMenu, title)
  for count = 1, #radioMenu.commands do
    local command = radioMenu.commands[count]
    if command.title == title then
      table.remove(radioMenu.commands, count)
      return true
    end
  end

  return false
end

function veafRadio.addMenu(title)
  return veafRadio.addSubMenu(title, nil)
end

--- Adds a submenu reserved to some groups (FEAT-BFR-V6-SUPPORT ticket 04): it and everything under it are
--- shown only to the groups with a pilot for whom `groupFilter(unitName, groupId)` is true — the carrier
--- menu to the pilots of carrier aircraft. Its ForAll commands are posted for each of those groups.
--- `coalitionSide` restricts it further to one side.
function veafRadio.addSubMenuForGroups(title, radioMenu, groupFilter, coalitionSide)
  local subMenu = veafRadio._builder:addMenu(title, radioMenu, coalitionSide)
  subMenu.groupFilter = groupFilter
  return subMenu
end

--- Adds a submenu split per pilot (FEAT-BFR-V6-SUPPORT ticket 05): in each group, one submenu per pilot,
--- named after him, holding the menu's entries; a per-group or per-unit command under it gets that
--- pilot's unit name, so its answer can go to him alone (`veaf.outTextForUnit`). A pilot alone in his
--- group gets the entries directly. `groupFilter`, optional, reserves it to some groups as above.
function veafRadio.addSubMenuPerPilot(title, radioMenu, groupFilter, coalitionSide)
  local subMenu = veafRadio.addSubMenuForGroups(title, radioMenu, groupFilter, coalitionSide)
  subMenu.perPilot = true
  return subMenu
end

--- Adds a submenu. When coalitionSide is set (coalition.side.RED / BLUE), the submenu and
--- everything under it is only shown to that coalition (FEAT-COMBATZONE-MENU-COALITION).
function veafRadio.addSubMenu(title, radioMenu, coalitionSide)
  return veafRadio._builder:addMenu(title, radioMenu, coalitionSide)
end

--- The rank of a root menu in veafRadio.ROOT_MENU_ORDER, from its i18n key: its position in the list,
--- above ROOT_RANK_UNLISTED for the CAS menu, nil for a menu the order does not name.
function veafRadio.rootRank(i18nKey)
  if i18nKey == veafRadio.ROOT_MENU_LAST then
    return veafRadio.ROOT_RANK_UNLISTED + 1
  end
  for rank, key in ipairs(veafRadio.ROOT_MENU_ORDER) do
    if key == i18nKey then
      return rank
    end
  end
  return nil
end

--- Adds a menu at the root of the VEAF menu, named after its i18n key and placed by
--- veafRadio.ROOT_MENU_ORDER, whatever the language of its label (FEAT-RADIO-MENU-ORDER).
--- A mission may rename a menu (`radio_menu_name`): i18nKey is then its own label, which no rank names, so
--- rankKey gives the module's key and the renamed menu keeps its place.
function veafRadio.addRootMenu(i18nKey, coalitionSide, rankKey)
  local subMenu = veafRadio.addSubMenu(veaf.t(i18nKey), nil, coalitionSide)
  subMenu.rootRank = veafRadio.rootRank(rankKey or i18nKey)
  return subMenu
end

--- Opt a menu out of automatic render-time pagination (ADR 0013).
--- The menu then renders all its children directly, even past MENU_PAGE_SIZE.
function veafRadio.doNotPaginate(radioMenu)
  if not radioMenu then
    veaf.loggers.get(veafRadio.Id):error("veafRadio.doNotPaginate() radioMenu parameter is nil !")
    return
  end
  radioMenu.noPagination = true
  return radioMenu
end

function veafRadio.clearSubmenu(subMenu)
  if not subMenu then
    veaf.loggers.get(veafRadio.Id):error("veafRadio.clearSubmenu() subMenu parameter is nil !")
    return
  end
  veaf.loggers.get(veafRadio.Id):debug(string.format("veafRadio.clearSubmenu(%s)", subMenu.title))
  subMenu.subMenus = {}
  subMenu.commands = {}
end

function veafRadio.delSubmenu(subMenu, radioMenu)
  if not subMenu then
    veaf.loggers.get(veafRadio.Id):error("veafRadio.delSubmenu() subMenu parameter is nil !")
    return
  end
  local menu = veafRadio.radioMenu
  if radioMenu then
    menu = radioMenu
  end
  veaf.arrayRemoveWhen(menu.subMenus, function(t, i, j)
    -- Return true to keep the value, or false to discard it.
    --veaf.loggers.get(veafRadio.Id):trace("searching for " .. subMenu.title)
    local v = menu.subMenus[i]
    --veaf.loggers.get(veafRadio.Id):trace("checking " .. v.title)
    if v == subMenu or v.title == subMenu then
      --veaf.loggers.get(veafRadio.Id):trace("found ! removing " .. v.title)
      return false
    else
      --veaf.loggers.get(veafRadio.Id):trace("keeping " .. v.title)
      return true
    end
  end)
end

-- Sort the elements by their sort attribute and add each one to the menu via the
-- caller's build method. Pagination is NOT done here: the render step
-- (RadioMenuBuilder:_buildSubtree) paginates every menu automatically (ADR 0013).
-- The name is kept for API stability (callers: veafAssets, veafCombatMission).
function veafRadio.addPaginatedRadioElements(radioMenu, addCommandToSubmenuMethod, elements, titleAttribute, sortAttribute)
  veaf.loggers.get(veafRadio.Id):trace(string.format("veafRadio.addPaginatedRadioElements() : elements=%s", veaf.p(elements)))

  if not addCommandToSubmenuMethod then
    veaf.loggers.get(veafRadio.Id):error("veafRadio.addPaginatedRadioMenu : addCommandToSubmenuMethod is mandatory !")
    return
  end

  local sortedElements = {}
  local sortAttribute = sortAttribute or "sort"
  local titleAttribute = titleAttribute or "title"
  for name, element in pairs(elements) do
    local sortValue = element[sortAttribute]
    if not sortValue then
      sortValue = name
    end
    table.insert(sortedElements, { element = element, sort = sortValue, title = name })
  end
  local compare = function(a, b)
    if not a then
      a = {}
    end
    if not a["sort"] then
      a["sort"] = 0
    end
    if not b then
      b = {}
    end
    if not b["sort"] then
      b["sort"] = 0
    end

    return a["sort"] < b["sort"]
  end
  table.sort(sortedElements, compare)

  local sortedTitles = {}
  local elementsByTitle = {}
  for i = 1, #sortedElements do
    local title = sortedElements[i].element[titleAttribute]
    if not title then
      title = sortedElements[i].title
    end
    table.insert(sortedTitles, title)
    elementsByTitle[title] = sortedElements[i].element
  end
  veaf.loggers.get(veafRadio.Id):trace("sortedTitles=%s", veaf.lp(sortedTitles))

  for _, title in ipairs(sortedTitles) do
    addCommandToSubmenuMethod(radioMenu, title, elementsByTitle[title])
  end
end

-- build a paginated submenu (main method)
function veafRadio.addPaginatedRadioMenu(title, radioMenu, addCommandToSubmenuMethod, elements, titleAttribute, sortAttribute)
  veaf.loggers.get(veafRadio.Id):trace(string.format("veafRadio.addPaginatedRadioMenu(title=%s)", title))

  local firstPagePath = veafRadio.addSubMenu(title, radioMenu)
  veafRadio.addPaginatedRadioElements(firstPagePath, addCommandToSubmenuMethod, elements, titleAttribute, sortAttribute)
  return firstPagePath
end

function veafRadio.getHumanUnitOrWingman(unitName)
  local result = Unit.getByName(unitName)
  if not result then
    local unitData = veafRadio.humanUnits[unitName]
    veaf.loggers.get(veafRadio.Id):trace(string.format("unitData=%s", veaf.p(unitData)))
    if unitData and unitData.groupId then
      local mistGroup = veaf.mist.getGroupById(unitData.groupId)
      veaf.loggers.get(veafRadio.Id):trace(string.format("mistGroup=%s", veaf.p(mistGroup)))
      if mistGroup then
        local group = Group.getByName(mistGroup.groupName)
        if group then
          veaf.loggers.get(veafRadio.Id):trace(string.format("group=%s", veaf.p(group)))
          veaf.loggers.get(veafRadio.Id):trace(string.format("group:getUnits()=%s", veaf.p(group:getUnits())))
          for _, groupUnit in pairs(group:getUnits()) do
            if not result then
              result = groupUnit
            end
          end
        end
      end
    end
  end
  if result then
    veaf.loggers.get(veafRadio.Id):trace(string.format("result=%s", veaf.p(result)))
    veaf.loggers.get(veafRadio.Id):trace(string.format("result:getName()=%s", veaf.p(result:getName())))
  end
  return result
end

-------------------------------------------------------------------------------------------------------------------------------------------------------------
-- radio beacons
-------------------------------------------------------------------------------------------------------------------------------------------------------------

function veafRadio.startBeacon(name, firstRunDelay, secondsBetweenRepeats, frequencies, modulations, message, mp3, coalition)
  veaf.loggers.get(veafRadio.Id):debug(
    "startBeacon(name=%s, firstRunDelay=%s, secondsBetweenRepeats=%s, coalition=%s, frequencies=%s, modulations=%s, message=%s, mp3=%s)",
    veaf.lp(name),
    veaf.lp(firstRunDelay),
    veaf.lp(secondsBetweenRepeats),
    veaf.lp(coalition),
    veaf.lp(frequencies),
    veaf.lp(modulations),
    veaf.lp(message),
    veaf.lp(mp3)
  )

  local beacon = veafRadio.beacons[name:lower()]
  if not beacon then
    beacon = {}
  end
  beacon.name = name
  beacon.secondsBetweenRepeats = secondsBetweenRepeats
  beacon.nextRun = timer.getTime() + firstRunDelay
  beacon.frequencies = frequencies
  beacon.modulations = modulations
  beacon.coalition = coalition
  beacon.message = message
  beacon.mp3 = mp3

  veaf.loggers.get(veafRadio.Id):debug(string.format("adding beacon %s", tostring(name)))
  veafRadio.beacons[name:lower()] = beacon
end

function veafRadio._runBeacons()
  --veaf.loggers.get(veafRadio.Id):trace("_runBeacons()")

  local now = timer.getTime()
  --veaf.loggers.get(veafRadio.Id):debug(string.format("now = %s", tostring(now)))
  for name, beacon in pairs(veafRadio.beacons) do
    --veaf.loggers.get(veafRadio.Id):trace(string.format("checking %s supposed to run at %s", tostring(beacon.name), tostring(beacon.nextRun)))
    if beacon.nextRun <= now then
      --veaf.loggers.get(veafRadio.Id):trace(string.format("running beacon %s", tostring(name)))
      if beacon.message then
        veafRadio.transmitMessage(beacon.message, beacon.frequencies, beacon.modulations, beacon.name, beacon.coalition, nil, true)
      elseif beacon.mp3 then
        veafRadio.playToRadio(beacon.mp3, beacon.frequencies, beacon.modulations, beacon.name, beacon.coalition, nil, true)
      end
      beacon.nextRun = now + beacon.secondsBetweenRepeats
    end
  end

  --veaf.loggers.get(veafRadio.Id):trace(string.format("rescheduling in %s seconds", tostring(veafRadio.BEACONS_SCHEDULE)))
  veaf.scheduleFunction(veafRadio._runBeacons, {}, timer.getTime() + veafRadio.BEACONS_SCHEDULE)
end
-------------------------------------------------------------------------------------------------------------------------------------------------------------
-- radio utilities
-------------------------------------------------------------------------------------------------------------------------------------------------------------

-- transmit a radio message or play a mp3 file via SRS
-- Characters that let a value stop being an argument and start being a command once the
-- string reaches the Windows shell through os.execute. The double quote is the way out of
-- the argument it sits in; the separators, redirections, cmd's escape character and its
-- variable-expansion marker are what a value does once it is out. Control characters end
-- the command line outright.
--
-- These are removed rather than escaped, deliberately: cmd's quoting rules are not
-- composable, so an escaping scheme that is right for one nesting depth is wrong at the
-- next. None of them is needed to speak a sentence or name a radio station. The cost is a
-- literal ampersand in a spoken message becoming a space.
veafRadio.SHELL_UNSAFE_CHARACTERS = '[%c"&|<>%^%%]'

--- Strip everything from *value* that could break out of a quoted shell argument.
---
--- For free text that has no small legal shape -- a spoken message, a station name, a
--- file path -- where validation would have to reject legitimate input.
---
---@param value any the untrusted text, or nil
---@param what string what the value is, named in the warning
---@return string|nil the text with unsafe characters replaced by spaces, nil if value was nil
function veafRadio._shellSafeText(value, what)
  if value == nil then
    return nil
  end
  local cleaned, removed = tostring(value):gsub(veafRadio.SHELL_UNSAFE_CHARACTERS, " ")
  if removed > 0 then
    veaf.loggers.get(veafRadio.Id):warn(string.format("removed %d shell-unsafe character(s) from the SRS %s", removed, what))
  end
  return cleaned
end

--- Return *value* when it has the shape it is supposed to have, the fallback otherwise.
---
--- For the values that *do* have a small legal shape -- a frequency list, a modulation
--- list, a coalition id. Validating beats stripping here: a frequency that is not a
--- frequency is a mistake worth refusing, not text worth cleaning.
---
---@param value any the untrusted value, or nil
---@param pattern string an anchored Lua pattern the value must match
---@param fallback string used, with a warning, when the value does not match
---@param what string what the value is, named in the warning
---@return string
function veafRadio._shellSafeToken(value, pattern, fallback, what)
  local text = tostring(value or "")
  if text:match(pattern) then
    return text
  end
  veaf.loggers.get(veafRadio.Id):warn(string.format("SRS %s [%s] is not a valid %s; falling back to [%s]", what, text, what, fallback))
  return fallback
end

--- Hand the message to DCSServerBot's `srsgateway` plugin, when the bot runs this server.
---
--- The fields are passed as they are: no shell is involved, and the plugin validates them (frequencies,
--- modulations, coalition) and reads a file only from its allowed folders.
---
---@param message string|nil the text to speak (srsSay)
---@param file string|nil the sound file to play (srsPlay), when there is no message
---@param frequencies string|number "251.0,124.0", in MHz
---@param modulations string|nil "AM,FM"; the plugin's default is AM
---@param name string|nil the transmitter's name in SRS
---@param coalition number|nil 0, 1 or 2
---@param lat number|nil latitude of the transmitter, nil for no range limit
---@param lon number|nil
---@param alt number|nil metres
---@param voice string|nil a gateway voice name; the gateway's default when nil
---@return boolean true when the message went to the bot, false when the caller must use the exe
function veafRadio._transmitViaDcsServerBot(message, file, frequencies, modulations, name, coalition, lat, lon, alt, voice)
  if not veafRadio.SRS_VIA_DCSSERVERBOT or not dcsbot or not dcsbot.sendBotTable then
    return false
  end
  if message == nil and file == nil then
    return false
  end
  local msg = {
    command = message ~= nil and "srsSay" or "srsPlay",
    frequencies = frequencies ~= nil and tostring(frequencies) or nil,
    modulations = modulations ~= nil and tostring(modulations) or nil,
    coalition = tonumber(coalition),
    name = name ~= nil and tostring(name) or nil,
    lat = lat,
    lon = lon,
    alt = alt,
  }
  if message ~= nil then
    msg.text = tostring(message)
    msg.voice = voice
  else
    msg.file = tostring(file)
  end
  veaf.loggers.get(veafRadio.Id):trace(string.format("sending to DCSServerBot: %s", veaf.p(msg)))
  dcsbot.sendBotTable(msg)
  return true
end

function veafRadio._transmitViaSRS(message, file, frequencies, modulations, name, coalition, eventPos, voice)
  veaf.loggers.get(veafRadio.Id):debug(
    "transmitMessage(name=%s, coalition=%s, frequencies=%s, modulations=%s, message=%s, file=%s, voice=%s)",
    veaf.lp(name),
    veaf.lp(coalition),
    veaf.lp(frequencies),
    veaf.lp(modulations),
    veaf.lp(message),
    veaf.lp(file),
    veaf.lp(voice)
  )
  local posOption = ""
  local lat, lon, alt
  if eventPos then
    veaf.loggers.get(veafRadio.Id):trace(string.format("eventPos=%s", veaf.p(eventPos)))
    lat, lon, alt = coord.LOtoLL(eventPos)
    -- VMR-093: degrees are floating point and %d truncated them toward zero, putting the
    -- transmission up to ~111 km from the marker it was given. Altitude stays whole: it is in
    -- metres. (Lua 5.1's %d does not raise on a float, so nothing ever complained.)
    posOption = string.format("-L %.6f -O %.6f -A %d", lat, lon, alt)
  end

  if veafRadio._transmitViaDcsServerBot(message, file, frequencies, modulations, name, coalition, lat, lon, alt, voice) then
    return true
  end

  -- Everything below reaches os.execute. message, file and name come from the text of an
  -- F10 map marker, which any player can write and which no authentication gates, so they
  -- are treated as hostile.
  local contentOption = ""
  if message then
    contentOption = string.format('-t "%s"', veafRadio._shellSafeText(message, "message"))
  elseif file then
    contentOption = string.format('-i "%s"', veafRadio._shellSafeText(file, "file path"))
  else
    veaf.loggers.get(veafRadio.Id):error("no message nor file for veafRadio._transmitViaSRS()!")
    return
  end

  local l_os = os
  if not l_os and SERVER_CONFIG and SERVER_CONFIG.getModule then
    l_os = SERVER_CONFIG.getModule("os")
  end

  -- `STTS` alone is not a configuration: when the server's `SERVER_CONFIG` has no `SRS_*` keys,
  -- `veaf.lua` copies them into STTS as nil, and the community script's own default directory is "".
  -- The command below then raised on its `string.format`, inside whatever had asked for a voice —
  -- the convoy watch, on DAVID-BUREAU on 2026-10-08 (FEAT-CONVOY-UNDER-FIRE).
  local configured = STTS and STTS.DIRECTORY and STTS.DIRECTORY ~= "" and STTS.EXECUTABLE and STTS.SRS_PORT
  if l_os and STTS and not configured then
    veaf.loggers.get(veafRadio.Id):debug("SRS is not configured on this server (STTS.DIRECTORY/EXECUTABLE/SRS_PORT), nothing transmitted")
    return nil
  end

  if l_os and STTS then
    local cmd = string.format(
      'start /min "%s" "%s\\%s" %s -f %s -m %s -c %s -p %s -n "%s" %s',
      STTS.DIRECTORY,
      STTS.DIRECTORY,
      STTS.EXECUTABLE,
      contentOption,
      veafRadio._shellSafeToken(frequencies, "^[%d%.,]+$", "251", "frequencies"),
      veafRadio._shellSafeToken(modulations, "^[%a,]+$", "AM", "modulations"),
      veafRadio._shellSafeToken(coalition, "^%d+$", "0", "coalition"),
      STTS.SRS_PORT,
      veafRadio._shellSafeText(name, "station name"),
      posOption
    )
    veaf.loggers.get(veafRadio.Id):trace(string.format("executing os command %s", cmd))
    local result = l_os.execute(cmd)
    if result == nil then
      veaf.loggers.get(veafRadio.Id):warn(string.format("Nil result after executing os command %s", cmd))
    end
    return result
  end
end

-- transmit a radio message via SRS
-- `voice` (optional) names a voice of the VEAF SRS gateway; it is used only when the message goes through
-- DCSServerBot, DCS-SR-ExternalAudio.exe keeps its own default voice.
function veafRadio.transmitMessage(message, frequencies, modulations, name, coalition, eventPos, quiet, voice)
  veaf.loggers.get(veafRadio.Id):debug(
    "transmitMessage(name=%s, coalition=%s, frequencies=%s, modulations=%s, message=%s, voice=%s)",
    veaf.lp(name),
    veaf.lp(coalition),
    veaf.lp(frequencies),
    veaf.lp(modulations),
    veaf.lp(message),
    veaf.lp(voice)
  )
  if eventPos then
    veaf.loggers.get(veafRadio.Id):trace(string.format("eventPos=%s", veaf.p(eventPos)))
  end

  veafRadio._transmitViaSRS(message, nil, frequencies, modulations, name, coalition, eventPos, voice)

  if not quiet and coalition then
    trigger.action.outTextForCoalition(coalition, string.format("%s (%s) : %s", name, frequencies, message), 30)
  end
end

-- play a MP3 file via SRS
function veafRadio.playToRadio(pathToMP3, frequencies, modulations, name, coalition, eventPos, quiet)
  veaf.loggers.get(veafRadio.Id):debug(
    "playToRadio(name=%s, coalition=%s, frequencies=%s, modulations=%s, pathToMP3=%s)",
    veaf.lp(name),
    veaf.lp(coalition),
    veaf.lp(frequencies),
    veaf.lp(modulations),
    veaf.lp(pathToMP3)
  )
  if eventPos then
    veaf.loggers.get(veafRadio.Id):trace(string.format("eventPos=%s", veaf.p(eventPos)))
  end

  veafRadio._transmitViaSRS(nil, pathToMP3, frequencies, modulations, name, coalition, eventPos)

  if not quiet and coalition then
    trigger.action.outTextForCoalition(coalition, veaf.t("radio.playing_format", name, frequencies, pathToMP3), 30)
  end
end

-------------------------------------------------------------------------------------------------------------------------------------------------------------
-- user menus
-------------------------------------------------------------------------------------------------------------------------------------------------------------

function veafRadio.createUserMenu(configuration, groupId)
  veaf.loggers.get(veafRadio.Id):debug("veafRadio.createUserMenu(groupId=%s, configuration=%s)", veaf.lp(groupId), veaf.lp(configuration))

  -- Accept a DCS group NAME (string) as well as a numeric group id. YAML-declared
  -- menus reference the Mission Master group by name (ADR 0011); resolve it to an
  -- id here. An unknown name falls back to a global menu (logged, not fatal).
  if type(groupId) == "string" then
    local group = Group.getByName(groupId)
    if group then
      groupId = group:getID()
    else
      veaf.loggers.get(veafRadio.Id):warn("createUserMenu: no group named %s, menu will be global", veaf.p(groupId))
      groupId = nil
    end
  end

  local function _recursivelyCreateMenu(configuration, parentMenu)
    veaf.loggers
      .get(veafRadio.Id)
      :trace("_recursivelyCreateMenu(configuration=%s, parentMenu=%s)", veaf.lp(configuration), veaf.lp(parentMenu))
    local result

    for _, item in pairs(configuration) do
      local itemType = item[1]
      veaf.loggers.get(veafRadio.Id):trace("itemType = [%s]", veaf.lp(itemType))
      local name = item[2]
      veaf.loggers.get(veafRadio.Id):trace("name = [%s]", veaf.lp(name))
      if itemType == "menu" then
        -- this is a menu with a content
        local content = item[3]
        veaf.loggers.get(veafRadio.Id):trace("content = [%s]", veaf.lp(content))

        veaf.loggers.get(veafRadio.Id):trace("creating menu name=%s", veaf.lp(name))
        if groupId ~= nil then
          result = missionCommands.addSubMenuForGroup(groupId, name, parentMenu)
        else
          result = missionCommands.addSubMenu(name, parentMenu)
        end
        -- recurse if needed
        if content ~= nil and #content > 0 then
          _recursivelyCreateMenu(content, result)
        end
      else
        -- this is a command with a function
        local aFunction = item[3]
        veaf.loggers.get(veafRadio.Id):trace("aFunction = [%s]", veaf.lp(aFunction))
        local parameters = item[4]
        veaf.loggers.get(veafRadio.Id):trace("parameters = [%s]", veaf.lp(parameters))

        if itemType == "securedcommand" then
          -- Same mechanism as the builder's secured commands (REVIEW-SECURITY-LAYER ticket 01): the
          -- group id is captured at registration, and _proxyMethod compares that group's level to
          -- what the command requires. Without a group there is no identity, and _proxyMethod
          -- refuses every click — posted anyway, and said here, rather than turned into an open
          -- command in silence (FIX-SCRATCH-MISSION-FINDINGS ticket 22).
          if groupId == nil then
            veaf.loggers.get(veafRadio.Id):warn("secured command %s posted without a group: it will refuse every click", veaf.p(name))
          end
          parameters = { method = aFunction, parameters = parameters, groupId = groupId }
          aFunction = veafRadio._proxyMethod
          name = "+" .. name
        end

        veaf.loggers.get(veafRadio.Id):trace("creating command name=%s", veaf.lp(name))
        if groupId ~= nil then
          missionCommands.addCommandForGroup(groupId, name, parentMenu, aFunction, parameters)
        else
          missionCommands.addCommand(name, parentMenu, aFunction, parameters)
        end
      end
    end
  end

  _recursivelyCreateMenu(configuration, nil)
end

-- helper functions for user menus
function veafRadio.menu(name, ...)
  return {
    "menu",
    name,
    { ... },
  }
end

function veafRadio.command(name, aFunction, parameters)
  return {
    "command",
    name,
    aFunction,
    parameters,
  }
end

--- A command only a pilot with the required security level can run — needs a per-group menu.
function veafRadio.securedCommand(name, aFunction, parameters)
  return {
    "securedcommand",
    name,
    aFunction,
    parameters,
  }
end

function veafRadio.mainmenu(...)
  return { ... }
end

-------------------------------------------------------------------------------------------------------------------------------------------------------------
-- initialisation
-------------------------------------------------------------------------------------------------------------------------------------------------------------

function veafRadio.initialize(skipHelpMenus, dontCreateMenus)
  -- Resolve the root title now that the mission's language is known (see the declaration above).
  veafRadio.radioMenu.title = veaf.t(veafRadio.RadioMenuName)
  -- Find the path of the SRS radio configuration script
  -- We're going to need it to define :
  --  STTS.DIRECTORY
  --- STTS.SRS_PORT
  local srsConfigPath = nil

  local l_lfs = lfs
  if not l_lfs and SERVER_CONFIG and SERVER_CONFIG.getModule then
    l_lfs = SERVER_CONFIG.getModule("lfs")
  end

  if l_lfs then
    srsConfigPath = l_lfs.writedir() .. "\\DCS-SimpleRadio-Standalone\\SRS_for_scripting_config.lua"
    veaf.loggers.get(veafRadio.Id):debug(string.format("srsConfigPath = %s", tostring(srsConfigPath)))
    --local test = l_lfs.currentdir()
    --veaf.loggers.get(veafRadio.Id):debug(string.format("test = %s", tostring(test)))
    if srsConfigPath then
      local fileAttrs = l_lfs.attributes(srsConfigPath)
      if fileAttrs then
        -- execute the script
        local file = loadfile(srsConfigPath)
        if file then
          file()
          veaf.loggers.get(veafRadio.Id):info("SRS configuration file loaded")
          if STTS and veaf.isEnabled("stts") then
            STTS.MP3_FOLDER = l_lfs.writedir() .. "\\..\\..\\Music"
            veaf.loggers.get(veafRadio.Id):trace(string.format("STTS.SRS_PORT = %s", tostring(STTS.SRS_PORT)))
            veaf.loggers.get(veafRadio.Id):trace(string.format("STTS.DIRECTORY = %s", tostring(STTS.DIRECTORY)))
            veaf.loggers.get(veafRadio.Id):trace(string.format("STTS.EXECUTABLE = %s", tostring(STTS.EXECUTABLE)))
          end
        else
          veaf.loggers.get(veafRadio.Id):warn(string.format("Error while loading SRS configuration file [%s]", srsConfigPath))
        end
      else
        veaf.loggers
          .get(veafRadio.Id)
          :debug(string.format("SRS configuration file not found [%s] - SRS integration disabled", srsConfigPath))
      end
    end
  end

  veafRadio.skipHelpMenus = skipHelpMenus or false
  veafRadio.dontCreateMenus = dontCreateMenus or false

  -- Build the initial radio menu
  veafRadio.refreshRadioMenu(false)
  --veaf.scheduleFunction(veafRadio._refreshRadioMenu,{},timer.getTime()+15) --TODO check if this is still needed (commented out when added the BIRTH event handler)

  -- add marker change event handler
  -- L1: this path transmits audio on a radio frequency, which is spammable. Had no check at
  -- all before SECREV-2 -- the two isAuthenticated tests in this module guard the F10 menu,
  -- not the marker. Level chosen by David.
  veafCommands.registerCommandHandler(function(pos, event, bypass, fromMarker, groups, route)
    -- veafRadio uses raw (non-inverted) coalition — pass event.coalition directly
    return veafRadio.executeCommand(pos, event.text, event.coalition, bypass)
  end, veafCommands.PRIORITY_RADIO, "SENIOR_PILOT", veafRadio.Keyphrase)

  -- add human birth event handler
  veafEventHandler.addCallback("veafRadio.eventHandler", { "S_EVENT_BIRTH", "S_EVENT_PLAYER_ENTER_UNIT" }, veafRadio.onBirthEvent)
  veafEventHandler.addCallback("veafRadio.leaveHandler", {
    "S_EVENT_PLAYER_LEAVE_UNIT",
    "S_EVENT_PILOT_DEAD",
    "S_EVENT_EJECTION",
    "S_EVENT_CRASH",
    "S_EVENT_DEAD",
    "S_EVENT_UNIT_LOST",
  }, veafRadio.onLeaveEvent)

  -- start the beacons
  veafRadio._runBeacons()
end

veaf.loggers.get(veafRadio.Id):info(veaf.loggers.get(veafRadio.Id):getVersionInfo())

veaf.registerModule(veafRadio.Id, function()
  local cfg = veaf.getConfig(veafRadio.Id)
  veafRadio.initialize(cfg.skipHelpMenus, cfg.dontCreateMenus)
end, { enable = true, skipHelpMenus = false, dontCreateMenus = false }, 30)
