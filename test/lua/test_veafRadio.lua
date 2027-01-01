--- Tests for veafRadio.lua — markTextAnalysis and module constants.
local _base = debug.getinfo(1, "S").source:match("^@(.+)[\\/]") or "."
luaunit = dofile(_base .. "/luaunit.lua")
dofile(_base .. "/dcs_mocks.lua")
local src = _base .. "/../../src/scripts/veaf"
dofile(src .. "/veaf.lua")
dofile(src .. "/veafScheduler.lua")
dofile(src .. "/veafMath.lua")
dofile(src .. "/veafGeo.lua")
dofile(src .. "/veafMissionDb.lua")
dofile(src .. "/veafDcsSpawner.lua")
-- veafRadio consults veafSecurity for secured menu commands (REVIEW-SECURITY-LAYER 01)
dofile(src .. "/veafSecurity.lua")
dofile(src .. "/veafRadio.lua")

-- ---------------------------------------------------------------------------
-- TestVeafRadioConstants
-- ---------------------------------------------------------------------------
TestVeafRadioConstants = {}

function TestVeafRadioConstants:test_id()
  luaunit.assertEquals(veafRadio.Id, "RADIO")
end

function TestVeafRadioConstants:test_usage_for_all()
  luaunit.assertEquals(veafRadio.USAGE_ForAll, 0)
end

function TestVeafRadioConstants:test_usage_for_group()
  luaunit.assertEquals(veafRadio.USAGE_ForGroup, 1)
end

function TestVeafRadioConstants:test_usage_for_unit()
  luaunit.assertEquals(veafRadio.USAGE_ForUnit, 2)
end

function TestVeafRadioConstants:test_keyphrase_exists()
  luaunit.assertIsString(veafRadio.Keyphrase)
end

-- ---------------------------------------------------------------------------
-- TestVeafRadioMarkTextAnalysis
-- ---------------------------------------------------------------------------
TestVeafRadioMarkTextAnalysis = {}

function TestVeafRadioMarkTextAnalysis:test_unrelated_text_returns_nil()
  luaunit.assertNil(veafRadio.markTextAnalysis("hello world"))
end

function TestVeafRadioMarkTextAnalysis:test_empty_string_returns_nil()
  luaunit.assertNil(veafRadio.markTextAnalysis(""))
end

function TestVeafRadioMarkTextAnalysis:test_transmit_detected()
  local r = veafRadio.markTextAnalysis("_radio transmit")
  luaunit.assertNotNil(r)
  luaunit.assertTrue(r.transmit)
  luaunit.assertFalse(r.playmp3)
end

function TestVeafRadioMarkTextAnalysis:test_play_detected()
  local r = veafRadio.markTextAnalysis("_radio play")
  luaunit.assertNotNil(r)
  luaunit.assertTrue(r.playmp3)
  luaunit.assertFalse(r.transmit)
end

function TestVeafRadioMarkTextAnalysis:test_default_frequencies()
  local r = veafRadio.markTextAnalysis("_radio transmit")
  luaunit.assertEquals(r.frequencies, "251")
end

function TestVeafRadioMarkTextAnalysis:test_default_modulations()
  local r = veafRadio.markTextAnalysis("_radio transmit")
  luaunit.assertEquals(r.modulations, "AM")
end

function TestVeafRadioMarkTextAnalysis:test_default_name()
  local r = veafRadio.markTextAnalysis("_radio transmit")
  luaunit.assertEquals(r.name, "SRS")
end

function TestVeafRadioMarkTextAnalysis:test_default_quiet_false()
  local r = veafRadio.markTextAnalysis("_radio transmit")
  luaunit.assertFalse(r.quiet)
end

function TestVeafRadioMarkTextAnalysis:test_quiet_keyword()
  local r = veafRadio.markTextAnalysis("_radio transmit, quiet")
  luaunit.assertTrue(r.quiet)
end

function TestVeafRadioMarkTextAnalysis:test_freq_keyword()
  local r = veafRadio.markTextAnalysis("_radio transmit, freq 131.5")
  luaunit.assertEquals(r.frequencies, "131.5")
end

function TestVeafRadioMarkTextAnalysis:test_frequency_keyword()
  local r = veafRadio.markTextAnalysis("_radio transmit, frequency 243.0")
  luaunit.assertEquals(r.frequencies, "243.0")
end

function TestVeafRadioMarkTextAnalysis:test_freqs_keyword()
  local r = veafRadio.markTextAnalysis("_radio transmit, freqs 243")
  luaunit.assertEquals(r.frequencies, "243")
end

function TestVeafRadioMarkTextAnalysis:test_mod_fm()
  local r = veafRadio.markTextAnalysis("_radio transmit, mod FM")
  luaunit.assertEquals(r.modulations, "FM")
end

function TestVeafRadioMarkTextAnalysis:test_modulation_keyword()
  local r = veafRadio.markTextAnalysis("_radio transmit, modulation FM")
  luaunit.assertEquals(r.modulations, "FM")
end

function TestVeafRadioMarkTextAnalysis:test_name_keyword()
  local r = veafRadio.markTextAnalysis("_radio transmit, name myRadio")
  luaunit.assertEquals(r.name, "myRadio")
end

function TestVeafRadioMarkTextAnalysis:test_message_keyword_with_comma()
  local r = veafRadio.markTextAnalysis("_radio transmit, message Hello everyone")
  luaunit.assertEquals(r.message, "Hello everyone")
end

function TestVeafRadioMarkTextAnalysis:test_multiple_keywords()
  local r = veafRadio.markTextAnalysis("_radio transmit, freq 131.5, mod FM, name mynet, quiet")
  luaunit.assertEquals(r.frequencies, "131.5")
  luaunit.assertEquals(r.modulations, "FM")
  luaunit.assertEquals(r.name, "mynet")
  luaunit.assertTrue(r.quiet)
  luaunit.assertTrue(r.transmit)
end

function TestVeafRadioMarkTextAnalysis:test_path_for_play()
  local r = veafRadio.markTextAnalysis("_radio play, path sounds/msg.ogg")
  luaunit.assertTrue(r.playmp3)
  luaunit.assertEquals(r.path, "sounds/msg.ogg")
end

-- ---------------------------------------------------------------------------
-- TestVeafRadioCharacterisation
--
-- REFACTOR-MARKER-PARSER ticket 01: these record what this parser does TODAY, so the shared
-- parser can be proved to change nothing. Measured, not assumed. Anything here that looks
-- wrong is recorded rather than fixed — the ticket's inventory says which is which.
-- ---------------------------------------------------------------------------
TestVeafRadioCharacterisation = {}

-- The keyphrase alone is not a command: a sub-verb (transmit / play) is required.
function TestVeafRadioCharacterisation:test_keyphrase_without_subverb_returns_nil()
  luaunit.assertNil(veafRadio.markTextAnalysis("_radio"))
end

function TestVeafRadioCharacterisation:test_keyphrase_is_case_insensitive()
  local r = veafRadio.markTextAnalysis("_RADIO TRANSMIT, message hi")
  luaunit.assertNotNil(r)
  luaunit.assertTrue(r.transmit)
end

