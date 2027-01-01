"""Pre-build mission-folder validation (the ``veaf-tools validate`` command).

Aggregates design-time checks over a VEAF mission folder **without building**, turning
late DCS-side failures into clear errors/warnings up front. Unlike the build (which
aborts on the first problem), every check is collected into a :class:`ValidationIssue`
list, so a single run reports everything.

Checks:
  1. ``mission.yaml`` YAML syntax                                  (error)
  2. ``modules:`` semantics — unknown key, wrong type, removed section (error / warning)
  3. ``custom_scripts`` declared files exist on disk              (error)
  3b. ``config_override`` keys exist lexically in the injected corpus (error)
  4. Mission-Editor reference checks (:func:`validate_mission_content`): declared groups,
     trigger zones, SANCTUARY units, QRA airfields, COMBATZONE operation sub-zones (error,
     except an AIRWAVES trigger zone with a center/radius fallback → warning)
  5. presets / waypoints configured but no aircraft to apply them to (warning)
  6. ``TUM: true`` requires BLUFOR/REDFOR territory zones          (warning)
  7. a static with no ``shape_name`` while its type has one        (warning)
  8. a ``ctld-config.yaml`` ``extractableGroups`` / ``logisticUnits`` name the mission lacks (warning)
  9. a QRA / AIRWAVES ``CAP`` or ``Intercept`` group whose written route the runtime replaces (warning)
  10. a QRA definition with both ``simple_groups`` and ``groups_by_enemy_count`` (warning)
  10b. a ``cap_missions[]`` key the generator does not read           (warning)
  11. an ``opposition:`` block the build would refuse                (error)
  12. a ``mission.ground_control`` block the build would refuse      (error)
  13. a ``mission.forced_options`` block the build would refuse      (error)
  13b. a ``mission.probe_refueling_adapter`` that is not a boolean   (error)
  13. a ``ctld-config.yaml`` written against another CTLD catalogue (warning)
  14. a ``channel_lists`` channel the presets injector drops for lacking its band (warning)
  15. an ``ASSETS`` list naming groups of both sides with entries lacking ``coalition`` (warning)
  16. ``veaf.Diagnostics`` left on                                 (warning)

Checks 4-9 read the unpacked source mission table (``src/mission/mission``); when it is
absent they are skipped (reported once as a warning).
"""

from __future__ import annotations

import re
from collections.abc import Iterable
from dataclasses import dataclass
from pathlib import Path

import yaml

from veaf_libs.config_override import find_unknown_segments, read_corpus
from veaf_libs.conversion_profile import incompatible_modules_enabled
from veaf_libs.dcs_countries import describe_country_id
from veaf_libs.i18n import t
from veaf_libs.lua_syntax import LuaSyntaxError, check_lua_syntax
from veaf_libs.mission_table import CATEGORIES, indexed
from veaf_libs.yaml_validator import check_yaml_syntax, collect_module_issues

ERROR = "error"
WARNING = "warning"

#: Trigger-zone name prefixes TheUniversalMission expects (one per coalition territory).
_TUM_ZONE_PREFIXES = ("BLUFOR", "REDFOR")
_GROUP_CATEGORIES = ("plane", "helicopter")


@dataclass(frozen=True)
class ValidationIssue:
    """A single validation finding: ``level`` is :data:`ERROR` or :data:`WARNING`."""

    level: str
    message: str


def validate_mission_folder(folder: Path) -> list[ValidationIssue]:
    """Run all pre-build checks over a mission folder and return the aggregated issues.

    Args:
        folder: The mission folder (the one that holds ``mission.yaml``).

    Returns:
        Every :class:`ValidationIssue` found, in check order. Empty means all clear.
    """
    issues: list[ValidationIssue] = []
    yaml_path = folder / "mission.yaml"
    if not yaml_path.is_file():
        return [ValidationIssue(ERROR, t("validate.no_mission_yaml", folder=folder))]

    # 1. YAML syntax — if it does not parse, no further check is meaningful.
    syntax_error = check_yaml_syntax(yaml_path)
    if syntax_error is not None:
        return [ValidationIssue(ERROR, syntax_error)]

    yaml_data: dict = yaml.safe_load(yaml_path.read_text(encoding="utf-8")) or {}

    # 2. modules: semantics
    errors, warnings = collect_module_issues(yaml_data)
    issues += [ValidationIssue(ERROR, m) for m in errors]
    issues += [ValidationIssue(WARNING, m) for m in warnings]

    # 2b. conversion-profile incompatibilities (e.g. CTLD on a Foothold mission)
    issues += [
        ValidationIssue(ERROR, t("validate.incompatible_module", module=m, profile=yaml_data.get("conversion_profile")))
        for m in incompatible_modules_enabled(yaml_data)
    ]

    # 2c. radio user-menu schema (FEAT-RADIO-YAML-MENUS): closed action vocabulary
    issues += _check_radio_menus(yaml_data)

    # 2d. QRA simple_groups written beside scramble levels never deploy
    issues += _check_qra_simple_groups_beside_levels(yaml_data)

    # 2d'. a cap_missions key the generator does not read
    issues += _check_cap_mission_keys(yaml_data)

    # 2d''. a custom shortcut whose name lacks the dash the player types
    issues += _check_shortcut_dashes(yaml_data)

    # 2d'''. the diagnostic log lines of a watched session, left on
    issues += _check_diagnostics_left_on(yaml_data)

    # 2e. the opposition level the build would refuse (FEAT-OPPOSITION-SCALES-WITH-PLAYERS)
    issues += _check_opposition(yaml_data)

    # 2f. the mission.ground_control block the build would refuse
    issues += _check_ground_control(yaml_data)

    # 2g. the mission.forced_options block the build would refuse
    issues += _check_forced_options(yaml_data)

    # 2h. the mission.probe_refueling_adapter switch the build would refuse (FEAT-PRA-DEFAULT)
    issues += _check_probe_refueling_adapter(yaml_data)

    # 3. custom_scripts files exist
    issues += _check_custom_scripts(folder, yaml_data)

    # 3b. config_override keys exist lexically in the injected Foothold corpus
    issues += _check_config_override(folder, yaml_data)

    # 3c. radio-menu `action: lua` references resolve to a defined maker function
    issues += _check_radio_lua_functions(folder, yaml_data)

    # 3d. ctld-config.yaml written against another CTLD catalogue than the vendored one
    issues += _check_ctld_catalogue(folder, yaml_data)

    # 3e. a channel_lists channel lacking its list's band, which the build drops
    issues += _check_dropped_preset_channels(folder, yaml_data)

    # 3f. a flight plan listing two waypoints with one cockpit name, which nobody can tell apart
    issues += _check_duplicate_waypoint_names(folder)

    # 4-6. checks that need the source mission table
    mission, mission_error = _read_source_mission(folder)
    if mission is None:
        if mission_error:
            issues.append(ValidationIssue(ERROR, t("validate.source_mission_unreadable", error=mission_error)))
        else:
            issues.append(ValidationIssue(WARNING, t("validate.no_source_mission")))
        return issues

    issues += _check_sequence_holes(mission)
    issues += validate_mission_content(yaml_data, mission)
    dynamic_slots = _offers_dynamic_slots(folder, yaml_data, mission)
    issues += _check_has_player_slot(mission, dynamic_slots=dynamic_slots)
    issues += _check_presets_waypoints(folder, yaml_data, mission, dynamic_slots=dynamic_slots)
    issues += _check_tum_zones(yaml_data, mission)
    issues += _check_static_shapes(mission)
    issues += _check_ctld_names(folder, yaml_data, mission)
    issues += _check_deployed_aircraft_routes(yaml_data, mission)
    issues += _check_awacs_without_eplrs(mission)
    issues += _check_assets_sides(yaml_data, mission)
    issues += _check_group_frequencies(mission)
    issues += _check_shortcut_eras(yaml_data, mission)
    issues += _check_command_countries(mission)
    issues += _check_training(folder, yaml_data, mission)
    return issues


