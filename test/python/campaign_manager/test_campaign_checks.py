"""What `campaign validate` warns about after the first server flight (FEAT-DYNAMIC-CAMPAIGN ticket 20)."""

from __future__ import annotations

import copy
from pathlib import Path
from typing import Any

from campaign_fixture import VALID
from campaign_manager.campaign_checks import (
    persistent_support,
    support_callsigns,
    template_presets,
    zones_beside_airfields,
)
from campaign_manager.campaign_manager import parse_campaign
from campaign_manager.models import CampaignDefinition
from veaf_libs.i18n import t


def _campaign(head: dict[str, Any] | None = None, **changes: Any) -> CampaignDefinition:
    raw = copy.deepcopy(VALID)
    raw["campaign"].update(head or {})
    raw.update(changes)
    campaign, issues = parse_campaign(raw)
    assert campaign is not None, issues
    return campaign


def _messages(issues: list[Any]) -> list[str]:
    return [issue.message for issue in issues]


class TestAZoneBesideItsAirfield:
    def test_a_zone_set_next_to_an_airfield_is_warned_about(self) -> None:
        # 2026-11-16: Menagh, 2.3 km from Minakh's airfield, which DCS gave to blue on its own; the fixture's
        # Gudauta depot stands 1.8 km from Gudauta's, and is a plain outpost once it loses its kind
        raw = copy.deepcopy(VALID)
        del raw["zones"][2]["kind"]
        raw["campaign"]["objectives"] = [{"capture": ["Senaki"]}]
        campaign, _ = parse_campaign(raw)
        assert campaign is not None
        messages = _messages(zones_beside_airfields(campaign))
        assert len(messages) == 1
        assert "`Gudauta depot`" in messages[0] and "Gudauta" in messages[0]

    def test_a_zone_on_its_airfield_or_a_depot_beside_one_is_not(self) -> None:
        assert zones_beside_airfields(_campaign()) == []


class TestAPersistentCampaignsSupport:
    def test_no_awacs_nor_tanker_is_warned_about(self, tmp_path: Path) -> None:
        campaign = _campaign({"mode": "persistent", "objectives": []})
        assert _messages(persistent_support(campaign, tmp_path)) == [
            t("campaign.issue.no_support_assets"),
            t("campaign.issue.no_shop_tanker"),
        ]

    def test_named_assets_are_not(self, tmp_path: Path) -> None:
        campaign = _campaign(
            {"mode": "persistent", "objectives": []},
            dynamic={"support": {"assets": ["AWACS Magic"]}, "economy": {"tanker": "Tanker Texaco"}},
        )
        assert persistent_support(campaign, tmp_path) == []

    def test_a_multi_mission_campaign_is_not_concerned(self, tmp_path: Path) -> None:
        assert persistent_support(_campaign(), tmp_path) == []


class TestTheTemplatesRadioPlan:
    def test_a_channel_of_another_theatre_is_warned_about(self, tmp_path: Path) -> None:
        # 2026-11-16: the Syria campaign flew with the Caucasus plan; here a Caucasus campaign names Incirlik
        campaign = _campaign()
        presets = tmp_path / campaign.mission_template / "src" / "presets.yaml"
        presets.parent.mkdir(parents=True)
        plan = "channel_lists:\n  blue:\n    primary_2:\n      01: Incirlik\n      02: Batumi\n"
        presets.write_text(plan, encoding="utf-8")
        messages = _messages(template_presets(campaign, tmp_path))
        assert messages == [
            t("campaign.issue.foreign_airfield_preset", channel="Incirlik", other="Syria", theatre="Caucasus")
        ]


