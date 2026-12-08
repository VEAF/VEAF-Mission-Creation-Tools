"""Chained persistent missions: sectors, bridgehead and `campaign next --result` (FEAT-CAMPAIGN-CHAINED-MISSIONS 03).

A campaign with `sectors` declares its whole theatre once. Each sector is one persistent mission, built from a view of
the campaign: its zones plus a bridgehead of two to four zones of the sectors before it, which start on the players'
side. The registry (what the finished missions did) says which sector is being built.
"""

from __future__ import annotations

import copy
from pathlib import Path
from typing import Any

import pytest
import yaml
from campaign_fixture import VALID, mission_template
from campaign_manager.campaign_manager import parse_campaign
from campaign_manager.campaign_worker import CampaignWorker
from campaign_manager.models import CampaignDefinition
from campaign_manager.registry import REGISTRY_FILE, RESULT_KEYWORD, load_registry
from campaign_manager.sectors import mission_view
from veaf_libs.i18n import t
from veaf_libs.mission_validator import ERROR, WARNING, ValidationIssue

SECTORS: list[dict[str, Any]] = [
    {"name": "Coast", "zones": ["Kobuleti", "Senaki", "Poti works"], "objectives": [{"capture": ["Senaki"]}]},
    {
        "name": "North",
        "zones": ["Gudauta depot"],
        "bridgehead": ["Kobuleti", "Senaki"],
        "objectives": [{"destroy": {"zone": "Gudauta depot", "kind": "factory"}}],
    },
]


def _raw(sectors: Any = None, **head: Any) -> dict[str, Any]:
    raw = copy.deepcopy(VALID)
    raw["campaign"].update({"mode": "persistent", "objectives": [], "missions": 2, **head})
    raw["sectors"] = copy.deepcopy(SECTORS if sectors is None else sectors)
    for zone in raw["zones"]:
        if zone["name"] == "Gudauta depot":
            zone["kind"] = "factory"
    # each mission holds an enemy factory (ticket 04)
    raw["zones"].append(
        {"name": "Poti works", "at": {"lat": 42.2, "lon": 41.7}, "size": "outpost", "side": "red", "kind": "factory"}
    )
    raw["connections"].append(["Senaki", "Poti works"])
    return raw


def _parse(sectors: Any = None, **head: Any) -> tuple[CampaignDefinition | None, list[ValidationIssue]]:
    return parse_campaign(_raw(sectors, **head))


def _campaign(sectors: Any = None, **head: Any) -> CampaignDefinition:
    campaign, issues = _parse(sectors, **head)
    assert campaign is not None, issues
    return campaign


def _errors(issues: list[ValidationIssue]) -> list[str]:
    return [issue.message for issue in issues if issue.level == ERROR]


