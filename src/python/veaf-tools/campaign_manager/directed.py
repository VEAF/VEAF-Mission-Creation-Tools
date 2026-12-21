"""What a persistent campaign aims and places for its objectives (FEAT-CAMPAIGN-DIRECTED-OBJECTIVES).

Four top-level blocks of `campaign.yaml`, persistent campaigns only, checked here and passed to the runtime as plain
data (`veafCampaignDirected`):

- ``directed_attacks``: an assault convoy, a CAS strike or a bomber raid red sends at a target the campaign names
  (ticket 01), at a time or at an interval;
- ``humanitarian_convoys``: a convoy of the players' side that drives from a zone to another on a schedule (ticket 02);
- ``areas``: a circle or a polygon the enemy must not enter (ticket 04);
- ``groups``: a group of vehicles or statics placed at a position, to destroy (ticket 05).

Durations are written in minutes and passed in seconds, distances in kilometres and passed in metres.
"""

from __future__ import annotations

from typing import Any

from veaf_libs.dcs_units_data import get_unit_category
from veaf_libs.i18n import t
from veaf_libs.mission_validator import ERROR, ValidationIssue

from campaign_manager.models import COALITIONS

#: The top-level blocks this module reads, in the order they are checked: the attacks name the others.
DIRECTED_BLOCKS: tuple[str, ...] = ("groups", "humanitarian_convoys", "areas", "directed_attacks")

#: What a directed attack can send: an assault convoy, a CAS strike, a bomber raid.
ATTACK_KINDS: tuple[str, ...] = ("convoy", "strike", "raid")

#: The DCS categories a group placed as statics is made of without saying `static: true`.
STATIC_CATEGORIES: tuple[str, ...] = ("Fortification", "Warehouse", "Cargo")

#: The DCS categories a group of vehicles is made of.
VEHICLE_CATEGORIES: tuple[str, ...] = ("Armor", "Unarmed", "Air Defence", "Artillery", "Infantry", "MissilesSS")

#: The DCS categories that may stand as statics when the group says `static: true`: aircraft on the ground, ships in a
#: port, besides the buildings and the vehicles.
STATIC_ONLY_CATEGORIES: tuple[str, ...] = ("Plane", "Helicopter", "Ship")


def _issue(setting: str) -> ValidationIssue:
    return ValidationIssue(ERROR, t("campaign.issue.bad_entry", setting=setting))


def _unknown(setting: str, name: Any) -> ValidationIssue:
    return ValidationIssue(ERROR, t("campaign.issue.unknown_name", setting=setting, name=name))


def _natural(value: Any) -> bool:
    return isinstance(value, int) and not isinstance(value, bool) and value >= 0


def _positive_number(value: Any) -> bool:
    return isinstance(value, (int, float)) and not isinstance(value, bool) and value > 0


def _lat_lon(raw: Any) -> tuple[float, float] | None:
    """A ``{lat, lon}`` mapping or a ``[lat, lon]`` pair as numbers, or ``None`` when it is not one."""
    if isinstance(raw, dict):
        raw = [raw.get("lat"), raw.get("lon")]
    if not (isinstance(raw, list) and len(raw) == 2):
        return None
    lat, lon = raw
    if all(isinstance(v, (int, float)) and not isinstance(v, bool) for v in (lat, lon)):
        if -90 <= lat <= 90 and -180 <= lon <= 180:
            return float(lat), float(lon)
    return None


def _entries(raw: dict[str, Any], block: str, issues: list[ValidationIssue]) -> list[tuple[str, dict[str, Any]]]:
    """The entries of one block, each with the path an issue names it by; a block that is no list is reported.

    Args:
        raw: The whole `campaign.yaml`.
        block: The block's key.
        issues: Where every problem found is appended.

    Returns:
        ``(path, entry)`` for each entry that is a mapping; the others are reported.
    """
    value = raw.get(block)
    if value is None:
        return []
    if not isinstance(value, list):
        issues.append(_issue(block))
        return []
    found = []
    for index, entry in enumerate(value, start=1):
        path = f"{block}[{index}]"
        if isinstance(entry, dict):
            found.append((path, entry))
        else:
            issues.append(_issue(path))
    return found


