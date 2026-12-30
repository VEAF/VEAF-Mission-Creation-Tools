"""Read and validate a campaign, and keep its state (FEAT-MULTI-MISSION-CAMPAIGN ticket 01).

Nothing here raises on a malformed input: every problem becomes a :class:`ValidationIssue` with a
translated message, the way `veaf-tools validate` reports a mission folder, so an author sees all
of a file's problems at once rather than the first one.
"""

from __future__ import annotations

import functools
import math
import os
import re
import tempfile
from dataclasses import asdict
from datetime import date, datetime
from pathlib import Path
from typing import Any

import yaml
from veaf_libs.atomic_replace import atomic_replace
from veaf_libs.bundled_data import read_bundled_text
from veaf_libs.dcs_airdromes import airfields_for_theatre
from veaf_libs.dcs_units_data import get_unit_category
from veaf_libs.i18n import t
from veaf_libs.magnetic import ground_distance_m
from veaf_libs.mission_validator import ERROR, WARNING, ValidationIssue

from campaign_manager.directed import parse_directed
from campaign_manager.dynamic_settings import parse_dynamic
from campaign_manager.garrison_types import parse_garrison_types
from campaign_manager.mission_conditions import start_seconds
from campaign_manager.models import (
    BRIDGEHEAD_RANGE,
    COALITIONS,
    DEFAULT_CAPTURE_SECONDS,
    DEFAULT_ECONOMY_FLOOR,
    DEFAULT_LONG_RANGE_SAM_CAP,
    DEFAULT_LONG_RANGE_SAM_SPACING,
    DEFAULT_MEDIUM_RANGE_SAM_CAP,
    DEFAULT_MEDIUM_RANGE_SAM_SPACING,
    DEFAULT_MISSION_TEMPLATE,
    DEFAULT_MISSIONS,
    DEFAULT_SIZE_CLASSES,
    DEFAULT_START_TIME,
    DEFAULT_STATE_WRITE_SECONDS,
    DESTROYABLE_ZONE_KINDS,
    ERAS,
    MODES,
    PERSISTENT_OBJECTIVE_KINDS,
    RESERVE_CATEGORIES,
    SECTOR_ZONES_WARNING,
    SIDES,
    SIZE_PARAMETER_RANGES,
    STATE_FORMAT_VERSION,
    ZONE_KINDS,
    ZONE_RADIUS_RANGE,
    CampaignDefinition,
    CampaignRules,
    CampaignState,
    CampaignZone,
    Objective,
    Sector,
    SideState,
    SizeClass,
    ZoneLocation,
    ZoneState,
)
from campaign_manager.national_economy import enemy_factories
from campaign_manager.sectors import mission_view


def _error(key: str, **kwargs: Any) -> ValidationIssue:
    """Build an error issue from a `campaign.issue.*` translation key.

    Args:
        key: The key's last part, e.g. ``unknown_zone``.
        **kwargs: The message's placeholders.

    Returns:
        The issue, at error level.
    """
    return ValidationIssue(ERROR, t(f"campaign.issue.{key}", **kwargs))


@functools.lru_cache(maxsize=1)
def _veaf_aliases() -> frozenset[str]:
    """Every unit and group alias of `veaf-units.yaml`, lowercased."""
    raw = yaml.safe_load(read_bundled_text("veaf_libs", "data", "veaf-units.yaml")) or {}
    aliases: set[str] = set()
    for section in ("units", "groups"):
        for entry in raw.get(section) or []:
            aliases.update(str(alias).lower() for alias in entry.get("aliases") or [])
    return frozenset(aliases)


def _is_known_garrison_entry(entry: str) -> bool:
    """Whether the runtime can spawn this: a VEAF unit or group alias, or a DCS unit type."""
    return entry.lower() in _veaf_aliases() or get_unit_category(entry) is not None


def _is_int(value: Any) -> bool:
    """Whether a YAML value is a whole number — a boolean is not, though Python says it is an `int`.

    Args:
        value: Any loaded value.

    Returns:
        True for an `int` that is not a `bool`.
    """
    # `True` is an `int` in Python; in a YAML file it is a mistake, not a 1.
    return isinstance(value, int) and not isinstance(value, bool)


def _is_number(value: Any) -> bool:
    """Whether a YAML value is a finite number, boolean excluded.

    Args:
        value: Any loaded value.

    Returns:
        True for a finite `int` or `float`.
    """
    return (_is_int(value) or isinstance(value, float)) and math.isfinite(value)


# ---------------------------------------------------------------------------
# campaign.yaml
# ---------------------------------------------------------------------------


#: The SAM batteries a zone or a size class asks for, by flag, with the default cap per side and spacing in metres
#: of their block, the flag with an `s` (`long_range_sams`, `medium_range_sams`).
SAM_BATTERIES: dict[str, tuple[int, int]] = {
    "long_range_sam": (DEFAULT_LONG_RANGE_SAM_CAP, DEFAULT_LONG_RANGE_SAM_SPACING),
    "medium_range_sam": (DEFAULT_MEDIUM_RANGE_SAM_CAP, DEFAULT_MEDIUM_RANGE_SAM_SPACING),
}


def _parse_size_classes(raw: Any, issues: list[ValidationIssue]) -> dict[str, SizeClass]:
    """Read `size_classes`: the shipped classes, overridden or extended by the campaign's.

    Args:
        raw: The block as loaded, or ``None``.
        issues: Where every problem found is appended.

    Returns:
        Every size class by name; a class with an error keeps its shipped values, or is left out
        when it is new.
    """
    classes = dict(DEFAULT_SIZE_CLASSES)
    if raw is None:
        return classes
    if not isinstance(raw, dict):
        issues.append(_error("malformed_block", block="size_classes"))
        return classes
    for name, params in raw.items():
        name = str(name)
        if not isinstance(params, dict):
            issues.append(_error("malformed_block", block=f"size_classes.{name}"))
            continue
        base = DEFAULT_SIZE_CLASSES.get(name)
        values: dict[str, Any] = (
            asdict(base) if base else {"name": name, "long_range_sam": False, "medium_range_sam": False}
        )
        valid = True
        for param, value in params.items():
            if param in SIZE_PARAMETER_RANGES:
                low, high = SIZE_PARAMETER_RANGES[param]
                if not _is_int(value) or not low <= value <= high:
                    issues.append(_error("bad_size_parameter", size=name, field=param, value=value, low=low, high=high))
                    valid = False
                    continue
            elif param in SAM_BATTERIES:
                if not isinstance(value, bool):
                    issues.append(_error(f"bad_{param}", size=name))
                    valid = False
                    continue
            else:
                issues.append(_error("unknown_size_parameter", size=name, field=param))
                valid = False
                continue
            values[param] = value
        missing = sorted(p for p in SIZE_PARAMETER_RANGES if p not in values)
        if missing:
            issues.append(_error("incomplete_size_class", size=name, missing=", ".join(missing)))
            valid = False
        if valid:
            classes[name] = SizeClass(**values)
    return classes