class TestTheSectors:
    def test_a_chain_is_read(self) -> None:
        campaign = _campaign()
        assert [sector.name for sector in campaign.sectors] == ["Coast", "North"]
        assert campaign.sectors[1].bridgehead == ("Kobuleti", "Senaki")
        assert campaign.missions == 2

    def test_a_campaign_without_sectors_has_none(self) -> None:
        raw = copy.deepcopy(VALID)
        raw["campaign"]["mode"] = "persistent"
        raw["campaign"]["objectives"] = [{"capture": ["Senaki"]}]
        campaign, _ = parse_campaign(raw)
        assert campaign is not None and campaign.sectors == ()

    def test_an_episodic_campaign_has_no_sectors(self) -> None:
        raw = _raw()
        raw["campaign"]["mode"] = "episodic"
        campaign, issues = parse_campaign(raw)
        assert campaign is None
        assert t("campaign.issue.sectors_persistent_only") in _errors(issues)

    def test_the_missions_count_is_the_number_of_sectors(self) -> None:
        campaign, issues = _parse(missions=5)
        assert campaign is None
        assert t("campaign.issue.sectors_missions", missions=5, sectors=2) in _errors(issues)

    def test_objectives_belong_to_a_sector_not_the_top(self) -> None:
        campaign, issues = _parse(objectives=[{"capture": ["Senaki"]}])
        assert campaign is None
        assert t("campaign.issue.objectives_in_sectors") in _errors(issues)

    @pytest.mark.parametrize("bad", [[], "Coast", [{"zones": ["Kobuleti"]}], [{"name": "A", "zones": []}]])
    def test_a_malformed_list_is_refused(self, bad: Any) -> None:
        campaign, issues = _parse(bad)
        assert campaign is None
        assert _errors(issues)

    def test_a_zone_in_two_sectors_is_refused(self) -> None:
        sectors = copy.deepcopy(SECTORS)
        sectors[1]["zones"].append("Senaki")
        campaign, issues = _parse(sectors)
        assert campaign is None
        assert t("campaign.issue.sector_zone_twice", sector="North", zone="Senaki", other="Coast") in _errors(issues)

    def test_an_unknown_zone_is_refused(self) -> None:
        sectors = copy.deepcopy(SECTORS)
        sectors[0]["zones"].append("Atlantis")
        campaign, issues = _parse(sectors)
        assert campaign is None
        assert t("campaign.issue.sector_unknown_zone", sector="Coast", zone="Atlantis") in _errors(issues)

    @pytest.mark.parametrize("bridgehead", [["Kobuleti"], ["Kobuleti", "Senaki", "Kobuleti", "Senaki", "Kobuleti"]])
    def test_a_bridgehead_has_two_to_four_zones(self, bridgehead: list[str]) -> None:
        sectors = copy.deepcopy(SECTORS)
        sectors[1]["bridgehead"] = bridgehead
        campaign, issues = _parse(sectors)
        assert campaign is None
        size = t("campaign.issue.bridgehead_size", sector="North", count=len(bridgehead), low=2, high=4)
        assert size in _errors(issues)

    def test_a_later_sector_needs_a_bridgehead(self) -> None:
        sectors = copy.deepcopy(SECTORS)
        del sectors[1]["bridgehead"]
        campaign, issues = _parse(sectors)
        assert campaign is None
        assert t("campaign.issue.bridgehead_size", sector="North", count=0, low=2, high=4) in _errors(issues)

    def test_the_first_sector_has_no_bridgehead(self) -> None:
        sectors = copy.deepcopy(SECTORS)
        sectors[0]["bridgehead"] = ["Kobuleti", "Senaki"]
        campaign, issues = _parse(sectors)
        assert campaign is None
        assert t("campaign.issue.first_sector_bridgehead", sector="Coast") in _errors(issues)

    def test_a_bridgehead_comes_from_the_sectors_before(self) -> None:
        sectors = copy.deepcopy(SECTORS)
        sectors[1]["bridgehead"] = ["Kobuleti", "Gudauta depot"]
        campaign, issues = _parse(sectors)
        assert campaign is None
        assert t("campaign.issue.bridgehead_not_earlier", sector="North", zone="Gudauta depot") in _errors(issues)

    def test_an_objective_outside_its_mission_is_refused(self) -> None:
        sectors = copy.deepcopy(SECTORS)
        sectors[0]["objectives"] = [{"destroy": {"zone": "Gudauta depot", "kind": "factory"}}]
        campaign, issues = _parse(sectors)
        assert campaign is None
        assert t("campaign.issue.objective_outside_sector", sector="Coast", zone="Gudauta depot") in _errors(issues)

    def test_an_objective_on_no_zone_is_refused(self) -> None:
        sectors = copy.deepcopy(SECTORS)
        sectors[0]["objectives"] = [{"capture": ["Nowhere"]}]
        campaign, issues = _parse(sectors)
        assert campaign is None
        assert _errors(issues)

    def test_a_zone_in_no_sector_is_a_warning(self) -> None:
        raw = _raw()
        raw["zones"].append({"name": "Sukhumi", "at": {"lat": 43.0, "lon": 41.0}, "size": "outpost", "side": "red"})
        raw["connections"].append(["Gudauta depot", "Sukhumi"])
        campaign, issues = parse_campaign(raw)
        assert campaign is not None, issues
        warnings = [i.message for i in issues if i.level == WARNING]
        assert t("campaign.issue.zone_in_no_sector", zone="Sukhumi") in warnings

    def test_a_large_sector_is_a_warning(self) -> None:
        raw = _raw()
        names = [f"Z{i}" for i in range(15)]
        raw["zones"] += [
            {"name": n, "at": {"lat": 43.0 + i * 0.01, "lon": 41.0}, "size": "outpost", "side": "red"}
            for i, n in enumerate(names)
        ]
        raw["connections"] += [["Gudauta depot", names[0]], *([a, b] for a, b in zip(names, names[1:], strict=False))]
        raw["sectors"][1]["zones"] += names
        campaign, issues = parse_campaign(raw)
        assert campaign is not None
        warnings = [i.message for i in issues if i.level == WARNING]
        assert t("campaign.issue.sector_large", sector="North", count=16, limit=14) in warnings


