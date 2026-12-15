--- Tests for the destroyed scenery's file (FEAT-CAMPAIGN-SCENERY-SAVE 01): written when an object falls, not every
--- minute, in two slots with the keyword of FEAT-CAMPAIGN-SAVE-INCREMENTAL, and no longer in `persistent.state`.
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
    zones = { zone("Kobuleti", "blue", 0), zone("Senaki", "red", 50000) },
    connections = { { "Kobuleti", "Senaki" } },
    sides = {},
    scenery_destroyed = { { id = 11, x = 1, z = 2 }, { id = 12, x = 3, z = 4 }, { id = 13, x = 5, z = 6 } },
  }
end

local FOLDER = "C:\\Saved Games\\DCS\\Missions\\Saves\\Caucasus Front\\"
local SLOT_A = FOLDER .. "persistent.state"
local SLOT_B = FOLDER .. "persistent.state.b"
local SCEN_A = FOLDER .. "persistent.scenery"
local SCEN_B = FOLDER .. "persistent.scenery.b"

--- A file system in memory: `w` replaces, `a` appends. `failOpenAfter` makes every write open past that many fail.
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
      if this.failPath and path:find(this.failPath, 1, true) then
        return nil, "refused"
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

--- A complete state slot, as the module writes it.
local function completeSlot(seq, owner)
  return string.format('return {["seq"]=%d,["campaign"]="Caucasus Front",["format_version"]=1,', seq)
    .. string.format('["zones"]={["Senaki"]={["owner"]="%s"}}}\n-- VEAF-STATE-COMPLETE %d\n', owner, seq)
end

--- A complete scenery slot, as the module writes it.
local function sceneryFile(seq, ids)
  local records = {}
  for _, id in ipairs(ids) do
    table.insert(records, string.format('{["id"]=%d,["x"]=%d,["z"]=%d}', id, id, -id))
  end
  return string.format('return {["seq"]=%d,["scenery_destroyed"]={%s}}\n-- VEAF-STATE-COMPLETE %d\n', seq, table.concat(records, ","), seq)
end

local function without(text, pattern)
  return (text:gsub(pattern, ""))
end

local function idsOf(list)
  local ids = {}
  for _, record in ipairs(list) do
    table.insert(ids, record.id)
  end
  table.sort(ids)
  return ids
end

--- Let the drains run their ticks up to `seconds` from now.
local function drainFor(seconds)
  dcs_mocks.runScheduled(timer.getTime() + seconds)
end

--- A scenery object falling, as `veafEventHandler` hands it to `veafMissionDb`.
local function fall(id, x, z)
  local object = {
    id_ = id,
    getName = function()
      return id
    end,
    getCategory = function()
      return Object.Category.SCENERY
    end,
  }
  local previous = Object.getPosition
  Object.getPosition = function()
    return { p = { x = x or id, y = 0, z = z or -id } }
  end
  local recorded = veafMissionDb.recordDestroyedScenery({ dcsInitiator = object, initiator = { unitType = "House" } })
  Object.getPosition = previous
  return recorded
end

--- A beat, then every drain it opened to its end.
local function beatAndDrain()
  dcs_mocks.currentTime = dcs_mocks.currentTime + 10
  veafCampaign.beat()
  drainFor(30)
end

