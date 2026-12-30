"""Tests for the pre-build mission validator (veaf_libs.mission_validator)."""

from __future__ import annotations

import tempfile
import unittest
from pathlib import Path

from veaf_libs.mission_validator import ERROR, WARNING, validate_mission_folder

# A minimal DCS mission table: one blue player F-15 group + BLUFOR/REDFOR territory zones.
_MISSION_WITH_PLAYER = """mission =
{
    ["coalition"] =
    {
        ["blue"] =
        {
            ["country"] =
            {
                [1] =
                {
                    ["name"] = "USA",
                    ["plane"] =
                    {
                        ["group"] =
                        {
                            [1] =
                            {
                                ["name"] = "Uzi",
                                ["units"] = { [1] = { ["skill"] = "Client", ["type"] = "F-15C" } },
                            },
                        },
                    },
                },
            },
        },
    },
    ["triggers"] = { ["zones"] = { [1] = { ["name"] = "BLUFOR base" }, [2] = { ["name"] = "REDFOR base" } } },
}
"""

# Same but no aircraft and no zones.
_MISSION_EMPTY = """mission =
{
    ["coalition"] = { ["blue"] = { ["country"] = {} } },
    ["triggers"] = { ["zones"] = {} },
}
"""


def _make_folder(mission_yaml: str, mission_table: str | None = None, extra: dict[str, str] | None = None) -> Path:
    folder = Path(tempfile.mkdtemp())
    (folder / "mission.yaml").write_text(mission_yaml, encoding="utf-8")
    if mission_table is not None:
        (folder / "src" / "mission").mkdir(parents=True)
        (folder / "src" / "mission" / "mission").write_text(mission_table, encoding="utf-8")
    for rel, content in (extra or {}).items():
        p = folder / rel
        p.parent.mkdir(parents=True, exist_ok=True)
        p.write_text(content, encoding="utf-8")
    return folder


def _levels(issues) -> list[str]:
    return [i.level for i in issues]


