------------------------------------------------------------------
-- VEAF shortcuts supporting functions for DCS World
-- By zip (2020)
--
-- Features:
-- ---------
-- * This module offers support for commands aliases and radio menu shortcuts
--
-- See the documentation : https://veaf.github.io/documentation/
------------------------------------------------------------------

veafShortcuts = {}

-------------------------------------------------------------------------------------------------------------------------------------------------------------
-- Global settings. Stores the script constants
-------------------------------------------------------------------------------------------------------------------------------------------------------------

--- Identifier. All output in DCS.log will start with this.
veafShortcuts.Id = "SHORTCUTS"

-- trace level, specific to this module
--veafShortcuts.LogLevel = "trace"

veaf.loggers.new(veafShortcuts.Id, veafShortcuts.LogLevel)

veafShortcuts.AliasStarter = "-"

veafShortcuts.RemoteCommandParser = "([a-zA-Z0-9:\\.-]+)%s(.*)"

-------------------------------------------------------------------------------------------------------------------------------------------------------------
-- Do not change anything below unless you know what you are doing!
-------------------------------------------------------------------------------------------------------------------------------------------------------------

-- Aliases list (table of VeafAlias objects)
veafShortcuts.aliases = {}

-------------------------------------------------------------------------------------------------------------------------------------------------------------
-- Utility methods
-------------------------------------------------------------------------------------------------------------------------------------------------------------

-------------------------------------------------------------------------------------------------------------------------------------------------------------
-- What a player may type after a security-bypassing alias (FEAT-BFR-V6-SUPPORT ticket 01)
--
-- An alias that bypasses security appends whatever follows it to its own command, and the whole goes down the module
-- chain with the bypass flag. So the trailing text must only TUNE the alias's effect, never change its nature: each
-- bypassing alias declares the options it admits (`VeafAlias:setAllowedOptions`), each with a strict value form, and
-- anything else refuses the marker whole. Ported from BFR's `veafPatches.lua` (Sharko), where it ran on VMCT 5.
-------------------------------------------------------------------------------------------------------------------------------------------------------------

--- Value forms an admitted option can take: an anchored Lua pattern, or the set of admitted values (lower case).
--- `setAllowedOptions` names one of these, or gives a pattern of its own.
veafShortcuts.OptionForms = {
  color = { red = true, green = true, orange = true, blue = true, white = true },
  -- a signal flare's colours, not a smoke's (veafSpawnEffects)
  flareColor = { red = true, green = true, white = true, yellow = true },
  laser = "^%d%d%d%d$",
  frequency = "^%d+%.?%d*$",
  modulation = { am = true, fm = true },
  integer = "^%d+$",
  tacanChannel = "^%d%d?%d?$",
  -- metres around the marker, 0 to 999: no sign, no decimal, no random "1-5" form
  radius999 = "^%d%d?%d?$",
  tacanBand = { x = true, y = true },
  morseCode = "^%w%w?%w?%w?$",
  flag = "^$",
}

--- Allowed-options value meaning "a free name without a comma" (`-point`).
veafShortcuts.ALLOW_NAME = "name"

--- The VEAF command keywords, derived at each call from every global table's `*Keyphrase` fields, so that a keyword a
--- module adds later is refused without touching this list.
function veafShortcuts.commandKeywords()
  local keywords = {}
  for tableName, t in pairs(_G) do
    if type(tableName) == "string" and type(t) == "table" then
      for field, value in pairs(t) do
        if type(field) == "string" and type(value) == "string" and value ~= "" and field:sub(-9) == "Keyphrase" then
          keywords[value:lower()] = true
        end
      end
    end
  end
  return keywords
end

--- Why the text typed after a bypassing alias is refused, or nil when it is admitted.
--- @return string|nil reason a FIXED reason, never a piece of the typed text (it may carry a password)
--- @return string|nil message the message for the player
function veafShortcuts.refusedRemainder(alias, remainder)
  if type(remainder) ~= "string" or not remainder:find("[^%s,]") then
    return nil
  end
  local name = alias:getName()
  local lower = remainder:lower()
  for keyword, _ in pairs(veafShortcuts.commandKeywords()) do
    if lower:find(keyword, 1, true) then
      return "command keyword", veaf.t("shortcuts.refused_keyword", name)
    end
  end
  local allowed = alias:getAllowedOptions()
  if allowed == veafShortcuts.ALLOW_NAME then
    if remainder:find(",", 1, true) then
      return "comma in a name", veaf.t("shortcuts.refused_name_comma", name)
    end
    return nil
  end
  if type(allowed) ~= "table" then
    return "no option admitted", veaf.t("shortcuts.refused_no_option", name)
  end
  -- Split like the spawn parser: segments separated by ",", key = first word, value = the rest of the segment.
  for segment in remainder:gmatch("[^,]+") do
    local s = segment:match("^%s*(.-)%s*$")
    if s ~= "" then
      local key, value = s:match("^(%S+)%s+(.*)$")
      if not key then
        key, value = s, ""
      end
      local form = allowed[key:lower()]
      if type(form) == "string" and veafShortcuts.OptionForms[form] then
        form = veafShortcuts.OptionForms[form]
      end
      local admitted
      if type(form) == "table" then
        admitted = form[value:lower()] == true
      elseif type(form) == "string" then
        admitted = value:find(form) ~= nil
      end
      if not admitted then
        local options = {}
        for option, _ in pairs(allowed) do
          table.insert(options, option)
        end
        table.sort(options)
        return "option or value not admitted", veaf.t("shortcuts.refused_options", name, table.concat(options, ", "))
      end
    end
  end
  return nil
end

--- Tell the author of marker `markId`, and him only. Never a global message: the coalition the alias chain carries is
--- the ENEMY of the author's (a marker spawns for the other side). Returns true when a message left.
--- A command typed on the website has no mark: its answer carries the refusal (`veaf.commandJournal`).
function veafShortcuts.tellMarkerAuthor(markId, text)
  if veaf.commandJournal and type(markId) == "number" and markId < 0 then
    veaf.commandJournal.refused = text
    return true
  end
  local ok, panels = pcall(world.getMarkPanels)
  if ok and type(panels) == "table" then
    for _, panel in pairs(panels) do
      if type(panel) == "table" and panel.idx ~= nil and panel.idx == markId then
        if panel.initiator then
          local okId, unitId = pcall(function()
            return panel.initiator:getID()
          end)
          if okId and unitId then
            return pcall(trigger.action.outTextForUnit, unitId, text, 10)
          end
        end
        local groupId = tonumber(panel.groupID)
        if groupId and groupId > 0 then
          return pcall(trigger.action.outTextForGroup, groupId, text, 10)
        end
      end
    end
  end
  veaf.loggers.get(veafShortcuts.Id):warn("cannot tell the author of marker %s that it was refused", veaf.p(markId))
  return false
end

-------------------------------------------------------------------------------------------------------------------------------------------------------------
-- VeafAlias object
-------------------------------------------------------------------------------------------------------------------------------------------------------------
VeafAlias = {}

function VeafAlias:new(objectToCopy)
  local objectToCreate = objectToCopy or {} -- create object if user does not provide one
  setmetatable(objectToCreate, self)
  self.__index = self

  -- init the new object

  -- name
  objectToCreate.name = nil
  -- description
  objectToCreate.description = nil
  -- if true, the alias is internal (auth, debug) and is NOT offered to a mission maker:
  -- veaf_shortcuts_scanner.py greps `:setHidden(true)` out of this file to build the list the
  -- `list_shortcuts` MCP action serves to an AI assistant. (Its original consumer, the
  -- veafShortcuts F10 radio menu, was deleted in ca962e4b — June 2021.)
  objectToCreate.hidden = false
  -- the command that must be substituted to the alias
  objectToCreate.veafCommand = nil
  -- list of parameters that will be randomized if not present
  objectToCreate.randomParameters = {}
  -- if TRUE, security is bypassed
  objectToCreate.bypassSecurity = false
  -- what a player may type after a bypassing alias: { [option] = form }, veafShortcuts.ALLOW_NAME, or nil (nothing)
  objectToCreate.allowedOptions = nil
  -- if set, the alias will actually be a batch of aliases to execute in order
  objectToCreate.batchAliases = nil
  -- if set, the alias is password protected with a specific password
  objectToCreate.password = nil
  -- if set, we'll consider that the alias ends with a comma (to easily add the first parameter)
  objectToCreate.endsWithComma = true
  -- if set, a key of veafCommands.SECURITY_CHECKS: the level this alias runs at, in place of the level
  -- the handler its command reaches declares (FIX-ALIAS-SKIPS-HANDLER-LEVEL)
  objectToCreate.securityLevel = nil

  return objectToCreate
end

---
--- setters and getters
---

function VeafAlias:setName(value)
  veaf.loggers.get(veafShortcuts.Id):trace(string.format("VeafAlias[%s]:setName([%s])", veaf.p(self.name) or "", value or ""))
  self.name = value
  return self
end

function VeafAlias:getName()
  return self.name
end

function VeafAlias:setVeafCommand(value)
  veaf.loggers.get(veafShortcuts.Id):trace(string.format("VeafAlias[%s]:setVeafCommand([%s])", veaf.p(self.name), value or ""))
  self.veafCommand = value
  return self
end

function VeafAlias:getVeafCommand()
  return self.veafCommand
end

function VeafAlias:setEndsWithComma(value)
  veaf.loggers.get(veafShortcuts.Id):trace(string.format("VeafAlias[%s]:setEndsWithComma([%s])", veaf.p(self.name), tostring(value)))
  self.endsWithComma = value
  return self
end

function VeafAlias:isEndsWithComma()
  return self.endsWithComma
end

function VeafAlias:addRandomParameter(name, low, high)
  veaf.loggers
    .get(veafShortcuts.Id)
    :trace(string.format("VeafAlias[%s]:addRandomParameter([%s], %s, %s)", veaf.p(self.name), name or "", low or "", high or ""))
  table.insert(self.randomParameters, { name = name, low = low or 1, high = high or 6 })
  return self
end

function VeafAlias:getRandomParameters()
  return self.randomParameters
end

function VeafAlias:dontEndWithComma()
  veaf.loggers.get(veafShortcuts.Id):trace(string.format("VeafAlias[%s]:dontEndWithComma()", veaf.p(self.name)))
  self:setEndsWithComma(false)
  return self
end

function VeafAlias:setDescription(value)
  veaf.loggers.get(veafShortcuts.Id):trace(string.format("VeafAlias[%s]:setDescription([%s])", veaf.p(self.name), value or ""))
  self.description = value
  return self
end

function VeafAlias:getDescription()
  return self.description
end

function VeafAlias:setBypassSecurity(value)
  veaf.loggers.get(veafShortcuts.Id):trace(string.format("VeafAlias[%s]:setBypassSecurity([%s])", veaf.p(self.name), tostring(value) or ""))
  self.bypassSecurity = value
  return self
end

function VeafAlias:isBypassSecurity()
  return self.bypassSecurity
end

--- Run this alias at `value` (a key of `veafCommands.SECURITY_CHECKS`) rather than at the level of the
--- handler its command reaches. For an alias whose level was decided apart from its module's: the level
--- is then written on the alias instead of being inherited, or leaked.
function VeafAlias:setSecurityLevel(value)
  self.securityLevel = value
  return self
end

