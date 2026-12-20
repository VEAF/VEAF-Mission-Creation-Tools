"""``--lang en`` translates the shared option help too — FIX-DOC-REVIEW-6-44-CLI 04.

``--readme``, ``--verbose`` and ``--pause`` take their help from constants of ``veaf_tools.app``, computed when the
module is imported. The console script imports it before ``main()`` reads ``--lang``, so on a French machine those
three stayed French under ``--lang en`` while every other option was English.
"""

from __future__ import annotations

import json
import os
import subprocess
import sys
from pathlib import Path

_SRC = Path(__file__).resolve().parents[3] / "src" / "python" / "veaf-tools"

_PROBE = r"""
import json, sys
sys.argv = ["veaf-tools", "--lang", "en", "mission", "build", "--help"]
import veaf_tools.app as app
print(json.dumps([app.README_HELP, app.VERBOSE_HELP, app.PAUSE_HELP]))
"""


def test_lang_en_on_a_french_machine_gives_english_shared_help() -> None:
    english = json.loads((_SRC / "veaf_libs" / "locales" / "en.json").read_text(encoding="utf-8"))
    env = {**os.environ, "VEAF_LANG": "fr", "PYTHONIOENCODING": "utf-8"}
    out = subprocess.run(
        [sys.executable, "-c", _PROBE], capture_output=True, text=True, encoding="utf-8", env=env, check=True
    ).stdout
    assert json.loads(out.strip().splitlines()[-1]) == [
        english["help.readme"],
        english["help.verbose"],
        english["help.pause"],
    ]