def _parse_reserves(raw: Any, issues: list[ValidationIssue]) -> dict[str, dict[str, int]]:
    """Read `sides`: each coalition's starting reserve, every category defaulting to zero.

    Args:
        raw: The block as loaded, or ``None``.
        issues: Where every problem found is appended.

    Returns:
        The reserve of both coalitions, by category.
    """
    reserves = {side: dict.fromkeys(RESERVE_CATEGORIES, 0) for side in COALITIONS}
    if raw is None:
        return reserves
    if not isinstance(raw, dict):
        issues.append(_error("malformed_block", block="sides"))
        return reserves
    for side, block in raw.items():
        if side not in COALITIONS:
            issues.append(_error("unknown_coalition", side=side))
            continue
        reserve = block.get("reserve") if isinstance(block, dict) else None
        if not isinstance(reserve, dict):
            issues.append(_error("malformed_block", block=f"sides.{side}"))
            continue
        for category, value in reserve.items():
            if category not in RESERVE_CATEGORIES or not _is_int(value) or value < 0:
                issues.append(_error("bad_reserve", side=side, category=category, value=value))
                continue
            reserves[side][category] = value
    return reserves


def _parse_rules(raw: Any, issues: list[ValidationIssue]) -> CampaignRules:
    """Read `rules`: the fixed rules of the turn between missions, each overriding its default.

    Args:
        raw: The block as loaded, or ``None``.
        issues: Where every problem found is appended.

    Returns:
        The rules; an invalid one keeps its default.
    """
    if raw is None:
        return CampaignRules()
    if not isinstance(raw, dict):
        issues.append(_error("malformed_block", block="rules"))
        return CampaignRules()
    values: dict[str, Any] = {}
    for name, value in raw.items():
        if name == "repairs_per_mission" and _is_int(value) and value >= 0:
            values[name] = value
        elif name in ("counter_attack", "assault_convoys") and isinstance(value, bool):
            values[name] = value
        elif name == "assault_seconds" and _is_int(value) and value > 0:
            values[name] = value
        elif name == "intel_seconds" and _is_int(value) and value >= 0:
            values[name] = value
        elif (
            name == "logistics_output"
            and isinstance(value, dict)
            and all(k in RESERVE_CATEGORIES and _is_int(v) and v >= 0 for k, v in value.items())
        ):
            values[name] = {category: value.get(category, 0) for category in RESERVE_CATEGORIES}
        else:
            issues.append(_error("bad_rule", rule=name))
    return CampaignRules(**values)


def _parse_seconds(head: dict[str, Any], setting: str, default: int, issues: list[ValidationIssue]) -> int:
    """Read a duration of the `campaign` block, in whole seconds.

    Args:
        head: The `campaign` block.
        setting: The key, e.g. ``capture_seconds``.
        default: The value when the key is absent or invalid.
        issues: Where a problem found is appended.

    Returns:
        The duration.
    """
    value = head.get(setting, default)
    if not _is_int(value) or value < 1:
        issues.append(_error("bad_seconds", setting=setting, value=value))
        return default
    return int(value)


def _parse_start_date(raw: Any, issues: list[ValidationIssue]) -> date | None:
    """Read the first mission's date: ``YYYY-MM-DD``, which YAML may already have made a date.

    Args:
        raw: The `start_date` value, ``None`` when absent.
        issues: Where a problem found is appended.

    Returns:
        The date, or ``None`` when absent or invalid.
    """
    if raw is None:
        return None
    if isinstance(raw, date) and not isinstance(raw, datetime):
        return raw
    try:
        return date.fromisoformat(str(raw))
    except ValueError:
        issues.append(_error("bad_start_date", value=raw))
        return None


def parse_players(raw: object) -> tuple[int, int]:
    """Read how many players are expected: a count (``6``) or a range (``"5-7"``).

    Args:
        raw: The value, from `campaign.yaml` or the command line.

    Returns:
        The fewest and the most expected; both the same for a single count.

    Raises:
        ValueError: Not a count of at least one player, or a range that runs backwards.
    """
    if isinstance(raw, int) and _is_int(raw):
        low = high = raw
    elif isinstance(raw, str) and re.fullmatch(r"\s*\d+\s*(-\s*\d+\s*)?", raw):
        parts = [int(part) for part in raw.split("-")]
        low, high = parts[0], parts[-1]
    else:
        raise ValueError(raw)
    if low < 1 or high < low:
        raise ValueError(raw)
    return low, high


def _parse_start_time(raw: Any, issues: list[ValidationIssue]) -> str:
    """Read when each mission starts: a clock time or a solar expression.

    Args:
        raw: The `start_time` value.
        issues: Where a problem found is appended.

    Returns:
        The expression, or the default when invalid.
    """
    try:
        start_seconds(str(raw), 21600, 72000)
    except ValueError:
        issues.append(_error("bad_start_time", value=raw))
        return DEFAULT_START_TIME
    return str(raw)


