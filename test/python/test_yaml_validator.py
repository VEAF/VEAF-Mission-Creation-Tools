"""Unit tests for veaf_libs.yaml_validator."""

from __future__ import annotations

import tempfile
import unittest
from pathlib import Path
from unittest.mock import patch

import typer
from veaf_libs.yaml_validator import _hint_key, validate_yaml_file


class TestHintKey(unittest.TestCase):
    def test_tab_character(self) -> None:
        self.assertEqual(_hint_key("found character '\t' that cannot start any token"), "yaml.error.hint.tab")

    def test_cannot_start_any_token(self) -> None:
        self.assertEqual(_hint_key("cannot start any token"), "yaml.error.hint.tab")

    def test_missing_colon(self) -> None:
        self.assertEqual(_hint_key("could not find expected ':'"), "yaml.error.hint.colon")

    def test_block_mapping(self) -> None:
        self.assertEqual(
            _hint_key("expected <block end>, but found '<block mapping start>'"), "yaml.error.hint.indentation"
        )

    def test_block_end(self) -> None:
        self.assertEqual(_hint_key("expected <block end>"), "yaml.error.hint.indentation")

    def test_block_sequence(self) -> None:
        self.assertEqual(_hint_key("while parsing a block sequence"), "yaml.error.hint.indentation")

    def test_generic_fallback(self) -> None:
        self.assertEqual(_hint_key("something completely unexpected"), "yaml.error.hint.generic")


class TestValidateYamlFile(unittest.TestCase):
    def setUp(self) -> None:
        self._tmp = tempfile.TemporaryDirectory()

    def tearDown(self) -> None:
        self._tmp.cleanup()

    def _write(self, content: str) -> Path:
        f = tempfile.NamedTemporaryFile(mode="w", suffix=".yaml", delete=False, encoding="utf-8", dir=self._tmp.name)
        f.write(content)
        f.close()
        return Path(f.name)

    def test_valid_yaml_passes(self) -> None:
        path = self._write("key: value\nother: 42\n")
        validate_yaml_file(path)  # must not raise

    def test_indentation_error_calls_logger(self) -> None:
        path = self._write("parent:\n  child: 1\n   bad: 2\n")
        with patch("veaf_libs.yaml_validator.logger") as mock_log:
            mock_log.error.side_effect = typer.Abort()
            with self.assertRaises(typer.Abort):
                validate_yaml_file(path)
            args = mock_log.error.call_args[0][0]
            self.assertIn("yaml.error.hint.indentation", _hint_key("expected <block end>"))
            self.assertIn(path.name, args)

    def test_tab_error_calls_logger(self) -> None:
        path = self._write("key: value\n\tchild: bad\n")
        with patch("veaf_libs.yaml_validator.logger") as mock_log:
            mock_log.error.side_effect = typer.Abort()
            with self.assertRaises(typer.Abort):
                validate_yaml_file(path)
            args = mock_log.error.call_args[0][0]
            self.assertIn(path.name, args)

    def test_error_message_contains_line_number(self) -> None:
        path = self._write("key: value\n  bad_indent: 1\n    worse: 2\n")
        with patch("veaf_libs.yaml_validator.logger") as mock_log:
            mock_log.error.side_effect = typer.Abort()
            with self.assertRaises(typer.Abort):
                validate_yaml_file(path)
            args = mock_log.error.call_args[0][0]
            # line number must appear in the message
            self.assertRegex(args, r"\d+")


