"""FIX-DOC-REVIEW-CODE-DEFECTS ticket 05 — a pre-release version was never compared, always installed."""

from __future__ import annotations

import importlib.util
import json
import types
from pathlib import Path

import pytest

_REPO_ROOT = Path(__file__).resolve().parents[3]
_UPDATER_PATH = _REPO_ROOT / "src" / "python" / "veaf-tools" / "veaf-tools-updater.py"


@pytest.fixture(scope="module")
def updater_mod() -> types.ModuleType:
    """Load the hyphenated updater script as an importable module."""
    spec = importlib.util.spec_from_file_location("veaf_tools_updater_version_order_mod", _UPDATER_PATH)
    assert spec and spec.loader
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    return mod


def test_the_order_of_versions(updater_mod: types.ModuleType) -> None:
    """Each version sorts above the one before it."""
    ordered = ["6.43.0", "6.44.0-alpha", "6.44.0-rc1", "6.44.0-rc2", "6.44.0-rc10", "6.44.0", "6.44.1-rc1", "6.44.1"]
    assert sorted(reversed(ordered), key=updater_mod.version_sort_key) == ordered
    assert updater_mod.version_sort_key("6.44") == updater_mod.version_sort_key("6.44.0+build5")


@pytest.mark.parametrize(
    ("installed", "release", "expected"),
    [
        ("6.44.0-rc1", "6.44.0", True),
        ("6.43.0", "6.44.0-rc1", True),
        ("6.44.0", "6.44.0-rc1", False),
        ("6.45.0", "6.44.0-rc1", False),
        ("6.44.0-rc1", "6.43.0", False),
        ("6.44.0-rc1", "6.44.0-rc1", False),
        ("6.44.0", "6.44.1", True),
        ("6.44.0", "6.44.0", False),
        # asked for by its tag: installed as it is, the documented way back to an older version
        ("6.44.0", "published-v6.40.0", True),
    ],
)
def test_should_update(
    updater_mod: types.ModuleType, tmp_path: Path, installed: str, release: str, expected: bool
) -> None:
    """The updater installs only what is newer than the installed version."""
    package = tmp_path / updater_mod.PUBLISHED_DIR / updater_mod.PACKAGE_JSON_FILE
    package.parent.mkdir(parents=True)
    package.write_text(json.dumps({"version": installed}), encoding="utf-8")
    worker = updater_mod.UpdateWorker(mission_folder=str(tmp_path))
    assert worker.should_update(release, tmp_path) is expected
