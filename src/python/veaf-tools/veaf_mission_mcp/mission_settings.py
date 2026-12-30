"""Mission-wide settings the editor has and the catalogue did not: date and time, bullseyes, briefing.

FIX-SCRATCH-MISSION-FINDINGS ticket 07: on GermanyCW-v6 the agent patched ``src/mission/mission``
through a Lua serializer for all three — the synthetic blank mission is dated 2016 when a Cold War
mission wants 1980, ``describe_map`` reads the bullseyes and nothing wrote them, and the briefing had
no action at all. ``FIX-MCP-AUTHORING-GAPS`` put the rule plainly: an action that does not exist is an
invitation to corrupt the mission file.

Each action targets a mission **folder** (durable) or a ``.miz`` (transient) and backs up what it
rewrites, like every other write action.
"""

from collections.abc import Callable
from datetime import date as dt_date
from pathlib import Path
from typing import Any

from veaf_libs.mission_wind import first_player_departure, has_helicopter_slot, helicopter_breaches, helicopter_places

from veaf_mission_mcp.accents import missing_accents_warnings
from veaf_mission_mcp.mission_folder import commit_mission, open_mission

#: The coalitions a mission table holds a bullseye for.
_COALITIONS: tuple[str, ...] = ("blue", "red", "neutrals")

#: Briefing fields, by the name this action takes, to the mission-table key DCS reads.
_BRIEFING_FIELDS: dict[str, str] = {
    "sortie": "sortie",
    "situation": "descriptionText",
    "blue_task": "descriptionBlueTask",
    "red_task": "descriptionRedTask",
    "neutrals_task": "descriptionNeutralsTask",
}


def set_mission_date(target: Path, *, date: str | None = None, start_time: str | None = None) -> dict[str, Any]:
    """Set the mission's date and/or start time, in place, backed up first.

    The weather variants of ``versions.yaml`` still override both per variant at build; this sets the
    base mission's, which is what a mission without variants flies and what a variant inherits when it
    names no date or time.

    Args:
        target: The mission folder or `.miz`.
        date: ``"YYYY-MM-DD"``.
        start_time: ``"HH:MM"`` or ``"HH:MM:SS"``, on the theatre's clock — the one DCS shows.

    Returns:
        ``{date, start_time, durable}`` as now written.

    Raises:
        ValueError: If neither is given, or either is not a valid date / time of day.
    """
    if date is None and start_time is None:
        raise ValueError("give a date, a start_time, or both")
    mission, content = open_mission(target)
    if date is not None:
        try:
            parsed = dt_date.fromisoformat(date)
        except ValueError as exc:
            raise ValueError(f"date must be YYYY-MM-DD, got {date!r}") from exc
        content["date"] = {"Day": parsed.day, "Month": parsed.month, "Year": parsed.year}
    if start_time is not None:
        content["start_time"] = _seconds_of_day(start_time)
    durable = commit_mission(mission, target)["durable"]
    stored = content.get("date") or {}
    seconds = int(content.get("start_time") or 0)
    return {
        "date": f"{stored.get('Year', 0):04d}-{stored.get('Month', 0):02d}-{stored.get('Day', 0):02d}",
        "start_time": f"{seconds // 3600:02d}:{seconds % 3600 // 60:02d}:{seconds % 60:02d}",
        "durable": durable,
    }


def _seconds_of_day(value: str) -> int:
    """Parse ``"HH:MM"`` / ``"HH:MM:SS"`` into seconds since midnight.

    Args:
        value: The time of day.

    Returns:
        Seconds since midnight.

    Raises:
        ValueError: If it is not a valid time of day.
    """
    parts = value.split(":")
    try:
        numbers = [int(part) for part in parts]
    except ValueError:
        numbers = []
    if len(numbers) not in (2, 3):
        raise ValueError(f"start_time must be HH:MM or HH:MM:SS, got {value!r}")
    hours, minutes, seconds = (numbers + [0])[:3]
    if not (0 <= hours < 24 and 0 <= minutes < 60 and 0 <= seconds < 60):
        raise ValueError(f"start_time must be a time of day, got {value!r}")
    return hours * 3600 + minutes * 60 + seconds


#: The cloud covers `versions[].weather.cloud_type` accepts, in the build's weather variants.
_CLOUD_TYPES = ("clear", "few", "scattered", "broken", "overcast")


