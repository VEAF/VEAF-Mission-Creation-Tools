"""What convert-v5 dropped or changed on The Channel Open Training (FIX-CONVERT-V5-CHANNEL).

Each snippet is the one of that mission's v5 sources. The rule every test checks: an element of the v5
mission is converted, or the report names it.
"""

from __future__ import annotations

from pathlib import Path
from unittest import mock

import pytest
import yaml
from mission_builder.config_migrator import ConfigMigrator
from mission_builder.mission_promoter import PromotionResult
from mission_builder.v5_converter import ConversionReport, V5Converter, icao_from_build_script
from mission_builder.v5_pipeline_converters import _projection_unusable, convert_presets
from presets_injector.presets_manager import Channel, PresetDefinition, PresetsManager, RadioDefinition

QRA_CHAINS = """
veafQraManager.initialize()
VeafQRA.ToggleAllSilence(false) --this will set all QRA messages ON if the argument is "true"
if veaf then
\tVeafQRA:new()
    :setName("QRA_Saint_Omer")
    :setCoalition(coalition.side.RED)
    :addEnnemyCoalition(coalition.side.BLUE)
    :setTriggerZone("QRA_Saint_Omer")
\t:setRandomGroupsToDeployByEnemyQuantity(1, { "Omer_Bf109", "Omer_Fw190A8", "Omer_Fw190D9" }, 1) -- 1 human
\t:setRandomGroupsToDeployByEnemyQuantity(3, { "Omer_Bf109", "Omer_Fw190A8", "Omer_Fw190D9" }, 2) -- 1 human
    --:setReactOnHelicopters() -- reacts when helicopters enter the zone
    :setDelayBeforeRearming(600) -- 15 seconds before the QRA is rearmed
\t:setDelayBeforeActivating(60) -- 15 seconds before the QRA is activated
\t--:setNoNeedToLeaveZoneBeforeRearming()
    :start()

\tVeafQRA:new()
    :setName("QRA_Etaples")
    :setCoalition(coalition.side.RED)
    :addEnnemyCoalition(coalition.side.BLUE)
    :setTriggerZone("QRA_Etaples")
    :addGroup("Etaples_Bf109")
    :start()
end
"""

COMBAT_MISSION = """
if veafCombatMission then
    veafCombatMission.AddMission(
        VeafCombatMission:new()
        :setSecured(true)
        :setRadioMenuEnabled(true)
        :setName("Escort-B17-raid-Etaples")
        :setFriendlyName("Escort B17 on a raid to Etaples")
        :setBriefing([[
We will escorting a raid of B17 on a factory of Etaples.
Make sure that any B17 isn't intercepted :( by the Luftwaffe !
]]
)
        :addElement(
            VeafCombatMissionElement:new()
            :setName("B17")
            :setGroups({
                "B17_raid_Etaples_Leader",
                "B17_raid_Etaples_Droite" })
        )
        :initialize()
    )
    veafCombatMission.initialize()
end
"""

WW2_BY_THEATRE = """
local theatre = string.lower(env.mission.theatre)
veaf.config.ww2 = false
if theatre == "thechannel" then
    veaf.config.ww2 = true
elseif theatre == "normandy" then
    veaf.config.ww2 = true
end
"""

V5_SCRIPTS = (
    "mist.lua",
    "DCS-SimpleTextToSpeech.lua",
    "CTLD.lua",
    "WeatherMark.lua",
    "skynet-iads-compiled.lua",
    "veaf-scripts.lua",
    "missionConfig.lua",
)
BUNDLE = ("mist.lua", "DCS-SimpleTextToSpeech.lua", "CTLD.lua", "CSAR.lua", "skynet-iads-compiled.lua")


def make_v5(
    folder: Path,
    config: str = "-- nothing\n",
    theatre: str = "Caucasus",
    unit_types: tuple[str, ...] = (),
    loaded: tuple[str, ...] = V5_SCRIPTS,
    build_cmd: str | None = None,
) -> Path:
    """Write a small v5 mission folder whose triggers load ``loaded``."""
    (folder / "src" / "scripts").mkdir(parents=True)
    (folder / "src" / "scripts" / "missionConfig.lua").write_text(config, encoding="utf-8")
    mission = folder / "src" / "mission"
    (mission / "l10n" / "DEFAULT").mkdir(parents=True)
    units = "\n".join(f'["type"] = "{u}",' for u in unit_types)
    (mission / "mission").write_text(f'mission = {{\n["theatre"] = "{theatre}",\n{units}\n}}\n', encoding="utf-8")
    entries = "\n".join(f'    ["DictKey_ActionText_{i}"] = "{name}",' for i, name in enumerate(loaded, 10202))
    (mission / "l10n" / "DEFAULT" / "mapResource").write_text(f"mapResource = {{\n{entries}\n}}\n", encoding="utf-8")
    community = folder / "published" / "src" / "scripts" / "community"
    community.mkdir(parents=True)
    for name in BUNDLE:
        (community / name).write_text("-- stub\n", encoding="utf-8")
    if build_cmd is not None:
        (folder / "build.cmd").write_text(build_cmd, encoding="utf-8")
    return folder


