--- Tests for veafCampaign.lua's incremental save (FEAT-CAMPAIGN-SAVE-INCREMENTAL 01): a snapshot in memory in one tick,
--- drained into the file a batch per tick, into the older of two slots, with a keyword that ends a whole file; the
--- reload takes the newest complete slot.
local _base = debug.getinfo(1, "S").source:match("^@(.+)[\\/]") or "."
luaunit = dofile(_base .. "/luaunit.lua")
dofile(_base .. "/dcs_mocks.lua")
local src = _base .. "/../../src/scripts/veaf"
dofile(src .. "/veaf.lua")
dofile(src .. "/veafI18n.lua")
dofile(src .. "/veafScheduler.lua")
dofile(src .. "/veafMath.lua")
dofile(src .. "/veafGeo.lua")
dofile(src .. "/veafMissionDb.lua")
dofile(src .. "/veafDcsSpawner.lua")
dofile(src .. "/dcsUnits.lua")
dofile(src .. "/veafUnits.lua")
dofile(src .. "/veafCasMission.lua")
dofile(src .. "/veafEventHandler.lua")
dofile(src .. "/veafRadio.lua")
dofile(src .. "/veafLive.lua")
dofile(src .. "/veafCampaign.lua")

-- ---------------------------------------------------------------------------
-- Helpers
-- ---------------------------------------------------------------------------

local function garrison(name)
  return {
    {
      name = name .. " garrison",
      units = {
        { type = "T-72B", x = 10, z = 20, heading = 1, alive = true },
        { type = "BMP-2", x = 11, z = 21, heading = 2, alive = true },
        { type = "Ural-375", x = 12, z = 22, heading = 3, alive = true },
      },
    },
  }
end

local function zone(name, owner, x)
  return {
    name = name,
    x = x,
    z = 0,
    radius = 2000,
    owner = owner,
    size = { size = 1, defense = 1, armor = 1, long_range_sam = false },
    garrison = owner ~= "neutral" and garrison(name) or nil,
  }
end

local function persistentData(dynamic)
  return {
    format_version = 1,
    campaign = "Caucasus Front",
    mission = 1,
    persistent = true,
    player_side = "blue",
    dynamic = dynamic or {},
    zones = { zone("Kobuleti", "blue", 0), zone("Senaki", "red", 50000), zone("Poti", "red", 100000) },
    connections = { { "Kobuleti", "Senaki" }, { "Senaki", "Poti" } },
    sides = {},
    scenery_destroyed = { { id = 11, x = 1, z = 2 }, { id = 12, x = 3, z = 4 }, { id = 13, x = 5, z = 6 } },
  }
end

local FOLDER = "C:\\Saved Games\\DCS\\Missions\\Saves\\Caucasus Front\\"
local SLOT_A = FOLDER .. "persistent.state"
local SLOT_B = FOLDER .. "persistent.state.b"

--- A file system in memory: `w` replaces, `a` appends, and every open is counted. `failOpenAfter` makes every open
--- past that many writes fail.
local function memoryFileSystem(self)
  self.files, self.opens, self.writeOpens = self.files or {}, 0, 0
  local this = self
  local fsIo = {
    open = function(path, mode)
      this.opens = this.opens + 1
      if mode == "r" then
        local content = this.files[path]
        if content == nil then
          return nil, "No such file"
        end
        return {
          read = function()
            return content
          end,
          close = function()
            return true
          end,
        }
      end
      this.writeOpens = this.writeOpens + 1
      if this.failOpenAfter and this.writeOpens > this.failOpenAfter then
        return nil, "disk full"
      end
      local chunks = { mode == "a" and (this.files[path] or "") or "" }
      local file = {}
      file.write = function(_, text)
        table.insert(chunks, text)
        return file
      end
      file.close = function()
        this.files[path] = table.concat(chunks)
        return true
      end
      return file
    end,
  }
  local fsLfs = {
    writedir = function()
      return "C:\\Saved Games\\DCS\\"
    end,
    mkdir = function()
      return true
    end,
  }
  veafCampaign.fileSystem = function()
    if this.sanitized then
      return nil, nil, nil
    end
    return fsIo, fsLfs, nil
  end