def _name(path: str, entry: dict[str, Any], seen: set[str], issues: list[ValidationIssue]) -> str | None:
    """An entry's `name`: present, and not given twice in its block."""
    name = entry.get("name")
    if not isinstance(name, str) or not name.strip():
        issues.append(_issue(f"{path}.name"))
        return None
    if name in seen:
        issues.append(ValidationIssue(ERROR, t("campaign.issue.duplicate_name", setting=path, name=name)))
        return None
    seen.add(name)
    return name


def _check_keys(path: str, entry: dict[str, Any], allowed: set[str], issues: list[ValidationIssue]) -> bool:
    """Report every key an entry may not carry; ``True`` when it carries none."""
    unknown = sorted(set(entry) - allowed)
    for key in unknown:
        issues.append(_issue(f"{path}.{key}"))
    return not unknown


def parse_groups(raw: dict[str, Any], issues: list[ValidationIssue]) -> list[dict[str, Any]]:
    """Read `groups:`: each a named group of vehicles or statics placed around a position (ticket 05).

    Args:
        raw: The whole `campaign.yaml`.
        issues: Where every problem found is appended.

    Returns:
        ``{name, side, lat, lon, heading, static, units}`` per valid group, `units` the DCS types.
    """
    groups: list[dict[str, Any]] = []
    seen: set[str] = set()
    for path, entry in _entries(raw, "groups", issues):
        name = _name(path, entry, seen, issues)
        valid = _check_keys(path, entry, {"name", "side", "lat", "lon", "heading", "static", "units"}, issues)
        side, position = entry.get("side", "red"), _lat_lon(entry)
        if side not in COALITIONS:
            issues.append(_issue(f"{path}.side"))
            valid = False
        if position is None:
            issues.append(_issue(f"{path}.lat"))
            valid = False
        heading = entry.get("heading", 0)
        if not (isinstance(heading, (int, float)) and not isinstance(heading, bool) and 0 <= heading < 360):
            issues.append(_issue(f"{path}.heading"))
            valid = False
        static = entry.get("static")
        units = entry.get("units")
        categories = [get_unit_category(str(u)) for u in units] if isinstance(units, list) else []
        if static is not None and not isinstance(static, bool):
            issues.append(_issue(f"{path}.static"))
            valid = False
        if not units or not isinstance(units, list) or None in categories:
            issues.append(_issue(f"{path}.units"))
            valid = False
        elif static is None:
            static = all(category in STATIC_CATEGORIES for category in categories)
        allowed = (*STATIC_CATEGORIES, *VEHICLE_CATEGORIES, *STATIC_ONLY_CATEGORIES) if static else VEHICLE_CATEGORIES
        if categories and None not in categories and not all(category in allowed for category in categories):
            # aircraft and ships stand only as statics, and a group of vehicles mixes no building in
            issues.append(_issue(f"{path}.units"))
            valid = False
        if valid and name and position and isinstance(units, list):
            groups.append(
                {
                    "name": name,
                    "side": side,
                    "lat": position[0],
                    "lon": position[1],
                    "heading": heading,
                    "static": bool(static),
                    "units": [str(u) for u in units],
                }
            )
    return groups


