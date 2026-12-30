"""Composite one-pass builders (wave 8) — lay down a full VEAF feature across both worlds.

Each builder orchestrates the wave-1..7 primitives on a mission **folder** (David's model): it
edits the durable source — the exploded ``src/mission/`` (trigger zones + groups) and
``mission.yaml`` (module config) — so a later ``veaf-tools build`` produces the ``.miz``. No build
is triggered here. See ``.backlog/archive/FEAT-MCP-MISSION-EDITOR.md`` (wave 8).
"""

import re
from pathlib import Path
from typing import Any

from mission_tools.mission_yaml_editor import append_to_sequence, load_yaml, save_yaml
from veaf_libs.coordinates import latlon_to_xy
from veaf_libs.dcs_airdromes import airfields_for_theatre
from veaf_libs.lua_config_generator import CAP_MISSION_KEYS, QRA_DEFINITION_KEYS

from veaf_mission_mcp.accents import missing_accents_warnings
from veaf_mission_mcp.add_air_group import insert_air_group_into_content
from veaf_mission_mcp.add_group import insert_group_into_content
from veaf_mission_mcp.add_trigger_zone import insert_trigger_zone
from veaf_mission_mcp.aircraft_payload import resolve_flight_loadout
from veaf_mission_mcp.group_naming import resolve_group_name, validate_group_name
from veaf_mission_mcp.mission_folder import load_folder_mission, mission_yaml_path, save_folder_mission
from veaf_mission_mcp.oracle import alias_carrier_type


def create_combat_zone(
    folder_path: Path,
    *,
    zone_name: str,
    position: dict[str, float],
    radius: float,
    groups: list[dict[str, Any]],
    coalition: str,
    country_id: int,
    country_name: str,
    category: str = "vehicle",
    combat_zone: dict[str, Any] | None = None,
    skill: str | None = None,
) -> dict[str, Any]:
    """Create a complete VEAF combat zone in a mission folder, in one pass, both worlds.

    On the exploded `.miz` side (`src/mission/`): a circular trigger zone named `zone_name`, plus
    the given `groups` placed inside it — each group's name prefixed with `zone_name` so the zone
    captures it at runtime. On the `mission.yaml` side: a `modules.COMBATZONE.combat_zones[]` entry
    referencing `zone_name` (appended, not replacing existing zones). Not deduplicated. No build.

    Args:
        folder_path: The mission folder (holds `mission.yaml` + `src/mission/`).
        zone_name: The combat zone's trigger-zone name.
        position: The zone centre, `{"x": ..., "y": ...}`.
        radius: The zone radius, in metres.
        groups: `[{"name", "units": [{"type","count"}], "command"?, "category"?, "position"?, "route"?,
            "patrol"?, "roe"?, "disperse"?}, ...]` placed inside the zone. `command` (a `list_shortcuts` alias,
            `-armor`) names the first unit `#command="-armor" <group name>`: a VEAF alias carrier; without
            `units`, the carrier is a unit of the class the alias spawns (`alias_carrier_type`). A group's `category` (`"vehicle"`, `"static"`, `"ship"`…)
            overrides the call's, so one call makes a zone of vehicles **and** statics. `route`, `patrol`, `roe` and `disperse` have
            `add_group`'s shape: a convoy moving through the zone is one of its groups, not a separate
            `add_group` call, and an inert target is `roe: "weapons_hold"`, `disperse: false`.
        coalition: `"blue"`, `"red"` or `"neutral"` the groups are placed under (runtime-agnostic;
            VEAF respawns them regardless).
        country_id: DCS numeric country id for the groups.
        country_name: DCS country name for the groups.
        category: Group category (default `"vehicle"`).
        combat_zone: Optional extra `combat_zones[]` keys (e.g. `friendly_name`, `training`).
        skill: The AI skill of the zone's units; a group's own `skill` wins, and a static group takes none.

    Returns:
        `{"zone_name", "zone_id", "groups": [<resolved names>], "warnings": [...]}`.

    Raises:
        FileNotFoundError: when the folder has no mission / `mission.yaml`.
        ValueError: when the mission has no readable content.
    """
    mission = load_folder_mission(folder_path)
    content = mission.mission_content
    if content is None:
        raise ValueError(f"Mission folder has no readable mission: {folder_path}")

    zone_id = insert_trigger_zone(content, name=zone_name, position=position, radius=radius)

    created: list[str] = []
    warnings: list[dict[str, Any]] = []
    for spec in groups:
        spec = _with_command_carrier(spec)
        group_name = resolve_group_name(spec["name"], for_combat_zone=zone_name)
        if spec.get("command"):
            spec = _carrier_named(spec, group_name)
        build_warnings: list[str] = []
        group_category = spec.get("category", category)
        try:
            insert_group_into_content(
                content,
                coalition=coalition,
                country_id=country_id,
                country_name=country_name,
                category=group_category,
                name=group_name,
                position=spec.get("position", position),
                units=spec["units"],
                route=spec.get("route"),
                patrol=spec.get("patrol", False),
                warnings=build_warnings,
                keep_position=spec.get("keep_position", False),
                roe=spec.get("roe"),
                disperse=spec.get("disperse"),
                skill=spec.get("skill", None if group_category == "static" else skill),
            )
        except ValueError as exc:
            raise ValueError(f"group {group_name!r}: {exc}") from exc
        created.append(group_name)
        warnings += validate_group_name(group_name, expected_combat_zone=zone_name)["warnings"]
        # A warning about the whole mission ("surface not checked: no elevation grid") once, not per group.
        said = {entry.get("warning") for entry in warnings if isinstance(entry, dict)}
        warnings += [{"group": group_name, "warning": w} for w in build_warnings if w not in said]

    save_folder_mission(mission, folder_path)
    _append_combat_zone(mission_yaml_path(folder_path), zone_name, combat_zone)
    texts = {f"combat zone {zone_name}, {key}": (combat_zone or {}).get(key) for key in ("friendly_name", "briefing")}
    warnings += [{"warning": warning} for warning in missing_accents_warnings(texts)]

    return {"zone_name": zone_name, "zone_id": zone_id, "groups": created, "warnings": warnings}