end

--- The `seq` a file's keyword line closes it with, or nil when it has none.
local function keywordOf(content)
  return content and tonumber(content:match("\n%-%- VEAF%-STATE%-COMPLETE (%d+)%s*$"))
end

local function load(content)
  return assert(loadstring(content))()
end

--- A complete slot, as the module writes it: the state with its `seq`, and the keyword line.
local function completeSlot(seq, owner)
  return string.format('return {["seq"]=%d,["campaign"]="Caucasus Front",["format_version"]=1,', seq)
    .. string.format('["zones"]={["Senaki"]={["owner"]="%s"}}}\n-- VEAF-STATE-COMPLETE %d\n', owner, seq)
end

--- Let the drain run its ticks up to `seconds` from now.
local function drainFor(seconds)
  dcs_mocks.runScheduled(timer.getTime() + seconds)
end

local function setUp(self)
  dcs_mocks.reset()
  self.saved = {
    fileSystem = veafCampaign.fileSystem,
    callbacks = veafEventHandler.callbacks,
    surface = land.getSurfaceType,
    LOtoLL = coord.LOtoLL,
    LLtoMGRS = coord.LLtoMGRS,
    serialize = veafCampaign.serialize,
    language = veaf.config.language,
  }
  veaf.config.language = "en"
  veafEventHandler.callbacks = {}
  land.getSurfaceType = function()
    return land.SurfaceType.LAND
  end
  coord.LOtoLL = function(point)
    return 42 + point.x / 100000, 41 + point.z / 100000, 0
  end
  self.files, self.sanitized, self.failOpenAfter = {}, nil, nil
  memoryFileSystem(self)
  veafCampaign.listeners = {}
  veafCampaign.saveParts = {}
  dcs_mocks.currentTime = 100
end

local function tearDown(self)
  veafCampaign.fileSystem = self.saved.fileSystem
  veafEventHandler.callbacks = self.saved.callbacks
  land.getSurfaceType = self.saved.surface
  coord.LOtoLL, coord.LLtoMGRS = self.saved.LOtoLL, self.saved.LLtoMGRS
  veafCampaign.serialize = self.saved.serialize
  veaf.config.language = self.saved.language
  veafCampaign.data = nil
  veafCampaign.listeners = {}
  veafCampaign.saveParts = {}
  veafCampaign.convoys = {}
  veafCampaign.stateUnwritableReported = nil
  veafCampaign.drain = nil
  dcs_mocks.clearUnitsAndGroups()
end

local function start(self, dynamic)
  veafCampaign.data = persistentData(dynamic)
  veafCampaign.initialize()
end

-- ---------------------------------------------------------------------------
-- The synchronous write: two slots in turn, keyword last
-- ---------------------------------------------------------------------------
TestCampaignSaveSync = { setUp = setUp, tearDown = tearDown }

function TestCampaignSaveSync:test_the_first_save_goes_to_the_first_slot_and_ends_with_its_keyword()
  start(self)
  luaunit.assertTrue(veafCampaign.writeState())
  local content = self.files[SLOT_A]
  luaunit.assertNil(self.files[SLOT_B])
  luaunit.assertEquals(content:sub(1, 17), 'return {["seq"]=1')
  luaunit.assertEquals(keywordOf(content), 1)
  luaunit.assertEquals(load(content).seq, 1)
end

function TestCampaignSaveSync:test_saves_alternate_between_the_slots_the_older_one_written()
  start(self)
  veafCampaign.writeState()
  veafCampaign.writeState()
  luaunit.assertEquals(keywordOf(self.files[SLOT_A]), 1)
  luaunit.assertEquals(keywordOf(self.files[SLOT_B]), 2)
  veafCampaign.writeState()
  luaunit.assertEquals(keywordOf(self.files[SLOT_A]), 3)
  luaunit.assertEquals(keywordOf(self.files[SLOT_B]), 2)
