"""The national economy of chained missions (FEAT-CAMPAIGN-CHAINED-MISSIONS ticket 04).

What the players destroyed in earlier missions lowers the enemy's starting stock and background production in the next
one, by a documented rule, with a floor so a mission stays playable.
"""

from __future__ import annotations

import copy
import re
from pathlib import Path
from typing import Any

import pytest
import yaml
from campaign_fixture import VALID, mission_template
from campaign_manager.campaign_manager import parse_campaign
from campaign_manager.campaign_worker import CampaignWorker
from campaign_manager.dynamic_settings import parse_dynamic
from campaign_manager.models import DEFAULT_ECONOMY_FLOOR, CampaignDefinition
from campaign_manager.national_economy import (
    DEFAULT_AIR_PER_BASE_PER_HOUR,
    DEFAULT_BACKGROUND_PER_HOUR,
    DEFAULT_FACTORY_PER_HOUR,
    DEFAULT_START,
    enemy_factories,
    national_economy,
    with_national_economy,
)
from campaign_manager.next_mission import DATA_FILE
from campaign_manager.registry import RESULT_KEYWORD, CampaignRegistry, MissionRecord
from campaign_manager.sectors import mission_view
from veaf_libs.i18n import t
from veaf_libs.mission_validator import ERROR, ValidationIssue

REPO = Path(__file__).resolve().parents[3]


def _factory(name: str, lat: float) -> dict[str, Any]:
    return {"name": name, "at": {"lat": lat, "lon": 41.0}, "size": "outpost", "side": "red", "kind": "factory"}


def _raw(**head: Any) -> dict[str, Any]:
    """Three missions, one enemy factory in each: A, B and C."""
    raw = copy.deepcopy(VALID)
    raw["campaign"].update({"mode": "persistent", "objectives": [], "missions": 3, **head})
    raw["zones"] = [
        raw["zones"][0],
        raw["zones"][1],
        _factory("Factory A", 43.0),
        _factory("Factory B", 43.2),
        _factory("Factory C", 43.4),
    ]
    raw["connections"] = [
        ["Kobuleti", "Senaki"],
        ["Senaki", "Factory A"],
        ["Factory A", "Factory B"],
        ["Factory B", "Factory C"],
    ]
    held = ["Kobuleti", "Senaki"]
    raw["sectors"] = [
        {
            "name": "One",
            "zones": ["Kobuleti", "Senaki", "Factory A"],
            "objectives": [{"destroy": {"zone": "Factory A", "kind": "factory"}}],
        },
        {
            "name": "Two",
            "zones": ["Factory B"],
            "bridgehead": ["Senaki", "Factory A"],
            "objectives": [{"destroy": {"zone": "Factory B", "kind": "factory"}}],
        },
        {
            "name": "Three",
            "zones": ["Factory C"],
            "bridgehead": ["Factory A", "Factory B"],
            "objectives": [{"destroy": {"zone": "Factory C", "kind": "factory"}}],
        },
    ]
    del held
    return raw


def _campaign(raw: dict[str, Any] | None = None) -> CampaignDefinition:
    campaign, issues = parse_campaign(raw or _raw())
    assert campaign is not None, issues
    return campaign


def _registry(*destroyed: list[str]) -> CampaignRegistry:
    registry = CampaignRegistry("Caucasus Front")
    for number, factories in enumerate(destroyed, start=1):
        registry.missions.append(MissionRecord(number, "victory", [], list(factories), []))
    return registry


def _errors(issues: list[ValidationIssue]) -> list[str]:
    return [issue.message for issue in issues if issue.level == ERROR]