def _check_training(folder: Path, yaml_data: dict, mission: dict) -> list[ValidationIssue]:
    """Every problem of the ``training:`` block, against the mission (FEAT-ROLE-TRAINING-VARIANTS).

    Args:
        folder: The mission folder.
        yaml_data: The parsed ``mission.yaml``.
        mission: The parsed source mission table.

    Returns:
        The block's errors, then the warnings its versions would give.
    """
    from mission_builder.training_variants import check_training, reference_sources

    errors, warnings = check_training(yaml_data, mission, reference_sources(folder, yaml_data, mission))
    return [ValidationIssue(ERROR, m) for m in errors] + [ValidationIssue(WARNING, m) for m in warnings]


def _check_cap_mission_keys(yaml_data: dict) -> list[ValidationIssue]:
    """Warn on each ``cap_missions[]`` key the generator does not read (FEAT-OBJECTIVE-MISSION-V2 06).

    ``friendly_name`` — the combat zones' word — was written for a CAP's menu name: nothing read it,
    and the F10 entry came out blank.

    Args:
        yaml_data: The parsed ``mission.yaml``.

    Returns:
        One warning per unknown key.
    """
    from veaf_libs.lua_config_generator import CAP_MISSION_KEYS

    caps = yaml_data.get("cap_missions")
    known = ", ".join(sorted(CAP_MISSION_KEYS))
    return [
        ValidationIssue(
            WARNING, t("validate.unknown_cap_mission_key", name=cap.get("group_name"), setting=key, known=known)
        )
        for cap in (caps if isinstance(caps, list) else [])
        if isinstance(cap, dict)
        for key in cap
        if key not in CAP_MISSION_KEYS
    ]


def _check_qra_simple_groups_beside_levels(yaml_data: dict) -> list[ValidationIssue]:
    """Warn on a QRA definition that has both ``simple_groups`` and ``groups_by_enemy_count``.

    At runtime ``simple_groups`` fill level 1 (``:addGroup``); a level-1 rule replaces them, and a
    lowest level above 1 sets the minimum intruder count below which nothing deploys, so level 1
    never fires. Either way they never deploy, while the YAML reads as if both lists applied
    (FIX-OPEN-TRAINING-SYRIA-FINDINGS ticket 03, measured in ``test_veafQraManager.lua``).

    Args:
        yaml_data: The parsed ``mission.yaml``.

    Returns:
        One warning per such definition.
    """
    qra = (yaml_data.get("modules") or {}).get("QRA")
    if not isinstance(qra, dict):
        return []
    issues: list[ValidationIssue] = []
    for definition in qra.get("definitions") or []:
        if not isinstance(definition, dict):
            continue
        levels = [g for g in definition.get("groups_by_enemy_count") or [] if isinstance(g, dict)]
        if definition.get("simple_groups") and levels:
            lowest = min(int(g.get("enemy_count", 1)) for g in levels)
            issues.append(
                ValidationIssue(
                    WARNING, t("validate.qra_simple_groups_beside_levels", name=definition.get("name"), lowest=lowest)
                )
            )
    return issues


def _check_shortcut_dashes(yaml_data: dict) -> list[ValidationIssue]:
    """Warn on a custom shortcut whose name does not start with ``-``: no marker ever triggers it.

    Args:
        yaml_data: The parsed ``mission.yaml``.

    Returns:
        One warning per such shortcut.
    """
    config = (yaml_data.get("modules") or {}).get("SHORTCUTS")
    if not isinstance(config, dict):
        return []
    names = [s.get("name") for s in config.get("shortcuts") or [] if isinstance(s, dict)]
    return [
        ValidationIssue(WARNING, t("validate.shortcut_without_dash", name=name))
        for name in names
        if isinstance(name, str) and not name.startswith("-")
    ]


def _check_opposition(yaml_data: dict) -> list[ValidationIssue]:
    """Report an ``opposition:`` block the build would refuse, with the build's own message.

    Args:
        yaml_data: The parsed ``mission.yaml``.

    Returns:
        One error when the block is wrong, none otherwise.
    """
    if yaml_data.get("opposition") is None:
        return []
    from veaf_libs.lua_config_generator import emit_opposition_block

    try:
        emit_opposition_block(yaml_data["opposition"])
    except ValueError as error:
        return [ValidationIssue(ERROR, str(error))]
    return []


def _check_ground_control(yaml_data: dict) -> list[ValidationIssue]:
    """Report a ``mission.ground_control`` block the build would refuse, with the build's own messages.

    Args:
        yaml_data: The parsed ``mission.yaml``.

    Returns:
        One error per fault (unknown role or side, a count that is not a natural number).
    """
    from mission_builder.ground_control import ground_control_errors

    mission_cfg = yaml_data.get("mission")
    if not isinstance(mission_cfg, dict) or mission_cfg.get("ground_control") is None:
        return []
    return [ValidationIssue(ERROR, m) for m in ground_control_errors(mission_cfg["ground_control"])]


def _check_forced_options(yaml_data: dict) -> list[ValidationIssue]:
    """Report a ``mission.forced_options`` block the build would refuse, with the build's own messages.

    Args:
        yaml_data: The parsed ``mission.yaml``.

    Returns:
        One error per fault (unknown option, role or layer, a value outside its list or range).
    """
    from mission_builder.forced_options import forced_options_errors

    mission_cfg = yaml_data.get("mission")
    if not isinstance(mission_cfg, dict) or mission_cfg.get("forced_options") is None:
        return []
    return [ValidationIssue(ERROR, m) for m in forced_options_errors(mission_cfg["forced_options"])]


def _check_probe_refueling_adapter(yaml_data: dict) -> list[ValidationIssue]:
    """Report a ``mission.probe_refueling_adapter`` the build would refuse, with the build's own message.

    Args:
        yaml_data: The parsed ``mission.yaml``.

    Returns:
        One error when the switch is not a boolean.
    """
    from veaf_libs.probe_refueling_adapter import probe_refueling_adapter_errors

    return [ValidationIssue(ERROR, m) for m in probe_refueling_adapter_errors(yaml_data)]


def _check_deployed_aircraft_routes(yaml_data: dict, mission: dict) -> list[ValidationIssue]:
    """Warn on a QRA or AIRWAVES ``CAP`` / ``Intercept`` group whose written route will be replaced.

    The runtime gives such a group the ``zone_defense`` role when its route engages no aircraft
    (FEAT-AIRCRAFT-ROLES). Kept out of :func:`validate_mission_content`, like :func:`_check_static_shapes`:
    the build reports it itself, outside its "missing mission.yaml references" summary.

    Args:
        yaml_data: The parsed ``mission.yaml``.
        mission: The parsed DCS mission table.

    Returns:
        One warning per group whose route the runtime replaces.
    """
    from mission_builder.aircraft_roles import ROUTE_REPLACED, find_deployed_aircraft_routes

    return [
        ValidationIssue(WARNING, t("builder.aircraft_route_replaced", group=group, section=section))
        for section, group, verdict in find_deployed_aircraft_routes(yaml_data, mission)
        if verdict == ROUTE_REPLACED
    ]