def _parse_location(zone: str, raw: Any, theatre: str | None, issues: list[ValidationIssue]) -> ZoneLocation | None:
    """Read a zone's `at`: an airfield of the theatre, spelt as DCS spells it, or coordinates.

    Args:
        zone: The zone's name, for the messages.
        raw: The `at` value as loaded.
        theatre: The campaign's theatre, or ``None`` when it is unknown (already reported).
        issues: Where a problem found is appended.

    Returns:
        The location, or ``None`` when it is invalid.
    """
    if isinstance(raw, dict) and set(raw) == {"airfield"}:
        wanted = str(raw["airfield"])
        if theatre is None:
            return None  # the unknown theatre is already reported
        for airfield in airfields_for_theatre(theatre):
            if str(airfield["name"]).lower() == wanted.lower():
                return ZoneLocation(airfield=str(airfield["name"]))
        issues.append(_error("unknown_airfield", zone=zone, airfield=wanted, theatre=theatre))
        return None
    if isinstance(raw, dict) and set(raw) == {"lat", "lon"}:
        lat, lon = raw["lat"], raw["lon"]
        if _is_number(lat) and _is_number(lon) and -90 <= lat <= 90 and -180 <= lon <= 180:
            return ZoneLocation(lat=float(lat), lon=float(lon))
    issues.append(_error("bad_location", zone=zone))
    return None


def _parse_zone(
    index: int, raw: Any, theatre: str | None, size_classes: dict[str, SizeClass], issues: list[ValidationIssue]
) -> CampaignZone | None:
    """Read one zone of `zones`.

    Args:
        index: Its position in the list, from 1, for a zone with no name.
        raw: The entry as loaded.
        theatre: The campaign's theatre, or ``None`` when it is unknown (already reported).
        size_classes: The size classes it may name.
        issues: Where every problem found is appended.

    Returns:
        The zone, or ``None`` when any of its fields is invalid.
    """
    if not isinstance(raw, dict) or not raw.get("name"):
        issues.append(_error("zone_without_name", index=index))
        return None
    name = str(raw["name"])
    count = len(issues)
    location = _parse_location(name, raw.get("at"), theatre, issues)

    size = str(raw.get("size", ""))
    if size not in size_classes:
        issues.append(_error("unknown_size", zone=name, size=size, known=", ".join(sorted(size_classes))))

    side = str(raw.get("side", ""))
    if side not in SIDES:
        issues.append(_error("unknown_side", zone=name, side=side))

    kind = raw.get("kind")
    if kind is not None and kind not in ZONE_KINDS:
        issues.append(_error("unknown_kind", zone=name, kind=kind, known=", ".join(ZONE_KINDS)))

    garrison: tuple[str, ...] | None = None
    if "garrison" in raw:
        entries = raw["garrison"]
        if not isinstance(entries, list) or not entries:
            issues.append(_error("empty_garrison", zone=name))
        else:
            garrison = tuple(str(entry) for entry in entries)
            for entry in garrison:
                if not _is_known_garrison_entry(entry):
                    issues.append(_error("unknown_garrison_entry", zone=name, entry=entry))

    radius = raw.get("radius", 2000)
    low, high = ZONE_RADIUS_RANGE
    if not _is_int(radius) or not low <= radius <= high:
        issues.append(_error("bad_radius", zone=name, value=radius, low=low, high=high))

    texts: dict[str, str | None] = {}
    for key in ("display_name", "intel"):
        value = raw.get(key)
        if value is not None and (not isinstance(value, str) or not value.strip()):
            issues.append(_error("bad_zone_text", zone=name, field=key))
        texts[key] = value.strip() if isinstance(value, str) else None

    batteries: dict[str, bool | None] = {}
    for battery in SAM_BATTERIES:
        value = raw.get(battery)
        if value is not None and not isinstance(value, bool):
            issues.append(_error(f"bad_zone_{battery}", zone=name))
        batteries[battery] = value

    if len(issues) > count or location is None:
        return None
    return CampaignZone(
        name=name,
        location=location,
        size=size,
        side=side,
        kind=kind,
        garrison=garrison,
        radius=radius,
        display_name=texts["display_name"],
        intel=texts["intel"],
        long_range_sam=batteries["long_range_sam"],
        medium_range_sam=batteries["medium_range_sam"],
    )


def _parse_sam_limits(battery: str, raw: Any, issues: list[ValidationIssue]) -> tuple[int, int]:
    """Read `long_range_sams` or `medium_range_sams`: how many zones of a side may hold one, and how far apart.

    Args:
        battery: A key of `SAM_BATTERIES`.
        raw: The block as loaded, or ``None``.
        issues: Where every problem found is appended.

    Returns:
        ``(per_side, min_spacing)``; an invalid value keeps its default.
    """
    cap, spacing = SAM_BATTERIES[battery]
    block = f"{battery}s"
    if raw is None:
        return cap, spacing
    if not isinstance(raw, dict):
        issues.append(_error("malformed_block", block=block))
        return cap, spacing
    for name, value in raw.items():
        if name == "per_side" and _is_int(value) and value >= 0:
            cap = value
        elif name == "min_spacing" and _is_int(value) and value >= 0:
            spacing = value
        else:
            issues.append(_error(f"bad_{block}", setting=name))
    return cap, spacing


def _zone_lat_lon(theatre: str, zone: CampaignZone) -> tuple[float, float] | None:
    """A zone's centre as ``(lat, lon)``, or ``None`` when its airfield has no known position."""
    if zone.location.airfield is None:
        if zone.location.lat is None or zone.location.lon is None:
            return None
        return zone.location.lat, zone.location.lon
    for airfield in airfields_for_theatre(theatre):
        if airfield["name"] == zone.location.airfield:
            return float(airfield["lat"]), float(airfield["lon"])
    return None


def _check_sam_batteries(campaign: CampaignDefinition, issues: list[ValidationIssue]) -> None:
    """Refuse more SAM batteries of a kind per declared side than its cap, and two of a side closer than its spacing.

    On the first server flight of a persistent campaign (2026-11-16), every airfield zone drew a long-range one: two
    SA-5 17 nautical miles apart put the whole front under 240 km of missile reach. The medium-range batteries
    (FEAT-CAMPAIGN-AIR-DEFENCE-VARIETY 02) are capped and spaced the same way, by their own block.

    Args:
        campaign: The campaign, parsed.
        issues: Where every problem found is appended.
    """
    _check_sam_battery(
        campaign,
        "long_range_sam",
        [zone for zone in campaign.zones if campaign.has_long_range_sam(zone)],
        (campaign.long_range_sam_cap, campaign.long_range_sam_spacing),
        issues,
    )
    _check_sam_battery(
        campaign,
        "medium_range_sam",
        [zone for zone in campaign.zones if campaign.has_medium_range_sam(zone)],
        (campaign.medium_range_sam_cap, campaign.medium_range_sam_spacing),
        issues,
    )


