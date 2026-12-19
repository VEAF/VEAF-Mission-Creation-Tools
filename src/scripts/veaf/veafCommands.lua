------------------------------------------------------------------
-- VEAF central text command dispatcher for DCS World
-- By Zip (2025)
--
-- Features:
-- ---------
-- * Centralises textual command dispatch (marker events and interpreter)
--   behind a single ordered registry so modules self-register instead
--   of being hardcoded in veafInterpreter and eight separate marker handlers.
--
-- Usage:
-- * In a module's initialize(), call veafCommands.registerCommandHandler(fn, priority)
-- * fn(pos, event, bypassSecurity, fromMarker, spawnedGroups, route) -> bool
--   - pos          : vec3 position
--   - event        : table { text, coalition, idx } (real DCS event or constructed)
--   - bypassSecurity : true when called from the interpreter (trusted context)
--   - fromMarker   : true when dispatched from a DCS marker event
--   - spawnedGroups: may be nil (provided by the interpreter, and on the marker path when a
--                    `markerSpawnListener` watches what a pilot's marker spawned)
--   - route        : may be nil (only provided by the interpreter)
--
-- See the documentation : https://veaf.github.io/documentation/
------------------------------------------------------------------

veafCommands = {}

-------------------------------------------------------------------------------------------------------------------------------------------------------------
-- Global settings. Stores the script constants
-------------------------------------------------------------------------------------------------------------------------------------------------------------

--- Identifier. All output in DCS.log will start with this.
veafCommands.Id = "COMMANDS"

-- trace level, specific to this module (uncomment for debugging)
--veafCommands.LogLevel = "trace"

veaf.loggers.new(veafCommands.Id, veafCommands.LogLevel)

-------------------------------------------------------------------------------------------------------------------------------------------------------------
-- Dispatch priority constants — lower value = earlier in the chain.
-- Order reproduces the legacy veafInterpreter.execute() if/elseif sequence.
-------------------------------------------------------------------------------------------------------------------------------------------------------------

veafCommands.PRIORITY_SHORTCUTS = 10
veafCommands.PRIORITY_SPAWN = 20
veafCommands.PRIORITY_NAMEDPOINTS = 30
veafCommands.PRIORITY_CASMISSION = 40
veafCommands.PRIORITY_SECURITY = 50
veafCommands.PRIORITY_MOVE = 60
veafCommands.PRIORITY_GROUNDAI = 62
veafCommands.PRIORITY_RADIO = 70
veafCommands.PRIORITY_REMOTE = 80

-------------------------------------------------------------------------------------------------------------------------------------------------------------
-- Do not change anything below unless you know what you are doing!
-------------------------------------------------------------------------------------------------------------------------------------------------------------

-------------------------------------------------------------------------------------------------------------------------------------------------------------
-- Security declarations — every handler states one, and there is no way not to.
--
-- The dispatcher used to delegate the security decision to each handler, which meant a
-- handler that simply did not check was wide open and nothing noticed. Four of the nine
-- had drifted that way (SECREV-2, finding VMR-003 and its three unreported siblings), so
-- the level is now an argument with no default: forgetting it is an error at load time
-- instead of an open door at run time.
-------------------------------------------------------------------------------------------------------------------------------------------------------------

--- The handler performs its own security check, from a password in the marker text.
--- The dispatcher must not check as well, because it does not parse the text and so has
--- no password to check with. Declaring this is a claim the handler has to honour; it is
--- deliberately a distinct value from a level, so "checks itself" and "forgot" can never
--- look the same in a diff.
veafCommands.SECURITY_HANDLED = "handled-by-handler"

--- Levels the dispatcher enforces itself, before the handler runs.
---
--- These carry no password: the handlers using them never parsed one, so the check is on
--- identity alone — the pilot level the server hook published for whoever placed the mark
--- (`veaf-pilots.txt` via `veafRemote.registerUser`). There is no global `/login` any more:
--- REVIEW-SECURITY-LAYER removed it, because one player's login opened every secured command
--- to everybody on the server for ten minutes.
---
--- The names are the ones REVIEW-SECURITY-LAYER decision b settled on (2026-08-08). The old
--- L0/L1/L9 spellings read backwards — L0 was the *tightest* tier — and are kept as aliases for
--- one release. `ADMIN` is the tightest, `KNOWN_PILOT` the loosest (any listed VEAF pilot): a
--- check passes when the pilot's level is **at least** the constant, and `LEVEL_ADMIN` is 90
--- against `LEVEL_KNOWN_PILOT`'s 1.
veafCommands.SECURITY_CHECKS = {
  ADMIN = function(markId)
    return veafSecurity.checkSecurity_L0(nil, markId)
  end,
  SENIOR_PILOT = function(markId)
    return veafSecurity.checkSecurity_L1(nil, markId)
  end,
  KNOWN_PILOT = function(markId)
    return veafSecurity.checkSecurity_L9(nil, markId)
  end,
  --- Deliberately open to everyone. Says so, rather than saying nothing.
  OPEN = function()
    return true
  end,
}

--- Deprecated spellings, aliased to the **same** function rather than to a copy of it: two copies
--- is how one of two paths receives tomorrow's fix. Listed here rather than derived from
--- `veafSecurity.DEPRECATED_LEVEL_NAMES` because that table is read at load time, and this file
--- does not require veafSecurity to be loaded first.
veafCommands.SECURITY_CHECKS.L0 = veafCommands.SECURITY_CHECKS.ADMIN
veafCommands.SECURITY_CHECKS.L1 = veafCommands.SECURITY_CHECKS.SENIOR_PILOT
veafCommands.SECURITY_CHECKS.L9 = veafCommands.SECURITY_CHECKS.KNOWN_PILOT

--- Told about every marker dispatched, before its handlers run: `fn(spawnedGroups, event)`, where
--- `spawnedGroups` is the collection the handlers fill with the groups they spawn — watch it with
--- `veaf.registerSpawnedGroupsHook` to hear about a group spawned later, after an alias delay or a
--- repeat — and `event` the marker event, which names its author. nil, nobody listens and the handlers
--- get no collection, as before. veafSpawn sets it to remember what each pilot spawned
--- (FEAT-SPAWN-OWNERSHIP-DESPAWN). The interpreter path never calls it: a script's spawn is nobody's.
veafCommands.markerSpawnListener = nil

-- Ordered list of registered command handlers.
-- Each entry: { fn = function, priority = number, security = string }
veafCommands.commandHandlers = {}

-------------------------------------------------------------------------------------------------------------------------------------------------------------
-- Public API
-------------------------------------------------------------------------------------------------------------------------------------------------------------

--- Register a text command handler.
-- @param fn       function(pos, event, bypassSecurity, fromMarker, spawnedGroups, route) -> bool
-- @param priority number — lower values are tried first (use PRIORITY_* constants)
-- @param security string — REQUIRED. Either veafCommands.SECURITY_HANDLED, or a key of
--                 veafCommands.SECURITY_CHECKS ("ADMIN"/"SENIOR_PILOT"/"KNOWN_PILOT"/"OPEN", or
--                 the deprecated "L0"/"L1"/"L9"). There is no default: a handler that does not
--                 say what it needs does not get registered.
-- @param keyphrase string — OPTIONAL but strongly advised: the marker text this handler answers to
--                 (e.g. "_move"). Without it the dispatcher must check this handler's security for
--                 **every** marker carrying text, so a pilot annotating the map with "RDV ici" was
--                 told to give the L1 password once per tiered handler. Declaring it lets the
--                 dispatcher skip the handler before checking anything.
function veafCommands.registerCommandHandler(fn, priority, security, keyphrase)
  assert(type(fn) == "function", "veafCommands.registerCommandHandler: fn must be a function")
  assert(type(priority) == "number", "veafCommands.registerCommandHandler: priority must be a number")
  assert(
    security == veafCommands.SECURITY_HANDLED or veafCommands.SECURITY_CHECKS[security] ~= nil,
    "veafCommands.registerCommandHandler: security must be veafCommands.SECURITY_HANDLED or one of "
      .. "ADMIN/SENIOR_PILOT/KNOWN_PILOT/OPEN — a handler with no declared security level is refused, "
      .. "because forgetting one used to mean the command ran for anyone"
  )
  -- An old spelling still works, and says so once. Guarded on veafSecurity because a handler may
  -- register before that module is loaded, and a missing deprecation notice must never be the
  -- reason a mission fails to load.
  if veafSecurity and veafSecurity.DEPRECATED_LEVEL_NAMES and veafSecurity.DEPRECATED_LEVEL_NAMES[security] then
    veafSecurity.levelForName(security)
  end
  local i = 1
  while i <= #veafCommands.commandHandlers and veafCommands.commandHandlers[i].priority <= priority do
    i = i + 1
  end
  table.insert(veafCommands.commandHandlers, i, {
    fn = fn,
    priority = priority,
    security = security,
    -- An empty string is normalised to nil rather than kept: `find("", 1, true)` returns 1, so an
    -- empty keyphrase would match every text while looking like a filter. Same outcome as declaring
    -- none, but said explicitly instead of reached by accident (Sourcery, PR #735).
    keyphrase = (type(keyphrase) == "string" and keyphrase ~= "") and keyphrase:lower() or nil,
  })
  veaf.loggers.get(veafCommands.Id):debug("registered handler at priority %d (position %d), security %s", priority, i, security)
end

--- Does this handler answer to this marker text?
---
--- A handler that declared no keyphrase answers to everything, which is today's behaviour and keeps
--- the change additive while the callers are migrated one at a time.
---@return boolean
function veafCommands.handlesText(entry, text)
  if not entry.keyphrase then
    return true
  end
  if type(text) ~= "string" then
    return false
  end
  return text:lower():find(entry.keyphrase, 1, true) ~= nil
end

--- Is this handler allowed to run for this event?
---
--- Returns true for a handler that checks itself, and for anything on the bypass path —
--- the interpreter runs unit-name commands at mission start, which are authored by the
--- mission maker rather than typed by a player.
---@return boolean
function veafCommands.isAllowed(entry, event, bypassSecurity)
  if bypassSecurity or entry.security == veafCommands.SECURITY_HANDLED then
    return true
  end
  local check = veafCommands.SECURITY_CHECKS[entry.security]
  if not check then
    -- Registration refuses an unknown level, so reaching this means the table was edited
    -- at run time. Deny: an unrecognised level is not a reason to allow.
    veaf.loggers.get(veafCommands.Id):error("unknown security level [%s] — denying", tostring(entry.security))
    return false
  end
  return check(event and event.idx or nil) == true
end

--- Set by a mission that restricts some markers beyond their module's own level, nil otherwise: a persistent
--- campaign reserves to admins what would be cheating there, and turns off what makes no sense in it
--- (FEAT-DYNAMIC-CAMPAIGN, David 2026-11-16). `markerPolicy(text) -> nil | "ADMIN" | "disabled"`. Only a
--- player's marker is asked: the interpreter's commands are the mission maker's.
veafCommands.markerPolicy = nil

--- Whether a player's marker passes the mission's policy; a refusal is told to whoever placed it.
---@return boolean
function veafCommands.allowedByPolicy(event)
  local policy = veafCommands.markerPolicy and event and veafCommands.markerPolicy(event.text)
  if not policy then
    return true
  end
  local requester = veaf.getRequesterCoalition and veaf.getRequesterCoalition(event) or nil
  if policy == "disabled" then
    veaf.reportToPilot(veaf.t("command.disabled_here", tostring(event.text)), 15, requester)
    return false
  end
  local check = veafCommands.SECURITY_CHECKS[policy]
  if check and check(event.idx) == true then
    return true
  end
  veaf.reportToPilot(veaf.t("command.reserved_here", tostring(event.text), policy), 15, requester)
  return false
end

--- Dispatch a DCS marker event through the registry.
-- Called by the single central veafMarkers handler registered in initialize().
-- @return bool  true if a handler consumed the event (mark will be removed by caller)
function veafCommands.dispatchMarker(eventPos, event)
  veaf.loggers.get(veafCommands.Id):debug("dispatchMarker(text=[%s])", tostring(event.text))
  if not veafCommands.allowedByPolicy(event) then
    return true -- refused, and told: the marker is consumed
  end
  local spawnedGroups = nil
  if veafCommands.markerSpawnListener then
    spawnedGroups = {}
    -- A listener only watches: its failure must not cost the pilot his command.
    local ok, err = pcall(veafCommands.markerSpawnListener, spawnedGroups, event)
    if not ok then
      veaf.loggers.get(veafCommands.Id):error("the marker spawn listener raised: %s", veaf.p(err))
    end
  end
  for _, entry in ipairs(veafCommands.commandHandlers) do
    -- Recognition BEFORE security. Checking first meant every handler whose tier the pilot lacked
    -- printed a refusal for a command it would never have handled: a marker reading "RDV ici" earned
    -- two "give the L1 password" messages, and a refused `_transport` three (David, in game
    -- 2026-08-14). Matching mirrors what the modules do themselves: `text:lower():find(Keyphrase)`.
    if
      veafCommands.handlesText(entry, event and event.text)
      and veafCommands.isAllowed(entry, event, false)
      and entry.fn(eventPos, event, false, true, spawnedGroups, nil)
    then
      return true
    end
  end
  return false
end

--- Dispatch a text command from veafInterpreter (unit-name commands at mission start).
-- @param pos      vec3 position
-- @param text     command text
-- @param coalition coalition of the unit carrying the interpreter command
-- @param spawnedGroups optional table accumulating spawned groups
-- @param route    optional route table
-- @return bool
function veafCommands.execute(pos, text, coalition, spawnedGroups, route)
  veaf.loggers.get(veafCommands.Id):debug("execute(text=[%s])", tostring(text))
  local event = { text = text, coalition = coalition, idx = nil }
  for _, entry in ipairs(veafCommands.commandHandlers) do
    -- Always true on this path, since the interpreter bypasses security by design. Routed
    -- through the same call anyway so that "every dispatch consults isAllowed" holds without
    -- exception, and a later change to the bypass cannot quietly skip the gate here.
    if veafCommands.isAllowed(entry, event, true) and entry.fn(pos, event, true, false, spawnedGroups, route) then
      return true
    end
  end
  return false
end

--- The last stand-in mark id `executeAs` gave; each command takes the next negative one.
veafCommands.delegatedMarkId = 0

--- The verdicts handlers gave on the command `executeAs` runs, by its stand-in mark id (see `answerDelegated`).
veafCommands.delegatedAnswers = {}

--- A handler's own verdict on a command `executeAs` runs: a handler that answers "handled" whatever happens, and tells
--- its author a refusal itself (`_task`), records here whether it did the job and what it said, for the website to
--- hear it. A marker placed on the F10 map (a positive id) records nothing.
--- @param event table the marker event the handler got
--- @param ok boolean whether it did the job
--- @param message string|nil what it told the author
function veafCommands.answerDelegated(event, ok, message)
  if event and type(event.idx) == "number" and event.idx < 0 then
    veafCommands.delegatedAnswers[event.idx] = { ok = ok == true, message = message }
  end
end

--- Run a marker command typed elsewhere than on the F10 map, at a security level given with it (the website's map,
--- FEAT-CAMPAIGN-SITAC-GAME-MASTER 06): the same handlers, the same mission policy and the same level checks as a
--- marker a player places, the level standing for the author's. Nothing runs above `level`.
--- @param pos table vec3 where the command applies
--- @param text string the marker text
--- @param side number the coalition the command is typed for
--- @param level number the author's security level (`veafSecurity.LEVEL_*`)
--- @param author string|nil who typed it, as a marker's author
--- @return boolean whether a handler ran it, and did the job when it says so (`answerDelegated`)
--- @return string|nil why not: "policy" (the mission's marker policy), "level" (a handler knows it, the level is too
--- low), "unknown" (no handler knows the text), "not_run" (the handler declined it), "refused" (the handler ran and
--- refused it), "error"
--- @return string|nil what the handler told the author: its own verdict (`answerDelegated`), the parameters refused, or
--- the messages shown in game (`veaf.reportToPilot`)
function veafCommands.executeAs(pos, text, side, level, author)
  veafCommands.delegatedMarkId = veafCommands.delegatedMarkId - 1
  local markId = veafCommands.delegatedMarkId
  local event = { idx = markId, text = text, coalition = side, pos = pos, author = author }
  veafSecurity.delegatedLevels[markId] = tonumber(level) or -1
  local journal = { text = tostring(text), told = {} }
  veaf.commandJournal = journal
  local ok, done, why = pcall(function()
    if not veafCommands.allowedByPolicy(event) then
      return false, "policy"
    end
    local reason = "unknown"
    for _, entry in ipairs(veafCommands.commandHandlers) do
      if veafCommands.handlesText(entry, text) then
        -- a refusal for the level says more than a handler that declined: it is kept
        if not veafCommands.isAllowed(entry, event, false) then
          reason = "level"
        elseif entry.fn(pos, event, false, true, nil, nil) then
          return true, nil
        elseif reason == "unknown" then
          reason = "not_run"
        end
      end
    end
    return false, reason
  end)
  veaf.commandJournal = nil
  veafSecurity.delegatedLevels[markId] = nil
  local answer = veafCommands.delegatedAnswers[markId]
  veafCommands.delegatedAnswers[markId] = nil
  if not ok then
    veaf.loggers.get(veafCommands.Id):error("executeAs([%s]) raised: %s", tostring(text), veaf.p(done))
    return false, "error"
  end
  if done and answer and not answer.ok then
    return false, "refused", answer.message
  end
  -- an alias answers "handled" whatever became of its command: the parameters refused on the way say the truth
  if journal.refused then
    return false, "refused", journal.refused
  end
  local told = #journal.told > 0 and table.concat(journal.told, "\n") or nil
  return done, why, answer and answer.message or told
end

-------------------------------------------------------------------------------------------------------------------------------------------------------------
-- initialisation
-------------------------------------------------------------------------------------------------------------------------------------------------------------

function veafCommands.initialize()
  veaf.loggers.get(veafCommands.Id):info("Initializing module")
  -- Register the single central marker handler that replaces the eight
  -- per-module onEventMarkChange functions.
  veafMarkers.registerEventHandler(veafMarkers.MarkerChange, function(eventPos, event)
    if veafCommands.dispatchMarker(eventPos, event) then
      veaf.loggers.get(veafCommands.Id):trace("Removing mark #%d", event.idx)
      trigger.action.removeMark(event.idx)
    end
  end)
end

veaf.loggers.get(veafCommands.Id):info(veaf.loggers.get(veafCommands.Id):getVersionInfo())

-- Priority 15: after veafMarkers (4) and veafEventHandler (10), before all command modules.
--
-- That is the intent, not what happens. This module has no declared place in the generator's own
-- order (`_MODULE_INIT_ORDER` in `lua_config_generator.py`), so the generated `veaf-config.lua`
-- calls it from the unordered bucket, near-last — after every command module's `initialize()`.
-- Harmless today: a command module registers through `veafCommands.registerCommandHandler`, which
-- only inserts into a table declared at load, and this `initialize()` does nothing but install the
-- central marker handler. Reconciling the two orders belongs to the lot that makes the generated
-- config call `veaf.initialize()`. See docs/agents/module-initialisation.md.
veaf.registerModule(veafCommands.Id, veafCommands.initialize, { enable = true }, 15)