def set_weather(
    target: Path,
    *,
    metar: str | None = None,
    temperature: float | None = None,
    wind_speed: float | None = None,
    wind_direction: float | None = None,
    visibility: float | None = None,
    cloud_type: str | None = None,
    cloud_height: float | None = None,
    precipitation: bool | None = None,
    fog_enabled: bool | None = None,
    clearsky: bool = False,
    reference_airfield: str | None = None,
    wind_gust: float | None = None,
    turbulence: float | None = None,
    wind_veer: float | None = None,
    wind_speed_2000: float | None = None,
    wind_direction_2000: float | None = None,
    wind_speed_8000: float | None = None,
    wind_direction_8000: float | None = None,
) -> dict[str, Any]:
    """Set the base mission's weather, in the fields DCS reads, backed up first.

    The blank mission ``prepare --theatre`` writes carries ``clouds.preset = "Preset1"`` at
    its lowest base, 840 m (0 m until FEAT-CAMPAIGN-SITAC-WEATHER ticket 05), and nothing wrote ``weather`` (FIX-SCRATCH-MISSION-FINDINGS ticket 19). This goes
    through the converter the build's weather variants use, with the same vocabulary as
    ``versions[].weather``, so a base mission and a variant can never disagree on what a field means.
    The keys it does not set (``cyclones``, dust…) keep their value.

    ``wind_speed`` is the wind **wanted 10 m above the reference airfield**, not a DCS setting
    (FEAT-MISSION-WIND-CHECK): the setting written is the one that makes DCS simulate it there. The
    answer says the wind DCS will simulate by layer, and with a helicopter slot in the mission, where the
    helicopter rule breaks.

    Args:
        target: The mission folder (durable) or a ``.miz``.
        metar: A METAR string, parsed as a variant's ``metar``; the other arguments override it.
        temperature: Ground temperature, °C.
        wind_speed: The wind wanted 10 m above the reference airfield, m/s.
        wind_direction: Where the wind comes FROM, degrees, as in a METAR.
        visibility: Visibility, metres; 9 000 m or more is written as DCS's maximum, 80 km (a METAR's 9999).
        cloud_type: One of ``clear``, ``few``, ``scattered``, ``broken``, ``overcast``.
        cloud_height: Cloud base, metres.
        precipitation: Rain.
        fog_enabled: Fog.
        clearsky: Cap to VFR-friendly conditions, as a variant's ``clearsky``.
        reference_airfield: The airfield the wind is wanted at; the METAR's station on the map wins,
            the first player departure airfield is the default.
        wind_gust: The gust, m/s, made into turbulence.
        turbulence: The turbulence, m/s as the editor shows it; wins over the gust.
        wind_veer: How far the wind turns clockwise from the surface to 2,000 m, 0-30° (20 by default).
        wind_speed_2000: The 2,000 m wind, m/s, to set it by hand.
        wind_direction_2000: Where the 2,000 m wind comes FROM; given alone, at the speed it gets by default.
        wind_speed_8000: The 8,000 m wind, m/s, to set it by hand.
        wind_direction_8000: Where the 8,000 m wind comes FROM; given alone, at the speed it gets by default.

    Returns:
        ``{weather, durable, reference_airfield, simulated_wind}`` — ``weather`` is the fields written
        (its ``wind`` the DCS setting), ``simulated_wind`` the wind DCS will simulate above the reference
        airfield by layer — and ``warnings`` when the author should know something.

    Raises:
        ValueError: If nothing is given, ``cloud_type`` is not one of the five covers, or the veer is
            outside 0-30°.
    """
    from weather_injector.weather.dcs_weather_converter import DCSWeatherConverter

    manual = (
        temperature,
        wind_speed,
        wind_direction,
        visibility,
        cloud_type,
        cloud_height,
        precipitation,
        fog_enabled,
        wind_gust,
        turbulence,
        wind_veer,
        wind_speed_2000,
        wind_direction_2000,
        wind_speed_8000,
        wind_direction_8000,
        reference_airfield,
    )
    if not metar and not clearsky and all(value is None for value in manual):
        raise ValueError("no weather given — pass a metar, clearsky, or at least one weather field")
    if cloud_type is not None and cloud_type.lower() not in _CLOUD_TYPES:
        raise ValueError(f"cloud_type must be one of {', '.join(_CLOUD_TYPES)}, got {cloud_type!r}")

    mission, content = open_mission(target)
    theatre = str(mission.theatre_content or content.get("theatre") or "").strip() or None
    conversion = DCSWeatherConverter.convert(
        metar_string=metar or "",
        temperature_celsius=temperature,
        wind_speed_mps=wind_speed,
        wind_direction_degrees=wind_direction,
        visibility_meters=visibility,
        cloud_coverage=cloud_type,
        cloud_height_meters=cloud_height,
        precipitation=precipitation,
        fog_enabled=bool(fog_enabled),
        clearsky=clearsky,
        theatre=theatre,
        reference_airfield=reference_airfield,
        departure_airfield=first_player_departure(content, theatre),
        wind_gust_mps=wind_gust,
        turbulence_mps=turbulence,
        wind_veer=wind_veer,
        wind_speed_2000=wind_speed_2000,
        wind_direction_2000=wind_direction_2000,
        wind_speed_8000=wind_speed_8000,
        wind_direction_8000=wind_direction_8000,
    )
    weather = conversion.weather
    current = content.get("weather")
    if not isinstance(current, dict):
        current = {}
        content["weather"] = current
    # `atmosphere` is the table the weather variants used to write, which DCS never read (ticket 01).
    current.pop("atmosphere", None)
    current.update(weather)
    warnings = list(conversion.warnings)
    if has_helicopter_slot(content):
        places = helicopter_places(content, theatre, _ground_lookup(theatre))
        warnings += [breach.message() for breach in helicopter_breaches(weather["wind"], places)]
    durable = commit_mission(mission, target)["durable"]
    result: dict[str, Any] = {
        "weather": weather,
        "durable": durable,
        "reference_airfield": conversion.reference.as_dict(),
        "simulated_wind": conversion.layers,
    }
    if warnings:
        result["warnings"] = warnings
    return result


