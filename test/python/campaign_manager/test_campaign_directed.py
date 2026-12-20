"""What a persistent campaign aims and places for its objectives (FEAT-CAMPAIGN-DIRECTED-OBJECTIVES).

`campaign validate` checks the four blocks — `groups`, `humanitarian_convoys`, `areas`, `directed_attacks` — and the
objectives that name them, and `campaign next` passes them to the runtime in seconds and metres.
"""

from __future__ import annotations

import copy
from typing import Any

import pytest
from campaign_fixture import VALID
from campaign_manager.campaign_manager import initial_state, parse_campaign
from campaign_manager.models import CampaignDefinition
from campaign_manager.next_mission import mission_data, objective_label
from veaf_libs.i18n import t
from veaf_libs.mission_validator import ERROR, ValidationIssue

GROUP = {"name": "Hermon radar", "lat": 43.2, "lon": 41.0, "units": ["55G6 EWR", "Ural-375"]}
CONVOY = {"name": "UN 1", "from": "Kobuleti", "to": "Senaki", "at_minutes": 20, "vehicles": 4}
AREA = {"name": "Golan", "lat": 43.0, "lon": 41.2, "radius_km": 15}
ATTACK = {"target": {"zone": "Kobuleti"}, "by": ["convoy", "strike"], "at_minutes": 30, "every_minutes": 60}


def _parse(
    head: dict[str, Any] | None = None, **blocks: Any
) -> tuple[CampaignDefinition | None, list[ValidationIssue]]:
    raw = copy.deepcopy(VALID)
    raw["campaign"].update({"mode": "persistent", "objectives": [{"capture": ["Senaki"]}], **(head or {})})
    raw.update(blocks)
    return parse_campaign(raw)


def _valid(head: dict[str, Any] | None = None, **blocks: Any) -> CampaignDefinition:
    campaign, issues = _parse(head, **blocks)
    assert campaign is not None, issues
    return campaign


def _errors(issues: list[ValidationIssue]) -> list[str]:
    return [issue.message for issue in issues if issue.level == ERROR]


def _refused(setting: str, head: dict[str, Any] | None = None, **blocks: Any) -> None:
    campaign, issues = _parse(head, **blocks)
    assert campaign is None
    assert t("campaign.issue.bad_entry", setting=setting) in _errors(issues)


class TestTheBlocks:
    def test_an_episodic_campaign_refuses_them(self) -> None:
        raw = copy.deepcopy(VALID)
        raw["directed_attacks"] = [ATTACK]
        campaign, issues = parse_campaign(raw)
        assert campaign is None
        assert t("campaign.issue.block_persistent_only", block="directed_attacks") in _errors(issues)

    def test_they_reach_the_data_table_in_seconds_and_metres(self) -> None:
        campaign = _valid(groups=[GROUP], humanitarian_convoys=[CONVOY], areas=[AREA], directed_attacks=[ATTACK])
        data = mission_data(campaign, initial_state(campaign))
        assert data["directed_attacks"] == [
            {
                "target": {"zone": "Kobuleti"},
                "by": ["convoy", "strike"],
                "at": 1800,
                "every": 3600,
                "players_only": True,
            }
        ]
        assert data["humanitarian_convoys"] == [
            {"name": "UN 1", "from": "Kobuleti", "to": "Senaki", "at": 1200, "vehicles": 4}
        ]
        assert data["areas"] == [{"name": "Golan", "lat": 43.0, "lon": 41.2, "radius": 15000.0}]
        assert data["groups"] == [
            {
                "name": "Hermon radar",
                "side": "red",
                "lat": 43.2,
                "lon": 41.0,
                "heading": 0,
                "static": False,
                "units": ["55G6 EWR", "Ural-375"],
            }
        ]

    def test_a_campaign_without_them_carries_none(self) -> None:
        campaign = _valid()
        data = mission_data(campaign, initial_state(campaign))
        assert "directed_attacks" not in data
        assert "groups" not in data