def _check_sam_battery(
    campaign: CampaignDefinition,
    battery: str,
    holders: list[CampaignZone],
    limits: tuple[int, int],
    issues: list[ValidationIssue],
) -> None:
    """Check one kind of battery against its cap per side and its spacing.

    Args:
        campaign: The campaign, parsed.
        battery: A key of `SAM_BATTERIES`, which names the messages.
        holders: The zones holding one, in declaration order.
        limits: ``(per_side, min_spacing)``.
        issues: Where every problem found is appended.
    """
    cap, spacing = limits
    for side in SIDES:
        named = [zone.name for zone in holders if zone.side == side]
        if len(named) > cap:
            issues.append(_error(f"too_many_{battery}s", side=side, count=len(named), cap=cap, zones=", ".join(named)))
    for index, zone in enumerate(holders):
        here = _zone_lat_lon(campaign.theatre, zone)
        for other in holders[index + 1 :]:
            if other.side != zone.side:
                continue  # two sides' batteries facing each other are a front, not an umbrella doubled
            there = _zone_lat_lon(campaign.theatre, other)
            if here is None or there is None:
                continue
            distance = ground_distance_m(here[0], here[1], there[0], there[1])
            if distance < spacing:
                issues.append(
                    _error(
                        f"{battery}s_too_close",
                        zone=zone.name,
                        other=other.name,
                        km=round(distance / 1000),
                        spacing=round(spacing / 1000),
                    )
                )


def _parse_connections(raw: Any, names: set[str], issues: list[ValidationIssue]) -> list[tuple[str, str]]:
    """Read `connections`: pairs of declared zones.

    Args:
        raw: The block as loaded, or ``None``.
        names: Every zone name declared, valid or not.
        issues: Where every problem found is appended.

    Returns:
        The valid connections, in declaration order.
    """
    connections: list[tuple[str, str]] = []
    if raw is None:
        return connections
    if not isinstance(raw, list):
        issues.append(_error("malformed_block", block="connections"))
        return connections
    for connection in raw:
        if not isinstance(connection, list) or len(connection) != 2:
            issues.append(_error("bad_connection", connection=connection))
            continue
        a, b = str(connection[0]), str(connection[1])
        if a == b:
            issues.append(_error("self_connection", zone=a))
            continue
        unknown = [zone for zone in (a, b) if zone not in names]
        for zone in unknown:
            issues.append(_error("connection_unknown_zone", zone=zone))
        if not unknown:
            connections.append((a, b))
    return connections


def _unreachable(zones: list[str], connections: list[tuple[str, str]]) -> list[str]:
    """The zones not reachable from the first one, in declaration order."""
    if not zones:
        return []
    reached = {zones[0]}
    frontier = [zones[0]]
    while frontier:
        current = frontier.pop()
        for a, b in connections:
            for here, there in ((a, b), (b, a)):
                if here == current and there not in reached:
                    reached.add(there)
                    frontier.append(there)
    return [zone for zone in zones if zone not in reached]


def _parse_objectives(
    raw: Any,
    declared: list[str],
    zones: dict[str, CampaignZone],
    issues: list[ValidationIssue],
    mode: str = "episodic",
    named: dict[str, set[str]] | None = None,
) -> list[Objective]:
    """Read `campaign.objectives`, warning when there is none.

    A persistent campaign's objectives are judged in Lua at run time (FEAT-CAMPAIGN-CHAINED-MISSIONS 01): they add
    the kinds of `PERSISTENT_OBJECTIVE_KINDS`, and refuse what the runtime cannot measure.

    Args:
        raw: The list as loaded, or ``None``.
        declared: Every zone name declared, valid or not.
        zones: The valid zones, by name.
        issues: Where every problem found is appended.
        mode: The campaign's mode.
        named: The names an objective may point at, by kind: the `groups`, `humanitarian_convoys` and `areas` declared
            (FEAT-CAMPAIGN-DIRECTED-OBJECTIVES).

    Returns:
        The valid objectives, in declaration order.
    """
    objectives: list[Objective] = []
    if raw is None:
        raw = []
    if not isinstance(raw, list):
        issues.append(_error("malformed_block", block="campaign.objectives"))
        return objectives
    if not raw:
        issues.append(ValidationIssue(WARNING, t("campaign.issue.no_objectives")))
    persistent = mode == "persistent"
    for index, entry in enumerate(raw, start=1):
        objective: Objective | None = None
        if isinstance(entry, dict) and len(entry) == 1:
            ((kind, value),) = entry.items()
            if kind == "capture" and isinstance(value, list) and value:
                objective = Objective("capture", tuple(str(zone) for zone in value))
            elif kind == "capture" and isinstance(value, dict):
                if not persistent:
                    issues.append(_error("objective_persistent_only", kind=kind, index=index))
                    continue
                objective = _parse_held_capture(value)
            elif kind == "destroy" and isinstance(value, dict) and value.get("zone"):
                objective = Objective("destroy", (str(value["zone"]),), value.get("kind"))
            elif kind in PERSISTENT_OBJECTIVE_KINDS:
                if not persistent:
                    issues.append(_error("objective_persistent_only", kind=kind, index=index))
                    continue
                objective = _parse_persistent_objective(str(kind), value)
        if objective is None:
            issues.append(_error("bad_objective", index=index))
            continue
        known = True
        if objective.target is not None and objective.target not in (named or {}).get(objective.kind, set()):
            issues.append(
                _error("unknown_name", setting=f"objectives[{index}].{objective.kind}", name=objective.target)
            )
            known = False
        for zone in objective.zones:
            if zone not in declared:
                issues.append(_error("objective_unknown_zone", zone=zone))
                known = False
        if known and objective.target_kind is not None:
            zone = objective.zones[0]
            # A zone declared but invalid is already reported; its kind says nothing.
            if zone in zones and zones[zone].kind != objective.target_kind:
                issues.append(_error("objective_kind_mismatch", zone=zone, kind=objective.target_kind))
                known = False
        if known and persistent and objective.kind == "destroy" and objective.target_kind not in DESTROYABLE_ZONE_KINDS:
            # a persistent `destroy` counts the buildings of a factory or a depot: a garrison is not measured
            issues.append(_error("objective_not_measurable", zone=objective.zones[0]))
            known = False
        if known:
            objectives.append(objective)
    if objectives and len(objectives) == len(raw) and all(objective.kind == "spare" for objective in objectives):
        # a zone to spare is a constraint: it can only fail, so alone it leaves nothing to win (#1570)
        issues.append(_error("objectives_only_spare"))
    return objectives