def convert(folder: Path) -> tuple[dict, ConversionReport]:
    report = V5Converter().convert(folder, backup=False)
    return yaml.safe_load((folder / "mission.yaml").read_text(encoding="utf-8")), report


def said(report: ConversionReport) -> str:
    return "\n".join(report.warnings + report.actions)


# ── 1. QRA chains ────────────────────────────────────────────────────────────


class TestQraWithoutAssignment:
    def test_both_chains_are_converted(self, tmp_path: Path) -> None:
        data, _ = convert(make_v5(tmp_path, QRA_CHAINS))
        qra = data["modules"]["QRA"]
        assert qra["silence_all"] is False
        groups = ["Omer_Bf109", "Omer_Fw190A8", "Omer_Fw190D9"]
        assert qra["definitions"][0] == {
            "name": "QRA_Saint_Omer",
            "coalition": "RED",
            "enemy_coalitions": ["BLUE"],
            "trigger_zone": "QRA_Saint_Omer",
            "groups_by_enemy_count": [
                {"enemy_count": 1, "groups": groups, "random_pick": 1},
                {"enemy_count": 3, "groups": groups, "random_pick": 2},
            ],
            "delay_before_rearming": 600,
            "delay_before_activating": 60,
        }
        assert [d["name"] for d in qra["definitions"]] == ["QRA_Saint_Omer", "QRA_Etaples"]

    def test_the_lines_around_the_chains_stay_code(self) -> None:
        """The spans were computed before ToggleAllSilence's line grew, so they started 34 characters early."""
        result = ConfigMigrator().migrate(QRA_CHAINS)
        assert "\nif veaf then\n" in result.new_content
        assert [line for line in result.new_content.splitlines() if "VeafQRA:new()" in line and "--" not in line] == []

    def test_a_chain_that_is_never_started_is_declared_unarmed(self) -> None:
        source = (
            'Q1 = VeafQRA:new():setName("A"):setTriggerZone("A")\nVeafQRA:new():setName("B"):addGroup("g"):start()\n'
        )
        definitions = ConfigMigrator().migrate(source).qra_definitions
        assert [(d["name"], d["start"]) for d in definitions] == [("A", False), ("B", True)]
        assert "simple_groups" not in definitions[0]

    def test_a_chain_started_after_the_next_one_is_armed(self) -> None:
        source = (
            'Q1 = VeafQRA:new():setName("A"):setTriggerZone("A")\n'
            'Q2 = VeafQRA:new():setName("B"):setTriggerZone("B")\nQ1:start()\nQ2:start()\n'
        )
        definitions = ConfigMigrator().migrate(source).qra_definitions
        assert [(d["name"], d["start"]) for d in definitions] == [("A", True), ("B", True)]

    def test_an_unreadable_chain_is_reported(self) -> None:
        result = ConfigMigrator().migrate("\nlocal q = VeafQRA:new()\nconfigureMyQra(q)\n")
        assert result.qra_definitions == []
        assert any("VeafQRA" in w and "2" in w for w in result.warnings)

    def test_a_setter_with_no_key_is_reported(self) -> None:
        source = (
            'VeafQRA:new():setName("A"):setTriggerZone("A")'
            ":setOnDeploy(function(q) q:whatever() end):setReactOnHelicopters(false):setDrawZone(true):start()\n"
        )
        result = ConfigMigrator().migrate(source)
        assert "react_on_helicopters" not in result.qra_definitions[0]
        (warning,) = [w for w in result.warnings if "setOnDeploy" in w]
        assert "setDrawZone" in warning
        assert "whatever" not in warning
        assert "setReactOnHelicopters" not in warning

    def test_a_chain_without_a_start_leaves_what_follows_alone(self) -> None:
        """The chain ran up to the next `:start()`, whoever it belonged to."""
        source = (
            'VeafQRA:new():setName("A"):setTriggerZone("Z"):addGroup("g1")\n'
            "veafSkynet.DelayForStartup = 85\n"
            'AirWaveZone:new():setName("AW"):setTriggerZone("AWZ"):addWave("w1"):start()\n'
        )
        result = ConfigMigrator().migrate(source)
        assert [(d["name"], d["start"]) for d in result.qra_definitions] == [("A", False)]
        assert result.module_settings == {"veafSkynet.DelayForStartup": 85}
        assert [w for w in result.warnings if "QRA" in w] == []

    def test_only_the_variable_that_is_started_is_armed(self) -> None:
        source = (
            'q1 = VeafQRA:new():setName("A"):setTriggerZone("A")\n'
            'q2 = VeafQRA:new():setName("B"):setTriggerZone("B")\nq1:start()\n'
        )
        result = ConfigMigrator().migrate(source)
        assert [(d["name"], d["start"]) for d in result.qra_definitions] == [("A", True), ("B", False)]
        # q1 no longer exists: its start has to go with it
        assert [line for line in result.new_content.splitlines() if "q1:start()" in line and "--" not in line] == []

    def test_a_start_that_is_a_comment_arms_nothing(self) -> None:
        """BFR writes its 77 QRAs this way and arms none of them; they all came out armed."""
        source = (
            'A = VeafQRA:new():setName("A"):setTriggerZone("A")\n--if A then A:start() end\n'
            'B = VeafQRA:new():setName("B"):setTriggerZone("B")\n--if B then B:start() end\n'
        )
        assert [d["start"] for d in ConfigMigrator().migrate(source).qra_definitions] == [False, False]

    def test_the_calls_made_on_the_variable_belong_to_the_chain(self) -> None:
        source = 'q = VeafQRA:new()\nq:setName("A")\nq:setTriggerZone("Z")\nq:start()\nother:setName("X")\n'
        result = ConfigMigrator().migrate(source)
        assert result.qra_definitions == [{"name": "A", "trigger_zone": "Z", "start": True}]
        assert 'other:setName("X")' in result.new_content.splitlines()

    def test_what_shares_the_line_of_the_start_stays_code(self) -> None:
        result = ConfigMigrator().migrate('if veaf then VeafQRA:new():setName("A"):setTriggerZone("Z"):start() end\n')
        assert result.new_content.rstrip().splitlines()[-1].strip() == "end"

    def test_a_computed_name_is_reported_not_invented(self) -> None:
        source = (
            'for _, n in ipairs({"a","b"}) do VeafQRA:new():setName(n):setCoalition(coalition.side.RED):start() end\n'
        )
        result = ConfigMigrator().migrate(source)
        assert result.qra_definitions == []
        assert any("VeafQRA" in w for w in result.warnings)

    @pytest.mark.parametrize("names", ['{ a1, "G2" }', "{ unpack(list) }", '{ "G" .. n }'])
    def test_a_group_list_that_is_not_all_names_is_reported(self, names: str) -> None:
        source = f'VeafQRA:new():setName("A"):setGroupsToDeployByEnemyQuantity(1, {names}):start()\n'
        result = ConfigMigrator().migrate(source)
        assert any("setGroupsToDeployByEnemyQuantity" in w for w in result.warnings)

    def test_single_quotes_are_read(self) -> None:
        source = "VeafQRA:new():setName('A'):setRandomGroupsToDeployByEnemyQuantity(2, { 'S1', 'S2' }, 1):start()\n"
        result = ConfigMigrator().migrate(source)
        (qra,) = result.qra_definitions
        assert qra["name"] == "A"
        assert qra["groups_by_enemy_count"] == [{"enemy_count": 2, "groups": ["S1", "S2"], "random_pick": 1}]
        assert result.warnings == []