class TestMissionValidator(unittest.TestCase):
    def test_missing_mission_yaml_is_an_error(self) -> None:
        folder = Path(tempfile.mkdtemp())
        issues = validate_mission_folder(folder)
        self.assertEqual(_levels(issues), [ERROR])

    def test_invalid_yaml_is_a_single_error(self) -> None:
        folder = _make_folder("modules:\n  RADIO: true\n   bad-indent: x\n")
        issues = validate_mission_folder(folder)
        self.assertEqual(_levels(issues), [ERROR])

    def test_unknown_module_is_an_error(self) -> None:
        folder = _make_folder("modules:\n  NOPE: true\n", mission_table=_MISSION_WITH_PLAYER)
        self.assertTrue(any(i.level == ERROR for i in validate_mission_folder(folder)))

    def test_a_shortcut_without_its_dash_is_a_warning(self) -> None:
        """FIX-DOC-REVIEW-CODE-DEFECTS ticket 10: nothing added the dash, and nothing said so."""
        folder = _make_folder(
            "modules:\n  SHORTCUTS:\n    enabled: true\n    shortcuts:\n"
            '      - {name: smoke, command: "_spawn smoke"}\n      - {name: "-redsmoke", command: "_spawn smoke"}\n',
            _MISSION_WITH_PLAYER,
        )
        found = [i for i in validate_mission_folder(folder) if "-smoke" in i.message or "redsmoke" in i.message]
        self.assertEqual(
            [(i.level, "'smoke'" in i.message or "« smoke »" in i.message) for i in found], [(WARNING, True)]
        )

    def test_missing_custom_script_is_an_error(self) -> None:
        folder = _make_folder(
            "custom_scripts:\n  scripts:\n    - path: src/scripts/ghost.lua\n",
            mission_table=_MISSION_WITH_PLAYER,
        )
        msgs = [i.message for i in validate_mission_folder(folder) if i.level == ERROR]
        self.assertTrue(any("ghost.lua" in m for m in msgs))

    def test_present_custom_script_passes(self) -> None:
        folder = _make_folder(
            "custom_scripts:\n  scripts:\n    - path: src/scripts/real.lua\n",
            mission_table=_MISSION_WITH_PLAYER,
            extra={"src/scripts/real.lua": "-- ok\n"},
        )
        self.assertFalse(any("real.lua" in i.message for i in validate_mission_folder(folder)))

    def test_clean_mission_has_no_issues(self) -> None:
        folder = _make_folder("modules:\n  RADIO: true\n", mission_table=_MISSION_WITH_PLAYER)
        self.assertEqual(validate_mission_folder(folder), [])

    def test_an_unknown_cap_missions_key_is_a_warning(self) -> None:
        """FEAT-OBJECTIVE-MISSION-V2 06: `friendly_name` was written for a CAP's menu name, read by nobody."""
        folder = _make_folder(
            "modules:\n  RADIO: true\ncap_missions:\n  - group_name: CAP-North\n    friendly_name: North\n",
            mission_table=_MISSION_WITH_PLAYER,
        )
        issues = [i for i in validate_mission_folder(folder) if "friendly_name" in i.message]
        self.assertEqual(_levels(issues), [WARNING])
        self.assertIn("menu_name", issues[0].message)

    def test_the_known_cap_missions_keys_warn_about_nothing(self) -> None:
        folder = _make_folder(
            "modules:\n  RADIO: true\ncap_missions:\n  - group_name: CAP-North\n    menu_name: North\n"
            "    briefing: b\n    default: true\n    activated: true\n",
            mission_table=_MISSION_WITH_PLAYER,
        )
        # the template group is not in this mission (another check's error): only the keys are looked at
        self.assertFalse([i for i in validate_mission_folder(folder) if "menu_name" in i.message])

    def test_an_unknown_ground_control_role_is_an_error(self) -> None:
        folder = _make_folder(
            "mission:\n  ground_control:\n    game_master: 5\n    gamemaster: 5\n", mission_table=_MISSION_WITH_PLAYER
        )
        errors = [i.message for i in validate_mission_folder(folder) if i.level == ERROR]
        self.assertEqual(len(errors), 1)
        self.assertIn("gamemaster", errors[0])

    def test_a_valid_ground_control_block_passes(self) -> None:
        folder = _make_folder(
            "mission:\n  ground_control:\n    game_master: 5\n    jtac: {blue: 2, red: 0}\n"
            "    pilot_control_vehicles: true\n",
            mission_table=_MISSION_WITH_PLAYER,
        )
        self.assertEqual(validate_mission_folder(folder), [])

    def test_an_unknown_forced_option_is_an_error(self) -> None:
        folder = _make_folder(
            "mission:\n  forced_options:\n    labels: none\n    external_view: false\n",
            mission_table=_MISSION_WITH_PLAYER,
        )
        errors = [i.message for i in validate_mission_folder(folder) if i.level == ERROR]
        self.assertEqual(len(errors), 1)
        self.assertIn("external_view", errors[0])

    def test_a_valid_forced_options_block_passes(self) -> None:
        folder = _make_folder(
            "mission:\n  forced_options:\n    labels: none\n    external_views: false\n"
            "    f10_view_by_role:\n      pilot: {view: all, hide: [enemies_weapons]}\n",
            mission_table=_MISSION_WITH_PLAYER,
        )
        self.assertEqual(validate_mission_folder(folder), [])

    def test_tum_without_zones_warns(self) -> None:
        folder = _make_folder("modules:\n  TUM: true\n", mission_table=_MISSION_EMPTY)
        msgs = [i.message for i in validate_mission_folder(folder) if i.level == WARNING]
        self.assertTrue(any("BLUFOR" in m or "REDFOR" in m or "TUM" in m for m in msgs))

    def test_tum_with_zones_does_not_warn_about_zones(self) -> None:
        folder = _make_folder("modules:\n  TUM: true\n", mission_table=_MISSION_WITH_PLAYER)
        self.assertFalse(any("territory" in i.message.lower() for i in validate_mission_folder(folder)))

    def test_waypoints_without_aircraft_warns(self) -> None:
        folder = _make_folder(
            "modules:\n  RADIO: true\n",
            mission_table=_MISSION_EMPTY,
            extra={"src/waypoints.yaml": "waypoints: {}\n"},
        )
        self.assertTrue(any(i.level == WARNING for i in validate_mission_folder(folder)))

    def test_no_source_mission_warns_and_skips(self) -> None:
        folder = _make_folder("modules:\n  RADIO: true\n")  # no src/mission
        issues = validate_mission_folder(folder)
        self.assertEqual(_levels(issues), [WARNING])

    def test_conversion_profile_incompatible_module_is_error(self) -> None:
        folder = _make_folder(
            "conversion_profile: foothold\nmodules:\n  CTLD: true\n",
            mission_table=_MISSION_WITH_PLAYER,
        )
        issues = validate_mission_folder(folder)
        self.assertTrue(any(i.level == ERROR and "CTLD" in i.message for i in issues))

    def test_conversion_profile_compatible_modules_clear(self) -> None:
        folder = _make_folder(
            "conversion_profile: foothold\nmodules:\n  RADIO: true\n",
            mission_table=_MISSION_WITH_PLAYER,
        )
        self.assertFalse(any("incompatible" in i.message.lower() for i in validate_mission_folder(folder)))

    def test_config_override_known_segments_pass(self) -> None:
        folder = _make_folder(
            'config_override:\n  target: "Foothold Config.lua"\n  values:\n    CapDifficulty: medium\n',
            mission_table=_MISSION_WITH_PLAYER,
            extra={"src/scripts/Foothold Config.lua": "CapDifficulty = easy\n"},
        )
        self.assertFalse(any("config_override" in i.message for i in validate_mission_folder(folder)))

    def test_config_override_unknown_segment_is_error(self) -> None:
        folder = _make_folder(
            'config_override:\n  target: "Foothold Config.lua"\n  values:\n    GhostSetting: 1\n',
            mission_table=_MISSION_WITH_PLAYER,
            extra={"src/scripts/Foothold Config.lua": "CapDifficulty = easy\n"},
        )
        issues = validate_mission_folder(folder)
        self.assertTrue(any(i.level == ERROR and "GhostSetting" in i.message for i in issues))

    def test_config_override_missing_target_is_error(self) -> None:
        """A target matching no injected script is a silent no-op, not a harmless typo.

        The build positions the override right after its target; when the target is absent it
        appends the override **last** — after the setup script has already read the globals.
        The override is then built, loaded, and has no effect. Caught here instead.
        (Found by adopting WWII Normandy with the modern `foothold` profile.)
        """
        folder = _make_folder(
            'config_override:\n  target: "Foothold Config.lua"\n  values:\n    CapDifficulty: medium\n',
            mission_table=_MISSION_WITH_PLAYER,
            # This mission ships the WW2 config, not the modern one the override targets.
            extra={"src/scripts/Foothold Config WW2.lua": "CapDifficulty = easy\n"},
        )
        issues = validate_mission_folder(folder)
        self.assertTrue(
            any(i.level == ERROR and "Foothold Config.lua" in i.message for i in issues),
            f"expected an error naming the missing target, got {[i.message for i in issues]}",
        )

    def test_config_override_target_matches_on_basename(self) -> None:
        # The build anchors the override on the target's basename, so a target written as a
        # bare filename must match a script stored under src/scripts/.
        folder = _make_folder(
            'config_override:\n  target: "l10n/DEFAULT/Foothold Config.lua"\n  values:\n    CapDifficulty: medium\n',
            mission_table=_MISSION_WITH_PLAYER,
            extra={"src/scripts/Foothold Config.lua": "CapDifficulty = easy\n"},
        )
        self.assertFalse(any("config_override" in i.message for i in validate_mission_folder(folder)))

    def test_config_override_without_target_is_not_flagged(self) -> None:
        # target is optional: without one the override just loads in collection order.
        folder = _make_folder(
            "config_override:\n  values:\n    CapDifficulty: medium\n",
            mission_table=_MISSION_WITH_PLAYER,
            extra={"src/scripts/Foothold Config.lua": "CapDifficulty = easy\n"},
        )
        self.assertFalse(any("config_override" in i.message for i in validate_mission_folder(folder)))


