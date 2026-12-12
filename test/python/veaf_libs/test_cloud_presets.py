"""A DCS cloud preset's base range (FEAT-CAMPAIGN-SITAC-WEATHER ticket 05)."""

import pytest
from veaf_libs.cloud_presets import CLOUD_PRESET_BASE_RANGES, cloud_base_in_range, fit_cloud_base


class TestCloudBaseInRange:
    def test_a_base_below_the_range_gives_the_range_s_bottom(self) -> None:
        # the Campagne mission, 2026-12-12: Preset1 at base 0
        assert cloud_base_in_range("Preset1", 0) == 840

    def test_a_base_inside_the_range_is_kept(self) -> None:
        assert cloud_base_in_range("Preset1", 2000) == 2000
        assert cloud_base_in_range("Preset17", 0) == 0

    def test_a_base_above_the_range_gives_the_range_s_top(self) -> None:
        assert cloud_base_in_range("Preset1", 5000) == 4200

    def test_an_unknown_preset_or_none_keeps_the_base(self) -> None:
        assert cloud_base_in_range("Preset99", 0) == 0
        assert cloud_base_in_range(None, 0) == 0

    @pytest.mark.parametrize("preset", [f"Preset{n}" for n in range(1, 28)] + [f"RainyPreset{n}" for n in range(1, 7)])
    def test_every_preset_read_on_the_server_has_a_range(self, preset: str) -> None:
        low, high = CLOUD_PRESET_BASE_RANGES[preset]
        assert 0 <= low < high


class TestFitCloudBase:
    def test_a_preset_base_outside_its_range_is_moved_and_reported(self) -> None:
        weather = {"clouds": {"preset": "Preset1", "base": 0, "density": 0}}
        assert fit_cloud_base(weather) is True
        assert weather["clouds"] == {"preset": "Preset1", "base": 840, "density": 0}

    def test_a_base_in_range_is_left_alone(self) -> None:
        weather = {"clouds": {"preset": "Preset1", "base": 2000}}
        assert fit_cloud_base(weather) is False
        assert weather["clouds"]["base"] == 2000

    def test_no_preset_or_no_clouds_is_left_alone(self) -> None:
        manual = {"clouds": {"base": 0, "density": 6}}
        assert fit_cloud_base(manual) is False
        assert manual["clouds"]["base"] == 0
        assert fit_cloud_base({}) is False
