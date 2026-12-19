"""The NATO names of the DCS air defence types, for the website's SITAC (FEAT-SITAC-NATO-NAMES).

The table is written by hand in ``veaf_libs/data/dcsUnits-nato-names.yaml``, next to ``dcsUnits.yaml``
(the database ``dcsUnits.lua`` is rendered from). Each entry quotes the DCS text that carries its name,
so that no name comes from memory. This module checks the table against ``dcsUnits.yaml`` and writes
``nato-names.json``, the file the website serves from ``frontend/public/units/``.

See doc/developer/nato-names.md.
"""

from __future__ import annotations

import json
import re
from pathlib import Path
from typing import Any

import yaml

_DATA_DIR = Path(__file__).parent.parent.parent / "src/python/veaf-tools/veaf_libs/data"
DEFAULT_TABLE = _DATA_DIR / "dcsUnits-nato-names.yaml"
DEFAULT_UNITS = _DATA_DIR / "dcsUnits.yaml"
OUTPUT_NAME = "nato-names.json"

ROLES = frozenset(
    {
        "search-radar",
        "track-radar",
        "search-track-radar",
        "early-warning",
        "launcher",
        "command-post",
        "gun",
        "manpads",
        "rangefinder",
        "searchlight",
        "generator",
    }
)
_FIELDS = frozenset({"type", "name", "nato", "role", "radar", "source", "quote"})
_WORD_RE = re.compile(r"[^\s]+")


def load_table(path: Path = DEFAULT_TABLE) -> dict[str, Any]:
    """Read the NATO name table.

    Args:
        path: The YAML table.

    Returns:
        The parsed table, with its ``sources`` and ``units`` keys.
    """
    data: dict[str, Any] = yaml.safe_load(path.read_text(encoding="utf-8"))
    return data


def air_defence_types(path: Path = DEFAULT_UNITS) -> list[str]:
    """The air defence types of the DCS units database.

    A type is an air defence type when its category is ``Air Defence`` or it carries the ``Air Defence``
    attribute (the SA-18 and Stinger teams are infantry, with the attribute only).

    Args:
        path: ``dcsUnits.yaml``.

    Returns:
        The types, in the database's order.
    """
    units = yaml.safe_load(path.read_text(encoding="utf-8"))["units"]
    return [
        unit["type"]
        for unit in units
        if unit.get("category") == "Air Defence" or "Air Defence" in (unit.get("attributes") or [])
    ]


def _entry_errors(entry: dict[str, Any], sources: dict[str, Any]) -> list[str]:
    """The faults of one entry of the table.

    Args:
        entry: One item of the table's ``units`` list.
        sources: The table's ``sources``, by key.

    Returns:
        One line per fault, empty when the entry is sound.
    """
    unit_type = entry.get("type")
    errors = [f"{unit_type}: unknown field {field!r}" for field in sorted(set(entry) - _FIELDS)]
    if not isinstance(entry.get("name"), str) or not entry["name"].strip():
        errors.append(f"{unit_type}: no name")
        return errors
    if not isinstance(entry.get("nato"), bool):
        errors.append(f"{unit_type}: `nato` must be true or false")
    if "role" in entry and entry["role"] not in ROLES:
        errors.append(f"{unit_type}: unknown role {entry['role']!r}")
    if entry.get("source") not in sources:
        errors.append(f"{unit_type}: unknown source {entry.get('source')!r}")
    quotes = entry.get("quote")
    if not isinstance(quotes, list) or not quotes:
        errors.append(f"{unit_type}: no quote")
        return errors
    quoted = " ".join(quotes).lower()
    named = f"{entry['name']} {entry.get('radar') or ''}"
    for word in _WORD_RE.findall(named):
        if word.lower() not in quoted:
            errors.append(f"{unit_type}: {word!r} is in no quote")
    return errors


def check(table: dict[str, Any], types: list[str]) -> list[str]:
    """Check the table against the air defence types of the units database.

    Args:
        table: The table, as :func:`load_table` reads it.
        types: The air defence types, as :func:`air_defence_types` gives them.

    Returns:
        One line per fault: a type with no entry, an entry for a type that is not an air defence type,
        a type listed twice, an unknown role or source, or a name word that no quote carries. Empty when
        the table is sound.
    """
    sources = table.get("sources") or {}
    seen: set[str] = set()
    errors: list[str] = []
    for entry in table.get("units") or []:
        unit_type = entry.get("type")
        if unit_type in seen:
            errors.append(f"{unit_type}: listed twice")
        seen.add(unit_type)
        errors.extend(_entry_errors(entry, sources))
    wanted = set(types)
    errors.extend(f"{unit_type}: air defence type with no entry" for unit_type in types if unit_type not in seen)
    errors.extend(f"{unit_type}: not an air defence type of dcsUnits.yaml" for unit_type in sorted(seen - wanted))
    return errors


def to_website(table: dict[str, Any]) -> dict[str, Any]:
    """The website's view of the table: the names by type, without the sources' quotes.

    Args:
        table: A checked table.

    Returns:
        ``{"units": {type: {"name", "nato", "role"?, "radar"?}}}``, sorted by type.
    """
    units: dict[str, dict[str, Any]] = {}
    for entry in sorted(table["units"], key=lambda item: item["type"]):
        shown: dict[str, Any] = {"name": entry["name"], "nato": entry["nato"]}
        for key in ("role", "radar"):
            if entry.get(key):
                shown[key] = entry[key]
        units[entry["type"]] = shown
    return {"units": units}


def write_file(table: dict[str, Any], output: Path) -> Path:
    """Write ``nato-names.json``, one unit per line so that a diff stays readable.

    Args:
        table: A checked table.
        output: The folder to write to; created when missing.

    Returns:
        The written file.
    """
    output.mkdir(parents=True, exist_ok=True)
    units = to_website(table)["units"]
    lines = [
        f"  {json.dumps(unit_type, ensure_ascii=False)}: {json.dumps(shown, ensure_ascii=False)}"
        for unit_type, shown in units.items()
    ]
    path = output / OUTPUT_NAME
    path.write_text('{"units": {\n' + ",\n".join(lines) + "\n}}\n", encoding="utf-8", newline="\n")
    return path