class TestValidateMissionContent(unittest.TestCase):
    """FEAT-BUILD-VALIDATE-REFS — Mission-Editor reference checks and their severity."""

    def test_missing_declared_group_is_error(self) -> None:
        from veaf_libs.mission_validator import validate_mission_content

        yaml_data = {"cap_missions": [{"group_name": "Ghost"}]}
        mission = {"coalition": {}}
        issues = validate_mission_content(yaml_data, mission)
        self.assertEqual(_levels(issues), [ERROR])

    def test_group_named_for_a_combat_zone_outside_its_circle_is_a_warning(self) -> None:
        from veaf_libs.mission_validator import validate_mission_content

        yaml_data = {"modules": {"COMBATZONE": {"combat_zones": [{"type": "zone", "zone_name": "CZ-Alpha"}]}}}
        mission = {
            "triggers": {"zones": [{"name": "CZ-Alpha", "x": 0.0, "y": 0.0, "radius": 1000.0}]},
            "coalition": {
                "red": {
                    "country": [
                        {
                            "name": "Russia",
                            "vehicle": {
                                "group": [{"name": "CZ-Alpha-ARMOR", "units": [{"name": "u", "x": 9e3, "y": 0.0}]}]
                            },
                        }
                    ]
                }
            },
        }
        issues = validate_mission_content(yaml_data, mission)
        self.assertEqual(_levels(issues), [WARNING])
        self.assertIn("CZ-Alpha-ARMOR", issues[0].message)
        self.assertIn("CZ-Alpha", issues[0].message)

    def test_airwave_missing_trigger_zone_with_fallback_is_warning(self) -> None:
        from veaf_libs.mission_validator import validate_mission_content

        yaml_data = {
            "modules": {
                "AIRWAVES": {
                    "airwave_zones": [
                        {"name": "Z01", "trigger_zone_name": "AW-1", "zone_center_coordinates": "U37", "zone_radius": 9}
                    ]
                }
            }
        }
        issues = validate_mission_content(yaml_data, {"triggers": {"zones": []}})
        self.assertEqual(_levels(issues), [WARNING])
        self.assertIn("AW-1", issues[0].message)

    def test_clean_content_has_no_issues(self) -> None:
        from veaf_libs.mission_validator import validate_mission_content

        self.assertEqual(validate_mission_content({}, {"coalition": {}, "triggers": {"zones": []}}), [])


