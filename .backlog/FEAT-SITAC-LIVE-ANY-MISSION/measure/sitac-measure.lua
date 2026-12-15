-- FEAT-SITAC-LIVE-ANY-MISSION 01: measure the live feed's cost in a full Open Training mission.
-- Appended to the mission's veaf-scripts.lua for a local test build only; never shipped.
do
  local clock = (os and os.clock) or (veafSanitized_os and veafSanitized_os.clock)
  local socket = require("socket")
  local udp = socket.udp()
  udp:settimeout(0)
  udp:setsockname("*", 0)

  local function log(fmt, ...)
    env.info("SITACMEASURE " .. string.format(fmt, ...))
  end

  -- the bot's own send: net.lua2json, then one UDP datagram (to a port nobody listens on)
  local sent = { count = 0, bytes = 0, maxBytes = 0, jsonSeconds = 0, byCommand = {} }
  local function fakeSend(tbl)
    tbl.server_name = "sitac-measure"
    tbl.channel = "-1"
    local t0 = clock()
    local msg = net.lua2json(tbl)
    local chunks = math.ceil(#msg / 65000)
    for i = 1, chunks do
      udp:sendto(msg:sub((i - 1) * 65000 + 1, i * 65000), "127.0.0.1", 65123)
    end
    sent.jsonSeconds = sent.jsonSeconds + (clock() - t0)
    sent.count, sent.bytes = sent.count + 1, sent.bytes + #msg
    sent.maxBytes = math.max(sent.maxBytes, #msg)
    sent.byCommand[tbl.command] = (sent.byCommand[tbl.command] or 0) + 1
    return #msg
  end
  dcsbot = { sendBotTable = fakeSend }

  local SIDES = { red = 1, blue = 2 }
  local CATS = {
    { "plane", Group.Category.AIRPLANE },
    { "heli", Group.Category.HELICOPTER },
    { "ground", Group.Category.GROUND },
    { "ship", Group.Category.SHIP },
  }

  -- what coalition.getGroups returns, and how much of it is alive and activated
  local function inventory(label)
    local t0 = clock()
    local text = {}
    local totals = { groups = 0, units = 0, active = 0 }
    for side, sideId in pairs(SIDES) do
      for _, cat in ipairs(CATS) do
        local groups = coalition.getGroups(sideId, cat[2]) or {}
        local units, active = 0, 0
        for _, group in ipairs(groups) do
          local isActive = false
          local okA, a = pcall(function()
            return group:getUnit(1) and group:getUnit(1):isActive()
          end)
          isActive = okA and a == true
          for _, unit in ipairs(group:getUnits() or {}) do
            units = units + 1
            if isActive and unit:isExist() and unit:getLife() > 0 then
              active = active + 1
            end
          end
        end
        totals.groups, totals.units, totals.active = totals.groups + #groups, totals.units + units, totals.active + active
        table.insert(text, string.format("%s.%s=%d/%d/%d", side, cat[1], #groups, units, active))
      end
    end
    log("[%s] inventory groups/units/active: %s | total %d groups, %d units, %d active | read in %.1f ms", label, table.concat(text, " "), totals.groups, totals.units, totals.active, (clock() - t0) * 1000)
    return totals
  end

  -- the active air units of both sides, dressed up as players (getPlayerName answers), so that livePlayers reads them
  local function airUnits()
    local list = {}
    for _, sideId in pairs(SIDES) do
      for _, cat in ipairs({ Group.Category.AIRPLANE, Group.Category.HELICOPTER }) do
        for _, group in ipairs(coalition.getGroups(sideId, cat) or {}) do
          for _, unit in ipairs(group:getUnits() or {}) do
            local ok, active = pcall(unit.isActive, unit)
            if ok and active and unit:isExist() then
              table.insert(list, { unit = unit, side = sideId })
            end
          end
        end
      end
    end
    return list
  end

  local function dressed(unit, i)
    return setmetatable({}, {
      __index = function(_, k)
        if k == "getPlayerName" then
          return function()
            return "pilot" .. i
          end
        end
        if k == "id_" then
          return unit.id_
        end
        local f = unit[k]
        if type(f) == "function" then
          return function(_, ...)
            return f(unit, ...)
          end
        end
        return f
      end,
    })
  end

  local function measurePlayers(label, wanted)
    local air = airUnits()
    if #air == 0 then
      log("[%s] players: no active aircraft to dress up", label)
      return
    end
    local bySide = { [1] = {}, [2] = {} }
    for i = 1, wanted do
      local a = air[(i - 1) % #air + 1]
      table.insert(bySide[i % 2 + 1], dressed(a.unit, i))
    end
    local realGetPlayers = coalition.getPlayers
    coalition.getPlayers = function(side)
      return bySide[side] or {}
    end
    local runs = 10
    local t0 = clock()
    local players
    for _ = 1, runs do
      players = veafCampaign.livePlayers()
    end
    local playersMs = (clock() - t0) * 1000 / runs
    coalition.getPlayers = realGetPlayers

    t0 = clock()
    veafCampaign.radarDetection = nil
    local names = veafCampaign.radarDetectedNames()
    local radarMs = (clock() - t0) * 1000
    local seen = 0
    for _ in pairs(names) do
      seen = seen + 1
    end

    t0 = clock()
    local aircraft
    for _ = 1, runs do
      aircraft = veafCampaign.liveAircraft()
    end
    local aircraftMs = (clock() - t0) * 1000 / runs

    t0 = clock()
    local weapons = veafCampaign.liveWeapons()
    local weaponsMs = (clock() - t0) * 1000

    t0 = clock()
    local bytes = fakeSend({ command = "campaignLivePlayers", time = timer.getTime(), players = players, aircraft = aircraft, weapons = weapons })
    local sendMs = (clock() - t0) * 1000
    log("[%s] players: %d dressed (from %d active aircraft) livePlayers %.2f ms (%.3f ms each) | liveAircraft %d red AI aircraft %.2f ms | radar pass %.1f ms (%d groups asked, %d names) | liveWeapons %d %.2f ms | message %d bytes, json+send %.2f ms",
      label, #players, #air, playersMs, playersMs / math.max(1, #players), #aircraft, aircraftMs, radarMs, veafCampaign.radarDetection.groups or -1, seen, #weapons, weaponsMs, bytes, sendMs)
  end

  -- a ground pass as ticket 02 would make it outside a campaign: every active ground unit and ship of both sides,
  -- read from DCS (coalition.getGroups), sent in batches through the campaign's own record and conversion
  local function groundRefs()
    local refs = {}
    for side, sideId in pairs(SIDES) do
      for _, cat in ipairs({ Group.Category.GROUND, Group.Category.SHIP }) do
        for _, group in ipairs(coalition.getGroups(sideId, cat) or {}) do
          local okA, active = pcall(function()
            return group:getUnit(1) and group:getUnit(1):isActive()
          end)
          if okA and active then
            local groupName = group:getName()
            for _, unit in ipairs(group:getUnits() or {}) do
              if unit:isExist() and unit:getLife() > 0 then
                table.insert(refs, { side = side, kind = "unit", type = unit:getTypeName(), group = groupName, name = unit:getName(), object = unit, detected = true })
              end
            end
          end
        end
      end
    end
    return refs
  end

  local function measureGround(label, batch)
    local t0 = clock()
    local refs = groundRefs()
    local refsMs = (clock() - t0) * 1000
    local batches, maxBatchMs, totalMs, maxBytes, bytes = 0, 0, 0, 0, 0
    local i = 1
    while i <= #refs do
      local b0 = clock()
      local units = {}
      for j = i, math.min(i + batch - 1, #refs) do
        local record = veafCampaign.sitacUnitRecordOf(refs[j])
        if record then
          local unit = veafCampaign.sitacUnitOf(record)
          unit.name = record.name
          table.insert(units, unit)
        end
      end
      local size = fakeSend({ command = "campaignLiveUnits", time = timer.getTime(), pass = 1, first = i, count = #units, total = #refs, last = i + batch > #refs, units = units })
      local ms = (clock() - b0) * 1000
      batches, totalMs, maxBatchMs = batches + 1, totalMs + ms, math.max(maxBatchMs, ms)
      bytes, maxBytes = bytes + size, math.max(maxBytes, size)
      i = i + batch
    end
    log("[%s] ground pass, batch %d: %d units, refs %.1f ms, %d batches, total %.1f ms (%.3f ms/unit), worst batch %.2f ms, %d bytes (biggest message %d)",
      label, batch, #refs, refsMs, batches, totalMs, totalMs / math.max(1, #refs), maxBatchMs, bytes, maxBytes)
  end

  local function measureAll(label)
    inventory(label)
    measurePlayers(label .. "/30p", 30)
    measurePlayers(label .. "/60p", 60)
    measureGround(label, 50)
    measureGround(label, 100)
  end

  -- the real loop: a 20 s lease, then nothing; message counts before, during and after
  local function measureLease()
    local before = sent.count
    local t0 = clock()
    veafCampaign.realtimeLease(20)
    log("[lease] opened for 20 s: first tick %.2f ms, loop running=%s", (clock() - t0) * 1000, tostring(veafCampaign.realtimeLoop ~= nil))
    timer.scheduleFunction(function()
      log("[lease] at +19 s: %d messages sent by the loop (%s), loop running=%s", sent.count - before, (function()
        local t = {}
        for k, v in pairs(sent.byCommand) do
          table.insert(t, k .. "=" .. v)
        end
        return table.concat(t, ",")
      end)(), tostring(veafCampaign.realtimeLoop ~= nil))
      before = sent.count
    end, nil, timer.getTime() + 19)
    timer.scheduleFunction(function()
      log("[lease] closed, +25..+85 s: %d messages, loop running=%s", sent.count - before, tostring(veafCampaign.realtimeLoop ~= nil))
    end, nil, timer.getTime() + 85)
  end

  local function activateAllZones()
    local n = 0
    for number in ipairs(veafCombatZone and veafCombatZone.zonesList or {}) do
      local ok = pcall(veafCombatZone.ActivateZoneNumber, number, true)
      if ok then
        n = n + 1
      end
    end
    log("[stress] asked %d combat zones to activate", n)
  end

  log("armed: os.clock=%s, net.lua2json=%s, veafCampaign=%s, DCS %s", tostring(clock ~= nil), tostring(net and net.lua2json ~= nil), tostring(veafCampaign ~= nil), tostring(_APP_VERSION))
  timer.scheduleFunction(function()
    measureAll("start")
    activateAllZones()
  end, nil, timer.getTime() + 90)
  timer.scheduleFunction(function()
    measureAll("allzones")
    measureLease()
  end, nil, timer.getTime() + 240)
  timer.scheduleFunction(function()
    log("done")
  end, nil, timer.getTime() + 340)
end
