"""Messages and shipped files name the ``<group> <cmd>`` commands — FIX-DOC-REVIEW-6-44-CLI 03.

The flat names (``veaf-tools build``, ``veaf-tools ctld-upgrade``…) survive as hidden aliases, so nothing breaks
when a message advises one; but the help and the doc only show the tree, and a reader cannot find the flat name
there. Every ``veaf-tools <command>`` a mission maker reads must therefore be the tree form.
"""

from __future__ import annotations

import json
import re
from pathlib import Path

import pytest
from veaf_tools.command_tree import COMMAND_GROUPS

_REPO = Path(__file__).resolve().parents[3]
_LOCALES = _REPO / "src" / "python" / "veaf-tools" / "veaf_libs" / "locales"
_FLAT = sorted({c for g in COMMAND_GROUPS for c in g.commands}, key=len, reverse=True)
_FLAT_RX = re.compile(r"veaf-tools(?:\.exe)?\s+(" + "|".join(map(re.escape, _FLAT)) + r")(?![\w-])")


def _shipped_texts() -> list[tuple[str, str]]:
    texts: list[tuple[str, str]] = []
    for locale in ("fr", "en"):
        data = json.loads((_LOCALES / f"{locale}.json").read_text(encoding="utf-8"))
        texts += [(f"{locale}.json:{key}", value) for key, value in data.items() if isinstance(value, str)]
    for path in (_REPO / "src" / "defaults").rglob("*"):
        if path.is_file() and path.suffix in (".yaml", ".lua", ".md"):
            texts.append((str(path.relative_to(_REPO)), path.read_text(encoding="utf-8")))
    return texts


@pytest.mark.parametrize(
    ("where", "text"), _shipped_texts(), ids=lambda v: v if isinstance(v, str) and len(v) < 80 else ""
)
def test_no_flat_command_name(where: str, text: str) -> None:
    assert _FLAT_RX.findall(text) == [], where


def test_the_check_catches_a_flat_name() -> None:
    assert _FLAT_RX.findall("then `veaf-tools build`, or `.\\veaf-tools.exe ctld-upgrade`") == ["build", "ctld-upgrade"]
    assert _FLAT_RX.findall("then `veaf-tools mission build` and `veaf-tools convert v5`") == []
