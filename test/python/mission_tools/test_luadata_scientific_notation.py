"""Scientific notation in the Lua tables ``extract`` reads (issue #1270).

Lua accepts ``3E-05`` as readily as ``3e-05``; a mission that went through a third-party
tool carried the uppercase form and ``mission extract`` died on it.
"""

from __future__ import annotations

import luadata
import pytest


@pytest.mark.parametrize(
    ("literal", "expected"),
    [
        ("3e-05", 3e-05),
        ("3E-05", 3e-05),
        ("1.5E+10", 1.5e10),
        ("1.5e+10", 1.5e10),
        ("2E5", 2e5),
        ("2.5E-3", 2.5e-3),
    ],
)
def test_value_in_scientific_notation_is_read(literal: str, expected: float) -> None:
    """Both exponent casings, signed or not, with or without a fraction, read as numbers."""
    assert luadata.unserialize(f'{{ ["x"] = {literal}, }}') == {"x": expected}


def test_uppercase_exponent_value_followed_by_another_key() -> None:
    """The number ends cleanly: the next key is not swallowed."""
    text = '{ ["a"] = 3E-05, ["b"] = 1, }'
    assert luadata.unserialize(text) == {"a": 3e-05, "b": 1}


def test_uppercase_exponent_as_a_key() -> None:
    """A number key is parsed the same way a value is."""
    assert luadata.unserialize('{ [3E-05] = "a", }') == {3e-05: "a"}


def test_round_trip_keeps_the_value() -> None:
    """What the writer emits for a tiny float reads back to the same number."""
    value = {"x": 3e-05}
    assert luadata.unserialize(luadata.serialize(value)) == value