class TestRadioMenuSchema(unittest.TestCase):
    """Schema validation of modules.RADIO.user_menus (FEAT-RADIO-YAML-MENUS)."""

    def _check(self, user_menus: dict) -> list:
        from veaf_libs.mission_validator import _check_radio_menus

        return _check_radio_menus({"modules": {"RADIO": {"user_menus": user_menus}}})

    def test_valid_tree_has_no_issues(self) -> None:
        issues = self._check(
            {
                "tree": [
                    {
                        "menu": "Drapeaux",
                        "items": [
                            {"command": "ON", "action": "flag.on", "flag": "a"},
                            {"command": "QRA", "action": "qra.start", "qra": "N"},
                            {"command": "Lua", "action": "lua", "function": "m.f"},
                        ],
                    }
                ]
            }
        )
        self.assertEqual(issues, [])

    def test_unknown_action_is_error(self) -> None:
        issues = self._check({"tree": [{"command": "X", "action": "bogus.verb"}]})
        self.assertEqual(_levels(issues), [ERROR])
        self.assertIn("bogus.verb", issues[0].message)

    def test_missing_target_is_error(self) -> None:
        issues = self._check({"tree": [{"command": "Set", "action": "flag.set", "flag": "a"}]})  # no value
        self.assertEqual(_levels(issues), [ERROR])
        self.assertIn("value", issues[0].message)

    def test_no_user_menus_is_noop(self) -> None:
        from veaf_libs.mission_validator import _check_radio_menus

        self.assertEqual(_check_radio_menus({"modules": {"RADIO": {}}}), [])
        self.assertEqual(_check_radio_menus({}), [])


