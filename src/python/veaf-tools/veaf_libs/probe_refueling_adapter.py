"""Tick the A-10C II « Probe Refuelling Adapter » (PRA) on every A-10C II of a mission (FEAT-PRA-DEFAULT).

DCS 2.9.34.31370 (2026-12-17) added the option to the Mission Editor. ``CoreMods/aircraft/A-10/A-10C_2.lua``
declares it in the A-10C II ``AddPropAircraft`` list: ``id = "AirRefuelingProbeAdapter"``, a checkbox,
``defValue = false``, 45 kg when on. No other aircraft and no tanker of that install carries it. The editor
keeps an ``AddPropAircraft`` entry on the unit, so a ticked box is ``unit.AddPropAircraft.AirRefuelingProbeAdapter
= true``.

VEAF wants it on by default (David, 2026-12-19): the build ticks it on every A-10C II, player slot or AI,
unless ``mission.probe_refueling_adapter`` is ``false``. The editor cannot tell a box left unticked from one
unticked on purpose, so the switch is per mission, not per aircraft. Whether DCS still lets an A-10C II with
the adapter refuel from a boom tanker has not been measured.
"""

from __future__ import annotations

from typing import Any

from veaf_libs.i18n import t
from veaf_libs.mission_table import indexed

#: The DCS type of the A-10C II, the only aircraft with the option.
A10C_II_TYPE = "A-10C_2"
#: The option's key in a unit's ``AddPropAircraft``.
PRA_KEY = "AirRefuelingProbeAdapter"
#: The switch in ``mission.yaml``, under ``mission:``.
SWITCH_KEY = "probe_refueling_adapter"


def _switch_value(mission_yaml: dict[str, Any]) -> object:
    """Return the value ``mission.yaml`` gives the switch, ``None`` when absent.

    Args:
        mission_yaml: The parsed ``mission.yaml``.

    Returns:
        The raw value of ``mission.probe_refueling_adapter``.
    """
    mission = mission_yaml.get("mission")
    return mission.get(SWITCH_KEY) if isinstance(mission, dict) else None


def probe_refueling_adapter_enabled(mission_yaml: dict[str, Any]) -> bool:
    """Tell whether the build ticks the adapter: on unless ``mission.probe_refueling_adapter`` is ``false``.

    Args:
        mission_yaml: The parsed ``mission.yaml``.

    Returns:
        Whether every A-10C II gets the adapter.
    """
    return _switch_value(mission_yaml) is not False


def probe_refueling_adapter_errors(mission_yaml: dict[str, Any]) -> list[str]:
    """Report a switch value the build refuses: anything but absent, ``true`` or ``false``.

    Args:
        mission_yaml: The parsed ``mission.yaml``.

    Returns:
        One message when the value is not a boolean, else nothing.
    """
    value = _switch_value(mission_yaml)
    if value is None or isinstance(value, bool):
        return []
    return [t("builder.probe_refueling_adapter_not_boolean", value=repr(value))]


def tick_probe_refueling_adapter(unit: dict[str, Any]) -> bool:
    """Tick the adapter on one unit when it is an A-10C II.

    Args:
        unit: One unit, as parsed from the mission table or a catalogue.

    Returns:
        Whether the unit is an A-10C II (and now carries the adapter).
    """
    if unit.get("type") != A10C_II_TYPE:
        return False
    props = unit.get("AddPropAircraft")
    if not isinstance(props, dict):
        props = unit["AddPropAircraft"] = {}
    props[PRA_KEY] = True
    return True


def tick_mission_probe_refueling_adapters(mission_content: dict[str, Any]) -> int:
    """Tick the adapter on every A-10C II of a mission table, whatever its coalition.

    Args:
        mission_content: The parsed DCS mission table.

    Returns:
        How many A-10C II units carry it.
    """
    count = 0
    coalitions = mission_content.get("coalition") or {}
    for coalition in coalitions.values() if isinstance(coalitions, dict) else []:
        for country in indexed(coalition.get("country")) if isinstance(coalition, dict) else []:
            planes = country.get("plane") if isinstance(country, dict) else None
            for group in indexed(planes.get("group")) if isinstance(planes, dict) else []:
                for unit in indexed(group.get("units")) if isinstance(group, dict) else []:
                    if isinstance(unit, dict) and tick_probe_refueling_adapter(unit):
                        count += 1
    return count
