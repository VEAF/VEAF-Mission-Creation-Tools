"""In-game check of FEAT-CAMPAIGN-SITAC-ENEMY-AIRCRAFT tickets 01 and 02, through the VEAF bridge (ADR 0024).

Not shipped. Run it while DCS runs, in single player and unpaused, a VEAF mission that carries the bridge and is not a
campaign (the copy ``mission-check-prepare`` writes of the demo mission). It starts ``dcs-serve`` as the other bridge
commands do, waits for the mission's bridge, then plays six cases, each with a limit of 5 minutes of game time set before
it starts, reading every 30 s. It ends with one verdict line per case and the cost lines: paste those back.

Each case controls which sensor exists. First the check removes every group of both sides that holds no human, and lists
the blue ones that carried a radar. Every test group is immortal and holds its fire. Each reading lists the blue radar
groups present: one the case did not place is a setup error, as is the red CAP gone, never a FAIL. The cost is measured
last, with 60 more radar groups, removed afterwards.

Not a ``smoke-test`` suite: a smoke check is one Lua call judged at once, and these cases watch an aircraft for minutes.

    poetry run python .backlog/FEAT-CAMPAIGN-SITAC-ENEMY-AIRCRAFT/in-game-check.py [--dcs-serve PATH]
"""

import argparse
import math
import sys
import time
from collections.abc import Callable
from dataclasses import dataclass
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


@dataclass
class Reading:
    """One step's answer: the game time, the blue radar groups present, and the enemy aircraft listed."""

    time: float
    radars: set[str]
    aircraft: Aircraft


def parse(text: str) -> Reading:
    """Read a step's line.

    Args:
        text: ``t=<game s>|radars=<a/b>;<name>,<detected>,<x>,<z>,<alt>,<hdg>,<speed>;...``.

    Returns:
        What it says.
    """
    parts = text.split(";")
    clock, _, radars = parts[0].partition("|radars=")
    aircraft: Aircraft = {}
    for part in parts[1:]:
        fields = part.split(",")
        aircraft[fields[0]] = {"detected": fields[1] == "true", "x": float(fields[2]), "z": float(fields[3])}
    return Reading(float(clock.removeprefix("t=")), {name for name in radars.split("/") if name}, aircraft)


def run_step(bridge: BridgeSession, name: str) -> str:
    """Run one step of ``in-game-check.lua`` in the mission and return its raw answer."""
    return bridge.run(f'dofile([[{CHECK_LUA}]]); return enemyAircraftCheck.step("{name}")')


def step(bridge: BridgeSession, name: str) -> Reading:
    """Run one step and read its answer."""
    return parse(run_step(bridge, name))


def watch(
    bridge: BridgeSession, case: str, unit: str, radars: set[str], until: Callable[[dict], bool], probe: bool = False
) -> str:
    """Read every 30 s until *until* holds or 5 minutes of game time ran out.

    Args:
        bridge: The open bridge.
        case: The case's letter, for the progress lines.
        unit: The aircraft watched.
        radars: The blue radar groups the case placed, and the only ones it may find.
        until: What ends the case, given the aircraft's entry.
        probe: Also print, at each reading, what the lone SAM's controller reports.

    Returns:
        ``held``, ``timeout``, or a setup error in words (aircraft lost, stray radar).
    """
    start = step(bridge, "read").time
    previous = None
    while True:
        reading = step(bridge, "read")
        entry = reading.aircraft.get(unit)
        moved = "-"
        if previous and entry:
            moved = str(
                round(math.hypot(float(entry["x"]) - float(previous["x"]), float(entry["z"]) - float(previous["z"])))
            )
        listed = f"listed, detected={entry['detected']}" if entry else "not listed"
        found = "/".join(sorted(reading.radars)) or "none"
        console.print(
            f"  {case} t+{reading.time - start:.0f}s {unit}: {listed}, moved {moved} m since the last reading;"
            f" blue radars: {found}"
        )
        if probe:
            console.print(f"  {case} {run_step(bridge, 'raw')}")
        if reading.radars != radars:
            return f"SETUP ERROR (blue radars {found}, expected {'/'.join(sorted(radars)) or 'none'})"
        if not entry:
            return f"SETUP ERROR ({unit} lost)"
        if until(entry):
            return "held"
        if reading.time - start >= LIMIT_SECONDS:
            return "timeout"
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


def verdict(outcome: str, wanted: str, fail: str) -> str:
    """PASS when the case ended as wanted, its failure's words when it ended the other way, else its setup error.

    Args:
        outcome: What :func:`watch` returned.
        wanted: ``held`` or ``timeout``.
        fail: The words of a failure.

    Returns:
        The verdict.
    """
    if outcome == wanted:
        return "PASS"
    if outcome in ("held", "timeout"):
        return fail
    return outcome


