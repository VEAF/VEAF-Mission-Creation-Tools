"""A persistent campaign's radio plan, David's of 2026-11-17 (FEAT-DYNAMIC-CAMPAIGN ticket 20)."""

from __future__ import annotations

import copy
from pathlib import Path
from typing import Any

import pytest
import yaml
from campaign_fixture import VALID
from campaign_manager import radio_plan
from campaign_manager.campaign_manager import parse_campaign
from campaign_manager.models import CampaignDefinition
from campaign_manager.radio_plan import (
    HOME_BASE,
    campaign_radio_plan,
    complete_campaign_kinds,
    write_campaign_radio_plan,
)
from presets_injector.mission_radio_presets import radio_presets

_PLAN = """channel_lists:
  blue:
    primary_1: # first V/UHF radio
      01: Archer
      09: Stennis

    primary_2: # second V/UHF radio
      01: Batumi
      02: Tbilisi-Lochini

    fm_supplement:
      01: 30

channels_collection:
    tactical:
      Stennis:
        title: Stennis
        freqs: { uhf: 225 }
    flights:
      Archer:
        title: Archer
        freqs: { uhf: 390, vhf: 120 }
      Astro:
        title: Astro
        freqs: { uhf: 391 }
      Arctic:
        title: Arctic
        freqs: { uhf: 391.5, vhf: 133.0 }
    airports-caucasus:
      Batumi:
        title: Batumi / 16X
        freqs: { uhf: 260.0, vhf: 131.0 }
      Kobuleti:
        title: Kobuleti / 67X
        freqs: { uhf: 262.0, vhf: 133.0 }
"""


def _campaign(**dynamic: Any) -> CampaignDefinition:
    raw = copy.deepcopy(VALID)
    raw["campaign"].update({"mode": "persistent", "objectives": []})
    raw["dynamic"] = dynamic
    campaign, issues = parse_campaign(raw)
    assert campaign is not None, issues
    return campaign


class TestThePlan:
    def test_vhf_home_base_our_airfields_then_flights_uhf_support_air_to_ground_then_flights(self) -> None:
        support = {"AWACS-Magic": {"title": "AWACS Magic", "freqs": {"uhf": 282.2}}}
        lists = campaign_radio_plan(_campaign(), yaml.safe_load(_PLAN), support)
        # blue holds Kobuleti; Senaki is red's. David, 2026-11-17: then the flights that have a VHF frequency, so a
        # flight on a tanker's UHF still talks on the VHF
        # Arctic's VHF is Kobuleti's: left off that radio, where it would double a channel (review of PR #1293)
        assert lists["primary_2"] == ["Home-Base", "Kobuleti", "Archer"]
        assert lists["primary_1"] == ["AWACS-Magic", "Air-Sol", "Archer", "Arctic", "Astro"]

    def test_a_rear_base_outside_the_zones_gets_its_channel_after_the_zones_airfields(self) -> None:
        # Akrotiri, a blue rear base of the Israel campaign that is no zone, had no channel (2026-12-21)
        lists = campaign_radio_plan(_campaign(), yaml.safe_load(_PLAN), {}, rear_bases=["Batumi"])
        assert lists["primary_2"] == ["Home-Base", "Kobuleti", "Batumi", "Archer"]

    def test_a_full_list_drops_the_last_flights_never_an_airfield(self) -> None:
        plan = yaml.safe_load(_PLAN)
        flights = plan["channels_collection"]["flights"]
        for number in range(30):
            flights[f"Flight{number}"] = {
                "title": f"Flight{number}",
                "freqs": {"uhf": 300 + number, "vhf": 140 + number},
            }
        full = radio_plan.full_radio_plan(_campaign(), plan, {}, rear_bases=["Batumi"])
        lists = campaign_radio_plan(_campaign(), plan, {}, rear_bases=["Batumi"])
        assert lists["primary_2"][:3] == ["Home-Base", "Kobuleti", "Batumi"]
        assert len(lists["primary_2"]) == radio_plan.CHANNELS
        assert full["primary_2"][radio_plan.CHANNELS :] == [f"Flight{number}" for number in range(16, 30)]

    def test_home_base_is_a_frequency_no_airfield_uses(self) -> None:
        reference = (
            Path(__file__).resolve().parents[3] / "src/python/veaf-tools/veaf_libs/data/airfield-frequencies.yaml"
        )
        theatres = yaml.safe_load(reference.read_text(encoding="utf-8"))["theatres"]
        used = {
            (band, float(entry[band]))
            for airfields in theatres.values()
            for entry in airfields.values()
            for band in ("uhf", "vhf")
            if band in entry
        }
        assert not {(band, value) for band, value in HOME_BASE["freqs"].items()} & used