def _minutes(value: Any) -> int | None:
    """A whole, positive number of minutes as seconds, or ``None`` when it is not one."""
    if _is_int(value) and value >= 1:
        return int(value) * 60
    return None


def _parse_held_capture(value: dict[str, Any]) -> Objective | None:
    """Read `capture: {zones, hold_minutes}`: the zones held that long in a row (FEAT-CAMPAIGN-DIRECTED-OBJECTIVES 06).

    Args:
        value: The mapping after the key.

    Returns:
        The objective, or ``None`` when the value does not fit.
    """
    zones, hold = value.get("zones"), _minutes(value.get("hold_minutes"))
    if set(value) != {"zones", "hold_minutes"} or not isinstance(zones, list) or not zones or hold is None:
        return None
    return Objective("capture", tuple(str(zone) for zone in zones), hold_seconds=hold)


def _parse_mapped_objective(kind: str, value: dict[str, Any]) -> Objective | None:
    """Read the mapping of a `defend_site`, `escort_convoy` or `deny_area` objective (FEAT-CAMPAIGN-DIRECTED-OBJECTIVES).

    Args:
        kind: The objective's kind.
        value: The mapping after the key.

    Returns:
        The objective, or ``None`` when the value does not fit the kind.
    """
    if kind == "defend_site":
        zone, hold, losses = value.get("zone"), _minutes(value.get("hold_minutes")), value.get("max_losses", 0)
        if set(value) <= {"zone", "hold_minutes", "max_losses"} and zone and hold and _is_int(losses) and losses >= 0:
            return Objective(kind, (str(zone),), "civilian", hold_seconds=hold, limit=int(losses))
    elif kind == "escort_convoy":
        convoy, arrive = value.get("convoy"), value.get("arrive", 1)
        if set(value) <= {"convoy", "arrive"} and isinstance(convoy, str) and _is_int(arrive) and arrive >= 1:
            return Objective(kind, (), target=convoy, limit=int(arrive))
    elif kind == "deny_area":
        area, hold, entries = value.get("area"), _minutes(value.get("hold_minutes")), value.get("max_entries", 0)
        ground, ceiling = value.get("ground", True), value.get("ceiling")
        fits = set(value) <= {"area", "hold_minutes", "max_entries", "ground", "ceiling"}
        fits = fits and isinstance(area, str) and hold is not None and _is_int(entries) and entries >= 0
        fits = fits and isinstance(ground, bool) and (ceiling is None or (_is_int(ceiling) and ceiling >= 1))
        if fits and (ground or ceiling is not None):
            return Objective(
                kind, (), target=area, hold_seconds=hold, limit=int(entries), ground=ground, ceiling=ceiling
            )
    return None


def _parse_persistent_objective(kind: str, value: Any) -> Objective | None:
    """Read the value of a persistent-only objective.

    Args:
        kind: One of `PERSISTENT_OBJECTIVE_KINDS`.
        value: What follows the key: a positive whole number of convoys or raids, a zone's or a group's name, or the
            mapping of a `defend_site`, `escort_convoy` or `deny_area`.

    Returns:
        The objective, or ``None`` when the value does not fit the kind.
    """
    if kind in ("intercept_convoys", "intercept_raids"):
        if isinstance(value, int) and not isinstance(value, bool) and value >= 1:
            return Objective(kind, (), count=value)
        return None
    if isinstance(value, dict):
        return _parse_mapped_objective(kind, value)
    if kind in ("defend_site", "escort_convoy", "deny_area"):
        return None
    if kind == "destroy_group":
        return Objective(kind, (), target=value) if isinstance(value, str) and value else None
    if isinstance(value, str) and value:
        return Objective(kind, (value,))
    return None


def _check_objectives(campaign: CampaignDefinition, issues: list[ValidationIssue]) -> None:
    """Refuse an objective the campaign cannot meet: a battery that no zone holds, a site the players do not hold at
    the start, more vehicles to arrive than the convoy brings.

    Args:
        campaign: The campaign, parsed.
        issues: Where every problem found is appended.
    """
    convoys = {convoy["name"]: convoy for convoy in campaign.directed.get("humanitarian_convoys", [])}
    for objective in campaign.objectives:
        if objective.kind == "defend_site":
            # failed at the first look otherwise: a site the players do not hold is a site already lost
            site = campaign.zone(objective.zones[0])
            if site.side != campaign.player_side:
                issues.append(_error("objective_site_not_held", zone=site.name, side=campaign.player_side))
            continue
        if objective.kind == "escort_convoy" and objective.target in convoys:
            vehicles = convoys[objective.target]["vehicles"]
            brought = len(vehicles) if isinstance(vehicles, list) else int(vehicles)
            if (objective.limit or 1) > brought:
                issues.append(_error("objective_convoy_too_small", convoy=objective.target, brought=brought))
            continue
        if objective.kind != "destroy_battery":
            continue
        zone = campaign.zone(objective.zones[0])
        if not campaign.has_long_range_sam(zone):
            issues.append(_error("objective_no_battery", zone=zone.name))
        elif zone.garrison:
            # an explicit garrison list replaces the drawn one, battery included: the objective could never be met
            issues.append(_error("objective_battery_explicit_garrison", zone=zone.name))


