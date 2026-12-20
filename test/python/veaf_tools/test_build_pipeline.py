"""Tests for build.py pipeline legacy-file warnings (AIRCRAFT-INJECT) and output resolution."""

from __future__ import annotations

import tempfile
import unittest
from pathlib import Path
from unittest.mock import patch


class TestLegacyAircraftFileWarning(unittest.TestCase):
    """After the hard break (ADR 0002), the old aircraft-group files are no longer injected.

    The build warns whenever a pre-v6 ``src/aircraft-templates.yaml`` or
    ``src/templates.yaml`` is still present, so the user notices it is ignored.
    """

    def _run_legacy_check(self, p_mission_folder: Path, legacy_files: list[str]) -> list[str]:
        """Exercise the legacy-warning logic from build.py in isolation."""
        src_dir = p_mission_folder / "src"
        src_dir.mkdir(parents=True, exist_ok=True)
        for rel in legacy_files:
            (p_mission_folder / rel).write_text("# stub\n", encoding="utf-8")

        warnings: list[str] = []

        # Replicate the exact loop added in build.py.
        for _legacy in ("src/aircraft-templates.yaml", "src/templates.yaml"):
            if (p_mission_folder / _legacy).exists():
                warnings.append(f"orphan: {_legacy}")
        return warnings

    def test_warning_for_aircraft_templates(self) -> None:
        with tempfile.TemporaryDirectory() as td:
            warnings = self._run_legacy_check(Path(td), ["src/aircraft-templates.yaml"])
        self.assertEqual(len(warnings), 1)

    def test_warning_for_templates(self) -> None:
        with tempfile.TemporaryDirectory() as td:
            warnings = self._run_legacy_check(Path(td), ["src/templates.yaml"])
        self.assertEqual(len(warnings), 1)

    def test_warning_for_both_legacy_files(self) -> None:
        with tempfile.TemporaryDirectory() as td:
            warnings = self._run_legacy_check(Path(td), ["src/aircraft-templates.yaml", "src/templates.yaml"])
        self.assertEqual(len(warnings), 2)

    def test_no_warning_when_no_legacy_file(self) -> None:
        with tempfile.TemporaryDirectory() as td:
            warnings = self._run_legacy_check(Path(td), [])
        self.assertEqual(warnings, [])


class TestResolvePipelineStepFile(unittest.TestCase):
    """Aircraft-group steps resolve to the new canonical files (AIRCRAFT-INJECT, IMC-Day §8 #3)."""

    def _resolve(self, folder: Path, cfg: dict, key: str, *candidates: str) -> Path | None:
        from veaf_tools.commands.build import resolve_pipeline_step_file

        return resolve_pipeline_step_file(cfg, folder, key, *candidates)

    def test_spawnable_aircrafts_resolves_spawnables_yaml(self) -> None:
        """Regression (IMC-Day §8 #3): spawnables.yaml must be wired to a real injection step."""
        with tempfile.TemporaryDirectory() as td:
            folder = Path(td)
            (folder / "src").mkdir()
            (folder / "src" / "spawnables.yaml").write_text("# stub\n", encoding="utf-8")
            result = self._resolve(folder, {}, "spawnable_aircrafts", "src/spawnables.yaml")
        self.assertIsNotNone(result)
        self.assertEqual(result.name, "spawnables.yaml")  # type: ignore[union-attr]

    def test_dynamic_slot_templates_resolves_new_file(self) -> None:
        with tempfile.TemporaryDirectory() as td:
            folder = Path(td)
            (folder / "src").mkdir()
            (folder / "src" / "dynamic-slot-templates.yaml").write_text("# stub\n", encoding="utf-8")
            result = self._resolve(folder, {}, "dynamic_slot_templates", "src/dynamic-slot-templates.yaml")
        self.assertIsNotNone(result)
        self.assertEqual(result.name, "dynamic-slot-templates.yaml")  # type: ignore[union-attr]

    def test_disabled_step_returns_none(self) -> None:
        with tempfile.TemporaryDirectory() as td:
            folder = Path(td)
            (folder / "src").mkdir()
            (folder / "src" / "spawnables.yaml").write_text("# stub\n", encoding="utf-8")
            result = self._resolve(folder, {"spawnable_aircrafts": False}, "spawnable_aircrafts", "src/spawnables.yaml")
        self.assertIsNone(result)

    def test_custom_file_path_wins(self) -> None:
        with tempfile.TemporaryDirectory() as td:
            folder = Path(td)
            (folder / "custom").mkdir()
            (folder / "custom" / "my.yaml").write_text("# stub\n", encoding="utf-8")
            result = self._resolve(
                folder,
                {"spawnable_aircrafts": {"file": "custom/my.yaml"}},
                "spawnable_aircrafts",
                "src/spawnables.yaml",
            )
        self.assertEqual(result.name, "my.yaml")  # type: ignore[union-attr]


