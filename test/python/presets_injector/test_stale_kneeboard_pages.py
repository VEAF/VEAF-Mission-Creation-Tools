"""The build removes the VEAF presets kneeboard pages it no longer generates, and only those (issue #1271).

`extract` puts the pages of an earlier build in the mission folder, and the build copies the folder as it
is: with `presets: false` or `kneeboards: false`, the old pages stayed in the built mission. A page the
mission maker added by hand must survive.
"""

from __future__ import annotations

import io
import tempfile
import unittest
import zipfile
from pathlib import Path
from unittest.mock import MagicMock

from presets_injector.presets_injector_worker import PresetsInjectorWorker, remove_presets_kneeboard_pages
from presets_injector.presets_manager import is_presets_kneeboard_page

#: Pages the presets step writes (ADR 0012), and the one name it wrote before.
VEAF_PAGES = (
    "KNEEBOARD/IMAGES/00-veaf-calibration.png",
    "KNEEBOARD/F-16C_50/IMAGES/presets.png",
    "KNEEBOARD/F-16C_50/IMAGES/presets_2.png",
    "KNEEBOARD/A-10C_2/IMAGES/presets-blue.png",
    "KNEEBOARD/A-10C_2/IMAGES/presets-red_3.png",
    "KNEEBOARD/IMAGES/presets-blue_default.png",
)
#: Pages a mission maker may add by hand.
HAND_PAGES = (
    "KNEEBOARD/IMAGES/01-my-map.png",
    "KNEEBOARD/IMAGES/01-briefing-overview.jpg",
    "KNEEBOARD/F-16C_50/IMAGES/checklist.png",
    "KNEEBOARD/F-16C_50/IMAGES/presets-mine.jpg",
    "KNEEBOARD/F-16C_50/IMAGES/my-presets.png",
    "KNEEBOARD/F-16C_50/presets.png",
    "l10n/DEFAULT/presets.png",
)


def _miz(folder: Path, members: tuple[str, ...]) -> Path:
    path = folder / "mission.miz"
    with zipfile.ZipFile(path, "w") as archive:
        for name in members:
            archive.writestr(name, b"page")
    return path


def _members(path: Path) -> set[str]:
    with zipfile.ZipFile(path) as archive:
        return set(archive.namelist())


class TestIsPresetsKneeboardPage(unittest.TestCase):
    def test_every_page_the_presets_step_writes_is_recognised(self) -> None:
        for name in VEAF_PAGES:
            with self.subTest(name=name):
                self.assertTrue(is_presets_kneeboard_page(name))

    def test_a_page_added_by_hand_is_not(self) -> None:
        for name in HAND_PAGES:
            with self.subTest(name=name):
                self.assertFalse(is_presets_kneeboard_page(name))


class TestWriteMissionDropsStalePages(unittest.TestCase):
    def _write(self, folder: Path, members: tuple[str, ...], generated: tuple[str, ...]) -> set[str]:
        path = _miz(folder, members)
        worker = PresetsInjectorWorker(presets_file=None, input_mission=path, output_mission=path)
        worker.dcs_mission = MagicMock(file_path=path)
        worker.presets_manager.presets_images = {name: io.BytesIO(b"new") for name in generated}
        worker.write_mission(silent=True)
        return _members(path)

    def test_kneeboards_off_drops_every_veaf_page_and_keeps_the_hand_pages(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            members = self._write(Path(tmp), VEAF_PAGES + HAND_PAGES, generated=())
        self.assertEqual(members, set(HAND_PAGES))

    def test_a_page_written_again_stays_and_a_type_no_longer_flown_goes(self) -> None:
        kept = ("KNEEBOARD/IMAGES/00-veaf-calibration.png", "KNEEBOARD/F-16C_50/IMAGES/presets.png")
        with tempfile.TemporaryDirectory() as tmp:
            members = self._write(Path(tmp), VEAF_PAGES + HAND_PAGES, generated=kept)
        self.assertEqual(members, set(HAND_PAGES) | set(kept))


class TestRemovePresetsKneeboardPages(unittest.TestCase):
    def test_the_disabled_step_drops_every_veaf_page_and_keeps_the_hand_pages(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            path = _miz(Path(tmp), VEAF_PAGES + HAND_PAGES)
            removed = remove_presets_kneeboard_pages(path)
            members = _members(path)
        self.assertEqual(members, set(HAND_PAGES))
        self.assertEqual(sorted(removed), sorted(VEAF_PAGES))

    def test_an_archive_without_veaf_page_is_left_alone(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            path = _miz(Path(tmp), HAND_PAGES)
            before = path.stat().st_mtime_ns
            removed = remove_presets_kneeboard_pages(path)
            self.assertEqual(path.stat().st_mtime_ns, before)
        self.assertEqual(removed, [])


class TestBuildWiring(unittest.TestCase):
    """With the presets step disabled the worker never runs, so the build itself must drop the pages.

    A source scan, as `test_pipeline_step_order.py` does: the build command is one long function that only
    a full mission folder runs, and the property checked is which branch calls what.
    """

    def test_the_disabled_presets_step_removes_the_pages(self) -> None:
        build = Path(__file__).resolve().parents[3] / "src/python/veaf-tools/veaf_tools/commands/build.py"
        lines = build.read_text(encoding="utf-8").splitlines()
        start = next(n for n, line in enumerate(lines) if line.strip() == "if presets_path:")
        indent = len(lines[start]) - len(lines[start].lstrip())
        # the next line at the `if`'s own indentation closes its body: it must be its `else:`
        branch = next(
            n
            for n in range(start + 1, len(lines))
            if lines[n].strip() and len(lines[n]) - len(lines[n].lstrip()) <= indent
        )
        self.assertEqual(lines[branch].strip(), "else:")
        body = next(line for line in lines[branch + 1 :] if line.strip() and not line.strip().startswith("#"))
        self.assertEqual(body.strip(), "remove_presets_kneeboard_pages(variant_output)")