class TestDirectedAttacks:
    @pytest.mark.parametrize(
        ("target", "by"),
        [({"convoy": "UN 1"}, ["strike"]), ({"area": "Golan"}, ["convoy", "strike"]), ({"zone": "Senaki"}, ["raid"])],
    )
    def test_each_target_kind_is_accepted(self, target: dict[str, str], by: list[str]) -> None:
        _valid(humanitarian_convoys=[CONVOY], areas=[AREA], directed_attacks=[{"target": target, "by": by}])

    def test_a_target_must_be_declared(self) -> None:
        campaign, issues = _parse(directed_attacks=[{"target": {"area": "Nowhere"}, "by": ["strike"]}])
        assert campaign is None
        assert t("campaign.issue.unknown_name", setting="directed_attacks[1].target.area", name="Nowhere") in _errors(
            issues
        )

    @pytest.mark.parametrize("target", [{"zone": "Senaki", "area": "Golan"}, {"place": "Senaki"}, "Senaki"])
    def test_a_target_is_one_zone_convoy_or_area(self, target: Any) -> None:
        _refused("directed_attacks[1].target", areas=[AREA], directed_attacks=[{"target": target, "by": ["strike"]}])

    @pytest.mark.parametrize("by", [[], ["tank"], ["strike", "strike"], "strike", None])
    def test_what_it_sends_is_known(self, by: Any) -> None:
        _refused("directed_attacks[1].by", directed_attacks=[{"target": {"zone": "Senaki"}, "by": by}])

    def test_a_moving_convoy_is_struck_from_the_air_only(self) -> None:
        attack = {"target": {"convoy": "UN 1"}, "by": ["convoy", "strike"]}
        _refused("directed_attacks[1].by", humanitarian_convoys=[CONVOY], directed_attacks=[attack])

    def test_a_raid_aims_at_a_zone_only(self) -> None:
        _refused(
            "directed_attacks[1].by", areas=[AREA], directed_attacks=[{"target": {"area": "Golan"}, "by": ["raid"]}]
        )

    @pytest.mark.parametrize(
        ("key", "value"),
        [("at_minutes", -1), ("every_minutes", 0), ("players_only", "yes"), ("stop_when_settled", "no")],
    )
    def test_its_timing_is_checked(self, key: str, value: Any) -> None:
        attack = {"target": {"zone": "Senaki"}, "by": ["strike"], key: value}
        _refused(f"directed_attacks[1].{key}", directed_attacks=[attack])

    def test_an_unknown_key_is_refused(self) -> None:
        _refused("directed_attacks[1].when", directed_attacks=[{**ATTACK, "when": 3}])

    def test_an_attack_that_goes_on_once_its_objectives_are_settled_says_so_in_the_data_table(self) -> None:
        # FIX-CAMPAIGN-DIRECTED-FOLLOWUPS 04: it stops by default, so only `false` is written
        campaign = _valid(directed_attacks=[{**ATTACK, "stop_when_settled": False}])
        data = mission_data(campaign, initial_state(campaign))
        assert data["directed_attacks"][0]["stop_when_settled"] is False


class TestGroups:
    def test_a_group_of_buildings_stands_as_statics(self) -> None:
        campaign = _valid(groups=[{**GROUP, "units": ["Small house 1A", "FARP Tent"]}])
        assert campaign.directed["groups"][0]["static"] is True

    def test_aircraft_stand_on_the_ground_as_statics_only(self) -> None:
        _refused("groups[1].units", groups=[{**GROUP, "units": ["MiG-29A"]}])
        campaign = _valid(groups=[{**GROUP, "units": ["MiG-29A"], "static": True}])
        assert campaign.directed["groups"][0]["static"] is True

    @pytest.mark.parametrize(
        ("change", "setting"),
        [
            ({"units": ["Nonexistent tank"]}, "groups[1].units"),
            ({"units": []}, "groups[1].units"),
            ({"side": "green"}, "groups[1].side"),
            ({"lat": 123}, "groups[1].lat"),
            ({"heading": 360}, "groups[1].heading"),
            ({"name": ""}, "groups[1].name"),
        ],
    )
    def test_a_group_is_checked(self, change: dict[str, Any], setting: str) -> None:
        _refused(setting, groups=[{**GROUP, **change}])

    def test_a_name_is_given_once(self) -> None:
        campaign, issues = _parse(groups=[GROUP, GROUP])
        assert campaign is None
        assert t("campaign.issue.duplicate_name", setting="groups[2]", name="Hermon radar") in _errors(issues)


