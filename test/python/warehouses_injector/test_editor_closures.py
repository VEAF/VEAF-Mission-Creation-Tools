"""A base the mission maker closed in the Mission Editor stays closed at the next build (#1122).

The build opens every base of a side declared in ``warehouses.yaml`` with no ``airports:`` list, and
``dynamicSpawn = false`` in the warehouses table cannot say "keep it closed": it is the editor's
default too (FIX-SCRATCH-MISSION-FINDINGS ticket 15). On a ``.miz`` the build produced, though, a base
it opened and that now says ``false`` was closed by hand — that is the choice ``extract`` records.
"""

from __future__ import annotations

import logging
from pathlib import Path

import pytest
from mission_tools.miz_tools import DcsMission
from ruamel.yaml import YAML
from warehouses_injector import record_editor_closures

_SENAKI = 23  # Caucasus airdrome ids, resolved through veaf_libs.dcs_airdromes
_KOBULETI = 24
_KUTAISI = 25
_BUILD_STAMP = 'a_do_script("VEAF_BUILD_VERSION = \\"6.29.0+364b26f\\"");a_do_script("env.info(\\"STATIC\\")");'


def _mission(airports: dict[int, tuple[str, bool]], *, built: bool = True) -> DcsMission:
    """A mission whose warehouses hold ``{id: (coalition, dynamicSpawn)}``, built by VEAF or not."""
    trig = {"actions": {1: _BUILD_STAMP if built else 'a_do_script("env.info(\\"hello\\")");'}}
    return DcsMission(
        file_path=Path("dummy.miz"),
        mission_content={"trig": trig, "coalition": {}},
        warehouses_content={
            "airports": {aid: {"coalition": side, "dynamicSpawn": open_} for aid, (side, open_) in airports.items()}
        },
        theatre_content="Caucasus",
    )


def _yaml(tmp_path: Path, text: str) -> Path:
    path = tmp_path / "warehouses.yaml"
    path.write_text(text, encoding="utf-8")
    return path


def _read(path: Path) -> dict:
    return YAML(typ="safe").load(path.read_text(encoding="utf-8")) or {}