class TestTheMissionView:
    def test_the_first_mission_holds_its_own_zones_only(self) -> None:
        view = mission_view(_campaign(), 1)
        assert [zone.name for zone in view.zones] == ["Kobuleti", "Senaki", "Poti works"]
        assert view.connections == (("Kobuleti", "Senaki"), ("Senaki", "Poti works"))
        assert view.sectors == ()
        assert [o.zones for o in view.objectives] == [("Senaki",)]

    def test_the_second_mission_adds_the_bridgehead_as_the_players_side(self) -> None:
        view = mission_view(_campaign(), 2)
        assert [zone.name for zone in view.zones] == ["Kobuleti", "Senaki", "Gudauta depot"]
        sides = {zone.name: zone.side for zone in view.zones}
        assert sides == {"Kobuleti": "blue", "Senaki": "blue", "Gudauta depot": "red"}
        assert [o.kind for o in view.objectives] == ["destroy"]

    def test_a_bridgehead_zone_draws_a_garrison_of_the_players_side(self) -> None:
        senaki = next(zone for zone in mission_view(_campaign(), 2).zones if zone.name == "Senaki")
        assert senaki.garrison is None

    def test_the_mission_file_carries_the_mission_number(self) -> None:
        campaign = _campaign(mission_file="Campagne_Israel")
        assert mission_view(campaign, 2).mission_file == "Campagne_Israel_02"

    def test_no_such_mission(self) -> None:
        with pytest.raises(IndexError):
            mission_view(_campaign(), 3)


def _result(tmp_path: Path, mission: int, outcome: str = "victory", name: str = "persistent.result") -> Path:
    text = (
        f'return {{["campaign"]="Caucasus Front",["mission"]={mission},["outcome"]="{outcome}",["player_side"]="blue",'
        '["zones_held"]={"Kobuleti","Senaki"},["owners"]={["Kobuleti"]="blue",["Senaki"]="blue"},'
        '["factories_destroyed"]={},["depots_destroyed"]={},["objectives"]={}}\n' + RESULT_KEYWORD + "\n"
    )
    path = tmp_path / name
    path.write_text(text, encoding="utf-8", newline="\n")
    return path


@pytest.fixture
def folder(tmp_path: Path) -> Path:
    campaign = tmp_path / "campaign"
    campaign.mkdir()
    mission_template(campaign)
    (campaign / "campaign.yaml").write_text(yaml.safe_dump(_raw(), sort_keys=False), encoding="utf-8")
    return campaign


def _next(folder: Path, result: Path | None = None) -> tuple[list[ValidationIssue], Any]:
    return CampaignWorker(folder).next(result=result)