-- An unrecognised key is ignored in silence, and — unlike a recognised one — leaves the
-- defaults intact. Only veafSpawn reports unknown keys; generalising that is ticket 02's job.
-- FEAT-SPAWN-OPTION-VALIDATION renamed this: an unknown keyword is no longer ignored, it is
-- collected so the caller can name it to the pilot and abort. What the original test proved and
-- this one still proves: the **recognised** options are untouched by the presence of a bad one.
function TestVeafRadioCharacterisation:test_an_unknown_keyword_is_collected_not_ignored()
  local r = veafRadio.markTextAnalysis("_radio transmit, banana 3")
  luaunit.assertNotNil(r)
  luaunit.assertTrue(r.transmit)
  luaunit.assertEquals(r.frequencies, "251")
  luaunit.assertEquals(r.unknownParameters[1].key, "banana")
  luaunit.assertEquals(#r.unknownParameters, 1)
end

-- FIXED (ticket 03): a *recognised* keyword with no value used to overwrite its default with
-- nil. `executeCommand` requires `options.frequencies`, so the command did nothing at all — no
-- transmission, no message to the pilot — while an *unknown* keyword was harmless because it
-- left "251" intact. A mistyped recognised keyword should not be worse than an unrecognised one.
function TestVeafRadioCharacterisation:test_valueless_freq_keeps_the_default()
  local r = veafRadio.markTextAnalysis("_radio transmit, freq")
  luaunit.assertNotNil(r)
  luaunit.assertEquals(r.frequencies, "251")
end

function TestVeafRadioCharacterisation:test_valueless_name_keeps_the_default()
  local r = veafRadio.markTextAnalysis("_radio transmit, name")
  luaunit.assertNotNil(r)
  luaunit.assertEquals(r.name, "SRS")
end

function TestVeafRadioCharacterisation:test_valueless_modulation_keeps_the_default()
  luaunit.assertEquals(veafRadio.markTextAnalysis("_radio transmit, mod").modulations, "AM")
end

-- `message` and `path` default to nil, so a valueless keyword has nothing to destroy there.
function TestVeafRadioCharacterisation:test_valueless_message_stays_nil()
  luaunit.assertNil(veafRadio.markTextAnalysis("_radio transmit, message").message)
end

-- `quiet` is a pure flag: a value is accepted and discarded rather than parsed.
function TestVeafRadioCharacterisation:test_quiet_ignores_any_value()
  luaunit.assertTrue(veafRadio.markTextAnalysis("_radio transmit, quiet yes").quiet)
  luaunit.assertTrue(veafRadio.markTextAnalysis("_radio transmit, quiet false").quiet)
end

-- This parser is the only one chaining its keywords with `elseif`, so at most one rule fires
-- per key. It is **not observable today**: no key is claimed by two live branches (`path`
-- appears twice, but the second is unreachable). Recorded because it means ticket 03 may
-- migrate this module to the permissive form without changing behaviour — pinned here so
-- that claim is tested rather than argued.
function TestVeafRadioCharacterisation:test_every_keyword_group_is_independent()
  local r = veafRadio.markTextAnalysis("_radio transmit, message hi, freq 243, mod FM, name net, quiet")
  luaunit.assertEquals(r.message, "hi")
  luaunit.assertEquals(r.frequencies, "243")
  luaunit.assertEquals(r.modulations, "FM")
  luaunit.assertEquals(r.name, "net")
  luaunit.assertTrue(r.quiet)
end

-- `transmit` wins when both sub-verbs are present: the chain tests it first.
function TestVeafRadioCharacterisation:test_first_subverb_in_the_chain_wins()
  local r = veafRadio.markTextAnalysis("_radio transmit, _radio play, message hi")
  luaunit.assertTrue(r.transmit)
  luaunit.assertFalse(r.playmp3)
end

-- A message may contain spaces; only the first space separates key from value.
function TestVeafRadioCharacterisation:test_value_keeps_everything_after_the_first_space()
  local r = veafRadio.markTextAnalysis("_radio transmit, message hello there pilot")
  luaunit.assertEquals(r.message, "hello there pilot")
end

-- ---------------------------------------------------------------------------
-- TestVeafRadioMigratedParser
--
-- REFACTOR-MARKER-PARSER ticket 03. This block replaces the differential equivalence test that
-- ticket 02 used to prove the specification BEFORE migrating. Once veafRadio.markTextAnalysis
-- became `veaf.parseMarkerText(text, veafRadio.MarkerSpec)`, that test compared the shared parser
-- to itself through a spec duplicated in the test file — tautological, and carrying the very
-- second-source-of-truth defect this lot exists to remove. A test that can no longer fail is
-- worse than an absent one, so it is gone rather than kept for reassurance.
--
-- The values it used to guard are pinned by TestVeafRadioCharacterisation above, written before
-- any of this moved. What is still worth asserting is that the corpus of hostile and degenerate
-- inputs cannot take the parser down, and that the module really does drive the shared machine.
-- ---------------------------------------------------------------------------
TestVeafRadioMigratedParser = {}

-- Every input ticket 01 pinned, plus hostile and degenerate shapes.
local RADIO_CORPUS = {
  "_radio",
  "_radio transmit",
  "_radio play",
  "_RADIO TRANSMIT, message hi",
  "_radio transmit, message hi",
  "_radio transmit, message hello there pilot",
  "_radio transmit, message  padded",
  "_radio transmit, freq 131.5",
  "_radio transmit, freqs 243",
  "_radio transmit, frequency 243.0",
  "_radio transmit, frequencies 121.5",
  "_radio transmit, mod FM",
  "_radio transmit, mods FM",
  "_radio transmit, modulation FM",
  "_radio transmit, modulations AM",
  "_radio transmit, name mynet",
  "_radio transmit, quiet",
  "_radio transmit, quiet yes",
  "_radio transmit, quiet false",
  "_radio transmit, freq",
  "_radio transmit, name",
  "_radio transmit, message",
  "_radio transmit, banana 3",
  "_radio transmit, freq 131.5, mod FM, name mynet, quiet",
  "_radio play, path sounds/msg.ogg",
  "_radio play, path",
  "_radio transmit, _radio play, message hi",
  "_radio transmit, freq 1, freq 2",
  "_radio transmit,freq 243",
  "_radio transmit ,  freq 243",
  "please _radio transmit here",
  "",
  " ",
  ",",
  ",,,",
  "hello world",
  "_spawn group, name A",
}

function TestVeafRadioMigratedParser:test_the_corpus_is_not_empty()
  -- Without this, an empty corpus would make the test below pass while checking nothing.
  luaunit.assertTrue(#RADIO_CORPUS > 30)
end

function TestVeafRadioMigratedParser:test_no_input_in_the_corpus_raises()
  local raised = {}
  for _, text in ipairs(RADIO_CORPUS) do
    local ok, err = pcall(veafRadio.markTextAnalysis, text)
    if not ok then
      table.insert(raised, string.format("[%s] %s", text, tostring(err)))
    end
  end
  luaunit.assertEquals(#raised, 0, "inputs raising: " .. table.concat(raised, " | "))
end

-- The module drives the shared machine rather than carrying its own loop.
function TestVeafRadioMigratedParser:test_the_module_declares_a_marker_specification()
  luaunit.assertIsTable(veafRadio.MarkerSpec)
  luaunit.assertIsTable(veafRadio.MarkerSpec.commands)
  luaunit.assertIsTable(veafRadio.MarkerSpec.parameters)
end

-- The unreachable duplicate `path` branch of the old elseif chain is gone, not translated:
-- one rule claims that key now.
function TestVeafRadioMigratedParser:test_only_one_rule_claims_the_path_key()
  local claiming = 0
  for _, rule in ipairs(veafRadio.MarkerSpec.parameters) do
    for _, key in ipairs(rule.keys) do
      if key == "path" then
        claiming = claiming + 1
      end
    end
  end
  luaunit.assertEquals(claiming, 1)
end

-- ---------------------------------------------------------------------------
-- TestVeafRadioBuilder
-- ---------------------------------------------------------------------------
TestVeafRadioBuilder = {}

function TestVeafRadioBuilder:setUp()
  local root = { title = "TestRoot", dcsRadioMenu = nil, subMenus = {}, commands = {} }
  self.builder = veafRadio.RadioMenuBuilder:new(root)
end

function TestVeafRadioBuilder:test_new_creates_builder_with_root()
  luaunit.assertNotNil(self.builder)
  luaunit.assertNotNil(self.builder._root)
  luaunit.assertEquals(self.builder._root.title, "TestRoot")
end

function TestVeafRadioBuilder:test_addMenu_adds_to_root()
  local sub = self.builder:addMenu("MySub")
  luaunit.assertNotNil(sub)
  luaunit.assertEquals(sub.title, "MySub")
  luaunit.assertEquals(#self.builder._root.subMenus, 1)
  luaunit.assertEquals(self.builder._root.subMenus[1].title, "MySub")
end

function TestVeafRadioBuilder:test_addMenu_nil_parent_uses_root()
  local sub = self.builder:addMenu("MySub", nil)
  luaunit.assertEquals(self.builder._root.subMenus[1].title, "MySub")
end

function TestVeafRadioBuilder:test_addMenu_with_explicit_parent()
  local parent = self.builder:addMenu("Parent")
  local child = self.builder:addMenu("Child", parent)
  luaunit.assertEquals(#parent.subMenus, 1)
  luaunit.assertEquals(parent.subMenus[1].title, "Child")
end

function TestVeafRadioBuilder:test_addMenu_returns_node_with_empty_children()
  local sub = self.builder:addMenu("Sub")
  luaunit.assertEquals(#sub.subMenus, 0)
  luaunit.assertEquals(#sub.commands, 0)
  luaunit.assertNil(sub.dcsRadioMenu)
end

function TestVeafRadioBuilder:test_addCommand_adds_to_root()
  local cmd = self.builder:addCommand("Fire", nil, function() end, nil, veafRadio.USAGE_ForAll, false)
  luaunit.assertNotNil(cmd)
  luaunit.assertEquals(cmd.title, "Fire")
  luaunit.assertEquals(#self.builder._root.commands, 1)
end

function TestVeafRadioBuilder:test_addCommand_to_submenu()
  local sub = self.builder:addMenu("Sub")
  self.builder:addCommand("Fire", sub, function() end, nil, veafRadio.USAGE_ForAll, false)
  luaunit.assertEquals(#sub.commands, 1)
  luaunit.assertEquals(sub.commands[1].title, "Fire")
  luaunit.assertEquals(#self.builder._root.commands, 0)
end

function TestVeafRadioBuilder:test_addCommand_defaults_usage_ForAll()
  local cmd = self.builder:addCommand("Fire", nil, function() end, nil, nil, false)
  luaunit.assertEquals(cmd.usage, veafRadio.USAGE_ForAll)
end

function TestVeafRadioBuilder:test_addCommand_defaults_isSecured_false()
  local cmd = self.builder:addCommand("Fire", nil, function() end)
  luaunit.assertFalse(cmd.isSecured)
end

function TestVeafRadioBuilder:test_addCommand_stores_parameters()
  local params = { x = 1, y = 2 }
  local cmd = self.builder:addCommand("Move", nil, function() end, params)
  luaunit.assertEquals(cmd.parameters, params)
end

function TestVeafRadioBuilder:test_build_sets_dcs_handle_on_root()
  self.builder:build()
  luaunit.assertNotNil(self.builder._root.dcsRadioMenu)
end

function TestVeafRadioBuilder:test_build_sets_dcs_handle_on_submenus()
  self.builder:addMenu("A")
  self.builder:addMenu("B")
  self.builder:build()
  luaunit.assertNotNil(self.builder._root.subMenus[1].dcsRadioMenu)
  luaunit.assertNotNil(self.builder._root.subMenus[2].dcsRadioMenu)
end

function TestVeafRadioBuilder:test_rebuild_restores_dcs_handle()
  self.builder:build()
  self.builder:rebuild()
  luaunit.assertNotNil(self.builder._root.dcsRadioMenu)
end

function TestVeafRadioBuilder:test_build_sorts_submenus_alphabetically()
  self.builder:addMenu("Zulu")
  self.builder:addMenu("Alpha")
  self.builder:addMenu("Mike")
  self.builder:build()
  luaunit.assertEquals(self.builder._root.subMenus[1].title, "Alpha")
  luaunit.assertEquals(self.builder._root.subMenus[2].title, "Mike")
  luaunit.assertEquals(self.builder._root.subMenus[3].title, "Zulu")
end

function TestVeafRadioBuilder:test_build_sorts_commands_alphabetically()
  self.builder:addCommand("Zulu", nil, function() end)
  self.builder:addCommand("Alpha", nil, function() end)
  self.builder:build()
  luaunit.assertEquals(self.builder._root.commands[1].title, "Alpha")
  luaunit.assertEquals(self.builder._root.commands[2].title, "Zulu")
end

-- ---------------------------------------------------------------------------
-- TestVeafRadioMenuOps — wrapper functions, delCommand, clearSubmenu, delSubmenu
-- ---------------------------------------------------------------------------
TestVeafRadioMenuOps = {}

function TestVeafRadioMenuOps:test_addCommandToMainMenu_returns_command()
  local cmd = veafRadio.addCommandToMainMenu("MC1", function() end)
  luaunit.assertNotNil(cmd)
  luaunit.assertEquals(cmd.title, "MC1")
  luaunit.assertFalse(cmd.isSecured)
end

function TestVeafRadioMenuOps:test_addSecuredCommandToMainMenu_returns_secured()
  local cmd = veafRadio.addSecuredCommandToMainMenu("MS1", function() end)
  luaunit.assertNotNil(cmd)
  luaunit.assertEquals(cmd.title, "MS1")
  luaunit.assertTrue(cmd.isSecured)
end

function TestVeafRadioMenuOps:test_addCommandToSubmenu_adds_to_menu()
  local sub = { title = "S", subMenus = {}, commands = {}, dcsRadioMenu = nil }
  local cmd = veafRadio.addCommandToSubmenu("SC1", sub, function() end, { x = 1 }, veafRadio.USAGE_ForAll)
  luaunit.assertNotNil(cmd)
  luaunit.assertEquals(cmd.title, "SC1")
  luaunit.assertEquals(#sub.commands, 1)
end

function TestVeafRadioMenuOps:test_addSecuredCommandToSubmenu_returns_secured()
  local sub = { title = "S", subMenus = {}, commands = {}, dcsRadioMenu = nil }
  local cmd = veafRadio.addSecuredCommandToSubmenu("SS1", sub, function() end)
  luaunit.assertTrue(cmd.isSecured)
end

function TestVeafRadioMenuOps:test_addMenu_returns_submenu()
  local sub = veafRadio.addMenu("TopLevel")
  luaunit.assertNotNil(sub)
  luaunit.assertEquals(sub.title, "TopLevel")
end

function TestVeafRadioMenuOps:test_addSubMenu_with_parent()
  local parent = { title = "P", subMenus = {}, commands = {}, dcsRadioMenu = nil }
  local child = veafRadio.addSubMenu("Child", parent)
  luaunit.assertEquals(child.title, "Child")
  luaunit.assertEquals(#parent.subMenus, 1)
end

function TestVeafRadioMenuOps:test_delCommand_existing_returns_true()
  local menu = { commands = { { title = "Alpha" }, { title = "Beta" } } }
  luaunit.assertTrue(veafRadio.delCommand(menu, "Alpha"))
  luaunit.assertEquals(#menu.commands, 1)
  luaunit.assertEquals(menu.commands[1].title, "Beta")
end

function TestVeafRadioMenuOps:test_delCommand_missing_returns_false()
  local menu = { commands = { { title = "Alpha" } } }
  luaunit.assertFalse(veafRadio.delCommand(menu, "Ghost"))
  luaunit.assertEquals(#menu.commands, 1)
end

function TestVeafRadioMenuOps:test_clearSubmenu_empties_contents()
  local sub = { title = "S", subMenus = { { title = "A" } }, commands = { { title = "B" } } }
  veafRadio.clearSubmenu(sub)
  luaunit.assertEquals(#sub.subMenus, 0)
  luaunit.assertEquals(#sub.commands, 0)
end

function TestVeafRadioMenuOps:test_clearSubmenu_nil_is_safe()
  veafRadio.clearSubmenu(nil) -- logs error, does not crash
  luaunit.assertTrue(true)
end

function TestVeafRadioMenuOps:test_delSubmenu_removes_by_reference()
  local parent = { title = "P", subMenus = {}, commands = {} }
  local s1 = { title = "A", subMenus = {}, commands = {} }
  local s2 = { title = "B", subMenus = {}, commands = {} }
  table.insert(parent.subMenus, s1)
  table.insert(parent.subMenus, s2)
  veafRadio.delSubmenu(s1, parent)
  luaunit.assertEquals(#parent.subMenus, 1)
  luaunit.assertEquals(parent.subMenus[1].title, "B")
end

function TestVeafRadioMenuOps:test_delSubmenu_nil_is_safe()
  veafRadio.delSubmenu(nil) -- logs error, does not crash
  luaunit.assertTrue(true)
end

-- ---------------------------------------------------------------------------
-- TestVeafRadioHelpers — menu/command/mainmenu factories, refresh functions
-- ---------------------------------------------------------------------------
TestVeafRadioHelpers = {}

function TestVeafRadioHelpers:test_menu_type_field()
  local m = veafRadio.menu("MyMenu")
  luaunit.assertEquals(m[1], "menu")
  luaunit.assertEquals(m[2], "MyMenu")
  luaunit.assertIsTable(m[3])
end

function TestVeafRadioHelpers:test_menu_wraps_varargs()
  local c = veafRadio.command("Cmd", function() end, nil)
  local m = veafRadio.menu("Parent", c)
  luaunit.assertEquals(#m[3], 1)
  luaunit.assertEquals(m[3][1][2], "Cmd")
end

function TestVeafRadioHelpers:test_command_fields()
  local fn = function() end
  local c = veafRadio.command("Cmd", fn, "params")
  luaunit.assertEquals(c[1], "command")
  luaunit.assertEquals(c[2], "Cmd")
  luaunit.assertEquals(c[3], fn)
  luaunit.assertEquals(c[4], "params")
end

function TestVeafRadioHelpers:test_mainmenu_returns_list()
  local c = veafRadio.command("X", function() end, nil)
  local mm = veafRadio.mainmenu(c)
  luaunit.assertIsTable(mm)
  luaunit.assertEquals(#mm, 1)
end

function TestVeafRadioHelpers:test_refreshRadioMenu_dontDelay_true_rebuilds()
  veafRadio.refreshRadioMenu(true)
  luaunit.assertTrue(true) -- no crash
end

function TestVeafRadioHelpers:test_refreshRadioMenu_dontDelay_false_schedules()
  veafRadio.refreshRadioMenuDelayedScheduling = nil
  veafRadio.refreshRadioMenu(false)
  luaunit.assertTrue(true)
end

function TestVeafRadioHelpers:test_refreshRadioMenu_dontCreateMenus_skips()
  veafRadio.dontCreateMenus = true
  veafRadio._refreshRadioMenu()
  veafRadio.dontCreateMenus = false
  luaunit.assertTrue(true)
end

-- ---------------------------------------------------------------------------
-- TestVeafRadioBeacons — startBeacon, _runBeacons
-- ---------------------------------------------------------------------------
TestVeafRadioBeacons = {}

function TestVeafRadioBeacons:setUp()
  veafRadio.beacons = {}
  dcs_mocks.currentTime = 0
end

function TestVeafRadioBeacons:test_startBeacon_stores_data()
  veafRadio.startBeacon("TestBeacon", 5, 30, "251", "AM", "Hello", nil, 2)
  local b = veafRadio.beacons["testbeacon"]
  luaunit.assertNotNil(b)
  luaunit.assertEquals(b.name, "TestBeacon")
  luaunit.assertEquals(b.secondsBetweenRepeats, 30)
  luaunit.assertEquals(b.frequencies, "251")
  luaunit.assertEquals(b.modulations, "AM")
  luaunit.assertEquals(b.message, "Hello")
  luaunit.assertEquals(b.coalition, 2)
end

function TestVeafRadioBeacons:test_startBeacon_overwrites_existing()
  veafRadio.startBeacon("Beacon", 0, 30, "251", "AM", "Old", nil, 1)
  veafRadio.startBeacon("Beacon", 0, 60, "131.5", "FM", "New", nil, 2)
  local b = veafRadio.beacons["beacon"]
  luaunit.assertEquals(b.secondsBetweenRepeats, 60)
  luaunit.assertEquals(b.message, "New")
end

function TestVeafRadioBeacons:test_runBeacons_fires_due_beacon_message()
  veafRadio.startBeacon("Auto", 0, 30, "251", "AM", "Ping", nil, nil)
  dcs_mocks.currentTime = 1
  veafRadio._runBeacons()
  luaunit.assertTrue(true) -- no crash; transmitMessage called, coalition=nil skips outTextForCoalition
end

function TestVeafRadioBeacons:test_runBeacons_fires_due_beacon_mp3()
  veafRadio.startBeacon("MP3Beacon", 0, 30, "251", "AM", nil, "sounds/test.ogg", nil)
  dcs_mocks.currentTime = 1
  veafRadio._runBeacons()
  luaunit.assertTrue(true)
end

-- ---------------------------------------------------------------------------
-- TestVeafRadioExecuteCommand
-- ---------------------------------------------------------------------------
TestVeafRadioExecuteCommand = {}

function TestVeafRadioExecuteCommand:test_nil_text_returns_false()
  -- empty string: keyphrase not found → returns false
  luaunit.assertFalse(veafRadio.executeCommand(nil, "", nil, false))
end

function TestVeafRadioExecuteCommand:test_no_keyphrase_returns_false()
  luaunit.assertFalse(veafRadio.executeCommand(nil, "hello world", nil, false))
end

function TestVeafRadioExecuteCommand:test_transmit_without_message_returns_false()
  -- markTextAnalysis returns options with transmit=true but message=nil
  luaunit.assertFalse(veafRadio.executeCommand(nil, "_radio transmit", nil, false))
end

function TestVeafRadioExecuteCommand:test_transmit_with_full_options_returns_true()
  -- quiet=true so outTextForCoalition not called; coalition=nil anyway
  local result = veafRadio.executeCommand(nil, "_radio transmit, message Hello, quiet", nil, false)
  luaunit.assertTrue(result)
end

function TestVeafRadioExecuteCommand:test_play_without_path_returns_false()
  luaunit.assertFalse(veafRadio.executeCommand(nil, "_radio play", nil, false))
end

function TestVeafRadioExecuteCommand:test_play_with_path_returns_true()
  local result = veafRadio.executeCommand(nil, "_radio play, path sounds/test.ogg, quiet", nil, false)
  luaunit.assertTrue(result)
end

-- ---------------------------------------------------------------------------
-- TestVeafRadioTransmit — transmitMessage, playToRadio, _transmitViaSRS
-- ---------------------------------------------------------------------------
TestVeafRadioTransmit = {}

function TestVeafRadioTransmit:test_transmitMessage_no_coalition_no_outText()
  veafRadio.transmitMessage("Hello", "251", "AM", "SRS", nil, nil, false)
  luaunit.assertTrue(true)
end

function TestVeafRadioTransmit:test_transmitMessage_quiet_no_outText()
  veafRadio.transmitMessage("Hello", "251", "AM", "SRS", 1, nil, true)
  luaunit.assertTrue(true)
end

function TestVeafRadioTransmit:test_transmitMessage_with_coalition_calls_outText()
  -- outTextForCoalition is now mocked in dcs_mocks.lua
  veafRadio.transmitMessage("Hello", "251", "AM", "SRS", 1, nil, false)
  luaunit.assertTrue(true)
end

function TestVeafRadioTransmit:test_playToRadio_no_coalition()
  veafRadio.playToRadio("sounds/test.ogg", "251", "AM", "SRS", nil, nil, false)
  luaunit.assertTrue(true)
end

function TestVeafRadioTransmit:test_playToRadio_quiet()
  veafRadio.playToRadio("sounds/test.ogg", "251", "AM", "SRS", 1, nil, true)
  luaunit.assertTrue(true)
end

function TestVeafRadioTransmit:test_transmitViaSRS_no_message_no_file_logs_error()
  -- Exercises the else branch: logs error and returns
  veafRadio._transmitViaSRS(nil, nil, "251", "AM", "SRS", nil, nil)
  luaunit.assertTrue(true)
end

-- ---------------------------------------------------------------------------
-- TestVeafRadioPaginated — addPaginatedRadioElements, _buildRadioMenuPage,
--                          addPaginatedRadioMenu
-- ---------------------------------------------------------------------------
TestVeafRadioPaginated = {}

function TestVeafRadioPaginated:test_nil_method_returns_early()
  local menu = { subMenus = {}, commands = {} }
  veafRadio.addPaginatedRadioElements(menu, nil, {})
  luaunit.assertTrue(true) -- no crash
end

function TestVeafRadioPaginated:test_calls_method_for_each_element()
  local menu = { subMenus = {}, commands = {} }
  local elements = { a = { sort = 1 }, b = { sort = 2 }, c = { sort = 3 } }
  local called = {}
  local addFn = function(m, title, elem)
    table.insert(called, title)
  end
  veafRadio.addPaginatedRadioElements(menu, addFn, elements)
  luaunit.assertEquals(#called, 3)
end

function TestVeafRadioPaginated:test_uses_title_attribute()
  local menu = { subMenus = {}, commands = {} }
  local elements = {
    e1 = { displayName = "Alpha", sort = 1 },
    e2 = { displayName = "Beta", sort = 2 },
  }
  local called = {}
  local addFn = function(m, title, elem)
    table.insert(called, title)
  end
  veafRadio.addPaginatedRadioElements(menu, addFn, elements, "displayName")
  table.sort(called)
  luaunit.assertEquals(called[1], "Alpha")
  luaunit.assertEquals(called[2], "Beta")
end

function TestVeafRadioPaginated:test_helper_no_longer_paginates()
  -- ADR 0013: the helper only sorts + inserts; pagination is done at render time.
  -- With 11 elements, all 11 are handed to the build method and NO "Next page"
  -- submenu is created by the helper itself.
  local menu = { subMenus = {}, commands = {} }
  local elements = {}
  for i = 1, 11 do
    elements["e" .. i] = { sort = i }
  end
  local count = 0
  veafRadio.addPaginatedRadioElements(menu, function()
    count = count + 1
  end, elements)
  luaunit.assertEquals(count, 11)
  luaunit.assertEquals(#menu.subMenus, 0)
end

function TestVeafRadioPaginated:test_addPaginatedRadioMenu_returns_submenu()
  local parent = { title = "P", subMenus = {}, commands = {}, dcsRadioMenu = nil }
  local result = veafRadio.addPaginatedRadioMenu("Paged", parent, function() end, { a = { sort = 1 } })
  luaunit.assertNotNil(result)
  luaunit.assertEquals(result.title, "Paged")
end

-- ---------------------------------------------------------------------------
-- TestVeafRadioRenderPagination — automatic render-time pagination (ADR 0013)
-- ---------------------------------------------------------------------------
TestVeafRadioRenderPagination = {}

function TestVeafRadioRenderPagination:setUp()
  self._origAddSubMenu = missionCommands.addSubMenu
  self._origAddCommand = missionCommands.addCommand
  self._origHumanGroups = veafRadio.humanGroups
  veafRadio.humanGroups = {}
  self.subMenuCalls = {}
  self.commandCalls = {}
  local this = self
  missionCommands.addSubMenu = function(title, parent)
    local m = { title = title, parent = parent }
    table.insert(this.subMenuCalls, m)
    return m
  end
  missionCommands.addCommand = function(title, parent)
    local c = { title = title, parent = parent }
    table.insert(this.commandCalls, c)
    return c
  end
end

function TestVeafRadioRenderPagination:tearDown()
  missionCommands.addSubMenu = self._origAddSubMenu
  missionCommands.addCommand = self._origAddCommand
  veafRadio.humanGroups = self._origHumanGroups
end

-- Build a single root node holding `commandCount` ForAll commands, optionally
-- opted out of pagination or seeded with a ForUnit command, then render it.
function TestVeafRadioRenderPagination:_buildRoot(commandCount, opts)
  opts = opts or {}
  local node = { title = "Root", subMenus = {}, commands = {}, dcsRadioMenu = nil }
  for i = 1, commandCount do
    table.insert(node.commands, {
      title = string.format("cmd%02d", i),
      method = function() end,
      usage = veafRadio.USAGE_ForAll,
    })
  end
  if opts.forUnit then
    table.insert(node.commands, { title = "unitCmd", method = function() end, usage = veafRadio.USAGE_ForUnit })
  end
  if opts.noPagination then
    node.noPagination = true
  end
  veafRadio.RadioMenuBuilder:new(node):build()
  return node
end

function TestVeafRadioRenderPagination:_countNextPages()
  local n = 0
  local label = veaf.t("radio.next_page")
  for _, m in ipairs(self.subMenuCalls) do
    if m.title == label then
      n = n + 1
    end
  end
  return n
end

-- Largest number of DCS children (commands + submenus) under any single parent
-- menu. The DCS limit is MENU_PAGE_SIZE; the root node's own menu (parent nil)
-- is not a child and is excluded.
function TestVeafRadioRenderPagination:_maxChildrenPerParent()
  local counts = {}
  for _, m in ipairs(self.subMenuCalls) do
    if m.parent ~= nil then
      counts[m.parent] = (counts[m.parent] or 0) + 1
    end
  end
  for _, c in ipairs(self.commandCalls) do
    counts[c.parent] = (counts[c.parent] or 0) + 1
  end
  local max = 0
  for _, v in pairs(counts) do
    if v > max then
      max = v
    end
  end
  return max
end

function TestVeafRadioRenderPagination:test_exactly_page_size_not_paginated()
  self:_buildRoot(veafRadio.MENU_PAGE_SIZE)
  luaunit.assertEquals(self:_countNextPages(), 0)
  luaunit.assertEquals(self:_maxChildrenPerParent(), veafRadio.MENU_PAGE_SIZE)
end

function TestVeafRadioRenderPagination:test_over_page_size_paginates()
  self:_buildRoot(veafRadio.MENU_PAGE_SIZE + 1)
  luaunit.assertEquals(self:_countNextPages(), 1)
  luaunit.assertTrue(self:_maxChildrenPerParent() <= veafRadio.MENU_PAGE_SIZE)
end

function TestVeafRadioRenderPagination:test_deep_overflow_recurses()
  -- 20 items → page1(9)+next, page2(9)+next, page3(2) → two "Next page" menus.
  self:_buildRoot(20)
  luaunit.assertEquals(self:_countNextPages(), 2)
  luaunit.assertTrue(self:_maxChildrenPerParent() <= veafRadio.MENU_PAGE_SIZE)
end

function TestVeafRadioRenderPagination:test_doNotPaginate_opt_out()
  self:_buildRoot(15, { noPagination = true })
  luaunit.assertEquals(self:_countNextPages(), 0)
end

function TestVeafRadioRenderPagination:test_forUnit_disables_pagination()
  -- 10 ForAll + 1 ForUnit = 11 items, but the ForUnit guard suppresses paging.
  self:_buildRoot(10, { forUnit = true })
  luaunit.assertEquals(self:_countNextPages(), 0)
end

-- ---------------------------------------------------------------------------
-- TestVeafRadioCreateUserMenu — createUserMenu with and without groupId
-- ---------------------------------------------------------------------------
TestVeafRadioCreateUserMenu = {}

function TestVeafRadioCreateUserMenu:test_no_groupId_uses_addSubMenu_addCommand()
  local cfg = {
    veafRadio.menu("TopMenu", veafRadio.command("Sub", function() end, nil)),
    veafRadio.command("Direct", function() end, "p"),
  }
  veafRadio.createUserMenu(cfg)
  luaunit.assertTrue(true) -- no crash
end

function TestVeafRadioCreateUserMenu:test_with_groupId_uses_ForGroup_calls()
  local cfg = {
    veafRadio.menu("GMenu"),
    veafRadio.command("GCmd", function() end, nil),
  }
  veafRadio.createUserMenu(cfg, 101)
  luaunit.assertTrue(true)
end

function TestVeafRadioCreateUserMenu:test_with_group_name_resolves_to_id()
  dcs_mocks.clearUnitsAndGroups()
  dcs_mocks.addGroup("MM Ctrl", { _id = 42 })
  local captured = nil
  local original = missionCommands.addCommandForGroup
  missionCommands.addCommandForGroup = function(groupId)
    captured = groupId
    return {}
  end
  veafRadio.createUserMenu({ veafRadio.command("GCmd", function() end, nil) }, "MM Ctrl")
  missionCommands.addCommandForGroup = original
  luaunit.assertEquals(captured, 42)
end

function TestVeafRadioCreateUserMenu:test_with_unknown_group_name_falls_back_global()
  dcs_mocks.clearUnitsAndGroups()
  local usedForGroup, usedGlobal = false, false
  local origFor = missionCommands.addCommandForGroup
  local origGlobal = missionCommands.addCommand
  missionCommands.addCommandForGroup = function()
    usedForGroup = true
    return {}
  end
  missionCommands.addCommand = function()
    usedGlobal = true
    return {}
  end
  veafRadio.createUserMenu({ veafRadio.command("GCmd", function() end, nil) }, "Nope")
  missionCommands.addCommandForGroup = origFor
  missionCommands.addCommand = origGlobal
  luaunit.assertFalse(usedForGroup)
  luaunit.assertTrue(usedGlobal)
end

-- FIX-SCRATCH-MISSION-FINDINGS ticket 22: a `securedCommand` node goes through `_proxyMethod`,
-- which checks the clicking group's level; without a group it refuses every click, so the node is
-- posted anyway and says so, rather than silently turning into an open command.
function TestVeafRadioCreateUserMenu:test_secured_command_goes_through_the_proxy_for_the_group()
  dcs_mocks.clearUnitsAndGroups()
  dcs_mocks.addGroup("MM Ctrl", { _id = 42 })
  local captured = nil
  local original = missionCommands.addCommandForGroup
  missionCommands.addCommandForGroup = function(groupId, name, parent, method, params)
    captured = { groupId = groupId, name = name, method = method, params = params }
    return {}
  end
  local real = function() end
  veafRadio.createUserMenu({ veafRadio.securedCommand("Stop", real, "p") }, "MM Ctrl")
  missionCommands.addCommandForGroup = original
  luaunit.assertEquals(captured.groupId, 42)
  luaunit.assertEquals(captured.name, "+Stop")
  luaunit.assertIs(captured.method, veafRadio._proxyMethod)
  luaunit.assertIs(captured.params.method, real)
  luaunit.assertEquals(captured.params.parameters, "p")
  luaunit.assertEquals(captured.params.groupId, 42)
end

function TestVeafRadioCreateUserMenu:test_secured_command_without_a_group_still_refuses()
  dcs_mocks.clearUnitsAndGroups()
  local captured = nil
  local original = missionCommands.addCommand
  missionCommands.addCommand = function(name, parent, method, params)
    captured = { name = name, method = method, params = params }
    return {}
  end
  veafRadio.createUserMenu({ veafRadio.securedCommand("Stop", function() end, nil) })
  missionCommands.addCommand = original
  luaunit.assertEquals(captured.name, "+Stop")
  luaunit.assertIs(captured.method, veafRadio._proxyMethod)
  luaunit.assertNil(captured.params.groupId)
end

-- ---------------------------------------------------------------------------
-- TestVeafRadioCoalitionMenus — coalition-scoped menu nodes
-- (FEAT-COMBATZONE-MENU-COALITION)
-- ---------------------------------------------------------------------------
TestVeafRadioCoalitionMenus = {}

function TestVeafRadioCoalitionMenus:setUp()
  self._orig = {
    addSubMenu = missionCommands.addSubMenu,
    addSubMenuForCoalition = missionCommands.addSubMenuForCoalition,
    addCommand = missionCommands.addCommand,
    addCommandForCoalition = missionCommands.addCommandForCoalition,
    addCommandForGroup = missionCommands.addCommandForGroup,
    removeItem = missionCommands.removeItem,
    removeItemForCoalition = missionCommands.removeItemForCoalition,
    humanGroups = veafRadio.humanGroups,
    humanUnits = veafRadio.humanUnits,
  }
  self.calls = {}
  local this = self
  local function record(kind)
    return function(...)
      local args = { ... }
      table.insert(this.calls, { kind = kind, args = args })
      return { kind = kind, title = args[1] }
    end
  end
  missionCommands.addSubMenu = record("subMenu")
  missionCommands.addSubMenuForCoalition = record("subMenuForCoalition")
  missionCommands.addCommand = record("command")
  missionCommands.addCommandForCoalition = record("commandForCoalition")
  missionCommands.addCommandForGroup = record("commandForGroup")
  missionCommands.removeItem = record("removeItem")
  missionCommands.removeItemForCoalition = record("removeItemForCoalition")
  veafRadio.humanGroups = {}
  veafRadio.humanUnits = {}
end

function TestVeafRadioCoalitionMenus:tearDown()
  for name, fn in pairs(self._orig) do
    if name == "humanGroups" or name == "humanUnits" then
      veafRadio[name] = fn
    else
      missionCommands[name] = fn
    end
  end
end

function TestVeafRadioCoalitionMenus:_kinds()
  local kinds = {}
  for _, call in ipairs(self.calls) do
    table.insert(kinds, call.kind)
  end
  return table.concat(kinds, ",")
end

function TestVeafRadioCoalitionMenus:_firstOfKind(kind)
  for _, call in ipairs(self.calls) do
    if call.kind == kind then
      return call
    end
  end
  return nil
end

--- Seed a human group so per-group commands have somewhere to go.
function TestVeafRadioCoalitionMenus:_addHumanGroup(groupId, side, unitName)
  veafRadio.humanGroups[groupId] = {
    callsigns = { unitName },
    units = { [unitName] = { name = unitName } },
    coalition = side,
  }
  veafRadio.humanUnits[unitName] = { name = unitName, spawned = true }
  -- a pilot in his unit: the menu binds commands to live pilots only (FEAT-BFR-V6-SUPPORT ticket 03)
  dcs_mocks.addUnit(unitName)
end

function TestVeafRadioCoalitionMenus:test_unscoped_node_uses_global_api()
  local root = { title = "Root", subMenus = {}, commands = {} }
  local builder = veafRadio.RadioMenuBuilder:new(root)
  builder:addMenu("Global zone", nil)
  builder:build()
  luaunit.assertNil(self:_firstOfKind("subMenuForCoalition"))
  luaunit.assertNotNil(self:_firstOfKind("subMenu"))
end

function TestVeafRadioCoalitionMenus:test_scoped_node_uses_coalition_api()
  local root = { title = "Root", subMenus = {}, commands = {} }
  local builder = veafRadio.RadioMenuBuilder:new(root)
  builder:addMenu("Red zone", nil, coalition.side.RED)
  builder:build()
  local call = self:_firstOfKind("subMenuForCoalition")
  luaunit.assertNotNil(call)
  luaunit.assertEquals(call.args[1], coalition.side.RED)
  luaunit.assertEquals(call.args[2], "RED ZONE") -- first level: shown in capitals
end

function TestVeafRadioCoalitionMenus:test_children_inherit_the_scope()
  -- A global child under a scoped parent has no coherent meaning in DCS.
  local root = { title = "Root", subMenus = {}, commands = {} }
  local builder = veafRadio.RadioMenuBuilder:new(root)
  local scoped = builder:addMenu("Blue zone", nil, coalition.side.BLUE)
  builder:addMenu("Sub", scoped)
  builder:build()
  local scopedCalls = 0
  for _, call in ipairs(self.calls) do
    if call.kind == "subMenuForCoalition" then
      scopedCalls = scopedCalls + 1
      luaunit.assertEquals(call.args[1], coalition.side.BLUE)
    end
  end
  luaunit.assertEquals(scopedCalls, 2)
end

-- The scope must survive more than one generation. `_buildSubtree` reads the parent's declared
-- `coalition`, not its rendered one — it works because the recursion passes the *effective* side down
-- through a synthetic parent. Asserting it here so that stays true: FIX-CARRIER-MENU-COALITION relies
-- on it (each carrier's own submenu is a child of the scoped per-side menu), and
-- FEAT-ROLE-AWARE-RADIO-MENU will build on the same dimension.
function TestVeafRadioCoalitionMenus:test_grandchildren_inherit_the_scope()
  local root = { title = "Root", subMenus = {}, commands = {} }
  local builder = veafRadio.RadioMenuBuilder:new(root)
  local scoped = builder:addMenu("Blue side", nil, coalition.side.BLUE)
  local child = builder:addMenu("Carrier", scoped)
  builder:addMenu("Deeper", child)
  builder:build()
  local scopedCalls, globalCalls = 0, {}
  for _, call in ipairs(self.calls) do
    if call.kind == "subMenuForCoalition" then
      scopedCalls = scopedCalls + 1
      luaunit.assertEquals(call.args[1], coalition.side.BLUE)
    elseif call.kind == "subMenu" then
      table.insert(globalCalls, call.args[1])
    end
  end
  luaunit.assertEquals(scopedCalls, 3, "every generation under a scoped menu must stay scoped")
  -- The unscoped root is legitimately global; nothing below the scoped menu may be.
  luaunit.assertEquals(globalCalls, { "Root" })
end

function TestVeafRadioCoalitionMenus:test_forall_command_in_scoped_menu_is_scoped()
  local root = { title = "Root", subMenus = {}, commands = {} }
  local builder = veafRadio.RadioMenuBuilder:new(root)
  local scoped = builder:addMenu("Red zone", nil, coalition.side.RED)
  builder:addCommand("Get info", scoped, function() end, nil, veafRadio.USAGE_ForAll)
  builder:build()
  local call = self:_firstOfKind("commandForCoalition")
  luaunit.assertNotNil(call)
  luaunit.assertEquals(call.args[1], coalition.side.RED)
  luaunit.assertNil(self:_firstOfKind("command"))
end

function TestVeafRadioCoalitionMenus:test_pergroup_command_skips_the_other_coalition()
  self:_addHumanGroup(1, coalition.side.RED, "RedPilot")
  self:_addHumanGroup(2, coalition.side.BLUE, "BluePilot")
  local root = { title = "Root", subMenus = {}, commands = {} }
  local builder = veafRadio.RadioMenuBuilder:new(root)
  local scoped = builder:addMenu("Red zone", nil, coalition.side.RED)
  builder:addCommand("Get info", scoped, function() end, nil, veafRadio.USAGE_ForGroup)
  builder:build()
  local groupIds = {}
  for _, call in ipairs(self.calls) do
    if call.kind == "commandForGroup" then
      table.insert(groupIds, call.args[1])
    end
  end
  luaunit.assertEquals(groupIds, { 1 })
end

function TestVeafRadioCoalitionMenus:test_pergroup_command_reaches_both_sides_when_unscoped()
  -- regression guard: without a scope, nothing is filtered
  self:_addHumanGroup(1, coalition.side.RED, "RedPilot")
  self:_addHumanGroup(2, coalition.side.BLUE, "BluePilot")
  local root = { title = "Root", subMenus = {}, commands = {} }
  local builder = veafRadio.RadioMenuBuilder:new(root)
  local menu = builder:addMenu("Open zone", nil)
  builder:addCommand("Get info", menu, function() end, nil, veafRadio.USAGE_ForGroup)
  builder:build()
  local count = 0
  for _, call in ipairs(self.calls) do
    if call.kind == "commandForGroup" then
      count = count + 1
    end
  end
  luaunit.assertEquals(count, 2)
end

function TestVeafRadioCoalitionMenus:test_group_without_known_coalition_is_kept()
  -- DCS did not give us a side for this group; excluding it would silently drop its menu.
  self:_addHumanGroup(7, nil, "UnknownPilot")
  local root = { title = "Root", subMenus = {}, commands = {} }
  local builder = veafRadio.RadioMenuBuilder:new(root)
  local scoped = builder:addMenu("Red zone", nil, coalition.side.RED)
  builder:addCommand("Get info", scoped, function() end, nil, veafRadio.USAGE_ForGroup)
  builder:build()
  luaunit.assertNotNil(self:_firstOfKind("commandForGroup"))
end

function TestVeafRadioCoalitionMenus:test_pagination_pages_inherit_the_scope()
  local root = { title = "Root", subMenus = {}, commands = {} }
  local builder = veafRadio.RadioMenuBuilder:new(root)
  local scoped = builder:addMenu("Red zone", nil, coalition.side.RED)
  for i = 1, veafRadio.MENU_PAGE_SIZE + 3 do
    builder:addCommand(string.format("cmd%02d", i), scoped, function() end, nil, veafRadio.USAGE_ForAll)
  end
  builder:build()
  local nextPageLabel = veaf.t("radio.next_page")
  local pages = 0
  for _, call in ipairs(self.calls) do
    if call.kind == "subMenuForCoalition" and call.args[2] == nextPageLabel then
      pages = pages + 1
    end
    -- an overflow page must never be created globally under a scoped menu
    luaunit.assertFalse(call.kind == "subMenu" and call.args[1] == nextPageLabel)
  end
  luaunit.assertTrue(pages > 0)
end

function TestVeafRadioCoalitionMenus:test_rebuild_removes_a_dropped_scoped_menu_with_the_coalition_api()
  -- A scoped node lives in its coalition's namespace: the global removeItem would not reach it.
  local root = { title = "Root", subMenus = {}, commands = {} }
  local builder = veafRadio.RadioMenuBuilder:new(root)
  local scoped = builder:addMenu("Red zone", nil, coalition.side.RED)
  builder:rebuild()
  veafRadio.delSubmenu(scoped, root)
  self.calls = {}
  builder:rebuild()
  local call = self:_firstOfKind("removeItemForCoalition")
  luaunit.assertNotNil(call)
  luaunit.assertEquals(call.args[1], coalition.side.RED)
  luaunit.assertNil(self:_firstOfKind("removeItem"))
end

-------------------------------------------------------------------------------------------------
-- FIX-RADIO-MENU-ID-RECYCLING — a rebuild touches only what changed
--
-- DCS gives the id of a removed entry to the next one created and does not refresh an F10 screen
-- left open: a player reading the menu across a full rebuild clicked B and fired C (measured
-- 2026-10-09). So an unchanged entry must never be removed, and each freed id is parked.
-------------------------------------------------------------------------------------------------
TestVeafRadioIncrementalRender = {}

local INCREMENTAL_API = {
  "addSubMenu",
  "addSubMenuForCoalition",
  "addCommand",
  "addCommandForCoalition",
  "addCommandForGroup",
  "removeItem",
  "removeItemForCoalition",
  "removeItemForGroup",
}

function TestVeafRadioIncrementalRender:setUp()
  self._orig = { humanGroups = veafRadio.humanGroups, humanUnits = veafRadio.humanUnits }
  self.calls = {}
  local this = self
  for _, name in ipairs(INCREMENTAL_API) do
    self._orig[name] = missionCommands[name]
    missionCommands[name] = function(...)
      local args = { ... }
      table.insert(this.calls, { kind = name, args = args })
      return { kind = name, title = name:find("For") and args[2] or args[1] }
    end
  end
  veafRadio.humanGroups = {}
  veafRadio.humanUnits = {}
  self.root = { title = "Root", subMenus = {}, commands = {} }
  self.builder = veafRadio.RadioMenuBuilder:new(self.root)
end

function TestVeafRadioIncrementalRender:tearDown()
  for name, value in pairs(self._orig) do
    if name == "humanGroups" or name == "humanUnits" then
      veafRadio[name] = value
    else
      missionCommands[name] = value
    end
  end
end

function TestVeafRadioIncrementalRender:_addHumanGroup(groupId, unitName)
  veafRadio.humanGroups[groupId] = { callsigns = { unitName }, units = { [unitName] = { name = unitName } } }
  veafRadio.humanUnits[unitName] = { name = unitName, spawned = true }
  -- a pilot in his unit: the menu binds commands to live pilots only (FEAT-BFR-V6-SUPPORT ticket 03)
  dcs_mocks.addUnit(unitName)
end

--- The kinds of the DCS calls since the last reset, a parked id shown as "park".
function TestVeafRadioIncrementalRender:_kinds()
  local kinds = {}
  for _, call in ipairs(self.calls) do
    if call.kind == "addCommandForGroup" and call.args[1] == veafRadio.PARKING_GROUP_ID then
      table.insert(kinds, "park")
    else
      table.insert(kinds, call.kind)
    end
  end
  return kinds
end

function TestVeafRadioIncrementalRender:test_an_unchanged_menu_makes_no_dcs_call()
  local menu = self.builder:addMenu("Zones", nil)
  local function activate() end
  self.builder:addCommand("Activate", menu, activate, { zone = "Alpha" })
  self.builder:rebuild()
  self.calls = {}
  self.builder:rebuild()
  luaunit.assertEquals(self:_kinds(), {})
end

function TestVeafRadioIncrementalRender:test_a_module_rebuilding_its_entries_identically_keeps_them()
  -- What modules do: clear their submenu and add fresh command nodes with fresh parameter tables.
  local menu = self.builder:addMenu("Zones", nil)
  local function activate() end
  self.builder:addCommand("Activate", menu, activate, { zone = "Alpha" })
  self.builder:rebuild()
  veafRadio.clearSubmenu(menu)
  self.builder:addCommand("Activate", menu, activate, { zone = "Alpha" })
  self.calls = {}
  self.builder:rebuild()
  luaunit.assertEquals(self:_kinds(), {})
end

function TestVeafRadioIncrementalRender:test_a_changed_parameter_replaces_the_entry_parking_the_freed_id()
  local menu = self.builder:addMenu("Zones", nil)
  local function activate() end
  self.builder:addCommand("Activate", menu, activate, { zone = "Alpha" })
  self.builder:rebuild()
  veafRadio.clearSubmenu(menu)
  self.builder:addCommand("Activate", menu, activate, { zone = "Bravo" })
  self.calls = {}
  self.builder:rebuild()
  -- the park must come between the removal and the add, or the new entry takes the freed id
  luaunit.assertEquals(self:_kinds(), { "removeItem", "park", "addCommand" })
end

function TestVeafRadioIncrementalRender:test_a_new_entry_is_added_alone()
  local menu = self.builder:addMenu("Zones", nil)
  self.builder:addCommand("Alpha", menu, function() end)
  self.builder:rebuild()
  self.builder:addCommand("Bravo", menu, function() end)
  self.calls = {}
  self.builder:rebuild()
  luaunit.assertEquals(self:_kinds(), { "addCommand" })
  luaunit.assertEquals(self.calls[1].args[1], "Bravo")
end

function TestVeafRadioIncrementalRender:test_a_dropped_submenu_is_removed_children_first_each_id_parked()
  local menu = self.builder:addMenu("Zones", nil)
  self.builder:addCommand("Alpha", menu, function() end)
  self.builder:rebuild()
  veafRadio.delSubmenu(menu, self.root)
  self.calls = {}
  self.builder:rebuild()
  luaunit.assertEquals(self:_kinds(), { "removeItem", "park", "removeItem", "park" })
  -- the command (child) goes before its submenu
  luaunit.assertEquals(self.calls[1].args[1].title, "Alpha")
  luaunit.assertEquals(self.calls[3].args[1].title, "ZONES")
end

function TestVeafRadioIncrementalRender:test_each_parked_id_has_its_own_label()
  local menu = self.builder:addMenu("Zones", nil)
  self.builder:addCommand("Alpha", menu, function() end)
  self.builder:addCommand("Bravo", menu, function() end)
  self.builder:rebuild()
  veafRadio.clearSubmenu(menu)
  self.calls = {}
  self.builder:rebuild()
  local labels = {}
  for _, call in ipairs(self.calls) do
    if call.kind == "addCommandForGroup" then
      luaunit.assertNil(labels[call.args[2]], "two parked commands share a label")
      labels[call.args[2]] = true
      luaunit.assertEquals(call.args[4], veafRadio._parkedCommand)
    end
  end
end

function TestVeafRadioIncrementalRender:test_a_joining_group_only_adds_its_own_commands()
  self:_addHumanGroup(1, "Pilot1")
  local menu = self.builder:addMenu("Assist", nil)
  self.builder:addCommand("Info", menu, function() end, nil, veafRadio.USAGE_ForGroup)
  self.builder:addCommand("Weather", menu, function() end)
  self.builder:rebuild()
  self:_addHumanGroup(2, "Pilot2")
  self.calls = {}
  self.builder:rebuild()
  luaunit.assertEquals(self:_kinds(), { "addCommandForGroup" })
  luaunit.assertEquals(self.calls[1].args[1], 2)
end

function TestVeafRadioIncrementalRender:test_a_group_command_is_removed_with_the_group_api()
  self:_addHumanGroup(1, "Pilot1")
  local menu = self.builder:addMenu("Assist", nil)
  local command = self.builder:addCommand("Info", menu, function() end, nil, veafRadio.USAGE_ForGroup)
  self.builder:rebuild()
  veafRadio.delCommand(menu, command.title)
  self.calls = {}
  self.builder:rebuild()
  luaunit.assertEquals(self:_kinds(), { "removeItemForGroup", "park" })
  luaunit.assertEquals(self.calls[1].args[1], 1)
end

function TestVeafRadioIncrementalRender:test_two_entries_with_the_same_label_stay_two()
  local menu = self.builder:addMenu("Zones", nil)
  local function a() end
  local function b() end
  self.builder:addCommand("Same", menu, a)
  self.builder:addCommand("Same", menu, b)
  self.builder:rebuild()
  local adds = 0
  for _, call in ipairs(self.calls) do
    if call.kind == "addCommand" then
      adds = adds + 1
    end
  end
  luaunit.assertEquals(adds, 2)
  self.calls = {}
  self.builder:rebuild()
  luaunit.assertEquals(self:_kinds(), {})
end

function TestVeafRadioIncrementalRender:test_a_submenu_turned_command_parks_every_id_it_freed()
  local menu = self.builder:addMenu("Zones", nil)
  local sub = self.builder:addMenu("X", menu)
  self.builder:addCommand("Child", sub, function() end)
  self.builder:rebuild()
  veafRadio.delSubmenu(sub, menu)
  self.builder:addCommand("X", menu, function() end)
  self.calls = {}
  self.builder:rebuild()
  -- the new command first, then the old subtree, child before parent, each id parked
  luaunit.assertEquals(self:_kinds(), { "addCommand", "removeItem", "park", "removeItem", "park" })
  luaunit.assertEquals(self.calls[2].args[1].title, "Child")
end

--- A paginated "Zones" menu of `count` commands named cmd01, cmd02…
function TestVeafRadioIncrementalRender:_paginatedMenu(count)
  local menu = self.builder:addMenu("Zones", nil)
  for i = 1, count do
    self.builder:addCommand(string.format("cmd%02d", i), menu, function() end)
  end
  return menu
end

function TestVeafRadioIncrementalRender:test_a_new_entry_goes_to_the_last_page_moving_nothing()
  -- Sorted first, it would have pushed cmd09 to page 2 and landed after page 1's "Next page".
  local menu = self:_paginatedMenu(veafRadio.MENU_PAGE_SIZE + 2)
  self.builder:rebuild()
  self.builder:addCommand("aaa", menu, function() end)
  self.calls = {}
  self.builder:rebuild()
  luaunit.assertEquals(self:_kinds(), { "addCommand" })
  luaunit.assertEquals(self.calls[1].args[1], "aaa")
  luaunit.assertEquals(self.calls[1].args[2].title, veaf.t("radio.next_page"))
end

function TestVeafRadioIncrementalRender:test_a_removal_on_page_one_moves_nothing_up()
  local menu = self:_paginatedMenu(veafRadio.MENU_PAGE_SIZE + 2)
  self.builder:rebuild()
  veafRadio.delCommand(menu, "cmd01")
  self.calls = {}
  self.builder:rebuild()
  luaunit.assertEquals(self:_kinds(), { "removeItem", "park" })
end

function TestVeafRadioIncrementalRender:test_a_page_never_holds_more_than_it_can_show()
  local menu = self:_paginatedMenu(veafRadio.MENU_PAGE_SIZE)
  self.builder:rebuild()
  -- the eleventh entry turns pagination on: page 1 keeps (MENU_PAGE_SIZE - 1) entries and its link
  self.builder:addCommand("cmd11", menu, function() end)
  self.calls = {}
  self.builder:rebuild()
  local onPageOne = 0
  for _, entry in pairs(self.builder._rendered) do
    if entry.kind == "command" and entry.depth == 2 then
      onPageOne = onPageOne + 1
    end
  end
  luaunit.assertEquals(onPageOne, veafRadio.MENU_PAGE_SIZE - 1)
end

--- The DCS depth of each rendered command, by label.
function TestVeafRadioIncrementalRender:_depthOf(label)
  for _, entry in pairs(self.builder._rendered) do
    if entry.kind == "command" and entry.key:find(":command:" .. label, 1, true) then
      return entry.depth
    end
  end
end

--- Labels added to DCS, in the order they were added, the "Next page" links included.
function TestVeafRadioIncrementalRender:_addedLabels()
  local labels = {}
  for _, call in ipairs(self.calls) do
    if call.kind == "addCommand" or call.kind == "addSubMenu" then
      table.insert(labels, call.args[1])
    end
  end
  return labels
end

-- FIX-CAMPAIGN-SECOND-SERVER-FLIGHT ticket 11: the Campaign menu's "(admin)" commands sorted by label,
-- commands before submenus, and stayed on page 1
function TestVeafRadioIncrementalRender:test_a_sort_last_entry_comes_after_the_submenus_on_the_last_page()
  local menu = self:_paginatedMenu(veafRadio.MENU_PAGE_SIZE)
  self.builder:addMenu("Shop", menu)
  local admin = self.builder:addCommand("Auto-check (admin)", menu, function() end)
  admin.sortLast = true
  self.builder:rebuild()
  local labels = self:_addedLabels()
  luaunit.assertEquals(labels[#labels], "Auto-check (admin)")
  luaunit.assertEquals(labels[#labels - 1], "Shop")
  luaunit.assertEquals(self:_depthOf("Auto-check (admin)"), 3, "on the second page")
end

function TestVeafRadioIncrementalRender:test_a_sort_last_entry_leaves_its_page_when_others_come_after_it()
  local menu = self.builder:addMenu("Zones", nil)
  local admin = self.builder:addCommand("Auto-check (admin)", menu, function() end)
  admin.sortLast = true
  self.builder:rebuild()
  luaunit.assertEquals(self:_depthOf("Auto-check (admin)"), 2)
  -- the menu grows past a page: a regular entry keeps its page, the admin one moves to the end
  for i = 1, veafRadio.MENU_PAGE_SIZE do
    self.builder:addCommand(string.format("cmd%02d", i), menu, function() end)
  end
  self.builder:rebuild()
  luaunit.assertEquals(self:_depthOf("Auto-check (admin)"), 3)
end

function TestVeafRadioIncrementalRender:test_an_emptied_page_is_dropped()
  -- 25 entries: page 1 holds cmd01..cmd09, page 2 cmd10..cmd18, page 3 the rest
  local menu = self:_paginatedMenu(25)
  self.builder:rebuild()
  luaunit.assertEquals(self:_depthOf("cmd25"), 4)
  for i = 1, 9 do
    veafRadio.delCommand(menu, string.format("cmd%02d", i))
  end
  self.builder:rebuild()
  -- still paginated (16 entries), and page 1 would hold nothing but its "Next page": the pages move up
  luaunit.assertEquals(self:_depthOf("cmd10"), 2)
  luaunit.assertEquals(self:_depthOf("cmd25"), 3)
end

function TestVeafRadioIncrementalRender:test_a_menu_back_under_the_page_size_goes_back_to_one_page()
  local menu = self:_paginatedMenu(veafRadio.MENU_PAGE_SIZE + 2)
  self.builder:rebuild()
  veafRadio.delCommand(menu, "cmd01")
  veafRadio.delCommand(menu, "cmd02")
  self.builder:rebuild()
  luaunit.assertEquals(self:_depthOf("cmd12"), 2)
end

function TestVeafRadioIncrementalRender:test_the_pages_of_a_dropped_menu_are_forgotten()
  local menu = self:_paginatedMenu(veafRadio.MENU_PAGE_SIZE + 2)
  self.builder:rebuild()
  veafRadio.delSubmenu(menu, self.root)
  self.builder:rebuild()
  local remembered = 0
  for _ in pairs(self.builder._pagesByNode) do
    remembered = remembered + 1
  end
  luaunit.assertEquals(remembered, 1, "only the root is still rendered")
end

function TestVeafRadioIncrementalRender:test_build_alone_keeps_two_entries_with_the_same_label()
  local menu = self.builder:addMenu("Zones", nil)
  self.builder:addCommand("Same", menu, function() end)
  self.builder:addCommand("Same", menu, function() end)
  self.builder:build()
  luaunit.assertEquals(self:_kinds(), { "addSubMenu", "addSubMenu", "addCommand", "addCommand" })
end

function TestVeafRadioIncrementalRender:test_same_value_compares_plain_tables_and_objects_by_identity()
  local same = veafRadio.RadioMenuBuilder._sameValue
  luaunit.assertTrue(same({ "a", { 1, 2 } }, { "a", { 1, 2 } }))
  luaunit.assertFalse(same({ "a" }, { "a", "b" }))
  luaunit.assertFalse(same({ "a", "b" }, { "a" }))
  local object = setmetatable({}, {})
  luaunit.assertTrue(same({ object }, { object }))
  luaunit.assertFalse(same({ setmetatable({}, {}) }, { setmetatable({}, {}) }))
  luaunit.assertTrue(same(nil, nil))
  -- a DCS object comes back as a new table from every getByName: same class and id_ is the same object
  local unitClass = {}
  luaunit.assertTrue(same({ setmetatable({ id_ = 7 }, unitClass) }, { setmetatable({ id_ = 7 }, unitClass) }))
  luaunit.assertFalse(same({ setmetatable({ id_ = 7 }, unitClass) }, { setmetatable({ id_ = 8 }, unitClass) }))
  luaunit.assertFalse(same({ setmetatable({ id_ = 7 }, unitClass) }, { setmetatable({ id_ = 7 }, {}) }))
end

-------------------------------------------------------------------------------------------------
-- FEAT-RADIO-MENU-WATCH — `RADIO.menu_stats` reports the menu's size and changes to dcs.log
--
-- Parked ids pile up for the whole mission. Their cost is not measurable in single player up to
-- 50 000 (2026-10-10), but what a server sends its clients is not measured; the option lets a real
-- mission say how big its menu grows and how much it changes.
-------------------------------------------------------------------------------------------------

--- Runs fn with `RADIO.menu_stats` set to enabled and returns the info lines logged meanwhile.
function TestVeafRadioIncrementalRender:_withStats(enabled, fn)
  local logger = veaf.loggers.get(veafRadio.Id)
  local savedInfo = logger.info
  local savedConfig = veaf.config.RADIO
  local lines = {}
  logger.info = function(_, fmt, ...)
    table.insert(lines, string.format(fmt, ...))
  end
  veaf.config.RADIO = { menu_stats = enabled }
  local ok, err = pcall(fn)
  logger.info = savedInfo
  veaf.config.RADIO = savedConfig
  if not ok then
    error(err, 0)
  end
  local stats = {}
  for _, line in ipairs(lines) do
    if line:find("radio menu stats", 1, true) then
      table.insert(stats, line)
    end
  end
  return stats
end

function TestVeafRadioIncrementalRender:test_menu_stats_off_logs_nothing()
  local stats = self:_withStats(nil, function()
    self.builder:addCommand("Alpha", self.builder:addMenu("Zones", nil), function() end)
    self.builder:rebuild()
  end)
  luaunit.assertEquals(stats, {})
end

function TestVeafRadioIncrementalRender:test_menu_stats_reports_each_rebuild_with_live_counts_by_audience()
  self:_addHumanGroup(1, "Pilot1")
  self:_addHumanGroup(2, "Pilot2")
  local stats = self:_withStats(true, function()
    local menu = self.builder:addMenu("Assist", nil)
    self.builder:addCommand("Info", menu, function() end, nil, veafRadio.USAGE_ForGroup)
    self.builder:addCommand("Weather", menu, function() end)
    self.builder:rebuild()
  end)
  luaunit.assertEquals(#stats, 1)
  -- the root, the submenu, Weather, and one Info per group
  luaunit.assertStrContains(stats[1], "5 added, 0 removed")
  luaunit.assertStrContains(stats[1], "5 live entries (everyone 3, coalitions 0, groups 2 across 2 groups)")
  luaunit.assertStrContains(stats[1], "0 ids parked in all")
end

function TestVeafRadioIncrementalRender:test_menu_stats_counts_since_the_last_report_and_parks_in_all()
  local menu = self.builder:addMenu("Zones", nil)
  local function activate() end
  self.builder:addCommand("Activate", menu, activate, { zone = "Alpha" })
  local stats = self:_withStats(true, function()
    self.builder:rebuild()
    veafRadio.clearSubmenu(menu)
    self.builder:addCommand("Activate", menu, activate, { zone = "Bravo" })
    self.builder:rebuild()
    self.builder:rebuild()
  end)
  luaunit.assertEquals(#stats, 3)
  luaunit.assertStrContains(stats[2], "1 added, 1 removed")
  luaunit.assertStrContains(stats[2], "1 ids parked in all")
  -- an unchanged rebuild is reported too: how often the menu is refreshed is part of the picture
  luaunit.assertStrContains(stats[3], "0 added, 0 removed")
  luaunit.assertStrContains(stats[3], "3 live entries") -- the root, Zones, Activate
  luaunit.assertStrContains(stats[3], "1 ids parked in all")
end

function TestVeafRadioIncrementalRender:test_menu_stats_counts_the_entries_a_rebuild_drops()
  local menu = self.builder:addMenu("Zones", nil)
  self.builder:addCommand("Alpha", menu, function() end)
  local stats = self:_withStats(true, function()
    self.builder:rebuild()
    veafRadio.delSubmenu(menu, self.root)
    self.builder:rebuild()
  end)
  -- the submenu and its command leave through the end-of-rebuild removal, each id parked
  luaunit.assertStrContains(stats[2], "0 added, 2 removed")
  luaunit.assertStrContains(stats[2], "1 live entries") -- the root
  luaunit.assertStrContains(stats[2], "2 ids parked in all")
end

function TestVeafRadioCoalitionMenus:test_addSubMenu_passes_the_side_through()
  local menu = veafRadio.addSubMenu("Scoped", nil, coalition.side.BLUE)
  luaunit.assertEquals(menu.coalition, coalition.side.BLUE)
  veafRadio.delSubmenu("Scoped", nil)
end

-------------------------------------------------------------------------------------------------
-- FIX-SECURED-FORALL-AND-UPDATER-BAT ticket 01 — a secured "for all" command is posted per group
--
-- DCS hands a menu callback the argument fixed at registration and nothing about who clicked, so
-- the group id is the only identity `_proxyMethod` ever gets. A secured command posted for all
-- carried none, and every click was refused while security was on (private1, 2026-09-29: a
-- non-training combat zone could not be activated). It is now posted once per human group.
-------------------------------------------------------------------------------------------------

TestVeafRadioSecuredForAll = {}

function TestVeafRadioSecuredForAll:setUp()
  TestVeafRadioCoalitionMenus.setUp(self)
  self.savedSecurityDisabled = veaf.SecurityDisabled
  self.savedEffective = veafSecurity.getEffectiveGroupLevel
  self.groupLevels = {}
  veafSecurity.getEffectiveGroupLevel = function(groupId)
    return self.groupLevels[groupId] or 0
  end
  veaf.SecurityDisabled = false
end

function TestVeafRadioSecuredForAll:tearDown()
  veaf.SecurityDisabled = self.savedSecurityDisabled
  veafSecurity.getEffectiveGroupLevel = self.savedEffective
  TestVeafRadioCoalitionMenus.tearDown(self)
end

TestVeafRadioSecuredForAll._addHumanGroup = TestVeafRadioCoalitionMenus._addHumanGroup
TestVeafRadioSecuredForAll._firstOfKind = TestVeafRadioCoalitionMenus._firstOfKind

function TestVeafRadioSecuredForAll:_callsOfKind(kind)
  local found = {}
  for _, call in ipairs(self.calls) do
    if call.kind == kind then
      table.insert(found, call)
    end
  end
  return found
end

--- Build a menu holding one secured ForAll command whose method records what it receives.
function TestVeafRadioSecuredForAll:_buildSecuredForAll(side)
  self.received = {}
  local root = { title = "Root", subMenus = {}, commands = {} }
  local builder = veafRadio.RadioMenuBuilder:new(root)
  local menu = builder:addMenu("Zone", nil, side)
  builder:addCommand("Activate", menu, function(parameters)
    table.insert(self.received, parameters)
  end, "combatZone_Letzlingen", veafRadio.USAGE_ForAll, true)
  builder:build()
end

--- Click the entry DCS was given, the way DCS does: the callback with its registered argument.
--- `addCommandForGroup` takes the group id first, `addCommand` does not.
local function click(call)
  local offset = call.kind == "commandForGroup" and 1 or 0
  local method, parameters = call.args[3 + offset], call.args[4 + offset]
  method(parameters)
end

function TestVeafRadioSecuredForAll:test_posted_once_per_human_group()
  self:_addHumanGroup(1, coalition.side.BLUE, "Pilot1")
  self:_addHumanGroup(2, coalition.side.BLUE, "Pilot2")
  self:_buildSecuredForAll()
  local groupIds = {}
  for _, call in ipairs(self:_callsOfKind("commandForGroup")) do
    groupIds[call.args[1]] = true
  end
  luaunit.assertEquals(groupIds, { [1] = true, [2] = true })
  luaunit.assertNil(self:_firstOfKind("command"))
  luaunit.assertNil(self:_firstOfKind("commandForCoalition"))
end

function TestVeafRadioSecuredForAll:test_authorised_group_runs_it_with_its_parameters_unchanged()
  -- ForGroup appends the unit name to the parameters; a ForAll method does not expect it.
  self:_addHumanGroup(1, coalition.side.BLUE, "Pilot1")
  self.groupLevels[1] = veafSecurity.LEVEL_SENIOR_PILOT
  self:_buildSecuredForAll()
  local call = self:_firstOfKind("commandForGroup")
  luaunit.assertEquals(call.args[2], "+Activate")
  click(call)
  luaunit.assertEquals(self.received, { "combatZone_Letzlingen" })
end

function TestVeafRadioSecuredForAll:test_group_below_the_level_is_refused()
  self:_addHumanGroup(1, coalition.side.BLUE, "Pilot1")
  self.groupLevels[1] = veafSecurity.LEVEL_KNOWN_PILOT
  self:_buildSecuredForAll()
  click(self:_firstOfKind("commandForGroup"))
  luaunit.assertEquals(self.received, {})
end

function TestVeafRadioSecuredForAll:test_scoped_menu_skips_the_other_coalition()
  self:_addHumanGroup(1, coalition.side.RED, "RedPilot")
  self:_addHumanGroup(2, coalition.side.BLUE, "BluePilot")
  self:_buildSecuredForAll(coalition.side.RED)
  local groupIds = {}
  for _, call in ipairs(self:_callsOfKind("commandForGroup")) do
    table.insert(groupIds, call.args[1])
  end
  luaunit.assertEquals(groupIds, { 1 })
end

function TestVeafRadioSecuredForAll:test_unspawned_group_gets_nothing()
  self:_addHumanGroup(1, coalition.side.BLUE, "Pilot1")
  veafRadio.humanUnits["Pilot1"].spawned = false
  self:_buildSecuredForAll()
  luaunit.assertEquals(#self:_callsOfKind("commandForGroup"), 0)
end

function TestVeafRadioSecuredForAll:test_security_disabled_keeps_it_for_all()
  -- A game master or a spectator has no group: with security off they keep the entry.
  veaf.SecurityDisabled = true
  self:_addHumanGroup(1, coalition.side.BLUE, "Pilot1")
  self:_buildSecuredForAll()
  luaunit.assertEquals(#self:_callsOfKind("commandForGroup"), 0)
  local call = self:_firstOfKind("command")
  luaunit.assertNotNil(call)
  click(call)
  luaunit.assertEquals(self.received, { "combatZone_Letzlingen" })
end

function TestVeafRadioSecuredForAll:test_a_secured_command_reaching_dcs_without_a_group_is_warned()
  local logger = veaf.loggers.get(veafRadio.Id)
  local savedWarn = logger.warn
  local warnings = {}
  logger.warn = function(_, fmt, ...)
    table.insert(warnings, string.format(fmt, ...))
  end
  local builder = veafRadio.RadioMenuBuilder:new({ title = "Root", subMenus = {}, commands = {} })
  local command = { title = "Activate", method = function() end, isSecured = true }
  builder:_addDcsCommand(nil, "Activate", nil, command, nil, nil)
  veaf.SecurityDisabled = true
  builder:_addDcsCommand(nil, "Activate", nil, command, nil, nil)
  logger.warn = savedWarn
  luaunit.assertEquals(#warnings, 1)
  luaunit.assertStrContains(warnings[1], "posted without a group")
end

function TestVeafRadioSecuredForAll:test_unsecured_forall_is_unchanged()
  self:_addHumanGroup(1, coalition.side.BLUE, "Pilot1")
  local root = { title = "Root", subMenus = {}, commands = {} }
  local builder = veafRadio.RadioMenuBuilder:new(root)
  local menu = builder:addMenu("Zone", nil)
  builder:addCommand("Smoke", menu, function() end, nil, veafRadio.USAGE_ForAll)
  builder:build()
  luaunit.assertEquals(#self:_callsOfKind("commandForGroup"), 0)
  luaunit.assertEquals(#self:_callsOfKind("command"), 1)
end

-- ---------------------------------------------------------------------------
-- TestVeafRadioShellSafety (SECREV-2, finding VMR-004)
--
-- _transmitViaSRS builds a Windows command line and hands it to os.execute. Three of
-- the values it interpolates -- the spoken message, the station name, the frequency
-- list -- come from the text of an F10 map marker, which any player can write and
-- which nothing authenticates. A double quote inside one of them ends the argument it
-- sits in, and what follows is read by cmd as a new command on the server's host.
-- ---------------------------------------------------------------------------
TestVeafRadioShellSafety = {}

--- The template puts exactly four values in quotes, so a well-formed command line has
--- eight double quotes. Any other count means a value opened or closed one of its own.
local EXPECTED_QUOTES = 8

local function countQuotes(command)
  local _, n = command:gsub('"', "")
  return n
end

function TestVeafRadioShellSafety:setUp()
  self.savedExecute = os.execute
  self.commands = {}
  -- _transmitViaSRS reads the global `os`, so replacing the field is enough.
  os.execute = function(command)
    self.commands[#self.commands + 1] = command
    return 0
  end
  STTS = { DIRECTORY = "C:\\SRS", EXECUTABLE = "DCS-SR-ExternalAudio.exe", SRS_PORT = 5002 }
end

function TestVeafRadioShellSafety:tearDown()
  os.execute = self.savedExecute
  STTS = nil
end

--- What `veaf.lua` leaves in STTS when the server's `SERVER_CONFIG` has no `SRS_*` keys: the
--- directory and the executable copied as nil. Measured on DAVID-BUREAU on 2026-10-08, where the
--- `string.format` of the command raised and took the convoy watch down with it.
function TestVeafRadioShellSafety:test_an_unconfigured_srs_transmits_nothing_and_raises_nothing()
  STTS = { DIRECTORY = nil, EXECUTABLE = nil, SRS_PORT = nil }
  veafRadio.transmitMessage("troops in contact", "243,121.5", "AM,AM", "Convoy-1", 2, nil, true)
  luaunit.assertEquals(#self.commands, 0)
  STTS = { DIRECTORY = "", EXECUTABLE = "DCS-SR-ExternalAudio.exe", SRS_PORT = 0 }
  veafRadio.transmitMessage("troops in contact", "243,121.5", "AM,AM", "Convoy-1", 2, nil, true)
  luaunit.assertEquals(#self.commands, 0, "the community script's own unedited default is no configuration either")
end

--- The finding itself: a marker message that closes its quote and chains a command.
function TestVeafRadioShellSafety:test_message_cannot_chain_a_command()
  veafRadio.transmitMessage('inbound" & calc.exe & rem "', "251", "AM", "SRS", 1, nil, true)

  luaunit.assertEquals(#self.commands, 1)
  local command = self.commands[1]
  luaunit.assertEquals(countQuotes(command), EXPECTED_QUOTES)
  luaunit.assertNil(string.find(command, "&", 1, true))
end

--- The station name is interpolated into its own quoted argument, and is just as free.
function TestVeafRadioShellSafety:test_station_name_cannot_chain_a_command()
  veafRadio.transmitMessage("hello", "251", "AM", 'SRS" | whoami | rem "', 1, nil, true)

  local command = self.commands[1]
  luaunit.assertEquals(countQuotes(command), EXPECTED_QUOTES)
  luaunit.assertNil(string.find(command, "|", 1, true))
end

--- The MP3 path travels the same way, through a different option.
function TestVeafRadioShellSafety:test_mp3_path_cannot_chain_a_command()
  veafRadio.playToRadio('sound.mp3" & calc.exe & rem "', "251", "AM", "SRS", 1, nil, true)

  local command = self.commands[1]
  luaunit.assertEquals(countQuotes(command), EXPECTED_QUOTES)
  luaunit.assertNil(string.find(command, "&", 1, true))
end

--- Values that reach the command line unquoted are validated rather than stripped: a
--- frequency list that is not one is refused outright.
function TestVeafRadioShellSafety:test_frequencies_are_validated_not_stripped()
  veafRadio.transmitMessage("hello", "251 & calc.exe", "AM", "SRS", 1, nil, true)

  local command = self.commands[1]
  luaunit.assertNil(string.find(command, "calc.exe", 1, true))
  luaunit.assertNotNil(string.find(command, "-f 251 ", 1, true))
end

function TestVeafRadioShellSafety:test_modulations_are_validated()
  veafRadio.transmitMessage("hello", "251", "AM|whoami", "SRS", 1, nil, true)

  local command = self.commands[1]
  luaunit.assertNil(string.find(command, "whoami", 1, true))
  luaunit.assertNotNil(string.find(command, "-m AM ", 1, true))
end

--- A legitimate transmission must be unchanged -- the point is to keep SRS working.
function TestVeafRadioShellSafety:test_ordinary_transmission_is_untouched()
  veafRadio.transmitMessage("Bullseye zero nine zero, forty.", "251,255.5", "AM,FM", "Overlord", 2, nil, true)

  local command = self.commands[1]
  luaunit.assertNotNil(string.find(command, '-t "Bullseye zero nine zero, forty."', 1, true))
  luaunit.assertNotNil(string.find(command, "-f 251,255.5 ", 1, true))
  luaunit.assertNotNil(string.find(command, "-m AM,FM ", 1, true))
  luaunit.assertNotNil(string.find(command, '-n "Overlord"', 1, true))
  luaunit.assertEquals(countQuotes(command), EXPECTED_QUOTES)
end

-------------------------------------------------------------------------------------------------
-- REVIEW-SECURITY-LAYER ticket 01 — a secured menu command checks the group, not a global flag
--
-- `_proxyMethod` used to consult `veafSecurity.isAuthenticated()`, one boolean for the whole
-- server, and received no identity at all. It now receives the group the menu entry was posted
-- for -- the finest grain DCS offers on this channel -- and compares that group's effective
-- level against what the command requires.
-------------------------------------------------------------------------------------------------

TestVeafRadioSecuredCommands = {}

function TestVeafRadioSecuredCommands:setUp()
  self.called = false
  self.originalEffective = veafSecurity.getEffectiveGroupLevel
  veafSecurity.getEffectiveGroupLevel = function(groupId)
    return self.groupLevels and self.groupLevels[groupId] or 0
  end
  self.groupLevels = {}
end

function TestVeafRadioSecuredCommands:tearDown()
  veafSecurity.getEffectiveGroupLevel = self.originalEffective
  if self.savedGetPlayers then
    coalition.getPlayers, veafRemote = self.savedGetPlayers, self.savedRemote
    self.savedGetPlayers, self.savedRemote = nil, nil
  end
end

function TestVeafRadioSecuredCommands:_run(groupId, requiredLevel)
  local method = function()
    self.called = true
  end
  veafRadio._proxyMethod({ method = method, parameters = nil, groupId = groupId, level = requiredLevel })
end

function TestVeafRadioSecuredCommands:test_group_at_the_required_level_runs_the_command()
  self.groupLevels[7] = veafSecurity.LEVEL_ADMIN
  self:_run(7, veafSecurity.LEVEL_SENIOR_PILOT)
  luaunit.assertTrue(self.called)
end

function TestVeafRadioSecuredCommands:test_group_below_the_required_level_is_refused()
  self.groupLevels[7] = veafSecurity.LEVEL_KNOWN_PILOT
  self:_run(7, veafSecurity.LEVEL_SENIOR_PILOT)
  luaunit.assertFalse(self.called)
end

function TestVeafRadioSecuredCommands:test_no_group_is_refused()
  -- Fail closed: a command posted without a group cannot say who is asking.
  self:_run(nil, veafSecurity.LEVEL_SENIOR_PILOT)
  luaunit.assertFalse(self.called)
end

function TestVeafRadioSecuredCommands:test_unknown_group_is_refused()
  self:_run(999, veafSecurity.LEVEL_SENIOR_PILOT)
  luaunit.assertFalse(self.called)
end

function TestVeafRadioSecuredCommands:test_exact_level_passes()
  -- "at least the constant" -- equality must be enough, or every tier is off by one.
  self.groupLevels[7] = veafSecurity.LEVEL_SENIOR_PILOT
  self:_run(7, veafSecurity.LEVEL_SENIOR_PILOT)
  luaunit.assertTrue(self.called)
end

-- FIX-SECU-VERB-AND-LOG-NOISE ticket 05. The `+` says a command asks for a level, never whether the group
-- has it, and on private1 it was read as "still locked". The refusal is where the pilot can learn which:
-- it names both levels, and it goes to the group that clicked rather than to the whole server.
function TestVeafRadioSecuredCommands:test_a_refusal_names_the_level_needed_and_the_level_held()
  dcs_mocks.reset()
  self.groupLevels[7] = veafSecurity.LEVEL_KNOWN_PILOT
  self:_run(7, veafSecurity.LEVEL_SENIOR_PILOT)
  luaunit.assertEquals(#dcs_mocks.messages, 1)
  luaunit.assertEquals(
    dcs_mocks.messages[1].text,
    veaf.t("radio.level_required", veafSecurity.LEVEL_SENIOR_PILOT, veafSecurity.LEVEL_KNOWN_PILOT)
  )
end

-- FIX-SECURITY-GROUP-LEVEL ticket 01: the suite above stubs the group level, so it never saw that the
-- real lookup asked DCS for a `Group.getByID` it does not have and refused everybody. This one runs the
-- whole chain -- players, pilot registry, group level -- against a mock without `Group.getByID`.
--- Wires the real lookup: `Stennis Hornet-1`, level 99, alone in group 12.
function TestVeafRadioSecuredCommands:_realLookup()
  luaunit.assertNil(Group.getByID)
  veafSecurity.getEffectiveGroupLevel = self.originalEffective
  self.savedGetPlayers, self.savedRemote = coalition.getPlayers, veafRemote
  coalition.getPlayers = function(side)
    if side ~= coalition.side.BLUE then
      return {}
    end
    return {
      {
        getName = function()
          return "Stennis Hornet-1"
        end,
        getGroup = function()
          return {
            getID = function()
              return 12
            end,
          }
        end,
      },
    }
  end
  veafRemote = {
    getRemoteUserFromUnit = function(unitName)
      return unitName == "Stennis Hornet-1" and { level = 99 } or nil
    end,
  }
end

function TestVeafRadioSecuredCommands:test_a_listed_pilot_runs_a_secured_command_through_the_real_lookup()
  self:_realLookup()
  self:_run(12, veafSecurity.LEVEL_SENIOR_PILOT)
  luaunit.assertTrue(self.called)
end

function TestVeafRadioSecuredCommands:test_a_group_with_no_human_is_refused_through_the_real_lookup()
  self:_realLookup()
  self:_run(14, veafSecurity.LEVEL_KNOWN_PILOT)
  luaunit.assertFalse(self.called)
end

function TestVeafRadioSecuredCommands:test_an_unlisted_pilot_reads_as_level_zero_not_minus_one()
  -- the hook sends -1 for a player absent from veaf-pilots.txt; -1 is a convention, not a level to show
  local savedT = veaf.t
  local shown
  veaf.t = function(key, ...)
    if key == "radio.level_required" then
      shown = { ... }
    end
    return key
  end
  self.groupLevels[7] = -1
  self:_run(7, veafSecurity.LEVEL_SENIOR_PILOT)
  veaf.t = savedT
  luaunit.assertEquals(shown, { veafSecurity.LEVEL_SENIOR_PILOT, 0 })
end

function TestVeafRadioSecuredCommands:test_a_command_posted_without_a_group_no_longer_talks_of_authentication()
  dcs_mocks.reset()
  self:_run(nil, veafSecurity.LEVEL_SENIOR_PILOT)
  luaunit.assertEquals(dcs_mocks.messages[1].text, veaf.t("radio.no_group"))
end

function TestVeafRadioSecuredCommands:test_a_refusal_is_shown_to_the_group_that_clicked_only()
  dcs_mocks.reset()
  self.groupLevels[7] = 0
  self:_run(7, veafSecurity.LEVEL_SENIOR_PILOT)
  luaunit.assertEquals(dcs_mocks.messages[1].fn, "outTextForGroup")
  luaunit.assertEquals(dcs_mocks.messages[1].target, 7)
end

-------------------------------------------------------------------------------------------------
-- SECREV-2 / VMR-093 — the SRS position was truncated to whole degrees
--
-- coord.LOtoLL returns degrees as floating point, and the -L/-O options were built with %d.
-- Measured in Lua 5.1, string.format("%d", 41.567) does not raise — it yields "41", truncating
-- toward zero. One degree of latitude is ~111 km, so a positional transmission landed tens of
-- kilometres from the marker, which is the whole point of passing eventPos.
-------------------------------------------------------------------------------------------------

TestSecrev2SrsPosition = {}

function TestSecrev2SrsPosition:setUp()
  self.savedExecute = os.execute
  self.savedLOtoLL = coord.LOtoLL
  self.commands = {}
  os.execute = function(command)
    self.commands[#self.commands + 1] = command
    return 0
  end
  STTS = { DIRECTORY = "C:\\SRS", EXECUTABLE = "DCS-SR-ExternalAudio.exe", SRS_PORT = 5002 }
  coord.LOtoLL = function(_)
    return 41.567891, -73.123456, 1234.5
  end
end

function TestSecrev2SrsPosition:tearDown()
  os.execute = self.savedExecute
  coord.LOtoLL = self.savedLOtoLL
  STTS = nil
end

function TestSecrev2SrsPosition:_transmitWithPosition()
  veafRadio.transmitMessage("inbound", "251", "AM", "SRS", 1, { x = 0, y = 0, z = 0 }, true)
  luaunit.assertEquals(#self.commands, 1)
  return self.commands[1]
end

function TestSecrev2SrsPosition:test_latitude_keeps_its_fraction()
  luaunit.assertStrContains(self:_transmitWithPosition(), "-L 41.567891")
end

function TestSecrev2SrsPosition:test_a_negative_longitude_keeps_its_fraction()
  -- Truncation is toward zero, so the western hemisphere was wrong in the other direction.
  luaunit.assertStrContains(self:_transmitWithPosition(), "-O -73.123456")
end

function TestSecrev2SrsPosition:test_altitude_stays_a_whole_number()
  -- Metres: a fraction of one buys nothing, and SRS reads it as a level.
  luaunit.assertStrContains(self:_transmitWithPosition(), "-A 1234")
end

function TestSecrev2SrsPosition:test_no_position_means_no_position_options()
  -- The control: an eventPos-less transmission must not grow an empty -L.
  veafRadio.transmitMessage("inbound", "251", "AM", "SRS", 1, nil, true)
  luaunit.assertEquals(#self.commands, 1)
  luaunit.assertNil(string.find(self.commands[1], "-L", 1, true))
end

-- ---------------------------------------------------------------------------
-- TestVeafRadioFirstLevelCapitals — every entry directly under the VEAF root is
-- shown in capitals (CHORE-SMALL-POLISH ticket 03), applied once at render time
-- so a module registered later follows the rule and the logical titles modules
-- compare against are left as they wrote them.
-- ---------------------------------------------------------------------------

TestVeafRadioFirstLevelCapitals = {}

-- The catalog keys of every first-level entry, enumerated from the code on 2026-09-29:
-- each `veafRadio.addMenu(...)`, and each `addSubMenu` / `addCommandToSubmenu` whose
-- parent is absent or nil.
local FIRST_LEVEL_KEYS = {
  "menu.assets.root",
  "menu.carrier.root",
  "menu.casmission.root",
  "menu.combatmission.root",
  "menu.combatzone.root",
  "menu.ctld.root",
  "menu.missileguardian.root",
  "menu.move.root",
  "menu.namedpoints.root",
  "menu.skynet.root",
  "menu.spawn.root",
  "menu.transportmission.root",
  "menu.weather.root",
  "assist.menu.root",
}
local FIRST_LEVEL_COMMAND_KEYS = { "assist.menu.confirm", "assist.menu.skip" }

local function contains(list, value)
  for _, item in ipairs(list) do
    if item == value then
      return true
    end
  end
  return false
end

function TestVeafRadioFirstLevelCapitals:setUp()
  self._origAddSubMenu = missionCommands.addSubMenu
  self._origAddCommand = missionCommands.addCommand
  self._origCatalog = veaf.i18nCatalog
  self._origLanguage = veaf.config.language
  dofile(src .. "/veafI18n.lua")
  self.subMenus = {}
  self.commands = {}
  local this = self
  missionCommands.addSubMenu = function(title, parent)
    local m = { title = title, parent = parent }
    table.insert(this.subMenus, m)
    return m
  end
  missionCommands.addCommand = function(title, parent)
    local c = { title = title, parent = parent }
    table.insert(this.commands, c)
    return c
  end
end

function TestVeafRadioFirstLevelCapitals:tearDown()
  missionCommands.addSubMenu = self._origAddSubMenu
  missionCommands.addCommand = self._origAddCommand
  veaf.i18nCatalog = self._origCatalog
  veaf.config.language = self._origLanguage
end

-- Render a fresh tree holding the real first-level entries, then one a module
-- registers afterwards in lower case, and return the root node.
function TestVeafRadioFirstLevelCapitals:_render()
  local root = { title = veaf.t("menu.radio.root"), subMenus = {}, commands = {} }
  local builder = veafRadio.RadioMenuBuilder:new(root)
  for _, key in ipairs(FIRST_LEVEL_KEYS) do
    local menu = builder:addMenu(veaf.t(key))
    builder:addCommand("second level stays as written", menu, function() end)
  end
  for _, key in ipairs(FIRST_LEVEL_COMMAND_KEYS) do
    builder:addCommand(veaf.t(key), nil, function() end)
  end
  builder:addMenu("Late module, déjà là")
  builder:build()
  return root
end

-- Labels of the root's children. Past MENU_PAGE_SIZE entries the root spills into
-- "Next page" submenus (ADR 0013): what sits on those pages is first level too.
function TestVeafRadioFirstLevelCapitals:_firstLevelLabels(root)
  local rootPages = { [root.dcsRadioMenu] = true }
  local nextPage = veaf.t("radio.next_page")
  local labels = {}
  for _, m in ipairs(self.subMenus) do
    if rootPages[m.parent] then
      if m.title == nextPage then
        rootPages[m] = true
      else
        table.insert(labels, m.title)
      end
    end
  end
  for _, c in ipairs(self.commands) do
    if rootPages[c.parent] then
      table.insert(labels, c.title)
    end
  end
  return labels
end

function TestVeafRadioFirstLevelCapitals:_assertAllCapitals(language)
  veaf.config.language = language
  local root = self:_render()
  local labels = self:_firstLevelLabels(root)
  luaunit.assertEquals(#labels, #FIRST_LEVEL_KEYS + #FIRST_LEVEL_COMMAND_KEYS + 1)
  for _, label in ipairs(labels) do
    luaunit.assertEquals(label, veafRadio.toUpperCase(label))
  end
  return labels, root
end

function TestVeafRadioFirstLevelCapitals:test_every_first_level_entry_is_in_capitals_in_french()
  local labels = self:_assertAllCapitals("fr")
  luaunit.assertTrue(contains(labels, "ASSISTANCE : VALIDER L'ÉTAPE"))
  luaunit.assertTrue(contains(labels, "LATE MODULE, DÉJÀ LÀ"))
end

function TestVeafRadioFirstLevelCapitals:test_every_first_level_entry_is_in_capitals_in_english()
  local labels = self:_assertAllCapitals("en")
  luaunit.assertTrue(contains(labels, "ASSISTANCE"))
  luaunit.assertTrue(contains(labels, "ASSISTANCE: SKIP THE STEP"))
end

function TestVeafRadioFirstLevelCapitals:test_deeper_levels_and_logical_titles_are_untouched()
  veaf.config.language = "fr"
  local root = self:_render()
  local deeper = 0
  for _, c in ipairs(self.commands) do
    if c.parent ~= root.dcsRadioMenu then
      luaunit.assertEquals(c.title, "second level stays as written")
      deeper = deeper + 1
    end
  end
  luaunit.assertEquals(deeper, #FIRST_LEVEL_KEYS)
  -- Modules find their menus again by the title they gave (delSubmenu, delCommand).
  local titles = {}
  for _, menu in ipairs(root.subMenus) do
    table.insert(titles, menu.title)
  end
  luaunit.assertTrue(contains(titles, "Late module, déjà là"))
  luaunit.assertTrue(contains(titles, "Assistance"))
end

function TestVeafRadioFirstLevelCapitals:test_a_first_level_menu_refreshed_alone_keeps_its_capitals()
  local root = { title = "VEAF", subMenus = {}, commands = {}, dcsRadioMenu = { title = "VEAF" } }
  local builder = veafRadio.RadioMenuBuilder:new(root)
  local menu = builder:addMenu("Assistance")
  builder:_buildSubtree(root, menu)
  luaunit.assertEquals(self.subMenus[1].title, "ASSISTANCE")
end

function TestVeafRadioFirstLevelCapitals:test_to_upper_case_handles_accented_letters()
  luaunit.assertEquals(veafRadio.toUpperCase("météo à l'aérodrome"), "MÉTÉO À L'AÉRODROME")
  luaunit.assertEquals(veafRadio.toUpperCase("çà où ñ œuvre"), "ÇÀ OÙ Ñ ŒUVRE")
  -- ÷ shares the byte range of the lower-case letters but has no capital.
  luaunit.assertEquals(veafRadio.toUpperCase("a÷b"), "A÷B")
  luaunit.assertEquals(veafRadio.toUpperCase("DÉJÀ"), "DÉJÀ")
end

-------------------------------------------------------------------------------------------------
-- FEAT-RADIO-MENU-ORDER — the root menus in the order pilots use them
--
-- Sorted by label, "ZONES DE COMBAT" came last in French and could land on page 2 of an Open
-- Training. Each root menu now carries a fixed rank, the same in every language.
-------------------------------------------------------------------------------------------------
TestVeafRadioRootOrder = {}

-- The order decided with David on 2026-11-10 (PRD D2), then the entries no rank lists, then CAS.
local RANKED_ROOT_KEYS = {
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

function TestVeafRadioRootOrder:setUp()
  self._origAddSubMenu = missionCommands.addSubMenu
  self._origAddCommand = missionCommands.addCommand
  self._origCatalog = veaf.i18nCatalog
  self._origLanguage = veaf.config.language
  dofile(src .. "/veafI18n.lua")
  self.rendered = {}
  local this = self
  missionCommands.addSubMenu = function(title, parent)
    local m = { title = title, parent = parent }
    table.insert(this.rendered, m)
    return m
  end
  missionCommands.addCommand = function(title, parent)
    local c = { title = title, parent = parent }
    table.insert(this.rendered, c)
    return c
  end
end

function TestVeafRadioRootOrder:tearDown()
  missionCommands.addSubMenu = self._origAddSubMenu
  missionCommands.addCommand = self._origAddCommand
  veaf.i18nCatalog = self._origCatalog
  veaf.config.language = self._origLanguage
end

-- Every root entry an Open Training or a campaign can hold, added in a shuffled order, the way the
-- modules really add them (assist's two top-level commands with their own sortKey); returns the
-- root's labels in render order, across its pages.
function TestVeafRadioRootOrder:_renderRoot(language)
  veaf.config.language = language
  local root = { title = veaf.t("menu.radio.root"), subMenus = {}, commands = {} }
  local builder = veafRadio.RadioMenuBuilder:new(root)
  builder:addRootMenu("menu.casmission.root")
  builder:addMenu(veaf.t("menu.ctld.root"))
  for i = #RANKED_ROOT_KEYS, 1, -1 do
    builder:addRootMenu(RANKED_ROOT_KEYS[i])
  end
  builder:addMenu(veaf.t("assist.menu.root"))
  builder:addCommand(veaf.t("assist.menu.skip"), nil, function() end).sortKey = "Assistance 2"
  builder:addCommand(veaf.t("assist.menu.confirm"), nil, function() end).sortKey = "Assistance 1"
  builder:build()
  local pages = { [root.dcsRadioMenu] = true }
  local nextPage = veaf.t("radio.next_page")
  local labels = {}
  for _, entry in ipairs(self.rendered) do
    if pages[entry.parent] then
      if entry.title == nextPage then
        pages[entry] = true
      else
        table.insert(labels, entry.title)
      end
    end
  end
  return labels
end

local function expectedRootLabels()
  local labels = {}
  for _, key in ipairs(RANKED_ROOT_KEYS) do
    table.insert(labels, veafRadio.toUpperCase(veaf.t(key)))
  end
  for _, key in ipairs({ "assist.menu.root", "assist.menu.confirm", "assist.menu.skip", "menu.ctld.root" }) do
    table.insert(labels, veafRadio.toUpperCase(veaf.t(key)))
  end
  table.insert(labels, veafRadio.toUpperCase(veaf.t("menu.casmission.root")))
  return labels
end

function TestVeafRadioRootOrder:test_the_root_follows_the_fixed_order_in_french()
  local labels = self:_renderRoot("fr")
  luaunit.assertEquals(labels, expectedRootLabels())
  luaunit.assertEquals(labels[2], "ZONES DE COMBAT")
end

function TestVeafRadioRootOrder:test_the_root_follows_the_same_order_in_english()
  local labels = self:_renderRoot("en")
  luaunit.assertEquals(labels, expectedRootLabels())
  luaunit.assertEquals(labels[2], "COMBAT ZONES")
end

function TestVeafRadioRootOrder:test_combat_zones_weather_and_assets_are_on_the_first_page()
  veaf.config.language = "fr"
  local root = { title = veaf.t("menu.radio.root"), subMenus = {}, commands = {} }
  local builder = veafRadio.RadioMenuBuilder:new(root)
  builder:addMenu(veaf.t("menu.ctld.root"))
  builder:addMenu(veaf.t("assist.menu.root"))
  builder:addRootMenu("menu.casmission.root")
  for i = #RANKED_ROOT_KEYS, 2, -1 do -- an Open Training: no campaign
    builder:addRootMenu(RANKED_ROOT_KEYS[i])
  end
  builder:build()
  local onFirstPage = {}
  for _, entry in ipairs(self.rendered) do
    if entry.parent == root.dcsRadioMenu then
      onFirstPage[entry.title] = true
    end
  end
  luaunit.assertTrue(onFirstPage["ZONES DE COMBAT"])
  luaunit.assertTrue(onFirstPage["MÉTÉO ET ATC"])
  luaunit.assertTrue(onFirstPage["MOYENS"])
  luaunit.assertNil(onFirstPage["MISSION CAS"])
end

function TestVeafRadioRootOrder:test_an_unlisted_root_entry_sorts_after_the_ranked_ones_and_before_cas()
  veaf.config.language = "fr"
  local root = { title = "VEAF", subMenus = {}, commands = {} }
  local builder = veafRadio.RadioMenuBuilder:new(root)
  builder:addRootMenu("menu.casmission.root")
  builder:addCommand("A command straight under VEAF", nil, function() end)
  builder:addMenu("AAA unlisted module")
  builder:addRootMenu("menu.opposition.root")
  builder:addRootMenu("menu.combatzone.root")
  builder:build()
  local labels = {}
  for _, entry in ipairs(self.rendered) do
    if entry.parent == root.dcsRadioMenu then
      table.insert(labels, entry.title)
    end
  end
  luaunit.assertEquals(labels, {
    "ZONES DE COMBAT",
    "OPPOSITION",
    "A COMMAND STRAIGHT UNDER VEAF",
    "AAA UNLISTED MODULE",
    "MISSION CAS",
  })
end

function TestVeafRadioRootOrder:test_sub_menus_still_sort_alphabetically()
  local root = { title = "VEAF", subMenus = {}, commands = {} }
  local builder = veafRadio.RadioMenuBuilder:new(root)
  local zones = builder:addRootMenu("menu.combatzone.root")
  builder:addMenu("Zulu", zones).rootRank = 1
  builder:addMenu("Alpha", zones)
  builder:build()
  luaunit.assertEquals(zones.subMenus[1].title, "Alpha")
  luaunit.assertEquals(zones.subMenus[2].title, "Zulu")
end

function TestVeafRadioRootOrder:test_the_ranks_are_the_same_whatever_the_language()
  luaunit.assertEquals(veafRadio.rootRank("menu.campaign.root"), 1)
  luaunit.assertEquals(veafRadio.rootRank("menu.combatzone.root"), 2)
  luaunit.assertEquals(veafRadio.rootRank("menu.opposition.root"), 13)
  luaunit.assertTrue(veafRadio.rootRank("menu.casmission.root") > veafRadio.ROOT_RANK_UNLISTED)
  luaunit.assertNil(veafRadio.rootRank("menu.ctld.root"))
end

-- The wiring: a module that kept calling addSubMenu for its root menu would get no rank and sort
-- among the unlisted entries, with nothing else to say so.
function TestVeafRadioRootOrder:test_every_ranked_module_adds_its_root_menu_with_its_key()
  local moduleOf = {
    ["menu.campaign.root"] = "veafCampaign.lua",
    ["menu.combatzone.root"] = "veafCombatZone.lua",
    ["menu.weather.root"] = "veafWeather.lua",
    ["menu.assets.root"] = "veafAssets.lua",
    ["menu.combatmission.root"] = "veafCombatMission.lua",
    ["menu.carrier.root"] = "veafCarrierOperations.lua",
    ["menu.transportmission.root"] = "veafTransportMission.lua",
    ["menu.spawn.root"] = "veafSpawnCore.lua",
    ["menu.skynet.root"] = "veafSkynetIadsHelper.lua",
    ["menu.move.root"] = "veafMove.lua",
    ["menu.namedpoints.root"] = "veafNamedPoints.lua",
    ["menu.missileguardian.root"] = "veafMissileGuardian.lua",
    ["menu.opposition.root"] = "veafOpposition.lua",
    ["menu.casmission.root"] = "veafCasMission.lua",
  }
  local keys = { veafRadio.ROOT_MENU_LAST }
  for _, key in ipairs(veafRadio.ROOT_MENU_ORDER) do
    table.insert(keys, key)
  end
  for _, key in ipairs(keys) do
    local file = assert(io.open(src .. "/" .. moduleOf[key], "r"))
    local text = file:read("*a")
    file:close()
    local byName = text:match('([%w_]+%.RadioMenuName) = "' .. key:gsub("%.", "%%.") .. '"')
    local literal = text:find('addRootMenu("' .. key .. '"', 1, true)
    -- a module whose name a mission can change passes its key as the rank too, or the renamed menu loses its place
    local named = byName and text:match("addRootMenu%(" .. byName:gsub("%.", "%%.") .. ', [%w_]+, "([%w%.]+)"%)') == key
    luaunit.assertTrue(literal ~= nil or named == true, key .. " is not added through addRootMenu in " .. moduleOf[key])
  end
end

-- The Open Training Germany, 2027-01-01: `radio_menu_name: "Zones de combat"` left the menu unranked, sorted
-- at Z and pushed to page 2.
function TestVeafRadioRootOrder:test_a_renamed_root_menu_keeps_its_place()
  veaf.config.language = "fr"
  local root = { title = "VEAF", subMenus = {}, commands = {} }
  local builder = veafRadio.RadioMenuBuilder:new(root)
  builder:addRootMenu("menu.weather.root", nil, "menu.weather.root")
  builder:addMenu("AAA unlisted module")
  builder:addRootMenu("Zones de combat", nil, "menu.combatzone.root")
  builder:build()
  local labels = {}
  for _, entry in ipairs(self.rendered) do
    if entry.parent == root.dcsRadioMenu then
      table.insert(labels, entry.title)
    end
  end
  luaunit.assertEquals(labels, { "ZONES DE COMBAT", "MÉTÉO ET ATC", "AAA UNLISTED MODULE" })
end

function TestVeafRadioRootOrder:test_add_root_menu_registers_under_the_mission_root()
  veaf.config.language = "fr"
  local menu = veafRadio.addRootMenu("menu.weather.root")
  luaunit.assertEquals(menu.title, "MÉTÉO ET ATC")
  luaunit.assertEquals(menu.rootRank, 3)
  local registered = false
  for _, subMenu in ipairs(veafRadio.radioMenu.subMenus) do
    registered = registered or subMenu == menu
  end
  veafRadio.delSubmenu(menu)
  luaunit.assertTrue(registered)
end

-------------------------------------------------------------------------------------------------
-- FIX-RADIO-NEXT-PAGE-IN-F10 — "Next page" is the last entry of a page, whatever is added and when
-------------------------------------------------------------------------------------------------
-- The F10 menu is modelled as DCS shows it: one tree for the whole server, each entry seen by everyone, a
-- coalition or a group, and the entries of a menu listed in the order they were created. An entry created
-- under a page after its "Next page" link shows below it (Campagne server, 2026-11-22).

TestVeafRadioNextPageLast = {}

local NEXT_PAGE_API = {
  "addSubMenu",
  "addSubMenuForCoalition",
  "addSubMenuForGroup",
  "addCommand",
  "addCommandForCoalition",
  "addCommandForGroup",
  "removeItem",
  "removeItemForCoalition",
  "removeItemForGroup",
}

function TestVeafRadioNextPageLast:setUp()
  self._orig = { humanGroups = veafRadio.humanGroups, humanUnits = veafRadio.humanUnits }
  for _, name in ipairs(NEXT_PAGE_API) do
    self._orig[name] = missionCommands[name]
  end
  local top = { children = {} }
  self.top = top
  local function add(audience, label, parent)
    local entry = { label = label, audience = audience, children = {}, parent = parent or top }
    table.insert(entry.parent.children, entry)
    return entry
  end
  local function remove(entry)
    if not entry then
      return
    end
    for i, child in ipairs(entry.parent.children) do
      if child == entry then
        table.remove(entry.parent.children, i)
        return
      end
    end
  end
  missionCommands.addSubMenu = function(label, parent)
    return add("A", label, parent)
  end
  missionCommands.addSubMenuForCoalition = function(side, label, parent)
    return add("C" .. side, label, parent)
  end
  missionCommands.addSubMenuForGroup = function(groupId, label, parent)
    return add("G" .. groupId, label, parent)
  end
  missionCommands.addCommand = function(label, parent)
    return add("A", label, parent)
  end
  missionCommands.addCommandForCoalition = function(side, label, parent)
    return add("C" .. side, label, parent)
  end
  missionCommands.addCommandForGroup = function(groupId, label, parent)
    if groupId == veafRadio.PARKING_GROUP_ID then
      return {}
    end
    return add("G" .. groupId, label, parent)
  end
  missionCommands.removeItem = function(entry)
    remove(entry)
  end
  missionCommands.removeItemForCoalition = function(_, entry)
    remove(entry)
  end
  missionCommands.removeItemForGroup = function(_, entry)
    remove(entry)
  end
  veafRadio.humanGroups = {}
  veafRadio.humanUnits = {}
  self.root = { title = "Root", subMenus = {}, commands = {} }
  self.builder = veafRadio.RadioMenuBuilder:new(self.root)
end

function TestVeafRadioNextPageLast:tearDown()
  for name, value in pairs(self._orig) do
    if name == "humanGroups" or name == "humanUnits" then
      veafRadio[name] = value
    else
      missionCommands[name] = value
    end
  end
end

function TestVeafRadioNextPageLast:_addHumanGroup(groupId, unitName)
  veafRadio.humanGroups[groupId] =
    { coalition = coalition.side.BLUE, callsigns = { unitName }, units = { [unitName] = { name = unitName } } }
  veafRadio.humanUnits[unitName] = { name = unitName, spawned = true }
  dcs_mocks.addUnit(unitName)
end

--- The labels a pilot of `groupId` reads in the menu at `path` (a list of labels from the top), in DCS order.
function TestVeafRadioNextPageLast:_view(groupId, path)
  local function sees(entry)
    return entry.audience == "A" or entry.audience == "C" .. coalition.side.BLUE or entry.audience == "G" .. groupId
  end
  local menu = self.top
  for _, label in ipairs(path) do
    local found
    for _, child in ipairs(menu.children) do
      if sees(child) and child.label == label then
        found = child
      end
    end
    luaunit.assertNotNil(found, "no menu " .. label)
    menu = found
  end
  local labels = {}
  for _, child in ipairs(menu.children) do
    if sees(child) then
      table.insert(labels, child.label)
    end
  end
  return labels
end

--- Every page of the menu at `path`, as `_view` reads them: "Next page" must be the last entry of each.
function TestVeafRadioNextPageLast:_assertNextPageLast(groupId, path)
  local nextPage = veaf.t("radio.next_page")
  path = { unpack(path) }
  while true do
    local labels = self:_view(groupId, path)
    for i, label in ipairs(labels) do
      if label == nextPage then
        luaunit.assertEquals(
          i,
          #labels,
          "an entry after Next page under " .. table.concat(path, " > ") .. ": " .. table.concat(labels, ", ")
        )
      end
    end
    if labels[#labels] ~= nextPage then
      return
    end
    table.insert(path, nextPage)
  end
end

--- The DCS entry of the shop menu.
function TestVeafRadioNextPageLast:_shopMenu()
  return self.top.children[1].children[1]
end

--- A shop: a page and a half of entries for everyone, and one for the caller's own group.
function TestVeafRadioNextPageLast:_shop()
  local menu = self.builder:addMenu("Shop", nil, coalition.side.BLUE)
  for i = 1, veafRadio.MENU_PAGE_SIZE + 3 do
    self.builder:addCommand(string.format("item%02d", i), menu, function() end)
  end
  self.builder:addCommand("Escort", menu, function() end, nil, veafRadio.USAGE_ForGroup)
  return menu
end

function TestVeafRadioNextPageLast:test_a_group_entry_added_when_its_pilot_joins_stays_above_next_page()
  self:_shop()
  self.builder:rebuild()
  self:_addHumanGroup(1, "Pilot1")
  self.builder:rebuild()
  luaunit.assertStrContains(table.concat(self:_view(1, { "Root", "SHOP" }), ","), "Escort", "on page 1")
  self:_assertNextPageLast(1, { "Root", "SHOP" })
end

function TestVeafRadioNextPageLast:test_a_second_pilot_joining_leaves_next_page_last_for_both()
  self:_shop()
  self:_addHumanGroup(1, "Pilot1")
  self.builder:rebuild()
  self:_addHumanGroup(2, "Pilot2")
  self.builder:rebuild()
  self:_assertNextPageLast(1, { "Root", "SHOP" })
  self:_assertNextPageLast(2, { "Root", "SHOP" })
end

function TestVeafRadioNextPageLast:test_an_entry_recreated_with_new_parameters_stays_above_next_page()
  local menu = self.builder:addMenu("Zones", nil)
  for i = 1, veafRadio.MENU_PAGE_SIZE + 3 do
    self.builder:addCommand(string.format("cmd%02d", i), menu, function() end, { i })
  end
  self.builder:rebuild()
  menu.commands[1].parameters = { "changed" }
  self.builder:rebuild()
  self:_assertNextPageLast(1, { "Root", "ZONES" })
end

function TestVeafRadioNextPageLast:test_a_page_with_nothing_new_keeps_its_next_page_and_what_follows()
  self:_shop()
  self:_addHumanGroup(1, "Pilot1")
  self.builder:rebuild()
  local before = self:_view(1, { "Root", "SHOP", veaf.t("radio.next_page") })
  local link = self:_shopMenu().children[#self:_shopMenu().children]
  self.builder:rebuild()
  luaunit.assertIs(self:_shopMenu().children[#self:_shopMenu().children], link, "the same DCS entry")
  luaunit.assertEquals(self:_view(1, { "Root", "SHOP", veaf.t("radio.next_page") }), before)
end

-- ---------------------------------------------------------------------------
-- TestVeafRadioViaDcsServerBot (FEAT-SRS-GATEWAY-BRIDGE)
--
-- When DCSServerBot runs the server, the message goes to its `srsgateway` plugin through
-- dcsbot.sendBotTable, in the fields of the gateway contract, and DCS-SR-ExternalAudio.exe is not
-- started. Without the bot, or with veafRadio.SRS_VIA_DCSSERVERBOT = false, the exe path is unchanged.
-- ---------------------------------------------------------------------------
TestVeafRadioViaDcsServerBot = {}

function TestVeafRadioViaDcsServerBot:setUp()
  self.savedExecute = os.execute
  self.savedLOtoLL = coord.LOtoLL
  self.savedDcsbot = dcsbot
  self.savedSetting = veafRadio.SRS_VIA_DCSSERVERBOT
  self.commands = {}
  self.sent = {}
  os.execute = function(command)
    self.commands[#self.commands + 1] = command
    return 0
  end
  STTS = { DIRECTORY = "C:\\SRS", EXECUTABLE = "DCS-SR-ExternalAudio.exe", SRS_PORT = 5002 }
  dcsbot = {
    sendBotTable = function(msg, channel)
      self.sent[#self.sent + 1] = { msg = msg, channel = channel }
    end,
  }
  coord.LOtoLL = function(_)
    return 41.93, 41.86, 18
  end
end

function TestVeafRadioViaDcsServerBot:tearDown()
  os.execute = self.savedExecute
  coord.LOtoLL = self.savedLOtoLL
  dcsbot = self.savedDcsbot
  veafRadio.SRS_VIA_DCSSERVERBOT = self.savedSetting
  STTS = nil
end

function TestVeafRadioViaDcsServerBot:test_a_message_goes_to_the_bot_not_to_the_exe()
  veafRadio.transmitMessage(
    "Kobuleti information Alpha",
    "251.0,124.0",
    "AM,FM",
    "ATIS Kobuleti",
    2,
    { x = 1, y = 0, z = 2 },
    true,
    "fr_FR-siwis"
  )

  luaunit.assertEquals(#self.commands, 0)
  luaunit.assertEquals(#self.sent, 1)
  luaunit.assertEquals(self.sent[1].msg, {
    command = "srsSay",
    text = "Kobuleti information Alpha",
    frequencies = "251.0,124.0",
    modulations = "AM,FM",
    coalition = 2,
    name = "ATIS Kobuleti",
    voice = "fr_FR-siwis",
    lat = 41.93,
    lon = 41.86,
    alt = 18,
  })
end

function TestVeafRadioViaDcsServerBot:test_a_sound_file_goes_to_the_bot_without_voice()
  veafRadio.playToRadio("sounds/beacon.ogg", 30, "FM", "Beacon", 1, nil, true)

  luaunit.assertEquals(#self.commands, 0)
  luaunit.assertEquals(self.sent[1].msg, {
    command = "srsPlay",
    file = "sounds/beacon.ogg",
    frequencies = "30",
    modulations = "FM",
    coalition = 1,
    name = "Beacon",
  })
end

--- No position, no coalition, no voice: the fields are left out and the plugin's defaults apply.
function TestVeafRadioViaDcsServerBot:test_optional_fields_are_left_out()
  veafRadio.transmitMessage("hello", "251", nil, nil, nil, nil, true)

  luaunit.assertEquals(self.sent[1].msg, { command = "srsSay", text = "hello", frequencies = "251" })
end

--- The marker text is not cleaned for a shell any more: there is none on this path.
function TestVeafRadioViaDcsServerBot:test_the_text_is_sent_as_written()
  veafRadio.transmitMessage('Fox "two" & out', "251", "AM", "SRS", 2, nil, true)

  luaunit.assertEquals(self.sent[1].msg.text, 'Fox "two" & out')
end

--- Unlike the exe, the bot does not need STTS: a server without SRS_* keys still speaks.
function TestVeafRadioViaDcsServerBot:test_the_bot_path_needs_no_stts_configuration()
  STTS = nil
  veafRadio.transmitMessage("hello", "251", "AM", "SRS", 2, nil, true)

  luaunit.assertEquals(#self.sent, 1)
end

function TestVeafRadioViaDcsServerBot:test_without_the_bot_the_exe_is_started_as_before()
  dcsbot = nil
  veafRadio.transmitMessage("hello", "251", "AM", "SRS", 2, nil, true)

  luaunit.assertEquals(#self.sent, 0)
  luaunit.assertEquals(#self.commands, 1)
  luaunit.assertStrContains(self.commands[1], '-t "hello" -f 251 -m AM -c 2 -p 5002 -n "SRS"')
end

function TestVeafRadioViaDcsServerBot:test_a_bot_without_sendBotTable_is_no_bot()
  dcsbot = {}
  veafRadio.transmitMessage("hello", "251", "AM", "SRS", 2, nil, true)

  luaunit.assertEquals(#self.commands, 1)
end

function TestVeafRadioViaDcsServerBot:test_the_setting_forces_the_exe()
  veafRadio.SRS_VIA_DCSSERVERBOT = false
  veafRadio.transmitMessage("hello", "251", "AM", "SRS", 2, nil, true)

  luaunit.assertEquals(#self.sent, 0)
  luaunit.assertEquals(#self.commands, 1)
end

--- The voice is a gateway voice name: the exe has other voices, and its command line does not change.
function TestVeafRadioViaDcsServerBot:test_the_exe_command_line_ignores_the_voice()
  dcsbot = nil
  veafRadio.transmitMessage("hello", "251", "AM", "SRS", 2, nil, true, "fr_FR-siwis")

  luaunit.assertNil(string.find(self.commands[1], "siwis", 1, true))
end

function TestVeafRadioViaDcsServerBot:test_no_message_and_no_file_sends_nothing()
  veafRadio._transmitViaSRS(nil, nil, "251", "AM", "SRS", nil, nil)

  luaunit.assertEquals(#self.sent, 0)
  luaunit.assertEquals(#self.commands, 0)
end

os.exit(luaunit.LuaUnit.run())