# ── 2. veafCombatMission.AddMission ──────────────────────────────────────────


class TestAddMission:
    def test_it_is_converted(self, tmp_path: Path) -> None:
        data, report = convert(make_v5(tmp_path, COMBAT_MISSION))
        (mission,) = data["combat_missions"]
        assert mission["name"] == "Escort-B17-raid-Etaples"
        assert mission["friendly_name"] == "Escort B17 on a raid to Etaples"
        assert mission["secured"] is True
        assert mission["radio_menu_enabled"] is True
        assert mission["briefing"].splitlines() == [
            "We will escorting a raid of B17 on a factory of Etaples.",
            "Make sure that any B17 isn't intercepted :( by the Luftwaffe !",
        ]
        (element,) = mission["elements"]
        assert element["name"] == "B17"
        assert element["groups"] == ["B17_raid_Etaples_Leader", "B17_raid_Etaples_Droite"]
        # v6 offers it at every skill and scale, v5 offered it once: said, since it shows in the menu
        assert "Escort-B17-raid-Etaples" in said(report)

    def test_each_element_keeps_its_own_groups(self) -> None:
        source = (
            'veafCombatMission.AddMission(VeafCombatMission:new():setName("M")'
            ':addElement(VeafCombatMissionElement:new():setName("a"):setGroups({"ga"}))'
            ':addElement(VeafCombatMissionElement:new():setName("b"):setGroups({"gb"}):setSkill("High")))\n'
        )
        result = ConfigMigrator().migrate(source)
        (mission,) = result.combat_missions_extracted
        assert mission["elements"] == [{"name": "a", "groups": ["ga"]}, {"name": "b", "groups": ["gb"]}]
        assert any("setSkill" in w for w in result.warnings)

    def test_a_mission_passed_by_variable_is_reported(self) -> None:
        result = ConfigMigrator().migrate("\n\nveafCombatMission.AddMission(myMission)\n")
        assert result.combat_missions_extracted == []
        assert any("AddMission" in w and "3" in w for w in result.warnings)

    def test_the_report_says_the_name_changed(self) -> None:
        result = ConfigMigrator().migrate('veafCombatMission.AddMission(VeafCombatMission:new():setName("M"))\n')
        assert any("M/Good/1" in w and "ActivateMission" in w for w in result.warnings)

    @pytest.mark.parametrize(
        ("call", "named"),
        [
            (":addElement(e)", "addElement"),
            (":setBriefing(briefingText)", "setBriefing"),
            (':setBriefing("Hello " .. callsign .. " go")', "setBriefing"),
            (':addElement(VeafCombatMissionElement:new():setName("e"):setGroups({"g1", G2}))', "setGroups"),
        ],
    )
    def test_what_cannot_be_read_whole_is_named(self, call: str, named: str) -> None:
        source = f'veafCombatMission.AddMission(VeafCombatMission:new():setName("M"){call}:initialize())\n'
        result = ConfigMigrator().migrate(source)
        assert any(named in w for w in result.warnings)

    @pytest.mark.parametrize(
        ("briefing", "text"),
        [("'Kill them'", "Kill them"), ('[=[say "go"]=]', 'say "go"'), ('"a\\n" .. "b"', "a\nb")],
    )
    def test_a_literal_briefing_is_read_and_not_reported(self, briefing: str, text: str) -> None:
        source = f'veafCombatMission.AddMission(VeafCombatMission:new():setName("M"):setBriefing({briefing}))\n'
        result = ConfigMigrator().migrate(source)
        assert result.combat_missions_extracted[0]["briefing"] == text
        assert not any("setBriefing" in w for w in result.warnings)

    def test_a_parenthesis_in_an_element_name(self) -> None:
        source = (
            'veafCombatMission.AddMission(VeafCombatMission:new():setName("M")'
            ':addElement(VeafCombatMissionElement:new():setName("1) SEAD"):setGroups({"g1"})))\n'
        )
        (mission,) = ConfigMigrator().migrate(source).combat_missions_extracted
        assert mission["elements"] == [{"name": "1) SEAD", "groups": ["g1"]}]