def _parse_economy_floor(raw: Any, issues: list[ValidationIssue]) -> float:
    """Read `economy.floor`: the share of the enemy's capacity a chained mission's economy never falls below.

    Args:
        raw: The `economy` block as loaded, or ``None``.
        issues: Where every problem found is appended.

    Returns:
        The floor, from 0 to 1; the default when the block does not set it.
    """
    if raw is None:
        return DEFAULT_ECONOMY_FLOOR
    floor: Any = raw.get("floor", DEFAULT_ECONOMY_FLOOR) if isinstance(raw, dict) and set(raw) <= {"floor"} else None
    if floor is None or not _is_number(floor) or not 0 <= floor <= 1:
        issues.append(_error("bad_economy_floor"))
        return DEFAULT_ECONOMY_FLOOR
    return float(floor)


def _parse_sectors(
    raw: Any,
    mode: str,
    declared: list[str],
    zones: dict[str, CampaignZone],
    issues: list[ValidationIssue],
    named: dict[str, set[str]] | None = None,
) -> list[Sector]:
    """Read `sectors`: the missions of a campaign of chained persistent missions (FEAT-CAMPAIGN-CHAINED-MISSIONS 03).

    Args:
        raw: The list as loaded, or ``None``.
        mode: The campaign's mode: only a persistent campaign has sectors.
        declared: Every zone name declared, valid or not.
        zones: The valid zones, by name.
        issues: Where every problem found is appended.

    Returns:
        The valid sectors, in flying order; empty when the campaign has none.
    """
    if raw is None:
        return []
    if mode != "persistent":
        issues.append(_error("sectors_persistent_only"))
        return []
    if not isinstance(raw, list) or not raw:
        issues.append(_error("malformed_block", block="sectors"))
        return []
    sectors: list[Sector] = []
    owner: dict[str, str] = {}
    for index, entry in enumerate(raw, start=1):
        if (
            not isinstance(entry, dict)
            or not entry.get("name")
            or not isinstance(entry.get("zones"), list)
            or not entry["zones"]
            or not all(isinstance(zone, str) for zone in entry["zones"])
        ):
            issues.append(_error("bad_sector", index=index))
            continue
        name = str(entry["name"])
        sector_zones = [str(zone) for zone in entry["zones"]]
        bridgehead = _parse_bridgehead(entry.get("bridgehead"), name, index, owner, issues)
        for zone in sector_zones:
            if zone not in declared:
                issues.append(_error("sector_unknown_zone", sector=name, zone=zone))
            elif zone in owner:
                issues.append(_error("sector_zone_twice", sector=name, zone=zone, other=owner[zone]))
            else:
                owner[zone] = name
        if len(sector_zones) > SECTOR_ZONES_WARNING:
            issues.append(
                ValidationIssue(
                    WARNING,
                    t("campaign.issue.sector_large", sector=name, count=len(sector_zones), limit=SECTOR_ZONES_WARNING),
                )
            )
        objectives = _parse_objectives(entry.get("objectives"), declared, zones, issues, mode, named)
        reachable = {*sector_zones, *bridgehead}
        for objective in objectives:
            for zone in objective.zones:
                if zone not in reachable:
                    issues.append(_error("objective_outside_sector", sector=name, zone=zone))
        sectors.append(Sector(name, tuple(sector_zones), tuple(bridgehead), tuple(objectives)))
    for zone in declared:
        if zone not in owner and not any(zone in sector.bridgehead for sector in sectors):
            issues.append(ValidationIssue(WARNING, t("campaign.issue.zone_in_no_sector", zone=zone)))
    return sectors


def _parse_bridgehead(
    raw: Any, sector: str, index: int, owner: dict[str, str], issues: list[ValidationIssue]
) -> list[str]:
    """Read a sector's bridgehead: two to four zones of the sectors before it, none for the first.

    Args:
        raw: The sector's `bridgehead`, or ``None``.
        sector: The sector's name.
        index: The sector's number, from 1.
        owner: The sector each zone seen so far belongs to.
        issues: Where every problem found is appended.

    Returns:
        The zones named, valid or not.
    """
    if raw is None:
        if index > 1:
            issues.append(
                _error("bridgehead_size", sector=sector, count=0, low=BRIDGEHEAD_RANGE[0], high=BRIDGEHEAD_RANGE[1])
            )
        return []
    if index == 1:
        issues.append(_error("first_sector_bridgehead", sector=sector))
        return []
    if not isinstance(raw, list) or not all(isinstance(zone, str) for zone in raw):
        issues.append(_error("malformed_block", block=f"sectors[{index}].bridgehead"))
        return []
    low, high = BRIDGEHEAD_RANGE
    if not low <= len(raw) <= high:
        issues.append(_error("bridgehead_size", sector=sector, count=len(raw), low=low, high=high))
    for zone in raw:
        if zone not in owner:
            issues.append(_error("bridgehead_not_earlier", sector=sector, zone=zone))
    return [str(zone) for zone in raw]


def _check_missions(campaign: CampaignDefinition, issues: list[ValidationIssue]) -> None:
    """Check what depends on the zones a mission holds: its batteries, its objectives, its connections.

    A campaign of one mission is checked whole. A campaign of sectors is checked mission by mission, on the view each
    mission is built from, since the caps of long- and medium-range batteries are per mission, not per theatre.

    Args:
        campaign: The campaign, parsed.
        issues: Where every problem found is appended.
    """
    if not campaign.sectors:
        _check_sam_batteries(campaign, issues)
        _check_objectives(campaign, issues)
        return
    told: set[str] = set()
    for mission in range(1, len(campaign.sectors) + 1):
        view = mission_view(campaign, mission)
        found: list[ValidationIssue] = []
        if not enemy_factories(view):
            found.append(_error("sector_no_factory", sector=campaign.sectors[mission - 1].name))
        _check_sam_batteries(view, found)
        _check_objectives(view, found)
        unreachable = _unreachable([zone.name for zone in view.zones], list(view.connections))
        if unreachable:
            found.append(
                _error("sector_disconnected", sector=campaign.sectors[mission - 1].name, zones=", ".join(unreachable))
            )
        for issue in found:
            if issue.message not in told:
                told.add(issue.message)
                issues.append(issue)