class TestCampaignNextThroughTheChain:
    def test_the_first_mission_is_built_without_a_state_file_nor_a_result(self, folder: Path) -> None:
        issues, report = _next(folder)
        assert _errors(issues) == []
        assert report is not None and report.mission == 1
        assert report.folder == folder / "missions" / "mission-01" / "mission"
        assert not (folder / REGISTRY_FILE).exists()

    def test_a_result_records_the_mission_and_builds_the_next_sector(self, folder: Path, tmp_path: Path) -> None:
        _next(folder)
        issues, report = _next(folder, _result(tmp_path, 1))
        assert _errors(issues) == []
        assert report is not None and report.mission == 2
        registry, _ = load_registry(folder / REGISTRY_FILE, "Caucasus Front")
        assert registry is not None
        assert registry.completed == 1
        last = registry.last()
        assert last is not None and last.sector == "Coast"

    def test_the_second_mission_is_a_mission_folder_of_its_own(self, folder: Path, tmp_path: Path) -> None:
        _next(folder)
        _, report = _next(folder, _result(tmp_path, 1))
        assert report is not None
        assert report.folder == folder / "missions" / "mission-02" / "mission"
        assert (report.folder / "mission.yaml").is_file()

    def test_without_a_result_the_mission_being_played_is_built_again(self, folder: Path, tmp_path: Path) -> None:
        _next(folder)
        _next(folder, _result(tmp_path, 1))
        _, report = _next(folder)
        assert report is not None and report.mission == 2

    def test_the_same_result_twice_is_refused(self, folder: Path, tmp_path: Path) -> None:
        _next(folder)
        result = _result(tmp_path, 1)
        _next(folder, result)
        issues, report = _next(folder, result)
        assert report is None
        assert t("campaign.issue.result_wrong_mission", found=1, expected=2) in _errors(issues)

    def test_a_result_of_another_mission_is_refused_and_writes_nothing(self, folder: Path, tmp_path: Path) -> None:
        _next(folder)
        issues, report = _next(folder, _result(tmp_path, 2))
        assert report is None and _errors(issues)
        assert not (folder / REGISTRY_FILE).exists()

    def test_a_lost_mission_is_played_again(self, folder: Path, tmp_path: Path) -> None:
        _next(folder)
        _, report = _next(folder, _result(tmp_path, 1, "defeat"))
        assert report is not None and report.mission == 1
        registry, _ = load_registry(folder / REGISTRY_FILE, "Caucasus Front")
        assert registry is not None and registry.completed == 0

    def test_after_the_last_sector_there_is_no_next_mission(self, folder: Path, tmp_path: Path) -> None:
        _next(folder)
        _next(folder, _result(tmp_path, 1))
        issues, report = _next(folder, _result(tmp_path, 2))
        assert report is None
        assert t("campaign.issue.chain_finished") in _errors(issues)

    def test_a_missing_result_file_is_refused(self, folder: Path, tmp_path: Path) -> None:
        issues, report = _next(folder, tmp_path / "nope")
        assert report is None and _errors(issues)

    def test_a_result_is_refused_by_a_campaign_without_sectors(self, tmp_path: Path) -> None:
        plain = tmp_path / "plain"
        plain.mkdir()
        mission_template(plain)
        raw = copy.deepcopy(VALID)
        raw["campaign"]["mode"] = "persistent"
        raw["campaign"]["objectives"] = [{"capture": ["Senaki"]}]
        (plain / "campaign.yaml").write_text(yaml.safe_dump(raw, sort_keys=False), encoding="utf-8")
        CampaignWorker(plain).init()
        issues, report = CampaignWorker(plain).next(result=_result(tmp_path, 1))
        assert report is None
        assert t("campaign.issue.result_without_sectors") in _errors(issues)

    def test_validate_checks_the_mission_to_come(self, folder: Path, tmp_path: Path) -> None:
        assert _errors(CampaignWorker(folder).validate()) == []
        _next(folder)
        _next(folder, _result(tmp_path, 1))
        assert _errors(CampaignWorker(folder).validate()) == []