class TestValidateModulesSemantics(unittest.TestCase):
    """MODULES-UNIFY-006 — semantic validation of the modules: block."""

    def _patched(self):  # type: ignore[no-untyped-def]
        from veaf_libs.yaml_validator import validate_modules_semantics

        patcher = patch("veaf_libs.yaml_validator.logger")
        mock_log = patcher.start()
        self.addCleanup(patcher.stop)
        mock_log.error.side_effect = typer.Abort()
        return mock_log, validate_modules_semantics

    def test_valid_modules_pass(self) -> None:
        mock_log, fn = self._patched()
        fn({"modules": {"RADIO": True, "MIST": True}})
        mock_log.error.assert_not_called()

    def test_unknown_module_is_error(self) -> None:
        mock_log, fn = self._patched()
        with self.assertRaises(typer.Abort):
            fn({"modules": {"FOOBAR": True}})
        self.assertIn("FOOBAR", mock_log.error.call_args[0][0])

    def test_a_retired_module_is_a_warning_naming_the_release(self) -> None:
        # HERCULES left in 6.18.0 while `hercules: false` sat in every Foothold mission.yaml: as an
        # unknown key it failed `validate` on all ten, for a line that switched nothing on.
        mock_log, fn = self._patched()
        fn({"modules": {"hercules": False}})
        mock_log.error.assert_not_called()
        warning = mock_log.warning.call_args[0][0]
        self.assertIn("hercules", warning)
        self.assertIn("6.18.0", warning)

    def test_aien_is_a_retired_module(self) -> None:
        # CHORE-REMOVE-AIEN: seven Open Trainings carry `AIEN: true`, every scaffolded mission `AIEN: false`.
        for value in (True, False):
            mock_log, fn = self._patched()
            fn({"modules": {"AIEN": value}})
            mock_log.error.assert_not_called()
            warning = mock_log.warning.call_args[0][0]
            self.assertIn("AIEN", warning)
            self.assertIn("6.44.0", warning)

    def test_removed_external_modules_section_is_error(self) -> None:
        mock_log, fn = self._patched()
        with self.assertRaises(typer.Abort):
            fn({"external_modules": {"skynet": {}}})

    def test_removed_qra_section_is_error(self) -> None:
        mock_log, fn = self._patched()
        with self.assertRaises(typer.Abort):
            fn({"qra": {"definitions": []}})

    def test_wrong_module_value_type_is_error(self) -> None:
        mock_log, fn = self._patched()
        with self.assertRaises(typer.Abort):
            fn({"modules": {"RADIO": [1, 2, 3]}})

    def test_bad_enabled_type_is_error(self) -> None:
        mock_log, fn = self._patched()
        with self.assertRaises(typer.Abort):
            fn({"modules": {"RADIO": {"enabled": "yes"}}})

    def test_bad_settings_type_is_error(self) -> None:
        # CSAR, not CTLD: CTLD rejects `settings:` outright now, whatever its type.
        mock_log, fn = self._patched()
        with self.assertRaises(typer.Abort):
            fn({"modules": {"CSAR": {"enabled": True, "settings": True}}})

    def test_ctld_settings_is_error_even_when_well_formed(self) -> None:
        """CTLD 2 is configured in ctld-config.yaml — anything here is silently dropped.

        An error rather than a warning: the v1 channel accepted these keys and then let
        the VEAF init wrapper overwrite half of them, with no message at all. Failing
        loudly is the whole point of moving the configuration out (ADR 0016).
        """
        mock_log, fn = self._patched()
        with self.assertRaises(typer.Abort):
            fn({"modules": {"CTLD": {"enabled": True, "settings": {"hoverPickup": True}}}})

    def test_ctld_without_settings_is_accepted(self) -> None:
        mock_log, fn = self._patched()
        fn({"modules": {"CTLD": {"enabled": True}}})
        mock_log.error.assert_not_called()

    def test_manage_logistics_is_accepted(self) -> None:
        """The one key CTLD reads here besides its on/off flag (FEAT-CTLD-AUTO-LOGISTICS)."""
        mock_log, fn = self._patched()
        fn({"modules": {"CTLD": {"enabled": True, "manage_logistics": False}}})
        mock_log.error.assert_not_called()

    def test_manage_logistics_must_be_a_boolean(self) -> None:
        """`manage_logistics: "yes"` is truthy in Python and means nothing in YAML — say so."""
        mock_log, fn = self._patched()
        with self.assertRaises(typer.Abort):
            fn({"modules": {"CTLD": {"enabled": True, "manage_logistics": "yes"}}})

    def test_airbase_logistics_keys_are_accepted(self) -> None:
        """The opt-out and its three numbers, beside manage_logistics (FEAT-CTLD-AIRBASE-LOGISTICS)."""
        mock_log, fn = self._patched()
        fn(
            {
                "modules": {
                    "CTLD": {
                        "enabled": True,
                        "manage_airbase_logistics": False,
                        "airbase_logistics_radius": 300,
                        "airbase_occupation_radius": 2500,
                        "airbase_logistics_tick": 60,
                    }
                }
            }
        )
        mock_log.error.assert_not_called()

    def test_manage_airbase_logistics_must_be_a_boolean(self) -> None:
        """A string "false" is truthy in Lua and would silently enable the feature — reject it."""
        mock_log, fn = self._patched()
        with self.assertRaises(typer.Abort):
            fn({"modules": {"CTLD": {"enabled": True, "manage_airbase_logistics": "false"}}})

    def test_airbase_logistics_number_must_be_a_number(self) -> None:
        mock_log, fn = self._patched()
        with self.assertRaises(typer.Abort):
            fn({"modules": {"CTLD": {"enabled": True, "airbase_logistics_radius": "250"}}})

    def test_airbase_logistics_number_rejects_a_boolean(self) -> None:
        """A bool is an int in Python, so `true` must not slip through an isinstance(int) check."""
        mock_log, fn = self._patched()
        with self.assertRaises(typer.Abort):
            fn({"modules": {"CTLD": {"enabled": True, "airbase_logistics_tick": True}}})

    def test_airbase_logistics_number_must_be_positive(self) -> None:
        """A 0 is truthy in Lua, so it would not fall back to the default; negatives mean nothing."""
        for number_key in ("airbase_logistics_radius", "airbase_occupation_radius", "airbase_logistics_tick"):
            for bad in (0, -30, -0.5):
                with self.subTest(key=number_key, value=bad):
                    mock_log, fn = self._patched()
                    with self.assertRaises(typer.Abort):
                        fn({"modules": {"CTLD": {"enabled": True, number_key: bad}}})

    def test_airbase_logistics_number_accepts_a_positive_float(self) -> None:
        mock_log, fn = self._patched()
        fn({"modules": {"CTLD": {"enabled": True, "airbase_logistics_tick": 0.5}}})
        mock_log.error.assert_not_called()

    def test_unknown_init_param_is_warning_not_error(self) -> None:
        mock_log, fn = self._patched()
        fn({"modules": {"RADIO": {"init": {"bogus": True}}}})
        mock_log.error.assert_not_called()
        mock_log.warning.assert_called_once()

    def test_known_init_param_no_warning(self) -> None:
        mock_log, fn = self._patched()
        fn({"modules": {"RADIO": {"init": {"help_menus": True}}}})
        mock_log.warning.assert_not_called()