end

function TestCampaignSaveSync:test_the_file_holds_the_state_table_and_its_seq()
  start(self)
  veafCampaign.writeState()
  local written = load(self.files[SLOT_A])
  local expected = veafCampaign.stateTable()
  expected.seq = 1
  luaunit.assertEquals(written, expected)
end

function TestCampaignSaveSync:test_the_mission_end_writes_a_complete_slot_at_once()
  start(self)
  veafCampaign.onMissionEnd()
  luaunit.assertEquals(keywordOf(self.files[SLOT_A]), 1)
end

function TestCampaignSaveSync:test_the_end_of_the_campaign_writes_a_complete_slot_at_once()
  start(self)
  veafCampaign.endCampaign("victory")
  luaunit.assertEquals(keywordOf(self.files[SLOT_A]), 1)
  luaunit.assertTrue(load(self.files[SLOT_A]).reset)
end

function TestCampaignSaveSync:test_the_end_of_the_campaign_during_a_drain_takes_its_slot_and_stops_it()
  start(self, { save_batch_units = 2 })
  veafCampaign.writeState() -- slot A, seq 1
  veafCampaign.startSave()
  drainFor(0.05) -- one batch into slot B
  luaunit.assertNil(keywordOf(self.files[SLOT_B]))
  veafCampaign.endCampaign("reset")
  luaunit.assertEquals(keywordOf(self.files[SLOT_B]), 3)
  luaunit.assertEquals(keywordOf(self.files[SLOT_A]), 1)
  local written = self.files[SLOT_B]
  drainFor(5)
  -- the drain cut short writes nothing more
  luaunit.assertEquals(self.files[SLOT_B], written)
  luaunit.assertEquals(keywordOf(self.files[SLOT_A]), 1)
end

