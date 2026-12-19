"""The A-10C II Probe Refuelling Adapter ticked by the build (FEAT-PRA-DEFAULT)."""

from __future__ import annotations

from pathlib import Path
from types import SimpleNamespace

import pytest
import typer
from aircrafts_injector.aircrafts_injector_worker import AircraftGroupsInjectorWorker
from mission_builder_factory import make_worker
from mission_tools.miz_tools import DcsMission
from veaf_libs.mission_validator import ERROR, _check_probe_refueling_adapter
from veaf_libs.probe_refueling_adapter import (
    PRA_KEY,
    probe_refueling_adapter_enabled,
    probe_refueling_adapter_errors,
    tick_mission_probe_refueling_adapters,
    tick_probe_refueling_adapter,
)


def _a10(**props: object) -> dict:
    """Return an A-10C II unit, with the ``AddPropAircraft`` entries given."""
    return {"type": "A-10C_2", "name": "Hog", "AddPropAircraft": dict(props)}


def _mission(*units_by_coalition: tuple[str, str, list[dict]]) -> dict:
    """Return a mission table holding one group per (coalition, category, units) triple."""
    content: dict = {"coalition": {}}
    for coalition, category, units in units_by_coalition:
        countries = content["coalition"].setdefault(coalition, {"country": {}})["country"]
        country = countries.setdefault(1, {"name": "USA", category: {"group": {}}})
        groups = country.setdefault(category, {"group": {}})["group"]
        groups[len(groups) + 1] = {"name": f"G{len(groups) + 1}", "units": dict(enumerate(units, start=1))}
    return content


class TestTickUnit:
    def test_an_a10c_ii_gets_the_adapter(self) -> None:
        unit = _a10(DefaultGunMode=0)

        assert tick_probe_refueling_adapter(unit) is True
        assert unit["AddPropAircraft"] == {"DefaultGunMode": 0, PRA_KEY: True}

    def test_an_a10c_ii_without_properties_gets_the_table(self) -> None:
        unit = {"type": "A-10C_2"}

        tick_probe_refueling_adapter(unit)

        assert unit["AddPropAircraft"] == {PRA_KEY: True}

    def test_an_unticked_box_is_ticked(self) -> None:
        unit = _a10(**{PRA_KEY: False})

        tick_probe_refueling_adapter(unit)

        assert unit["AddPropAircraft"][PRA_KEY] is True

    @pytest.mark.parametrize("unit_type", ["A-10C", "A-10A", "F-16C_50", "KC-135"])
    def test_another_type_is_left_alone(self, unit_type: str) -> None:
        unit = {"type": unit_type, "AddPropAircraft": {}}

        assert tick_probe_refueling_adapter(unit) is False
        assert unit == {"type": unit_type, "AddPropAircraft": {}}


class TestTickMission:
    def test_every_a10c_ii_of_every_coalition_is_ticked(self) -> None:
        blue, red, viper = _a10(), _a10(), {"type": "F-16C_50"}
        content = _mission(("blue", "plane", [blue, viper]), ("red", "plane", [red]))

        assert tick_mission_probe_refueling_adapters(content) == 2
        assert blue["AddPropAircraft"][PRA_KEY] is True
        assert red["AddPropAircraft"][PRA_KEY] is True
        assert "AddPropAircraft" not in viper

    def test_helicopters_are_not_read(self) -> None:
        content = _mission(("blue", "helicopter", [{"type": "UH-1H"}]))

        assert tick_mission_probe_refueling_adapters(content) == 0

    def test_a_mission_without_coalitions_counts_nothing(self) -> None:
        assert tick_mission_probe_refueling_adapters({}) == 0


