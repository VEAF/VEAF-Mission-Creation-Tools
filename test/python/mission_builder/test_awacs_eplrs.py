"""An AWACS placed in the Mission Editor without its datalink (FEAT-AWACS-EPLRS-IN-EDITOR).

Measured on DCS 2.9.33 (2026-12-15): an AWACS whose first waypoint has no « EPLRS » action sends no
surveillance track to the F-16C and F/A-18C datalinks. The build and ``mission validate`` name such groups.
"""

from __future__ import annotations

from typing import Any
from unittest.mock import patch

from mission_builder.awacs_eplrs import find_awacs_without_eplrs, has_eplrs_on


def _eplrs(value: bool = True, enabled: bool = True) -> dict[str, Any]:
    return {
        "id": "WrappedAction",
        "enabled": enabled,
        "auto": True,
        "number": 1,
        "params": {"action": {"id": "EPLRS", "params": {"value": value, "groupId": 1}}},
    }


def _awacs_task() -> dict[str, Any]:
    return {"id": "AWACS", "enabled": True, "auto": False, "number": 2, "params": {}}


def _point(*tasks: dict[str, Any]) -> dict[str, Any]:
    return {"x": 0, "y": 0, "task": {"id": "ComboTask", "params": {"tasks": list(tasks)}}}


def _group(name: str, task: str, points: list[dict[str, Any]]) -> dict[str, Any]:
    return {"name": name, "task": task, "route": {"points": points}, "units": [{"type": "E-3A"}]}


def _mission(groups: list[dict[str, Any]], category: str = "plane") -> dict[str, Any]:
    return {"coalition": {"blue": {"country": [{"name": "USA", category: {"group": groups}}]}}}


class TestHasEplrsOn:
    def test_an_eplrs_action_set_on(self) -> None:
        assert has_eplrs_on(_point(_awacs_task(), _eplrs()))

    def test_no_eplrs_action(self) -> None:
        assert not has_eplrs_on(_point(_awacs_task()))

    def test_an_eplrs_action_set_off(self) -> None:
        assert not has_eplrs_on(_point(_eplrs(value=False)))

    def test_a_disabled_eplrs_action(self) -> None:
        assert not has_eplrs_on(_point(_eplrs(enabled=False)))

    def test_a_point_without_tasks(self) -> None:
        assert not has_eplrs_on({"x": 0, "y": 0})

    def test_tasks_as_a_one_based_dict(self) -> None:
        point = {"task": {"id": "ComboTask", "params": {"tasks": {1: _awacs_task(), 2: _eplrs()}}}}
        assert has_eplrs_on(point)


class TestFindAwacsWithoutEplrs:
    def test_an_awacs_without_eplrs_is_named(self) -> None:
        mission = _mission([_group("Overlord", "AWACS", [_point(_awacs_task())])])
        assert find_awacs_without_eplrs(mission) == ["Overlord"]

    def test_an_awacs_with_eplrs_is_not(self) -> None:
        mission = _mission([_group("Magic", "AWACS", [_point(_awacs_task(), _eplrs())])])
        assert find_awacs_without_eplrs(mission) == []

    def test_only_the_first_waypoint_counts(self) -> None:
        # the datalink is off until the AWACS reaches its second waypoint: its first leg sends nothing
        mission = _mission([_group("Late", "AWACS", [_point(_awacs_task()), _point(_eplrs())])])
        assert find_awacs_without_eplrs(mission) == ["Late"]

    def test_an_awacs_task_on_the_route_of_a_group_tasked_otherwise(self) -> None:
        mission = _mission([_group("Hidden", "Transport", [_point(_awacs_task())])])
        assert find_awacs_without_eplrs(mission) == ["Hidden"]

    def test_a_group_with_no_awacs_role_is_not_concerned(self) -> None:
        mission = _mission([_group("Texaco", "Refueling", [_point()])])
        assert find_awacs_without_eplrs(mission) == []

    def test_a_group_with_no_route_is_named(self) -> None:
        group = {"name": "Bare", "task": "AWACS", "units": []}
        assert find_awacs_without_eplrs(_mission([group])) == ["Bare"]

    def test_a_ground_group_is_not_concerned(self) -> None:
        # an EWR on the ground has its own EPLRS story: not this check's business
        mission = _mission([_group("EWR", "AWACS", [_point()])], category="vehicle")
        assert find_awacs_without_eplrs(mission) == []

    def test_every_coalition_and_country_is_swept(self) -> None:
        mission = {
            "coalition": {
                "blue": {"country": [{"plane": {"group": [_group("A", "AWACS", [_point()])]}}]},
                "red": {
                    "country": {
                        1: {"plane": {"group": {1: _group("B", "AWACS", [_point()])}}},
                        2: {"helicopter": {"group": [_group("C", "AWACS", [_point()])]}},
                    }
                },
            }
        }
        assert find_awacs_without_eplrs(mission) == ["A", "B", "C"]

    def test_an_empty_mission(self) -> None:
        assert find_awacs_without_eplrs({}) == []


class _FakeMission:
    def __init__(self, content: dict[str, Any]) -> None:
        self.mission_content = content


_WIRED = _mission(
    [
        _group("Overlord", "AWACS", [_point(_awacs_task())]),
        _group("Magic", "AWACS", [_point(_awacs_task(), _eplrs())]),
    ]
)


class TestTheBuildAndValidateSayIt:
    def test_the_build_warns_naming_the_group(self) -> None:
        from mission_builder_factory import make_worker

        worker = make_worker(mission_yaml={}, dcs_mission=_FakeMission(_WIRED))
        with patch("mission_builder.mission_builder_worker.logger") as logger:
            worker.report_awacs_without_eplrs()
        warnings = [str(c.args[0]) for c in logger.warning.call_args_list]
        assert len(warnings) == 1
        assert "Overlord" in warnings[0] and "EPLRS" in warnings[0]

    def test_the_build_says_nothing_when_every_awacs_has_it(self) -> None:
        from mission_builder_factory import make_worker

        mission = _mission([_group("Magic", "AWACS", [_point(_awacs_task(), _eplrs())])])
        worker = make_worker(mission_yaml={}, dcs_mission=_FakeMission(mission))
        with patch("mission_builder.mission_builder_worker.logger") as logger:
            worker.report_awacs_without_eplrs()
        logger.warning.assert_not_called()

    def test_the_build_calls_the_check(self) -> None:
        import inspect

        from mission_builder.mission_builder_worker import MissionBuilderWorker

        assert "self.report_awacs_without_eplrs()" in inspect.getsource(MissionBuilderWorker.work)

    def test_validate_warns_naming_the_group(self) -> None:
        from veaf_libs.mission_validator import WARNING, _check_awacs_without_eplrs

        issues = _check_awacs_without_eplrs(_WIRED)
        assert [i.level for i in issues] == [WARNING]
        assert "Overlord" in issues[0].message

    def test_validate_folder_runs_the_check(self) -> None:
        import inspect

        from veaf_libs import mission_validator

        assert "_check_awacs_without_eplrs(mission)" in inspect.getsource(mission_validator.validate_mission_folder)