#: A `#command` marker a model wrote into a group's name: `#command="-armor" armor-1`.
_GROUP_NAME_COMMAND = re.compile(r'^\s*#command="(?P<command>[^"]+)"\s*(?P<name>.*)$')


def _unescaped(name: str) -> str:
    """Undo a JSON escape done twice: `#command=\"-armor\"` arrives with real backslashes.

    A small model escapes the quotes of a marker once for the JSON and once more by habit
    (MCP-CONTEXT-BUDGET, 2026-11-25); no DCS name has a backslash before a quote on purpose.
    """
    return name.replace('\\"', '"')


def _with_command_carrier(spec: dict[str, Any]) -> dict[str, Any]:
    """Bring a group spec's command marker to its `command` key, its names unescaped.

    Args:
        spec: One `groups[]` entry of `create_combat_zone`.

    Returns:
        A copy whose `name` carries no marker: a marker found there moves to `command`.
    """
    spec = dict(spec)
    spec["name"] = _unescaped(str(spec["name"]))
    spec["units"] = [
        {**unit, "name": _unescaped(str(unit["name"]))} if unit.get("name") else unit
        for unit in spec.get("units") or []
    ]
    match = _GROUP_NAME_COMMAND.match(spec["name"])
    if match and not spec.get("command"):
        spec["command"] = match["command"]
        spec["name"] = match["name"] or match["command"].lstrip("-").split()[0]
    return spec