# ── 3. The era ───────────────────────────────────────────────────────────────


class TestEra:
    @pytest.mark.parametrize("theatre", ["TheChannel", "Normandy", "MarianaIslandsWWII"])
    def test_a_ww2_theatre(self, tmp_path: Path, theatre: str) -> None:
        data, _ = convert(make_v5(tmp_path, WW2_BY_THEATRE, theatre=theatre))
        assert data["mission"]["era"] == "WW2"
        assert "veaf.config.ww2" not in (data.get("module_settings") or {})

    def test_the_same_script_elsewhere_is_not_ww2(self, tmp_path: Path) -> None:
        data, report = convert(make_v5(tmp_path, WW2_BY_THEATRE, theatre="Caucasus"))
        assert "era" not in data["mission"]
        assert "ww2" not in "\n".join(report.warnings)

    def test_a_script_that_says_ww2(self, tmp_path: Path) -> None:
        data, _ = convert(make_v5(tmp_path, "if veaf then\n  veaf.config.ww2 = true\nend\n"))
        assert data["mission"]["era"] == "WW2"

    def test_a_script_that_says_not_ww2_on_a_ww2_map_is_reported(self, tmp_path: Path) -> None:
        data, report = convert(make_v5(tmp_path, "veaf.config.ww2 = false\n", theatre="Normandy"))
        assert data["mission"]["era"] == "WW2"
        assert any("veaf.config.ww2" in w for w in report.warnings)

    def test_the_template_is_not_contradicted_by_its_own_map(self, tmp_path: Path) -> None:
        _, report = convert(make_v5(tmp_path, WW2_BY_THEATRE, theatre="Normandy"))
        assert "ww2" not in "\n".join(report.warnings)

    def test_warbirds_do_not_make_a_mission_that_said_no_a_ww2_one(self, tmp_path: Path) -> None:
        """The build infers the era from the units when `mission.yaml` gives none."""
        data, report = convert(make_v5(tmp_path, "veaf.config.ww2 = false\n", unit_types=("Bf-109K-4",)))
        assert data["mission"]["era"] == "MODERN"
        assert any("veaf.config.ww2" in w for w in report.warnings)

    @pytest.mark.parametrize(
        "source",
        [
            "veaf.config.ww2 = isWW2Mission()\n",
            'if env.mission.theatre == "Caucasus" then veaf.config.ww2 = true end\n',
        ],
    )
    def test_what_it_cannot_read_is_reported(self, source: str) -> None:
        result = ConfigMigrator().migrate(source)
        assert result.ww2_flag is None
        assert any("veaf.config.ww2" in line for line in result.not_migrated)

    def test_an_explicit_era_wins(self, tmp_path: Path) -> None:
        data, _ = convert(make_v5(tmp_path, "veaf.config.era = veaf.ERA.MODERN\n", theatre="Normandy"))
        assert data["mission"]["era"] == "MODERN"


