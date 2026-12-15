"""Tests for the NATO names of the air defence types (FEAT-SITAC-NATO-NAMES)."""

from __future__ import annotations

import copy
import json
from pathlib import Path
from typing import Any

import pytest
from typer.testing import CliRunner

from veaf_build.cli import app
from veaf_build.dcs_data import nato_names as N


@pytest.fixture(scope="module")
def table() -> dict[str, Any]:
    return N.load_table()


def _entry(table: dict[str, Any], unit_type: str) -> dict[str, Any]:
    return next(entry for entry in table["units"] if entry["type"] == unit_type)


def test_the_committed_table_covers_every_air_defence_type(table: dict[str, Any]) -> None:
    types = N.air_defence_types()
    assert len(types) > 100  # the database's 112 at the pinned datamine ref: a broken filter would give few
    assert N.check(table, types) == []


def test_the_air_defence_filter_takes_the_infantry_teams_that_only_carry_the_attribute() -> None:
    types = N.air_defence_types()
    assert "SA-18 Igla manpad" in types  # category Infantry, attribute "Air Defence"
    assert "SA-11 Buk LN 9A310M1" in types
    assert "T-72B" not in types


def test_a_buk_launcher_is_the_sa_11_gadfly(table: dict[str, Any]) -> None:
    shown = N.to_website(table)["units"]["SA-11 Buk LN 9A310M1"]
    assert shown == {"name": "SA-11 Gadfly", "nato": True, "role": "launcher", "radar": "Fire Dome"}


def test_a_western_system_keeps_its_usual_name(table: dict[str, Any]) -> None:
    shown = N.to_website(table)["units"]
    assert shown["Hawk tr"] == {"name": "Hawk", "nato": False, "role": "track-radar"}
    assert shown["Patriot ln"]["name"] == "Patriot"


def test_a_type_with_no_entry_is_reported(table: dict[str, Any]) -> None:
    errors = N.check(table, [*N.air_defence_types(), "SA-99 Imaginary LN"])
    assert errors == ["SA-99 Imaginary LN: air defence type with no entry"]


def test_an_entry_for_a_type_that_is_not_air_defence_is_reported(table: dict[str, Any]) -> None:
    types = [t for t in N.air_defence_types() if t != "Tor 9A331"]
    assert N.check(table, types) == ["Tor 9A331: not an air defence type of dcsUnits.yaml"]


def test_a_name_no_quote_carries_is_refused(table: dict[str, Any]) -> None:
    """The guard against a name written from memory: every word must be in the source's text."""
    changed = copy.deepcopy(table)
    _entry(changed, "SA-11 Buk LN 9A310M1")["name"] = "SA-11 Grizzly"
    _entry(changed, "SA-11 Buk SR 9S18M1")["radar"] = "Snow Storm"
    assert N.check(changed, N.air_defence_types()) == [
        "SA-11 Buk LN 9A310M1: 'Grizzly' is in no quote",
        "SA-11 Buk SR 9S18M1: 'Storm' is in no quote",
    ]


@pytest.mark.parametrize(
    ("field", "value", "error"),
    [
        ("role", "radar", "unknown role 'radar'"),
        ("source", "memory", "unknown source 'memory'"),
        ("nato", "yes", "`nato` must be true or false"),
        ("quote", [], "no quote"),
        ("colour", "red", "unknown field 'colour'"),
    ],
)
def test_a_malformed_entry_is_reported(table: dict[str, Any], field: str, value: object, error: str) -> None:
    changed = copy.deepcopy(table)
    _entry(changed, "Tor 9A331")[field] = value
    assert N.check(changed, N.air_defence_types()) == [f"Tor 9A331: {error}"]


def test_a_type_listed_twice_is_reported(table: dict[str, Any]) -> None:
    changed = copy.deepcopy(table)
    changed["units"].append(copy.deepcopy(_entry(changed, "Tor 9A331")))
    assert N.check(changed, N.air_defence_types()) == ["Tor 9A331: listed twice"]


def test_the_written_file_is_the_website_view_one_unit_per_line(table: dict[str, Any], tmp_path: Path) -> None:
    path = N.write_file(table, tmp_path / "out")
    text = path.read_text(encoding="utf-8")
    assert json.loads(text) == N.to_website(table)
    assert len(text.splitlines()) == len(table["units"]) + 2
    assert "quote" not in text and "source" not in text


def test_the_command_writes_the_file_and_counts(tmp_path: Path) -> None:
    result = CliRunner().invoke(app, ["nato-names", "--output", str(tmp_path)])
    assert result.exit_code == 0, result.output
    assert (tmp_path / N.OUTPUT_NAME).is_file()
    assert "112 types, 40 with a NATO name" in result.output


def test_the_command_fails_on_a_faulty_table(tmp_path: Path, monkeypatch: pytest.MonkeyPatch) -> None:
    monkeypatch.setattr(N, "air_defence_types", lambda: ["SA-99 Imaginary LN"])
    result = CliRunner().invoke(app, ["nato-names", "--output", str(tmp_path)])
    assert result.exit_code == 1
    assert "SA-99 Imaginary LN: air defence type with no entry" in result.output
    assert not (tmp_path / N.OUTPUT_NAME).exists()