def _check_awacs_without_eplrs(mission: dict) -> list[ValidationIssue]:
    """Warn on each AWACS group whose first waypoint does not turn the datalink (EPLRS) on.

    Kept out of :func:`validate_mission_content`, like :func:`_check_deployed_aircraft_routes`: the build
    reports it itself (FEAT-AWACS-EPLRS-IN-EDITOR).

    Args:
        mission: The parsed DCS mission table.

    Returns:
        One warning per AWACS group without EPLRS on its first waypoint.
    """
    from mission_builder.awacs_eplrs import find_awacs_without_eplrs

    return [
        ValidationIssue(WARNING, t("builder.awacs_without_eplrs", group=group))
        for group in find_awacs_without_eplrs(mission)
    ]


def _check_diagnostics_left_on(yaml_data: dict) -> list[ValidationIssue]:
    """Warn when ``module_settings: veaf.Diagnostics`` is on, a setting meant for one watched session.

    Args:
        yaml_data: The parsed ``mission.yaml``.

    Returns:
        One warning, or nothing.
    """
    settings = yaml_data.get("module_settings")
    if not isinstance(settings, dict) or settings.get("veaf.Diagnostics") is not True:
        return []
    return [ValidationIssue(WARNING, t("validate.diagnostics_left_on"))]


def _group_sides(mission: dict) -> dict[str, str]:
    """Map each group name of the mission to its side (``blue``, ``red`` or ``neutrals``)."""
    sides: dict[str, str] = {}
    coalitions = mission.get("coalition")
    for side, coalition in (coalitions if isinstance(coalitions, dict) else {}).items():
        for country in indexed(coalition.get("country")) if isinstance(coalition, dict) else []:
            for category in CATEGORIES if isinstance(country, dict) else ():
                container = country.get(category)
                for group in indexed(container.get("group")) if isinstance(container, dict) else []:
                    if isinstance(group, dict) and group.get("name"):
                        sides[str(group["name"])] = str(side)
    return sides


def _check_assets_sides(yaml_data: dict, mission: dict) -> list[ValidationIssue]:
    """Warn on ``modules.ASSETS`` entries shown to both sides while the list serves both.

    An entry without ``coalition`` shows in both sides' menus: harmless while every asset belongs to one
    side, but a red tanker's frequency then shows to the blue pilots (FIX-OPEN-TRAINING-ALIGNMENT).

    Args:
        yaml_data: The parsed ``mission.yaml``.
        mission: The parsed source mission table.

    Returns:
        One warning naming the entries, or nothing.
    """
    modules = yaml_data.get("modules")
    section = modules.get("ASSETS") if isinstance(modules, dict) else None
    listed = section.get("assets") if isinstance(section, dict) else None
    assets = [a for a in listed if isinstance(a, dict) and a.get("name")] if isinstance(listed, list) else []
    sides = _group_sides(mission)

    unsided = [str(a["name"]) for a in assets if not a.get("coalition")]
    if not unsided or not {"blue", "red"} <= {sides.get(str(a["name"])) for a in assets}:
        return []
    return [ValidationIssue(WARNING, t("validate.assets_without_coalition", assets=", ".join(unsided)))]


def _ctld_turned_off(yaml_data: dict) -> bool:
    """Return whether ``mission.yaml`` turns CTLD off — only an explicit opt-out: CTLD also runs unnamed."""
    modules = yaml_data.get("modules") if isinstance(yaml_data, dict) else None
    ctld = modules.get("CTLD") if isinstance(modules, dict) else None
    return ctld is False or (isinstance(ctld, dict) and ctld.get("enabled") is False)


def _check_ctld_catalogue(folder: Path, yaml_data: dict) -> list[ValidationIssue]:
    """Warn when ``ctld-config.yaml`` was written against another CTLD catalogue than the vendored one.

    CTLD runs fine on its defaults, so these are warnings: the settings the mission lacks, those the
    catalogue dropped, and the keys the catalogue added inside a table the mission holds
    (FIX-OPEN-TRAINING-CAUCASUS-FINDINGS ticket 02). Without them the maker learned of a catalogue
    upgrade from a player, CTLD printing it on screen at mission start.

    Args:
        folder: The mission folder.
        yaml_data: The parsed ``mission.yaml``; a mission that turns CTLD off is not checked.

    Returns:
        Up to three warnings; nothing when the versions match or a file is missing.
    """
    from veaf_libs.ctld_config import (
        CTLD_CONFIG_FILENAME,
        find_catalogue_gap,
        read_default_config,
        read_engine_settings,
        read_list_since,
        vendored_ctld_lua,
    )

    config_path = folder / CTLD_CONFIG_FILENAME
    if _ctld_turned_off(yaml_data) or not config_path.is_file():
        return []
    engine = vendored_ctld_lua(folder)
    catalogue = read_default_config(engine) if engine is not None else None
    if catalogue is None:
        return []
    gap = find_catalogue_gap(
        config_path.read_text(encoding="utf-8"), catalogue, read_list_since(engine), read_engine_settings(engine)
    )
    if gap is None:
        return []
    versions = {"file": CTLD_CONFIG_FILENAME, "mission": gap.mission_version or "?", "catalogue": gap.catalogue_version}
    issues = [
        ValidationIssue(
            WARNING,
            t("validate.ctld_catalogue_missing", keys=", ".join(k for _, k in gap.missing) or "—", **versions),
        )
    ]
    if gap.removed:
        issues.append(
            ValidationIssue(WARNING, t("validate.ctld_catalogue_removed", keys=", ".join(gap.removed), **versions))
        )
    if gap.unused_features:
        issues.append(
            ValidationIssue(
                WARNING, t("validate.ctld_catalogue_unused", keys=", ".join(gap.unused_features), **versions)
            )
        )
    return issues


def _check_dropped_preset_channels(folder: Path, yaml_data: dict) -> list[ValidationIssue]:
    """Warn on each ``channel_lists`` channel that lacks its list's band: the build drops it.

    Same message as the build's (FIX-OPEN-TRAINING-CAUCASUS-FINDINGS ticket 05).

    Args:
        folder: The mission folder, holding ``src/presets.yaml`` when the mission has one.
        yaml_data: The parsed ``mission.yaml``; a mission that turns the presets step off is not checked.

    Returns:
        One warning per dropped channel; nothing when the file is absent or cannot be read (the build
        reports an unreadable presets file itself).
    """
    from presets_injector.presets_manager import PresetsManager

    presets_path = folder / "src" / "presets.yaml"
    if not _pipeline_enabled(yaml_data, "presets") or not presets_path.is_file():
        return []
    manager = PresetsManager()
    try:
        manager.read_yaml(presets_path)
    except Exception:  # noqa: BLE001 — the build owns the report of an unreadable file
        return []
    return [ValidationIssue(WARNING, message) for message in manager.dropped_channel_warnings()]