--- Declare what a player may type after this alias when it bypasses security.
--- @param value table|string `{ [option] = form }`, a form being a `veafShortcuts.OptionForms` name, a set of values or
---        an anchored Lua pattern; or `veafShortcuts.ALLOW_NAME` for a free name without a comma
function VeafAlias:setAllowedOptions(value)
  self.allowedOptions = value
  return self
end

function VeafAlias:getAllowedOptions()
  return self.allowedOptions
end

function VeafAlias:setHidden(value)
  veaf.loggers.get(veafShortcuts.Id):trace(string.format("VeafAlias[%s]:setHidden([%s])", veaf.p(self.name), tostring(value) or ""))
  self.hidden = value
  return self
end

function VeafAlias:isHidden()
  return self.hidden
end

function VeafAlias:setBatchAliases(value)
  veaf.loggers.get(veafShortcuts.Id):trace("VeafAlias[%s]:setBatchAliases([%s])", veaf.lp(self.name), veaf.lp(value))
  self.batchAliases = value
  -- by default, batches are hidden and have a L1 password
  self:setPassword(veafSecurity.PASSWORD_L1)
  self:setHidden(true)
  return self
end

function VeafAlias:getBatchAliases()
  return self.batchAliases
end

function VeafAlias:setPassword(value)
  veaf.loggers.get(veafShortcuts.Id):trace("VeafAlias[%s]:setPassword([%s])", veaf.lp(self.name), veaf.lp(value))
  self.password = {}
  self.password[value] = true
  return self
end

function VeafAlias:hasPassword(value)
  return self.password and self.password[value]
end

