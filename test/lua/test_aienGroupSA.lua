--- AIEN's group situational awareness is read through `AIEN.groupSA`, never `og.sa.pos` directly.
--
-- Why this file exists. On 2026-10-29 the dcs.log of a server running "Marteau du Golan" held 49
-- times `AIEN.lua:5631: attempt to index field 'sa' (a nil value)` in `counterBattery`, called from
-- the hit event. `og.sa` is filled only by the phase cycle, which skips the groups under attack: an
-- artillery group hit from the start never had one, and the counter-battery never fired.
local _base = debug.getinfo(1, "S").source:match("^@(.+)[\\/]") or "."
luaunit = dofile(_base .. "/luaunit.lua")
dofile(_base .. "/dcs_mocks.lua")

local _aienPath = _base .. "/../../src/scripts/community/AIEN.lua"
dofile(_aienPath)

TestAienGroupSA = {}

function TestAienGroupSA:test_missing_sa_of_an_unknown_group_is_nil_without_raising()
  -- A group AIEN never enrolled: getSA answers false, the helper must turn that into nil.
  dcs_mocks.addGroup("ARTY-unknown", { _id = 4242 })
  local og = { group = Group.getByName("ARTY-unknown"), class = "ARTY", threat = 15000 }

  luaunit.assertNil(AIEN.groupSA(og))
  luaunit.assertNil((AIEN.groupSA(og) or {}).pos, "the call sites read `.pos` through `or {}`")
end

function TestAienGroupSA:test_missing_sa_of_a_dead_group_is_nil_without_raising()
  dcs_mocks.addGroup("ARTY-dead", {
    isExist = function()
      return false
    end,
  })
  local og = { group = Group.getByName("ARTY-dead"), sa = nil }

  luaunit.assertNil(AIEN.groupSA(og))
end

function TestAienGroupSA:test_an_existing_sa_is_reused_not_recomputed()
  local sa = { pos = { x = 1, y = 0, z = 2 } }
  local og = { group = nil, sa = sa }

  luaunit.assertIs(AIEN.groupSA(og), sa)
end

function TestAienGroupSA:test_a_false_sa_left_by_the_cycle_is_recomputed()
  -- getSA answers `false`, not nil, for a group it cannot assess; `false.pos` raises just the same.
  dcs_mocks.addGroup("ARTY-false", { _id = 4343 })
  local og = { group = Group.getByName("ARTY-false"), sa = false }

  luaunit.assertNil(AIEN.groupSA(og))
end

function TestAienGroupSA:test_every_sa_field_read_sits_under_a_check_of_that_sa()
  -- Enumerated over the whole file: for each `<entry>.sa.<field>` read, one of the blocks around it (or
  -- the line itself, before the read) has to test `<entry>.sa` or build it with `groupSA(<entry>)`.
  local guardedElsewhere = {
    nearest = true, -- update_INITIATIVE: only ever set to an `e` whose `e.sa.pos` was tested
  }
  local lines = {}
  for line in io.lines(_aienPath) do
    table.insert(lines, (line:gsub("%-%-.*$", "")))
  end
  local function indentOf(line)
    return #line:match("^%s*")
  end
  local function tests(line, entry)
    return line:find(entry .. ".sa and", 1, true)
      or line:find(entry .. ".sa then", 1, true)
      or line:find("groupSA(" .. entry .. ")", 1, true)
  end

  local reads, unguarded = 0, {}
  for n, line in ipairs(lines) do
    for position, entry in line:gmatch("()([%w_]+)%.sa%.[%w_]+") do
      reads = reads + 1
      local guarded = guardedElsewhere[entry] or tests(line:sub(1, position - 1), entry)
      local indent, at = indentOf(line), n - 1
      while not guarded and indent > 0 and at > 0 do
        if lines[at]:match("%S") and indentOf(lines[at]) < indent then
          indent = indentOf(lines[at])
          guarded = tests(lines[at], entry)
        end
        at = at - 1
      end
      if not guarded then
        table.insert(unguarded, n .. ": " .. line:match("^%s*(.-)%s*$"))
      end
    end
  end
  luaunit.assertEquals(unguarded, {})
  luaunit.assertTrue(reads > 10, "the pattern no longer matches anything: the check is blind")
end

function TestAienGroupSA:test_no_call_site_is_back_to_upstreams_own_check()
  -- Upstream skips a group without `sa`; the five sites build it instead. The scan above accepts both.
  for line in io.lines(_aienPath) do
    luaunit.assertNil(line:find("og.sa and og.sa.pos", 1, true), line)
  end
end

local runner = luaunit.LuaUnit.new()
os.exit(runner:runSuite())
