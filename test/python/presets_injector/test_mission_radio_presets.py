"""Tests for presets_injector.mission_radio_presets: the radio plan's named channels, for DCSServerBot."""

from pathlib import Path

import pytest
import yaml
from presets_injector.mission_radio_presets import mission_radio_presets, radio_presets

_TEMPLATE = Path(__file__).resolve().parents[3] / "src" / "defaults" / "mission-folder" / "src" / "presets.yaml"

_PRESETS = {
    "channel_lists": {
        "blue": {
            "primary_1": {1: "Archer", 2: {"channel": "Magic", "priority": 1}, 3: "Batumi", 4: "Guard"},
            "primary_2": {1: "Archer", 2: "Batumi", 3: "Magic"},
            "fm_supplement": {1: 30, 2: "Archer", 3: {"channel": "Batumi", "mod": 0}},
        },
        "red": {"primary_1": {1: "Archer"}},
    },
    "channels_collection": {
        "tactical": {
            "Guard": {"title": "Guard", "freqs": {"uhf": 243, "vhf": 121.5}},
            "Magic": {"title": "Magic", "kind": "support", "freqs": {"uhf": 282.2}},
        },
        "flights": {"Archer": {"title": "Archer", "freqs": {"vhf": 120, "uhf": 390, "fm": 40.5}}},
        "airports-caucasus": {"Batumi": {"title": "Batumi / 16X", "freqs": {"uhf": 260.0, "vhf": 131.0, "fm": 40.4}}},
    },
}


def test_each_channel_of_the_plan_once_per_side_and_frequency():
    # GIVEN / WHEN
    channels = radio_presets(_PRESETS)

    # THEN in the plan's order, a channel on two radios with two frequencies listed twice
    assert [(c["side"], c["name"], c["freq"], c["mod"]) for c in channels] == [
        ("blue", "Archer", 390.0, "AM"),
        ("blue", "Magic", 282.2, "AM"),
        ("blue", "Batumi", 260.0, "AM"),
        ("blue", "Guard", 243.0, "AM"),
        ("blue", "Archer", 120.0, "AM"),
        ("blue", "Batumi", 131.0, "AM"),
        ("blue", "Archer", 40.5, "FM"),
        ("blue", "Batumi", 40.4, "AM"),
        ("red", "Archer", 390.0, "AM"),
    ]


def test_kind_comes_from_the_channel_then_its_collection():
    channels = {(c["name"], c["freq"]): c for c in radio_presets(_PRESETS) if c["side"] == "blue"}
    assert channels[("Magic", 282.2)]["kind"] == "support"
    assert channels[("Archer", 390.0)]["kind"] == "flight"
    assert channels[("Batumi", 260.0)]["kind"] == "airfield"
    assert channels[("Guard", 243.0)]["kind"] == "other"
    assert channels[("Batumi", 260.0)]["title"] == "Batumi / 16X"


def test_modulation_from_the_band_unless_the_entry_says():
    # GIVEN an FM radio's entry without `mod`, and one with `mod: 0`
    channels = {(c["name"], c["freq"]): c["mod"] for c in radio_presets(_PRESETS)}

    # THEN the FM band gives FM, the entry's own modulation wins
    assert channels[("Archer", 40.5)] == "FM"
    assert channels[("Batumi", 40.4)] == "AM"


def test_what_has_no_name_or_no_frequency_is_left_out():
    # GIVEN a bare frequency, an unknown alias, a channel without the role's band and an unknown role
    presets = {
        "channel_lists": {
            "blue": {"primary_1": {1: 30, 2: "Nowhere", 3: "VhfOnly"}, "secret_radio": {1: "VhfOnly"}},
            "purple": {"primary_1": {1: "VhfOnly"}},
        },
        "channels_collection": {"c": {"VhfOnly": {"freqs": {"vhf": 124.0}}}},
    }

    # THEN nothing
    assert radio_presets(presets) == []
    assert radio_presets({}) == []
    assert radio_presets(None) == []