def _check_ctld_names(folder: Path, yaml_data: dict, mission: dict) -> list[ValidationIssue]:
    """Warn on an ``extractableGroups`` / ``logisticUnits`` name the mission does not hold.

    Missions scaffolded before FIX-IN-GAME-TEST-FINDINGS kept CTLD's sample lists (``extract1`` …
    ``extract25``, ``logistic1`` … ``logistic10``): on GermanyCW-v6 (2026-09-28) CTLD logged 35
    « not found » warnings at start, burying the ones that mattered.

    Args:
        folder: The mission folder, holding ``ctld-config.yaml`` when the mission has one.
        yaml_data: The parsed ``mission.yaml``; a mission that turns CTLD off is not checked.
        mission: The parsed DCS mission table.

    Returns:
        One warning per name absent from the mission; nothing when there is no CTLD configuration.
    """
    from veaf_libs.ctld_config import CTLD_CONFIG_FILENAME, VEAF_EMPTIED_LISTS

    if _ctld_turned_off(yaml_data):
        return []
    config_path = folder / CTLD_CONFIG_FILENAME
    if not config_path.is_file() or not isinstance(mission, dict):
        return []
    try:
        config = yaml.safe_load(config_path.read_text(encoding="utf-8"))
    except yaml.YAMLError:
        return []  # the build reports an unreadable CTLD configuration itself
    if not isinstance(config, dict):
        return []

    names: set[str] = set()
    coalitions = mission.get("coalition") or {}
    for coalition in coalitions.values() if isinstance(coalitions, dict) else []:
        for country in indexed(coalition.get("country")) if isinstance(coalition, dict) else []:
            for category in CATEGORIES:
                container = country.get(category) if isinstance(country, dict) else None
                for group in indexed(container.get("group")) if isinstance(container, dict) else []:
                    if not isinstance(group, dict):
                        continue
                    names.add(str(group.get("name")))
                    names.update(str(u.get("name")) for u in indexed(group.get("units")) if isinstance(u, dict))

    issues: list[ValidationIssue] = []
    for key in VEAF_EMPTIED_LISTS:
        for section_name in ("mm_facing", "advanced"):
            section = config.get(section_name)
            if not isinstance(section, dict) or key not in section:
                continue
            for name in section[key] if isinstance(section[key], list) else []:
                if str(name) not in names:
                    issues.append(
                        ValidationIssue(
                            WARNING,
                            t("validate.ctld_name_not_in_mission", name=name, setting=key, file=CTLD_CONFIG_FILENAME),
                        )
                    )
            break
    return issues


def validate_mission_content(yaml_data: dict, mission: dict) -> list[ValidationIssue]:
    """Validate every ``mission.yaml`` reference to a Mission-Editor object (FEAT-BUILD-VALIDATE-REFS).

    Covers declared groups (error), trigger zones (AIRWAVES optional → warning when a
    center/radius fallback is configured, else error; QRA / COMBATZONE → error), SANCTUARY
    ``polygon_units`` (error), QRA ``airport_link`` (error, skipped on an uncovered theatre),
    and COMBATZONE operation tasking-order sub-zones (error). Shared by the ``validate``
    command and the build (which runs it fail-at-end).

    Args:
        yaml_data: The parsed ``mission.yaml`` mapping.
        mission: The parsed DCS mission table (``triggers``, ``coalition``, ``theatre``…).

    Returns:
        Every :class:`ValidationIssue` found, in check order.
    """
    from mission_builder.group_validation import (
        find_combat_zone_groups_outside_their_circle,
        find_missing_declared_groups,
        find_missing_sanctuary_units,
        find_missing_trigger_zone_refs,
        find_undeclared_operation_subzones,
        find_unknown_airport_links,
    )

    theatre = mission.get("theatre") if isinstance(mission, dict) else None
    issues: list[ValidationIssue] = []

    for section, group in find_missing_declared_groups(yaml_data, mission):
        issues.append(ValidationIssue(ERROR, t("validate.missing_group", group=group, section=section)))

    for section, zone, level in find_missing_trigger_zone_refs(yaml_data, mission):
        key = "validate.missing_trigger_zone_optional" if level == WARNING else "validate.missing_trigger_zone"
        issues.append(ValidationIssue(level, t(key, zone=zone, section=section)))

    for section, unit, level in find_missing_sanctuary_units(yaml_data, mission):
        issues.append(ValidationIssue(level, t("validate.missing_unit", unit=unit, section=section)))

    for section, airfield, level in find_unknown_airport_links(yaml_data, theatre):
        issues.append(ValidationIssue(level, t("validate.unknown_airfield", airfield=airfield, section=section)))

    for section, subzone, level in find_undeclared_operation_subzones(yaml_data):
        issues.append(ValidationIssue(level, t("validate.undeclared_subzone", subzone=subzone, section=section)))

    for zone, group, level in find_combat_zone_groups_outside_their_circle(yaml_data, mission):
        issues.append(ValidationIssue(level, t("validate.combat_zone_group_outside_circle", group=group, zone=zone)))

    issues += _check_mission_is_playable(mission)
    issues += _check_waypoint_locks(mission)

    return issues


_SHORTCUT_ALIAS = re.compile(r"^\s*(-[\w]+)")


def _check_shortcut_eras(yaml_data: dict, mission: dict) -> list[ValidationIssue]:
    """Warn about a ``#command`` / ``#veafInterpreter`` shortcut whose equipment did not exist in a WW2 mission.

    ``-aaa``, ``-samLR``, ``-armor``… follow ``mission.era``; ``-sa6``, ``-ewr`` or ``-arty`` spawn the same modern
    equipment whatever it says, and a mission built for 1944 carried them without a word
    (FIX-OPEN-TRAINING-NORMANDY-FINDINGS ticket 05). Only a shortcut known to spawn post-WW2 equipment is reported:
    an unknown one is not claimed.

    Args:
        yaml_data: The parsed ``mission.yaml`` mapping (its ``mission.era`` wins over the detected one).
        mission: The parsed DCS mission table.

    Returns:
        One warning per unit or group carrying such a shortcut; nothing in a mission that is not WW2.
    """
    from mission_builder.era_detector import detect_era

    from veaf_libs import shortcut_eras
    from veaf_libs.group_footprint import _TAG_COMMAND, _TAG_INTERPRETER

    configured = (yaml_data.get("mission") or {}).get("era") if isinstance(yaml_data, dict) else None
    era = str(configured).upper() if configured else detect_era(mission)
    if era != "WW2":
        return []
    issues: list[ValidationIssue] = []
    for name in _iter_object_names(mission):
        commands = [m.group(1) for pattern in (_TAG_COMMAND, _TAG_INTERPRETER) for m in pattern.finditer(name)]
        for command in commands:
            alias = _SHORTCUT_ALIAS.match(command)
            if alias and shortcut_eras.era_of_alias(alias.group(1)) == shortcut_eras.POST_WW2:
                issues.append(
                    ValidationIssue(WARNING, t("validate.shortcut_wrong_era", name=name, alias=alias.group(1)))
                )
    return issues


_COMMAND_COUNTRY = re.compile(r"\bcountry\s+([A-Za-z0-9_ ]+?)\s*(?:,|$)")