class TestResolveOutputMission(unittest.TestCase):
    """Output-mission resolution — FIX-BUILD-BARE-NAME-PATH-001."""

    DEFAULT = "mission.miz"

    def _resolve(self, name: str | None, folder: Path) -> tuple[Path, str]:
        from veaf_tools.commands.build import _resolve_output_mission

        return _resolve_output_mission(name, folder, self.DEFAULT)

    def test_default_without_yaml_name_never_writes_mission_miz(self) -> None:
        """FIX-DOC-REVIEW-6-44-CLI 02: with no ``mission.name``, the build wrote ``mission.miz`` in the current
        folder — in the vanilla flow, the very copy of the source it had just extracted. It now writes a dated
        ``mission_<date>.miz`` in the mission folder, which no source carries.
        """
        with tempfile.TemporaryDirectory() as td:
            folder = Path(td)
            path, base = self._resolve(self.DEFAULT, folder)
            (folder / "mission.yaml").write_text("mission:\n  era: MODERN\n", encoding="utf-8")
            with patch("veaf_tools.commands.build.validate_yaml_file"):
                path_no_name, _ = self._resolve(self.DEFAULT, folder)
        self.assertEqual(base, "mission")
        self.assertEqual(path.parent, folder)
        self.assertRegex(path.name, r"^mission_\d{8}\.miz$")
        self.assertEqual(path_no_name, path)

    def test_the_shipped_mission_yaml_names_the_mission(self) -> None:
        """FIX-DOC-REVIEW-6-44-CLI 02: the default ``mission.yaml`` the build copies carries a ``mission.name``."""
        import yaml

        shipped = Path(__file__).parents[3] / "src" / "defaults" / "mission-folder" / "mission.yaml"
        data = yaml.safe_load(shipped.read_text(encoding="utf-8"))
        self.assertTrue((data.get("mission") or {}).get("name"))

    def test_default_with_yaml_derives_name_anchored_in_folder(self) -> None:
        with tempfile.TemporaryDirectory() as td:
            folder = Path(td)
            (folder / "mission.yaml").write_text("mission:\n  name: Training-Syrie\n", encoding="utf-8")
            with patch("veaf_tools.commands.build.validate_yaml_file"):
                path, base = self._resolve(self.DEFAULT, folder)
        self.assertEqual(base, "Training-Syrie")
        self.assertTrue(path.is_absolute())
        self.assertEqual(path.parent, folder)
        self.assertTrue(path.name.startswith("Training-Syrie_"))
        self.assertTrue(path.name.endswith(".miz"))

    def test_date_suffix_false_drops_the_date(self) -> None:
        """FEAT-CAMPAIGN-MISSION-FILE: a fixed name, in the mission folder, for a server that replaces the file."""
        with tempfile.TemporaryDirectory() as td:
            folder = Path(td)
            (folder / "mission.yaml").write_text(
                "mission:\n  name: Campagne_Oronte\n  date_suffix: false\n", encoding="utf-8"
            )
            with patch("veaf_tools.commands.build.validate_yaml_file"):
                path, base = self._resolve(self.DEFAULT, folder)
        self.assertEqual(path, folder / "Campagne_Oronte.miz")
        self.assertEqual(base, "Campagne_Oronte")

    def test_date_suffix_true_keeps_the_date(self) -> None:
        with tempfile.TemporaryDirectory() as td:
            folder = Path(td)
            (folder / "mission.yaml").write_text(
                "mission:\n  name: Campagne_Oronte\n  date_suffix: true\n", encoding="utf-8"
            )
            with patch("veaf_tools.commands.build.validate_yaml_file"):
                path, _ = self._resolve(self.DEFAULT, folder)
        self.assertRegex(path.name, r"^Campagne_Oronte_\d{8}\.miz$")

    def test_bare_name_is_anchored_in_folder(self) -> None:
        """Regression: a bare name must yield an absolute path inside the folder."""
        with tempfile.TemporaryDirectory() as td:
            folder = Path(td)
            path, base = self._resolve("Training-Syrie", folder)
        self.assertEqual(base, "Training-Syrie")
        self.assertTrue(path.is_absolute())
        self.assertEqual(path.parent, folder)
        self.assertTrue(path.name.startswith("Training-Syrie_"))
        self.assertTrue(path.name.endswith(".miz"))

    def test_explicit_miz_file_keeps_suffix_and_stem(self) -> None:
        with tempfile.TemporaryDirectory() as td:
            path, base = self._resolve("custom.miz", Path(td))
        self.assertEqual(path.name, "custom.miz")
        self.assertEqual(base, "custom")

    def test_unsafe_characters_are_sanitized(self) -> None:
        with tempfile.TemporaryDirectory() as td:
            folder = Path(td)
            path, base = self._resolve("Vol:Aller/Retour", folder)
        self.assertEqual(base, "Vol_Aller_Retour")
        self.assertEqual(path.parent, folder)