def _parse_mission_file(raw: Any, mode: str, issues: list[ValidationIssue]) -> str | None:
    """Read `mission_file`, the name a persistent campaign gives its mission's file (FEAT-CAMPAIGN-MISSION-FILE).

    The server browser shows the file's name, and the build's date changes it at every redeploy.

    Args:
        raw: The value under `campaign.mission_file`, or ``None`` when absent.
        mode: The campaign's mode; only a persistent campaign may name its file.
        issues: Where the problems found are added.

    Returns:
        The name without its `.miz`, or ``None`` when absent or wrong.
    """
    if raw is None:
        return None
    match = re.fullmatch(r"([A-Za-z0-9_-]+)(\.miz)?", raw, re.IGNORECASE) if isinstance(raw, str) else None
    if match is None:
        issues.append(_error("bad_mission_file", value=raw))
        return None
    if mode != "persistent":
        # a multi-mission campaign's missions each need `_NoMizedit` in their name, and a file of their own
        issues.append(_error("mission_file_needs_persistent"))
        return None
    return match.group(1)


def parse_campaign(raw: Any) -> tuple[CampaignDefinition | None, list[ValidationIssue]]:
    """Read a loaded `campaign.yaml` into a campaign, reporting every problem found.

    Args:
        raw: The YAML document as loaded, whatever its shape.

    Returns:
        The campaign, or ``None`` when any error was found, and every issue — errors and
        warnings — in the order they were found.
    """
    issues: list[ValidationIssue] = []
    if not isinstance(raw, dict) or "campaign" not in raw:
        return None, [_error("missing_block", block="campaign")]
    head = raw["campaign"]
    if not isinstance(head, dict):
        return None, [_error("malformed_block", block="campaign")]

    name = head.get("name")
    if not name:
        issues.append(_error("missing_name"))

    theatre: str | None = str(head.get("theatre", ""))
    if not airfields_for_theatre(theatre or ""):
        issues.append(_error("unknown_theatre", theatre=theatre))
        theatre = None

    era = str(head.get("era", "MODERN"))
    if era not in ERAS:
        issues.append(_error("unknown_era", era=era, known=", ".join(ERAS)))

    missions = head.get("missions", DEFAULT_MISSIONS)
    if not _is_int(missions) or missions < 1:
        issues.append(_error("bad_missions", value=missions))

    player_side = str(head.get("player_side", "blue"))
    if player_side not in COALITIONS:
        issues.append(_error("bad_player_side", side=player_side))

    start_date = _parse_start_date(head.get("start_date"), issues)
    start_time = _parse_start_time(head.get("start_time", DEFAULT_START_TIME), issues)
    players: tuple[int, int] | None = None
    if head.get("players") is not None:
        try:
            players = parse_players(head["players"])
        except ValueError:
            issues.append(_error("bad_players", value=head["players"]))
    mode = str(head.get("mode", "episodic"))
    if mode not in MODES:
        issues.append(_error("unknown_mode", mode=mode, known=", ".join(MODES)))
    mission_file = _parse_mission_file(head.get("mission_file"), mode, issues)
    dynamic = parse_dynamic(raw.get("dynamic"), issues, era)
    garrison_types = parse_garrison_types(raw.get("garrison_types"), issues)
    economy_floor = _parse_economy_floor(raw.get("economy"), issues)
    if garrison_types and mode != "persistent":
        issues.append(ValidationIssue(WARNING, t("campaign.issue.garrison_types_persistent_only")))
    raw_sides = raw.get("sides")
    declared_reserves = tuple(side for side in COALITIONS if isinstance(raw_sides, dict) and side in raw_sides)
    capture_seconds = _parse_seconds(head, "capture_seconds", DEFAULT_CAPTURE_SECONDS, issues)
    state_write_seconds = _parse_seconds(head, "state_write_seconds", DEFAULT_STATE_WRITE_SECONDS, issues)
    size_classes = _parse_size_classes(raw.get("size_classes"), issues)
    reserves = _parse_reserves(raw.get("sides"), issues)
    rules = _parse_rules(raw.get("rules"), issues)
    long_range_sam_cap, long_range_sam_spacing = _parse_sam_limits("long_range_sam", raw.get("long_range_sams"), issues)
    medium_range_sam_cap, medium_range_sam_spacing = _parse_sam_limits(
        "medium_range_sam", raw.get("medium_range_sams"), issues
    )

    raw_zones = raw.get("zones")
    if not isinstance(raw_zones, list):
        issues.append(_error("no_zones") if raw_zones is None else _error("malformed_block", block="zones"))
        raw_zones = []
    elif not raw_zones:
        issues.append(_error("no_zones"))

    zones: dict[str, CampaignZone] = {}
    declared: list[str] = []
    for index, raw_zone in enumerate(raw_zones, start=1):
        zone = _parse_zone(index, raw_zone, theatre, size_classes, issues)
        zone_name = str(raw_zone.get("name")) if isinstance(raw_zone, dict) and raw_zone.get("name") else None
        if zone_name is None:
            continue
        if zone_name in declared:
            issues.append(_error("duplicate_zone", zone=zone_name))
            continue
        declared.append(zone_name)
        if zone is not None:
            zones[zone_name] = zone

    connections = _parse_connections(raw.get("connections"), set(declared), issues)
    unreachable = _unreachable(declared, connections)
    if unreachable:
        issues.append(_error("disconnected", zones=", ".join(unreachable)))

    directed = parse_directed(raw, mode, declared, issues)
    named = {
        "destroy_group": {group["name"] for group in directed.get("groups", [])},
        "escort_convoy": {convoy["name"] for convoy in directed.get("humanitarian_convoys", [])},
        "deny_area": {area["name"] for area in directed.get("areas", [])},
    }
    objectives = _parse_objectives(head.get("objectives"), declared, zones, issues, mode, named)
    sectors = _parse_sectors(raw.get("sectors"), mode, declared, zones, issues, named)
    if sectors:
        if objectives:
            issues.append(_error("objectives_in_sectors"))
        objectives = []  # each sector has its own
        if _is_int(head.get("missions")) and head["missions"] != len(sectors):
            issues.append(_error("sectors_missions", missions=head["missions"], sectors=len(sectors)))
        missions = len(sectors)
    if mode == "persistent":
        # a persistent campaign is won by holding every zone: no objective is not a campaign that cannot end
        no_objectives = t("campaign.issue.no_objectives")
        issues[:] = [issue for issue in issues if issue.message != no_objectives]

    if any(issue.level == ERROR for issue in issues):
        return None, issues
    campaign = CampaignDefinition(
        name=str(name),
        theatre=str(theatre),
        era=era,
        missions=missions,
        player_side=player_side,
        objectives=tuple(objectives),
        size_classes=size_classes,
        zones=tuple(zones[n] for n in declared),
        connections=tuple(connections),
        reserves=reserves,
        rules=rules,
        capture_seconds=capture_seconds,
        state_write_seconds=state_write_seconds,
        mission_template=str(head.get("mission_template", DEFAULT_MISSION_TEMPLATE)),
        start_date=start_date,
        start_time=start_time,
        players=players,
        mode=mode,
        mission_file=mission_file,
        dynamic=dynamic,
        garrison_types=garrison_types,
        economy_floor=economy_floor,
        declared_reserves=declared_reserves,
        long_range_sam_cap=long_range_sam_cap,
        long_range_sam_spacing=long_range_sam_spacing,
        medium_range_sam_cap=medium_range_sam_cap,
        medium_range_sam_spacing=medium_range_sam_spacing,
        sectors=tuple(sectors),
        directed=directed,
    )
    _check_missions(campaign, issues)
    if any(issue.level == ERROR for issue in issues):
        return None, issues
    return campaign, issues


