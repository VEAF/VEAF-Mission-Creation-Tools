"""The garrison and air-defence tables a campaign declares (FEAT-CAMPAIGN-CHAINED-MISSIONS ticket 05).

The runtime draws a zone's garrison from tables written into `veafCasMission.lua`, per side and era: blue is Western,
red is Warsaw Pact. A campaign whose red side is Israel, or any Western army, needs other tables. `garrison_types`
declares them, side by side, and the tools check every name against what the runtime can spawn, so that a typo is an
error here and not an empty garrison in game.

```yaml
garrison_types:
  red:
    armor:                       # per armour level, 1 to 5
      1: [M-113, "M1126 Stryker ICV"]
      5: [Merkava_Mk4, "M-1 Abrams"]
    infantry_ifv: { 0: [Land_Rover_109_S3] }
    infantry: ["Soldier M4 GRG"]
    long_range_sam: [patriot]    # group aliases of veaf-units.yaml
    medium_range_sam: [hawk, nasams]
    air_defense_like: blue       # short range: this side draws the other side's lines
```

Only the campaign's own era is replaced; what a block does not name stays as the runtime has it.
"""

from __future__ import annotations

import functools
from typing import Any

import yaml
from veaf_libs.bundled_data import read_bundled_text
from veaf_libs.dcs_units_data import get_unit_category
from veaf_libs.i18n import t
from veaf_libs.mission_validator import ERROR, ValidationIssue

from campaign_manager.models import COALITIONS

#: The keys of one side's block, and what each holds.
LEVEL_KEYS: tuple[str, ...] = ("armor", "infantry_ifv")
LIST_KEYS: tuple[str, ...] = ("infantry", "long_range_sam", "medium_range_sam")
STYLE_KEY = "air_defense_like"

#: The armour levels the runtime draws: 0 is the transport only the infantry and the IFV table use.
ARMOR_LEVELS = range(1, 6)
IFV_LEVELS = range(0, 6)


def _error(key: str, **kwargs: Any) -> ValidationIssue:
    return ValidationIssue(ERROR, t(f"campaign.issue.{key}", **kwargs))


@functools.lru_cache(maxsize=1)
def _entries(section: str) -> dict[str, str | None]:
    """The lowercased aliases of one section of `veaf-units.yaml` (``units`` or ``groups``), each with its DCS type."""
    raw = yaml.safe_load(read_bundled_text("veaf_libs", "data", "veaf-units.yaml")) or {}
    return {
        str(alias).lower(): entry.get("unitType")
        for entry in raw.get(section) or []
        for alias in entry.get("aliases") or []
    }


def _aliases(section: str) -> frozenset[str]:
    """The lowercased aliases of one section of `veaf-units.yaml`."""
    return frozenset(_entries(section))


#: The DCS categories each table of units accepts: an aircraft or a ship in `armor` is refused.
UNIT_CATEGORIES: dict[str, frozenset[str]] = {
    "armor": frozenset({"Armor"}),
    "infantry_ifv": frozenset({"Armor", "Unarmed"}),
    "infantry": frozenset({"Infantry"}),
}


def _is_unit(name: str, key: str) -> bool:
    """Whether the runtime can spawn this as a unit of the table `key`: a VEAF alias or a DCS type of its category."""
    allowed = UNIT_CATEGORIES[key]
    aliases = _entries("units")
    if name.lower() in aliases:
        category = get_unit_category(aliases[name.lower()] or "")
        # a type the database does not carry (a mod) is a normal outcome: the alias is kept
        return category is None or category in allowed
    return get_unit_category(name) in allowed


def _names(value: Any) -> list[str] | None:
    """Read a non-empty list of names, or ``None`` when the value is not one."""
    if isinstance(value, list) and value and all(isinstance(item, str) and item for item in value):
        return list(value)
    return None


def _parse_side(side: str, raw: Any, issues: list[ValidationIssue]) -> dict[str, Any]:
    block: dict[str, Any] = {}
    if not isinstance(raw, dict):
        issues.append(_error("garrison_types_malformed", where=side))
        return block
    for key, value in raw.items():
        where = f"{side}.{key}"
        if key in LEVEL_KEYS:
            levels = ARMOR_LEVELS if key == "armor" else IFV_LEVELS
            if not isinstance(value, dict) or not value:
                issues.append(_error("garrison_types_malformed", where=where))
                continue
            kept: dict[int, list[str]] = {}
            for level, entries in value.items():
                names = _names(entries)
                if isinstance(level, bool) or not isinstance(level, int) or level not in levels or names is None:
                    issues.append(_error("garrison_types_malformed", where=f"{where}.{level}"))
                    continue
                kept[level] = _checked(names, where, issues, unit=key)
            block[key] = kept
        elif key in LIST_KEYS:
            names = _names(value)
            if names is None:
                issues.append(_error("garrison_types_malformed", where=where))
                continue
            block[key] = _checked(
                names, where, issues, unit="infantry" if key == "infantry" else None, group=key != "infantry"
            )
        elif key == STYLE_KEY:
            if value not in COALITIONS or value == side:
                issues.append(_error("garrison_types_malformed", where=where))
            else:
                block[key] = value
        else:
            issues.append(_error("garrison_types_unknown_key", where=where))
    return block


def _checked(
    names: list[str], where: str, issues: list[ValidationIssue], *, unit: str | None = None, group: bool = False
) -> list[str]:
    """Keep the names the runtime knows, reporting each one it does not."""
    kept = []
    for name in names:
        known = _is_unit(name, unit) if unit else (name.lower() in _aliases("groups") if group else False)
        if known:
            kept.append(name)
        else:
            issues.append(_error("garrison_types_unknown", where=where, name=name))
    return kept


def parse_garrison_types(raw: Any, issues: list[ValidationIssue]) -> dict[str, Any]:
    """Read `garrison_types:`, the tables a campaign draws its garrisons from instead of the runtime's.

    Args:
        raw: The block as loaded, or ``None``.
        issues: Where every problem found is appended.

    Returns:
        The valid part, as the runtime reads it: per side, the lists it replaces; empty when the campaign declares none.
    """
    if raw is None:
        return {}
    if not isinstance(raw, dict):
        issues.append(_error("garrison_types_malformed", where="garrison_types"))
        return {}
    block: dict[str, Any] = {}
    for side, value in raw.items():
        if side not in COALITIONS:
            issues.append(_error("garrison_types_unknown_key", where=str(side)))
            continue
        parsed = _parse_side(side, value, issues)
        if parsed:
            block[side] = parsed
    return block