def _carrier_named(spec: dict[str, Any], group_name: str) -> dict[str, Any]:
    """Name the group's first unit `#command="<command>" <group name>`: the VEAF alias carrier.

    The runtime reads the marker off the unit's name; the group keeps the zone-prefixed name it captures by.

    Args:
        spec: The group spec, with `command` (an alias from `list_shortcuts`, `-` optional) and `units`.
        group_name: The group's resolved name.

    Returns:
        A copy whose first unit, one carrier, bears the marker.
    """
    command = str(spec["command"]).strip()
    if not command.startswith("-"):
        command = f"-{command}"
    if not spec.get("units"):
        carrier_type = alias_carrier_type(command)
        if carrier_type is None:
            raise ValueError(f"group {spec['name']!r}: no carrier type known for {command!r}; give 'units'")
        spec = {**spec, "units": [{"type": carrier_type}]}
    first, *rest = spec["units"]
    carrier = {**first, "count": 1, "name": f'#command="{command}" {group_name}'}
    extra = [{**first, "count": first.get("count", 1) - 1}] if first.get("count", 1) > 1 else []
    return {**spec, "units": [carrier, *extra, *rest]}


def _append_combat_zone(yaml_path: Path, zone_name: str, combat_zone: dict[str, Any] | None) -> None:
    """Append a `combat_zones[]` entry to `modules.COMBATZONE` in `mission.yaml`, preserving comments."""
    data: Any = load_yaml(yaml_path)
    modules: Any = data.get("modules") if hasattr(data, "get") else None
    if not hasattr(modules, "get"):
        modules = {}
        data["modules"] = modules
    combatzone: Any = modules.get("COMBATZONE")
    if not hasattr(combatzone, "get"):
        combatzone = {"enabled": True, "combat_zones": []}
        modules["COMBATZONE"] = combatzone
    combatzone["enabled"] = True
    zones: Any = combatzone.get("combat_zones")
    if not isinstance(zones, list):
        zones = []
        combatzone["combat_zones"] = zones
    entry: dict[str, Any] = {"type": "zone", "zone_name": zone_name}
    if combat_zone:
        entry.update(combat_zone)
    append_to_sequence(zones, entry)
    save_yaml(yaml_path, data)


def add_combat_operation(
    folder_path: Path,
    *,
    zone_name: str,
    tasking_orders: list[dict[str, Any]],
    friendly_name: str | None = None,
    briefing: str | None = None,
    active_at_start: bool | None = None,
) -> dict[str, Any]:
    """Declare a VEAF combat operation in a mission folder's ``mission.yaml``.

    An operation groups combat zones the mission already declares. Activating it spawns all of them at
    once; a task's dependencies only decide when it becomes the current objective (known limitation
    ``operation-spawns-all-its-zones-at-once``). Its ``zone_name`` is a label, not a trigger zone, so
    nothing is written to ``src/mission/``. The demo mission had to write one by hand
    (FIX-DEMO-MISSION-FINDINGS ticket 07).

    Args:
        folder_path: The mission folder (holds ``mission.yaml``).
        zone_name: The operation's technical name, unique among ``combat_zones[]``.
        tasking_orders: ``[{"zone_name": ..., "dependencies"?: [...]}, ...]``, in order; each zone a
            declared, non-operation combat zone.
        friendly_name: The label in the F10 menu.
        briefing: The text shown to the players.
        active_at_start: Activate the operation when the mission starts; written only when given.

    Returns:
        ``{"zone_name", "tasking_orders": [<zone names>]}``, and ``warnings`` when a text reads as French
        written without its accents.

    Raises:
        FileNotFoundError: When the folder has no ``mission.yaml``.
        ValueError: When there is no task, the name is already taken, or a task or a dependency names
            a zone the mission does not declare — the generated ``GetZone()`` would be ``nil`` at
            runtime. Nothing is written then.
    """
    yaml_path = mission_yaml_path(folder_path)
    data: Any = load_yaml(yaml_path)
    modules: Any = data.get("modules") if hasattr(data, "get") else None
    combatzone: Any = modules.get("COMBATZONE") if hasattr(modules, "get") else None
    existing: Any = combatzone.get("combat_zones") if hasattr(combatzone, "get") else None
    existing = existing if isinstance(existing, list) else []
    taken = {str(z.get("zone_name")) for z in existing if hasattr(z, "get") and z.get("zone_name")}
    zones = {
        str(z.get("zone_name"))
        for z in existing
        if hasattr(z, "get") and z.get("type", "zone") != "operation" and z.get("zone_name")
    }

    if not tasking_orders:
        raise ValueError("an operation needs at least one entry in tasking_orders")
    if zone_name in taken:
        raise ValueError(f"{zone_name!r} is already a combat_zones[] entry; an operation needs a name of its own")
    orders: list[dict[str, Any]] = []
    for position, order in enumerate(tasking_orders, start=1):
        task = str(order.get("zone_name") or "")
        dependencies = [str(d) for d in order.get("dependencies") or []]
        unknown = [name for name in [task, *dependencies] if name not in zones]
        if unknown:
            raise ValueError(
                f"tasking_orders[{position}]: {', '.join(repr(n) for n in unknown)} is not a combat zone of this "
                f"mission (declared zones: {', '.join(sorted(zones)) or 'none'}); an operation's tasks are "
                "zones, never another operation"
            )
        entry: dict[str, Any] = {"zone_name": task}
        if dependencies:
            entry["dependencies"] = dependencies
        orders.append(entry)

    operation: dict[str, Any] = {"type": "operation", "zone_name": zone_name}
    if friendly_name:
        operation["friendly_name"] = friendly_name
    if briefing:
        operation["briefing"] = briefing
    if active_at_start is not None:
        operation["active_at_start"] = bool(active_at_start)
    operation["tasking_orders"] = orders
    _append_combat_zone(yaml_path, zone_name, operation)
    result: dict[str, Any] = {"zone_name": zone_name, "tasking_orders": [order["zone_name"] for order in orders]}
    texts = {f"operation {zone_name}, {key}": operation.get(key) for key in ("friendly_name", "briefing")}
    if warnings := missing_accents_warnings(texts):
        result["warnings"] = warnings
    return result