function TestCampaignSaveSync:test_a_sanitized_install_is_reported_once_and_starts_no_drain()
  start(self)
  self.sanitized = true
  luaunit.assertFalse(veafCampaign.startSave())
  luaunit.assertFalse(veafCampaign.writeState())
  luaunit.assertNil(veafCampaign.drain)
  luaunit.assertEquals(#dcs_mocks.messagesContaining("cannot"), 1)
end

-- ---------------------------------------------------------------------------
-- The snapshot and the drain
-- ---------------------------------------------------------------------------
TestCampaignSaveDrain = { setUp = setUp, tearDown = tearDown }

function TestCampaignSaveDrain:test_the_batch_size_is_a_campaign_setting_of_50_units()
  start(self)
  luaunit.assertEquals(veafCampaign.setting("save_batch_units"), 50)
end

function TestCampaignSaveDrain:test_the_snapshot_tick_does_no_coord_call_no_serialization_and_no_disk()
  start(self)
  local coordCalls, serializeCalls = 0, 0
  coord.LOtoLL = function()
    coordCalls = coordCalls + 1
    return 0, 0, 0
  end
  coord.LLtoMGRS = function()
    coordCalls = coordCalls + 1
    return {}
  end
  local serialize = veafCampaign.serialize
  veafCampaign.serialize = function(value)
    serializeCalls = serializeCalls + 1
    return serialize(value)
  end
  self.opens = 0
  luaunit.assertTrue(veafCampaign.startSave())
  luaunit.assertEquals(coordCalls, 0)
  luaunit.assertEquals(serializeCalls, 0)
  luaunit.assertEquals(self.opens, 0)
  luaunit.assertNotNil(veafCampaign.drain)
end

function TestCampaignSaveDrain:test_the_drain_writes_the_state_in_several_ticks_and_closes_it_with_the_keyword()
  start(self, { save_batch_units = 2 })
  veafCampaign.startSave()
  drainFor(0.05)
  luaunit.assertNotNil(self.files[SLOT_A])
  luaunit.assertNil(keywordOf(self.files[SLOT_A]))
  local ticks = 1
  while veafCampaign.drain and ticks < 100 do
    drainFor(0.05)
    ticks = ticks + 1
  end
  luaunit.assertTrue(ticks > 3)
  luaunit.assertNil(veafCampaign.drain)
  luaunit.assertEquals(keywordOf(self.files[SLOT_A]), 1)
  local written = load(self.files[SLOT_A])
  luaunit.assertEquals(written.zones.Senaki.owner, "red")
  luaunit.assertEquals(#written.scenery_destroyed, 3)
  luaunit.assertEquals(#written.sitac.units, 9)
  luaunit.assertEquals(written.sitac.campaign, "Caucasus Front")
  luaunit.assertEquals(veafCampaign.counters.stateWrites, 1)
  luaunit.assertTrue(veafCampaign.lastWriteOk)
end

function TestCampaignSaveDrain:test_the_supply_block_is_built_by_the_drain_not_by_the_snapshot()
  start(self, { save_batch_units = 2 })
  local saved, calls = veafCampaignLogistics, 0
  veafCampaignLogistics = {
    active = true,
    stock = function()
      return 100
    end,
    sitacSupply = function(side)
      calls = calls + 1
      return { stock = side == "blue" and 600 or 250 }
    end,
  }
  veafCampaign.startSave()
  local atSnapshot = calls
  drainFor(5)
  veafCampaignLogistics = saved
  luaunit.assertEquals(atSnapshot, 0)
  local written = load(self.files[SLOT_A])
  luaunit.assertEquals(written.sitac.supply, { blue = { stock = 600 }, red = { stock = 250 } })
end

function TestCampaignSaveDrain:test_the_sitac_block_names_the_players_side_blue_by_default()
  start(self)
  local sitac = veafCampaign.stateTable().sitac
  luaunit.assertEquals(sitac.player_side, "blue")
  luaunit.assertNil(sitac.sides.player_side)
end

function TestCampaignSaveDrain:test_a_red_campaign_writes_red_as_the_players_side_in_the_drained_file()
  local data = persistentData({ save_batch_units = 2 })
  data.player_side = "red"
  veafCampaign.data = data
  veafCampaign.initialize()
  veafCampaign.startSave()
  drainFor(5)
  local written = load(self.files[SLOT_A])
  luaunit.assertEquals(written.sitac.player_side, "red")
  luaunit.assertNil(written.sitac.sides.player_side)
  -- and in the one-go write too
  veafCampaign.writeState()
  luaunit.assertEquals(load(self.files[SLOT_B]).sitac.player_side, "red")
end

function TestCampaignSaveDrain:test_a_drain_holds_the_state_of_its_snapshot()
  start(self, { save_batch_units = 1 })
  veafCampaign.startSave()
  -- after the snapshot, the zone changes hands: the file says what was true at the snapshot
  veafCampaign.zones["Senaki"].entry.owner = "neutral"
  drainFor(5)
  luaunit.assertEquals(load(self.files[SLOT_A]).zones.Senaki.owner, "red")
end

function TestCampaignSaveDrain:test_the_drain_is_written_to_the_older_slot()
  self.files[SLOT_A] = completeSlot(7, "blue")
  self.files[SLOT_B] = completeSlot(4, "blue")
  start(self)
  veafCampaign.startSave()
  drainFor(5)
  luaunit.assertEquals(keywordOf(self.files[SLOT_A]), 7)
  luaunit.assertEquals(keywordOf(self.files[SLOT_B]), 8)
end

function TestCampaignSaveDrain:test_a_legacy_file_is_kept_until_a_slot_is_complete()
  self.files[SLOT_A] = 'return {campaign="Caucasus Front",format_version=1,zones={Senaki={owner="blue"}}}'
  start(self)
  veafCampaign.startSave()
  drainFor(5)
  luaunit.assertEquals(keywordOf(self.files[SLOT_B]), 1)
  luaunit.assertStrContains(self.files[SLOT_A], 'owner="blue"')
end

function TestCampaignSaveDrain:test_no_new_snapshot_while_a_drain_is_open()
  start(self, { save_batch_units = 1 })
  dcs_mocks.currentTime = 160
  veafCampaign.beat()
  local drain = veafCampaign.drain
  luaunit.assertNotNil(drain)
  local due = veafCampaign.nextStateWrite
  luaunit.assertEquals(due, 220)
  -- the drain is still open a full interval later: the beat leaves it alone
  dcs_mocks.currentTime = 230
  veafCampaign.beat()
  luaunit.assertIs(veafCampaign.drain, drain)
  luaunit.assertEquals(veafCampaign.nextStateWrite, due)
end

function TestCampaignSaveDrain:test_a_write_error_closes_the_slot_as_invalid_and_never_stops_the_beat()
  start(self, { save_batch_units = 2 })
  veafCampaign.writeState() -- slot A, seq 1
  self.writeOpens, self.failOpenAfter = 0, 2
  veafCampaign.startSave()
  drainFor(5)
  luaunit.assertNil(veafCampaign.drain)
  luaunit.assertFalse(veafCampaign.lastWriteOk)
  luaunit.assertNil(keywordOf(self.files[SLOT_B]))
  luaunit.assertEquals(keywordOf(self.files[SLOT_A]), 1)
  luaunit.assertEquals(#dcs_mocks.findLog("cannot write the campaign state"), 1)
  -- the next beat takes a new snapshot, into the same invalid slot
  self.failOpenAfter = nil
  dcs_mocks.currentTime = timer.getTime() + 10
  veafCampaign.beat()
  luaunit.assertNotNil(veafCampaign.drain)
  drainFor(5)
  luaunit.assertEquals(keywordOf(self.files[SLOT_B]), 3)
end

-- ---------------------------------------------------------------------------
-- A kill during a drain: the reload takes the newest complete slot
-- ---------------------------------------------------------------------------
TestCampaignSaveReload = { setUp = setUp, tearDown = tearDown }

--- Start a drain over a complete slot A (Senaki neutral), let it run for `seconds`, then reload as a restart would.
local function killDuringDrain(self, seconds, cut)
  start(self, { save_batch_units = 2 })
  veafCampaign.zones["Senaki"].entry.owner = "neutral"
  veafCampaign.zones["Senaki"].entry.garrison = nil
  veafCampaign.writeState() -- slot A, seq 1, Senaki neutral
  veafCampaign.zones["Senaki"].entry.owner = "blue"
  veafCampaign.startSave()
  drainFor(seconds)
  if cut then
    self.files[SLOT_B] = cut(self.files[SLOT_B])
  end
  veafCampaign.drain = nil -- the process is gone
  veafCampaign.data = persistentData()
  veafCampaign.initialize()
end

function TestCampaignSaveReload:test_a_drain_cut_after_its_header_reloads_the_other_slot()
  killDuringDrain(self, 0.05)
  luaunit.assertEquals(veafCampaign.loadResult, "loaded")
  luaunit.assertEquals(veafCampaign.zones["Senaki"].entry.owner, "neutral")
end

function TestCampaignSaveReload:test_a_drain_cut_in_its_middle_reloads_the_other_slot()
  killDuringDrain(self, 0.25)
  luaunit.assertNotNil(self.files[SLOT_B])
  luaunit.assertEquals(veafCampaign.loadResult, "loaded")
  luaunit.assertEquals(veafCampaign.zones["Senaki"].entry.owner, "neutral")
end

function TestCampaignSaveReload:test_a_drain_cut_before_its_keyword_reloads_the_other_slot()
  -- the whole table is there and loads: only the keyword line is missing
  killDuringDrain(self, 5, function(content)
    return (content:gsub("\n%-%- VEAF%-STATE%-COMPLETE %d+%s*$", "\n"))
  end)
  luaunit.assertEquals(veafCampaign.loadResult, "loaded")
  luaunit.assertEquals(veafCampaign.zones["Senaki"].entry.owner, "neutral")
end

function TestCampaignSaveReload:test_a_drain_finished_reloads_its_slot()
  killDuringDrain(self, 5)
  luaunit.assertEquals(veafCampaign.zones["Senaki"].entry.owner, "blue")
end

function TestCampaignSaveReload:test_of_two_complete_slots_the_highest_seq_wins()
  self.files[SLOT_A] = completeSlot(3, "neutral")
  self.files[SLOT_B] = completeSlot(4, "blue")
  start(self)
  luaunit.assertEquals(veafCampaign.zones["Senaki"].entry.owner, "blue")
  luaunit.assertEquals(#dcs_mocks.findLog("persistent%.state%.b"), 1)
  self.files[SLOT_A] = completeSlot(5, "neutral")
  start(self)
  luaunit.assertEquals(veafCampaign.zones["Senaki"].entry.owner, "neutral")
end

function TestCampaignSaveReload:test_a_complete_slot_wins_over_a_newer_cut_one()
  self.files[SLOT_A] = completeSlot(3, "neutral")
  self.files[SLOT_B] = 'return {["seq"]=4,["campaign"]="Caucasus Front",["format_version"]=1,["zones"]={["Senaki"]={["ow'
  start(self)
  luaunit.assertEquals(veafCampaign.loadResult, "loaded")
  luaunit.assertEquals(veafCampaign.zones["Senaki"].entry.owner, "neutral")
end

function TestCampaignSaveReload:test_with_no_complete_slot_a_legacy_file_is_read()
  self.files[SLOT_A] = 'return {campaign="Caucasus Front",format_version=1,zones={Senaki={owner="blue"}}}'
  self.files[SLOT_B] = 'return {["seq"]=1,["campaign"]="Caucasus Front",["format_version"]=1,["zones"]={'
  start(self)
  luaunit.assertEquals(veafCampaign.loadResult, "loaded")
  luaunit.assertEquals(veafCampaign.zones["Senaki"].entry.owner, "blue")
end

function TestCampaignSaveReload:test_a_cut_slot_is_never_read_as_a_legacy_file()
  -- it loads, but carries a seq and no keyword: a drain cut short, not a file of before the slots
  self.files[SLOT_A] = 'return {["seq"]=2,["campaign"]="Caucasus Front",["format_version"]=1,["zones"]={["Senaki"]={["owner"]="blue"}}}'
  start(self)
  luaunit.assertEquals(veafCampaign.loadResult, "unreadable")
  luaunit.assertEquals(veafCampaign.zones["Senaki"].entry.owner, "red")
end

local LEGACY_TMP = 'return {campaign="Caucasus Front",format_version=1,zones={Senaki={owner="neutral"}}}'

function TestCampaignSaveReload:test_with_no_complete_slot_the_legacy_temporary_is_read_even_under_a_cut_slot()
  self.files[SLOT_A] = 'return {["seq"]=2,["campaign"]="Caucasus Front",["format_version"]=1,["zones"]={["Senaki"]={["owner"]="blue"}}}'
  self.files[SLOT_A .. ".tmp"] = LEGACY_TMP
  start(self)
  luaunit.assertEquals(veafCampaign.loadResult, "loaded")
  luaunit.assertEquals(veafCampaign.zones["Senaki"].entry.owner, "neutral")
end

function TestCampaignSaveReload:test_a_campaign_resumed_from_its_temporary_survives_a_first_save_cut_short()
  -- the upgrade: persistent.state cut short (#1146), only its legacy temporary whole
  self.files[SLOT_A] = 'return {campaign="Caucasus Fr'
  self.files[SLOT_A .. ".tmp"] = LEGACY_TMP
  start(self, { save_batch_units = 2 })
  luaunit.assertEquals(veafCampaign.zones["Senaki"].entry.owner, "neutral")
  local untouched = self.files[SLOT_A]
  -- the first save, killed during its drain: it went to the second slot, never over persistent.state
  veafCampaign.startSave()
  drainFor(0.1)
  luaunit.assertNotNil(self.files[SLOT_B])
  luaunit.assertNil(keywordOf(self.files[SLOT_B]))
  luaunit.assertEquals(self.files[SLOT_A], untouched)
  veafCampaign.drain = nil -- the process is gone
  veafCampaign.data = persistentData()
  veafCampaign.initialize()
  luaunit.assertEquals(veafCampaign.loadResult, "loaded")
  luaunit.assertEquals(veafCampaign.zones["Senaki"].entry.owner, "neutral")
end

function TestCampaignSaveReload:test_a_campaign_resumed_from_its_temporary_writes_the_second_slot_first()
  self.files[SLOT_A .. ".tmp"] = LEGACY_TMP
  start(self)
  veafCampaign.writeState()
  luaunit.assertNil(self.files[SLOT_A])
  luaunit.assertEquals(keywordOf(self.files[SLOT_B]), 1)
end

function TestCampaignSaveReload:test_with_neither_slot_the_campaign_is_fresh()
  start(self)
  luaunit.assertEquals(veafCampaign.loadResult, "fresh")
end

function TestCampaignSaveReload:test_the_next_seq_follows_the_highest_one_on_disk_even_cut()
  self.files[SLOT_A] = completeSlot(3, "neutral")
  self.files[SLOT_B] = 'return {["seq"]=9,["campaign"]="Caucasus Front"'
  start(self)
  veafCampaign.writeState()
  luaunit.assertEquals(keywordOf(self.files[SLOT_B]), 10)
end

-- ---------------------------------------------------------------------------
-- A unit's place: where it is in the world, else its record
-- ---------------------------------------------------------------------------
TestCampaignSaveUnitPlace = { setUp = setUp, tearDown = tearDown }

local function garrisonUnits(records, zoneName)
  local found = {}
  for _, record in ipairs(records) do
    if record.kind == "garrison" and record.zone == zoneName then
      table.insert(found, record)
    end
  end
  return found
end

function TestCampaignSaveUnitPlace:test_a_unit_of_an_awake_zone_is_written_where_it_is()
  start(self)
  veafCampaign.zones["Senaki"].awake = true
  dcs_mocks.addUnit("Senaki garrison #2", {
    getPoint = function()
      return { x = 5000, y = 0, z = 7000 }
    end,
  })
  local units = garrisonUnits(veafCampaign.sitacUnitRecords(), "Senaki")
  luaunit.assertEquals(#units, 3)
  -- the first is not in the world: its record
  luaunit.assertEquals({ units[1].x, units[1].z }, { 10, 20 })
  luaunit.assertEquals({ units[2].x, units[2].z }, { 5000, 7000 })
end

function TestCampaignSaveUnitPlace:test_a_unit_of_a_sleeping_zone_keeps_its_record()
  start(self)
  veafCampaign.zones["Senaki"].awake = false
  dcs_mocks.addUnit("Senaki garrison #2", {
    getPoint = function()
      return { x = 5000, y = 0, z = 7000 }
    end,
  })
  local units = garrisonUnits(veafCampaign.sitacUnitRecords(), "Senaki")
  luaunit.assertEquals({ units[2].x, units[2].z }, { 11, 21 })
end

function TestCampaignSaveUnitPlace:test_the_written_unit_carries_the_place_converted()
  start(self)
  veafCampaign.zones["Senaki"].awake = true
  dcs_mocks.addUnit("Senaki garrison #1", {
    getPoint = function()
      return { x = 100000, y = 0, z = 0 }
    end,
  })
  local units = veafCampaign.stateTable().sitac.units
  local found
  for _, unit in ipairs(units) do
    if unit.zone == "Senaki" and unit.type == "T-72B" then
      found = unit
    end
  end
  luaunit.assertEquals(found.lat, 43)
  luaunit.assertEquals(found.lon, 41)
end

os.exit(luaunit.LuaUnit.run())