class TestTheTwoTankers:
    """David, 2026-11-17: a boom and a basket, not Texaco alone."""

    def _warnings(self, tmp_path: Path, monkeypatch: Any, types: dict[str, str]) -> list[str]:
        from campaign_manager import campaign_checks

        (tmp_path / "template" / "src" / "mission").mkdir(parents=True)
        monkeypatch.setattr(campaign_checks, "_group_types", lambda _template: types)
        campaign = _campaign(
            {"mode": "persistent", "objectives": []},
            dynamic={"support": {"assets": list(types)}, "economy": {"tanker": [n for n in types if "Tanker" in n]}},
        )
        return _messages(persistent_support(campaign, tmp_path))

    def test_a_boom_alone_is_warned_about(self, tmp_path: Path, monkeypatch: Any) -> None:
        types = {"AWACS Magic": "E-3A", "Tanker Texaco": "KC-135"}
        assert self._warnings(tmp_path, monkeypatch, types) == [t("campaign.issue.no_basket_tanker")]

    def test_a_boom_and_a_basket_are_not(self, tmp_path: Path, monkeypatch: Any) -> None:
        types = {"AWACS Magic": "E-3A", "Tanker Texaco": "KC-135", "Tanker Arco": "KC135MPRS"}
        assert self._warnings(tmp_path, monkeypatch, types) == []

    def test_a_basket_alone_does_not_name_the_a10_while_the_build_ticks_the_adapter(
        self, tmp_path: Path, monkeypatch: Any
    ) -> None:
        # 2026-12-21: the A-10C II carries the probe adapter by default, so a basket tanker serves it
        types = {"AWACS Magic": "E-3A", "Tanker Arco": "KC135MPRS"}
        assert self._warnings(tmp_path, monkeypatch, types) == [t("campaign.issue.no_boom_tanker")]
        assert "A-10" not in t("campaign.issue.no_boom_tanker")

    def test_a_basket_alone_names_the_a10_when_the_adapter_is_switched_off(
        self, tmp_path: Path, monkeypatch: Any
    ) -> None:
        (tmp_path / "template").mkdir(parents=True)
        (tmp_path / "template" / "mission.yaml").write_text(
            "mission:\n  probe_refueling_adapter: false\n", encoding="utf-8"
        )
        types = {"AWACS Magic": "E-3A", "Tanker Arco": "KC135MPRS"}
        assert self._warnings(tmp_path, monkeypatch, types) == [t("campaign.issue.no_boom_tanker_no_adapter")]
        assert "A-10" in t("campaign.issue.no_boom_tanker_no_adapter")


class TestTheSupportCallsigns:
    """The Oronte campaign's « AWACS Magic » answered as « Overlord 1-1 » (2026-12-21)."""

    def _warnings(self, tmp_path: Path, monkeypatch: Any, callsigns: dict[str, tuple[str, str]]) -> list[str]:
        from campaign_manager import campaign_checks

        (tmp_path / "template" / "src" / "mission").mkdir(parents=True)
        monkeypatch.setattr(campaign_checks, "_group_callsigns", lambda _template: callsigns)
        campaign = _campaign(
            {"mode": "persistent", "objectives": []},
            dynamic={"support": {"assets": list(callsigns)}, "economy": {"tanker": "Tanker Texaco"}},
        )
        return _messages(support_callsigns(campaign, tmp_path))

    def test_a_callsign_of_another_family_than_the_name_is_warned_about(self, tmp_path: Path, monkeypatch: Any) -> None:
        callsigns = {"AWACS Magic": ("AWACS", "Overlord11"), "Tanker Texaco": ("Refueling", "Texaco11")}
        assert self._warnings(tmp_path, monkeypatch, callsigns) == [
            t("campaign.issue.support_callsign", name="AWACS Magic", callsign="Overlord11", family="Magic")
        ]

    def test_a_matching_callsign_or_a_name_without_family_is_not(self, tmp_path: Path, monkeypatch: Any) -> None:
        callsigns = {"AWACS Magic": ("AWACS", "Magic11"), "Tanker": ("Refueling", "Arco11")}
        assert self._warnings(tmp_path, monkeypatch, callsigns) == []

    def test_a_multi_mission_campaign_is_not_concerned(self, tmp_path: Path) -> None:
        assert support_callsigns(_campaign(), tmp_path) == []
