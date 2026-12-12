"""In-game check of FEAT-CAMPAIGN-SITAC-ENEMY-AIRCRAFT tickets 01 and 02, through the VEAF bridge (ADR 0024).

Not shipped. Run it while DCS runs, in single player and unpaused, a VEAF mission that carries the bridge and is not a
campaign (the copy ``mission-check-prepare`` writes of the demo mission). It starts ``dcs-serve`` as the other bridge
commands do, waits for the mission's bridge, then plays six cases, each with a limit of 5 minutes of game time set before
it starts, reading every 30 s. It ends with one verdict line per case and the cost lines: paste those back.

Not a ``smoke-test`` suite: a smoke check is one Lua call judged at once, and these cases watch an aircraft for minutes.

    poetry run python .backlog/FEAT-CAMPAIGN-SITAC-ENEMY-AIRCRAFT/in-game-check.py
"""

import math
import sys
import time
from collections.abc import Callable
from pathlib import Path

import typer
from veaf_libs.dcs_bridge_capture import DEFAULT_SERVE_URL
from veaf_libs.dcs_bridge_session import DEFAULT_WAIT_SECONDS, BridgeSession
from veaf_tools.app import console
from veaf_tools.bridge import open_bridge

CHECK_LUA = Path(__file__).with_name("in-game-check.lua").resolve()
LIMIT_SECONDS = 300
READ_EVERY_SECONDS = 30

PASSES = 20

# Runs in the GUI state, where `os.clock` is not sanitised. `a_do_script` in the `mission` state runs its text in the
# mission scripting state, at once: the clock brackets the 20 passes. The counter proves they ran there.
COST_LUA = (
    "local t = os.clock() "
    'net.dostring_in("mission", "a_do_script([[enemyAircraftCheck.passes = 0; '
    f"for i = 1, {PASSES} do veafCampaign.radarDetection = nil; veafCampaign.radarDetectedNames(); "
    'enemyAircraftCheck.passes = i end]])") '
    f'return string.format("%.3f", (os.clock() - t) / {PASSES} * 1000)'
)
COUNT_LUA = (
    'return tostring(enemyAircraftCheck.passes) .. ";" .. tostring(veafCampaign.radarDetection and '
    "veafCampaign.radarDetection.groups)"
)


def cost(bridge: BridgeSession) -> str:
    """Measure one radar pass in CPU time.

    Args:
        bridge: The open bridge.

    Returns:
        The cost line's text, or why it could not be read.
    """
    bridge.run("enemyAircraftCheck.passes = 0")
    ms = bridge.run_in("gui", COST_LUA)
    passes, groups = bridge.run(COUNT_LUA).split(";")
    if passes != str(PASSES):
        return f"unreadable: {passes} of {PASSES} passes ran in the mission scripting state"
    return f"{ms} ms CPU per radar pass, {groups} radar groups asked"


Aircraft = dict[str, dict[str, float | bool]]


def parse(text: str) -> tuple[float, Aircraft]:
    """Read a step's line.

    Args:
        text: ``t=<game s>;<name>,<detected>,<x>,<z>,<alt>,<hdg>,<speed>;...``.

    Returns:
        The game time and the listed aircraft by unit name.
    """
    parts = text.split(";")
    aircraft: Aircraft = {}
    for part in parts[1:]:
        fields = part.split(",")
        aircraft[fields[0]] = {"detected": fields[1] == "true", "x": float(fields[2]), "z": float(fields[3])}
    return float(parts[0].removeprefix("t=")), aircraft


def step(bridge: BridgeSession, name: str) -> tuple[float, Aircraft]:
    """Run one step of ``in-game-check.lua`` in the mission.

    Args:
        bridge: The open bridge.
        name: The step.

    Returns:
        What :func:`parse` reads of its answer.
    """
    return parse(bridge.run(f'dofile([[{CHECK_LUA}]]); return enemyAircraftCheck.step("{name}")'))