class TestTheFile:
    def test_written_into_the_folder_nothing_of_the_caucasus_left_on_the_radios(self, tmp_path: Path) -> None:
        presets = tmp_path / "src" / "presets.yaml"
        presets.parent.mkdir()
        presets.write_text(_PLAN, encoding="utf-8")
        assert write_campaign_radio_plan(_campaign(), tmp_path).written
        written = yaml.safe_load(presets.read_text(encoding="utf-8"))
        radios = written["channel_lists"]["blue"]
        assert radios["primary_2"] == {1: "Home-Base", 2: "Kobuleti", 3: "Archer"}
        assert radios["primary_1"] == {1: "Air-Sol", 2: "Archer", 3: "Arctic", 4: "Astro"}
        assert radios["fm_supplement"] == {1: 30}
        assert written["channels_collection"]["campaign"]["Home-Base"]["title"] == "Home Base"
        # run again: the same file, the campaign collection not doubled
        before = presets.read_text(encoding="utf-8")
        assert not write_campaign_radio_plan(_campaign(), tmp_path).written
        assert presets.read_text(encoding="utf-8") == before

    def test_a_full_list_says_which_channels_it_dropped(self, tmp_path: Path) -> None:
        arctic = "        freqs: { uhf: 391.5, vhf: 133.0 }\n"
        added = "".join(
            f"      Flight{number}:\n        title: Flight{number}\n"
            f"        freqs: {{ uhf: {300 + number}, vhf: {140 + number} }}\n"
            for number in range(25)
        )
        presets = tmp_path / "src" / "presets.yaml"
        presets.parent.mkdir()
        presets.write_text(_PLAN.replace(arctic, arctic + added), encoding="utf-8")
        result = write_campaign_radio_plan(_campaign(), tmp_path)
        assert result.written
        # UHF: Air-Sol, then the 3 flights of the plan before the 25 added, 20 channels: 9 dropped
        assert result.dropped["UHF"] == [f"Flight{number}" for number in range(16, 25)]
        # VHF: Home Base, Kobuleti, Archer, then the added flights: 8 dropped
        assert result.dropped["VHF"] == [f"Flight{number}" for number in range(17, 25)]
        written = yaml.safe_load(presets.read_text(encoding="utf-8"))["channel_lists"]["blue"]
        assert len(written["primary_2"]) == radio_plan.CHANNELS

    def test_a_list_that_fits_drops_nothing(self, tmp_path: Path) -> None:
        presets = tmp_path / "src" / "presets.yaml"
        presets.parent.mkdir()
        presets.write_text(_PLAN, encoding="utf-8")
        assert write_campaign_radio_plan(_campaign(), tmp_path).dropped == {}

    def test_the_website_gets_the_support_and_home_base_under_their_heading(
        self, tmp_path: Path, monkeypatch: pytest.MonkeyPatch
    ) -> None:
        # the collection is named `campaign`, which no heading follows: without its own `kind:` every channel of
        # the plan reached the website's radio under « other » (release 6.43.0 doc review)
        monkeypatch.setattr(
            radio_plan,
            "_support_channels",
            lambda campaign, folder: {"AWACS-Magic": {"title": "AWACS Magic", "freqs": {"uhf": 282.2}}},
        )
        presets = tmp_path / "src" / "presets.yaml"
        presets.parent.mkdir()
        presets.write_text(_PLAN, encoding="utf-8")
        assert write_campaign_radio_plan(_campaign(), tmp_path).written
        channels = radio_presets(yaml.safe_load(presets.read_text(encoding="utf-8")))
        kinds = {channel["name"]: channel["kind"] for channel in channels if channel["side"] == "blue"}
        assert kinds["AWACS-Magic"] == "support"
        assert kinds["Home-Base"] == "airfield"
        assert kinds["Air-Sol"] == "other"

    def test_a_folder_written_before_gets_the_missing_kinds_and_nothing_else(
        self, tmp_path: Path, monkeypatch: pytest.MonkeyPatch
    ) -> None:
        # the plan is written once, with the folder: a campaign under way (Bouclier de l'Oronte) only gets the
        # `kind:` lines it lacks, its lists and the mission maker's own kinds untouched (review of PR #1462)
        monkeypatch.setattr(
            radio_plan,
            "_support_channels",
            lambda campaign, folder: {
                "AWACS-Magic": {"title": "AWACS Magic", "freqs": {"uhf": 282.2}},
                "Tanker-Texaco": {"title": "Texaco", "freqs": {"uhf": 290.0}},
            },
        )
        written_before = _PLAN.replace(
            "channels_collection:\n",
            "channels_collection:\n"
            "    campaign: # written by `campaign next`: the campaign's own channels\n"
            "      Home-Base:\n"
            "        title: Home Base\n"
            "        freqs: { vhf: 118.025, uhf: 230.025 }\n"
            "      Air-Sol:\n"
            "        title: Air-Sol\n"
            "        freqs: { uhf: 305.0 }\n"
            "      AWACS-Magic:\n"
            "        title: AWACS Magic\n"
            "        freqs: { uhf: 282.2 }\n"
            "      Tanker-Texaco:\n"
            "        title: Texaco\n"
            "        kind: flight\n"
            "        freqs: { uhf: 290.0 }\n",
        )
        presets = tmp_path / "src" / "presets.yaml"
        presets.parent.mkdir()
        presets.write_text(written_before, encoding="utf-8")
        assert complete_campaign_kinds(_campaign(), tmp_path)
        text = presets.read_text(encoding="utf-8")
        written = yaml.safe_load(text)
        collection = written["channels_collection"]["campaign"]
        assert collection["Home-Base"]["kind"] == "airfield"
        assert collection["AWACS-Magic"]["kind"] == "support"
        assert collection["Tanker-Texaco"]["kind"] == "flight"  # the mission maker's choice stays
        assert "kind" not in collection["Air-Sol"]
        assert written["channel_lists"] == yaml.safe_load(written_before)["channel_lists"]
        assert text.count("kind:") == 3
        # run again: nothing left to add
        assert not complete_campaign_kinds(_campaign(), tmp_path)
        assert presets.read_text(encoding="utf-8") == text

    def test_a_plan_edited_by_hand_stays_valid_yaml(self, tmp_path: Path, monkeypatch: pytest.MonkeyPatch) -> None:
        # children indented by 4, and a channel in flow style: the added line follows the first child, the flow
        # channel is left as it is (review of PR #1462)
        monkeypatch.setattr(
            radio_plan,
            "_support_channels",
            lambda campaign, folder: {"AWACS-Magic": {"title": "AWACS Magic", "freqs": {"uhf": 282.2}}},
        )
        edited = _PLAN.replace(
            "channels_collection:\n",
            "channels_collection:\n"
            "    campaign:\n"
            "      Home-Base: { title: Home Base, freqs: { vhf: 118.025, uhf: 230.025 } }\n"
            "      AWACS-Magic:\n"
            "          title: AWACS Magic\n"
            "          freqs: { uhf: 282.2 }\n",
        )
        presets = tmp_path / "src" / "presets.yaml"
        presets.parent.mkdir()
        presets.write_text(edited, encoding="utf-8")
        assert complete_campaign_kinds(_campaign(), tmp_path)
        collection = yaml.safe_load(presets.read_text(encoding="utf-8"))["channels_collection"]["campaign"]
        assert collection["AWACS-Magic"]["kind"] == "support"
        assert "kind" not in collection["Home-Base"]