def parse_humanitarian_convoys(
    raw: dict[str, Any], declared: list[str], issues: list[ValidationIssue]
) -> list[dict[str, Any]]:
    """Read `humanitarian_convoys:`: each a convoy of the players' side from a zone to another, once (ticket 02).

    Args:
        raw: The whole `campaign.yaml`.
        declared: Every zone name declared.
        issues: Where every problem found is appended.

    Returns:
        ``{name, from, to, at, vehicles, deadline?, country?}`` per valid convoy; `at` and `deadline` in seconds,
        `vehicles` a count or a list of DCS types.
    """
    convoys: list[dict[str, Any]] = []
    seen: set[str] = set()
    allowed = {"name", "from", "to", "at_minutes", "vehicles", "deadline_minutes", "country"}
    for path, entry in _entries(raw, "humanitarian_convoys", issues):
        name = _name(path, entry, seen, issues)
        valid = _check_keys(path, entry, allowed, issues)
        for key in ("from", "to"):
            if entry.get(key) not in declared:
                issues.append(_unknown(f"{path}.{key}", entry.get(key)))
                valid = False
        if entry.get("from") == entry.get("to"):
            issues.append(_issue(f"{path}.to"))
            valid = False
        at = entry.get("at_minutes", 0)
        if not _natural(at):
            issues.append(_issue(f"{path}.at_minutes"))
            valid = False
        vehicles = entry.get("vehicles", 6)
        if isinstance(vehicles, list):
            if not vehicles or not all(get_unit_category(str(v)) in ("Unarmed", "Armor") for v in vehicles):
                issues.append(_issue(f"{path}.vehicles"))
                valid = False
        elif not (_natural(vehicles) and vehicles >= 1):
            issues.append(_issue(f"{path}.vehicles"))
            valid = False
        deadline = entry.get("deadline_minutes")
        if deadline is not None and not (_natural(deadline) and deadline >= 1):
            issues.append(_issue(f"{path}.deadline_minutes"))
            valid = False
        country = entry.get("country")
        if country is not None and not (isinstance(country, str) and country.strip()):
            issues.append(_issue(f"{path}.country"))
            valid = False
        if valid and name:
            convoy: dict[str, Any] = {
                "name": name,
                "from": entry["from"],
                "to": entry["to"],
                "at": at * 60,
                "vehicles": [str(v) for v in vehicles] if isinstance(vehicles, list) else vehicles,
            }
            if deadline is not None:
                convoy["deadline"] = deadline * 60
            if country is not None:
                convoy["country"] = country
            convoys.append(convoy)
    return convoys


def parse_areas(raw: dict[str, Any], issues: list[ValidationIssue]) -> list[dict[str, Any]]:
    """Read `areas:`: each a circle (`lat`, `lon`, `radius_km`) or a polygon (`points`) (ticket 04).

    Args:
        raw: The whole `campaign.yaml`.
        issues: Where every problem found is appended.

    Returns:
        ``{name, lat, lon, radius}`` (metres) or ``{name, points = [{lat, lon}]}`` per valid area.
    """
    areas: list[dict[str, Any]] = []
    seen: set[str] = set()
    for path, entry in _entries(raw, "areas", issues):
        name = _name(path, entry, seen, issues)
        valid = _check_keys(path, entry, {"name", "lat", "lon", "radius_km", "points"}, issues)
        area: dict[str, Any] = {"name": name}
        if "points" in entry:
            raw_points = entry["points"]
            points = [_lat_lon(p) for p in raw_points] if isinstance(raw_points, list) else []
            if len(points) < 3 or None in points or {"lat", "lon", "radius_km"} & set(entry):
                issues.append(_issue(f"{path}.points"))
                valid = False
            else:
                area["points"] = [{"lat": p[0], "lon": p[1]} for p in points if p]
        else:
            position, radius = _lat_lon(entry), entry.get("radius_km")
            if position is None:
                issues.append(_issue(f"{path}.lat"))
                valid = False
            if not _positive_number(radius):
                issues.append(_issue(f"{path}.radius_km"))
                valid = False
            if position and isinstance(radius, (int, float)) and _positive_number(radius):
                area.update({"lat": position[0], "lon": position[1], "radius": float(radius) * 1000})
        if valid and name:
            areas.append(area)
    return areas