# ── 4. Code that never runs ──────────────────────────────────────────────────


class TestDeadCode:
    @pytest.mark.parametrize("condition", ["false", "(false)", "veafSecurity and false", "( false and veaf )"])
    def test_it_is_not_converted(self, condition: str) -> None:
        source = (
            f"if veafSecurity then\n  if {condition} then\n    veaf.SecurityDisabled = true\n"
            "    for i = 1, 2 do\n      veafSecurity.authenticated = false\n    end\n  end\n"
            "  veafSecurity.kept = 5\nend\n"
        )
        result = ConfigMigrator().migrate(source)
        assert result.module_settings == {"veafSecurity.kept": 5}
        assert result.security_disabled is None
        assert result.not_migrated == []
        assert result.dead_code == ["3-6"]

    def test_the_else_branch_is_alive(self) -> None:
        result = ConfigMigrator().migrate(
            "if false then\n  veafA.x = 1\nelseif veaf then\n  veafA.y = 2\nelse\n  veafA.z = 3\nend\n"
        )
        assert result.module_settings == {"veafA.y": 2, "veafA.z": 3}

    @pytest.mark.parametrize("condition", ["veaf or false", "not false", "x == false", 'name == "and false"'])
    def test_a_condition_that_can_hold_is_alive(self, condition: str) -> None:
        result = ConfigMigrator().migrate(f"if {condition} then\n  veafA.x = 1\nend\n")
        assert result.module_settings == {"veafA.x": 1}

    def test_on_one_line(self) -> None:
        result = ConfigMigrator().migrate("if false then veafSpawn.initialize() end\nveafA.x = 1\n")
        assert result.enabled_modules == []
        assert result.module_settings == {"veafA.x": 1}

    def test_the_report_gives_the_lines(self, tmp_path: Path) -> None:
        _, report = convert(make_v5(tmp_path, "if false then\n  veafA.x = 1\nend\n"))
        assert "if false" in said(report)


# ── 5. Community scripts ─────────────────────────────────────────────────────

ALL_GUARDS = """
if veafCarrierOperations then
    veafCarrierOperations.initialize(true)
end
if ctld then ctld.initialize() end
if csar then csar.initialize() end
if veafSkynet then
    veafSkynet.DynamicSpawn = true
    veafSkynet.initialize(false, false, false, false)
end
"""