class TestHumanitarianConvoys:
    def test_its_vehicles_may_be_listed(self) -> None:
        campaign = _valid(humanitarian_convoys=[{**CONVOY, "vehicles": ["Ural-375", "M 818"], "deadline_minutes": 90}])
        convoy = campaign.directed["humanitarian_convoys"][0]
        assert convoy["vehicles"] == ["Ural-375", "M 818"]
        assert convoy["deadline"] == 5400

    def test_its_zones_must_be_declared(self) -> None:
        campaign, issues = _parse(humanitarian_convoys=[{**CONVOY, "to": "Nowhere"}])
        assert campaign is None
        assert t("campaign.issue.unknown_name", setting="humanitarian_convoys[1].to", name="Nowhere") in _errors(issues)

    @pytest.mark.parametrize(
        ("change", "setting"),
        [
            ({"to": "Kobuleti"}, "humanitarian_convoys[1].to"),
            ({"vehicles": 0}, "humanitarian_convoys[1].vehicles"),
            ({"vehicles": ["MiG-29A"]}, "humanitarian_convoys[1].vehicles"),
            ({"at_minutes": "soon"}, "humanitarian_convoys[1].at_minutes"),
            ({"deadline_minutes": 0}, "humanitarian_convoys[1].deadline_minutes"),
        ],
    )
    def test_a_convoy_is_checked(self, change: dict[str, Any], setting: str) -> None:
        _refused(setting, humanitarian_convoys=[{**CONVOY, **change}])


class TestAreas:
    def test_a_polygon_has_three_points_at_least(self) -> None:
        points = [[43.0, 41.0], [43.1, 41.0], [43.1, 41.1]]
        campaign = _valid(areas=[{"name": "Golan", "points": points}])
        assert campaign.directed["areas"][0]["points"][2] == {"lat": 43.1, "lon": 41.1}
        _refused("areas[1].points", areas=[{"name": "Golan", "points": points[:2]}])

    @pytest.mark.parametrize(
        ("change", "setting"), [({"radius_km": 0}, "areas[1].radius_km"), ({"lat": None}, "areas[1].lat")]
    )
    def test_a_circle_is_checked(self, change: dict[str, Any], setting: str) -> None:
        _refused(setting, areas=[{**AREA, **change}])


