"""``validate`` warns on assets shown to both sides and on diagnostics left on (FIX-OPEN-TRAINING-ALIGNMENT)."""

from pathlib import Path

from veaf_libs.mission_validator import (
    WARNING,
    _check_assets_sides,
    _check_diagnostics_left_on,
    validate_mission_folder,
)


def _mission(blue: list[str], red: list[str]) -> dict:
    """Build a mission table with one plane group per name on each side."""
    return {
        "coalition": {
            side: {"country": [{"plane": {"group": [{"name": name, "units": []} for name in names]}}]}
            for side, names in (("blue", blue), ("red", red))
        }
    }


def _assets(*entries: dict) -> dict:
    return {"modules": {"ASSETS": {"enabled": True, "assets": list(entries)}}}


class TestAssetsSides:
    def test_a_list_serving_both_sides_names_the_entries_without_coalition(self) -> None:
        config = _assets({"name": "Texaco"}, {"name": "Ivan", "coalition": "RED"})
        issues = _check_assets_sides(config, _mission(["Texaco"], ["Ivan"]))
        assert [i.level for i in issues] == [WARNING]
        assert "Texaco" in issues[0].message
        assert "Ivan" not in issues[0].message

    def test_every_entry_with_its_side_is_clean(self) -> None:
        config = _assets({"name": "Texaco", "coalition": "BLUE"}, {"name": "Ivan", "coalition": "RED"})
        assert _check_assets_sides(config, _mission(["Texaco"], ["Ivan"])) == []

    def test_a_one_sided_list_needs_no_coalition(self) -> None:
        config = _assets({"name": "Texaco"}, {"name": "Arco"})
        assert _check_assets_sides(config, _mission(["Texaco", "Arco"], ["Ivan"])) == []

    def test_a_bare_module_or_an_empty_mission_is_clean(self) -> None:
        assert _check_assets_sides({"modules": {"ASSETS": True}}, {}) == []
        assert _check_assets_sides({}, {}) == []


class TestDiagnosticsLeftOn:
    def test_on_warns(self) -> None:
        assert len(_check_diagnostics_left_on({"module_settings": {"veaf.Diagnostics": True}})) == 1

    def test_off_or_absent_is_clean(self) -> None:
        assert _check_diagnostics_left_on({"module_settings": {"veaf.Diagnostics": False}}) == []
        assert _check_diagnostics_left_on({}) == []


def test_validate_folder_runs_both_checks(tmp_path: Path) -> None:
    (tmp_path / "src" / "mission").mkdir(parents=True)
    (tmp_path / "mission.yaml").write_text(
        "modules:\n  ASSETS:\n    enabled: true\n    assets:\n      - name: Texaco\n      - name: Ivan\n"
        "module_settings:\n  veaf.Diagnostics: true\n",
        encoding="utf-8",
    )
    country = '{["country"]={[1]={["id"]=%d,["plane"]={["group"]={[1]={["name"]="%s",["units"]={}}}}}}}'
    table = f'{{["blue"]={country % (2, "Texaco")},["red"]={country % (0, "Ivan")}}}'
    (tmp_path / "src" / "mission" / "mission").write_text(f'mission = {{["coalition"]={table}}}', encoding="utf-8")
    messages = " ".join(i.message for i in validate_mission_folder(tmp_path))
    assert "veaf.Diagnostics" in messages
    assert "Texaco" in messages