#: How a QRA interceptor starts when its spec does not say: from its airfield's runway, then climbed to
#: its patrol by `veafQraManager` (FIX-CAMPAIGN-MISSION-1-FINDINGS ticket 04). `"air"` on request.
QRA_DEFAULT_START = "runway"


def create_qra(
    folder_path: Path,
    *,
    name: str,
    coalition: str,
    trigger_zone: str,
    position: dict[str, float],
    radius: float,
    groups: list[dict[str, Any]],
    country_id: int,
    country_name: str,
    category: str = "plane",
    enemy_coalitions: list[str] | None = None,
    qra: dict[str, Any] | None = None,
) -> dict[str, Any]:
    """Create a complete VEAF QRA in a mission folder, in one pass, both worlds.

    Unlike a combat zone: QRA groups are referenced **by exact name** (not zone-prefixed),
    coalition **matters**, and interceptors are **Late Activation** (VEAF scrambles them). On the
    `.miz` side (`src/mission/`): the protected-airspace trigger zone + the Late-Activation
    interceptor group(s) on `coalition`. On `mission.yaml`: a `modules.QRA.definitions[]` entry
    (appended) referencing the group names verbatim.

    Args:
        folder_path: The mission folder.
        name: The QRA's identifier (radio prefix).
        coalition: The defending coalition (`"blue"`/`"red"`); the groups are placed on it and the
            YAML definition uses its upper-case form.
        trigger_zone: The protected-airspace trigger-zone name (created).
        position: The zone centre.
        radius: The zone radius, in metres.
        groups: `[{"name", "units", "start"?, "airfield"?, "position"?, "altitude_ft"?, "speed_kt"?,
            "pylons"?, "payload"?, "loadout_from"?}, ...]` — the interceptor group(s), one aircraft type
            each, fuelled. `start` is `"runway"` by default, from `airfield` or the coalition's airfield
            nearest the zone; `"air"` puts it at `position` and `altitude_ft`. `pylons` sets the loadout; `payload` takes a DCS loadout by
            name (`list_payloads`); `loadout_from` copies it from a group of the mission or of the
            spawnable/dynamic-slot catalogues (a `veafSpawn-*` template). One of them at most.
        country_id: DCS numeric country id for the interceptors.
        country_name: DCS country name for the interceptors.
        category: Kept for compatibility and ignored: the category comes from the aircraft type.
        enemy_coalitions: Optional coalitions whose entry scrambles the QRA (upper-cased); the other side when
            omitted.
        qra: Optional extra `definitions[]` keys (e.g. `delay_before_activating`).

    Returns:
        `{"qra", "trigger_zone", "zone_id", "groups": [...], "warnings": [...]}`.

    Raises:
        FileNotFoundError: when the folder has no mission / `mission.yaml`.
        ValueError: when the mission has no readable content.
    """
    mission = load_folder_mission(folder_path)
    content = mission.mission_content
    if content is None:
        raise ValueError(f"Mission folder has no readable mission: {folder_path}")

    zone_id = insert_trigger_zone(content, name=trigger_zone, position=position, radius=radius)

    group_names: list[str] = []
    warnings: list[dict[str, Any]] = []
    home = _home_airfield(mission, coalition, position)
    for spec in groups:
        group_name = spec["name"]
        unit_type, count = _single_type(spec["units"])
        pylons = resolve_flight_loadout(folder_path, content, spec, unit_type)

        def insert(start: str, airfield: str | None, spec: dict[str, Any] = spec) -> list[str]:
            _, inserted = insert_air_group_into_content(
                content,
                coalition=coalition.lower(),
                country_id=country_id,
                country_name=country_name,
                name=spec["name"],
                unit_type=unit_type,
                count=count,
                position=spec.get("position", position),
                altitude_ft=spec.get("altitude_ft", 15000.0),
                speed_kt=spec.get("speed_kt", 350.0),
                task=spec.get("task", "Intercept"),
                late_activation=True,
                pylons=pylons,
                start=start,
                airfield=airfield,
                # no task on its point, whatever its task: the build defends the zone with a group
                # whose route carries nothing (FIX-OPEN-TRAINING-MARIANAS-FINDINGS ticket 01)
                engage_air=False,
            )
            return inserted

        # From the runway unless asked otherwise (David, 2026-10-08, FIX-CAMPAIGN-MISSION-1-FINDINGS
        # ticket 04): the default falls back to the air, saying why; a start or an airfield asked for is refused.
        start = spec.get("start", QRA_DEFAULT_START)
        airfield = spec.get("airfield") or home
        try:
            if start == "runway" and not airfield:
                raise ValueError(f"no airfield held by {coalition} on this theatre to take off from")
            air_warnings = insert(start, airfield if start == "runway" else None)
        except ValueError as error:
            # a start or an airfield named is asked for: refused rather than quietly put in the air
            if "start" in spec or "airfield" in spec:
                raise
            air_warnings = insert("air", None)
            air_warnings.append(f"air start, not the runway: {error}")
        group_names.append(group_name)
        warnings += validate_group_name(group_name)["warnings"]
        warnings += [{"group": group_name, "warning": w} for w in air_warnings]

    save_folder_mission(mission, folder_path)

    definition: dict[str, Any] = {
        "name": name,
        "coalition": coalition.upper(),
        "trigger_zone": trigger_zone,
        # Sized by the Opposition menu when the Mission Maker raises it (FIX-MARTEAU-PLAY-FINDINGS 02).
        "scale_with_opposition": True,
    }
    # Beside scramble levels, simple_groups never deploy: the caller's levels say who scrambles
    # (FIX-OPEN-TRAINING-SYRIA-FINDINGS ticket 03).
    if not (qra or {}).get("groups_by_enemy_count"):
        definition["simple_groups"] = group_names
    if enemy_coalitions:
        definition["enemy_coalitions"] = [c.upper() for c in enemy_coalitions]
    if qra:
        definition.update(qra)
        # written anyway, as asked, but said: a key the build does not read does nothing
        warnings += [
            {"key": key, "warning": f"'{key}' is not a QRA key the build reads, so it does nothing"}
            for key in qra
            if key not in QRA_DEFINITION_KEYS
        ]
    _append_qra_definition(mission_yaml_path(folder_path), definition)

    return {
        "qra": name,
        "trigger_zone": trigger_zone,
        "zone_id": zone_id,
        "groups": group_names,
        "warnings": warnings,
    }