class TestCommunityScripts:
    def test_a_script_v5_never_loaded_is_off_and_reported(self, tmp_path: Path) -> None:
        data, report = convert(make_v5(tmp_path, ALL_GUARDS, unit_types=("Stennis", "UH-1H", "1L13 EWR")))
        assert data["modules"]["CSAR"] is False
        assert data["modules"]["CTLD"] is True
        assert data["modules"]["STTS"] is True
        assert data["modules"]["SKYNET"]["enabled"] is True
        assert data["modules"]["CARRIER"] is True
        assert any("CSAR.lua" in w for w in report.warnings)

    def test_skynet_never_loaded_is_off_despite_its_guard(self, tmp_path: Path) -> None:
        loaded = tuple(s for s in V5_SCRIPTS if not s.startswith("skynet"))
        data, report = convert(make_v5(tmp_path, ALL_GUARDS, unit_types=("1L13 EWR",), loaded=loaded))
        assert data["modules"]["SKYNET"] is False
        assert "veafSkynet.DynamicSpawn" not in (data.get("module_settings") or {})
        assert any("skynet-iads-compiled.lua" in w for w in report.warnings)

    def test_a_name_in_a_comment_of_the_configuration_is_not_a_load(self, tmp_path: Path) -> None:
        data, _ = convert(make_v5(tmp_path, "-- configure CSAR.lua\n"))
        assert data["modules"]["CSAR"] is False

    def test_a_mission_that_names_no_script_keeps_the_bundle(self, tmp_path: Path) -> None:
        """Nothing to read what v5 loaded from: the former behaviour, rather than everything off."""
        data, _ = convert(make_v5(tmp_path, loaded=()))
        assert data["modules"]["CSAR"] is True

    def test_ww2_turns_off_what_has_nothing_to_act_on(self, tmp_path: Path) -> None:
        folder = make_v5(tmp_path, ALL_GUARDS, theatre="TheChannel", unit_types=("SpitfireLFMkIX", "flak18"))
        data, report = convert(folder)
        for module in ("CARRIER", "CTLD", "SKYNET", "CSAR"):
            assert not data["modules"].get(module), module
        assert "module_settings" not in data
        assert any("CARRIER" in w and "CTLD" in w and "SKYNET" in w for w in report.warnings)

    def test_the_settings_of_a_module_left_off_are_named(self, tmp_path: Path) -> None:
        config = "ctld.hoverPickup = false\nveafCarrierOperations.Foo = 3\n"
        _, report = convert(make_v5(tmp_path, config, theatre="Normandy", loaded=("veaf-scripts.lua",)))
        (warning,) = [w for w in report.warnings if "ctld.hoverPickup" in w]
        assert "ctld.hoverPickup = false" in warning

    def test_a_commented_setting_of_a_module_left_off_is_not_named(self, tmp_path: Path) -> None:
        config = "ctld.hoverPickup = false\n--ctld.slingLoad = true\n"
        _, report = convert(make_v5(tmp_path, config, theatre="Normandy", loaded=("veaf-scripts.lua",)))
        assert "slingLoad" not in said(report)
        assert said(report).count("hoverPickup") == 1

    def test_ww2_keeps_what_the_mission_uses(self, tmp_path: Path) -> None:
        folder = make_v5(
            tmp_path, ALL_GUARDS, theatre="Normandy", unit_types=("Stennis", "UH-1H", "SNR_75V", "SpitfireLFMkIX")
        )
        data, _ = convert(folder)
        assert data["modules"]["CARRIER"] is True
        assert data["modules"]["CTLD"] is True
        assert data["modules"]["SKYNET"]["enabled"] is True

    def test_elsewhere_they_stay_on_and_the_report_says_so(self, tmp_path: Path) -> None:
        data, report = convert(make_v5(tmp_path, ALL_GUARDS, unit_types=("F-16C_50",)))
        assert data["modules"]["CARRIER"] is True
        assert data["modules"]["SKYNET"]["enabled"] is True
        assert any("CARRIER" in w and "SKYNET" in w for w in report.warnings)


# ── 8. The name of the mission ───────────────────────────────────────────────

BUILD_CMD = "@echo off\nset MISSION_NAME=VEAF_OpenTraining_WW2_TheChannel_ICAO_EGLL\necho building %MISSION_NAME%\n"


class TestMissionName:
    def test_the_build_script_names_the_miz(self, tmp_path: Path) -> None:
        folder = make_v5(tmp_path, 'veaf.config.MISSION_NAME = "Other-Name"\n', build_cmd=BUILD_CMD)
        data, report = convert(folder)
        assert data["mission"]["name"] == "VEAF_OpenTraining_WW2_TheChannel_ICAO_EGLL"
        assert "Other-Name" in said(report)

    def test_without_a_build_script_the_configuration_names_it(self, tmp_path: Path) -> None:
        data, _ = convert(make_v5(tmp_path, 'veaf.config.MISSION_NAME = "Other-Name"\n'))
        assert data["mission"]["name"] == "Other-Name"

    @pytest.mark.parametrize(
        ("line", "icao"),
        [
            ("set MISSION_NAME=OT_ICAO_EGLL", "EGLL"),
            ('set "MISSION_NAME=OT_icao_uggg"', "UGGG"),
            ("SET MISSION_NAME=OT_ICAO_EGLL_night", "EGLL"),
            ("set MISSION_NAME=OT", None),
            ("rem set MISSION_NAME=OT_ICAO_EGLL", None),
            ("set MISSION_NAME=%1_ICAO_EGLL", None),
        ],
    )
    def test_the_icao_code_of_the_name(self, tmp_path: Path, line: str, icao: str | None) -> None:
        (tmp_path / "build.cmd").write_text(f"{line}\n", encoding="utf-8")
        assert icao_from_build_script(tmp_path) == icao


