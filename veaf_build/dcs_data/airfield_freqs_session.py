"""The guided capture of airfield frequencies: one blank mission per theatre, the user loads it, we read.

``veaf-build update-dcs-data --airfield-freqs --capture`` drives the same journey as
``veaf-tools dcs clear-ground-sweep``: write the mission to load, tell the user what to do in DCS,
wait until DCS has that map loaded, capture, say what comes next — and at the end, that DCS can be
closed. The steps live here, the transport and the messages in the CLI, so a test can run the whole
journey against a fake DCS.

The transport is the VEAF bridge each capture mission carries (REFACTOR-BRIDGE-ONLY). The terrain
module (``Terrain.GetTerrainConfig``) and ``DCS.getATCradiosData`` the Mission Editor reads live in the
GUI state, not in the mission scripting state the bridge runs in, so the capture is sent there through
``net.dostring_in("gui", …)`` — reachable from the mission, measured 2026-10-28 — and comes back
JSON-encoded, since only a string crosses.
"""

from __future__ import annotations

import time
import zipfile
from collections.abc import Callable
from pathlib import Path
from typing import Any

from veaf_libs.blank_mission import (  # type: ignore[import-not-found]
    canonical_theatre_name,
    generate_blank_mission,
    is_theatre_supported,
)
from veaf_libs.dcs_bridge_capture import (  # type: ignore[import-not-found]
    RUNWAY_CAPTURE_LUA,
    BridgeAuthError,
    BridgeHttpError,
    BridgeLuaError,
    inject_bridge_in_memory,
    parse_runway_capture,
    write_runway_dump,
)

from veaf_build.dcs_data import airfield_freqs as A

#: Where the runway captures go, beside the airbase and parking dumps (FEAT-SITAC-AIRFIELD-DIAGRAMS).
RUNWAY_DUMPS_DIR = A.AIRBASE_DUMPS_DIR / "runways"

#: Runs in the mission, over the bridge: the theatre of the mission that answers.
THEATRE_LUA = "return (env.mission and env.mission.theatre) or 'none'"


def gui_capture_lua() -> str:
    """Return :data:`A.CAPTURE_LUA` as the chunk to run in the GUI state: its table JSON-encoded there."""
    chunk = "return net.lua2json((function() " + A.CAPTURE_LUA + " end)())"
    return chunk


LuaExec = Callable[[str], Any]


def installed_theatres(dcs_path: Path) -> tuple[list[str], list[str]]:
    """Return the theatres installed in a DCS, by the name missions use.

    A terrain the blank-mission table does not know (a third-party map, one released after these
    tools) cannot get a mission to load, so it is set aside rather than failing the session halfway.

    Args:
        dcs_path: The DCS install.

    Returns:
        The capturable runtime names (``GermanyCW``, not the ``GermanyColdWar`` folder) of every terrain
        carrying a ``Radio.lua``, and the folders set aside; both sorted.
    """
    terrains = dcs_path / "Mods" / "terrains"
    if not terrains.is_dir():
        return [], []
    folders = sorted(p.name for p in terrains.iterdir() if (p / "Radio.lua").is_file())
    supported = sorted(canonical_theatre_name(f) for f in folders if is_theatre_supported(f))
    return supported, [f for f in folders if not is_theatre_supported(f)]


def theatres_to_capture(
    installed: list[str], requested: list[str], dumps_dir: Path = A.DUMPS_DIR, runway_dumps_dir: Path | None = None
) -> list[str]:
    """Choose the theatres this session captures.

    Args:
        installed: Output of :func:`installed_theatres`.
        requested: Theatres named by the user; empty means "every installed one whose frequencies or runways
            are not captured yet".
        dumps_dir: Where the committed frequency captures are.
        runway_dumps_dir: Where the committed runway captures are (default :data:`RUNWAY_DUMPS_DIR`).

    Returns:
        The theatres, in order.

    Raises:
        ValueError: A requested theatre is not installed.
    """
    if requested:
        wanted = [canonical_theatre_name(t) for t in requested]
        missing = [t for t in wanted if t not in installed]
        if missing:
            raise ValueError(f"not installed in this DCS: {', '.join(missing)} (installed: {', '.join(installed)})")
        return wanted
    runway_dumps_dir = runway_dumps_dir or RUNWAY_DUMPS_DIR
    # a map is done when it has both its frequencies and its runways (FEAT-SITAC-AIRFIELD-DIAGRAMS)
    done = {p.stem for p in dumps_dir.glob("*.json")} & {p.stem for p in runway_dumps_dir.glob("*.json")}
    return [t for t in installed if t not in done]