local function setUp(self)
  dcs_mocks.reset()
  self.saved = {
    fileSystem = veafCampaign.fileSystem,
    callbacks = veafEventHandler.callbacks,
    surface = land.getSurfaceType,
    LOtoLL = coord.LOtoLL,
    LLtoMGRS = coord.LLtoMGRS,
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
  self.files, self.sanitized, self.failOpenAfter, self.failPath = {}, nil, nil, nil
  memoryFileSystem(self)
  veafCampaign.listeners = {}
  veafCampaign.saveParts = {}
  veafMissionDb.destroyedScenery = {}
  dcs_mocks.currentTime = 100
end

local function tearDown(self)
  veafCampaign.fileSystem = self.saved.fileSystem
  veafEventHandler.callbacks = self.saved.callbacks
  land.getSurfaceType = self.saved.surface
  coord.LOtoLL, coord.LLtoMGRS = self.saved.LOtoLL, self.saved.LLtoMGRS
  veaf.config.language = self.saved.language
  veafCampaign.data = nil
  veafCampaign.listeners = {}
  veafCampaign.saveParts = {}
  veafCampaign.convoys = {}
  veafCampaign.stateUnwritableReported = nil
  veafCampaign.drain, veafCampaign.sceneryDrain, veafCampaign.sceneryDirty, veafCampaign.sceneryRanks = nil, nil, nil, nil
  veafCampaign.sceneryCovered, veafCampaign.sceneryFailureReported = nil, nil
  veafMissionDb.destroyedScenery = {}
  dcs_mocks.clearUnitsAndGroups()
end

local function start(_, dynamic)
  veafCampaign.data = persistentData(dynamic)
  veafCampaign.initialize()
end

--- Start a campaign whose data table declares no destroyed scenery, like a real persistent one.
local function startBare()
  veafCampaign.data = persistentData()
  veafCampaign.data.scenery_destroyed = {}
  veafCampaign.initialize()
end

-- ---------------------------------------------------------------------------
-- The event, and the write it brings
-- ---------------------------------------------------------------------------
TestCampaignSceneryWrite = { setUp = setUp, tearDown = tearDown }

function TestCampaignSceneryWrite:test_a_destruction_raises_the_flag_through_the_scenery_register()
  start(self)
  luaunit.assertNotEquals(veafCampaign.sceneryDirty, true)
  luaunit.assertTrue(fall(500))
  luaunit.assertTrue(veafCampaign.sceneryDirty)
end

function TestCampaignSceneryWrite:test_an_object_that_is_not_scenery_raises_nothing()
  start(self)
  local unit = {
    getCategory = function()
      return Object.Category.UNIT
    end,
  }
  luaunit.assertFalse(veafMissionDb.recordDestroyedScenery({ dcsInitiator = unit }))
  luaunit.assertNotEquals(veafCampaign.sceneryDirty, true)
end

function TestCampaignSceneryWrite:test_without_a_destruction_the_scenery_file_is_never_written()
  start(self)
  for _ = 1, 8 do
    beatAndDrain()
  end
  luaunit.assertNil(self.files[SCEN_A])
  luaunit.assertNil(self.files[SCEN_B])
  luaunit.assertNotNil(self.files[SLOT_A]) -- the state itself was saved
end

function TestCampaignSceneryWrite:test_a_destruction_is_written_at_the_next_beat_as_a_complete_slot()
  start(self)
  fall(500)
  fall(501)
  beatAndDrain()
  luaunit.assertEquals(keywordOf(self.files[SCEN_A]), 1)
  local written = load(self.files[SCEN_A])
  luaunit.assertEquals(written.seq, 1)
  luaunit.assertEquals(idsOf(written.scenery_destroyed), { 11, 12, 13, 500, 501 })
  luaunit.assertNotEquals(veafCampaign.sceneryDirty, true)
  luaunit.assertNil(veafCampaign.sceneryDrain)
end

function TestCampaignSceneryWrite:test_records_keep_their_exact_coordinates()
  start(self)
  fall(500, 127123.48486328125, -3.25)
  beatAndDrain()
  local record
  for _, item in ipairs(load(self.files[SCEN_A]).scenery_destroyed) do
    if item.id == 500 then
      record = item
    end
  end
  luaunit.assertEquals(record.x, 127123.48486328125)
  luaunit.assertEquals(record.z, -3.25)
end

function TestCampaignSceneryWrite:test_a_burst_inside_one_beat_costs_one_drain_by_batches()
  start(self)
  for id = 1000, 1099 do
    fall(id)
  end
  beatAndDrain()
  luaunit.assertEquals(keywordOf(self.files[SCEN_A]), 1)
  luaunit.assertNil(self.files[SCEN_B])
  luaunit.assertEquals(#load(self.files[SCEN_A]).scenery_destroyed, 103)
  luaunit.assertTrue(veafCampaign.counters.sceneryWrites == 1)
end

function TestCampaignSceneryWrite:test_a_destruction_during_a_drain_is_written_by_the_following_one_in_the_other_slot()
  start(self, { save_batch_units = 1 })
  fall(500)
  dcs_mocks.currentTime = dcs_mocks.currentTime + 10
  veafCampaign.beat()
  drainFor(0.05)
  luaunit.assertNotNil(veafCampaign.sceneryDrain)
  fall(501)
  luaunit.assertTrue(veafCampaign.sceneryDirty)
  drainFor(30)
  luaunit.assertEquals(keywordOf(self.files[SCEN_A]), 1)
  luaunit.assertEquals(#load(self.files[SCEN_A]).scenery_destroyed, 4) -- 501 is not in the first
  dcs_mocks.currentTime = dcs_mocks.currentTime + 10
  veafCampaign.beat()
  drainFor(30)
  luaunit.assertEquals(keywordOf(self.files[SCEN_B]), 2)
  luaunit.assertEquals(#load(self.files[SCEN_B]).scenery_destroyed, 5)
  luaunit.assertEquals(keywordOf(self.files[SCEN_A]), 1)
end

function TestCampaignSceneryWrite:test_a_write_error_leaves_the_slot_cut_and_the_flag_up_for_the_next_beat()
  start(self)
  fall(500)
  self.writeOpens, self.failOpenAfter = 0, 0
  beatAndDrain()
  -- the beats that run meanwhile try again and fail the same way: said once
  luaunit.assertNil(keywordOf(self.files[SCEN_A]))
  luaunit.assertNil(self.files[SCEN_B])
  luaunit.assertEquals(#dcs_mocks.findLog("persistent.scenery: disk full"), 1)
  self.failOpenAfter = nil
  beatAndDrain()
  luaunit.assertTrue(keywordOf(self.files[SCEN_A]) >= 2)
  luaunit.assertEquals(#load(self.files[SCEN_A]).scenery_destroyed, 4)
end

function TestCampaignSceneryWrite:test_a_sanitized_install_starts_no_scenery_drain()
  start(self)
  self.sanitized = true
  fall(500)
  veafCampaign.beat()
  luaunit.assertNil(veafCampaign.sceneryDrain)
end

-- ---------------------------------------------------------------------------
-- What the state keeps
-- ---------------------------------------------------------------------------
TestCampaignSceneryInState = { setUp = setUp, tearDown = tearDown }

function TestCampaignSceneryInState:test_the_state_carries_the_scenery_while_no_scenery_slot_is_complete()
  start(self)
  veafCampaign.writeState()
  luaunit.assertEquals(#load(self.files[SLOT_A]).scenery_destroyed, 3)
end

function TestCampaignSceneryInState:test_the_state_drops_the_scenery_once_a_scenery_slot_is_complete()
  start(self)
  fall(500)
  beatAndDrain()
  veafCampaign.writeState()
  veafCampaign.writeState()
  for _, slot in ipairs({ SLOT_A, SLOT_B }) do
    local state = load(self.files[slot])
    luaunit.assertNil(state.scenery_destroyed)
    luaunit.assertEquals(state.zones.Senaki.owner, "red")
    luaunit.assertEquals(state.sitac.campaign, "Caucasus Front")
  end
end

function TestCampaignSceneryInState:test_a_drained_state_drops_it_too()
  start(self)
  fall(500)
  beatAndDrain()
  veafCampaign.startSave()
  drainFor(30)
  luaunit.assertNil(load(self.files[SLOT_A]).scenery_destroyed)
  luaunit.assertEquals(keywordOf(self.files[SLOT_A]), 1)
end

function TestCampaignSceneryInState:test_a_failed_scenery_write_keeps_the_scenery_in_the_state()
  -- a whole slot is on disk from the reload, with the first records; then an object falls and the write is refused
  self.files[SLOT_A] = completeSlot(3, "blue")
  self.files[SCEN_A] = sceneryFile(4, { 1, 2 })
  startBare()
  fall(500)
  self.failPath = "persistent.scenery"
  beatAndDrain()
  luaunit.assertTrue(veafCampaign.sceneryFailureReported)
  veafCampaign.writeState()
  luaunit.assertEquals(idsOf(load(self.files[SLOT_B]).scenery_destroyed), { 1, 2, 500 })
  -- once a write goes through, the state leaves the scenery out again
  self.failPath = nil
  beatAndDrain()
  veafCampaign.writeState()
  luaunit.assertNil(load(self.files[SLOT_A]).scenery_destroyed)
end

function TestCampaignSceneryInState:test_the_state_leaves_the_scenery_out_when_the_reload_found_it_all_in_a_whole_slot()
  self.files[SLOT_A] = completeSlot(3, "blue")
  self.files[SCEN_A] = sceneryFile(4, { 1, 2 })
  startBare()
  veafCampaign.writeState()
  luaunit.assertNil(load(self.files[SLOT_B]).scenery_destroyed)
end

function TestCampaignSceneryInState:test_a_stale_file_of_another_campaign_does_not_count_as_on_disk()
  self.files[SLOT_A] = (completeSlot(3, "blue"):gsub('%["format_version"%]=1,', '["format_version"]=1,["reset"]=true,'))
  self.files[SCEN_A] = sceneryFile(4, { 21, 22 })
  self.failPath = "persistent.scenery" -- the file cannot be rewritten: it stays the other campaign's
  start(self) -- declares 11, 12, 13
  veafCampaign.startSave()
  drainFor(0.05)
  luaunit.assertEquals(idsOf(load(self.files[SCEN_A]).scenery_destroyed), { 21, 22 })
  drainFor(30)
  luaunit.assertEquals(idsOf(load(self.files[SLOT_B]).scenery_destroyed), { 11, 12, 13 })
end

function TestCampaignSceneryInState:test_the_state_carries_the_scenery_again_between_a_fall_and_the_end_of_its_drain()
  self.files[SLOT_A] = completeSlot(3, "blue")
  self.files[SCEN_A] = sceneryFile(4, { 1, 2 })
  startBare()
  fall(500)
  veafCampaign.startSave() -- a destruction waits for the next beat
  drainFor(1)
  luaunit.assertEquals(idsOf(load(self.files[SLOT_B]).scenery_destroyed), { 1, 2, 500 })
  -- and with the scenery drain open
  dcs_mocks.currentTime = dcs_mocks.currentTime + 10
  veafCampaign.beat()
  luaunit.assertNotNil(veafCampaign.sceneryDrain)
  drainFor(30)
  luaunit.assertNil(veafCampaign.sceneryDrain)
  veafCampaign.startSave()
  drainFor(30)
  luaunit.assertNil(load(self.files[SLOT_A]).scenery_destroyed)
end

function TestCampaignSceneryInState:test_a_legacy_state_reloaded_still_carries_the_scenery_in_a_state_saved_before_the_beat()
  self.files[SLOT_A] =
    'return {campaign="Caucasus Front",format_version=1,zones={Senaki={owner="blue"}},scenery_destroyed={{id=7,x=1,z=2},{id=8,x=3,z=4}}}'
  startBare()
  veafCampaign.startSave()
  luaunit.assertNil(self.files[SCEN_A])
  drainFor(0.05)
  luaunit.assertEquals(idsOf(veafCampaign.data.scenery_destroyed), { 7, 8 })
  drainFor(30)
  luaunit.assertEquals(idsOf(load(self.files[SLOT_B]).scenery_destroyed), { 7, 8 })
end

function TestCampaignSceneryInState:test_a_campaign_with_nothing_destroyed_carries_no_key_at_all()
  start(self)
  veafCampaign.data.scenery_destroyed = {}
  veafCampaign.writeState()
  luaunit.assertNil(load(self.files[SLOT_A]).scenery_destroyed)
end

function TestCampaignSceneryInState:test_an_episodic_campaign_keeps_the_scenery_in_its_state()
  veafCampaign.data = persistentData()
  veafCampaign.data.persistent = nil
  veafCampaign.initialize()
  fall(500)
  luaunit.assertEquals(#veafCampaign.stateTable().scenery_destroyed, 4)
end

-- ---------------------------------------------------------------------------
-- The reload, and the migration
-- ---------------------------------------------------------------------------
TestCampaignScenerySlots = { setUp = setUp, tearDown = tearDown }

function TestCampaignScenerySlots:test_the_reload_takes_the_newest_complete_scenery_slot()
  self.files[SLOT_A] = completeSlot(3, "blue")
  self.files[SCEN_A] = sceneryFile(4, { 1, 2 })
  self.files[SCEN_B] = sceneryFile(5, { 1, 2, 3 })
  startBare()
  luaunit.assertEquals(idsOf(veafCampaign.data.scenery_destroyed), { 1, 2, 3 })
end

function TestCampaignScenerySlots:test_a_scenery_slot_cut_short_is_never_read_while_a_complete_one_exists()
  self.files[SLOT_A] = completeSlot(3, "blue")
  self.files[SCEN_A] = sceneryFile(4, { 1, 2 })
  self.files[SCEN_B] = without(sceneryFile(5, { 1, 2, 3 }), "%-%- VEAF%-STATE%-COMPLETE 5\n")
  startBare()
  luaunit.assertEquals(idsOf(veafCampaign.data.scenery_destroyed), { 1, 2 })
  -- the cut slot is the one the next write replaces, under a seq not given before
  fall(9)
  beatAndDrain()
  luaunit.assertEquals(keywordOf(self.files[SCEN_B]), 6)
  luaunit.assertEquals(keywordOf(self.files[SCEN_A]), 4)
end

function TestCampaignScenerySlots:test_a_state_that_still_holds_the_scenery_is_read_once_and_the_new_file_takes_over()
  self.files[SLOT_A] =
    'return {campaign="Caucasus Front",format_version=1,zones={Senaki={owner="blue"}},scenery_destroyed={{id=7,x=1,z=2},{id=8,x=3,z=4}}}'
  start(self)
  luaunit.assertEquals(idsOf(veafCampaign.data.scenery_destroyed), { 7, 8 })
  luaunit.assertTrue(veafCampaign.sceneryDirty)
  beatAndDrain()
  luaunit.assertEquals(idsOf(load(self.files[SCEN_A]).scenery_destroyed), { 7, 8 })
  veafCampaign.writeState()
  luaunit.assertNil(load(self.files[SLOT_B]).scenery_destroyed)
end

function TestCampaignScenerySlots:test_the_state_and_the_file_are_merged_by_id()
  local legacy =
    completeSlot(3, "blue"):gsub('%["zones"%]', '["scenery_destroyed"]={{["id"]=7,["x"]=1,["z"]=2},{["id"]=2,["x"]=2,["z"]=-2}},["zones"]')
  self.files[SLOT_A] = legacy
  self.files[SCEN_A] = sceneryFile(4, { 1, 2 })
  start(self)
  luaunit.assertEquals(idsOf(veafCampaign.data.scenery_destroyed), { 1, 2, 7 })
  luaunit.assertTrue(veafCampaign.sceneryDirty)
end

function TestCampaignScenerySlots:test_a_state_with_no_scenery_and_no_scenery_file_breaks_nothing()
  self.files[SLOT_A] = completeSlot(3, "blue")
  veafCampaign.data = persistentData()
  veafCampaign.data.scenery_destroyed = {}
  veafCampaign.initialize()
  luaunit.assertEquals(veafCampaign.loadResult, "loaded")
  luaunit.assertNotEquals(veafCampaign.sceneryDirty, true)
  beatAndDrain()
  luaunit.assertNil(self.files[SCEN_A])
end

function TestCampaignScenerySlots:test_a_fresh_start_ignores_a_stale_scenery_file_and_rewrites_it_empty()
  self.files[SLOT_A] = (completeSlot(3, "blue"):gsub('%["format_version"%]=1,', '["format_version"]=1,["reset"]=true,'))
  self.files[SCEN_A] = sceneryFile(4, { 1, 2 })
  start(self)
  luaunit.assertEquals(veafCampaign.loadResult, "fresh")
  -- the stale file (1, 2) is not read: the declared scenery is what the campaign starts with
  luaunit.assertEquals(idsOf(veafCampaign.data.scenery_destroyed), { 11, 12, 13 })
  -- and the file is rewritten at once, before any beat, with that scenery
  luaunit.assertEquals(keywordOf(self.files[SCEN_B]), 5)
  luaunit.assertEquals(idsOf(load(self.files[SCEN_B]).scenery_destroyed), { 11, 12, 13 })
  luaunit.assertNotEquals(veafCampaign.sceneryDirty, true)
end

function TestCampaignScenerySlots:test_a_start_from_the_declared_state_rewrites_a_stale_file_before_any_beat()
  -- the state is of another campaign: the file next to it is too, and a reload must never read it back
  self.files[SLOT_A] = (completeSlot(3, "blue"):gsub("Caucasus Front", "Other campaign"))
  self.files[SCEN_A] = sceneryFile(4, { 1, 2 })
  startBare()
  luaunit.assertEquals(veafCampaign.loadResult, "other")
  self.failPath = "persistent.scenery" -- the disk refuses it from now on
  veafCampaign.writeState()
  veafCampaign.initialize() -- the next start reloads the state just written
  luaunit.assertEquals(veafCampaign.loadResult, "loaded")
  luaunit.assertEquals(#veafCampaign.data.scenery_destroyed, 0)
end

function TestCampaignScenerySlots:test_an_unreadable_state_starts_from_the_declared_scenery_like_the_rest()
  self.files[SLOT_A] = without(completeSlot(3, "blue"), "%-%- VEAF%-STATE%-COMPLETE 3\n")
  self.files[SCEN_A] = sceneryFile(4, { 1, 2 })
  start(self)
  luaunit.assertEquals(veafCampaign.loadResult, "unreadable")
  luaunit.assertEquals(idsOf(veafCampaign.data.scenery_destroyed), { 11, 12, 13 })
  luaunit.assertEquals(idsOf(load(self.files[SCEN_B]).scenery_destroyed), { 11, 12, 13 })
end

-- ---------------------------------------------------------------------------
-- What cannot wait
-- ---------------------------------------------------------------------------
TestCampaignScenerySync = { setUp = setUp, tearDown = tearDown }

function TestCampaignScenerySync:test_the_mission_end_writes_the_scenery_complete_at_once()
  start(self)
  fall(500)
  veafCampaign.onMissionEnd()
  luaunit.assertEquals(#load(self.files[SCEN_A]).scenery_destroyed, 4)
  luaunit.assertEquals(keywordOf(self.files[SCEN_A]), 1)
  luaunit.assertNotEquals(veafCampaign.sceneryDirty, true)
end

function TestCampaignScenerySync:test_the_end_of_the_campaign_writes_the_scenery_complete_at_once()
  start(self)
  fall(500)
  veafCampaign.endCampaign("victory")
  luaunit.assertEquals(keywordOf(self.files[SCEN_A]), 1)
  luaunit.assertEquals(#load(self.files[SCEN_A]).scenery_destroyed, 4)
end

function TestCampaignScenerySync:test_the_end_of_the_campaign_during_a_scenery_drain_gives_it_up_and_writes_it_whole()
  start(self, { save_batch_units = 1 })
  fall(500)
  dcs_mocks.currentTime = dcs_mocks.currentTime + 10
  veafCampaign.beat()
  drainFor(0.05)
  luaunit.assertNotNil(veafCampaign.sceneryDrain)
  veafCampaign.endCampaign("reset")
  luaunit.assertNil(veafCampaign.sceneryDrain)
  luaunit.assertEquals(keywordOf(self.files[SCEN_A]), 2) -- the drain given up had taken seq 1
  local written = self.files[SCEN_A]
  drainFor(30)
  luaunit.assertEquals(self.files[SCEN_A], written)
end

function TestCampaignScenerySync:test_nothing_fell_nothing_is_written_at_the_mission_end()
  start(self)
  veafCampaign.onMissionEnd()
  luaunit.assertNil(self.files[SCEN_A])
end

os.exit(luaunit.LuaUnit.run())