def _append_qra_definition(yaml_path: Path, definition: dict[str, Any]) -> None:
    """Append a `definitions[]` entry to `modules.QRA` in `mission.yaml`, preserving comments.

    Adds the root `opposition: {level: 0}` block when the mission has none: without it the Opposition
    radio menu does not exist, and a QRA's `scale_with_opposition` has no level to follow. Level 0
    sizes nothing, so the mission starts as built.
    """
    data: Any = load_yaml(yaml_path)
    if data.get("opposition") is None:
        data["opposition"] = {"level": 0}
    modules: Any = data.get("modules") if hasattr(data, "get") else None
    if not hasattr(modules, "get"):
        modules = {}
        data["modules"] = modules
    qra: Any = modules.get("QRA")
    if not hasattr(qra, "get"):
        qra = {"enabled": True, "definitions": []}
        modules["QRA"] = qra
    qra["enabled"] = True
    definitions: Any = qra.get("definitions")
    if not isinstance(definitions, list):
        definitions = []
        qra["definitions"] = definitions
    append_to_sequence(definitions, definition)
    save_yaml(yaml_path, data)


def create_cap_mission(
    folder_path: Path,
    *,
    mission_name: str,
    units: list[dict[str, Any]],
    coalition: str,
    country_id: int,
    country_name: str,
    position: dict[str, float],
    category: str = "plane",
    cap: dict[str, Any] | None = None,
    route: list[dict[str, float]] | None = None,
    altitude_ft: float = 20000.0,
    speed_kt: float = 350.0,
    pylons: dict[Any, Any] | None = None,
    loadout_from: str | None = None,
    payload: str | None = None,
    menu_name: str | None = None,
    briefing: str | None = None,
) -> dict[str, Any]:
    """Create an on-demand CAP mission in a mission folder, in one pass, both worlds.

    On the `.miz` side: a **Late-Activation** template group named `OnDemand-<mission_name>` (the
    name the runtime activates on demand). On `mission.yaml`: a `cap_missions[]` entry with
    `group_name: <mission_name>` — the build resolves it to the `OnDemand-`-prefixed group (see
    `group_validation`'s `ONDEMAND_CAP_PREFIX`).

    Args:
        folder_path: The mission folder.
        mission_name: The CAP mission name (the YAML `group_name`, un-prefixed).
        units: The template group's units (`[{"type","count"}, ...]`), one aircraft type.
        coalition: The coalition the template is placed on (`"blue"`/`"red"`).
        country_id: DCS numeric country id.
        country_name: DCS country name.
        position: The template group's anchor position, where it starts airborne.
        category: Kept for compatibility and ignored: the category comes from the aircraft type.
        cap: Optional extra `cap_missions[]` keys.
        route: Further points `{"x", "y", "altitude_ft"?}`; with one, the template flies a
            race-track between `position` and it — without, it orbits nowhere.
        altitude_ft: Altitude in feet.
        speed_kt: Speed in knots.
        pylons: The loadout, `{station: {"CLSID": ...}}`.
        loadout_from: A group to copy the loadout from (in the mission or the aircraft catalogues).
        payload: A DCS loadout by the name the Mission Editor lists (`list_payloads`). One of
            `pylons`, `payload` and `loadout_from` at most.
        menu_name: The name the F10 menu shows; the mission name when omitted (an empty one made a
            blank entry whose "Infos" failed, FEAT-OBJECTIVE-MISSION-V2 05).
        briefing: What the F10 "Infos" says.

    Returns:
        `{"cap_mission", "group": <OnDemand- name>, "warnings": [...]}`.

    Raises:
        FileNotFoundError: when the folder has no mission / `mission.yaml`.
        ValueError: when the mission has no readable content.
    """
    mission = load_folder_mission(folder_path)
    content = mission.mission_content
    if content is None:
        raise ValueError(f"Mission folder has no readable mission: {folder_path}")

    group_name = f"OnDemand-{mission_name}"
    unit_type, count = _single_type(units)
    _, air_warnings = insert_air_group_into_content(
        content,
        coalition=coalition.lower(),
        country_id=country_id,
        country_name=country_name,
        name=group_name,
        unit_type=unit_type,
        count=count,
        position=position,
        altitude_ft=altitude_ft,
        speed_kt=speed_kt,
        task="CAP",
        late_activation=True,
        pylons=resolve_flight_loadout(
            folder_path, content, {"pylons": pylons, "payload": payload, "loadout_from": loadout_from}, unit_type
        ),
        route=route,
    )
    save_folder_mission(mission, folder_path)

    entry: dict[str, Any] = {"group_name": mission_name, "menu_name": menu_name or mission_name}
    if briefing:
        entry["briefing"] = briefing
    if cap:
        entry.update(cap)
        # written anyway, as asked, but said: a key the build does not read does nothing
        air_warnings = [
            *air_warnings,
            *(
                f"cap '{key}' is not a cap_missions key the build reads, so it does nothing"
                for key in cap
                if key not in CAP_MISSION_KEYS
            ),
        ]
    _append_cap_mission(mission_yaml_path(folder_path), entry)

    return {"cap_mission": mission_name, "group": group_name, "warnings": air_warnings}


