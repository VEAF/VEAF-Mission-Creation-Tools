"""``veaf-build publish`` finds its version without ``--version`` — FIX-DOC-REVIEW-6-44-CLI 06.

Without ``--version`` it read a ``package.json`` the repository does not have, and stopped. It now publishes the
version stamped in the ``published.zip`` it uploads, and falls back on the ``pyproject.toml`` base, as ``build``
computes it.
"""

from __future__ import annotations

import json
import re
import zipfile
from pathlib import Path

import pytest
from typer.testing import CliRunner

from veaf_build.cli import _resolve_version, app
from veaf_build.docs_version_stamp import read_version

_PYPROJECT = Path(__file__).resolve().parents[3] / "pyproject.toml"


def _zip(folder: Path, version: str) -> Path:
    path = folder / "published.zip"
    with zipfile.ZipFile(path, "w") as zf:
        zf.writestr("veaf-version.json", json.dumps({"version": version}))
    return path


def test_an_explicit_version_wins(tmp_path: Path) -> None:
    assert _resolve_version("6.0.1", _zip(tmp_path, "6.44.0.3")) == "6.0.1"


def test_the_version_stamped_in_published_zip(tmp_path: Path) -> None:
    assert _resolve_version(None, _zip(tmp_path, "6.44.0.3")) == "6.44.0.3"


def test_without_a_zip_the_pyproject_base(tmp_path: Path) -> None:
    assert _resolve_version(None, tmp_path / "published.zip") == read_version(_PYPROJECT)


@pytest.mark.parametrize("command", ["build", "build-standalone", "publish", "build-and-publish"])
def test_no_help_cites_package_json_or_clobber(command: str) -> None:
    result = CliRunner().invoke(app, [command, "--help"], env={"COLUMNS": "300", "NO_COLOR": "1"})
    text = re.sub(r"\s+", " ", result.output)
    assert "package.json" not in text
    assert "--clobber" not in text