def lone_sam_cases(bridge: BridgeSession, cap: str, detected: Callable[[dict], bool]) -> list[str]:
    """Case E, a lone Patriot search radar, then E2, the same radar with its ECS; both print the raw detection.

    Args:
        bridge: The open bridge.
        cap: The watched unit.
        detected: The case's end.

    Returns:
        Their verdict lines.
    """
    lines = []
    step(bridge, "sam")
    step(bridge, "cap")
    outcome = watch(bridge, "E", cap, {"Check SAM"}, detected, probe=True)
    lines.append(
        "E  a lone Patriot search radar sees the red CAP: " + verdict(outcome, "held", "FAIL (5 min, never detected)")
    )
    step(bridge, "sam_ecs")
    step(bridge, "cap")
    outcome = watch(bridge, "E2", cap, {"Check SAM ECS"}, detected, probe=True)
    lines.append(
        "E2 the Patriot search radar with its ECS sees the red CAP: "
        + verdict(outcome, "held", "FAIL (5 min, never detected)")
    )
    return lines


def main(dcs_serve: str | None, case: str) -> None:
    """Run the cases and print the lines to paste back.

    Args:
        dcs_serve: The ``dcs-serve`` executable to start when none runs, if it is not on the PATH.
        case: ``all``, or ``E`` for the lone SAM cases only.
    """
    console.print("Waiting for the mission's bridge: DCS must run the mission, in single player and unpaused.")
    bridge = open_bridge(DEFAULT_SERVE_URL, dcs_serve, None, None, DEFAULT_WAIT_SECONDS)
    cap = "Check red CAP-1"
    detected: Callable[[dict], bool] = lambda entry: bool(entry["detected"])  # noqa: E731
    undetected: Callable[[dict], bool] = lambda entry: not entry["detected"]  # noqa: E731
    lines: list[str] = []
    try:
        problem = preflight(bridge)
        if problem:
            console.print(f"[red]✗[/]  {problem}")
            raise typer.Exit(code=1)
        lines.append(run_step(bridge, "neutralise"))
        console.print(lines[0])
        setup = step(bridge, "setup")
        if case == "E":
            step(bridge, "kill_awacs")
            lines += lone_sam_cases(bridge, cap, detected)
            return
        lines.append(
            "01 late-activated group left out: " + ("FAIL" if "Check red late-1" in setup.aircraft else "PASS")
        )
        outcome = watch(bridge, "A", cap, {"Check AWACS"}, detected)
        lines.append("A  the AWACS sees the red CAP: " + verdict(outcome, "held", "FAIL (5 min, never detected)"))
        step(bridge, "kill_awacs")
        step(bridge, "cap")
        outcome = watch(bridge, "B", cap, set(), undetected)
        lines.append(
            "B  no blue radar left, the CAP is not detected: "
            + verdict(outcome, "held", "FAIL (5 min, still detected)")
        )
        step(bridge, "ewr")
        step(bridge, "cap")
        outcome = watch(bridge, "C", cap, {"Check EWR"}, detected)
        lines.append("C  an EWR alone sees the red CAP: " + verdict(outcome, "held", "FAIL (5 min, never detected)"))
        lines += lone_sam_cases(bridge, cap, detected)
        step(bridge, "far")
        outcome = watch(bridge, "D", "Check red far-1", {"Check SAM ECS"}, detected)
        lines.append(
            "D  a Su-27 at 2500 m, 300 km away, stays undetected: " + verdict(outcome, "timeout", "FAIL (detected)")
        )
        step(bridge, "many")
        time.sleep(5)
        lines.append("COST " + cost(bridge))
        step(bridge, "unmany")
    finally:
        bridge.close()
        if lines:
            console.print("\n==== paste these lines ====")
        for line in lines:
            console.print(line)


if __name__ == "__main__":
    arguments = argparse.ArgumentParser(description="In-game check of FEAT-CAMPAIGN-SITAC-ENEMY-AIRCRAFT.")
    arguments.add_argument("--dcs-serve", help="The dcs-serve executable, when it is not on the PATH.")
    arguments.add_argument("--case", choices=["all", "E"], default="all", help="E: only the lone SAM cases, E and E2.")
    # Not run by a typer app: turn its Exit into an exit code, and a bridge failure into one line, not a traceback.
    try:
        options = arguments.parse_args()
        main(options.dcs_serve, options.case)
    except typer.Exit as stop:
        sys.exit(stop.exit_code)
    except RuntimeError as error:
        console.print(f"[red]✗[/]  the bridge stopped answering (mission paused, ended or DCS closed): {error}")
        sys.exit(1)