def watch(bridge: BridgeSession, case: str, unit: str, until: Callable[[dict | None], bool]) -> bool:
    """Read every 30 s until *until* holds or 5 minutes of game time ran out.

    Args:
        bridge: The open bridge.
        case: The case's letter, for the progress lines.
        unit: The aircraft watched.
        until: What ends the case well, given the aircraft's entry (None when not listed).

    Returns:
        True when *until* held within the limit.
    """
    start, _ = step(bridge, "read")
    previous = None
    while True:
        now, aircraft = step(bridge, "read")
        entry = aircraft.get(unit)
        moved = "-"
        if previous and entry:
            moved = str(
                round(math.hypot(float(entry["x"]) - float(previous["x"]), float(entry["z"]) - float(previous["z"])))
            )
        listed = f"listed, detected={entry['detected']}" if entry else "not listed"
        console.print(f"  {case} t+{now - start:.0f}s {unit}: {listed}, moved {moved} m since the last reading")
        if until(entry):
            return True
        if now - start >= LIMIT_SECONDS:
            return False
        previous = entry
        time.sleep(READ_EVERY_SECONDS)


def preflight(bridge: BridgeSession) -> str | None:
    """Say what is missing before any case runs.

    Args:
        bridge: The open bridge.

    Returns:
        The problem in one sentence, or None when the mission is ready.
    """
    if bridge.run("return type(dofile)") != "function":
        return "dofile is not available in the mission scripting state: check Scripts\\MissionScripting.lua."
    if bridge.run("return type(veafSpawn) == 'table' and type(veaf) == 'table'") != "true":
        return "the running mission has no VEAF scripts: launch the copy mission-check-prepare wrote."
    if bridge.run("return type(veafCampaign) == 'table' and veafCampaign.data ~= nil") == "true":
        return "the running mission is a campaign: this check reloads veafCampaign.lua, launch the demo mission's copy."
    if not CHECK_LUA.exists():
        return f"{CHECK_LUA} is missing."
    return None


def verdict(ok: bool, fail: str = "FAIL (5 min)") -> str:
    """PASS, or the failure's words."""
    return "PASS" if ok else fail


def main() -> None:
    """Run the six cases and print the lines to paste back."""
    console.print("Waiting for the mission's bridge: DCS must run the mission, in single player and unpaused.")
    bridge = open_bridge(DEFAULT_SERVE_URL, None, None, None, DEFAULT_WAIT_SECONDS)
    try:
        problem = preflight(bridge)
        if problem:
            console.print(f"[red]✗[/]  {problem}")
            raise typer.Exit(code=1)
        lines = []
        _, aircraft = step(bridge, "setup")
        lines.append("01 late-activated group left out: " + verdict("Check red late-1" not in aircraft, "FAIL"))
        ok = watch(bridge, "A", "Check red CAP-1", lambda e: bool(e and e["detected"]))
        lines.append("A  the AWACS sees the red CAP: " + verdict(ok, "FAIL (5 min, never detected)"))
        costs = [cost(bridge)]
        step(bridge, "kill_awacs")
        ok = watch(bridge, "B", "Check red CAP-1", lambda e: bool(e and not e["detected"]))
        lines.append("B  AWACS dead, the CAP is no longer detected: " + verdict(ok, "FAIL (5 min, still detected)"))
        step(bridge, "ewr")
        ok = watch(bridge, "C", "Check red CAP-1", lambda e: bool(e and e["detected"]))
        lines.append("C  an EWR alone sees the red CAP: " + verdict(ok, "FAIL (5 min, never detected)"))
        step(bridge, "sam")
        ok = watch(bridge, "E", "Check red CAP-1", lambda e: bool(e and e["detected"]))
        lines.append("E  a blue SAM radar alone sees the red CAP: " + verdict(ok, "FAIL (5 min, never detected)"))
        step(bridge, "many")
        time.sleep(5)
        costs.append(cost(bridge))
        step(bridge, "far")
        seen = watch(bridge, "D", "Check red far-1", lambda e: bool(e and e["detected"]))
        lines.append("D  a Su-27 at 2500 m, 300 km away, stays undetected: " + ("FAIL (detected)" if seen else "PASS"))
    finally:
        bridge.close()
    console.print("\n==== paste these lines ====")
    for line in lines:
        console.print(line)
    for line in costs:
        console.print(f"COST {line}")


if __name__ == "__main__":
    # Not run by a typer app: turn its Exit into an exit code, and a bridge failure into one line, not a traceback.
    try:
        main()
    except typer.Exit as stop:
        sys.exit(stop.exit_code)
    except RuntimeError as error:
        console.print(f"[red]✗[/]  the bridge stopped answering (mission paused, ended or DCS closed): {error}")
        sys.exit(1)