def _check_command_countries(mission: dict) -> list[ValidationIssue]:
    """Warn about a ``#command`` or ``#veafInterpreter`` whose ``country`` is in no coalition of the mission.

    ``country germany`` is the natural spelling of a German battery, and in a mission whose red side holds
    ``Third Reich`` it names a country of no coalition: the spawn took the neutral side, no Skynet network matched
    it and a combat zone stopped on ``networkName nil`` (FIX-OPEN-TRAINING-NORMANDY-FINDINGS ticket 14). Nothing at
    build time said so. Only a mission that carries its ``coalitions`` table is judged.

    Args:
        mission: The parsed DCS mission table.

    Returns:
        One warning per carrier, naming the countries the coalitions hold.
    """
    from veaf_libs.dcs_countries import country_id_for_command_name, country_name_for_id
    from veaf_libs.group_footprint import _TAG_COMMAND, _TAG_INTERPRETER

    assigned = mission.get("coalitions") if isinstance(mission, dict) else None
    if not isinstance(assigned, dict) or not assigned:
        return []
    in_a_coalition = {
        country_id
        for countries in assigned.values()
        for country_id in map(_country_id, indexed(countries))
        if country_id is not None
    }
    if not in_a_coalition:
        return []
    issues: list[ValidationIssue] = []
    for name in _iter_object_names(mission):
        for pattern in (_TAG_COMMAND, _TAG_INTERPRETER):
            for command in (m.group(1) for m in pattern.finditer(name)):
                found = _COMMAND_COUNTRY.search(command)
                country_id = country_id_for_command_name(found.group(1)) if found else None
                if found and country_id is not None and country_id not in in_a_coalition:
                    held = ", ".join(
                        "".join(ch for ch in (country_name_for_id(i) or str(i)).lower() if ch.isalnum())
                        for i in sorted(in_a_coalition)
                    )
                    issues.append(
                        ValidationIssue(
                            WARNING,
                            t("validate.command_country_in_no_coalition", name=name, country=found.group(1), held=held),
                        )
                    )
    return issues


def _iter_object_names(mission: dict) -> Iterable[str]:
    """Yield the name of every group and every unit of the mission table, whatever its category."""
    coalitions = mission.get("coalition") or {}
    for coalition in coalitions.values() if isinstance(coalitions, dict) else []:
        if not isinstance(coalition, dict):
            continue
        for country in indexed(coalition.get("country")):
            if not isinstance(country, dict):
                continue
            for category in CATEGORIES:
                for group in indexed((country.get(category) or {}).get("group")):
                    if not isinstance(group, dict):
                        continue
                    if isinstance(group.get("name"), str):
                        yield group["name"]
                    for unit in indexed(group.get("units")):
                        if isinstance(unit, dict) and isinstance(unit.get("name"), str):
                            yield unit["name"]


def _check_group_frequencies(mission: dict) -> list[ValidationIssue]:
    """Warn about an aircraft group whose frequency its airframe cannot tune.

    The Mission Editor refuses to save such a group, and neither the build nor a test ever opens
    the file in the editor: a P-51D or a Fw 190 written with 251 MHz built cleanly and could not be
    saved (FIX-OPEN-TRAINING-NORMANDY-FINDINGS ticket 13). A warning, not an error: the build's
    preset step rewrites the frequency of a player group it gives a plan, so the source table is
    not always the last word.

    Args:
        mission: The parsed DCS mission table.

    Returns:
        One warning per group, naming the first unit type whose range excludes the frequency.
    """
    from presets_injector.radio_frequency_validator import get_human_radio

    issues: list[ValidationIssue] = []
    for group in _iter_groups(mission):
        frequency = group.get("frequency")
        if not isinstance(frequency, (int, float)):
            continue
        for unit in indexed(group.get("units")):
            human_radio = get_human_radio(str(unit.get("type"))) if isinstance(unit, dict) else None
            if human_radio is not None and not human_radio.contains(float(frequency)):
                issues.append(
                    ValidationIssue(
                        WARNING,
                        t(
                            "validate.group_frequency_untunable",
                            group=group.get("name", "?"),
                            unit_type=unit["type"],
                            frequency=frequency,
                            low=human_radio.min_mhz,
                            high=human_radio.max_mhz,
                            default=human_radio.default_mhz,
                        ),
                    )
                )
                break
    return issues


def _check_static_shapes(mission: dict) -> list[ValidationIssue]:
    """Warn on a static written without the `shape_name` the unit database holds for its type.

    DCS resolves many static types without it, not all: on GermanyCW-v6 (2026-09-28) a `.Command
    Center` and three `.Ammunition depot` placed by the MCP before it wrote the shape were refused at
    load, and the combat zones drew from what was left. The Mission Editor always writes it, so only
    a mission edited by a tool is concerned.

    Kept out of :func:`validate_mission_content`, like :func:`_check_has_player_slot`: the build
    prints that function's issues under a "missing mission.yaml references" header, and a static's
    shape is not one.

    Args:
        mission: The parsed DCS mission table.

    Returns:
        One warning per static unit missing its shape.
    """
    from veaf_libs.dcs_units_data import get_unit_shape_name

    if not isinstance(mission, dict):
        return []
    issues: list[ValidationIssue] = []
    coalitions = mission.get("coalition") or {}
    for coalition in coalitions.values() if isinstance(coalitions, dict) else []:
        if not isinstance(coalition, dict):
            continue
        for country in indexed(coalition.get("country")):
            container = country.get("static") if isinstance(country, dict) else None
            if not isinstance(container, dict):
                continue
            for group in indexed(container.get("group")):
                for unit in indexed(group.get("units")) if isinstance(group, dict) else []:
                    if not isinstance(unit, dict) or unit.get("shape_name"):
                        continue
                    shape = get_unit_shape_name(str(unit.get("type") or ""))
                    if shape is not None:
                        issues.append(
                            ValidationIssue(
                                WARNING,
                                t(
                                    "validate.static_without_shape",
                                    unit=unit.get("name"),
                                    type=unit.get("type"),
                                    shape=shape,
                                ),
                            )
                        )
    return issues


def _country_id(value: object) -> int | None:
    """Return a DCS country id as an int, or ``None`` when the value is not usable as one.

    The two tables being compared are written by different producers, so an id can arrive as an int,
    a float, or a string; comparing them raw would call 2 and "2" different countries.

    Args:
        value: A raw ``id`` field, or an entry of ``coalitions.<side>``.

    Returns:
        The id as an int, or ``None`` when it cannot be read as one.
    """
    if not isinstance(value, (int, float, str)):
        return None
    try:
        return int(value)
    except ValueError:
        return None


def _describe_ids(country_ids: Iterable[int]) -> str:
    """Render a set of country ids as a readable, sorted list such as ``[5 (France), 68 (USSR)]``.

    Args:
        country_ids: The ids to render.

    Returns:
        A bracketed, comma-separated list, each id followed by its country name when DCS knows one.
    """
    return "[" + ", ".join(describe_country_id(country_id) for country_id in sorted(country_ids)) + "]"


def _check_mission_is_playable(mission: dict) -> list[ValidationIssue]:
    """Report a mission DCS would refuse, or that no pilot can enter.

    Added after a mission built for the 2026-08-14 DCS session passed this validator and built
    cleanly, and DCS then opened CHANGING COALITIONS with every country unassigned: `coalitions` was
    empty while `coalition` held units. Two tables describe the same fact — which countries a side
    owns, and what those countries field — and populating only the second gives units in a side that
    does not exist.

    DCS's requirement is an inclusion, not merely a non-empty list: **every** country owning units
    under `coalition.<side>.country` must appear in `coalitions.<side>`. Checking only the empty case
    would stay silent on one country assigned out of three — the shape the defect fixed by PR #868
    would have taken had it been "fixed" by declaring a single country. A country owning nothing is
    never required: DCS does not care, and demanding it would light up good missions.

    Args:
        mission: The parsed DCS mission table.

    Returns:
        One error per side whose unit-owning countries are not all listed in ``coalitions``.
    """
    if not isinstance(mission, dict):
        return []
    issues: list[ValidationIssue] = []

    # Only judge a mission that actually carries the table. A real DCS mission always does — even
    # empty, which is the broken state — while a partial table written for a test omits it, and
    # reporting those would be noise about a mission nobody flies.
    if "coalitions" not in mission:
        return issues
    assigned = mission.get("coalitions") or {}
    for side, side_content in (mission.get("coalition") or {}).items():
        if not isinstance(side_content, dict):
            continue
        owners: set[int] = set()
        has_units = False
        for country in indexed(side_content.get("country")):
            if not isinstance(country, dict):
                continue
            if not any(indexed((country.get(category) or {}).get("group")) for category in CATEGORIES):
                continue
            has_units = True
            owner_id = _country_id(country.get("id"))
            if owner_id is not None:
                owners.add(owner_id)
        if not has_units:
            continue

        raw_listed = indexed(assigned.get(side) if isinstance(assigned, dict) else None)
        if not raw_listed:
            issues.append(ValidationIssue(ERROR, t("validate.side_without_country", side=side)))
            continue
        listed = {country_id for country_id in map(_country_id, raw_listed) if country_id is not None}
        missing = owners - listed
        if missing:
            issues.append(
                ValidationIssue(
                    ERROR,
                    t(
                        "validate.side_missing_countries",
                        side=side,
                        # Named, not merely numbered: the reader has no table to resolve a bare id
                        # against, and both lists have to be compared to decide what to change.
                        missing=_describe_ids(missing),
                        listed=_describe_ids(listed),
                    ),
                )
            )

    return issues