def _ground_lookup(theatre: str | None) -> Callable[[float, float], float | None] | None:
    """The ground altitude at a mission ``(x, y)``, from the theatre's elevation grid when there is one."""
    from veaf_libs.terrain_elevation import grid_for_theatre  # noqa: PLC0415

    grid = grid_for_theatre(theatre) if theatre else None
    return grid.elevation_at if grid else None


def set_bullseye(target: Path, *, coalition: str, position: dict[str, float]) -> dict[str, Any]:
    """Set one coalition's bullseye, in place, backed up first.

    The weather-variant build injects each flight's BULLSEYE waypoint from here, and the in-game
    scripts announce positions relative to it, so it is worth setting before anything else.

    Args:
        target: The mission folder or `.miz`.
        coalition: ``"blue"``, ``"red"`` or ``"neutrals"``.
        position: ``{"x", "y"}`` in mission-table coordinates, as `describe_map` reports them.

    Returns:
        ``{coalition, bullseye, durable}``.

    Raises:
        ValueError: If the coalition is unknown or the position incomplete.
    """
    side = coalition.strip().lower()
    if side not in _COALITIONS:
        raise ValueError(f"coalition must be one of {', '.join(_COALITIONS)}, got {coalition!r}")
    if not isinstance(position, dict) or "x" not in position or "y" not in position:
        raise ValueError("position must be {x, y}")
    mission, content = open_mission(target)
    coalitions = content.setdefault("coalition", {})
    table = coalitions.setdefault(side, {})
    table["bullseye"] = {"x": float(position["x"]), "y": float(position["y"])}
    durable = commit_mission(mission, target)["durable"]
    return {"coalition": side, "bullseye": table["bullseye"], "durable": durable}


def read_briefing(target: Path) -> dict[str, str]:
    """Read the briefing texts where `set_briefing` writes them.

    Args:
        target: The mission folder or `.miz`.

    Returns:
        Every field `set_briefing` takes, an empty string for one the mission does not have.
    """
    mission, content = open_mission(target)
    dictionary = mission.dictionary_content or {}
    texts: dict[str, str] = {}
    for field, key in _BRIEFING_FIELDS.items():
        text = str(content.get(key) or "")
        texts[field] = str(dictionary.get(text, text))
    return texts


def set_briefing(target: Path, **texts: str | None) -> dict[str, Any]:
    """Set the briefing texts, in place, backed up first; a field left out is untouched.

    A mission saved by the editor keeps its briefing in ``l10n/DEFAULT/dictionary``: the mission
    table holds a ``DictKey_…`` reference and the dictionary the prose. The text goes where the
    mission already keeps it — written into the dictionary behind an existing key, so the key stays a
    key, or into the mission table otherwise. ``${METAR}`` and the other briefing variables are
    substituted at build, per weather variant.

    Args:
        target: The mission folder or `.miz`.
        **texts: Any of ``sortie`` (the mission's name in the briefing), ``situation``,
            ``blue_task``, ``red_task``, ``neutrals_task``.

    Returns:
        ``{written: {field: "dictionary" | "mission"}, durable}``, and ``warnings`` when a text reads as French
        written without its accents.

    Raises:
        ValueError: If a field is unknown, or none is given.
    """
    unknown = sorted(set(texts) - set(_BRIEFING_FIELDS))
    if unknown:
        raise ValueError(f"unknown briefing field(s) {', '.join(unknown)}; expected {', '.join(_BRIEFING_FIELDS)}")
    wanted = {field: text for field, text in texts.items() if text is not None}
    if not wanted:
        raise ValueError(f"give at least one of {', '.join(_BRIEFING_FIELDS)}")
    mission, content = open_mission(target)
    dictionary = mission.dictionary_content
    written: dict[str, str] = {}
    for field, text in wanted.items():
        key = _BRIEFING_FIELDS[field]
        current = content.get(key)
        if dictionary is not None and isinstance(current, str) and current in dictionary:
            dictionary[current] = text
            written[field] = "dictionary"
        else:
            content[key] = text
            written[field] = "mission"
    durable = commit_mission(mission, target)["durable"]
    result: dict[str, Any] = {"written": written, "durable": durable}
    if warnings := missing_accents_warnings(wanted):
        result["warnings"] = warnings
    return result