class TestRecordEditorClosures:
    def test_a_base_closed_after_the_build_is_recorded(self, tmp_path: Path) -> None:
        path = _yaml(tmp_path, "blue:\n  defaults: {}\n")
        mission = _mission({_SENAKI: ("BLUE", True), _KOBULETI: ("BLUE", False)})

        closures = record_editor_closures(mission, path)

        assert closures.closed == ["Kobuleti"]
        assert _read(path)["blue"]["exclude_airports"] == ["Kobuleti"]

    def test_the_comments_of_the_file_survive(self, tmp_path: Path) -> None:
        path = _yaml(tmp_path, "# my bases\nblue:\n  defaults: {}  # all of them\n")
        record_editor_closures(_mission({_KOBULETI: ("BLUE", False)}), path)
        text = path.read_text(encoding="utf-8")
        assert "# my bases" in text
        assert "# all of them" in text

    def test_a_mission_the_build_did_not_produce_records_nothing(self, tmp_path: Path) -> None:
        """There ``false`` is the editor's default, not a choice: 12 missions would lose their slots."""
        path = _yaml(tmp_path, "blue:\n  defaults: {}\n")
        closures = record_editor_closures(_mission({_KOBULETI: ("BLUE", False)}, built=False), path)
        assert closures.closed == []
        assert "exclude_airports" not in _read(path)["blue"]

    def test_a_base_the_build_did_not_open_is_not_recorded(self, tmp_path: Path) -> None:
        """An `airports:` list that does not name the base: the build never opened it."""
        path = _yaml(tmp_path, "blue:\n  defaults: {}\n  airports:\n    Senaki-Kolkhi: {}\n")
        closures = record_editor_closures(_mission({_SENAKI: ("BLUE", True), _KOBULETI: ("BLUE", False)}), path)
        assert closures.closed == []
        assert "exclude_airports" not in _read(path)["blue"]

    def test_a_listed_base_closed_in_the_editor_is_recorded(self, tmp_path: Path) -> None:
        path = _yaml(tmp_path, "blue:\n  defaults: {}\n  airports:\n    Kobuleti: {}\n")
        closures = record_editor_closures(_mission({_KOBULETI: ("BLUE", False)}), path)
        assert closures.closed == ["Kobuleti"]

    def test_a_side_the_file_does_not_declare_is_left_alone(self, tmp_path: Path) -> None:
        """Declaring it would open every one of its bases at the next build."""
        path = _yaml(tmp_path, "blue:\n  defaults: {}\n")
        closures = record_editor_closures(_mission({_KOBULETI: ("RED", False)}), path)
        assert closures.closed == []
        assert "red" not in _read(path)

    def test_a_neutral_base_is_left_alone(self, tmp_path: Path) -> None:
        path = _yaml(tmp_path, "blue:\n  defaults: {}\n")
        closures = record_editor_closures(_mission({_KOBULETI: ("NEUTRAL", False)}), path)
        assert closures.closed == []

    def test_a_base_already_excluded_is_not_written_twice(self, tmp_path: Path) -> None:
        path = _yaml(tmp_path, "blue:\n  defaults: {}\n  exclude_airports:\n    - 24\n")
        closures = record_editor_closures(_mission({_KOBULETI: ("BLUE", False)}), path)
        assert closures.closed == []
        assert _read(path)["blue"]["exclude_airports"] == [24]

    def test_a_base_reopened_in_the_editor_leaves_the_exclusions(self, tmp_path: Path) -> None:
        path = _yaml(tmp_path, "blue:\n  defaults: {}\n  exclude_airports:\n    - Kobuleti\n    - Kutaisi\n")
        mission = _mission({_KOBULETI: ("BLUE", True), _KUTAISI: ("BLUE", False)})

        closures = record_editor_closures(mission, path)

        assert closures.reopened == ["Kobuleti"]
        assert _read(path)["blue"]["exclude_airports"] == ["Kutaisi"]

    def test_the_last_reopened_base_drops_the_key(self, tmp_path: Path) -> None:
        path = _yaml(tmp_path, "blue:\n  defaults: {}\n  exclude_airports:\n    - Kobuleti\n")
        record_editor_closures(_mission({_KOBULETI: ("BLUE", True)}), path)
        assert "exclude_airports" not in _read(path)["blue"]

    def test_a_base_with_no_name_on_the_theatre_is_recorded_by_id(self, tmp_path: Path) -> None:
        path = _yaml(tmp_path, "blue:\n  defaults: {}\n")
        record_editor_closures(_mission({9999: ("BLUE", False)}), path)
        assert _read(path)["blue"]["exclude_airports"] == [9999]

    def test_no_file_no_write(self, tmp_path: Path) -> None:
        closures = record_editor_closures(_mission({_KOBULETI: ("BLUE", False)}), tmp_path / "warehouses.yaml")
        assert closures.closed == []
        assert not (tmp_path / "warehouses.yaml").exists()

    def test_an_unchanged_file_is_not_rewritten(self, tmp_path: Path) -> None:
        path = _yaml(tmp_path, "blue:\n  defaults: {}\n")
        before = path.stat().st_mtime_ns
        record_editor_closures(_mission({_KOBULETI: ("BLUE", True)}), path)
        assert path.stat().st_mtime_ns == before
        assert list(tmp_path.iterdir()) == [path]

    def test_what_was_recorded_is_said(self, tmp_path: Path, caplog: pytest.LogCaptureFixture) -> None:
        path = _yaml(tmp_path, "blue:\n  defaults: {}\n")
        with caplog.at_level(logging.INFO):
            record_editor_closures(_mission({_KOBULETI: ("BLUE", False)}), path)
        assert any("Kobuleti" in record.getMessage() for record in caplog.records)