class TestCtldNamesTheMissionDoesNotHold(unittest.TestCase):
    """FIX-IN-GAME-TEST-FINDINGS 04: missions scaffolded before the fix kept CTLD's sample names."""

    _CTLD = "mm_facing:\n  extractableGroups:\n  - extract1\n  - Uzi\n  logisticUnits:\n  - logistic1\n"

    def _ctld_warnings(self, ctld_config: str) -> list[str]:
        folder = _make_folder("modules: {}\n", _MISSION_WITH_PLAYER, {"ctld-config.yaml": ctld_config})
        # These fixtures are partial and carry no configVersion: the catalogue-gap warning is not what is tested here.
        return [
            i.message
            for i in validate_mission_folder(folder)
            if i.level == WARNING and "ctld-config.yaml" in i.message and "ctld-upgrade" not in i.message
        ]

    def test_each_absent_name_is_reported(self) -> None:
        messages = self._ctld_warnings(self._CTLD)
        self.assertEqual(len(messages), 2, messages)
        self.assertTrue(any("extract1" in m and "extractableGroups" in m for m in messages))
        self.assertTrue(any("logistic1" in m and "logisticUnits" in m for m in messages))

    def test_a_name_the_mission_holds_is_not_reported(self) -> None:
        self.assertFalse(any("'Uzi'" in m for m in self._ctld_warnings(self._CTLD)))

    def test_a_mission_that_turns_ctld_off_is_not_checked(self) -> None:
        for modules in ("modules:\n  CTLD: false\n", "modules:\n  CTLD:\n    enabled: false\n"):
            folder = _make_folder(modules, _MISSION_WITH_PLAYER, {"ctld-config.yaml": self._CTLD})
            messages = [i.message for i in validate_mission_folder(folder) if "ctld-config.yaml" in i.message]
            self.assertEqual(messages, [], modules)

    def test_empty_lists_are_silent(self) -> None:
        self.assertEqual(self._ctld_warnings("mm_facing:\n  extractableGroups: []\n  logisticUnits: []\n"), [])


class TestQraSimpleGroupsBesideLevels(unittest.TestCase):
    """FIX-OPEN-TRAINING-SYRIA-FINDINGS 03: simple_groups next to scramble levels never deploy."""

    def _messages(self, definition: str) -> list[str]:
        folder = _make_folder(
            "modules:\n  QRA:\n    definitions:\n" + definition,
            mission_table=_MISSION_WITH_PLAYER,
        )
        return [i.message for i in validate_mission_folder(folder) if i.level == WARNING]

    def test_both_warn_naming_the_definition(self) -> None:
        messages = self._messages(
            "      - name: QRA-North\n        simple_groups: [Uzi]\n"
            "        groups_by_enemy_count:\n          - enemy_count: 2\n            groups: [Uzi]\n"
        )
        self.assertTrue(any("QRA-North" in m and "simple_groups" in m for m in messages), messages)

    def test_a_level_one_rule_warns_too(self) -> None:
        messages = self._messages(
            "      - name: QRA-North\n        simple_groups: [Uzi]\n"
            "        groups_by_enemy_count:\n          - enemy_count: 1\n            groups: [Uzi]\n"
        )
        self.assertTrue(any("QRA-North" in m and "simple_groups" in m for m in messages), messages)

    def test_levels_alone_do_not_warn(self) -> None:
        messages = self._messages(
            "      - name: QRA-North\n"
            "        groups_by_enemy_count:\n          - enemy_count: 2\n            groups: [Uzi]\n"
        )
        self.assertFalse(any("simple_groups" in m for m in messages), messages)


if __name__ == "__main__":
    unittest.main()


class TestDroppedPresetChannels(unittest.TestCase):
    """FIX-OPEN-TRAINING-CAUCASUS-FINDINGS 05: validate says what the presets injector will drop."""

    _PRESETS = """channels_collection:
  common:
    Stennis:
      title: S-3B Stennis
      freqs: {uhf: 295.0}
    Guard:
      title: Guard
      freqs: {uhf: 243.0, vhf: 121.5}
channel_lists:
  blue:
    primary_2:
      "01": Guard
      "12": Stennis
"""

    def _warnings(self, presets: str, mission_yaml: str = "modules: {}\n") -> list[str]:
        folder = _make_folder(mission_yaml, _MISSION_WITH_PLAYER, {"src/presets.yaml": presets})
        return [
            i.message for i in validate_mission_folder(folder) if i.level == WARNING and "channel_lists" in i.message
        ]

    def test_a_uhf_only_channel_on_primary_2_is_reported(self) -> None:
        warnings = self._warnings(self._PRESETS)
        self.assertEqual(len(warnings), 1)
        self.assertIn("S-3B Stennis", warnings[0])

    def test_a_channel_carrying_both_bands_is_not_reported(self) -> None:
        self.assertEqual(self._warnings(self._PRESETS.replace('      "12": Stennis\n', "")), [])

    def test_a_mission_that_turns_presets_off_is_not_checked(self) -> None:
        self.assertEqual(self._warnings(self._PRESETS, "pipeline:\n  presets: false\n"), [])
