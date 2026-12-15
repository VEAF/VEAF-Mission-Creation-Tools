"""Find the AWACS placed in the Mission Editor whose first waypoint does not turn the datalink on.

Measured on DCS 2.9.33 (FEAT-AWACS-EPLRS-IN-EDITOR, 2026-12-15): an AWACS without the « EPLRS » action
sends no surveillance track to the F-16C and F/A-18C datalinks; with it, the tracks appear within seconds.
The Mission Editor adds the action by itself to a new plane group, so a group lacks it when the mission
maker removed it or a tool wrote the group. An AWACS spawned by VEAF gets it from
``veafAircraftSpawn.lua`` (``eplrsTask``) and is not in the mission table.
"""

from __future__ import annotations

from typing import Any

from veaf_libs.mission_table import indexed

#: Group categories that can carry the AWACS task.
_AIRCRAFT_CATEGORIES = ("plane", "helicopter")


def _tasks_of(point: Any) -> list[Any]:
    """Return the tasks a route point carries; a ``ComboTask`` holds them in ``params.tasks``.

    Args:
        point: One route point, as parsed from the mission table.

    Returns:
        The point's tasks, empty when it has none.
    """
    task = point.get("task") if isinstance(point, dict) else None
    if not isinstance(task, dict):
        return []
    if task.get("id") == "ComboTask":
        params = task.get("params")
        return indexed(params.get("tasks")) if isinstance(params, dict) else []
    return [task]


def has_eplrs_on(point: Any) -> bool:
    """Tell whether a route point carries an enabled « EPLRS » action set on.

    Args:
        point: One route point, as parsed from the mission table.

    Returns:
        Whether the point turns the datalink on.
    """
    for task in _tasks_of(point):
        if not isinstance(task, dict) or task.get("id") != "WrappedAction" or task.get("enabled") is False:
            continue
        params = task.get("params")
        action = params.get("action") if isinstance(params, dict) else None
        if not isinstance(action, dict) or action.get("id") != "EPLRS":
            continue
        action_params = action.get("params")
        if isinstance(action_params, dict) and action_params.get("value") is True:
            return True
    return False


def _is_awacs(group: dict[str, Any], points: list[Any]) -> bool:
    """Tell whether a group is an AWACS: tasked ``AWACS`` in the editor, or carrying the AWACS task on its route.

    Args:
        group: The group, as parsed from the mission table.
        points: Its route points.

    Returns:
        Whether the group plays the AWACS role.
    """
    if group.get("task") == "AWACS":
        return True
    return any(isinstance(task, dict) and task.get("id") == "AWACS" for point in points for task in _tasks_of(point))


def find_awacs_without_eplrs(mission_content: dict[str, Any]) -> list[str]:
    """Name every AWACS group whose first waypoint has no « EPLRS » action set on.

    Args:
        mission_content: The parsed DCS mission table.

    Returns:
        The group names, in mission table order.
    """
    names: list[str] = []
    coalitions = mission_content.get("coalition") or {}
    for coalition in coalitions.values() if isinstance(coalitions, dict) else []:
        for country in indexed(coalition.get("country")) if isinstance(coalition, dict) else []:
            for category in _AIRCRAFT_CATEGORIES:
                container = country.get(category) if isinstance(country, dict) else None
                for group in indexed(container.get("group")) if isinstance(container, dict) else []:
                    if not isinstance(group, dict):
                        continue
                    route = group.get("route")
                    points = indexed(route.get("points")) if isinstance(route, dict) else []
                    if _is_awacs(group, points) and not (points and has_eplrs_on(points[0])):
                        names.append(str(group.get("name")))
    return names