# ── The warnings of the extraction reach the report ──────────────────────────


def test_the_named_points_warning_is_not_lost(tmp_path: Path) -> None:
    """It was recorded on the extraction's own result, which nobody read."""
    source = 'if veafNamedPoints then\n  veafNamedPoints.initialize({{name="RANGE", point={x=1,y=0,z=2}}})\nend\n'
    _, report = convert(make_v5(tmp_path, source))
    assert any("custom_points" in w for w in report.warnings)


# ── 6. Radio presets ─────────────────────────────────────────────────────────


def _radio_entry(aircraft: str, slots: dict[int, list[str]], key: str = "type") -> str:
    """Write one blue ``radioSettings`` entry, its channels as Lua expressions."""
    radios = "\n".join(
        f'[{n}] = {{\n["channels"] = {{\n'
        + "\n".join(f"[{i}] = {value}," for i, value in enumerate(values, 1))
        + "\n},\n},"
        for n, values in slots.items()
    )
    return f'["blue {aircraft}"] = {{\n{key} = "{aircraft}",\ncoalition = "blue",\n["Radio"] = {{\n{radios}\n}},\n}},'


def _preset_table(name: str, values: dict[str, float]) -> str:
    return f"{name} = {{\n" + "\n".join(f'["{k}"] = {v},' for k, v in values.items()) + "\n}\n"


UHF = [f'radioPresetsBlue["##RADIO1_0{i}##"]' for i in (1, 2, 3)]
VHF = [f'radioPresetsBlue["##RADIO2_0{i}##"]' for i in (1, 2, 3)]
FUG16 = [f'radioPresetsWarbirdBlue["##RADIO_FuG16_0{i}##"]' for i in (1, 2)]


@pytest.fixture
def radio_settings(tmp_path: Path) -> Path:
    blue = {f"##RADIO1_0{i}##": 242.0 + i for i in (1, 2, 3)} | {f"##RADIO2_0{i}##": 120.0 + i for i in (1, 2, 3)}
    entries = [
        _radio_entry("Bf-109K-4", {1: FUG16}),
        _radio_entry("P[-]51D.*", {1: VHF}, key="typePattern"),
        _radio_entry("F-16C_50", {1: UHF, 2: VHF}),
    ]
    source = tmp_path / "radioSettings.lua"
    source.write_text(
        _preset_table("radioPresetsBlue", blue)
        + _preset_table("radioPresetsWarbirdBlue", {"##RADIO_FuG16_01##": 38.4, "##RADIO_FuG16_02##": 39.0})
        + "radioSettings = {\n"
        + "\n".join(entries)
        + "\n}\n",
        encoding="utf-8",
    )
    return source


class TestRadioPresets:
    def _radios(self, folder: Path, unit_type: str) -> list[list[float]]:
        manager = PresetsManager()
        manager.read_yaml(folder / "presets.yaml")
        preset = manager.get_radios_for("blue", "plane", unit_type)
        assert preset is not None
        return [[channel.freq for channel in radio.channels] for radio in preset.radios.values()]

    def test_a_radio_keeps_its_band(self, tmp_path: Path, radio_settings: Path) -> None:
        warnings = convert_presets(radio_settings, tmp_path / "presets.yaml")
        assert self._radios(tmp_path, "Bf-109K-4") == [[38.4, 39.0]]
        assert any("Bf-109K-4" in w and "presets.yaml" in w for w in warnings)

    def test_what_the_plan_does_well_stays_in_the_plan(self, tmp_path: Path, radio_settings: Path) -> None:
        warnings = convert_presets(radio_settings, tmp_path / "presets.yaml")
        assert self._radios(tmp_path, "F-16C_50") == [[243.0, 244.0, 245.0], [121.0, 122.0, 123.0]]
        plan = yaml.safe_load((tmp_path / "presets.yaml").read_text(encoding="utf-8"))
        assert list(plan["presets_assignments"]["blue"]["plane"]) == ["Bf-109K-4"]
        assert "F-16C_50" not in "\n".join(warnings)

    @pytest.mark.parametrize(
        ("v5", "packed", "unusable"),
        [
            ({1: {1: 38.4}}, {1: [120.0]}, True),  # another band
            ({1: {1: 120.0}, 2: {1: 121.0}}, {1: [120.0]}, True),  # a radio lost
            ({1: {1: 120.0}}, {1: [243.0]}, True),  # a frequency it cannot tune
            ({1: {1: 120.0}}, {1: [121.0]}, False),  # same band, another frequency: the plan's choice
            ({1: {1: 300.0}}, {1: [120.0]}, False),  # v5's own was out of range: nothing lost
        ],
    )
    def test_what_makes_a_projection_unusable(self, v5: dict, packed: dict, unusable: bool) -> None:
        preset = PresetDefinition(name="p")
        for number, freqs in packed.items():
            radio = RadioDefinition(name=f"radio_{number}", radio_type="vhf")
            for i, freq in enumerate(freqs, 1):
                radio.add_channel(Channel(name_or_number=i, freq=freq))
            preset.add_radio(radio)
        assert _projection_unusable(v5, preset, "Bf-109K-4") is unusable