def load_campaign(path: Path) -> tuple[CampaignDefinition | None, list[ValidationIssue]]:
    """Read and validate a `campaign.yaml` file.

    Args:
        path: The file.

    Returns:
        The campaign, or ``None`` on any error, and every issue found.
    """
    if not path.is_file():
        return None, [_error("no_campaign_file", path=path)]
    try:
        raw = yaml.safe_load(path.read_text(encoding="utf-8"))
    except yaml.YAMLError:
        return None, [_error("campaign_unreadable", path=path)]
    return parse_campaign(raw)


# ---------------------------------------------------------------------------
# Campaign state
# ---------------------------------------------------------------------------


def initial_state(campaign: CampaignDefinition) -> CampaignState:
    """Return the state a campaign starts from, before its first mission.

    Args:
        campaign: The validated campaign.

    Returns:
        Every zone owned by its declared side with no garrison drawn yet, empty reserves, and
        mission 0.
    """
    return CampaignState(
        format_version=STATE_FORMAT_VERSION,
        campaign=campaign.name,
        mission=0,
        zones={zone.name: ZoneState(owner=zone.side) for zone in campaign.zones},
        sides={side: SideState(reserve=dict(campaign.reserves.get(side, {}))) for side in COALITIONS},
    )


def state_to_dict(state: CampaignState) -> dict[str, Any]:
    """Return the state as plain data, the shape it is saved in.

    Args:
        state: The state.

    Returns:
        A dict of builtins only, keyed by zone and side name.
    """
    data = asdict(state)
    if not data["convoys"]:
        del data["convoys"]  # a state file's, settled by the merge: the campaign state has none
    return data


def state_from_dict(raw: Any) -> CampaignState | None:
    """Build a state from plain data, or return ``None`` when its shape is wrong.

    Args:
        raw: The loaded document.

    Returns:
        The state, or ``None``.
    """
    try:
        return CampaignState(
            format_version=int(raw["format_version"]),
            campaign=str(raw["campaign"]),
            mission=int(raw["mission"]),
            zones={str(name): ZoneState(**zone) for name, zone in raw["zones"].items()},
            sides={str(name): SideState(**side) for name, side in raw["sides"].items()},
            scenery_destroyed=list(raw.get("scenery_destroyed") or []),
            convoys=list(raw.get("convoys") or []),
            history=list(raw.get("history") or []),
        )
    except (KeyError, TypeError, ValueError, AttributeError):
        return None


def save_state(state: CampaignState, path: Path) -> None:
    """Write the state, atomically: a write cut short leaves the previous file whole.

    Args:
        state: The state.
        path: The target file, replaced.
    """
    text = yaml.safe_dump(state_to_dict(state), allow_unicode=True, sort_keys=False)
    fd, temp = tempfile.mkstemp(dir=path.parent, prefix=f".{path.name}.", suffix=".tmp")
    with os.fdopen(fd, "w", encoding="utf-8", newline="\n") as handle:
        handle.write(text)
    atomic_replace(temp, path)


def load_state(path: Path) -> tuple[CampaignState | None, list[ValidationIssue]]:
    """Read a saved state.

    Args:
        path: The file.

    Returns:
        The state, or ``None`` with the issue that prevented reading it.
    """
    try:
        raw = yaml.safe_load(path.read_text(encoding="utf-8"))
    except yaml.YAMLError:
        return None, [_error("state_unreadable", path=path)]
    state = state_from_dict(raw)
    if state is None:
        return None, [_error("state_malformed", path=path)]
    return state, []


def validate_state(campaign: CampaignDefinition, state: CampaignState) -> list[ValidationIssue]:
    """Check that a state belongs to a campaign and still matches it.

    A zone renamed or removed in `campaign.yaml` is reported, never dropped from the state: what
    the campaign lost there would vanish with it.

    Args:
        campaign: The validated campaign.
        state: The state to check.

    Returns:
        Every mismatch found; empty when the state matches.
    """
    if state.format_version != STATE_FORMAT_VERSION:
        return [_error("state_version", found=state.format_version, expected=STATE_FORMAT_VERSION)]
    if state.campaign != campaign.name:
        return [_error("state_other_campaign", found=state.campaign, expected=campaign.name)]
    issues: list[ValidationIssue] = []
    declared = [zone.name for zone in campaign.zones]
    for name in state.zones:
        if name not in declared:
            issues.append(_error("state_zone_not_in_campaign", zone=name))
    for name in declared:
        if name not in state.zones:
            issues.append(_error("state_zone_missing", zone=name))
    for name, zone in state.zones.items():
        if zone.owner not in SIDES:
            issues.append(_error("unknown_side", zone=name, side=zone.owner))
    return issues