--- The level an alias runs at (FIX-ALIAS-SKIPS-HANDLER-LEVEL): the one it declares, else the one the
--- dispatcher enforces for the handler its command reaches, found by that handler's keyphrase.
---
--- Matched on the alias's own command, which the mission maker wrote, and at its start: the text a player
--- types after the alias cannot lend it another handler's level. A handler that checks itself
--- (`SECURITY_HANDLED`, e.g. veafSpawn per command, veafCasMission) or declares no keyphrase gives none.
--- @return string|nil a key of veafCommands.SECURITY_CHECKS, or nil when no level applies here
function veafShortcuts.securityLevelFor(alias)
  if alias.securityLevel then
    return alias.securityLevel
  end
  local command = (alias:getVeafCommand() or ""):lower()
  for _, entry in ipairs(veafCommands.commandHandlers) do
    if entry.keyphrase and entry.security ~= veafCommands.SECURITY_HANDLED and command:sub(1, #entry.keyphrase) == entry.keyphrase then
      return entry.security
    end
  end
  return nil
end

--- Executer l'alias, en descendant la chaine des modules.
---
--- Deux coalitions, et c'est le coeur de FIX-ALIAS-CHAIN-HANDS-THE-WRONG-COALITION :
---
--- * `coalition` est celle du SPAWN. Depuis un marqueur, c'est l'adverse : un `-shilka` pose un ennemi.
--- * `requesterCoalition` est celle du PILOTE qui a pose le marqueur.
---
--- Le point d'entree ne passait que la premiere, a tout le monde. `veafGroundAI` la recevait et cherchait
--- un groupe *allie* du mauvais cote : `-arty1` posait une batterie bleue (country USA) puis cherchait du
--- rouge autour du marqueur, et repondait "no allied group within 250m". Le meme ordre tape a la main
--- marchait, parce que ce chemin-la calcule la coalition depuis celle du joueur. Mesure en jeu le
--- 2026-08-25.
---
--- @param requesterCoalition number|nil la coalition du demandeur ; a defaut on retombe sur `coalition`
--- `scripted` says a script asked rather than a person; when nil, a bypassed security means it, as before.
--- It travels apart from `bypassSecurity` because a batch alias bypasses the check it has already made for
--- the person who dropped it: what it spawns is still that person's, and paid (FEAT-DYNAMIC-CAMPAIGN ticket 14).
function VeafAlias:execute(
  remainingCommand,
  position,
  coalition,
  markId,
  bypassSecurity,
  spawnedGroups,
  route,
  requesterCoalition,
  scripted
)
  if scripted == nil then
    scripted = bypassSecurity
  end
  local function logDebug(message)
    veaf.loggers.get(veafShortcuts.Id):debug(message)
    return true
  end

  veaf.loggers.get(veafShortcuts.Id):trace(string.format("markId=[%s]", veaf.p(markId)))

  -- A player's marker behind a bypassing alias: only the options this alias admits (FEAT-BFR-V6-SUPPORT ticket 01).
  -- Not for a script (`bypassSecurity`: design-time text), nor when the mission switched security off.
  if not bypassSecurity and self:isBypassSecurity() and not veafSecurity.isSecurityDisabled() then
    local reason, message = veafShortcuts.refusedRemainder(self, remainingCommand)
    if reason then
      veaf.loggers.get(veafShortcuts.Id):warn("alias [%s] refused (%s)", veaf.p(self:getName()), reason)
      veafShortcuts.tellMarkerAuthor(markId, message)
      return false
    end
  end

  local command = self:getVeafCommand()
  for _, parameter in pairs(self:getRandomParameters()) do
    veaf.loggers.get(veafShortcuts.Id):trace(string.format("randomizing [%s]", parameter.name or ""))
    local value = math.random(parameter.low, parameter.high)
    veaf.loggers.get(veafShortcuts.Id):trace(string.format("got [%d]", value))
    command = string.format("%s, %s %d", command, parameter.name, value)
  end
  if self:isEndsWithComma() then
    veaf.loggers.get(veafShortcuts.Id):trace("adding a comma")
    command = command .. ", "
  end

  local _bypassSecurity = bypassSecurity or self:isBypassSecurity()

  local command = command .. (remainingCommand or "")
  veaf.loggers.get(veafShortcuts.Id):trace(string.format("command = [%s]", command or ""))

  if
    logDebug("checking in veafShortcuts")
    and veafShortcuts.executeCommand(
      position,
      command,
      coalition,
      markId,
      _bypassSecurity,
      spawnedGroups,
      route,
      requesterCoalition,
      scripted
    )
  then
    return true
  elseif
    logDebug("checking in veafSpawn")
    -- `_bypassSecurity` for security, plain `bypassSecurity` for silence, and the difference is the whole
    -- of FIX-SPAWN-BYPASSSECURITY-AS-SILENT. `_bypassSecurity` has the alias's own flag OR'd in just
    -- above, which is right for skipping a password check and wrong for deciding whether to speak: an
    -- alias like `-tacan` sets that flag, and a pilot who drops the marker is still a pilot waiting for
    -- an answer. `bypassSecurity` arrives unmodified from veafCommands, where it means "a script asked".
    and veafSpawn.executeCommand(
      position,
      command,
      coalition,
      markId,
      _bypassSecurity,
      spawnedGroups,
      nil,
      nil,
      route,
      true, -- allowStartDelay: honour `delayed N`, like the _spawn handler (FIX-DCS-CHECKS ticket 04)
      requesterCoalition, -- who to answer: a refused paid spawn tells the pilot who asked (FEAT-DYNAMIC-CAMPAIGN ticket 14)
      scripted
    )
  then
    return true
  elseif
    logDebug("checking in veafNamedPoints")
    and veafNamedPoints.executeCommand(position, { text = command, coalition = -1 }, _bypassSecurity)
  then
    return true
  elseif
    logDebug("checking in veafCasMission")
    -- The marker id where the module expects it: `_bypassSecurity` used to go there, so the module looked
    -- for the author of mark `false` and asked every pilot for the password (FEAT-SPAWN-OWNERSHIP-DESPAWN).
    and veafCasMission.executeCommand(position, command, coalition, markId, _bypassSecurity, spawnedGroups)
  then
    return true
  elseif logDebug("checking in veafSecurity") and veafSecurity.executeCommand(position, command, _bypassSecurity) then
    return true
  elseif logDebug("checking in veafMove") and veafMove.executeCommand(position, command, _bypassSecurity) then
    return true
  elseif logDebug("checking in veafRadio") and veafRadio.executeCommand(position, command, coalition, _bypassSecurity) then
    return true
  -- La coalition du DEMANDEUR : ce module cherche les groupes du pilote, pas ceux qu'on fait apparaitre
  -- contre lui. Tous les autres appels de cette chaine gardent `coalition`, celle du spawn.
  elseif
    logDebug("checking in veafGroundAI")
    and veafGroundAI.executeCommand(position, command, requesterCoalition or coalition, _bypassSecurity)
  then
    return true
  -- VMR-130: veafRemote had a marker command here (`_remote`). It has been removed — it read a
  -- `monitoredCommands` table that nothing had been able to fill since the SLMOD bridge was
  -- deleted in 2021, so it could only ever refuse. Remote execution goes through the server hook
  -- and `veafRemote.executeCommandFromRemote`, not through a marker.
  else
    return false
  end
end

---
--- other methods
---

-------------------------------------------------------------------------------------------------------------------------------------------------------------
-- Alias parameter parsing
-------------------------------------------------------------------------------------------------------------------------------------------------------------

--- The parameters an alias command carries, read by `veaf.parseMarkerText`.
---
--- REFACTOR-MARKER-PARSER ticket 03, group B. This loop was written out **three times** in this
--- file, and two of the three were identical but for the name of one local (`missionName` versus
--- `zoneName`) — the clearest illustration in the codebase of why this lot exists. One spec now.
---
--- There is no keyphrase to detect here: an alias's remaining command is always parsed, so a
--- single always-matching descriptor stands in for the sub-verb chain the other modules have.
veafShortcuts.AliasParameterSpec = {
  defaults = function(options)
    options.silent = false
    options.name = nil
    options.password = nil
  end,
  commands = { { match = "" } },
  parameters = {
    { keys = { "silent" }, apply = veaf.markerRules.flag("silent") },
    { keys = { "name" }, apply = veaf.markerRules.text("name") },
    { keys = { "password" }, apply = veaf.markerRules.text("password") },
  },
  valueWhenAbsent = "",
}

--- Extract `silent`, `name` and `password` from an alias command.
---
--- Always returns a table, so callers can read the fields without a nil check. A non-string
--- command yields the defaults rather than raising, which the `ExecuteAlias` call site relied on
--- not happening: it passed `remainingCommand` straight to `veaf.split`, so a nil there used to
--- raise.
--- @param command the alias command text
--- @return table with `silent`, `name` and `password`
function veafShortcuts.parseAliasParameters(command)
  local _options = veaf.parseMarkerText(command, veafShortcuts.AliasParameterSpec)
  if not _options then
    -- Seed from the spec rather than repeating its defaults here: two copies of the same list is
    -- what this whole lot exists to remove, and they would drift the first time one changed.
    _options = {}
    veafShortcuts.AliasParameterSpec.defaults(_options)
  end
  return _options
end

-------------------------------------------------------------------------------------------------------------------------------------------------------------
-- VeafAliasForCombatMission object
-------------------------------------------------------------------------------------------------------------------------------------------------------------
VeafAliasForCombatMission = {}
VeafAliasForCombatMission.__index = VeafAliasForCombatMission

function VeafAliasForCombatMission:new()
  local self = setmetatable(veaf.deepCopy(VeafAlias:new()), VeafAliasForCombatMission)
  self:setPassword(veafSecurity.PASSWORD_L1)
  self:setHidden(true)
  return self
end

setmetatable(VeafAliasForCombatMission, { __index = VeafAlias })

---
--- overloaded members
---

function VeafAliasForCombatMission:execute(remainingCommand, position, coalition, markId, bypassSecurity, spawnedGroups)
  veaf.loggers.get(veafShortcuts.Id):trace("VeafAliasForCombatMission[%s]:execute([%s])", veaf.lp(self.name), veaf.lp(remainingCommand))

  local command = self:getVeafCommand()
  for _, parameter in pairs(self:getRandomParameters()) do
    veaf.loggers.get(veafShortcuts.Id):trace(string.format("randomizing [%s]", parameter.name or ""))
    local value = math.random(parameter.low, parameter.high)
    veaf.loggers.get(veafShortcuts.Id):trace(string.format("got [%d]", value))
    command = string.format("%s, %s %d", command, parameter.name, value)
  end
  if self:isEndsWithComma() then
    veaf.loggers.get(veafShortcuts.Id):trace("adding a comma")
    command = command .. ", "
  end

  local _bypassSecurity = bypassSecurity or self:isBypassSecurity()

  local command = command .. (remainingCommand or "")
  veaf.loggers.get(veafShortcuts.Id):trace("command=%s", veaf.lp(command))

  local _options = veafShortcuts.parseAliasParameters(command)
  local silent = _options.silent
  local missionName = _options.name
  local password = _options.password

  if not (bypassSecurity or veafSecurity.isKnownPilot(markId)) then
    veaf.loggers.get(veafShortcuts.Id):trace("password=%s", veaf.lp(password))
    local hash = nil
    if password then
      hash = sha1.hex(password)
    end
    if not (self:hasPassword(hash)) then
      veaf.loggers.get(veafShortcuts.Id):warn("You have to give the correct alias password for %s to do this", self:getName())
      trigger.action.outText(veaf.t("security.use_password", "alias"), 5)
      return false
    end
  end

  veaf.loggers.get(veafShortcuts.Id):trace("missionName=%s", veaf.lp(missionName))
  veaf.loggers.get(veafShortcuts.Id):trace("silent=%s", veaf.lp(silent))

  if not missionName or #missionName == 0 then
    local msg = string.format("VeafAliasForCombatMission: mission name is mandatory")
    veaf.loggers.get(veafShortcuts.Id):warn(msg)
    trigger.action.outText(veaf.t("shortcuts.combatmission_name_mandatory"), 5)
    return false
  end

  local mission = veafCombatMission.GetMission(missionName)
  if not mission then
    local msg = string.format("VeafAliasForCombatMission: mission %s does not exist", veaf.p(missionName))
    veaf.loggers.get(veafShortcuts.Id):warn(msg)
    trigger.action.outText(veaf.t("shortcuts.combatmission_not_found", veaf.p(missionName)), 5)
    return false
  end

  --veaf.loggers.get(veafShortcuts.Id):trace("mission=%s", veaf.p(mission))

  if command:lower():sub(1, 5) == "start" then
    local result = veafCombatMission.ActivateMission(missionName, silent)
    return result
  elseif command:lower():sub(1, 4) == "stop" then
    local result = veafCombatMission.DesactivateMission(missionName, silent)
    return result
  end
end

-------------------------------------------------------------------------------------------------------------------------------------------------------------
-- VeafAliasForCombatZone object
-------------------------------------------------------------------------------------------------------------------------------------------------------------
VeafAliasForCombatZone = VeafAlias:new()

function VeafAliasForCombatZone:new(objectToCopy)
  local objectToCreate = objectToCopy or {} -- create object if user does not provide one
  setmetatable(objectToCreate, self)
  self.__index = self

  -- init the new object
  self:setPassword(veafSecurity.PASSWORD_L1)
  self:setHidden(true)

  return objectToCreate
end

---
--- overloaded members
---

function VeafAliasForCombatZone:execute(remainingCommand, position, coalition, markId, bypassSecurity, spawnedGroups)
  veaf.loggers.get(veafShortcuts.Id):trace("VeafAliasForCombatZone[%s]:execute([%s])", veaf.lp(self.name), veaf.lp(remainingCommand))

  local command = self:getVeafCommand()
  for _, parameter in pairs(self:getRandomParameters()) do
    veaf.loggers.get(veafShortcuts.Id):trace(string.format("randomizing [%s]", parameter.name or ""))
    local value = math.random(parameter.low, parameter.high)
    veaf.loggers.get(veafShortcuts.Id):trace(string.format("got [%d]", value))
    command = string.format("%s, %s %d", command, parameter.name, value)
  end
  if self:isEndsWithComma() then
    veaf.loggers.get(veafShortcuts.Id):trace("adding a comma")
    command = command .. ", "
  end

  local _bypassSecurity = bypassSecurity or self:isBypassSecurity()

  local command = command .. (remainingCommand or "")
  veaf.loggers.get(veafShortcuts.Id):trace("command=%s", veaf.lp(command))

  local _options = veafShortcuts.parseAliasParameters(command)
  local silent = _options.silent
  local zoneName = _options.name
  local password = _options.password

  if not (bypassSecurity or veafSecurity.isKnownPilot(markId)) then
    veaf.loggers.get(veafShortcuts.Id):trace("password=%s", veaf.lp(password))
    local hash = nil
    if password then
      hash = sha1.hex(password)
    end
    if not (self:hasPassword(hash)) then
      veaf.loggers.get(veafShortcuts.Id):warn("You have to give the correct alias password for %s to do this", self:getName())
      trigger.action.outText(veaf.t("security.use_password", "alias"), 5)
      return false
    end
  end

  veaf.loggers.get(veafShortcuts.Id):trace("zoneName=%s", veaf.lp(zoneName))
  veaf.loggers.get(veafShortcuts.Id):trace("silent=%s", veaf.lp(silent))

  if not zoneName or #zoneName == 0 then
    local msg = string.format("VeafAliasForCombatZone: zone name is mandatory")
    veaf.loggers.get(veafShortcuts.Id):warn(msg)
    trigger.action.outText(veaf.t("shortcuts.combatzone_name_mandatory"), 5)
    return false
  end

  local zone = veafCombatZone.GetZone(zoneName)
  if not zone then
    local msg = string.format("VeafAliasForCombatZone: zone %s does not exist", veaf.p(zoneName))
    veaf.loggers.get(veafShortcuts.Id):warn(msg)
    trigger.action.outText(veaf.t("shortcuts.combatzone_not_found", veaf.p(zoneName)), 5)
    return false
  end

  --veaf.loggers.get(veafShortcuts.Id):trace("zone=%s", veaf.p(zone))

  if command:lower():sub(1, 5) == "start" then
    local result = veafCombatZone.ActivateZone(zoneName, silent)
    return result
  elseif command:lower():sub(1, 4) == "stop" then
    local result = veafCombatZone.DesactivateZone(zoneName, silent)
    return result
  end
end

-------------------------------------------------------------------------------------------------------------------------------------------------------------
-- global functions
-------------------------------------------------------------------------------------------------------------------------------------------------------------

-- search for an alias
function veafShortcuts.GetAlias(aliasName)
  veaf.loggers.get(veafShortcuts.Id):debug(string.format("veafShortcuts.GetAlias([%s])", aliasName or ""))
  veaf.loggers.get(veafShortcuts.Id):debug(string.format("Searching for alias with name [%s]", aliasName))

  -- find the desired alias in the aliases list
  local alias = veafShortcuts.aliases[aliasName:lower()]

  if not alias then
    local message = string.format("VeafAlias [%s] was not found !", aliasName)
    veaf.loggers.get(veafShortcuts.Id):error(message)
    trigger.action.outText(veaf.t("shortcuts.alias_not_found", aliasName), 5)
  end

  return alias
end

-- add an alias
function veafShortcuts.AddAlias(alias)
  veaf.loggers.get(veafShortcuts.Id):debug(string.format("veafShortcuts.AddAlias([%s])", alias:getName() or ""))
  veafShortcuts.aliases[alias:getName():lower()] = alias
  return alias
end

-- execute an alias command
function veafShortcuts.ExecuteAlias(
  aliasName,
  delay,
  remainingCommand,
  position,
  coalition,
  markId,
  bypassSecurity,
  spawnedGroups,
  route,
  requesterCoalition,
  scripted
)
  if scripted == nil then
    scripted = bypassSecurity
  end
  veaf.loggers.get(veafShortcuts.Id):debug(
    string.format(
      "veafShortcuts.ExecuteAlias([%s],[%s],[%s],[%s],[%s])",
      veaf.p(aliasName),
      veaf.p(delay),
      veaf.p(remainingCommand),
      veaf.p(position),
      veaf.p(coalition)
    )
  )
  veaf.loggers.get(veafShortcuts.Id):trace(string.format("markId=[%s]", veaf.p(markId)))
  veaf.loggers.get(veafShortcuts.Id):trace(string.format("bypassSecurity=[%s]", veaf.p(bypassSecurity)))
  veaf.loggers.get(veafShortcuts.Id):trace(string.format("route=[%s]", veaf.p(route)))

  local alias = veafShortcuts.GetAlias(aliasName)
  if alias then
    veaf.loggers.get(veafShortcuts.Id):trace(string.format("found VeafAlias[%s]", alias:getName() or ""))
    if alias:getBatchAliases() then -- no alias to actually execute, but instead run a batch
      -- the batch aliases are always password protected by a Mission Master password, so search for one
      local password = veafShortcuts.parseAliasParameters(remainingCommand).password

      if not (bypassSecurity or veafSecurity.isKnownPilot(markId)) then
        veaf.loggers.get(veafShortcuts.Id):trace("password=%s", veaf.lp(password))
        local hash = nil
        if password then
          hash = sha1.hex(password)
        end
        if not (alias:hasPassword(hash)) then
          veaf.loggers.get(veafShortcuts.Id):warn("You have to give the correct alias password for %s to do this", alias:getName())
          trigger.action.outText(veaf.t("security.use_password", "alias"), 5)
          return false
        end
      end

      local _msg = string.format("running batch alias [%s] : %s", alias:getName(), alias:getDescription())
      veaf.loggers.get(veafShortcuts.Id):debug(_msg)
      trigger.action.outText(veaf.t("shortcuts.running_batch_alias", alias:getName(), alias:getDescription()), 10)

      -- run the batch
      for index, textToExecute in ipairs(alias:getBatchAliases()) do
        -- Le demandeur descend aussi dans le lot : c'est exactement le cas de `-arty1`, qui pose une
        -- batterie puis lui attache un pilote automatique dans la meme foulee.
        -- the password is checked: `true` bypasses it, and `scripted` says whether a person dropped the batch
        veafShortcuts.executeCommand(position, textToExecute, coalition, markId, true, spawnedGroups, route, requesterCoalition, scripted)
      end
    else
      -- `VeafAlias:execute` calls each module's `executeCommand` directly, past the dispatcher that enforces
      -- the level the module registered: without this, `-send` reached the whole server for any player.
      -- Checked here, when the marker is dropped, and not when the alias runs: the dispatcher removes the
      -- marker as soon as the alias is accepted, and a delayed alias (`!N`) could no longer find its author.
      if not (bypassSecurity or alias:isBypassSecurity()) then
        local level = veafShortcuts.securityLevelFor(alias)
        if level and not veafCommands.isAllowed({ security = level }, { idx = markId }, false) then
          veaf.loggers.get(veafShortcuts.Id):warn("alias [%s] refused below level %s", veaf.p(alias:getName()), veaf.p(level))
          return true -- consumed, as a refused alias always was: the marker goes
        end
      end
      -- A legitimate delay is always digits: `markTextAnalysis` extracts it with `!(%d*)`, so it arrives
      -- as "" or as a numeric string. Anything else is a CALLER bug, and it used to reach
      -- `timer.getTime() + delay` and raise there — which is how veafSanctuary spent five years never
      -- deploying its defences (FIX-SANCTUARY-SHIFTED-ALIAS-CALLS). Refused loudly and run now instead:
      -- losing the delay is a smaller loss than losing the spawn, and the log names the value so the next
      -- misaligned call is found by reading rather than by a player noticing nothing happened.
      local nDelay = nil
      if delay ~= nil and delay ~= "" then
        nDelay = tonumber(delay)
        if not nDelay then
          veaf.loggers.get(veafShortcuts.Id):error(
            "veafShortcuts.ExecuteAlias(%s) : the delay is not a number [%s] — running the alias immediately",
            veaf.p(aliasName),
            veaf.p(delay)
          )
        end
      end
      if nDelay then
        veafSecurity.scheduleForAuthor(
          VeafAlias.execute,
          { alias, remainingCommand, position, coalition, markId, bypassSecurity, spawnedGroups, route, requesterCoalition, scripted },
          timer.getTime() + nDelay,
          markId
        )
      else
        alias:execute(remainingCommand, position, coalition, markId, bypassSecurity, spawnedGroups, route, requesterCoalition, scripted)
      end
    end
    return true
  else
    veaf.loggers.get(veafShortcuts.Id):error(string.format("veafShortcuts.ExecuteAlias : cannot find alias [%s]", aliasName or ""))
  end
  return false
end

-- execute an alias command
function veafShortcuts.ExecuteBatchAliasesList(aliasBatchList, delay, coalition, silent)
  veaf.loggers.get(veafShortcuts.Id):debug(
    string.format(
      "veafShortcuts.ExecuteBatchAliasesList([%s],[%s],[%s],[%s])",
      veaf.p(aliasBatchList),
      veaf.p(delay),
      veaf.p(coalition),
      veaf.p(silent)
    )
  )
  if aliasBatchList and #aliasBatchList > 0 then -- run a batch
    local _msg = string.format("running batch list [%s]", veaf.p(aliasBatchList))
    veaf.loggers.get(veafShortcuts.Id):debug(_msg)
    if not silent then
      trigger.action.outText(veaf.t("shortcuts.running_batch_list", veaf.p(aliasBatchList)), 10)
    end

    -- run the batch
    for index, textToExecute in ipairs(aliasBatchList) do
      veafShortcuts.executeCommand(nil, textToExecute, coalition, nil, true)
    end
    return true
  else
    veaf.loggers.get(veafShortcuts.Id):error(string.format("veafShortcuts.ExecuteBatchAliasesList : batch list is empty"))
  end
  return false
end

-------------------------------------------------------------------------------------------------------------------------------------------------------------
-- Event handler functions.
-------------------------------------------------------------------------------------------------------------------------------------------------------------

function veafShortcuts.executeCommand(
  eventPos,
  eventText,
  eventCoalition,
  markId,
  bypassSecurity,
  spawnedGroups,
  route,
  requesterCoalition,
  scripted
)
  veaf.loggers.get(veafShortcuts.Id):debug("veafShortcuts.executeCommand(eventText=[%s])", eventText)

  -- Check if marker has a text and contains an alias
  if eventText ~= nil then
    -- Analyse the mark point text and extract the keywords.
    local alias, coords, delay, remainder = veafShortcuts.markTextAnalysis(eventText)

    if alias then
      local position = nil

      if coords and #coords > 0 then
        veaf.loggers.get(veafShortcuts.Id):trace("checking coords [%s]", coords)
        -- check for a known name (named point or trigger zone)
        local namedPoint = veafNamedPoints.getPoint(coords)
        if namedPoint then
          veaf.loggers.get(veafShortcuts.Id):trace("found named point [%s]", coords)
          position = namedPoint
        end
        -- check for a known zone (trigger zone)
        local triggerZone = veaf.getTriggerZone(coords)
        if triggerZone then
          veaf.loggers.get(veafShortcuts.Id):trace("found trigger zone [%s]=%s", coords, triggerZone)
          position = triggerZone
        end
        if not position then
          veaf.loggers.get(veafShortcuts.Id):trace("coords [%s] is not a known named point or trigger zone", coords)
          local _lat, _lon = veaf.computeLLFromString(coords)
          veaf.loggers.get(veafShortcuts.Id):trace("_lat=%s", _lat)
          veaf.loggers.get(veafShortcuts.Id):trace("_lon=%s", _lon)
          if _lat and _lon then
            position = coord.LLtoLO(_lat, _lon)
            veaf.loggers.get(veafShortcuts.Id):trace("position=%s", position)
          else
            local _msg = string.format("unable to decode coordinates [%s]", veaf.p(coords))
            veaf.loggers.get(veafShortcuts.Id):warn(_msg)
            trigger.action.outText(veaf.t("shortcuts.cannot_decode_coords", veaf.p(coords)), 5)
            return
          end
        end
      else
        veaf.loggers.get(veafShortcuts.Id):trace("no coords found, using eventPos [%s]", eventPos)
        position = eventPos
      end

      -- do the magic
      return veafShortcuts.ExecuteAlias(
        alias,
        delay,
        remainder,
        position,
        eventCoalition,
        markId,
        bypassSecurity,
        spawnedGroups,
        route,
        requesterCoalition,
        scripted
      )
    end
    return false
  end

  -- None of the keywords matched.
  return false
end

--- Extract keywords from mark text.
function veafShortcuts.markTextAnalysis(text)
  if text then
    veaf.loggers.get(veafShortcuts.Id):trace(string.format("veafShortcuts.markTextAnalysis(text=[%s])", text))

    -- check for the alias starter
    if text:sub(1, 1) == veafShortcuts.AliasStarter then
      veaf.loggers.get(veafShortcuts.Id):trace("found veafShortcuts.AliasStarter")

      -- extract alias and remainder
      local alias, coords, delay, remainder = text:match("(-[^#^!^ ^,]+)#?([^!^,^%s]*)!?(%d*)(.*)")
      veaf.loggers.get(veafShortcuts.Id):trace(string.format("alias=[%s]", veaf.p(alias)))
      veaf.loggers.get(veafShortcuts.Id):trace(string.format("coords=[%s]", veaf.p(coords)))
      veaf.loggers.get(veafShortcuts.Id):trace(string.format("delay=[%s]", veaf.p(delay)))
      veaf.loggers.get(veafShortcuts.Id):trace(string.format("remainder=[%s]", veaf.p(remainder)))
      if alias then
        veaf.loggers.get(veafShortcuts.Id):trace(string.format("alias = [%s]", alias))
        return alias, coords, delay, remainder
      end
    end
  end
  return nil
end

-------------------------------------------------------------------------------------------------------------------------------------------------------------
-- default aliases list
-------------------------------------------------------------------------------------------------------------------------------------------------------------

function veafShortcuts.buildDefaultList()
  -- generic sam groups
  veafShortcuts.AddAlias(
    VeafAlias:new()
      :setName("-samLR")
      :setDescription("Random medium range air defense group (defense level 4-5)")
      :setVeafCommand("_spawn samgroup, skynet true, spacing 1, radius 0")
      :addRandomParameter("defense", 4, 5)
      :setBypassSecurity(false)
  )
  veafShortcuts.AddAlias(
    VeafAlias:new()
      :setName("-samVLR")
      :setDescription("Random long range SAM battery for the mission's era")
      :setVeafCommand("_spawn longrangesam, skynet true, spacing 1, radius 0")
      :setBypassSecurity(false)
  )
  veafShortcuts.AddAlias(
    VeafAlias:new()
      :setName("-samSR")
      :setDescription("Random short range SAM battery")
      :setVeafCommand("_spawn samgroup, skynet true, spacing 1, radius 0")
      :addRandomParameter("defense", 2, 3)
      :setBypassSecurity(false)
  )
  -- specific air defenses groups and units
  veafShortcuts.AddAlias(
    VeafAlias:new()
      :setName("-hq7")
      :setDescription("HQ-7 (Red Banner) battery")
      :setVeafCommand("_spawn group, name hq7, skynet true, spacing 1, radius 0")
      :setBypassSecurity(false)
  )
  veafShortcuts.AddAlias(
    VeafAlias:new()
      :setName("-hq7_single")
      :setDescription("HQ-7 (Red Banner) launcher")
      :setVeafCommand("_spawn group, name hq7_single, skynet true, spacing 1, radius 0")
      :setBypassSecurity(false)
  )
  veafShortcuts.AddAlias(
    VeafAlias:new()
      :setName("-hq7noew")
      :setDescription("HQ-7 (Red Banner) battery without EWR")
      :setVeafCommand("_spawn group, name hq7-noew, skynet true, spacing 1, radius 0")
      :setBypassSecurity(false)
  )
  veafShortcuts.AddAlias(
    VeafAlias:new()
      :setName("-hq7eo")
      :setDescription("HQ-7EO (Red Banner) battery")
      :setVeafCommand("_spawn group, name hq7eo, skynet true, spacing 1, radius 0")
      :setBypassSecurity(false)
  )
  veafShortcuts.AddAlias(
    VeafAlias:new()
      :setName("-hq7eo_single")
      :setDescription("HQ-7EO (Red Banner) launcher")
      :setVeafCommand("_spawn group, name hq7eo_single, skynet true, spacing 1, radius 0")
      :setBypassSecurity(false)
  )
  veafShortcuts.AddAlias(
    VeafAlias:new()
      :setName("-hq7eo_noew")
      :setDescription("HQ-7EO (Red Banner) battery without EWR")
      :setVeafCommand("_spawn group, name hq7eo-noew, skynet true, spacing 1, radius 0")
      :setBypassSecurity(false)
  )
  veafShortcuts.AddAlias(
    VeafAlias:new()
      :setName("-sa2")
      :setDescription("SA-2 Guideline (S-75 Dvina) battery")
      :setVeafCommand("_spawn group, name sa2, skynet true, spacing 1, radius 0")
      :setBypassSecurity(false)
  )
  veafShortcuts.AddAlias(
    VeafAlias:new()
      :setName("-sa5")
      :setDescription("SA-5 Gammon (S-200 Dubna) battery")
      :setVeafCommand("_spawn group, name sa5, skynet true, spacing 1, radius 0")
      :setBypassSecurity(false)
  )
  veafShortcuts.AddAlias(
    VeafAlias:new()
      :setName("-sa3")
      :setDescription("SA-3 Goa (S-125 Neva/Pechora) battery")
      :setVeafCommand("_spawn group, name sa3, skynet true, spacing 1, radius 0")
      :setBypassSecurity(false)
  )
  veafShortcuts.AddAlias(
    VeafAlias:new()
      :setName("-sa6")
      :setDescription("SA-6 Gainful (2K12 Kub) battery")
      :setVeafCommand("_spawn group, name sa6, skynet true, spacing 1, radius 0")
      :setBypassSecurity(false)
  )
  veafShortcuts.AddAlias(
    VeafAlias:new()
      :setName("-sa8")
      :setDescription("SA-8 Osa (9K33 Osa) sam vehicle")
      :setVeafCommand("_spawn group, name sa8_squad, skynet true, spacing 1, radius 0")
      :setBypassSecurity(false)
  )
  veafShortcuts.AddAlias(
    VeafAlias:new()
      :setName("-sa9")
      :setDescription("SA-9 Strela-1 (9K31 Strela-1) sam vehicle")
      :setVeafCommand("_spawn unit, name Strela-1 9P31")
      :setBypassSecurity(false)
  )
  veafShortcuts.AddAlias(
    VeafAlias:new()
      :setName("-sa9_squad")
      :setDescription("SA-9 Strela-1 (9K31 Strela-1) sam vehicle and logistic")
      :setVeafCommand("_spawn group, name sa9_squad, spacing 1, radius 0")
      :setBypassSecurity(false)
  )
  veafShortcuts.AddAlias(
    VeafAlias:new()
      :setName("-sa10")
      :setDescription("SA-10 Grumble (S-300) battery")
      :setVeafCommand("_spawn group, name sa10, skynet true, spacing 1, radius 0")
      :setBypassSecurity(false)
  )
  veafShortcuts.AddAlias(
    VeafAlias:new()
      :setName("-sa11")
      :setDescription("SA-11 Gadfly (9K37 Buk) battery")
      :setVeafCommand("_spawn group, name sa11, skynet true, spacing 1, radius 0")
      :setBypassSecurity(false)
  )
  veafShortcuts.AddAlias(
    VeafAlias:new()
      :setName("-sa13")
      :setDescription("SA-13 Strela (9A35M3) sam vehicle")
      :setVeafCommand("_spawn unit, name Strela-10M3")
      :setBypassSecurity(false)
  )
  veafShortcuts.AddAlias(
    VeafAlias:new()
      :setName("-sa13_squad")
      :setDescription("SA-13 Strela (9A35M3) sam vehicle and logistic")
      :setVeafCommand("_spawn group, name sa13_squad, spacing 1, radius 0")
      :setBypassSecurity(false)
  )
  veafShortcuts.AddAlias(
    VeafAlias:new()
      :setName("-sa15")
      :setDescription("SA-15 Gauntlet (9K330 Tor) sam vehicle")
      :setVeafCommand("_spawn group, name sa15_squad, skynet true, spacing 1, radius 0")
      :setBypassSecurity(false)
  )
  veafShortcuts.AddAlias(
    VeafAlias:new()
      :setName("-sa15m2")
      :setDescription("SA-15M2 Gauntlet (9K330 TorM2) sam vehicle")
      :setVeafCommand("_spawn group, name sa15m2_squad, skynet true, spacing 1, radius 0")
      :setBypassSecurity(false)
  )
  veafShortcuts.AddAlias(
    VeafAlias:new()
      :setName("-sa22")
      :setDescription("SA-22 Greyhound (Pantsir-S1) sam vehicle")
      :setVeafCommand("_spawn group, name sa22_squad, skynet true, spacing 1, radius 0")
      :setBypassSecurity(false)
  )
  veafShortcuts.AddAlias(
    VeafAlias:new()
      :setName("-insurgent_manpad")
      :setDescription("Insurgent SA-18 manpad squad")
      :setVeafCommand("_spawn group, name ins_manpad")
      :setBypassSecurity(false)
  )
  veafShortcuts.AddAlias(
    VeafAlias:new()
      :setName("-sa18")
      :setDescription("SA-18 manpad squad")
      :setVeafCommand("_spawn group, name sa18_squad")
      :setBypassSecurity(false)
  )
  veafShortcuts.AddAlias(
    VeafAlias:new()
      :setName("-sa18s")
      :setDescription("SA-18S manpad squad")
      :setVeafCommand("_spawn group, name sa18s_squad")
      :setBypassSecurity(false)
  )
  veafShortcuts.AddAlias(
    VeafAlias:new()
      :setName("-sa19")
      :setDescription("SA-19 Tunguska (2K22 Tunguska) sam vehicle and logistic")
      :setVeafCommand("_spawn group, name sa19_squad, skynet true")
      :setBypassSecurity(false)
  )
  veafShortcuts.AddAlias(
    VeafAlias:new()
      :setName("-shilka")
      :setDescription("ZSU-23-4 Shilka AAA vehicle")
      :setVeafCommand("_spawn unit, name ZSU-23-4 Shilka")
      :setBypassSecurity(false)
  )
  veafShortcuts.AddAlias(
    VeafAlias:new()
      :setName("-zu23")
      :setDescription("ZU-23 AAA vehicle")
      :setVeafCommand("_spawn unit, name Ural-375 ZU-23")
      :setBypassSecurity(false)
  )
  veafShortcuts.AddAlias(
    VeafAlias:new()
      :setName("-manpads")
      :setDescription("mutiple SA-18S manpad soldier peppered in a wide radius")
      :setVeafCommand("_spawn unit, name SA-18 Igla-S manpad, radius 5000")
      :addRandomParameter("multiplier", 3, 6)
      :setBypassSecurity(false)
  )
  veafShortcuts.AddAlias(
    VeafAlias:new()
      :setName("-rapier")
      :setDescription("Rapier battery with Radar (US by default)")
      :setVeafCommand("_spawn group, name rapier_radar, country USA, skynet true, spacing 1, radius 0")
      :setBypassSecurity(false)
  )
  veafShortcuts.AddAlias(
    VeafAlias:new()
      :setName("-roland")
      :setDescription("Roland battery with EWR (US by default)")
      :setVeafCommand("_spawn group, name roland, country USA, skynet true, spacing 1, radius 0")
      :setBypassSecurity(false)
  )
  veafShortcuts.AddAlias(
    VeafAlias:new()
      :setName("-rolandnoew")
      :setDescription("Roland battery without EWR (US by default)")
      :setVeafCommand("_spawn group, name roland-noew, country USA, skynet true, spacing 1, radius 0")
      :setBypassSecurity(false)
  )
  veafShortcuts.AddAlias(
    VeafAlias:new()
      :setName("-nasams")
      :setDescription("NASAMS battery with 120C (US by default)")
      :setVeafCommand("_spawn group, name nasams_c, country USA, skynet true, spacing 1, radius 0")
      :setBypassSecurity(false)
  )
  veafShortcuts.AddAlias(
    VeafAlias:new()
      :setName("-nasams_b")
      :setDescription("NASAMS battery with 120B (US by default)")
      :setVeafCommand("_spawn group, name nasams_b, country USA, skynet true, spacing 1, radius 0")
      :setBypassSecurity(false)
  )
  veafShortcuts.AddAlias(
    VeafAlias:new()
      :setName("-iristslm")
      :setDescription("IRIS-T SLM battery (US by default)")
      :setVeafCommand("_spawn group, name iristslm, country USA, skynet true, spacing 1, radius 0")
      :setBypassSecurity(false)
  )
  veafShortcuts.AddAlias(
    VeafAlias:new()
      :setName("-hawk")
      :setDescription("Hawk battery (US by default)")
      :setVeafCommand("_spawn group, name hawk, country USA, skynet true, spacing 1, radius 0")
      :setBypassSecurity(false)
  )
  veafShortcuts.AddAlias(
    VeafAlias:new()
      :setName("-patriot")
      :setDescription("Patriot battery (US by default)")
      :setVeafCommand("_spawn group, name patriot, country USA, skynet true, spacing 1, radius 0")
      :setBypassSecurity(false)
  )
  veafShortcuts.AddAlias(
    VeafAlias:new()
      :setName("-stinger")
      :setDescription("Stinger manpad squad (US by default)")
      :setVeafCommand("_spawn group, name stinger_squad, country USA, spacing 1, radius 0")
      :setBypassSecurity(false)
  )
  veafShortcuts.AddAlias(
    VeafAlias:new()
      :setName("-avenger")
      :setDescription("Avenger SAM (US by default)")
      :setVeafCommand("_spawn unit, name avenger, country USA")
      :setBypassSecurity(false)
  )
  veafShortcuts.AddAlias(
    VeafAlias:new()
      :setName("-avenger_squad")
      :setDescription("Avenger SAM (US by default) and logistic")
      :setVeafCommand("_spawn group, name avenger_squad, country USA, spacing 1, radius 0")
      :setBypassSecurity(false)
  )
  -- WW2 early-warning radars, anti-aircraft and field guns: the modern ones above do not follow mission.era
  -- (FIX-OPEN-TRAINING-NORMANDY-FINDINGS ticket 05)
  veafShortcuts.AddAlias(
    VeafAlias:new()
      :setName("-freya")
      :setDescription("Freya (FuMG-401) early-warning radar")
      :setVeafCommand("_spawn unit, name freya")
      :setBypassSecurity(false)
  )
  veafShortcuts.AddAlias(
    VeafAlias:new()
      :setName("-wurzburg")
      :setDescription("Wuerzburg-Riese (FuSe-65) radar")
      :setVeafCommand("_spawn unit, name wurzburg")
      :setBypassSecurity(false)
  )
  veafShortcuts.AddAlias(
    VeafAlias:new()
      :setName("-flak88")
      :setDescription("8,8 cm Flak 36 battery")
      :setVeafCommand("_spawn group, name flak88, spacing 1, radius 0")
      :setBypassSecurity(false)
  )
  veafShortcuts.AddAlias(
    VeafAlias:new()
      :setName("-lefh")
      :setDescription("leFH 18 105 mm field howitzer battery")
      :setVeafCommand("_spawn group, name lefh")
      :setBypassSecurity(false)
  )
  veafShortcuts.AddAlias(
    VeafAlias:new()
      :setName("-pak40")
      :setDescription("Pak 40 75 mm anti-tank gun battery")
      :setVeafCommand("_spawn group, name pak40")
      :setBypassSecurity(false)
  )
  veafShortcuts.AddAlias(
    VeafAlias:new()
      :setName("-wespe")
      :setDescription("Wespe 105 mm self-propelled howitzer battery")
      :setVeafCommand("_spawn group, name wespe")
      :setBypassSecurity(false)
  )
  veafShortcuts.AddAlias(
    VeafAlias:new()
      :setName("-dogear")
      :setDescription("Dogear Radar")
      :setVeafCommand("_spawn unit, name dogear, skynet true, ewr")
      :setBypassSecurity(false)
  )
  veafShortcuts.AddAlias(
    VeafAlias:new()
      :setName("-blue_ewr")
      :setDescription("F-117 Domed EWR (US by default)")
      :setVeafCommand("_spawn group, name blue_ewr, country USA, skynet true, spacing 1, radius 0")
      :setBypassSecurity(false)
  )
  veafShortcuts.AddAlias(
    VeafAlias:new()
      :setName("-ewr")
      :setDescription("55G6 Mast EWR")
      :setVeafCommand("_spawn group, name ewr, skynet true, spacing 1, radius 0")
      :setBypassSecurity(false)
  )
  veafShortcuts.AddAlias(
    VeafAlias:new()
      :setName("-burke")
      :setDescription("USS Arleigh Burke IIa destroyer (US by default)")
      :setVeafCommand("_spawn unit, name USS_Arleigh_Burke_IIa, country USA")
      :setBypassSecurity(false)
  )
  veafShortcuts.AddAlias(
    VeafAlias:new()
      :setName("-perry")
      :setDescription("O.H. Perry destroyer (US by default)")
      :setVeafCommand("_spawn unit, name PERRY, country USA")
      :setBypassSecurity(false)
  )
  veafShortcuts.AddAlias(
    VeafAlias:new()
      :setName("-ticonderoga")
      :setDescription("Ticonderoga frigate (US by default)")
      :setVeafCommand("_spawn unit, name TICONDEROG, country USA")
      :setBypassSecurity(false)
  )
  veafShortcuts.AddAlias(
    VeafAlias:new()
      :setName("-rezky")
      :setDescription("FF 1135M Rezky frigate (RU by default)")
      :setVeafCommand("_spawn unit, name REZKY, country RUSSIA")
      :setBypassSecurity(false)
  )
  veafShortcuts.AddAlias(
    VeafAlias:new()
      :setName("-pyotr")
      :setDescription("CGN 1144.2 Pyotr Velikiy (RU by default)")
      :setVeafCommand("_spawn unit, name PIOTR, country RUSSIA")
      :setBypassSecurity(false)
  )
  -- convoys
  veafShortcuts.AddAlias(VeafAlias
    :new()
    :setName("-hv_convoy_red")
    :setDescription("Red High Value Attack convoy")
    :setVeafCommand("_spawn group, name hv_convoy_red, country RUSSIA, skynet false, alarm 0") --Alarm is set to 0, meaning Alarm state 0 (AUTO) for proper movement of the scud
    :setBypassSecurity(false))
  veafShortcuts.AddAlias(
    VeafAlias:new()
      :setName("-attack_convoy_red")
      :setDescription("Red Attack convoy")
      :setVeafCommand("_spawn group, name convoy_red, country RUSSIA, skynet true")
      :setBypassSecurity(false)
  )
  veafShortcuts.AddAlias(VeafAlias
    :new()
    :setName("-QRC_red")
    :setDescription("Quick Reaction Convoy red") --it's fast
    :setVeafCommand("_spawn group, name QRC_red, country RUSSIA, skynet true, speed 90, spacing 2")
    :setBypassSecurity(false))
  veafShortcuts.AddAlias(
    VeafAlias:new()
      :setName("-civilian_convoy_red")
      :setDescription("Red Civilian convoy")
      :setVeafCommand("_spawn group, name civilian_convoy_red, country RUSSIA")
      :setBypassSecurity(false)
  )
  veafShortcuts.AddAlias(VeafAlias
    :new()
    :setName("-QRC_blue")
    :setDescription("Quick Reaction Convoy blue") --it's fast
    :setVeafCommand("_spawn group, name QRC_blue, country USA, skynet true, speed 90, spacing 2")
    :setBypassSecurity(false))

  -- shortcuts to commands
  veafShortcuts.AddAlias(VeafAlias
    :new()
    :setName("-point")
    :setDescription("Name a point on the map")
    :setVeafCommand("_name point")
    :dontEndWithComma() -- !! don't end with a comma, because we'd break setting the point name
    :setBypassSecurity(true)
    :setAllowedOptions(veafShortcuts.ALLOW_NAME))
  veafShortcuts.AddAlias(
    VeafAlias:new()
      :setName("-destroy")
      :setDescription("Destroy any unit within 100m")
      :setVeafCommand("_destroy, radius 100")
      :setBypassSecurity(false)
  )
  veafShortcuts.AddAlias(VeafAlias
    :new()
    :setName("-login")
    :setDescription("Unlock the system")
    :setHidden(true)
    :setVeafCommand("_auth")
    :dontEndWithComma() -- !! don't end with a comma, because we'd break setting the password
    :setBypassSecurity(false))
  veafShortcuts.AddAlias(
    VeafAlias:new()
      :setName("-logout")
      :setDescription("Lock the system")
      :setHidden(true)
      :setVeafCommand("_auth logout")
      :dontEndWithComma()
      :setBypassSecurity(false)
  )
  -- shortcuts to specific groups
  veafShortcuts.AddAlias(
    VeafAlias:new()
      :setName("-mortar")
      :setDescription("Mortar team")
      :setVeafCommand("_spawn group, name mortar, country USA")
      :setBypassSecurity(false)
  )
  veafShortcuts.AddAlias(
    VeafAlias:new()
      :setName("-arty")
      :setDescription("M-109 artillery battery")
      :setVeafCommand("_spawn group, name M-109, country USA")
      :setBypassSecurity(false)
  )
  veafShortcuts.AddAlias(
    VeafAlias:new()
      :setName("-msta")
      :setDescription("Msta artillery battery")
      :setVeafCommand("_spawn group, name msta")
      :setBypassSecurity(false)
  )
  veafShortcuts.AddAlias(
    VeafAlias:new()
      :setName("-plz05")
      :setDescription("PLZ-05 artillery battery")
      :setVeafCommand("_spawn group, name plz05")
      :setBypassSecurity(false)
  )
  veafShortcuts.AddAlias(
    VeafAlias:new()
      :setName("-mlrs")
      :setDescription("MLRS artillery battery")
      :setVeafCommand("_spawn group, name mlrs, country USA")
      :setBypassSecurity(false)
  )
  veafShortcuts.AddAlias(
    VeafAlias:new()
      :setName("-smerch_he")
      :setDescription("Smerch HE artillery battery")
      :setVeafCommand("_spawn group, name smerchhe")
      :setBypassSecurity(false)
  )
  veafShortcuts.AddAlias(
    VeafAlias:new()
      :setName("-smerch_cm")
      :setDescription("Smerch CM artillery battery")
      :setVeafCommand("_spawn group, name smerchcm")
      :setBypassSecurity(false)
  )
  veafShortcuts.AddAlias(
    VeafAlias:new()
      :setName("-uragan")
      :setDescription("Uragan artillery battery")
      :setVeafCommand("_spawn group, name uragan")
      :setBypassSecurity(false)
  )
  veafShortcuts.AddAlias(
    VeafAlias:new()
      :setName("-grad")
      :setDescription("Grad artillery battery")
      :setVeafCommand("_spawn group, name grad")
      :setBypassSecurity(false)
  )
  veafShortcuts.AddAlias(
    VeafAlias:new()
      :setName("-cargoships")
      :setDescription("Cargo ships")
      :setVeafCommand("_spawn group, name cargoships-nodef, country RUSSIA, offroad, speed 60")
      :setBypassSecurity(false)
  )
  veafShortcuts.AddAlias(
    VeafAlias:new()
      :setName("-escortedcargoships")
      :setDescription("Cargo ships (escorted)")
      :setVeafCommand("_spawn group, name cargoships-escorted, country RUSSIA, offroad, speed 60, skynet true")
      :setBypassSecurity(false)
  )
  veafShortcuts.AddAlias(
    VeafAlias:new()
      :setName("-combatships")
      :setDescription("Combat ships")
      :setVeafCommand("_spawn group, name combatships, country RUSSIA, offroad, speed 60, skynet true")
      :setBypassSecurity(false)
  )
  -- shortcuts to dynamic groups
  veafShortcuts.AddAlias(
    VeafAlias:new()
      :setName("-sam")
      :setDescription("Random SAM battery")
      :setVeafCommand("_spawn samgroup, skynet true, spacing 1, radius 0")
      :addRandomParameter("defense", 1, 5)
      :setBypassSecurity(false)
  )
  veafShortcuts.AddAlias(
    VeafAlias:new()
      :setName("-aaa")
      :setDescription("Random AAA battery")
      :setVeafCommand("_spawn samgroup, skynet true, spacing 1, radius 0")
      :addRandomParameter("defense", 1, 2)
      :setBypassSecurity(false)
  )
  veafShortcuts.AddAlias(
    VeafAlias:new()
      :setName("-armor")
      :setDescription("Dynamic armor group")
      :setVeafCommand("_spawn armorgroup")
      :addRandomParameter("defense", 1, 3)
      :addRandomParameter("armor", 2, 4)
      :addRandomParameter("size", 4, 8)
      :setBypassSecurity(false)
  )
  veafShortcuts.AddAlias(
    VeafAlias:new()
      :setName("-infantry")
      :setDescription("Dynamic infantry section")
      :setVeafCommand("_spawn infantrygroup")
      :addRandomParameter("defense", 0, 5)
      :addRandomParameter("armor", 0, 5)
      :addRandomParameter("size", 4, 8)
      :setBypassSecurity(false)
  )
  veafShortcuts.AddAlias(
    VeafAlias:new()
      :setName("-transport")
      :setDescription("Dynamic transport company")
      :setVeafCommand("_spawn transportgroup")
      :addRandomParameter("defense", 0, 3)
      :addRandomParameter("size", 10, 25)
      :setBypassSecurity(false)
  )
  veafShortcuts.AddAlias(
    VeafAlias:new()
      :setName("-combat")
      :setDescription("Dynamic combat group")
      :setVeafCommand("_spawn combatgroup")
      :addRandomParameter("defense", 1, 3)
      :addRandomParameter("armor", 2, 4)
      :addRandomParameter("size", 1, 4)
      :setBypassSecurity(false)
  )
  veafShortcuts.AddAlias(
    VeafAlias:new()
      :setName("-cas")
      :setDescription("Generate a random CAS group for training")
      :setVeafCommand("_cas, disperse")
      :setBypassSecurity(false)
  )
  veafShortcuts.AddAlias(
    VeafAlias:new()
      :setName("-cargo")
      :setDescription("Generate a cargo for sling loading")
      :setVeafCommand("_spawn cargo, side blue, radius 0")
      :setBypassSecurity(false)
  )
  veafShortcuts.AddAlias(
    VeafAlias:new()
      :setName("-refuel")
      :setDescription("spawns an US refuel group")
      :setVeafCommand("_spawn group, name US-refuel, country usa, radius 0")
      :setBypassSecurity(false)
  )
  -- radio shortcuts
  veafShortcuts.AddAlias(VeafAlias
    :new()
    :setName("-send")
    :setDescription('Send radio message - needs "MESSAGE"')
    :setVeafCommand("_radio transmit, message")
    :dontEndWithComma() -- !! don't end with a comma, because we'd break setting the message content
    :setBypassSecurity(false))
  veafShortcuts.AddAlias(VeafAlias
    :new()
    :setName("-play")
    :setDescription('Play sound over radio - needs "FILENAME"')
    :setVeafCommand("_radio play, path")
    :dontEndWithComma() -- !! don't end with a comma, because we'd break setting the message content
    :setBypassSecurity(false))
  -- other shortcuts
  veafShortcuts.AddAlias(
    VeafAlias:new()
      :setName("-convoy")
      :setDescription('Convoy - needs ", dest POINTNAME"')
      :setVeafCommand("_spawn convoy")
      :addRandomParameter("defense", 0, 3)
      :addRandomParameter("armor", 0, 4)
      :addRandomParameter("size", 6, 15)
      :setBypassSecurity(false)
  )
  veafShortcuts.AddAlias(
    VeafAlias:new()
      :setName("-jtac")
      :setDescription("JTAC humvee")
      :setVeafCommand("_spawn jtac")
      :setBypassSecurity(true)
      :setAllowedOptions({ laser = "laser", freq = "frequency", mod = "modulation" })
  )
  veafShortcuts.AddAlias(
    VeafAlias:new()
      :setName("-afac")
      :setDescription("AFAC MQ-9 Reaper")
      :setVeafCommand("_spawn afac")
      :setBypassSecurity(true)
      :setAllowedOptions({
        laser = "laser",
        freq = "frequency",
        mod = "modulation",
        alt = "integer",
        speed = "integer",
        hdg = "integer",
        heading = "integer",
        immortal = "flag",
      })
  )
  -- VEAF pilot, below `_move`'s trusted member: decided by David (FIX-ALIAS-SKIPS-HANDLER-LEVEL)
  veafShortcuts.AddAlias(
    VeafAlias:new()
      :setName("-afachere")
      :setDescription("move an afac to a specific location ; must follow with the afac group name ; can also set speed, alt and hdg")
      :setVeafCommand("_move afac, name")
      :dontEndWithComma()
      :setBypassSecurity(false)
      :setSecurityLevel("KNOWN_PILOT")
  )
  -- Ground unit AI
  veafShortcuts.AddAlias(VeafAlias
    :new()
    :setName("-ai_set")
    :setDescription("Sets an AI handler for a group of units ; must follow with the handler name")
    -- `_gc <nom>` : le nom que le pilote colle derriere devient la valeur du mot-cle, donc
    -- `-ai_set arty-1` suffit. Pas de virgule finale, sinon elle couperait ce nom.
    :setVeafCommand(
      "_gc"
    )
    :dontEndWithComma())
  -- ARTY-1 commands
  veafShortcuts.AddAlias(
    VeafAlias:new()
      :setName("-arty1")
      :setDescription("Spawns ARTY-1")
      :setBatchAliases({ "-arty, unitname arty-1", "-ai_set arty-1, groupname arty-1" })
  )
  veafShortcuts.AddAlias(
    VeafAlias
      :new()
      :setName("-arty1_aim")
      :setDescription("Orders ARTY-1 to fire for aim")
      -- `aim` en DERNIER : il porte sa valeur en ligne, donc la grille que le pilote colle derriere
      -- atterrit dessus. Une seule virgule partout, plus de point-virgule.
      :setVeafCommand(
        "_gc arty-1, radius 15-30, aim"
      )
      :dontEndWithComma() -- sinon la virgule couperait les coordonnees que le pilote colle derriere
  )
  veafShortcuts.AddAlias(
    VeafAlias:new()
      :setName("-arty1_fire")
      :setDescription("Orders ARTY-1 to fire for effect")
      :setVeafCommand("_gc arty-1, radius 50-150, shells 40-80, fire")
      :dontEndWithComma() -- sinon la virgule couperait les coordonnees que le pilote colle derriere
  )
  veafShortcuts.AddAlias(
    VeafAlias:new():setName("-arty1_stop"):setDescription("Orders ARTY-1 to stop listening for orders"):setVeafCommand("_gc arty-1, stop")
  )
  veafShortcuts.AddAlias(
    VeafAlias:new()
      :setName("-arty1_start")
      :setDescription("Orders ARTY-1 to start listening for orders")
      :setVeafCommand("_gc arty-1, start")
  )

  -- ARTY-2 commands
  veafShortcuts.AddAlias(
    VeafAlias:new()
      :setName("-arty2")
      :setDescription("Spawns ARTY-2")
      :setBatchAliases({ "-arty, unitname arty-2", "-ai_set arty-2, groupname arty-2" })
  )
  veafShortcuts.AddAlias(
    VeafAlias
      :new()
      :setName("-arty2_aim")
      :setDescription("Orders ARTY-2 to fire for aim")
      -- `aim` en DERNIER : il porte sa valeur en ligne, donc la grille que le pilote colle derriere
      -- atterrit dessus. Une seule virgule partout, plus de point-virgule.
      :setVeafCommand(
        "_gc arty-2, radius 15-30, aim"
      )
      :dontEndWithComma() -- sinon la virgule couperait les coordonnees que le pilote colle derriere
  )
  veafShortcuts.AddAlias(
    VeafAlias:new()
      :setName("-arty2_fire")
      :setDescription("Orders ARTY-2 to fire for effect")
      :setVeafCommand("_gc arty-2, radius 50-150, shells 40-80, fire")
      :dontEndWithComma() -- sinon la virgule couperait les coordonnees que le pilote colle derriere
  )
  veafShortcuts.AddAlias(
    VeafAlias:new():setName("-arty2_stop"):setDescription("Orders ARTY-2 to stop listening for orders"):setVeafCommand("_gc arty-2, stop")
  )
  veafShortcuts.AddAlias(
    VeafAlias:new()
      :setName("-arty2_start")
      :setDescription("Orders ARTY-2 to start listening for orders")
      :setVeafCommand("_gc arty-2, start")
  )

  -- ARTY-3 commands
  veafShortcuts.AddAlias(
    VeafAlias:new()
      :setName("-arty3")
      :setDescription("Spawns ARTY-3")
      :setBatchAliases({ "-arty, unitname arty-3", "-ai_set arty-3, groupname arty-3" })
  )
  veafShortcuts.AddAlias(
    VeafAlias
      :new()
      :setName("-arty3_aim")
      :setDescription("Orders ARTY-3 to fire for aim")
      -- `aim` en DERNIER : il porte sa valeur en ligne, donc la grille que le pilote colle derriere
      -- atterrit dessus. Une seule virgule partout, plus de point-virgule.
      :setVeafCommand(
        "_gc arty-3, radius 15-30, aim"
      )
      :dontEndWithComma() -- sinon la virgule couperait les coordonnees que le pilote colle derriere
  )
  veafShortcuts.AddAlias(
    VeafAlias:new()
      :setName("-arty3_fire")
      :setDescription("Orders ARTY-3 to fire for effect")
      :setVeafCommand("_gc arty-3, radius 50-150, shells 40-80, fire")
      :dontEndWithComma() -- sinon la virgule couperait les coordonnees que le pilote colle derriere
  )
  veafShortcuts.AddAlias(
    VeafAlias:new():setName("-arty3_stop"):setDescription("Orders ARTY-3 to stop listening for orders"):setVeafCommand("_gc arty-3, stop")
  )
  veafShortcuts.AddAlias(
    VeafAlias:new()
      :setName("-arty3_start")
      :setDescription("Orders ARTY-3 to start listening for orders")
      :setVeafCommand("_gc arty-3, start")
  )

  veafShortcuts.AddAlias(
    VeafAlias:new()
      :setName("-cesar")
      :setDescription("Artillery precision shelling of a zone with a few low-yield HE")
      :setVeafCommand("_spawn bomb")
      :addRandomParameter("shells", 2, 5)
      :addRandomParameter("radius", 15, 30)
      :addRandomParameter("power", 10, 50)
      :setHidden(true)
  )
  veafShortcuts.AddAlias(
    VeafAlias:new()
      :setName("-shell")
      :setDescription("Artillery shelling of a small zone with lots of low-yield HE")
      :setVeafCommand("_spawn bomb")
      :addRandomParameter("shells", 2, 5)
      :addRandomParameter("radius", 100, 300)
      :addRandomParameter("power", 10, 50)
      :addRandomParameter("multiplier", 5, 10)
      :setHidden(true)
  )
  veafShortcuts.AddAlias(
    VeafAlias:new()
      :setName("-flak")
      :setDescription("Anti-air Artillery shelling of a zone with flak")
      :setVeafCommand("_spawn bomb, alt 6000")
      :addRandomParameter("shells", 10, 15)
      :addRandomParameter("radius", 1000, 1500)
      :addRandomParameter("power", 500, 750)
      :addRandomParameter("altdelta", 800, 1000)
      :addRandomParameter("multiplier", 6, 10)
      :setHidden(true)
  )
  veafShortcuts.AddAlias(
    VeafAlias:new()
      :setName("-light")
      :setDescription("Illumination by artillery shelling of a zone")
      :setVeafCommand("_spawn flare, radius 1500")
      :addRandomParameter("shells", 10, 15)
      :setBypassSecurity(true)
      :setAllowedOptions({ alt = "integer", radius = "integer" })
  )
  veafShortcuts.AddAlias(
    VeafAlias:new()
      :setName("-smoke")
      :setDescription("Spawn a single white smoke")
      :setVeafCommand("_spawn smoke, color white, shells 1, radius 1")
      :setBypassSecurity(true)
      :setAllowedOptions({ color = "color" })
  )
  veafShortcuts.AddAlias(
    VeafAlias:new()
      :setName("-longsmoke")
      :setDescription("Spawn a single white smoke, renewed every 5 minutes for 30 minutes")
      :setVeafCommand("_spawn smoke, color white, shells 1, radius 1, repeat 5, delay 300")
      :setBypassSecurity(true)
      :setAllowedOptions({ color = "color" })
  )
  veafShortcuts.AddAlias(
    VeafAlias:new()
      :setName("-signal")
      :setDescription("Spawn a single signal flare")
      :setVeafCommand("_spawn signal, color green, shells 1, radius 1")
      :setBypassSecurity(true)
      :setAllowedOptions({ color = "flareColor" })
  )
  -- VEAF pilot, below `_move`'s trusted member: decided by David (FIX-ALIAS-SKIPS-HANDLER-LEVEL)
  veafShortcuts.AddAlias(
    VeafAlias:new()
      :setName("-tankerhere")
      :setDescription(
        "move a tanker to a specific location ; must follow with the tanker group name ; can also set speed, alt, hdg and distance"
      )
      :setVeafCommand("_move tanker, teleport, name")
      :dontEndWithComma()
      :setBypassSecurity(false)
      :setSecurityLevel("KNOWN_PILOT")
  )
  veafShortcuts.AddAlias(VeafAlias:new():setName("-tanker"):setDescription("alias for '-tankerhere'"):setVeafCommand("-tankerhere"))
  -- VEAF pilot, below `_move`'s trusted member: decided by David (FIX-ALIAS-SKIPS-HANDLER-LEVEL)
  veafShortcuts.AddAlias(
    VeafAlias:new()
      :setName("-tankerlow")
      :setDescription("sets the closest tanker to FL120 at 200 KIAS")
      :setVeafCommand("_move tankermission, alt 12000, speed 250")
      :setBypassSecurity(false)
      :setSecurityLevel("KNOWN_PILOT")
  )
  -- VEAF pilot, below `_move`'s trusted member: decided by David (FIX-ALIAS-SKIPS-HANDLER-LEVEL)
  veafShortcuts.AddAlias(
    VeafAlias:new()
      :setName("-tankerhigh")
      :setDescription("sets the closest tanker to FL220 at 300 KIAS")
      :setVeafCommand("_move tankermission, alt 22000, speed 450")
      :setBypassSecurity(false)
      :setSecurityLevel("KNOWN_PILOT")
  )
  veafShortcuts.AddAlias(
    VeafAlias:new()
      :setName("-tacan")
      :setDescription("create a portable TACAN beacon")
      :setVeafCommand("_spawn tacan, band X, channel 99")
      :setBypassSecurity(true)
      :setAllowedOptions({ channel = "tacanChannel", band = "tacanBand", code = "morseCode", radius = "radius999" })
  )
  veafShortcuts.AddAlias(
    VeafAlias:new()
      :setName("-beacon")
      :setDescription("create a radio beacon (VHF/UHF/FM) through CTLD")
      :setVeafCommand("_spawn beacon")
      :setBypassSecurity(true)
  )
  veafShortcuts.AddAlias(VeafAlias
    :new()
    :setName("-farp")
    :setDescription("create a new FARP")
    :setVeafCommand("_spawn farp, side blue, radius 0, name ")
    :dontEndWithComma() -- !! don't end with a comma, because we'd break setting the FARP name
    :setBypassSecurity(false))
  veafShortcuts.AddAlias(VeafAlias
    :new()
    :setName("-farpNoMarker")
    :setDescription("create a new invisible FARP, skipping the special vehicles that mark its position")
    :setVeafCommand("_spawn farp, side blue, radius 0, noFarpMarkers, name ")
    :dontEndWithComma() -- !! don't end with a comma, because we'd break setting the FARP name
    :setBypassSecurity(false))
  veafShortcuts.AddAlias(
    VeafAlias:new()
      :setName("-fob")
      :setDescription("create a new FOB")
      :setVeafCommand("_spawn fob, side blue, radius 0")
      :setBypassSecurity(false)
  )
  veafShortcuts.AddAlias(
    VeafAlias:new()
      :setName("-draw")
      :setDescription("start a drawing on the map, or add a point to an existing drawing ; name is mandatory")
      :setVeafCommand("_drawing add, name")
      :dontEndWithComma()
      :setBypassSecurity(false)
  )
  veafShortcuts.AddAlias(
    VeafAlias:new()
      :setName("-arrow")
      :setDescription("start drawing an arrow on the map, or add a point to an existing arrow ; name is mandatory")
      :setVeafCommand("_drawing add, arrow, name")
      :dontEndWithComma()
      :setBypassSecurity(false)
  )
  veafShortcuts.AddAlias(
    VeafAlias:new()
      :setName("-square")
      :setDescription("add a square to the map; name is mandatory")
      :setVeafCommand("_drawing square, name")
      :dontEndWithComma()
      :setBypassSecurity(false)
  )
  veafShortcuts.AddAlias(
    VeafAlias:new()
      :setName("-circle")
      :setDescription("add a circle to the map; name is mandatory")
      :setVeafCommand("_drawing circle, name")
      :dontEndWithComma()
      :setBypassSecurity(false)
  )
  veafShortcuts.AddAlias(
    VeafAlias:new()
      :setName("-erasedrawing")
      :setDescription("erase a drawing from the map ; name is mandatory")
      :setVeafCommand("_drawing erase, name")
      :dontEndWithComma()
      :setBypassSecurity(false)
  )
  veafShortcuts.AddAlias(
    VeafAlias:new()
      :setName("-cap")
      :setDescription("Dynamic combat air patrol")
      :setVeafCommand("_spawn cap, name")
      :dontEndWithComma()
      :setBypassSecurity(false)
  )
  veafShortcuts.AddAlias(
    VeafAlias:new()
      :setName("-awacs")
      :setDescription("AWACS on a race-track from the marker, in Skynet and with its datalink on; can add an escort")
      :setVeafCommand("_spawn awacs")
      :setBypassSecurity(false)
  )
  veafShortcuts.AddAlias(
    VeafAlias:new()
      :setName("-escort")
      :setDescription("Fighters escorting the friendly or neutral airplane the marker is placed next to")
      :setVeafCommand("_spawn escort, name")
      :dontEndWithComma()
      :setBypassSecurity(false)
  )
  veafShortcuts.AddAlias(
    VeafAlias:new()
      :setName("-flag")
      :setDescription("Mission Master : get flag value")
      :setVeafCommand("_mm getflag, name")
      :dontEndWithComma()
      :setBypassSecurity(false)
  )
  veafShortcuts.AddAlias(
    VeafAlias:new()
      :setName("-flagon")
      :setDescription("Mission Master : set flag value to ON")
      :setVeafCommand("_mm flagon, name")
      :dontEndWithComma()
      :setBypassSecurity(false)
  )
  veafShortcuts.AddAlias(
    VeafAlias:new()
      :setName("-flagoff")
      :setDescription("Mission Master : set flag value to OFF")
      :setVeafCommand("_mm flagoff, name")
      :dontEndWithComma()
      :setBypassSecurity(false)
  )
  veafShortcuts.AddAlias(
    VeafAlias:new()
      :setName("-run")
      :setDescription("Mission Master : run runnable")
      :setVeafCommand("_mm run, name")
      :dontEndWithComma()
      :setBypassSecurity(false)
  )
  veafShortcuts.AddAlias(
    VeafAliasForCombatMission:new()
      :setName("-airstart")
      :setDescription("Run a combat mission")
      :setVeafCommand("start, name")
      :dontEndWithComma()
      :setBypassSecurity(false)
  )
  veafShortcuts.AddAlias(
    VeafAliasForCombatMission:new()
      :setName("-airstop")
      :setDescription("Stop a combat mission")
      :setVeafCommand("stop, name")
      :dontEndWithComma()
      :setBypassSecurity(false)
  )
  veafShortcuts.AddAlias(
    VeafAliasForCombatZone:new()
      :setName("-zonestart")
      :setDescription("Activate a combat zone")
      :setVeafCommand("start, name")
      :dontEndWithComma()
      :setBypassSecurity(false)
  )
  veafShortcuts.AddAlias(
    VeafAliasForCombatZone:new()
      :setName("-zonestop")
      :setDescription("Desactivate a combat zone")
      :setVeafCommand("stop, name")
      :dontEndWithComma()
      :setBypassSecurity(false)
  )
end

function veafShortcuts.dumpAliasesList(export_path)
  local jsonify = function(key, value)
    veaf.loggers.get(veafShortcuts.Id):trace(string.format("jsonify(%s)", veaf.p(value)))
    if veaf.json then
      return veaf.json.stringify(veafShortcuts.GetAlias(value))
    else
      return ""
    end
  end

  -- sort the aliases alphabetically
  local sortedAliases = {}
  for _, alias in pairs(veafShortcuts.aliases) do
    table.insert(sortedAliases, alias:getName())
  end
  table.sort(sortedAliases)
  veaf.loggers.get(veafShortcuts.Id):trace(string.format("sortedAliases=%s", veaf.p(sortedAliases)))

  local _filename = "AliasesList.json"
  if veaf.config.MISSION_NAME then
    _filename = "AliasesList_" .. veaf.config.MISSION_NAME .. ".json"
  end
  if not veaf.DO_NOT_EXPORT_JSON_FILES then
    veaf.exportAsJson(sortedAliases, "aliases", jsonify, _filename, export_path or veaf.config.MISSION_EXPORT_PATH)
  end
end

-------------------------------------------------------------------------------------------------------------------------------------------------------------
-- remote interface
-------------------------------------------------------------------------------------------------------------------------------------------------------------

-- execute command from the remote interface
function veafShortcuts.executeCommandFromRemote(parameters)
  veaf.loggers.get(veafShortcuts.Id):debug(string.format("veafShortcuts.executeCommandFromRemote()"))
  veaf.loggers.get(veafShortcuts.Id):trace(string.format("parameters= %s", veaf.p(parameters)))
  local _pilot, _pilotName, _unitName, _command = unpack(parameters)
  veaf.loggers.get(veafShortcuts.Id):trace(string.format("_pilot= %s", veaf.p(_pilot)))
  veaf.loggers.get(veafShortcuts.Id):trace(string.format("_pilotName= %s", veaf.p(_pilotName)))
  veaf.loggers.get(veafShortcuts.Id):trace(string.format("_unitName= %s", veaf.p(_unitName)))
  veaf.loggers.get(veafShortcuts.Id):trace(string.format("_command= %s", veaf.p(_command)))
  if not _pilot or not _command then
    return false
  end

  if _command then
    local _lat, _lon, _alias = nil, nil, nil
    local _coa = coalition.side.BLUE
    local _unit = Unit.getByName(_unitName)
    if _unit then
      _coa = _unit:getCoalition()
      veaf.loggers.get(veafShortcuts.Id):trace("_coa=s", veaf.lp(_coa))
    end
    -- choose by default the coalition opposing the player who triggered the event
    local invertedCoalition = 1
    if _coa == 1 then
      invertedCoalition = 2
    end
    if _command:sub(1, 1) == veafShortcuts.AliasStarter or _command:sub(2, 2) == veafShortcuts.AliasStarter then
      -- there is only the command
      _alias = _command
      veaf.loggers.get(veafShortcuts.Id):trace(string.format("_alias=%s", veaf.p(_alias)))
    else
      -- parse the command
      local _coords, __alias = _command:match(veafShortcuts.RemoteCommandParser)
      _alias = __alias
      veaf.loggers.get(veafShortcuts.Id):trace(string.format("_coords=%s", veaf.p(_coords)))
      veaf.loggers.get(veafShortcuts.Id):trace(string.format("_alias=%s", veaf.p(_alias)))
      if _coords then
        _lat, _lon = veaf.computeLLFromString(_coords)
        veaf.loggers.get(veafShortcuts.Id):trace(string.format("_lat=%s", veaf.p(_lat)))
        veaf.loggers.get(veafShortcuts.Id):trace(string.format("_lon=%s", veaf.p(_lon)))
      end
    end
    -- a mission's marker policy holds for a pilot's command from afar as for his marker (a persistent
    -- campaign, FEAT-DYNAMIC-CAMPAIGN): the pilot's name stands for the marker, as veafSecurity reads it
    if
      _alias
      and veafCommands
      and veafCommands.allowedByPolicy
      and not veafCommands.allowedByPolicy({ text = _alias, idx = _pilot.name, coalition = _coa })
    then
      return true
    end
    if _alias then
      if _lat and _lon then
        local _pos = coord.LLtoLO(_lat, _lon)
        veaf.loggers.get(veafShortcuts.Id):trace(string.format("_pos=%s", veaf.p(_pos)))
        veaf.loggers.get(veafShortcuts.Id):trace(string.format("_coa=%s", veaf.p(_coa)))
        veaf.loggers.get(veafShortcuts.Id):debug(
          string.format(
            "[%s] is running an alias at position [%s] for coalition [%s] : [%s]",
            veaf.p(_pilot.name),
            veaf.p(_pos),
            veaf.p(_coa),
            veaf.p(_alias)
          )
        )
        veafShortcuts.executeCommand(_pos, _alias, invertedCoalition, _pilot.name)
        return true
      else
        veaf.loggers.get(veafShortcuts.Id):debug(
          string.format(
            "[%s] is running an alias with no specific position for coalition [%s] : [%s]",
            veaf.p(_pilot.name),
            veaf.p(_coa),
            veaf.p(_alias)
          )
        )
        veafShortcuts.executeCommand(nil, _alias, invertedCoalition, _pilot.name)
      end
    end
  end
  return false
end

-------------------------------------------------------------------------------------------------------------------------------------------------------------
-- initialisation
-------------------------------------------------------------------------------------------------------------------------------------------------------------

function veafShortcuts.initialize()
  veaf.loggers.get(veafShortcuts.Id):info("Initializing module")
  veafShortcuts.buildDefaultList()
  veafCommands.registerCommandHandler(function(pos, event, bypass, fromMarker, groups, route)
    -- DEUX coalitions, parce que les modules de la chaine n'en veulent pas la meme.
    --
    -- `spawnSide` est l'adverse depuis un marqueur : un alias fait *generalement* apparaitre quelque
    -- chose, et on le pose contre l'ennemi. Mais "generalement" n'est pas "toujours" — `veafGroundAI`
    -- cherche les groupes du pilote, et recevoir l'adverse lui faisait chercher du mauvais cote. Passer
    -- une seule valeur a toute la chaine etait le defaut.
    local spawnSide = fromMarker and veaf.getOppositeCoalition(event.coalition) or event.coalition
    return veafShortcuts.executeCommand(pos, event.text, spawnSide, event.idx, bypass, groups, route, event.coalition)
  end, veafCommands.PRIORITY_SHORTCUTS, veafCommands.SECURITY_HANDLED)
  veafRemote.registerRemoteModule("alias", veafShortcuts.executeCommandFromRemote)
  veafShortcuts.dumpAliasesList()
end

veaf.loggers.get(veafShortcuts.Id):info(veaf.loggers.get(veafShortcuts.Id):getVersionInfo())

veaf.registerModule(veafShortcuts.Id, veafShortcuts.initialize, { enable = true }, 40)