def parse_directed_attacks(
    raw: dict[str, Any], declared: list[str], convoys: set[str], areas: set[str], issues: list[ValidationIssue]
) -> list[dict[str, Any]]:
    """Read `directed_attacks:`: each a sortie or two red sends at a named target, once or at an interval (ticket 01).

    Args:
        raw: The whole `campaign.yaml`.
        declared: Every zone name declared.
        convoys: The humanitarian convoys' names.
        areas: The areas' names.
        issues: Where every problem found is appended.

    Returns:
        ``{target = {zone|convoy|area}, by, at, every?, players_only, stop_when_settled?}`` per valid attack,
        durations in seconds; ``stop_when_settled`` only when ``false``, the runtime stopping an attack by default
        once every objective on its target is settled (FIX-CAMPAIGN-DIRECTED-FOLLOWUPS 04).
    """
    attacks: list[dict[str, Any]] = []
    allowed = {"target", "by", "at_minutes", "every_minutes", "players_only", "stop_when_settled"}
    known = {"zone": declared, "convoy": convoys, "area": areas}
    for path, entry in _entries(raw, "directed_attacks", issues):
        valid = _check_keys(path, entry, allowed, issues)
        target = entry.get("target")
        kind = next(iter(target), None) if isinstance(target, dict) and len(target) == 1 else None
        if kind not in known or not isinstance(target, dict):
            issues.append(_issue(f"{path}.target"))
            valid = False
        elif target[kind] not in known[kind]:
            issues.append(_unknown(f"{path}.target.{kind}", target[kind]))
            valid = False
        by = entry.get("by")
        if not (isinstance(by, list) and by and len(set(by)) == len(by) and set(by) <= set(ATTACK_KINDS)):
            issues.append(_issue(f"{path}.by"))
            valid = False
        elif (kind == "convoy" and by != ["strike"]) or (kind == "area" and "raid" in by):
            # a column on the ground never catches a convoy on the move; a raid aims at a zone's units
            issues.append(_issue(f"{path}.by"))
            valid = False
        at, every = entry.get("at_minutes", 0), entry.get("every_minutes")
        if not _natural(at):
            issues.append(_issue(f"{path}.at_minutes"))
            valid = False
        if every is not None and not (_natural(every) and every >= 1):
            issues.append(_issue(f"{path}.every_minutes"))
            valid = False
        players_only = entry.get("players_only", True)
        if not isinstance(players_only, bool):
            issues.append(_issue(f"{path}.players_only"))
            valid = False
        stop_when_settled = entry.get("stop_when_settled", True)
        if not isinstance(stop_when_settled, bool):
            issues.append(_issue(f"{path}.stop_when_settled"))
            valid = False
        if valid and isinstance(target, dict) and isinstance(by, list):
            attack: dict[str, Any] = {
                "target": dict(target),
                "by": list(by),
                "at": at * 60,
                "players_only": players_only,
            }
            if every is not None:
                attack["every"] = every * 60
            if not stop_when_settled:
                attack["stop_when_settled"] = False
            attacks.append(attack)
    return attacks


def parse_directed(
    raw: dict[str, Any], mode: str, declared: list[str], issues: list[ValidationIssue]
) -> dict[str, list[dict[str, Any]]]:
    """Read the four blocks of this module, refused outside a persistent campaign.

    Args:
        raw: The whole `campaign.yaml`.
        mode: The campaign's mode.
        declared: Every zone name declared.
        issues: Where every problem found is appended.

    Returns:
        The non-empty blocks, as the runtime reads them.
    """
    present = [block for block in DIRECTED_BLOCKS if raw.get(block) is not None]
    if present and mode != "persistent":
        for block in present:
            issues.append(ValidationIssue(ERROR, t("campaign.issue.block_persistent_only", block=block)))
        return {}
    groups = parse_groups(raw, issues)
    convoys = parse_humanitarian_convoys(raw, declared, issues)
    areas = parse_areas(raw, issues)
    convoy_names = {convoy["name"] for convoy in convoys}
    area_names = {area["name"] for area in areas}
    attacks = parse_directed_attacks(raw, declared, convoy_names, area_names, issues)
    parsed = {"groups": groups, "humanitarian_convoys": convoys, "areas": areas, "directed_attacks": attacks}
    return {block: entries for block, entries in parsed.items() if entries}