class TestTheRule:
    def test_nothing_destroyed_gives_the_declared_economy(self) -> None:
        campaign = _campaign()
        economy = national_economy(campaign, _registry(), mission_view(campaign, 2))
        assert economy.side == "red"
        assert (economy.factories, economy.destroyed, economy.in_mission) == (3, 0, 1)
        assert economy.capacity_per_hour == economy.remaining_per_hour == 60 + 180 * 3
        assert economy.share == 1.0 and not economy.floor_applied
        assert economy.start == DEFAULT_START
        # the runtime adds the mission's own factory: the background carries the nation's other two
        assert economy.background_per_hour == 60 + 180 * 2

    def test_a_factory_destroyed_lowers_the_next_missions_economy(self) -> None:
        campaign = _campaign()
        economy = national_economy(campaign, _registry(["Factory A"]), mission_view(campaign, 2))
        assert economy.destroyed == 1
        assert economy.remaining_per_hour == 60 + 180 * 2
        assert economy.share == pytest.approx(420 / 600)
        assert economy.start == 700
        assert economy.background_per_hour == 420 - 180

    def test_the_floor_holds_when_the_nation_is_nearly_gone(self) -> None:
        campaign = _campaign()
        economy = national_economy(
            campaign, _registry(["Factory A", "Factory B"], ["Factory C"]), mission_view(campaign, 3)
        )
        assert economy.remaining_per_hour == 60
        assert economy.floor_applied
        assert economy.share == pytest.approx(DEFAULT_ECONOMY_FLOOR)
        assert economy.start == 300
        assert economy.background_per_hour == 0

    def test_the_floor_is_the_campaigns_to_set(self) -> None:
        campaign = _campaign(_raw() | {"economy": {"floor": 0.5}})
        assert campaign.economy_floor == 0.5
        economy = national_economy(
            campaign, _registry(["Factory A", "Factory B", "Factory C"]), mission_view(campaign, 3)
        )
        assert economy.start == 500

    def test_a_name_that_is_no_enemy_factory_is_not_counted(self) -> None:
        campaign = _campaign()
        economy = national_economy(campaign, _registry(["Senaki", "Nowhere"]), mission_view(campaign, 2))
        assert economy.destroyed == 0

    def test_a_factory_destroyed_twice_counts_once(self) -> None:
        campaign = _campaign()
        economy = national_economy(campaign, _registry(["Factory A"], ["Factory A"]), mission_view(campaign, 3))
        assert economy.destroyed == 1

    def test_the_players_own_side_keeps_what_is_declared(self) -> None:
        raw = _raw()
        raw["dynamic"] = {"resources": {"start": {"blue": 800, "red": 1000}, "background_per_hour": 50}}
        campaign = _campaign(raw)
        view = mission_view(campaign, 2)
        economy = national_economy(campaign, _registry(["Factory A"]), view)
        resources = with_national_economy(view, economy, campaign).dynamic["resources"]
        assert resources["start"] == {"blue": 800, "red": round(1000 * economy.share)}
        assert resources["background_per_hour"] == {"blue": 50, "red": economy.background_per_hour}

    def test_the_defaults_are_the_runtimes(self) -> None:
        lua = (REPO / "src" / "scripts" / "veaf" / "veafCampaign.lua").read_text(encoding="utf-8")
        resources = re.search(r"resources = \{ enabled = true, start = (\d+), background_per_hour = (\d+)", lua)
        factory = re.search(r"factory = \{ buildings = \d+, per_hour = (\d+)", lua)
        assert resources and factory
        assert (DEFAULT_START, DEFAULT_BACKGROUND_PER_HOUR) == (int(resources[1]), int(resources[2]))
        assert DEFAULT_FACTORY_PER_HOUR == int(factory[1])


class TestTheAirStock:
    """FEAT-CAMPAIGN-AIR-ECONOMY 03: what flies is paid from a second stock, made by the airbases a side holds."""

    def test_the_enemy_s_airbases_in_the_mission_make_its_air_production(self) -> None:
        campaign = _campaign()
        economy = national_economy(campaign, _registry(), mission_view(campaign, 1))
        assert economy.airbases == 1  # Senaki; the factories stand on coordinates
        assert economy.air_per_hour == DEFAULT_AIR_PER_BASE_PER_HOUR

    def test_a_mission_where_the_enemy_holds_no_airbase_makes_no_air(self) -> None:
        campaign = _campaign()
        economy = national_economy(campaign, _registry(["Factory A"]), mission_view(campaign, 2))
        assert (economy.airbases, economy.air_per_hour) == (0, 0)

    def test_the_production_of_a_base_can_be_given_per_side(self) -> None:
        raw = _raw()
        raw["dynamic"] = {"air": {"per_base_per_hour": {"blue": 200, "red": 90}}}
        campaign = _campaign(raw)
        assert national_economy(campaign, _registry(), mission_view(campaign, 1)).air_per_hour == 90

    def test_the_default_is_the_runtime_s(self) -> None:
        lua = (REPO / "src" / "scripts" / "veaf" / "veafCampaign.lua").read_text(encoding="utf-8")
        per_base = re.search(r"\n    per_base_per_hour = (\d+),", lua)
        assert per_base
        assert DEFAULT_AIR_PER_BASE_PER_HOUR == int(per_base[1])