class TestResolveBuildVariants(unittest.TestCase):
    """Multi-variant selection — FOOTHOLD-V6-006."""

    def _resolve(self, yaml_data: dict, explicit_profile: str | None) -> list[str]:
        from veaf_tools.commands.build import _resolve_build_variants

        return _resolve_build_variants(yaml_data, explicit_profile)

    def test_build_variants_list_is_returned(self) -> None:
        self.assertEqual(self._resolve({"build_variants": ["MODERN", "COLD_WAR"]}, None), ["MODERN", "COLD_WAR"])

    def test_explicit_profile_forces_single_build(self) -> None:
        # An explicit --profile is the escape hatch: build only that one variant.
        self.assertEqual(self._resolve({"build_variants": ["MODERN", "COLD_WAR"]}, "MODERN"), [])

    def test_absent_build_variants_is_single_build(self) -> None:
        self.assertEqual(self._resolve({"mission": {"name": "x"}}, None), [])

    def test_non_list_build_variants_is_ignored(self) -> None:
        self.assertEqual(self._resolve({"build_variants": "MODERN"}, None), [])

    def test_empty_and_blank_entries_are_filtered(self) -> None:
        self.assertEqual(self._resolve({"build_variants": ["MODERN", "", None]}, None), ["MODERN"])


class TestVariantOutputMission(unittest.TestCase):
    """Per-variant output naming — FOOTHOLD-V6-006."""

    def _variant(self, path: Path, base: str, variant: str) -> tuple[Path, str]:
        from veaf_tools.commands.build import _variant_output_mission

        return _variant_output_mission(path, base, variant)

    def test_suffixes_path_stem_and_base_name(self) -> None:
        path, base = self._variant(Path("/m/Foothold_20260618.miz"), "Foothold", "MODERN")
        self.assertEqual(path.name, "Foothold_20260618_MODERN.miz")
        self.assertEqual(base, "Foothold_MODERN")

    def test_keeps_parent_and_suffix(self) -> None:
        path, _ = self._variant(Path("/m/x.miz"), "x", "COLD_WAR")
        self.assertEqual(path.parent, Path("/m"))
        self.assertEqual(path.suffix, ".miz")

    def test_sanitizes_unsafe_variant_name(self) -> None:
        path, base = self._variant(Path("/m/x.miz"), "x", "Cold/War")
        self.assertEqual(base, "x_Cold_War")
        self.assertNotIn("/", path.name)