def write_capture_mission(theatre: str, missions_dir: Path, bridge_lua: Path) -> Path:
    """Write the empty mission to load for *theatre*, the bridge embedded.

    Args:
        theatre: Runtime theatre name.
        missions_dir: Where to write it — the DCS ``Missions`` folder, so the user finds it.
        bridge_lua: The ``dcs-bridge.lua`` to embed.

    Returns:
        The written ``.miz``.
    """
    from mission_tools.miz_tools import read_miz, write_miz  # type: ignore[import-not-found]

    missions_dir.mkdir(parents=True, exist_ok=True)
    path = missions_dir / f"veaf-capture-frequencies-{theatre}.miz"
    with zipfile.ZipFile(path, "w", compression=zipfile.ZIP_DEFLATED) as archive:
        for member, content in generate_blank_mission(theatre).items():
            archive.writestr(member, content)
    mission = read_miz(path)
    write_miz(mission, path, additional_files=inject_bridge_in_memory(mission, bridge_lua))
    return path


def wait_for_theatre(
    exec_lua: LuaExec,
    theatre: str,
    wait_seconds: float,
    *,
    on_other: Callable[[str], None] = lambda _t: None,
    poll_seconds: float = 3.0,
    clock: Callable[[], float] = time.monotonic,
    sleep: Callable[[float], None] = time.sleep,
) -> None:
    """Wait until DCS has a mission loaded on *theatre*.

    No answer (no mission connected to ``dcs-serve`` yet) and another map are both waited through: the
    user may be on the way. *on_other* is told once per other map seen.

    Args:
        exec_lua: Runs a chunk in the mission over the bridge; raises when no mission answers.
        theatre: Runtime theatre name to wait for.
        wait_seconds: How long to wait.
        on_other: Called with the name of a map that is loaded but is not *theatre*.
        poll_seconds: Delay between two attempts.
        clock: Monotonic clock (injected by tests).
        sleep: Sleep function (injected by tests).

    Raises:
        TimeoutError: *theatre* was not loaded within *wait_seconds*; the message says what was seen.
    """
    deadline = clock() + wait_seconds
    last = "no answer from the mission's bridge"
    seen: set[str] = set()
    while True:
        try:
            current = str(exec_lua(THEATRE_LUA))
            if current == theatre:
                return
            last = "no mission loaded" if current == "none" else f"a mission on {current}"
            if current != "none" and current not in seen:
                seen.add(current)
                on_other(current)
        except (BridgeAuthError, BridgeLuaError):
            raise  # a refused key, or a chunk that raised, stays so: waiting would only hide the reason
        except BridgeHttpError as exc:
            if exc.code != 503:  # 503 is dcs-serve with no mission yet; anything else is not a dcs-serve
                raise
            last = str(exc)
        except RuntimeError as exc:
            last = str(exc)
        if clock() >= deadline:
            raise TimeoutError(f"{theatre} was not loaded within {wait_seconds:.0f} s (last seen: {last})")
        sleep(poll_seconds)


def capture_theatre(
    exec_in_gui: LuaExec, theatre: str, dcs_path: Path, dumps_dir: Path = A.DUMPS_DIR
) -> tuple[Path, list[dict[str, Any]], dict[int, str]]:
    """Capture the loaded theatre and write its dump.

    Args:
        exec_in_gui: Runs a chunk in the GUI state (over the bridge, through ``net.dostring_in``).
        theatre: The theatre expected to be loaded.
        dcs_path: The DCS install, for ``Beacons.lua``.
        dumps_dir: Where to write the dump.

    Returns:
        The dump path, the airdrome records and the TACAN channels.

    Raises:
        ValueError: The capture failed, or DCS answered for another theatre.
    """
    captured, records = A.parse_capture(exec_in_gui(gui_capture_lua()))
    if captured != theatre:
        raise ValueError(f"DCS has {captured} loaded, not {theatre}")
    beacons = A.read_beacons(dcs_path, theatre)
    tacans = A.parse_tacans(beacons)
    return A.write_dump(theatre, records, tacans, dumps_dir, A.parse_ils(beacons)), records, tacans


def capture_runways(exec_lua: LuaExec, theatre: str, runway_dumps_dir: Path = RUNWAY_DUMPS_DIR) -> tuple[Path, int]:
    """Capture the loaded theatre's runways in the mission state and write their dump.

    ``Airbase:getRunways()`` lives in the mission scripting state, where the bridge runs: no detour
    through the GUI state as for the frequencies.

    Args:
        exec_lua: Runs a chunk in the mission over the bridge.
        theatre: The theatre expected to be loaded.
        runway_dumps_dir: Where to write the dump.

    Returns:
        The dump path and the number of runway elements captured.

    Raises:
        ValueError: DCS answered for another theatre.
        RuntimeError: The capture returned nothing usable.
    """
    captured, runways = parse_runway_capture(str(exec_lua(RUNWAY_CAPTURE_LUA)))
    if captured != theatre:
        raise ValueError(f"DCS has {captured} loaded, not {theatre}")
    return write_runway_dump(theatre, runways, runway_dumps_dir), sum(len(r) for r in runways.values())
