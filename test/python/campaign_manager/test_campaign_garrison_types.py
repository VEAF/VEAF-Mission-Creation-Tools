"""The garrison and air-defence tables a campaign declares (FEAT-CAMPAIGN-CHAINED-MISSIONS ticket 05).

`garrison_types` lets a campaign give a side Western or Israeli equipment: the tools check every name against what the
runtime can spawn and write the tables into the mission's campaign data, where a small Lua piece replaces the ones the
runtime draws from.
"""

from __future__ import annotations

import copy
from pathlib import Path
from typing import Any

import pytest
import yaml
from campaign_fixture import VALID, mission_template
from campaign_manager.campaign_manager import initial_state, parse_campaign
from campaign_manager.models import CampaignDefinition
from campaign_manager.next_mission import DATA_FILE, prepare_next_mission
from veaf_libs.i18n import t
from veaf_libs.mission_validator import ERROR, ValidationIssue

GOOD: dict[str, Any] = {
    "red": {
        "armor": {1: ["M-113"], 5: ["Merkava_Mk4", "M-1 Abrams"]},
        "infantry_ifv": {0: ["Land_Rover_109_S3"]},
        "infantry": ["Soldier M4 GRG"],
        "long_range_sam": ["patriot"],
        "medium_range_sam": ["hawk", "nasams"],
        "air_defense_like": "blue",
    }
}


def _parse(block: Any = None, persistent: bool = True) -> tuple[CampaignDefinition | None, list[ValidationIssue]]:
    raw = copy.deepcopy(VALID)
    if persistent:
        raw["campaign"].update({"mode": "persistent", "objectives": [{"capture": ["Senaki"]}]})
    if block is not None:
        raw["garrison_types"] = copy.deepcopy(block)
    return parse_campaign(raw)


def _errors(issues: list[ValidationIssue]) -> list[str]:
    return [issue.message for issue in issues if issue.level == ERROR]


class TestReadingTheBlock:
    def test_a_campaign_without_it_declares_none(self) -> None:
        campaign, issues = _parse()
        assert campaign is not None and campaign.garrison_types == {} and issues == []

    def test_a_good_block_is_read_as_it_is(self) -> None:
        campaign, issues = _parse(GOOD)
        assert campaign is not None, issues
        assert campaign.garrison_types == GOOD

    def test_an_episodic_campaign_is_warned_that_it_is_ignored(self) -> None:
        campaign, issues = _parse(GOOD, persistent=False)
        assert campaign is not None
        assert [i.message for i in issues] == [t("campaign.issue.garrison_types_persistent_only")]

    def test_a_unit_the_runtime_cannot_spawn_is_refused(self) -> None:
        campaign, issues = _parse({"red": {"armor": {5: ["Merkava_Mk99"]}}})
        assert campaign is None
        assert t("campaign.issue.garrison_types_unknown", where="red.armor", name="Merkava_Mk99") in _errors(issues)

    @pytest.mark.parametrize(
        ("table", "name"),
        [
            ("armor", "UH-1H"),
            ("armor", "LHA_Tarawa"),
            ("armor", "HQ-7_LN_SP"),
            ("armor", "Soldier M4 GRG"),
            ("armor", "tarawa"),
            ("infantry_ifv", "UH-1H"),
            ("infantry", "M-1 Abrams"),
        ],
    )
    def test_a_unit_of_another_category_is_refused_in_the_table(self, table: str, name: str) -> None:
        block = {"red": {table: ["x"] if table == "infantry" else {1: ["x"]}}}
        if table == "infantry":
            block["red"][table] = [name]
        else:
            block["red"][table] = {1: [name]}
        campaign, issues = _parse(block)
        assert campaign is None
        assert t("campaign.issue.garrison_types_unknown", where=f"red.{table}", name=name) in _errors(issues)

    def test_a_battery_that_is_no_group_alias_is_refused(self) -> None:
        # a unit type is no battery: the runtime asks `veafUnits.findGroup` for it
        campaign, issues = _parse({"red": {"long_range_sam": ["Merkava_Mk4"]}})
        assert campaign is None
        expected = t("campaign.issue.garrison_types_unknown", where="red.long_range_sam", name="Merkava_Mk4")
        assert expected in _errors(issues)

    def test_a_group_alias_is_no_unit(self) -> None:
        campaign, issues = _parse({"red": {"infantry": ["patriot"]}})
        assert campaign is None
        assert t("campaign.issue.garrison_types_unknown", where="red.infantry", name="patriot") in _errors(issues)

    @pytest.mark.parametrize(
        "block",
        [
            ["red"],
            {"red": ["armor"]},
            {"red": {"armor": ["Merkava_Mk4"]}},
            {"red": {"armor": {0: ["Merkava_Mk4"]}}},
            {"red": {"armor": {6: ["Merkava_Mk4"]}}},
            {"red": {"armor": {"high": ["Merkava_Mk4"]}}},
            {"red": {"armor": {5: []}}},
            {"red": {"infantry": "Soldier M4 GRG"}},
            {"red": {"long_range_sam": []}},
            {"red": {"air_defense_like": "red"}},
            {"red": {"air_defense_like": "green"}},
        ],
    )
    def test_a_block_of_the_wrong_shape_is_refused(self, block: Any) -> None:
        campaign, issues = _parse(block)
        assert campaign is None
        assert _errors(issues)

    def test_an_unknown_side_or_table_is_refused(self) -> None:
        campaign, issues = _parse({"green": {"armor": {5: ["Merkava_Mk4"]}}})
        assert campaign is None
        assert t("campaign.issue.garrison_types_unknown_key", where="green") in _errors(issues)
        campaign, issues = _parse({"red": {"tanks": {5: ["Merkava_Mk4"]}}})
        assert campaign is None
        assert t("campaign.issue.garrison_types_unknown_key", where="red.tanks") in _errors(issues)

    def test_the_infantry_ifv_table_has_a_level_zero_and_armour_has_not(self) -> None:
        campaign, _ = _parse({"red": {"infantry_ifv": {0: ["Land_Rover_109_S3"]}}})
        assert campaign is not None
        campaign, _ = _parse({"red": {"armor": {0: ["M-113"]}}})
        assert campaign is None


class TestWrittenIntoTheMission:
    def test_the_tables_reach_the_mission_data(self, tmp_path: Path) -> None:
        mission_template(tmp_path)
        campaign, issues = _parse(GOOD)
        assert campaign is not None, issues
        prepare_next_mission(campaign, initial_state(campaign), tmp_path, tmp_path / "m1")
        data = yaml.safe_load((tmp_path / "m1" / DATA_FILE).read_text(encoding="utf-8"))
        assert data["garrison_types"] == GOOD

    def test_a_campaign_without_the_block_writes_none(self, tmp_path: Path) -> None:
        mission_template(tmp_path)
        campaign, _ = _parse()
        assert campaign is not None
        prepare_next_mission(campaign, initial_state(campaign), tmp_path, tmp_path / "m1")
        data = yaml.safe_load((tmp_path / "m1" / DATA_FILE).read_text(encoding="utf-8"))
        assert "garrison_types" not in data