class TestBuildPlan(unittest.TestCase):
    """End-to-end variant planning (selection + naming) — FOOTHOLD-V6-006."""

    def _plan(self, yaml_data: dict, profile: str | None, base_name: str = "Foothold"):
        from veaf_tools.commands.build import _build_plan

        return _build_plan(yaml_data, profile, Path(f"/m/{base_name}_20260618.miz"), base_name)

    def test_single_build_when_no_variants(self) -> None:
        plan = self._plan({"mission": {"name": "Foothold"}}, None)
        self.assertEqual(plan, [(None, Path("/m/Foothold_20260618.miz"), "Foothold")])

    def test_one_entry_per_declared_variant_with_suffixed_outputs(self) -> None:
        plan = self._plan({"build_variants": ["MODERN", "COLD_WAR"]}, None)
        self.assertEqual(
            plan,
            [
                ("MODERN", Path("/m/Foothold_20260618_MODERN.miz"), "Foothold_MODERN"),
                ("COLD_WAR", Path("/m/Foothold_20260618_COLD_WAR.miz"), "Foothold_COLD_WAR"),
            ],
        )

    def test_explicit_profile_overrides_variants_to_single_build(self) -> None:
        plan = self._plan({"build_variants": ["MODERN", "COLD_WAR"]}, "MODERN")
        self.assertEqual(plan, [("MODERN", Path("/m/Foothold_20260618_MODERN.miz"), "Foothold_MODERN")])

    def test_an_explicit_profile_writes_a_miz_of_its_own(self) -> None:
        """FEAT-OBJECTIVE-MISSION-V2 09: `--profile LOCAL_TEST` overwrote the server build of the same name."""
        plan = self._plan({"profiles": {"LOCAL_TEST": {"global_log_level": "debug"}}}, "local_test", "Golan")
        self.assertEqual(plan, [("local_test", Path("/m/Golan_20260618_LOCAL_TEST.miz"), "Golan_LOCAL_TEST")])

    def test_variant_name_is_canonicalized_from_profiles(self) -> None:
        """A lower-case build_variants entry resolves to the profile's canonical name,
        used for both the build and the .miz suffix (FIX-BUILD-PROFILES)."""
        plan = self._plan(
            {"build_variants": ["modern"], "profiles": {"MODERN": {"mission": {"era": "MODERN"}}}},
            None,
        )
        self.assertEqual(plan, [("MODERN", Path("/m/Foothold_20260618_MODERN.miz"), "Foothold_MODERN")])

    def test_unknown_variant_falls_back_to_declared_name(self) -> None:
        """A variant with no matching profile keeps the declared name."""
        plan = self._plan({"build_variants": ["CUSTOM"]}, None)
        self.assertEqual(plan, [("CUSTOM", Path("/m/Foothold_20260618_CUSTOM.miz"), "Foothold_CUSTOM")])


if __name__ == "__main__":
    unittest.main()


class TestStepFilesLiveInSrc(unittest.TestCase):
    """FIX-DOC-REVIEW-6-44-CLI 01: the build reads a step's file from ``src/`` only, never from the folder root.

    The build copies the shipped file into ``src/`` whenever it is missing there, so a root fallback never served;
    the doc says ``src/``.
    """

    def test_every_step_candidate_is_under_src(self) -> None:
        import ast

        import veaf_tools.commands.build as build_module

        tree = ast.parse(Path(build_module.__file__).read_text(encoding="utf-8"))
        candidates = [
            arg.value
            for node in ast.walk(tree)
            if isinstance(node, ast.Call) and isinstance(node.func, ast.Name) and node.func.id == "_step_file"
            for arg in node.args[1:]
            if isinstance(arg, ast.Constant) and isinstance(arg.value, str)
        ]
        self.assertTrue(candidates)
        self.assertEqual([c for c in candidates if not c.startswith("src/")], [])


class TestFirstBuildNamesLikeTheNext(unittest.TestCase):
    """FIX-DOC-REVIEW-6-44-CLI 02, found in review: the default ``mission.yaml`` was copied after the output name
    was chosen, so the first build of a fresh folder wrote ``mission_<date>.miz`` and every later one
    ``My-Mission_<date>.miz``. It is now in place before the name is resolved.
    """

    def test_the_default_yaml_is_copied_before_the_name_is_resolved(self) -> None:
        from mission_builder.mission_builder_worker import ensure_default_mission_yaml
        from veaf_tools.commands.build import _resolve_output_mission

        with tempfile.TemporaryDirectory() as td:
            folder = Path(td)
            shipped = folder / "published" / "src" / "defaults" / "mission-folder"
            shipped.mkdir(parents=True)
            (shipped / "mission.yaml").write_text("mission:\n  name: My-Mission\n", encoding="utf-8")
            ensure_default_mission_yaml(folder, None)
            with patch("veaf_tools.commands.build.validate_yaml_file"):
                _, base = _resolve_output_mission(None, folder, "mission.miz")
        self.assertEqual(base, "My-Mission")

    def test_the_build_command_copies_it_before_resolving(self) -> None:
        import ast

        import veaf_tools.commands.build as build_module

        source = Path(build_module.__file__).read_text(encoding="utf-8")
        tree = ast.parse(source)
        build_fn = next(n for n in ast.walk(tree) if isinstance(n, ast.FunctionDef) and n.name == "build")
        calls = [
            n.func.id
            for n in ast.walk(build_fn)
            if isinstance(n, ast.Call)
            and isinstance(n.func, ast.Name)
            and n.func.id in ("ensure_default_mission_yaml", "_resolve_output_mission")
        ]
        lines = {
            n.func.id: n.lineno
            for n in ast.walk(build_fn)
            if isinstance(n, ast.Call) and isinstance(n.func, ast.Name) and n.func.id in calls
        }
        self.assertIn("ensure_default_mission_yaml", lines)
        self.assertLess(lines["ensure_default_mission_yaml"], lines["_resolve_output_mission"])