def _home_airfield(mission: Any, coalition: str, position: dict[str, float]) -> str | None:
    """The airfield a QRA rolls from when none is named: its coalition's nearest to the zone's centre.

    Args:
        mission: The mission, read from its folder: its theatre and the airfields' owners.
        coalition: The QRA's coalition.
        position: The zone's centre.

    Returns:
        The airfield's name, or ``None`` when the coalition holds none on a theatre the tools know.
    """
    content = mission.mission_content or {}
    theatre = str(content.get("theatre") or "")
    airports = (mission.warehouses_content or {}).get("airports") or {}
    nearest: tuple[float, str] | None = None
    for airfield in airfields_for_theatre(theatre):
        entry = airports.get(airfield["id"]) if isinstance(airports, dict) else None
        if not isinstance(entry, dict) or str(entry.get("coalition", "")).upper() != coalition.upper():
            continue
        x, y = latlon_to_xy(theatre, airfield["lat"], airfield["lon"])
        distance = (x - position["x"]) ** 2 + (y - position["y"]) ** 2
        if nearest is None or distance < nearest[0]:
            nearest = (distance, airfield["name"])
    return nearest[1] if nearest else None


def _append_cap_mission(yaml_path: Path, entry: dict[str, Any]) -> None:
    """Append an entry to the top-level `cap_missions:` list in `mission.yaml`, preserving comments."""
    data: Any = load_yaml(yaml_path)
    if not hasattr(data, "get"):
        raise ValueError(f"Mission config is not a mapping: {yaml_path}")
    caps: Any = data.get("cap_missions")
    if not isinstance(caps, list):
        caps = []
        data["cap_missions"] = caps
    append_to_sequence(caps, entry)
    save_yaml(yaml_path, data)


def _single_type(units: list[dict[str, Any]]) -> tuple[str, int]:
    """Return the one aircraft type of a flight and its size.

    Args:
        units: `[{"type", "count"?}, ...]`.

    Returns:
        `(unit_type, count)`.

    Raises:
        ValueError: If the flight mixes types, or has no aircraft.
    """
    types = {spec["type"] for spec in units}
    if len(types) != 1:
        raise ValueError(f"an air group takes one aircraft type, got {sorted(types) or 'none'}")
    count = sum(int(spec.get("count", 1)) for spec in units)
    if count < 1:
        raise ValueError("an air group needs at least one aircraft")
    return types.pop(), count