class TestSwitch:
    @pytest.mark.parametrize(
        ("mission_yaml", "expected"),
        [
            ({}, True),
            ({"mission": {"name": "X"}}, True),
            ({"mission": {"probe_refueling_adapter": True}}, True),
            ({"mission": {"probe_refueling_adapter": False}}, False),
        ],
    )
    def test_on_unless_turned_off(self, mission_yaml: dict, expected: bool) -> None:
        assert probe_refueling_adapter_enabled(mission_yaml) is expected

    def test_a_boolean_has_no_error(self) -> None:
        assert probe_refueling_adapter_errors({"mission": {"probe_refueling_adapter": False}}) == []

    @pytest.mark.parametrize("value", ["no", 0, "false"])
    def test_a_value_that_is_not_a_boolean_is_refused(self, value: object) -> None:
        errors = probe_refueling_adapter_errors({"mission": {"probe_refueling_adapter": value}})

        assert len(errors) == 1
        assert "probe_refueling_adapter" in errors[0]

    def test_validate_reports_it_as_an_error(self) -> None:
        issues = _check_probe_refueling_adapter({"mission": {"probe_refueling_adapter": "no"}})

        assert any(i.level == ERROR and "probe_refueling_adapter" in i.message for i in issues)


class TestBuilderWiring:
    def _worker(self, mission_content: dict, mission_yaml: dict):
        return make_worker(dcs_mission=SimpleNamespace(mission_content=mission_content), mission_yaml=mission_yaml)

    def test_the_build_ticks_the_editors_a10c_ii(self) -> None:
        hog = _a10()

        self._worker(_mission(("blue", "plane", [hog])), {"mission": {"name": "X"}}).apply_probe_refueling_adapter()

        assert hog["AddPropAircraft"][PRA_KEY] is True

    def test_turned_off_the_build_leaves_each_aircraft_as_the_editor_wrote_it(self) -> None:
        hog, ticked = _a10(), _a10(**{PRA_KEY: True})
        content = _mission(("blue", "plane", [hog, ticked]))

        self._worker(content, {"mission": {"probe_refueling_adapter": False}}).apply_probe_refueling_adapter()

        assert PRA_KEY not in hog["AddPropAircraft"]
        assert ticked["AddPropAircraft"][PRA_KEY] is True

    def test_an_invalid_value_stops_the_build(self) -> None:
        with pytest.raises(typer.Abort, match="probe_refueling_adapter"):
            self._worker(_mission(), {"mission": {"probe_refueling_adapter": "no"}}).apply_probe_refueling_adapter()

    def test_no_dcs_mission_is_a_noop(self) -> None:
        make_worker(dcs_mission=None, mission_yaml={}).apply_probe_refueling_adapter()


class TestInjectorWiring:
    def _inject(self, probe_refueling_adapter: bool | None) -> dict:
        dummy = Path("/dev/null")
        kwargs = {} if probe_refueling_adapter is None else {"probe_refueling_adapter": probe_refueling_adapter}
        worker = AircraftGroupsInjectorWorker(input_yaml=dummy, target_mission=dummy, output_mission=dummy, **kwargs)
        worker.dcs_mission = DcsMission(
            file_path=dummy,
            mission_content={"coalition": {"blue": {"country": [{"name": "USA", "id": 2, "plane": {"group": []}}]}}},
        )
        worker.yaml_data = {
            "airplanes": {
                "coalitions": {"blue": {"USA": {"A-10C II Template": {"name": "A-10C II Template", "units": [_a10()]}}}}
            }
        }
        assert worker.inject_groups(mode="add", silent=True).success
        assert worker.dcs_mission.mission_content is not None
        group = worker.dcs_mission.mission_content["coalition"]["blue"]["country"][0]["plane"]["group"][0]
        return group["units"][0]

    def test_an_injected_a10c_ii_is_ticked_by_default(self) -> None:
        assert self._inject(None)["AddPropAircraft"][PRA_KEY] is True

    def test_turned_off_the_catalogue_is_injected_as_written(self) -> None:
        assert PRA_KEY not in self._inject(False)["AddPropAircraft"]