def _check_has_player_slot(mission: dict, *, dynamic_slots: bool = False) -> list[ValidationIssue]:
    """Warn when no pilot can enter the mission.

    Kept out of :func:`validate_mission_content` on purpose: the **build** runs that function too, and
    a template library or a server-side scenario legitimately has no slot — warning on every build of
    one would be noise. This belongs to the `validate` command, where a maker is asking the question.

    Args:
        mission: The parsed DCS mission table.
        dynamic_slots: Whether the build will open dynamic slots (:func:`_offers_dynamic_slots`) — a
            pilot enters those as surely as a `Client` unit.

    Returns:
        One warning, or nothing.
    """
    if not isinstance(mission, dict) or dynamic_slots or _aircraft_counts(mission)[1] > 0:
        return []
    return [ValidationIssue(WARNING, t("validate.no_player_slot"))]


def _check_radio_menus(yaml_data: dict) -> list[ValidationIssue]:
    """Validate ``modules.RADIO.user_menus`` against the closed action vocabulary.

    Walks the menu tree and, for every command leaf, checks that its ``action`` is a
    known verb (:data:`~veaf_libs.lua_config_generator.RADIO_MENU_ACTIONS`) and that the
    action's required target key(s) are present. Sub-menus (nodes carrying ``menu``) are
    recursed into. Unknown actions or missing targets are reported as errors so the
    mistake surfaces here rather than as a broken F10 menu (or a build crash).

    Args:
        yaml_data: The parsed ``mission.yaml`` mapping.

    Returns:
        Every :class:`ValidationIssue` found, in tree order.
    """
    from veaf_libs.lua_config_generator import RADIO_MENU_ACTIONS

    # Accept both `modules` and the legacy `lua_modules` key, mirroring
    # collect_radio_lua_functions so validation and build see the same config.
    modules = yaml_data.get("lua_modules") or yaml_data.get("modules")
    radio = modules.get("RADIO") if isinstance(modules, dict) else None
    user_menus = radio.get("user_menus") if isinstance(radio, dict) else None
    if not isinstance(user_menus, dict):
        return []

    issues: list[ValidationIssue] = []

    def _walk(nodes: object) -> None:
        if not isinstance(nodes, list):
            return
        for node in nodes:
            if not isinstance(node, dict):
                continue
            if "menu" in node:
                _walk(node.get("items"))
                continue
            label = node.get("command", "?")
            action = node.get("action")
            if action not in RADIO_MENU_ACTIONS:
                issues.append(
                    ValidationIssue(ERROR, t("validate.radio_menu_unknown_action", action=action, command=label))
                )
                continue
            for key in RADIO_MENU_ACTIONS[action]:
                if node.get(key) is None:
                    issues.append(
                        ValidationIssue(
                            ERROR, t("validate.radio_menu_missing_target", action=action, param=key, command=label)
                        )
                    )

    _walk(user_menus.get("tree"))
    return issues


def _check_radio_lua_functions(folder: Path, yaml_data: dict) -> list[ValidationIssue]:
    """Each radio-menu ``action: lua`` must reference a function defined in the mission scripts.

    Mirrors the build's abort (FEAT-RADIO-YAML-MENUS): a reference with no matching
    definition in the concatenated ``src/scripts`` corpus is an error, so the maker
    catches the typo (or forgotten definition) before the F10 menu breaks at runtime.

    Args:
        folder: The mission folder.
        yaml_data: The parsed ``mission.yaml`` mapping.

    Returns:
        One error per undefined referenced function.
    """
    from veaf_libs.lua_config_generator import collect_radio_lua_functions, find_undefined_lua_functions

    if not collect_radio_lua_functions(yaml_data):
        return []
    corpus = read_corpus(folder / "src" / "scripts")
    return [
        ValidationIssue(ERROR, t("validate.radio_lua_function_missing", function=fn))
        for fn in find_undefined_lua_functions(yaml_data, corpus)
    ]


def _check_custom_scripts(folder: Path, yaml_data: dict) -> list[ValidationIssue]:
    """Each ``custom_scripts.scripts[].path`` must exist on disk and be valid Lua 5.1."""
    cs = yaml_data.get("custom_scripts")
    if not isinstance(cs, dict):
        return []
    issues: list[ValidationIssue] = []
    for item in cs.get("scripts") or []:
        path = item.get("path") if isinstance(item, dict) else item
        if not path:
            continue
        script = folder / str(path)
        if not script.is_file():
            issues.append(ValidationIssue(ERROR, t("validate.custom_script_missing", path=path)))
            continue
        # A file that does not parse ships and silently fails to load in DCS (#1303).
        try:
            check_lua_syntax(script.read_text(encoding="utf-8", errors="replace"))
        except LuaSyntaxError as exc:
            issues.append(
                ValidationIssue(
                    ERROR, t("validate.custom_script_not_valid_lua", path=path, line=exc.line, reason=exc.reason)
                )
            )
    return issues


def _check_config_override(folder: Path, yaml_data: dict) -> list[ValidationIssue]:
    """Validate ``config_override``: its ``target`` resolves, and its key segments exist.

    Two distinct failures, both silent until now:

    - **target**: the build anchors the override right after the script named by ``target``
      and, when that name is absent, appends it **last** — after the setup script has read
      the globals, so the override loads but has no effect. An unresolvable target is
      therefore an error, not a cosmetic mismatch.
    - **values**: each dotted-path segment is validated lexically (whole-word identifier
      search) against the concatenated ``src/scripts/*.lua`` sources; a segment found
      nowhere is a typo or an upstream rename. See ADR 0008.
    """
    co = yaml_data.get("config_override")
    if not isinstance(co, dict):
        return []
    values = co.get("values")
    if not isinstance(values, dict) or not values:
        return []
    scripts_dir = folder / "src" / "scripts"
    issues = _check_config_override_target(scripts_dir, co.get("target"))
    corpus = read_corpus(scripts_dir)
    for key in values:
        for segment in find_unknown_segments({key: values[key]}, corpus):
            issues.append(
                ValidationIssue(ERROR, t("validate.config_override_unknown_segment", segment=segment, override_key=key))
            )
    return issues


def _check_config_override_target(scripts_dir: Path, target: object) -> list[ValidationIssue]:
    """The ``config_override.target`` must name a script present in *scripts_dir*.

    Matched on basename, like the build's own positioning. Absent target → no check (the
    override then simply loads in collection order, which is a deliberate choice).
    """
    if not target:
        return []
    name = Path(str(target)).name
    if (scripts_dir / name).is_file():
        return []
    return [ValidationIssue(ERROR, t("validate.config_override_target_missing", target=name))]