class TestValidation:
    def test_every_mission_holds_an_enemy_factory(self) -> None:
        assert [len(enemy_factories(mission_view(_campaign(), n))) for n in (1, 2, 3)] == [1, 1, 1]

    def test_a_sector_without_one_is_refused(self) -> None:
        raw = _raw()
        raw["zones"][2]["kind"] = "depot"
        raw["sectors"][0]["objectives"] = [{"capture": ["Senaki"]}]
        campaign, issues = parse_campaign(raw)
        assert campaign is None
        assert t("campaign.issue.sector_no_factory", sector="One") in _errors(issues)

    @pytest.mark.parametrize("floor", [-0.1, 1.5, "half", True, None])
    def test_a_floor_out_of_range_is_refused(self, floor: Any) -> None:
        campaign, issues = parse_campaign(_raw() | {"economy": {"floor": floor}})
        assert campaign is None
        assert t("campaign.issue.bad_economy_floor") in _errors(issues)

    def test_an_unknown_economy_key_is_refused(self) -> None:
        campaign, issues = parse_campaign(_raw() | {"economy": {"ceiling": 1}})
        assert campaign is None
        assert t("campaign.issue.bad_economy_floor") in _errors(issues)

    def test_resources_can_be_given_per_side(self) -> None:
        issues: list[ValidationIssue] = []
        block = {"resources": {"start": {"blue": 800, "red": 300}, "background_per_hour": 40}}
        assert parse_dynamic(block, issues)["resources"] == block["resources"]
        assert issues == []

    @pytest.mark.parametrize("bad", [{}, {"green": 5}, {"red": -1}, {"red": "many"}])
    def test_a_bad_per_side_table_is_refused(self, bad: Any) -> None:
        issues: list[ValidationIssue] = []
        parse_dynamic({"resources": {"start": bad}}, issues)
        assert issues

    def test_the_convoy_close_in_threshold_is_a_setting(self) -> None:
        # FIX-CAMPAIGN-CONVOY-INTEL-REMINDER: the runtime reads dynamic.intel_close_km
        issues: list[ValidationIssue] = []
        assert parse_dynamic({"intel_close_km": 10}, issues)["intel_close_km"] == 10
        assert issues == []
        parse_dynamic({"intel_close_km": 0}, issues)
        assert issues

    @pytest.mark.parametrize("key", ["convoy_range", "convoy_seconds"])
    def test_the_overflight_of_a_convoy_is_set_by_two_settings(self, key: str) -> None:
        # FEAT-CAMPAIGN-CONVOY-OVERFLIGHT: the runtime reads dynamic.intel.convoy_range and convoy_seconds
        issues: list[ValidationIssue] = []
        assert parse_dynamic({"intel": {key: 900}}, issues)["intel"][key] == 900
        assert issues == []
        for bad in (0, -1, "far", 2.5):
            issues = []
            parse_dynamic({"intel": {key: bad}}, issues)
            assert issues, bad


def _result(tmp_path: Path, mission: int, factories: list[str]) -> Path:
    names = ",".join(f'"{name}"' for name in factories)
    text = (
        f'return {{["campaign"]="Caucasus Front",["mission"]={mission},["outcome"]="victory",["player_side"]="blue",'
        '["zones_held"]={},["owners"]={},'
        f'["factories_destroyed"]={{{names}}},["depots_destroyed"]={{}},["objectives"]={{}}}}\n{RESULT_KEYWORD}\n'
    )
    path = tmp_path / f"mission-{mission}.result"
    path.write_text(text, encoding="utf-8", newline="\n")
    return path


class TestCampaignNext:
    @pytest.fixture
    def folder(self, tmp_path: Path) -> Path:
        campaign = tmp_path / "campaign"
        campaign.mkdir()
        mission_template(campaign)
        (campaign / "campaign.yaml").write_text(yaml.safe_dump(_raw(), sort_keys=False), encoding="utf-8")
        return campaign

    def _resources(self, report: Any) -> dict[str, Any]:
        data = yaml.safe_load((report.folder / DATA_FILE).read_text(encoding="utf-8"))
        return data["dynamic"]["resources"]

    def test_destroying_a_factory_lowers_the_next_missions_stock(self, folder: Path, tmp_path: Path) -> None:
        CampaignWorker(folder).next()
        issues, report = CampaignWorker(folder).next(result=_result(tmp_path, 1, ["Factory A"]))
        assert _errors(issues) == []
        assert report is not None and report.economy is not None
        assert report.economy.destroyed == 1
        resources = self._resources(report)
        assert resources["start"]["red"] == 700
        assert resources["start"]["blue"] == DEFAULT_START
        assert resources["background_per_hour"]["red"] == 240

    def test_a_mission_after_a_victory_that_destroyed_nothing_keeps_the_declared_economy(
        self, folder: Path, tmp_path: Path
    ) -> None:
        CampaignWorker(folder).next()
        _, report = CampaignWorker(folder).next(result=_result(tmp_path, 1, []))
        assert report is not None
        assert self._resources(report)["start"]["red"] == DEFAULT_START

    def test_the_economy_is_recomputed_from_the_registry_when_the_mission_is_built_again(
        self, folder: Path, tmp_path: Path
    ) -> None:
        CampaignWorker(folder).next()
        CampaignWorker(folder).next(result=_result(tmp_path, 1, ["Factory A"]))
        _, report = CampaignWorker(folder).next()
        assert report is not None
        assert self._resources(report)["start"]["red"] == 700