class TestTheObjectives:
    def test_each_new_kind_is_read(self) -> None:
        objectives = [
            {"capture": {"zones": ["Senaki"], "hold_minutes": 30}},
            {"destroy_group": "Hermon radar"},
            {"escort_convoy": {"convoy": "UN 1", "arrive": 3}},
            {"deny_area": {"area": "Golan", "hold_minutes": 90, "max_entries": 2, "ceiling": 1500}},
        ]
        campaign = _valid(head={"objectives": objectives}, groups=[GROUP], humanitarian_convoys=[CONVOY], areas=[AREA])
        data = mission_data(campaign, initial_state(campaign))
        assert data["objectives"] == [
            {"kind": "capture", "zones": ["Senaki"], "hold_seconds": 1800},
            {"kind": "destroy_group", "zones": [], "target": "Hermon radar"},
            {"kind": "escort_convoy", "zones": [], "target": "UN 1", "limit": 3},
            {
                "kind": "deny_area",
                "zones": [],
                "target": "Golan",
                "hold_seconds": 5400,
                "limit": 2,
                "ceiling": 1500,
                "ground": True,
            },
        ]
        assert objective_label(campaign, campaign.objectives[1]) == t(
            "campaign.objective.destroy_group", target="Hermon radar"
        )

    def test_defend_site_needs_a_civilian_zone(self) -> None:
        objective = {"defend_site": {"zone": "Gudauta depot", "hold_minutes": 60, "max_losses": 2}}
        campaign, issues = _parse(head={"objectives": [objective]})
        assert campaign is None
        assert t("campaign.issue.objective_kind_mismatch", zone="Gudauta depot", kind="civilian") in _errors(issues)
        raw_zones = copy.deepcopy(VALID["zones"])
        raw_zones[2].update({"kind": "civilian", "side": "blue"})
        campaign = _valid(head={"objectives": [objective]}, zones=raw_zones)
        assert campaign.objectives[0].limit == 2
        assert campaign.objectives[0].hold_seconds == 3600

    def test_defend_site_needs_a_site_the_players_hold_at_the_start(self) -> None:
        # a site of the enemy's, or neutral, would fail at the first look and lose the mission
        objective = {"defend_site": {"zone": "Gudauta depot", "hold_minutes": 60}}
        raw_zones = copy.deepcopy(VALID["zones"])
        raw_zones[2]["kind"] = "civilian"
        campaign, issues = _parse(head={"objectives": [objective]}, zones=raw_zones)
        assert campaign is None
        assert t("campaign.issue.objective_site_not_held", zone="Gudauta depot", side="blue") in _errors(issues)

    @pytest.mark.parametrize("vehicles", [4, ["M 818", "M 818", "M 818", "M 818"]])
    def test_escort_convoy_cannot_ask_more_vehicles_than_the_convoy_brings(self, vehicles: Any) -> None:
        # the convoy would leave already short of them, and the objective fail at once
        convoy = {**CONVOY, "vehicles": vehicles}
        objective = {"escort_convoy": {"convoy": "UN 1", "arrive": 5}}
        campaign, issues = _parse(head={"objectives": [objective]}, humanitarian_convoys=[convoy])
        assert campaign is None
        assert t("campaign.issue.objective_convoy_too_small", convoy="UN 1", brought=4) in _errors(issues)
        objective["escort_convoy"]["arrive"] = 4
        _valid(head={"objectives": [objective]}, humanitarian_convoys=[convoy])

    @pytest.mark.parametrize(
        ("objective", "name"),
        [
            ({"destroy_group": "Nobody"}, "Nobody"),
            ({"escort_convoy": {"convoy": "Nobody"}}, "Nobody"),
            ({"deny_area": {"area": "Nowhere", "hold_minutes": 10}}, "Nowhere"),
        ],
    )
    def test_an_objective_names_what_is_declared(self, objective: dict[str, Any], name: str) -> None:
        campaign, issues = _parse(head={"objectives": [objective]})
        assert campaign is None
        setting = f"objectives[1].{next(iter(objective))}"
        assert t("campaign.issue.unknown_name", setting=setting, name=name) in _errors(issues)

    @pytest.mark.parametrize(
        "objective",
        [
            {"capture": {"zones": ["Senaki"]}},
            {"capture": {"zones": ["Senaki"], "hold_minutes": 0}},
            {"escort_convoy": "UN 1"},
            {"escort_convoy": {"convoy": "UN 1", "arrive": 0}},
            {"deny_area": {"area": "Golan"}},
            {"deny_area": {"area": "Golan", "hold_minutes": 10, "ground": False}},
            {"deny_area": {"area": "Golan", "hold_minutes": 10, "max_entries": -1}},
            {"defend_site": {"zone": "Senaki"}},
            {"destroy_group": 3},
        ],
    )
    def test_a_malformed_objective_is_refused(self, objective: dict[str, Any]) -> None:
        campaign, issues = _parse(head={"objectives": [objective]}, humanitarian_convoys=[CONVOY], areas=[AREA])
        assert campaign is None
        assert t("campaign.issue.bad_objective", index=1) in _errors(issues)

    def test_a_held_capture_is_persistent_only(self) -> None:
        raw = copy.deepcopy(VALID)
        raw["campaign"]["objectives"] = [{"capture": {"zones": ["Senaki"], "hold_minutes": 30}}]
        campaign, issues = parse_campaign(raw)
        assert campaign is None
        assert t("campaign.issue.objective_persistent_only", kind="capture", index=1) in _errors(issues)
