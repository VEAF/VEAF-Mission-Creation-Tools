------------------------------------------------------------------
-- VEAF radio presets: the named channels of the mission's radio plan, sent to DCSServerBot
--
-- The build writes the plan's channels (src/presets.yaml: channel_lists resolved against
-- channels_collection) into veaf-config.lua as veafRadioPresets.Plan, then calls initialize().
-- The list goes to DCSServerBot (command `radioPresets`, plugin srsgateway of the VEAF fork), which
-- serves it to the VEAF website: its live radio offers "Magic" or "Archer" instead of a typed
-- frequency. The bot asks again (`radioPresetsRequest` -> veafRadioPresets.send) when it reconnects
-- to a running mission.
--
-- Without DCSServerBot in the mission (no `dcsbot` table), nothing is sent and nothing fails.
------------------------------------------------------------------
veafRadioPresets = {}

-- Not a `veafRadioPresets.Id`: that line would make it a module of mission.yaml's `modules:`, and the
-- build starts it itself when the plan has channels.
local LOGGER_ID = "RADIOPRESETS"

-- trace level, specific to this module
--veafRadioPresets.LogLevel = "trace"
veaf.loggers.new(LOGGER_ID, veafRadioPresets.LogLevel)

local function logger()
  return veaf.loggers.get(LOGGER_ID)
end

--- The plan's channels: `{ side, kind, name, title, freq (MHz), mod ("AM"|"FM") }`, written by the build.
veafRadioPresets.Plan = {}

--- The mission's counter, +1 at each list sent: the bot and the website tell a new list from a repeat.
veafRadioPresets.seq = 0

--- First try after the start, then every RETRY_SECONDS until the bot's `dcsbot` table is there.
--- Mission time: it stops while the server is paused without players (`pause_without_clients`), so keep it short;
--- the bot loads `dcsbot` at onMissionLoadEnd, before the mission runs, and asks again after onSimulationStart.
veafRadioPresets.FIRST_SEND_SECONDS = 1
veafRadioPresets.RETRY_SECONDS = 30
veafRadioPresets.MAX_TRIES = 10

--- The message for the bot: the whole list each time, nothing to merge.
---@return table
function veafRadioPresets.message()
  veafRadioPresets.seq = veafRadioPresets.seq + 1
  return {
    command = "radioPresets",
    seq = veafRadioPresets.seq,
    theatre = env.mission and env.mission.theatre or nil,
    presets = veafRadioPresets.Plan,
  }
end

--- Send the list to DCSServerBot. Also what the bot calls when it asks again.
---@return boolean true when the list went to the bot; false without a plan or without the bot
function veafRadioPresets.send()
  if #veafRadioPresets.Plan == 0 then
    return false
  end
  if not dcsbot or not dcsbot.sendBotTable then
    logger():debug("DCSServerBot is not there: radio presets not sent")
    return false
  end
  local message = veafRadioPresets.message()
  dcsbot.sendBotTable(message)
  logger():info("sent %d radio presets to DCSServerBot (seq %d)", #veafRadioPresets.Plan, message.seq)
  return true
end

--- Send the list once the mission runs: DCSServerBot's table may come a little after the scripts, so a
--- failed try is repeated, MAX_TRIES times at most.
function veafRadioPresets.initialize()
  local tries = 0
  timer.scheduleFunction(function(_, time)
    tries = tries + 1
    if veafRadioPresets.send() or tries >= veafRadioPresets.MAX_TRIES then
      return nil
    end
    return time + veafRadioPresets.RETRY_SECONDS
  end, nil, timer.getTime() + veafRadioPresets.FIRST_SEND_SECONDS)
end
