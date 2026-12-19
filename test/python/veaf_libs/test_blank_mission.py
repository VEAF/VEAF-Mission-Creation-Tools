"""Tests for the synthetic blank-mission generator (FEAT-BLANK-MISSION-THEATRE-001)."""

from pathlib import Path

import pytest
from mission_tools.miz_tools import read_mission_folder
from veaf_libs import blank_mission
from veaf_libs.cloud_presets import cloud_base_in_range


def _write_folder(tmp_path: Path, files: dict[str, bytes]) -> Path:
    """Write a generated file set into a folder's ``src/mission/`` and return the folder."""
    mission_dir = tmp_path / "src" / "mission"
    for rel, content in files.items():
        dest = mission_dir / rel
        dest.parent.mkdir(parents=True, exist_ok=True)
        dest.write_bytes(content)
    return tmp_path


class TestSupportedTheatres:
    def test_caucasus_is_supported(self) -> None:
        assert "Caucasus" in blank_mission.supported_theatres()

    def test_is_theatre_supported_case_insensitive(self) -> None:
        assert blank_mission.is_theatre_supported("CAUCASUS")
        assert not blank_mission.is_theatre_supported("nevada")


class TestGenerateBlankMission:
    def test_returns_the_exploded_file_set(self) -> None:
        files = blank_mission.generate_blank_mission("caucasus")
        assert set(files) == {
            "mission",
            "options",
            "warehouses",
            "theatre",
            "l10n/DEFAULT/dictionary",
            "l10n/DEFAULT/mapResource",
        }

    def test_theatre_file_carries_the_name(self) -> None:
        files = blank_mission.generate_blank_mission("caucasus")
        assert files["theatre"] == b"Caucasus"

    def test_case_insensitive_theatre_lookup(self) -> None:
        assert blank_mission.generate_blank_mission("CAUCASUS")["theatre"] == b"Caucasus"

    def test_unsupported_theatre_raises_naming_it(self) -> None:
        with pytest.raises(ValueError, match="nevada"):
            blank_mission.generate_blank_mission("nevada")

    def test_generated_folder_parses_with_theatre_and_bullseye(self, tmp_path: Path) -> None:
        folder = _write_folder(tmp_path, blank_mission.generate_blank_mission("caucasus"))

        mission = read_mission_folder(folder)

        assert mission.theatre_content == "Caucasus"
        assert mission.mission_content is not None
        assert mission.mission_content["theatre"] == "Caucasus"
        # Bullseye comes from the vendored dcs-maps data — assert it is wired with numeric coords,
        # not a hardcoded literal (the value tracks the upstream calibration mission).
        blue_bullseye = mission.mission_content["coalition"]["blue"]["bullseye"]
        assert isinstance(blue_bullseye["x"], (int, float)) and isinstance(blue_bullseye["y"], (int, float))

    def test_generates_for_another_theatre(self, tmp_path: Path) -> None:
        folder = _write_folder(tmp_path, blank_mission.generate_blank_mission("Normandy"))
        mission = read_mission_folder(folder)
        assert mission.theatre_content == "Normandy"
        assert list(mission.iter_groups()) == []
        # Same wiring as Caucasus: each coalition carries a numeric bullseye.
        assert mission.mission_content is not None
        for side in ("blue", "red", "neutrals"):
            bullseye = mission.mission_content["coalition"][side]["bullseye"]
            assert isinstance(bullseye["x"], (int, float)) and isinstance(bullseye["y"], (int, float))

    def test_falklands_blank_is_generated_and_listed(self, tmp_path: Path) -> None:
        # The Falklands map was missing from theatre-defaults.yaml: scaffold_mission's `theatre` enum
        # (built from supported_theatres) refused it and its folder came out without src/mission/.
        assert "Falklands" in blank_mission.supported_theatres()
        folder = _write_folder(tmp_path, blank_mission.generate_blank_mission("falklands"))
        mission = read_mission_folder(folder)
        assert mission.theatre_content == "Falklands"
        assert list(mission.iter_groups()) == []

    def test_thechannel_blank_is_generated_so_its_terrain_can_be_swept(self, tmp_path: Path) -> None:
        # TheChannel was missing from theatre-defaults.yaml: terrain-sweep answered "Unsupported theatre"
        # and no elevation grid could be published for it (FEAT-TERRAIN-DATA-DOWNLOAD).
        assert "TheChannel" in blank_mission.supported_theatres()
        folder = _write_folder(tmp_path, blank_mission.generate_blank_mission("thechannel"))
        mission = read_mission_folder(folder)
        assert mission.theatre_content == "TheChannel"
        assert list(mission.iter_groups()) == []

    def test_alias_resolves_for_blank(self) -> None:
        # SinaiMap is the canonical key; the airdromes.yaml-style "Sinai" alias resolves to it.
        assert blank_mission.is_theatre_supported("Sinai")
        assert blank_mission.generate_blank_mission("Sinai")["theatre"] == b"SinaiMap"

    def test_generated_mission_has_no_groups(self, tmp_path: Path) -> None:
        folder = _write_folder(tmp_path, blank_mission.generate_blank_mission("caucasus"))

        mission = read_mission_folder(folder)

        assert list(mission.iter_groups()) == []


def test_a_new_mission_switches_off_civil_traffic_birds_and_random_failures() -> None:
    """As the Foothold missions: something VEAF always switches off (David, 2026-11-16)."""
    text = blank_mission.generate_blank_mission("caucasus")["mission"].decode("utf-8")
    block = text[text.index('["forcedOptions"]') :]
    block = block[: block.index("}")]

    assert '["civTraffic"] = ""' in block
    assert '["birds"] = 0' in block
    assert '["accidental_failures"] = false' in block


def test_a_theatre_typed_in_any_case_gets_its_dcs_spelling() -> None:
    from veaf_libs.blank_mission import canonical_theatre_name

    assert canonical_theatre_name("caucasus") == "Caucasus"
    assert canonical_theatre_name("GERMANYCW") == "GermanyCW"
    assert canonical_theatre_name("Nowhere") == "Nowhere"


def test_the_blank_mission_s_cloud_base_is_inside_its_preset_s_range(tmp_path: Path) -> None:
    # FEAT-CAMPAIGN-SITAC-WEATHER 05: it wrote Preset1 at base 0, which the Mission Editor never saves (840 to 4200 m)
    mission = read_mission_folder(_write_folder(tmp_path, blank_mission.generate_blank_mission("Caucasus")))
    assert mission.mission_content is not None
    clouds = mission.mission_content["weather"]["clouds"]
    assert clouds["base"] == cloud_base_in_range(clouds["preset"], clouds["base"])