def _read_source_mission(folder: Path) -> tuple[dict | None, str | None]:
    """Parse the unpacked source mission table (``src/mission/mission``).

    VMR-062: this used to answer ``None`` for both "the file is not there" and "the file is there
    and will not parse", and the caller turned that into the *not found* warning — so a corrupt
    mission table disabled the reference checks while pointing the mission maker at a missing file.

    Args:
        folder: The mission folder to read from.

    Returns:
        ``(mission, error)``. ``mission`` is the parsed table, or ``None`` when it could not be
        read; ``error`` describes why when the file exists but is unusable, and is ``None`` when
        the file is simply absent.
    """
    mission_file = folder / "src" / "mission" / "mission"
    if not mission_file.is_file():
        return None, None
    try:
        import luadata  # type: ignore[import-untyped]

        content = luadata.unserialize(mission_file.read_text(encoding="utf-8"), keep_as_dict=["trig", "trigrules"])
    except Exception as exc:  # noqa: BLE001 - reported to the caller rather than silently skipped
        return None, str(exc) or exc.__class__.__name__
    if not isinstance(content, dict):
        return None, f"expected a table, got {type(content).__name__}"
    return content, None


def _aircraft_counts(mission: dict) -> tuple[int, int]:
    """Return ``(aircraft_group_count, player_unit_count)`` across all coalitions/countries."""
    groups = 0
    players = 0
    coalitions = mission.get("coalition") or {}
    if not isinstance(coalitions, dict):
        return (0, 0)
    for coalition in coalitions.values():
        if not isinstance(coalition, dict):
            continue
        for country in coalition.get("country") or []:
            if not isinstance(country, dict):
                continue
            for category in _GROUP_CATEGORIES:
                container = country.get(category)
                if not isinstance(container, dict):
                    continue
                for group in container.get("group") or []:
                    if not isinstance(group, dict):
                        continue
                    groups += 1
                    for unit in group.get("units") or []:
                        if isinstance(unit, dict) and str(unit.get("skill")) in ("Client", "Player"):
                            players += 1
    return (groups, players)


def _offers_dynamic_slots(folder: Path, yaml_data: dict, mission: dict) -> bool:
    """Whether the build will open at least one dynamic slot (FIX-SCRATCH-MISSION-FINDINGS ticket 20).

    Two things make one: a template to spawn from, and a base of a side that offers it. The templates
    are the mission's own ``dynSpawnTemplate`` groups, or the catalogue the build injects — on unless
    ``pipeline.dynamic_slot_templates`` is off, since an absent file means the shipped one. A base
    offers them when its warehouse already says ``dynamicSpawn = true``, or when ``warehouses.yaml``
    declares its side: the warehouses step then turns it on whatever the editor wrote.

    Args:
        folder: The mission folder.
        yaml_data: The parsed ``mission.yaml``.
        mission: The parsed source mission table.

    Returns:
        True when a pilot will find a dynamic slot to take.
    """
    has_templates = _pipeline_enabled(yaml_data, "dynamic_slot_templates") or any(
        group.get("dynSpawnTemplate") is True for group in _iter_groups(mission)
    )
    if not has_templates:
        return False
    sides_opened = _sides_the_warehouses_config_opens(folder, yaml_data)
    for entry in _source_warehouse_entries(folder):
        side = str(entry.get("coalition", "")).lower()
        if side in ("blue", "red") and (entry.get("dynamicSpawn") is True or side in sides_opened):
            return True
    return False


def dynamic_slot_sides(folder: Path, pipeline_cfg: dict) -> set[str] | None:
    """The sides with at least one base offering dynamic slots once the build has run.

    The same rule as :func:`_offers_dynamic_slots`: a base offers them when its warehouse says
    ``dynamicSpawn = true``, or when ``warehouses.yaml`` declares its side.

    Args:
        folder: The mission folder.
        pipeline_cfg: The ``pipeline:`` mapping, the build profile applied.

    Returns:
        ``{"blue"}``, ``{"red"}``, both or none; ``None`` when the source warehouses cannot be read,
        and nobody can tell.
    """
    entries = _source_warehouse_entries(folder)
    if not entries:
        return None
    opened = _sides_the_warehouses_config_opens(folder, {"pipeline": pipeline_cfg})
    sides = set()
    for entry in entries:
        side = str(entry.get("coalition", "")).lower()
        if side in ("blue", "red") and (entry.get("dynamicSpawn") is True or side in opened):
            sides.add(side)
    return sides


def _iter_groups(mission: dict) -> Iterable[dict]:
    """Yield every group dict of the mission table, whatever the table's shape."""
    coalitions = mission.get("coalition") or {}
    for coalition in coalitions.values() if isinstance(coalitions, dict) else []:
        if not isinstance(coalition, dict):
            continue
        for country in indexed(coalition.get("country")):
            if not isinstance(country, dict):
                continue
            for category in _GROUP_CATEGORIES:
                container = country.get(category)
                if isinstance(container, dict):
                    yield from (g for g in indexed(container.get("group")) if isinstance(g, dict))


def _sides_the_warehouses_config_opens(folder: Path, yaml_data: dict) -> set[str]:
    """The sides ``warehouses.yaml`` declares, i.e. whose bases the warehouses step opens.

    Args:
        folder: The mission folder.
        yaml_data: The parsed ``mission.yaml``.

    Returns:
        ``{"blue", "red"}`` or a subset; empty when the step is off or the file absent or unreadable.
    """
    if not _pipeline_enabled(yaml_data, "warehouses"):
        return set()
    path = folder / "src" / "warehouses.yaml"
    if not path.is_file():
        return set()
    try:
        config = yaml.safe_load(path.read_text(encoding="utf-8")) or {}
    except yaml.YAMLError:
        return set()
    if not isinstance(config, dict):
        return set()
    return {side for side in ("blue", "red") if isinstance(config.get(side), dict)}


def _source_warehouse_entries(folder: Path) -> list[dict]:
    """The airfield and ship/FARP entries of the source ``warehouses`` table; empty if unreadable."""
    path = folder / "src" / "mission" / "warehouses"
    if not path.is_file():
        return []
    try:
        import luadata  # type: ignore[import-untyped]

        text = path.read_text(encoding="utf-8")
        table = luadata.unserialize(text[text.index("{") :], encoding="utf-8")
    except Exception:  # noqa: BLE001 - a check that cannot read the file just does not count its slots
        return []
    if not isinstance(table, dict):
        return []
    entries: list[dict] = []
    for key in ("airports", "warehouses"):
        entries += [e for e in indexed(table.get(key)) if isinstance(e, dict)]
    return entries


def _pipeline_enabled(yaml_data: dict, step: str) -> bool:
    """Whether a pipeline step runs (enabled unless explicitly disabled — build's default)."""
    cfg = (yaml_data.get("pipeline") or {}).get(step)
    if cfg is False:
        return False
    if isinstance(cfg, dict) and cfg.get("enabled") is False:
        return False
    return True