def test_a_frequency_written_as_text_counts_as_in_the_build():
    # GIVEN a frequency between quotes, which the build reads with float()
    presets = {
        "channel_lists": {"blue": {"primary_1": {1: "Magic", 2: "Bad"}}},
        "channels_collection": {
            "c": {"Magic": {"kind": "support", "freqs": {"uhf": "282.2"}}, "Bad": {"freqs": {"uhf": "abc"}}}
        },
    }

    # THEN it is sent, the text that is not a number is not
    assert [(c["name"], c["freq"]) for c in radio_presets(presets)] == [("Magic", 282.2)]


def test_an_entry_with_a_frequency_and_a_title_is_named_after_its_title():
    # GIVEN entries without alias: a frequency with a title (and a kind), one without title, one with a text freq
    presets = {
        "channel_lists": {
            "blue": {
                "primary_2": {
                    1: {"freq": 251, "title": "Tower"},
                    2: {"freq": 30},
                    3: {"freq": "124.5", "title": "Range", "kind": "support", "mod": 1},
                }
            }
        }
    }

    # WHEN
    channels = radio_presets(presets)

    # THEN
    assert channels == [
        {"side": "blue", "kind": "other", "name": "Tower", "title": "Tower", "freq": 251.0, "mod": "AM"},
        {"side": "blue", "kind": "support", "name": "Range", "title": "Range", "freq": 124.5, "mod": "FM"},
    ]


def test_unknown_kind_falls_back_to_the_collection():
    presets = {
        "channel_lists": {"blue": {"primary_1": {1: "X"}}},
        "channels_collection": {"flights": {"X": {"kind": "spaceship", "freqs": {"uhf": 300}}}},
    }
    assert radio_presets(presets)[0]["kind"] == "flight"
    assert radio_presets(presets)[0]["title"] == "X"


def test_the_shipped_template_lists_support_carriers_and_flights():
    # GIVEN the presets.yaml a new mission starts from
    channels = radio_presets(yaml.safe_load(_TEMPLATE.read_text(encoding="utf-8")))

    # THEN its blue plan, under the website's headings
    kinds = {c["name"]: c["kind"] for c in channels if c["side"] == "blue"}
    assert kinds["Magic"] == "support"
    assert kinds["Texaco-1"] == "support"
    assert kinds["Stennis"] == "carrier"
    assert kinds["Archer"] == "flight"
    assert kinds["Batumi"] == "airfield"


def test_mission_folder(tmp_path):
    # GIVEN no presets.yaml, then a broken one, then a good one
    assert mission_radio_presets(tmp_path) == []
    src = tmp_path / "src"
    src.mkdir()
    (src / "presets.yaml").write_text("channel_lists: [", encoding="utf-8")
    assert mission_radio_presets(tmp_path) == []

    # WHEN
    (src / "presets.yaml").write_text(yaml.safe_dump(_PRESETS, sort_keys=False), encoding="utf-8")

    # THEN
    assert mission_radio_presets(tmp_path) == radio_presets(_PRESETS)


@pytest.mark.parametrize("step", [False, {"enabled": False}])
def test_no_channel_when_the_presets_step_is_off(tmp_path, step):
    # GIVEN a radio plan the build does not inject
    (tmp_path / "src").mkdir()
    (tmp_path / "src" / "presets.yaml").write_text(yaml.safe_dump(_PRESETS, sort_keys=False), encoding="utf-8")

    # THEN its channels are on no radio, so the website does not list them
    assert mission_radio_presets(tmp_path, step) == []
    assert mission_radio_presets(tmp_path, True) == radio_presets(_PRESETS)
    assert mission_radio_presets(tmp_path, {"kneeboards": False}) == radio_presets(_PRESETS)


def test_the_channels_come_from_the_file_of_the_step(tmp_path):
    # GIVEN two plans, the second one named by `pipeline.presets.file`
    (tmp_path / "src").mkdir()
    (tmp_path / "src" / "presets.yaml").write_text("channel_lists: {}", encoding="utf-8")
    (tmp_path / "other.yaml").write_text(yaml.safe_dump(_PRESETS, sort_keys=False), encoding="utf-8")

    # THEN
    assert mission_radio_presets(tmp_path, {"file": "other.yaml"}) == radio_presets(_PRESETS)
    assert mission_radio_presets(tmp_path, {"file": "absent.yaml"}) == []
