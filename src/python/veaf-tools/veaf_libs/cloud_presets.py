"""The cloud base range of each DCS cloud preset (FEAT-CAMPAIGN-SITAC-WEATHER ticket 05).

The Mission Editor keeps a preset's base inside the preset's range; a mission written by a tool may
not. The VEAF blank mission had ``Preset1`` at base 0 (its range starts at 840 m), the Campagne
mission inherited it, and the in-game ATIS put the clouds 1000 ft under Taftanaz. The in-game
ATIS (``veafWeather.lua``, ``_dcsPresetBaseRange``) carries the same table.
"""

from __future__ import annotations

from typing import Any

#: Each preset's base range, metres above the sea: ``presetAltMin`` / ``presetAltMax`` in DCS's
#: ``Config/Effects/clouds.lua`` (DCS World OpenBeta Server, read 2026-12-12).
CLOUD_PRESET_BASE_RANGES: dict[str, tuple[int, int]] = {
    "Preset1": (840, 4200),
    "Preset2": (1260, 2520),
    "Preset3": (840, 2520),
    "Preset4": (1260, 2520),
    "Preset5": (1260, 4620),
    "Preset6": (1260, 4200),
    "Preset7": (1680, 5040),
    "Preset8": (3780, 5460),
    "Preset9": (1680, 3780),
    "Preset10": (1260, 4200),
    "Preset11": (2520, 5460),
    "Preset12": (1680, 3360),
    "Preset13": (1680, 3360),
    "Preset14": (1680, 3360),
    "Preset15": (840, 5040),
    "Preset16": (1260, 4200),
    "Preset17": (0, 2520),
    "Preset18": (0, 3780),
    "Preset19": (0, 2940),
    "Preset20": (0, 3780),
    "Preset21": (1260, 4200),
    "Preset22": (420, 4200),
    "Preset23": (840, 3360),
    "Preset24": (420, 2520),
    "Preset25": (420, 3360),
    "Preset26": (420, 2940),
    "Preset27": (420, 2520),
    "RainyPreset1": (420, 2940),
    "RainyPreset2": (840, 2520),
    "RainyPreset3": (840, 2520),
    "RainyPreset4": (1260, 4200),
    "RainyPreset5": (1260, 2520),
    "RainyPreset6": (1260, 2940),
}


def cloud_base_in_range(preset: str | None, base: float) -> float:
    """A preset's cloud base, kept inside the preset's range as the Mission Editor keeps it.

    Args:
        preset: The preset's name (``weather.clouds.preset``), or None without one.
        base: The base, metres above the sea.

    Returns:
        The base, moved to the nearest end of the range when outside it; unchanged without a
        preset, or for a preset with no known range.
    """
    span = CLOUD_PRESET_BASE_RANGES.get(preset or "")
    if span is None:
        return base
    return min(max(base, span[0]), span[1])


def fit_cloud_base(weather: dict[str, Any]) -> bool:
    """Move a mission's cloud base inside its preset's range, in place.

    Args:
        weather: The mission's ``weather`` table.

    Returns:
        True when the base was moved.
    """
    clouds = weather.get("clouds")
    if not isinstance(clouds, dict) or "base" not in clouds:
        return False
    fitted = cloud_base_in_range(clouds.get("preset"), clouds["base"])
    if fitted == clouds["base"]:
        return False
    clouds["base"] = fitted
    return True