def _check_presets_waypoints(
    folder: Path, yaml_data: dict, mission: dict, *, dynamic_slots: bool = False
) -> list[ValidationIssue]:
    """Warn when presets/waypoints are configured but the mission has no aircraft to apply them to.

    Coarse on purpose: the exact per-type/typePattern matching lives in the injectors. This
    catches the common failure (a config file present with no relevant aircraft); a fine-grained
    per-aircraft match would be a follow-up. The dynamic-slot templates are player aircraft too: the
    presets step fills them, and the waypoints injector gives them their route (FIX-DEMO-VIDEO-FINDINGS 11).
    """
    issues: list[ValidationIssue] = []
    groups, players = _aircraft_counts(mission)
    if (
        _pipeline_enabled(yaml_data, "presets")
        and (folder / "src" / "presets.yaml").is_file()
        and players == 0
        and not dynamic_slots
    ):
        issues.append(ValidationIssue(WARNING, t("validate.presets_no_aircraft")))
    if (
        _pipeline_enabled(yaml_data, "waypoints")
        and (folder / "src" / "waypoints.yaml").is_file()
        and groups == 0
        and not dynamic_slots
    ):
        issues.append(ValidationIssue(WARNING, t("validate.waypoints_no_aircraft")))
    return issues


def _check_duplicate_waypoint_names(folder: Path) -> list[ValidationIssue]:
    """Warn about a flight plan of ``src/waypoints.yaml`` listing two waypoints with one cockpit name.

    Both are injected, but the cockpit, the briefing and the F10 labels cannot tell them apart.

    Args:
        folder: The mission folder.

    Returns:
        One warning per duplicated name and plan; none when the file is absent or unreadable.
    """
    from waypoints_injector.waypoints_manager import duplicate_cockpit_names

    path = folder / "src" / "waypoints.yaml"
    if not path.is_file():
        return []
    try:
        data = yaml.safe_load(path.read_text(encoding="utf-8")) or {}
    except yaml.YAMLError:
        return []
    if not isinstance(data, dict):
        return []
    return [
        ValidationIssue(WARNING, t("waypoints.plan_duplicate_name", plan=plan, name=name, keys=", ".join(keys)))
        for plan, name, keys in duplicate_cockpit_names(data)
    ]


def _module_enabled(yaml_data: dict, key: str) -> bool:
    """Whether a ``modules:`` entry is enabled (bool shorthand, bare null, or ``enabled``)."""
    modules = yaml_data.get("modules")
    if not isinstance(modules, dict) or key not in modules:
        return False
    cfg = modules[key]
    if isinstance(cfg, dict):
        return cfg.get("enabled", True) is not False
    return cfg is not False


def _zone_names(mission: dict) -> list[str]:
    """Return the trigger-zone names defined in the mission."""
    zones = ((mission.get("triggers") or {}).get("zones")) or []
    names: list[str] = []
    for zone in zones if isinstance(zones, list) else zones.values() if isinstance(zones, dict) else []:
        if isinstance(zone, dict) and (name := zone.get("name")):
            names.append(str(name))
    return names


def _check_tum_zones(yaml_data: dict, mission: dict) -> list[ValidationIssue]:
    """``TUM: true`` requires a BLUFOR and a REDFOR territory trigger zone, else it aborts at start-up."""
    if not _module_enabled(yaml_data, "TUM"):
        return []
    names_upper = [n.upper() for n in _zone_names(mission)]
    missing = [side for side in _TUM_ZONE_PREFIXES if not any(n.startswith(side) for n in names_upper)]
    if missing:
        return [ValidationIssue(WARNING, t("validate.tum_zones_missing", sides=", ".join(missing)))]
    return []


def _iter_routed_groups(mission: dict):
    """Yield ``(group_name, points)`` for every group of the mission that has a route.

    Args:
        mission: The parsed mission table.

    Yields:
        The group's name and its list of route points, skipping anything shaped unexpectedly rather
        than raising — a validator that dies on odd data reports nothing at all about the rest.
    """
    coalitions = mission.get("coalition")
    if not isinstance(coalitions, dict):
        return
    for coalition in coalitions.values():
        if not isinstance(coalition, dict):
            continue
        for country in coalition.get("country") or []:
            if not isinstance(country, dict):
                continue
            for kind in ("plane", "helicopter", "vehicle", "ship"):
                block = country.get(kind)
                if not isinstance(block, dict):
                    continue
                for group in block.get("group") or []:
                    if not isinstance(group, dict):
                        continue
                    points = ((group.get("route") or {}).get("points")) or []
                    if isinstance(points, list) and points:
                        yield str(group.get("name", "?")), points


def _check_waypoint_locks(mission: dict) -> list[ValidationIssue]:
    """Report routes the DCS Mission Editor refuses to save.

    DCS rejects a mission whose route asks for two contradictory things, and it reports them naming the
    *route* rather than the flag. Two shapes:

    * a waypoint fixing its **speed** while the waypoints around it fix their **arrival time** —
      *"All waypoints (2-2) have locked speed and surrounded by waypoints 1 and 2 with locked time!"*;
    * a route where **no** waypoint has a locked time — *"Route has no waypoints with locked time!"*.

    Found on 2026-08-22 the only way it could be: `veaf-tools mission validate` reported "no defect" on
    `verify-mission-a` seconds before the editor refused to open it. `ETA_locked` appeared nowhere in
    this file. The bad data was a hand-copied waypoint rather than a tooling bug, and an enumerated
    sweep of both verification missions found exactly one offender — so the defect here is the
    **silence**: a mission that will not open costs a session, and the tool whose job is to say "this is
    sound" said it was.

    The second shape is the symmetric twin of `FIX-WAYPOINTS-ETA-LOCKED`, which taught the MCP to repair
    its own edits and left the validator blind to the same thing in data it did not write.

    Args:
        mission: The parsed source mission table.

    Returns:
        One warning per offending route. Warnings rather than errors: this is real data DCS has already
        accepted into a file, and refusing to build it would be a worse outcome than saying so.
    """
    issues: list[ValidationIssue] = []
    for name, points in _iter_routed_groups(mission):
        locked_time = [i for i, p in enumerate(points, 1) if isinstance(p, dict) and p.get("ETA_locked")]
        if not locked_time:
            issues.append(ValidationIssue(WARNING, t("validate.route_no_locked_time", group=name)))
            continue
        if len(locked_time) < 2:
            continue
        # A locked speed anywhere between two locked times is the contradiction DCS names.
        for index, point in enumerate(points, 1):
            if not isinstance(point, dict) or not point.get("speed_locked"):
                continue
            if any(i < index for i in locked_time) and any(i >= index for i in locked_time):
                issues.append(
                    ValidationIssue(
                        WARNING,
                        t("validate.route_contradictory_locks", group=name, waypoint=index),
                    )
                )
                break
    return issues


def _check_sequence_holes(mission: dict) -> list[ValidationIssue]:
    """Name every sequence table whose keys are not a contiguous ``1..N``.

    The build closes these holes on load, and it is right to — a holed container is what a hand edit
    or a third-party tool leaves behind, and eight readers used to die on it. But closing one *changes
    the file*, and on 2026-08-18 three holes surfaced at three unrelated subsystems with a message
    (``AttributeError: 'int' object has no attribute 'get'``) that named none of them. So they are
    reported here, by path, rather than repaired in silence.

    Args:
        mission: The parsed source mission table. Normalised in place — this is the validator's own
            copy, which it never writes back.

    Returns:
        One warning per holed table, empty for a well-formed mission.
    """
    from mission_tools.sequence_normalisation import normalise_mission_sequences

    return [
        ValidationIssue(
            WARNING,
            t(
                "validate.holed_sequence",
                path=hole.path,
                keys=", ".join(str(k) for k in hole.keys),
                count=len(hole.keys),
            ),
        )
        for hole in normalise_mission_sequences(mission)
    ]