# ── 9. No empty template file ────────────────────────────────────────────────


def _aircraft_settings(*groups: str) -> str:
    body = "\n".join(
        f'["{g}"] = {{ ["name"] = "{g}", {extra} }},' for g, _, extra in (x.partition("|") for x in groups)
    )
    return (
        'settings = { ["categories"] = { ["plane"] = { ["coalitions"] = { ["blue"] = { ["countries"] = '
        f'{{ ["usa"] = {{ ["groups"] = {{\n{body}\n}} }} }} }} }} }} }} }}\n'
    )


class TestDynamicSlotTemplates:
    def _mission(self, folder: Path, *groups: str) -> Path:
        make_v5(folder)
        settings = folder / "src" / "spawnableAircrafts" / "settings.lua"
        settings.parent.mkdir()
        settings.write_text(_aircraft_settings(*groups), encoding="utf-8")
        return folder

    def test_no_template_no_file(self, tmp_path: Path) -> None:
        data, _ = convert(self._mission(tmp_path, "veafSpawn-f16|"))
        assert not (tmp_path / "src" / "dynamic-slot-templates.yaml").exists()
        assert (tmp_path / "src" / "spawnables.yaml").is_file()
        assert data["pipeline"]["dynamic_slot_templates"] is False

    def test_a_template_is_converted_and_the_step_is_on(self, tmp_path: Path) -> None:
        data, _ = convert(self._mission(tmp_path, "veafSpawn-f16|", 'tpl|["dynSpawnTemplate"] = true'))
        assert (tmp_path / "src" / "dynamic-slot-templates.yaml").is_file()
        assert data["pipeline"]["dynamic_slot_templates"] is True


# ── The command ──────────────────────────────────────────────────────────────


class TestTheCommand:
    """What only the command knows: the ICAO code it passes on, and the scripts the promotion lost."""

    def _run(self, folder: Path, *options: str) -> str:
        import veaf_tools.commands  # noqa: F401  — side effect: registers every command on `app`
        from typer.testing import CliRunner
        from veaf_tools.app import app

        weather = folder / "src" / "weatherAndTime"
        weather.mkdir()
        (weather / "versions.json").write_text(
            '{"targets": [{"version": "real", "realweather": true}]}', encoding="utf-8"
        )
        promotion = PromotionResult(promoted=True, scripts_not_carried=["WeatherMark.lua"])
        with (
            mock.patch("veaf_libs.user_config.get_check_updates", return_value=False),
            mock.patch("veaf_tools.commands.convert_v5.promote_mission_to_v6", return_value=promotion),
        ):
            result = CliRunner().invoke(app, ["convert-v5", str(folder), "--force", *options])
        assert result.exit_code == 0, result.output
        versions = yaml.safe_load((folder / "src" / "versions.yaml").read_text(encoding="utf-8"))
        return versions["versions"][0]["airport_icao"]

    def test_the_icao_code_comes_from_the_build_script(self, tmp_path: Path) -> None:
        assert self._run(make_v5(tmp_path, build_cmd=BUILD_CMD)) == "EGLL"

    def test_the_option_wins(self, tmp_path: Path) -> None:
        assert self._run(make_v5(tmp_path, build_cmd=BUILD_CMD), "--icao", "lfac") == "LFAC"

    def test_the_lost_scripts_are_in_the_report(self, tmp_path: Path) -> None:
        self._run(make_v5(tmp_path))
        assert "WeatherMark.lua" in (tmp_path / "backup_v5" / "convert-v5-report.md").read_text(encoding="utf-8")