class TestUnknownLogLevel(unittest.TestCase):
    """A misspelled logLevel is ignored by the runtime: say so at build time."""

    def _warnings(self, level: str) -> list[str]:
        from veaf_libs.yaml_validator import collect_module_issues

        return collect_module_issues({"modules": {"SPAWN": {"logLevel": level}}})[1]

    def test_a_misspelled_level_is_reported(self) -> None:
        warnings = self._warnings("tarce")
        self.assertEqual(len(warnings), 1)
        self.assertIn("tarce", warnings[0])

    def test_known_levels_in_any_case_are_silent(self) -> None:
        for level in ("trace", "DEBUG", "Info", "warning", "error"):
            self.assertEqual(self._warnings(level), [], level)


class TestUnknownQraKey(unittest.TestCase):
    """FIX-QRA-COMMANDS-AND-OFFSET: a QRA key the generator does not read did nothing, silently."""

    def _warnings(self, definition: dict) -> list[str]:
        from veaf_libs.yaml_validator import collect_module_issues

        _, warnings = collect_module_issues({"modules": {"QRA": {"definitions": [definition]}}})
        return warnings

    def test_a_key_the_generator_does_not_read_is_reported(self) -> None:
        warnings = self._warnings({"name": "QRA-Nord", "coalition": "RED", "respawn_radius": 5000})
        self.assertEqual(len(warnings), 1)
        self.assertIn("respawn_radius", warnings[0])
        self.assertIn("QRA-Nord", warnings[0])

    def test_an_unknown_logistics_key_is_reported(self) -> None:
        warnings = self._warnings({"name": "QRA-Nord", "logistics": {"groups_available": 4, "stock": 2}})
        self.assertEqual(len(warnings), 1)
        self.assertIn("stock", warnings[0])

    def test_a_logistics_that_is_not_a_mapping_is_reported(self) -> None:
        warnings = self._warnings({"name": "QRA-Nord", "logistics": 4})
        self.assertEqual(len(warnings), 1)
        self.assertIn("logistics", warnings[0])

    def test_every_known_key_is_silent(self) -> None:
        from veaf_libs.lua_config_generator import QRA_DEFINITION_KEYS

        self.assertEqual(self._warnings(dict.fromkeys(QRA_DEFINITION_KEYS, None)), [])


if __name__ == "__main__":
    unittest.main()
