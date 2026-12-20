"""Generate ``veaf-config.lua`` from a parsed ``mission.yaml`` content dict.

This module is the authoritative source for the YAML-to-Lua config generation.

Sections handled
----------------
- ``mission:``          — identity (name, export_path, era)
- ``security:``         — SecurityDisabled, password hashes
- ``global_log_level:`` — veaf.ForcedLogLevel
- ``settings:``         — arbitrary veaf.config.XXX = value
- ``lua_modules:``      — per-module enable / logLevel / init params / data
                          (internal split of the unified ``modules:`` block)
- ``external_modules:`` — internal repr for Skynet-IADS / CTLD / CSAR, populated
                          from ``modules.SKYNET`` / ``modules.CTLD`` / ``modules.CSAR``
- ``qra:``              — internal repr for VeafQRA chains, populated from ``modules.QRA``
- ``cap_missions:``     — veafCombatMission.addCapMission() calls
- ``combat_missions:``  — veafCombatMission.AddMissionsWithSkillAndScale() calls
"""

from __future__ import annotations

import re
from collections.abc import Mapping, Sequence
from typing import TYPE_CHECKING, Literal

if TYPE_CHECKING:  # pragma: no cover - typing only
    # Imported for annotations only. At runtime this module pulls pydantic (through
    # `checklists`), and `mission_builder/__init__.py` imports this whole chain — so a plain
    # import here makes `from mission_builder.config_migrator import ConfigMigrator` cost
    # pydantic, which an outside harness using the migrator as a library should not have to
    # install (FIX-CONVERT-V5-SILENT-LOSSES ticket 05). `resolve_text` is imported where used.
    from veaf_libs.checklists import Checklist, ChecklistStep
from veaf_libs.i18n import current_language, t
from veaf_libs.logger import logger
from veaf_libs.lua_literals import (
    lua_comment_line,
    lua_data,
    lua_long_string,
    lua_quoted_string,
    lua_scalar,
    lua_sequence,
    lua_string,
)
from veaf_libs.lua_module_scanner import MANDATORY_MODULES, get_modules, yaml_module_entry
from veaf_libs.lua_syntax import check_lua_syntax

# ---------------------------------------------------------------------------
# Constants
# ---------------------------------------------------------------------------

#: Recommended module initialisation order.
#: INTERPRETER **must** remain last.
#:
#: This list, not ``veaf.registerModule``'s ``order`` argument, is what actually orders a mission's
#: initialisation today: the generated file calls each module in turn and never calls
#: ``veaf.initialize()``, so the Lua registry is inert. The two are kept in step by
#: ``test/python/veaf_libs/test_module_init_registry.py``; the table of what each mechanism does,
#: module by module, is in ``docs/agents/module-initialisation.md``.
#:
#: A module absent from this list is still initialised when the mission enables it — it lands in the
#: unordered bucket just before INTERPRETER (see ``ordered_ids`` below), which is where COMMANDS and
#: MISSIONDB currently end up despite registering at orders 15 and 5.
_MODULE_INIT_ORDER: list[str] = [
    "SECURITY",
    "RADIO",
    "SHORTCUTS",
    "NAMEDPOINTS",
    "SPAWN",
    "CARRIER",
    "CASMISSION",
    "TRANSPORTMISSION",
    "COMBATMISSION",
    "COMBATZONE",
    "QRA",
    "GRASS",
    "ASSETS",
    "AIRWAVES",
    "MOVE",
    "SUPPORT",  # after MOVE, whose moveTanker it uses; the campaign hands it its hooks later
    "SANCTUARY",
    "WEATHER",
    "REMOTE",
    "AIRBASES",
    "MARKERS",
    "MISSILEGUARDIAN",
    "ASSIST",
    "TIME",
    "UNITS",
    "CACHE",
    "EVENTS",
    "GROUNDAI",
    "CAMPAIGN",  # after EVENTS (loss callbacks) and the spawners its garrisons need
    "SKYNET",
    "SKYNET_MONITOR",
    "COMBATLOG",  # writes shots and kills; depends on nothing, last so a new position moves no other module
    "INTERPRETER",  # MUST be last
]

#: Per-module ``initialize()`` positional arguments.
#: Maps module ID → list of ``(yaml_key, python_default)`` tuples.
#:
#: A key whose default is ``None`` is **optional**: it is only passed when the mission declares
#: it, so a mission that never mentions it generates the exact same call as before the key
#: existed. That is how ``RADIO.create_menus`` stays additive.
_MODULE_INIT_PARAMS: dict[str, list[tuple[str, object]]] = {
    # `help_menus` off by default: every v5 missionConfig called `veafRadio.initialize(true)`, the help
    # entries skipped, and v6 kept that until the key was found inverted (security-audits#146).
    "RADIO": [("help_menus", False), ("create_menus", None)],
    "CARRIER": [("include_carrier_operations_radio", True), ("operations_scheduler", None)],
}

#: Init keys whose YAML meaning is the negation of the Lua parameter they feed.
#: ``create_menus: false`` → ``dontCreateMenus = true``, ``help_menus: true`` → ``skipHelpMenus = false``:
#: the YAML says what the mission-maker wants, the Lua says what the function takes.
_NEGATED_INIT_KEYS: frozenset[str] = frozenset({"create_menus", "help_menus"})

#: The key that keeps a module's script and configuration but leaves its ``initialize()`` to the mission's
#: own scripts (FEAT-BFR-V6-SUPPORT ticket 12). A mission layer that starts a module itself got it twice from
#: a ``modules:`` entry, and ``false`` is no way out for SKYNET and CTLD: it drops their script too.
INITIALIZED_BY_MISSION_KEY = "initialized_by_mission"


def _initialized_by_mission(cfg: object) -> bool:
    """Whether a module's configuration hands its ``initialize()`` call to the mission's own scripts.

    Args:
        cfg: The module's configuration, a dict or anything else.

    Returns:
        True when ``initialized_by_mission: true`` is set.
    """
    return isinstance(cfg, dict) and cfg.get(INITIALIZED_BY_MISSION_KEY) is True


def _emit_initialized_by_mission(lines: list[str], config_id: str) -> None:
    """Tell the runtime the mission initializes this module, so ``veaf.initialize()`` skips it too.

    Args:
        lines: The generated Lua, appended to.
        config_id: The module's ``veaf.config`` key (its ``Id``).
    """
    lines.append(f'veaf.setConfig("{config_id}", "initializedByMission", true)')
    lines.append(f"-- {config_id}: initialized by the mission's own scripts ({INITIALIZED_BY_MISSION_KEY})")


#: YAML keys that are NOT forwarded as ``veaf.setConfig()`` calls.
_SKIP_SETCONFIG_KEYS: frozenset[str] = frozenset(
    {
        "enable",
        "enabled",
        INITIALIZED_BY_MISSION_KEY,
        "logLevel",
        "init",
        "assets",
        "custom_points",
        "shortcuts",
        "sanctuary_zones",
        "combat_zone_settings",
        "combat_zones",
        "airwave_zones",
        "user_menus",
        "password_mm_hashes",
        # ASSIST: build-time choices, not runtime settings — the engine only ever sees
        # the checklists the build chose to emit, and infers the display mode from
        # whether they carry images.
        "checklists",
        "display",
        # CAMPAIGN: the build reads the data file and emits the table itself.
        "data_file",
    }
)

#: Module IDs that do NOT have a global ``initialize()`` function.
#: Their data (zones, etc.) is emitted directly without an ``initialize()`` call.
_NO_INIT_MODULES: frozenset[str] = frozenset({"AIRWAVES"})


def yaml_syntax_header() -> list[str]:
    """Return the localized YAML syntax quick-reference block.

    Returns:
        List of comment lines to prepend to generated mission.yaml files.
    """
    return [
        t("yaml.syntax.title"),
        t("yaml.syntax.indentation"),
        t("yaml.syntax.quotes"),
        f"#   name: Mon-Vol-01            # OK — {t('yaml.syntax.quotes_ok')}",
        f'#   name: "Vol: Aller-Retour"   # {t("yaml.syntax.quotes_required")}',
        t("yaml.syntax.quotes_escapes"),
        f'#   briefing: "Intercept bandits\\nRTB when done"  # {t("yaml.syntax.quotes_escapes_example")}',
        t("yaml.syntax.multiline"),
        "#   briefing: |",
        f"#     {t('yaml.syntax.multiline_example')}",
        t("yaml.syntax.lists"),
        "#   groups:",
        "#     - MIG-29_SOLO",
        "#     - MIG-21_SOLO",
        t("yaml.syntax.booleans"),
        t("yaml.syntax.empty_value"),
        t("yaml.syntax.separator"),
    ]


# ---------------------------------------------------------------------------
# Shared mission.yaml preamble sections
#
# Single source of truth for the invariant (tier-independent) sections of a
# generated mission.yaml. Used by both the rich generator
# (``generate_mission_yaml_template`` / ``generate-config``) and the
# data-driven ``prepare`` template (``mission_template.generate_mission_yaml``),
# so the two scaffolds stay in lockstep instead of drifting copy by copy.
# ---------------------------------------------------------------------------


def global_log_level_section() -> list[str]:
    """Return the commented ``global_log_level:`` section (localized comment + example)."""
    return [
        *_yaml_comment("generated.mission_yaml.section.global_log_level"),
        "#",
        "# global_log_level: debug",
    ]


def mission_identity_section(live_name: str | None = None) -> list[str]:
    """Return the ``mission:`` identity section.

    Args:
        live_name: When given, ``name`` is emitted uncommented so the file is a
            ready-to-build scaffold (used by ``prepare``). When ``None``, the whole
            block is commented (used by ``generate-config``). The optional-field
            hints below ``name`` are always commented.

    Returns:
        The section's comment + body lines (no trailing blank line).
    """
    lines = list(_yaml_comment("generated.mission_yaml.section.mission"))
    if live_name is None:
        lines += [
            "# mission:",
            "#   name: My-Mission              # shown in radio menus and log messages",
        ]
    else:
        lines += [
            "mission:",
            f'  name: "{live_name}"',
        ]
    lines += [
        "#   export_path: null             # null = default DCS Saved Games path",
        "#   era: MODERN                   # MODERN | COLD_WAR | WW2",
        f"#   language: fr                  # {t('generated.mission_yaml.field.language')}",
        "#   silence_atc_on_all_airbases: false  # mission-wide option: silence ATC at every airbase",
        "#   hide_names_from_spawned_groups: true  # default true: a spawned group is named",
        "#                               # `[r]-<invented name>#<id>` instead of carrying its zone and",
        "#                               # type, so a player cannot read a zone's contents off the F10",
        "#                               # map. Set false while building or debugging a mission.",
        "#   ground_control:               # slots of the roles that fly no aircraft, set at every build",
        "#     game_master: 5              # a number applies to both sides; {blue: 5, red: 0} sets them apart",
        "#     tactical_commander: 5",
        "#     jtac: 5",
        "#     observer: 5",
        "#     pilot_control_vehicles: true  # a pilot may drive ground vehicles",
        "#   forced_options:               # options enforced on every player, set at every build",
        "#     labels: none                # full | abbreviated | symbol_only | dot_neutral | none",
        "#     f10_view: fog_of_war        # all | fog_of_war | allies_only | map_only | my_aircraft",
        "#     external_views: false       # full list: doc MISSION_YAML_REFERENCE, forced_options",
        "#   probe_refueling_adapter: false  # default true: the build ticks the Probe Refuelling Adapter",
        "#                               # (DCS 2.9.34) on every A-10C II. false leaves each one as written.",
    ]
    return lines


def security_section() -> list[str]:
    """Return the commented ``security:`` section (localized comment + example)."""
    return [
        *_yaml_comment("generated.mission_yaml.section.security"),
        "# security:",
        "#   disabled: true                # true = no password required (default: false — security is active)",
        "#   password_hashes:              # SHA-1 of the SENIOR_PILOT password (also opens KNOWN_PILOT): "
        ".\\veaf-tools.exe mission password-hash",
        '#     - "<SHA-1 hash>"',
    ]


def pipeline_section() -> list[str]:
    """Return the commented build ``pipeline:`` section (localized comment + example)."""
    return [
        *_yaml_comment("generated.mission_yaml.section.pipeline"),
        "#",
        "# pipeline:",
        "#   presets: true                 # src/presets.yaml",
        "#   waypoints: true               # src/waypoints.yaml",
        "#   spawnable_aircrafts: true     # src/spawnables.yaml",
        "#   dynamic_slot_templates: true  # src/dynamic-slot-templates.yaml",
        "#   warehouses: true              # src/warehouses.yaml (Dynamic-Slot warehouses)",
        "#   spawn_data: true              # always on; src/spawn-groups.yaml extends the spawn DB",
        "#   weather: true                 # src/versions.yaml",
    ]


#: Cosmetic category groupings for YAML template and generated Lua output.
MODULE_CATEGORIES: dict[str, list[str]] = {
    "Infrastructure": ["UNITS", "TIME", "CACHE", "EVENTS", "MARKERS", "COMMANDS"],
    "Core": ["SECURITY", "RADIO", "GROUNDAI", "SHORTCUTS", "NAMEDPOINTS", "SPAWN"],
    "Features": [
        "ASSETS",
        "MOVE",
        "SUPPORT",
        "GRASS",
        "SANCTUARY",
        "WEATHER",
        "REMOTE",
        "AIRBASES",
        "MISSILEGUARDIAN",
        "ASSIST",
        "INTERPRETER",
    ],
    "Combat": [
        "CASMISSION",
        "TRANSPORTMISSION",
        "COMBATMISSION",
        "COMBATZONE",
        "QRA",
        "AIRWAVES",
        "CARRIER",
    ],
    "External": ["SKYNET", "SKYNET_MONITOR"],
}

#: Flat module→category reverse lookup (built once at module load time).
_MODULE_TO_CATEGORY: dict[str, str] = {mod_id: cat for cat, ids in MODULE_CATEGORIES.items() for mod_id in ids}

#: ``MANDATORY_MODULES`` and ``yaml_module_entry`` now live in ``lua_module_scanner`` and are
#: re-exported here: the config migrator needs only that helper, and importing it used to drag the
#: checklist model — and pydantic — behind it (FIX-CONVERT-V5-SILENT-LOSSES ticket 05).

#: Community scripts never announced to the runtime as disabled.
#:
#: The flag below tells VEAF to leave a library's global alone. MiST is listed because no VEAF
#: script reads that flag for it any more (DROP-MIST ticket 08) — emitting `enable=false` would say
#: nothing to nobody. It is also the honest answer here: this generator receives only the
#: mission.yaml, not the mission folder, so it cannot run the scan that decides whether MiST is
#: injected. Saying nothing beats saying something that may be wrong.
_NEVER_REPORTED_AS_DISABLED: frozenset[str] = frozenset({"mist"})


def _get_module_enabled(cfg: dict, default: bool = True) -> bool:
    """Read the enabled flag from a module config dict.

    Accepts both ``enabled`` (preferred) and the deprecated ``enable`` key.

    Args:
        cfg: Module configuration dict.
        default: Value returned when neither key is present.

    Returns:
        Boolean enabled state.
    """
    if "enabled" in cfg:
        return bool(cfg["enabled"])
    if "enable" in cfg:
        return bool(cfg["enable"])
    return default


def _normalize_module_cfg(value: object) -> dict:
    """Normalize a raw module config value to a dict.

    Handles the three valid forms in ``modules:`` / ``lua_modules:``:

    - ``None``  (bare ``MODULE:`` in YAML) → ``{}``  (mandatory: no config)
    - ``True`` / ``False`` scalar → ``{"enabled": <bool>}``
    - ``dict`` → returned as-is

    Args:
        value: Raw YAML value for the module key.

    Returns:
        Normalized dict suitable for further processing.
    """
    if value is None:
        return {}
    if isinstance(value, bool):
        return {"enabled": value}
    if isinstance(value, dict):
        return value
    return {}


#: Per module, the config key holding the list that module **is**: without entries it has nothing
#: to do at all, so a count of zero is worth seeing. Every key here is one the generator itself
#: reads in :func:`_emit_module_body`.
#:
#: Deliberately not here: `NAMEDPOINTS.custom_points` and `SHORTCUTS.shortcuts`. Those lists are
#: optional additions to a module that already works without them — `SHORTCUTS: true` ships the
#: built-in aliases, `NAMEDPOINTS: true` the theatre's own points — so reporting `(0)` for them
#: reads as a problem where there is none, and buries the counts that do mean something.
_MODULE_LIST_KEYS: dict[str, str] = {
    "AIRWAVES": "airwave_zones",
    "ASSETS": "assets",
    "SUPPORT": "assets",
    "COMBATZONE": "combat_zones",
    "QRA": "definitions",
    "SANCTUARY": "sanctuary_zones",
}


def summarize_active_modules(mission_yaml: dict) -> list[tuple[str, int | None]]:
    """The modules a build activates, with how many entries the list-shaped ones carry.

    What this answers is "did the build read what I wrote?" — the question a mission maker cannot
    answer today. ``Generated 'veaf-config.lua' from mission.yaml`` is the only line the build
    prints about its configuration, and it says nothing about the combat zone that was just added.
    ``validate`` does not close the gap either: it is silent on success by design, so *0 errors*
    means the YAML is coherent, not that COMBATZONE reached the mission.

    The count is the point. A ``combat_zones:`` key that resolved to an empty list is
    indistinguishable from a healthy build in today's output, so a declared-but-empty list reports
    ``0`` while a module that carries no list at all reports ``None``.

    Dependencies auto-enabled by :func:`_resolve_deps` are deliberately **not** folded in: this
    describes what the file asks for, and each auto-resolution already logs a warning of its own.
    Folding them in here would also mean running the resolution twice and duplicating those
    warnings.

    Args:
        mission_yaml: Parsed content of ``mission.yaml``, the same dict handed to
            :func:`generate_config_lua`.

    Returns:
        ``(module_id, entry_count_or_None)`` pairs, sorted by module id.
    """
    raw: dict = mission_yaml.get("lua_modules") or mission_yaml.get("modules") or {}
    summary: list[tuple[str, int | None]] = []
    for mod_id, raw_cfg in raw.items():
        cfg = _normalize_module_cfg(raw_cfg)
        if not _get_module_enabled(cfg, True):
            continue
        list_key = _MODULE_LIST_KEYS.get(mod_id)
        if list_key is None:
            summary.append((mod_id, None))
        else:
            entries = cfg.get(list_key) or []
            # The build normalises mission.yaml before this runs, and that moves the QRA definitions
            # into their own `qra` section: read there, or a mission with one definition reports
            # « QRA (0) » (FIX-SCRATCH-MISSION-FINDINGS ticket 09).
            if mod_id == "QRA" and not entries:
                entries = (mission_yaml.get("qra") or {}).get("definitions") or []
            summary.append((mod_id, len(entries) if isinstance(entries, list) else 0))
    # The build normalises mission.yaml before this runs, and that moves CTLD, CSAR and the other
    # community scripts out of `modules:` into `community_scripts`, lowercased: read there too, or the
    # line never names them although they are in the .miz (DOC-TUTORIAL-NEXT-STEPS).
    listed = {mod_id for mod_id, _ in summary}
    community = mission_yaml.get("community_scripts")
    if not isinstance(community, dict):  # the build already warns about a malformed section
        community = {}
    for script_id, raw_cfg in community.items():
        mod_id = str(script_id).upper()
        if mod_id not in listed and _get_module_enabled(_normalize_module_cfg(raw_cfg), True):
            summary.append((mod_id, None))
    return sorted(summary)


#: Dependency graph: module_id → list of module IDs it requires.
_MODULE_DEPS: dict[str, list[str]] = {
    # Core
    "COMMANDS": ["MARKERS"],
    "GROUNDAI": ["COMMANDS"],
    # A secured `+` command is checked whatever SECURITY says, and its refusal tells the pilot to type
    # `/secu elevate`, which only veafSecurity.initialize() registers (FIX-SECURITY-GROUP-LEVEL).
    "RADIO": ["SECURITY"],
    "SHORTCUTS": ["RADIO", "COMMANDS"],
    "NAMEDPOINTS": ["COMMANDS"],
    "SPAWN": ["UNITS"],
    # Features
    "ASSETS": ["RADIO", "SPAWN"],
    "SUPPORT": ["MOVE"],
    "MOVE": ["SPAWN", "COMMANDS"],
    "GRASS": ["SPAWN"],
    "INTERPRETER": ["RADIO", "COMMANDS"],
    # Combat
    "CASMISSION": ["SPAWN", "GROUNDAI"],
    "TRANSPORTMISSION": ["SPAWN"],
    "COMBATMISSION": ["SPAWN"],
    "COMBATZONE": ["SPAWN"],
    "QRA": ["SPAWN", "RADIO"],
    "AIRWAVES": ["SPAWN"],
    "CARRIER": ["RADIO"],
    # External
    "SKYNET_MONITOR": ["SKYNET"],
}


def resolve_module_dependencies(enabled_ids: set[str]) -> list[str]:
    """Return module IDs required (transitively) by *enabled_ids* but absent from it.

    Walks the :data:`_MODULE_DEPS` graph so that, for example, enabling
    ``CASMISSION`` pulls in ``GROUNDAI`` and ``SPAWN`` (and their own
    dependencies). Pure and side-effect free — unlike :func:`_resolve_deps`,
    it neither mutates input nor logs — so callers such as ``convert-v5`` can
    pre-resolve dependencies when generating ``mission.yaml``.

    Args:
        enabled_ids: The module IDs that are explicitly enabled.

    Returns:
        Sorted list of additional module IDs that must be enabled to satisfy
        every declared dependency. Never contains an ID already in
        *enabled_ids*.
    """
    enabled = set(enabled_ids)
    added: set[str] = set()
    queue: list[str] = list(enabled)
    while queue:
        mod_id = queue.pop()
        for dep in _MODULE_DEPS.get(mod_id, []):
            if dep not in enabled and dep not in added:
                added.add(dep)
                queue.append(dep)
    return sorted(added)


# ---------------------------------------------------------------------------
# Internal helpers
# ---------------------------------------------------------------------------


def _skynet_number(skynet_cfg: dict, key: str, unit: str, example: float) -> float | None:
    """Read one numeric ``modules.SKYNET`` setting, or ``None`` when it is absent or unusable.

    ``None`` for an absent key is deliberate and follows ``dynamic_spawn``: nothing is
    written, so ``veafSkynetIadsHelper.lua``'s own default stands and a
    ``module_settings:`` line setting the same variable is not silently undone.

    ``None`` for an *unusable* value rather than a raised exception is the point of this
    helper.  ``spotter_radio_range_km:`` written with the number forgotten is one of the
    commonest YAML slips, and ``float(None)`` ends the build on a ``TypeError`` traceback
    that names neither the file nor the key — the sort of build message
    ``FIX-WHAT-THE-MISSION-MAKER-CAN-ACT-ON`` exists to stop.  A warning naming the key,
    the value and the unit lets the author fix it; the mission still builds, with the
    shipped default.

    ``True`` is refused as well as text: YAML reads a bare ``yes`` as a boolean, and
    ``float(True)`` is ``1.0``, which would quietly give a 1 km radio range.

    Args:
        skynet_cfg: the ``modules.SKYNET`` mapping.
        key: the setting to read.
        unit: the unit to name in the warning, e.g. ``"km"``.
        example: a value to show the author, e.g. ``20``.

    Returns:
        The value as a float, or ``None`` when the key is absent or cannot be read as a number.
    """
    if key not in skynet_cfg:
        return None
    value = skynet_cfg[key]
    if isinstance(value, bool) or value is None:
        logger.warning(t("generator.skynet_setting_not_a_number", setting=key, value=value, unit=unit, example=example))
        return None
    try:
        return float(value)
    except (TypeError, ValueError):
        logger.warning(t("generator.skynet_setting_not_a_number", setting=key, value=value, unit=unit, example=example))
        return None


#: What ``modules.SKYNET.spotter_view`` accepts, and what each spelling means to the Lua.
#:
#: ``True`` and ``False`` are in here because they are what a mission maker actually gets when they
#: write the documented values.  ``mission.yaml`` is read with ``yaml.safe_load``, which is YAML 1.1,
#: and YAML 1.1 reads a bare ``on`` as ``True`` and a bare ``off`` as ``False``.  Measured 2026-09-21.
#: Rejecting them would refuse the very spelling the documentation teaches, so they are accepted and
#: mapped; the documentation quotes them anyway, because ``"on"`` survives a future move to YAML 1.2
#: and a bare ``on`` would then change meaning under the mission's feet.
_SPOTTER_VIEW_MODES: dict[object, str] = {
    "off": "off",
    False: "off",
    "on": "on",
    True: "on",
    "radio": "radio",
}


def _spotter_view_mode(skynet_cfg: dict) -> str | None:
    """Read ``modules.SKYNET.spotter_view``, or ``None`` when it is absent or unusable.

    ``None`` for an absent key follows the rule the whole SKYNET block obeys: nothing is
    written, so ``veafSkynetIadsHelper.lua``'s own default stands and a ``module_settings:``
    line setting the same variable is not silently undone.

    An unusable value warns and is ignored rather than ending the build, for the same
    reason the numeric settings do: the mission still builds, with the shipped default, and
    the author is told which key to fix.

    Args:
        skynet_cfg: the ``modules.SKYNET`` mapping.

    Returns:
        ``"off"``, ``"on"``, ``"radio"``, or ``None``.
    """
    if "spotter_view" not in skynet_cfg:
        return None
    value = skynet_cfg["spotter_view"]
    # Typed before the lookup, because in Python ``False == 0`` and ``True == 1`` hash alike, so a
    # bare ``spotter_view: 1`` would otherwise be quietly accepted as ``on``.
    if isinstance(value, bool):
        mode = _SPOTTER_VIEW_MODES.get(value)
    elif isinstance(value, str):
        mode = _SPOTTER_VIEW_MODES.get(value.strip().lower())
    else:
        mode = None
    if mode is None:
        logger.warning(t("generator.spotter_view_unknown", value=value, allowed="off, on, radio"))
    return mode


def _emit_mission_channels(mission_channels: Mapping[int, Mapping[str, object]]) -> list[str]:
    """Emit ``veafAirbases.MissionChannels``: the mission's own channel for each airfield it names.

    Guarded on ``veafAirbases``: a mission built against scripts that predate the table must still
    load its configuration (FEAT-AIRFIELD-FREQS-IN-ATIS).

    Args:
        mission_channels: Airdrome id -> ``{alias, title, freqs: {band: MHz}}``.

    Returns:
        The Lua lines, a blank line last.
    """
    lines = [
        "-- ── Airfield channels of the mission's radio plan (src/presets.yaml, `bases`) ──────",
        "if veafAirbases then",
        "    veafAirbases.MissionChannels = {",
    ]
    for airdrome_id, channel in sorted(mission_channels.items()):
        freqs = channel.get("freqs")
        fields = [f"alias = {_lua_key(channel['alias'])}", f"title = {_lua_key(channel['title'])}"]
        if isinstance(freqs, Mapping):
            fields += [f"{band} = {float(freqs[band])!r}" for band in ("uhf", "vhf", "fm") if band in freqs]
        lines.append(f"        [{int(airdrome_id)}] = {{ {', '.join(fields)} }},")
    lines += ["    }", "end", ""]
    return lines


def _emit_radio_presets(radio_presets: Sequence[Mapping[str, object]]) -> list[str]:
    """Emit ``veafRadioPresets.Plan``: the named channels of the mission's radio plan, and start the module.

    ``veafRadioPresets`` sends the list to DCSServerBot, which serves it to the website's live radio.
    Guarded on the module, so a mission built against scripts that predate it still loads its configuration.

    Args:
        radio_presets: ``{side, kind, name, title, freq, mod}`` per channel
            (``presets_injector.mission_radio_presets``).

    Returns:
        The Lua lines, a blank line last.
    """
    lines = [
        "-- ── Named radio channels of the mission's plan, for DCSServerBot (src/presets.yaml) ─────",
        "if veafRadioPresets then",
        "    veafRadioPresets.Plan = {",
    ]
    for channel in radio_presets:
        freq = channel["freq"]
        if isinstance(freq, bool) or not isinstance(freq, (int, float)):
            continue  # radio_presets() gives none such; a hand-made list must not break the file
        fields = [f"{key} = {_lua_key(channel[key])}" for key in ("side", "kind", "name", "title")]
        fields += [f"freq = {float(freq)!r}", f"mod = {_lua_key(channel['mod'])}"]
        lines.append(f"        {{ {', '.join(fields)} }},")
    lines += ["    }", "    veafRadioPresets.initialize()", "end", ""]
    return lines


def _whole_if_it_can_be(value: float) -> float | int:
    """Return *value* as an ``int`` when it is a whole number, unchanged otherwise.

    Purely for the generated file's readability: a converted distance is written
    ``20000`` rather than ``20000.0``, which is what somebody reading ``veaf-config.lua``
    to check their settings expects to see next to a number they wrote in kilometres.
    Lua treats the two identically.
    """
    return int(value) if float(value).is_integer() else value


def _to_lua_scalar(value: object, where: str | None = None) -> str:
    """Convert a Python value from ``mission.yaml`` to a Lua literal.

    Strings go through the shared quoting helper.  They used to be interpolated into
    ``"{value}"`` with no escaping at all, two dozen lines above a correct
    implementation in this same module — the sixteen call sites below meant any
    ``mission.yaml`` value carrying a quote or a newline generated broken Lua
    (SECREV-2, VMR-012).

    A list becomes a Lua table.  It used to fall through to ``str(value)`` and reach the
    generated file as a quoted Python repr, which is why ``csarPrefix`` — a table in
    ``CSAR.lua`` — could not be set from YAML at all (FIX-CSAR-YAML-SETTINGS).

    Args:
        value: Anything the YAML parser produced for a settings value.
        where: The Lua target being written, e.g. ``csar.csarPrefix``.  Only used to name
            it in a refusal; a caller with no useful name may leave it out.

    Returns:
        The Lua source for that value.

    Raises:
        ValueError: If *value* is a mapping, or nests one.  See :func:`lua_sequence`.
    """
    if isinstance(value, (list, tuple, dict)):
        try:
            return lua_sequence(value)
        except TypeError as exc:
            target = where or "this setting"
            raise ValueError(
                f"{target}: a YAML mapping cannot be written as a setting. "
                "Use a list for a plain table, or configure it from mission-script.lua "
                "with the Lua callback, which is what complex settings are for."
            ) from exc
    return lua_scalar(value)


def _lua_text(value: object) -> str:
    """Return *value* as a Lua string literal, whatever type the YAML gave it.

    Every mission-supplied string this module writes into generated Lua goes through
    here.  It used to be interpolated into ``"{value}"`` instead, and on 2026-09-01 a
    wave zone whose ``zone_center_coordinates`` were written the way DCS displays them —
    ``N42°00'00" E042°00'00"`` — closed the literal on the seconds symbol.  DCS refused
    the whole file, so *no* VEAF module initialised: no radio menu, no spawn, nothing,
    from a build that reported success.

    Args:
        value: Anything the YAML parser produced; rendered through ``str`` first, which
            preserves the previous behaviour for numbers written where text was expected.

    Returns:
        A single Lua string literal — quoted when the value is ordinary, a long string
        when it is not, so generated configuration stays readable.
    """
    return lua_string(str(value))


def _lua_key(value: object) -> str:
    """Return *value* as a short-string Lua literal, safe to sit next to a ``[``.

    Deliberately not :func:`_lua_text`: a long string in an index position produces
    ``t[[[value]]]``, which Lua reads as ``t`` called with the long string ``[value``
    followed by a stray ``]``.  A table key always gets the escaped ``"…"`` form.

    Args:
        value: The key, rendered through ``str``.

    Returns:
        A double-quoted, fully escaped Lua string literal.
    """
    return lua_quoted_string(str(value))


# Kept as module-private names because this file and its tests use them in some thirty
# places; the implementations now live in `veaf_libs.lua_literals`, the single helper the
# security review asked for so that a new emitter cannot quietly invent a fourth scheme.
_lua_long_string = lua_long_string
_emit_lua_string = lua_string


def _yaml_comment(key: str) -> list[str]:
    """Convert a catalog entry to a list of YAML ``# ...`` comment lines.

    Each line in the translated text becomes ``# <line>``.  Blank lines
    become a bare ``#``.
    """
    return [f"# {line}" if line.strip() else "#" for line in t(key).splitlines()]


def _build_id_to_var() -> dict[str, str]:
    """Return a mapping of module ID → Lua variable (table) name from the module list.

    Uses the scanner's ``var_name`` (read from the ``<table>.Id = "..."`` line), NOT
    the filename stem: a module's public table may differ from its file, e.g.
    ``veafSpawnCore.lua`` defines ``veafSpawn`` and ``veafQraCore.lua`` defines
    ``veafQraManager``. Using the filename would emit ``veafSpawnCore.initialize()``
    (a nil global) and the module would never initialize.
    """
    result: dict[str, str] = {}
    for mod in get_modules():
        result[mod["id"]] = mod["var_name"] or mod["filename"].removesuffix(".lua")
    return result


#: The settings of the SUPPORT module `mission.yaml` may give, and what each must be.
SUPPORT_SETTINGS: tuple[str, ...] = (
    "margin",
    "retreat_margin",
    "seconds",
    "advance_seconds",
    "min_advance",
    "leg",
    "sam_reach_floor",
    "awacs_standoff",
)


def _emit_support_settings(mod_cfg: dict, var_name: str) -> list[str]:
    """Render `veafSupport.configure({...})` from the SUPPORT block of `mission.yaml`.

    Args:
        mod_cfg: The module's block.
        var_name: The module's Lua table.

    Returns:
        The lines; ``assets`` is a list of group names, the other settings numbers.

    Raises:
        ValueError: A setting is unknown or not a positive number, or an asset is no name.
    """
    parts: list[str] = []
    assets = mod_cfg.get("assets") or []
    if not isinstance(assets, list) or not all(isinstance(name, str) and name.strip() for name in assets):
        raise ValueError("SUPPORT: `assets` must be a list of group names")
    parts.append("assets = {" + ", ".join(_emit_lua_string(name) for name in assets) + "}")
    for key, value in mod_cfg.items():
        if key in ("enabled", "enable", "assets", "init", INITIALIZED_BY_MISSION_KEY):
            continue
        if key not in SUPPORT_SETTINGS:
            raise ValueError(f"SUPPORT: unknown setting `{key}`; expected assets, {', '.join(SUPPORT_SETTINGS)}")
        if isinstance(value, bool) or not isinstance(value, (int, float)) or value <= 0:
            raise ValueError(f"SUPPORT: `{key}` must be a positive number, not {value!r}")
        parts.append(f"{key} = {_to_lua_scalar(value)}")
    return [f"    {var_name}.configure({{" + ", ".join(parts) + "})"]


def _emit_module_body(
    lines: list[str],
    mod_id: str,
    mod_cfg: dict,
    var_name: str,
    qra_section: dict,
    cap_missions: list,
    combat_missions_data: list,
    campaign_data: Mapping[str, object] | None = None,
) -> None:
    """Emit the body of an ``if varName then … end`` initialisation block."""
    init_cfg: dict = mod_cfg.get("init") or {}

    if mod_id in _MODULE_INIT_PARAMS:
        # Modules with typed positional args to initialize(). A spec whose default is None is
        # optional: omitted from the call unless the mission declares it, so adding one never
        # changes the output of a mission that does not use it.
        rendered: list[str] = []
        for init_key, default in _MODULE_INIT_PARAMS[mod_id]:
            if default is None and init_key not in init_cfg:
                continue
            value = init_cfg.get(init_key, default)
            if init_key in _NEGATED_INIT_KEYS:
                value = not value
            rendered.append(_to_lua_scalar(value))
        lines.append(f"    {var_name}.initialize({', '.join(rendered)})")

    elif mod_id == "NAMEDPOINTS":
        custom_points: list = mod_cfg.get("custom_points") or []
        if custom_points:
            lines.append("    local customPoints = {")
            for pt in custom_points:
                # Three problems in one line (SECREV-2 / VMR-060). The coordinates were quoted, so
                # `coord.LLtoLO` received strings and only worked through Lua's implicit coercion --
                # and a non-numeric value sailed through to fail at mission start. Neither they nor
                # the point's *name* (which the finding does not mention) were escaped, so a quote in
                # either produced Lua that does not parse.
                pt_name = _emit_lua_string(str(pt.get("name", "")))
                lat = _coordinate(pt.get("lat", 0), "lat", pt.get("name", ""))
                lon = _coordinate(pt.get("lon", 0), "lon", pt.get("name", ""))
                lines.append(f"        {{name = {pt_name}, point = coord.LLtoLO({lat}, {lon})}},")
            lines.append("    }")
            lines.append("    veafNamedPoints.initialize(customPoints)")
        else:
            lines.append("    veafNamedPoints.initialize({})")

    elif mod_id == "ASSETS":
        assets: list = mod_cfg.get("assets") or []
        if assets:
            lines.append(f"    {var_name}.Assets = {{")
            for asset in assets:
                parts: list[str] = []
                parts.append(f"sort = {_to_lua_scalar(asset.get('sort', 0))}")
                parts.append(f"name = {_emit_lua_string(str(asset.get('name', '')))}")
                parts.append(f"description = {_emit_lua_string(str(asset.get('description', '')))}")
                info = str(asset.get("information", ""))
                parts.append(f"information = {_emit_lua_string(info)}")
                for opt_key in ("linked", "jtac", "freq", "mod"):
                    if opt_key in asset and asset[opt_key] is not None:
                        parts.append(f"{opt_key} = {_to_lua_scalar(asset[opt_key])}")
                # One side's menu only; absent, both (FIX-OPEN-TRAINING-SYRIA-FINDINGS ticket 13).
                if asset.get("coalition") is not None:
                    side = str(asset["coalition"]).upper()
                    if side not in ("BLUE", "RED"):
                        raise ValueError(
                            f"asset {asset.get('name')!r}: coalition must be BLUE or RED (absent: both), "
                            f"got {asset['coalition']!r}"
                        )
                    parts.append(f"coalition = coalition.side.{side}")
                lines.append("        {" + ", ".join(parts) + "},")
            lines.append("    }")
        lines.append(f"    {var_name}.initialize()")

    elif mod_id == "SUPPORT":
        lines.extend(_emit_support_settings(mod_cfg, var_name))
        lines.append(f"    {var_name}.initialize()")

    elif mod_id == "CAMPAIGN":
        # The data table first: initialize() draws and spawns the garrisons it describes. Without one
        # (a `campaign next` never run), initialize() says so in the log and does nothing.
        if campaign_data is not None:
            lines.append(f"    {var_name}.data = {lua_data(campaign_data)}")
        lines.append(f"    {var_name}.initialize()")

    elif mod_id == "QRA":
        lines.append(f"    {var_name}.initialize()")
        if qra_section:
            # No `False` default: with one, the guard below was true whatever the mission said, so
            # every QRA mission emitted `ToggleAllSilence(false)` even when silence was never
            # mentioned (SECREV-2 / VMR-059). Harmless at runtime -- veafQraManager.AllSilence is
            # already false -- but the guard read as "only when configured" and did not do that.
            silence_all = qra_section.get("silence_all")
            if silence_all is not None:
                lines.append(f"    VeafQRA.ToggleAllSilence({'true' if silence_all else 'false'})")
            for qra_def in qra_section.get("definitions") or []:
                lines.extend(_emit_qra_definition(qra_def, indent="    "))
                if qra_def.get("radio_menu"):
                    lines.extend(
                        _emit_module_radio_menu(
                            qra_def.get("name", ""),
                            "qra",
                            ["start", "stop"],
                            qra_def.get("radio_menu_restrict_to_group"),
                            secured=bool(qra_def.get("radio_menu_secured", False)),
                        )
                    )

    elif mod_id == "COMBATMISSION":
        for cap in cap_missions:
            g = cap.get("group_name", "")
            # an empty name made a blank F10 entry whose "Infos" failed (FEAT-OBJECTIVE-MISSION-V2 05)
            m = cap.get("menu_name") or g
            b = cap.get("briefing", "")
            d = "true" if cap.get("default", False) else "false"
            a = "true" if cap.get("activated", True) else "false"
            lines.append(f"    {var_name}.addCapMission({_lua_text(g)}, {_lua_text(m)}, {_lua_text(b)}, {d}, {a})")
        for cm in combat_missions_data:
            lines.extend(_emit_combat_mission(cm, var_name, indent="    "))
        # After the missions: initialize() builds the MISSIONS radio menu from the missions already
        # registered, skips it when there are none, and nothing rebuilds it later
        # (FIX-COMBATMISSION-MENU-MISSING).
        lines.append(f"    {var_name}.initialize()")

    elif mod_id == "SHORTCUTS":
        shortcuts: list = mod_cfg.get("shortcuts") or []
        lines.append(f"    {var_name}.initialize()")
        for alias in shortcuts:
            name = alias.get("name", "")
            desc = alias.get("description", "")
            cmd = alias.get("command", "")
            bypass = "true" if alias.get("bypass_security", False) else "false"
            lines.append(f"    {var_name}.AddAlias(")
            lines.append("        VeafAlias:new()")
            lines.append(f"        :setName({_lua_text(name)})")
            if desc:
                lines.append(f"        :setDescription({_lua_text(desc)})")
            lines.append(f"        :setVeafCommand({_lua_text(cmd)})")
            lines.append(f"        :setBypassSecurity({bypass})")
            lines.append("    )")

    elif mod_id == "SANCTUARY":
        sanctuary_zones: list = mod_cfg.get("sanctuary_zones") or []
        lines.append(f"    {var_name}.initialize()")
        for zone in sanctuary_zones:
            name = zone.get("name", "")
            polygon_units: list = zone.get("polygon_units") or []
            trigger_zone = zone.get("trigger_zone")
            # A circle from a trigger zone, or a polygon from its vertex units: 17 sanctuaries round the
            # Syria bases took 102 vertex units (FIX-OPEN-TRAINING-SYRIA-FINDINGS ticket 12).
            if bool(trigger_zone) == bool(polygon_units):
                raise ValueError(
                    f"sanctuary zone {name!r}: give exactly one of trigger_zone and polygon_units (a circle "
                    "from a trigger zone, or a polygon from its vertex units)"
                )
            if trigger_zone:
                # `addZoneFromTriggerZone` names the zone after the trigger zone and returns nil, with a
                # warning, when the mission lacks it: the settings go on the zone it returns.
                lines.append("    do")
                lines.append(f"        local zone = {var_name}.addZoneFromTriggerZone({_lua_text(trigger_zone)})")
                lines.append("        if zone then")
                lines.append(f"            zone:setName({_lua_text(name)})")
            else:
                units_lua = "{" + ", ".join(_lua_text(u) for u in polygon_units) + "}"
                lines.append(f"    {var_name}.addZone(")
                lines.append("        VeafSanctuaryZone:new()")
                lines.append(f"        :setName({_lua_text(name)})")
                lines.append(f"        :setPolygonFromUnits({units_lua})")
            prefix = "                " if trigger_zone else "        "
            for setter, yaml_key in [
                ("setCoalition", None),  # special: coalition.side.X
                ("setDelayWarning", "delay_warning"),
                ("setDelaySpawn", "delay_spawn"),
                ("setDelayInstant", "delay_instant"),
                ("setProtectFromMissiles", "protect_from_missiles"),
            ]:
                if setter == "setCoalition":
                    if "coalition" in zone:
                        lines.append(f"{prefix}:setCoalition(coalition.side.{zone['coalition']})")
                elif yaml_key and yaml_key in zone:
                    v = zone[yaml_key]
                    lines.append(f"{prefix}:{setter}({_to_lua_scalar(v)})")
            if trigger_zone:
                lines.append("        end")
                lines.append("    end")
            else:
                lines.append("    )")

    elif mod_id == "COMBATZONE":
        cz_settings: dict = mod_cfg.get("combat_zone_settings") or {}
        cz_zones: list = mod_cfg.get("combat_zones") or []

        # Emit global settings
        if ev_complete := cz_settings.get("event_message_combatzonecomplete"):
            lines.append(f"    {var_name}.EventMessages.CombatZoneComplete = {_lua_text(ev_complete)}")
        elif (
            "event_message_combatzonecomplete" in cz_settings
            and cz_settings["event_message_combatzonecomplete"] is None
        ):
            lines.append(f"    {var_name}.EventMessages.CombatZoneComplete = nil")
        if wci := cz_settings.get("watchdog_check_interval"):
            lines.append(f"    {var_name}.SecondsBetweenWatchdogChecks = {wci}")
        # Read by **presence**, not by truthiness, and that is the whole point of the key: `0` is the
        # value a mission maker writes to say "place my groups exactly where I drew them" (revetments,
        # hardened shelters), and `if x := cfg.get(...)` — the shape of every neighbouring key here —
        # would drop precisely that one and leave the built-in 50 m in place. The Lua side made the
        # same mistake with `not 0` and it hid `#spawnradius=0` for three years
        # (FIX-COMBATZONE-DEAD-SPAWN-RADIUS-DEFAULT).
        #
        # Units and statics stay two keys because they are two globals with two different built-in
        # defaults (50 and 0). One key writing both would silently start scattering the statics that
        # are pinned today.
        for yaml_key, lua_global in (
            ("default_spawn_radius", "DefaultSpawnRadiusForUnits"),
            ("default_spawn_radius_statics", "DefaultSpawnRadiusForStatics"),
        ):
            if yaml_key in cz_settings and cz_settings[yaml_key] is not None:
                lines.append(f"    {var_name}.{lua_global} = {_to_lua_scalar(cz_settings[yaml_key])}")
        if rmn := cz_settings.get("radio_menu_name"):
            lines.append(f"    {var_name}.RadioMenuName = {_lua_text(rmn)}")
        if czrmn := cz_settings.get("combat_zone_menu_name"):
            lines.append(f"    {var_name}.CombatZoneRadioMenuName = {_lua_text(czrmn)}")
        if ormn := cz_settings.get("operation_menu_name"):
            lines.append(f"    {var_name}.OperationRadioMenuName = {_lua_text(ormn)}")

        # Emit zone definitions
        for zone_def in cz_zones:
            zone_type = zone_def.get("type", "zone")
            if zone_type == "operation":
                lines.extend(_emit_combat_operation(zone_def, var_name, indent="    "))
            else:
                lines.extend(_emit_combat_zone_def(zone_def, var_name, indent="    "))

        # `includes:` borrows elements from zones built above, so it comes after the last of them.
        for zone_name, included in _combat_zone_includes(cz_zones):
            lines.append(
                f"    {var_name}.GetZone({_lua_text(zone_name)}):addZoneElementsFromZoneNamed({_lua_text(included)})"
            )

        lines.append(f"    {var_name}.initialize()")

        # Activate zones flagged active_at_start, after initialize() so they are
        # already registered (FEAT-COMBATZONE-ACTIVATE). An operation too: `ActivateZone` finds it
        # like any zone, and an objective mission has nobody to open the F10 menu before take-off.
        for zone_def in cz_zones:
            if zone_def.get("active_at_start"):
                lines.append(f"    {var_name}.ActivateZone({_lua_text(zone_def.get('zone_name', ''))}, true)")

    elif mod_id == "AIRWAVES":
        airwave_zones: list = mod_cfg.get("airwave_zones") or []
        for zone in airwave_zones:
            lines.extend(_emit_airwave_zone(zone, indent="    "))
            if zone.get("radio_menu"):
                lines.extend(
                    _emit_module_radio_menu(
                        zone.get("name", ""),
                        "airwave",
                        ["start", "stop", "reset"],
                        zone.get("radio_menu_restrict_to_group"),
                        secured=bool(zone.get("radio_menu_secured", False)),
                    )
                )
        # No global initialize() — AirWaves is "use by construction"

    else:
        if mod_id not in _NO_INIT_MODULES:
            lines.append(f"    {var_name}.initialize()")

    # Mechanism 2 (FEAT-RADIO-YAML-MENUS): RADIO user menus, appended after the
    # module's own initialize() so veafRadio is ready.
    if mod_id == "RADIO":
        user_menus = mod_cfg.get("user_menus")
        if user_menus:
            lines.extend(_emit_user_menus(user_menus))


def _combat_zone_includes(cz_zones: list) -> list[tuple[str, str]]:
    """Resolve every zone's ``includes:`` into the full list of zones it borrows from.

    Difficulty levels on the same targets: ``hard`` includes ``medium``, which includes ``easy``, and
    activating ``hard`` must spawn all three. The runtime copies another zone's elements with
    ``addZoneElementsFromZoneNamed`` and skips those it already holds, so emitting each zone's whole
    transitive closure makes the result independent of the order the calls run in. Names are
    compared case-insensitively, as ``veafCombatZone.GetZone`` does.

    Args:
        cz_zones: The ``combat_zones`` entries of ``mission.yaml``.

    Returns:
        ``(zone_name, included_zone_name)`` pairs, each zone's closure in depth-first order, with the
        names written as the mission maker wrote them.

    Raises:
        ValueError: ``includes`` is not a list, names a zone that is not a combat zone of this
            mission (an operation included), or the includes form a cycle. At runtime each of these
            is a line in ``dcs.log`` and a level quietly missing its lower levels.
    """
    zones = {str(z.get("zone_name", "")).lower(): z for z in cz_zones if z.get("type", "zone") != "operation"}
    direct: dict[str, list[str]] = {}
    for key, zone_def in zones.items():
        includes = zone_def.get("includes")
        if includes is None:
            continue
        if not isinstance(includes, list):
            raise ValueError(f"combat zone {zone_def.get('zone_name')!r}: includes must be a list of zone names")
        for name in includes:
            if str(name).lower() not in zones:
                raise ValueError(
                    f"combat zone {zone_def.get('zone_name')!r}: includes {name!r}, which is not a combat zone"
                )
        direct[key] = [str(name) for name in includes]

    def closure(key: str, path: list[str]) -> list[str]:
        found: list[str] = []
        for name in direct.get(key, []):
            if name.lower() in path:
                raise ValueError(f"combat zone includes form a cycle: {' -> '.join([*path, name.lower()])}")
            for borrowed in [name, *closure(name.lower(), [*path, name.lower()])]:
                if borrowed.lower() not in {f.lower() for f in found}:
                    found.append(borrowed)
        return found

    pairs: list[tuple[str, str]] = []
    for key in direct:
        zone_name = str(zones[key].get("zone_name", ""))
        pairs.extend((zone_name, included) for included in closure(key, [key]))
    return pairs


def _emit_combat_zone_def(zone_def: dict, var_name: str, indent: str = "    ") -> list[str]:
    """Emit a VeafCombatZone:new():...:initialize() builder chain."""
    lines: list[str] = []
    zone_name = zone_def.get("zone_name", "")
    lines.append(f"{indent}{var_name}.AddZone(")
    lines.append(f"{indent}    VeafCombatZone:new()")
    lines.append(f"{indent}    :setMissionEditorZoneName({_lua_text(zone_name)})")
    if fn := zone_def.get("friendly_name"):
        lines.append(f"{indent}    :setFriendlyName({_lua_text(fn)})")
    if rgn := zone_def.get("radio_group_name"):
        lines.append(f"{indent}    :setRadioGroupName({_lua_text(rgn)})")
    if rmp := zone_def.get("radio_menu_prefix"):
        lines.append(f"{indent}    :setRadioMenuPrefix({_lua_text(rmp)})")
    if br := zone_def.get("briefing"):
        br_lua = _lua_long_string(br.strip())
        lines.append(f"{indent}    :setBriefing({br_lua})")
    if zone_def.get("user_activation_disabled"):
        lines.append(f"{indent}    :disableUserActivation()")
    # `completable: false` stops the zone from auto-completing: the runtime never schedules
    # its watchdog. Needed for a zone holding no RED unit, since completion is decided on
    # the red count alone — such a zone would otherwise deactivate on the first check.
    if zone_def.get("completable", True) is False:
        lines.append(f"{indent}    :setCompletable(false)")
    # The other settings `FIX-CONVERT-V5-SILENT-LOSSES` gave a key to (#723). Same rule as
    # `completable`: the framework default is `true`, so only a `false` is emitted and an existing
    # mission's generated Lua stays byte-identical.
    if zone_def.get("show_units_list", True) is False:
        lines.append(f"{indent}    :setShowUnitsList(false)")
    if zone_def.get("show_zone_position_info", True) is False:
        lines.append(f"{indent}    :setShowZonePositionInfo(false)")
    if zone_def.get("smoke_and_flare", True) is False:
        lines.append(f"{indent}    :setEnableSmokeAndFlare(false)")
    # `rename_units_sequentially: false` keeps a respawned group's original unit names. Sharko's #289:
    # renaming helps on a finished map and hides the name you need while debugging a `.miz`. Same rule
    # again — the framework default is `true`, so only a `false` is emitted.
    if zone_def.get("rename_units_sequentially", True) is False:
        lines.append(f"{indent}    :setRenameUnitsSequentially(false)")
    # 171 zones were hidden on purpose and reappeared in the F10 menu under the placeholder names
    # their authors gave them precisely because nobody was meant to see them.
    if zone_def.get("radio_menu_disabled"):
        lines.append(f"{indent}    :disableRadioMenu()")
    # This zone's own dispersion default, for the mission maker who placed its objects deliberately —
    # air defences in the revetments a map provides — while the rest of the mission scatters normally.
    #
    # Read by **presence**, like the mission-wide key above and for the same reason: `0` is the value
    # this key exists for, and a truthiness test would drop exactly it. Emitted before `:initialize()`,
    # which is appended by the caller and is what applies the default.
    for yaml_key, setter in (
        ("default_spawn_radius", "setDefaultSpawnRadius"),
        ("default_spawn_radius_statics", "setDefaultSpawnRadiusForStatics"),
    ):
        if yaml_key in zone_def and zone_def[yaml_key] is not None:
            lines.append(f"{indent}    :{setter}({_to_lua_scalar(zone_def[yaml_key])})")
    # `enemy_coalition` picks the side whose units must die for the zone to complete, and
    # which tally the F10 report calls "enemies". RED is the runtime default, so it is not
    # emitted — existing generated configs stay byte-identical.
    enemy_coalition = zone_def.get("enemy_coalition")
    # `is not None` rather than truthiness: an empty or blank value is an authoring mistake
    # that must be reported, not silently skipped into the RED default.
    if enemy_coalition is not None:
        side = str(enemy_coalition).strip().upper()
        if side not in ("RED", "BLUE"):
            raise ValueError(f"combat zone {zone_name!r}: enemy_coalition must be RED or BLUE, got {enemy_coalition!r}")
        if side != "RED":
            lines.append(f"{indent}    :setEnemyCoalition(coalition.side.{side})")
    # `radio_menu_coalition` overrides who sees the zone's F10 menu; absent, the runtime shows it
    # to the side playing the zone (the opposite of `enemy_coalition`). ALL restores the global
    # menu, so it is passed as a string rather than a `coalition.side` constant.
    menu_coalition = zone_def.get("radio_menu_coalition")
    if menu_coalition is not None:
        menu_side = str(menu_coalition).strip().upper()
        if menu_side not in ("RED", "BLUE", "ALL"):
            raise ValueError(
                f"combat zone {zone_name!r}: radio_menu_coalition must be RED, BLUE or ALL, got {menu_coalition!r}"
            )
        if menu_side == "ALL":
            lines.append(f'{indent}    :setRadioMenuCoalition("all")')
        else:
            lines.append(f"{indent}    :setRadioMenuCoalition(coalition.side.{menu_side})")
    if "training" in zone_def:
        lines.append(f"{indent}    :setTraining({'true' if zone_def['training'] else 'false'})")
    # Map objects (bridges, buildings of the map itself) the zone must see destroyed to complete. They are
    # not spawned by the zone, so its unit count never sees them; the runtime checks them by id against
    # the destroyed-scenery register. A non-id would be a target that can never die and a zone that never
    # completes, so it stops the build. `bool` is refused explicitly: it is an `int` to Python.
    for target in zone_def.get("scenery_targets") or []:
        if isinstance(target, bool) or not isinstance(target, int) or target <= 0:
            raise ValueError(
                f"combat zone {zone_name!r}: scenery_targets takes map object ids (positive integers), got {target!r}"
            )
        lines.append(f"{indent}    :addSceneryTarget({target})")
    for cz in zone_def.get("chained_zones") or []:
        lines.append(f"{indent}    :addChainedCombatZone({_lua_text(cz)})")
    if cd := zone_def.get("chained_delay"):
        lines.append(f"{indent}    :setChainedCombatZonesDelay({cd})")
    lines.append(f"{indent}    :initialize()")
    lines.append(f"{indent})")
    if hint := zone_def.get("on_completed_hook_hint"):
        # A `--` comment ends at the line break, so a zone name carrying one would push the
        # rest of itself out of the comment and into the file as code. Quoting cannot help
        # inside a comment; the line breaks are what has to go.
        lines.append(
            lua_comment_line(
                f"{indent}-- [v6 migration] set callback: "
                f"{var_name}.GetZone({_lua_text(zone_name)}):setOnCompletedHook({hint})"
            )
        )
    return lines


def _emit_combat_operation(op_def: dict, var_name: str, indent: str = "    ") -> list[str]:
    """Emit a VeafCombatOperation:new():...:initialize() builder chain."""
    lines: list[str] = []
    zone_name = op_def.get("zone_name", "")
    # An operation completes on its tasks, never on map objects: the key would be read by nothing, and
    # the operation would end with the bridge still standing.
    if op_def.get("scenery_targets"):
        raise ValueError(
            f"combat operation {zone_name!r}: scenery_targets belongs on a zone of the operation, not on the operation"
        )
    lines.append(f"{indent}{var_name}.AddZone(")
    lines.append(f"{indent}    VeafCombatOperation:new()")
    lines.append(f"{indent}    :setMissionEditorZoneName({_lua_text(zone_name)})")
    if fn := op_def.get("friendly_name"):
        lines.append(f"{indent}    :setFriendlyName({_lua_text(fn)})")
    if br := op_def.get("briefing"):
        br_lua = _lua_long_string(br.strip())
        lines.append(f"{indent}    :setBriefing({br_lua})")
    for order in op_def.get("tasking_orders") or []:
        zone_var = order.get("zone_var", "")
        # zone_var is a local variable name from the original Lua;
        # in the generated code we use GetZone() by the zone_name
        # If we have resolved zone_names, use them; otherwise fall back to var name
        resolved = order.get("zone_name", zone_var)
        deps: list = order.get("dependencies") or []
        deps_vars: list = order.get("dependencies_vars") or []
        if deps:
            deps_lua = "{" + ", ".join(_lua_text(d) for d in deps) + "}"
            lines.append(f"{indent}    :addTaskingOrder({var_name}.GetZone({_lua_text(resolved)}), {deps_lua})")
        elif deps_vars:
            # Can't resolve var→name statically; emit GetZone with the var as name
            deps_lua = "{" + ", ".join(_lua_text(d) for d in deps_vars) + "}"
            lines.append(f"{indent}    :addTaskingOrder({var_name}.GetZone({_lua_text(resolved)}), {deps_lua})")
        else:
            lines.append(f"{indent}    :addTaskingOrder({var_name}.GetZone({_lua_text(resolved)}))")
    lines.append(f"{indent}    :initialize()")
    lines.append(f"{indent})")
    return lines


def _coordinate(value: object, axis: Literal["lat", "lon"], point_name: str) -> float:
    """Return *value* as a number, refusing anything a Lua coordinate call cannot use.

    A named point's latitude and longitude come from a hand-written ``mission.yaml`` and used to be
    interpolated *quoted*, so ``coord.LLtoLO`` got strings and worked only through Lua's implicit
    coercion — while a genuinely non-numeric value produced Lua that failed at mission start rather
    than at build time (SECREV-2 / VMR-060).

    Args:
        value: The configured coordinate, as parsed from YAML.
        axis: ``"lat"`` or ``"lon"``, for the error message.
        point_name: The point's name, so the message says which one is wrong.

    Returns:
        The coordinate as a float.

    Raises:
        ValueError: When *value* is not a number, or a string spelling one.
    """
    if isinstance(value, bool):
        raise ValueError(t("lua_config.err.not_a_coordinate", axis=axis, point=point_name, value=value))
    if isinstance(value, int | float):
        return float(value)
    try:
        return float(str(value).strip())
    except (TypeError, ValueError) as exc:
        raise ValueError(t("lua_config.err.not_a_coordinate", axis=axis, point=point_name, value=value)) from exc


def _number_pair(value: object, key: str) -> tuple[float, float]:
    """Return *value* as a pair of numbers, refusing anything else with a message naming *key*.

    These offsets come from hand-written ``mission.yaml``, and indexing them as ``value[0]`` /
    ``value[1]`` turned a plain typo into an ``IndexError`` or ``TypeError`` with no hint of which
    setting was wrong (SECREV-2 / VMR-058). A string is refused on purpose: ``"12"[0]`` is ``"1"``,
    so it used to emit silently wrong Lua rather than fail.

    Args:
        value: The configured value, as parsed from YAML.
        key: The setting's name, for the error message.

    Returns:
        The two numbers, in order.

    Raises:
        ValueError: When *value* is not a sequence of exactly two numbers.
    """
    if isinstance(value, Sequence) and not isinstance(value, str | bytes) and len(value) == 2:
        first, second = value
        if isinstance(first, int | float) and isinstance(second, int | float):
            if not isinstance(first, bool) and not isinstance(second, bool):
                return first, second
    # `setting`, not `key`: `t()`'s own first parameter is named `key`, so passing one collides.
    raise ValueError(t("lua_config.err.not_a_number_pair", setting=key, value=value))


def _lua_groups(groups: str | list) -> str:
    """A wave's groups as Lua: one name as a string, a list as a table.

    Args:
        groups: A group name or VEAF command, or a list of them.

    Returns:
        The Lua expression. A list through ``_lua_text`` became the one group ``"['a', 'b']"``.
    """
    if isinstance(groups, list):
        return "{" + ", ".join(_lua_text(x) for x in groups) + "}"
    return _lua_text(groups)


def _emit_follow_unit_and_links(definition: dict, indent: str) -> list[str]:
    """The setters shared by a QRA and an air-wave zone (FEAT-AIRWAVES-QRA-MERGE).

    ``follow_unit`` makes the zone follow a unit, a carrier for instance (#186); ``links`` names the
    airbases, ships, groups or statics it depends on (#183).

    Args:
        definition: The QRA definition or air-wave zone.
        indent: The chain's indentation.

    Returns:
        The builder-chain lines.
    """
    lines: list[str] = []
    if unit := definition.get("follow_unit"):
        lines.append(f"{indent}    :setFollowUnit({_lua_text(unit)})")
    links = definition.get("links") or []
    for link in [links] if isinstance(links, str) else links:
        lines.append(f"{indent}    :addLink({_lua_text(link)})")
    return lines


def _emit_airwave_zone(zone: dict, indent: str = "    ") -> list[str]:
    """Emit an AirWaveZone:new():...:start() builder chain."""
    lines: list[str] = []
    name = zone.get("name", "")
    start_commented = not zone.get("start", False)

    lines.append(f"{indent}AirWaveZone:new()")
    lines.append(f"{indent}    :setName({_lua_text(name)})")
    if desc := zone.get("description"):
        lines.append(f"{indent}    :setDescription({_lua_text(desc)})")
    for coalition in zone.get("player_coalitions") or []:
        lines.append(f"{indent}    :addPlayerCoalition(coalition.side.{coalition})")
    if coords := zone.get("zone_center_coordinates"):
        lines.append(f"{indent}    :setZoneCenterFromCoordinates({_lua_text(coords)})")
    if tz := zone.get("trigger_zone_name"):
        lines.append(f"{indent}    :setTriggerZone({_lua_text(tz)})")
    if zr := zone.get("zone_radius"):
        lines.append(f"{indent}    :setZoneRadius({zr})")
    lines.extend(_emit_follow_unit_and_links(zone, indent))
    if "draw_zone" in zone:
        lines.append(f"{indent}    :setDrawZone({'true' if zone['draw_zone'] else 'false'})")
    if ro := zone.get("respawn_default_offset"):
        x, y = _number_pair(ro, "respawn_default_offset")
        lines.append(f"{indent}    :setRespawnDefaultOffset({x}, {y})")
    if rr := zone.get("respawn_radius"):
        lines.append(f"{indent}    :setRespawnRadius({rr})")
    if da := zone.get("delay_before_activation"):
        lines.append(f"{indent}    :setDelayBeforeActivation({da})")
    # The runtime AirWaveZone exposes only a single fixed inter-wave delay
    # (setDelayBetweenWaves); it has no random min/max range. Honour the
    # documented precedence (a configured min/max range overrides the fixed
    # delay) by collapsing the range to its minimum; the maximum has no runtime
    # equivalent and is dropped. A delay of 0 is a valid value (immediate next
    # wave), so test for presence rather than truthiness.
    delay = zone.get("min_seconds_between_waves")
    if delay is None:
        delay = zone.get("delay_between_waves")
    if delay is not None:
        lines.append(f"{indent}    :setDelayBetweenWaves({delay})")
    if max_alt := zone.get("max_altitude_ft"):
        lines.append(f"{indent}    :setMaximumAltitudeInFeet({max_alt})")
    if min_alt := zone.get("min_altitude_ft"):
        lines.append(f"{indent}    :setMinimumAltitudeInFeet({min_alt})")
    if mso := zone.get("max_seconds_outside_ia"):
        lines.append(f"{indent}    :setMaxSecondsOutsideOfZoneIA({mso})")
    if msp := zone.get("max_seconds_outside_players"):
        lines.append(f"{indent}    :setMaxSecondsOutsideOfZonePlayers({msp})")
    if zone.get("closed_once_active"):
        lines.append(f"{indent}    :setClosedOnceActive(true)")
    # Map each YAML message key to a real AirWaveZone setter. The runtime has no
    # "all zones cleared" message, so message_end_all has no equivalent and is
    # intentionally not emitted.
    for msg_method, yaml_key in [
        ("setMessageStart", "message_start"),
        ("setMessageWaitForHumans", "message_wait_for_humans"),
        ("setMessageDeploy", "message_wave_deployed"),
        ("setMessageWon", "message_end_zone"),
    ]:
        if msg := zone.get(yaml_key):
            msg_lua = _lua_long_string(msg)
            lines.append(f"{indent}    :{msg_method}({msg_lua})")
    for wave in zone.get("waves") or []:
        parts = []
        if g := wave.get("groups"):
            parts.append(f"groups = {_lua_groups(g)}")
        # #182 and #176: spawned with the wave, for the players' side and for the waves' side
        if fg := wave.get("friendly_groups"):
            parts.append(f"friendlyGroups = {_lua_groups(fg)}")
        if sg := wave.get("support_groups"):
            parts.append(f"supportGroups = {_lua_groups(sg)}")
        if "delay" in wave:
            parts.append(f"delay = {wave['delay']}")
        if n := wave.get("number"):
            parts.append(f"number = {_lua_text(n)}")
        if "bias" in wave:
            parts.append(f"bias = {wave['bias']}")
        wave_lua = "{" + ", ".join(parts) + "}" if parts else '""'
        lines.append(f"{indent}    :addWave({wave_lua})")
    if mlp := zone.get("minimum_life_percent"):
        lines.append(f"{indent}    :setMinimumLifeForAiInPercent({mlp})")
    if "reset_when_dying" in zone:
        lines.append(f"{indent}    :setResetWhenDying({'true' if zone['reset_when_dying'] else 'false'})")
    if start_commented:
        lines.append(f"{indent}    -- :start()  -- set start: true in mission.yaml to enable")
    else:
        lines.append(f"{indent}    :start()")
    return lines


#: Every key a QRA definition of ``modules.QRA.definitions`` may carry, each one read below or by the
#: radio-menu shortcut. `validate` warns on any other key: a key the generator does not read is a
#: setting that silently does nothing (FIX-QRA-COMMANDS-AND-OFFSET). ``start`` is what convert-v5 wrote
#: before ``active_at_start`` existed, and is still read for the missions it converted.
QRA_DEFINITION_KEYS: frozenset[str] = frozenset(
    {
        "name",
        "coalition",
        "enemy_coalitions",
        "trigger_zone",
        "zone_radius",
        "simple_groups",
        "groups_by_enemy_count",
        "delay_before_rearming",
        "delay_before_activating",
        "react_on_helicopters",
        "rearm_while_occupied",
        "scale_with_opposition",
        "airport_link",
        "respawn_default_offset",
        "active_at_start",
        "start",
        "radio_menu",
        "radio_menu_restrict_to_group",
        "radio_menu_secured",
        "follow_unit",
        "links",
        "logistics",
    }
)

#: Every key a ``cap_missions[]`` entry may carry, each one read for ``addCapMission``. `validate` warns on
#: any other: ``friendly_name`` (the combat zones' word) was written for a CAP's menu name and silently
#: did nothing (FEAT-OBJECTIVE-MISSION-V2 06).
CAP_MISSION_KEYS: frozenset[str] = frozenset({"group_name", "menu_name", "briefing", "default", "activated"})

#: The keys of a QRA's ``logistics:`` block, each with the setter it emits (ticket 08 of
#: FEAT-AIRWAVES-QRA-MERGE). Until then the stock and resupply chain was reachable from hand-written
#: Lua only.
QRA_LOGISTICS_SETTERS: dict[str, str] = {
    "groups_available": "setQRAcount",
    "max_ready": "setQRAmaxCount",
    "resupply_delay": "setQRAresupplyDelay",
    "resupply_amount": "setResupplyAmount",
    "max_resupplies": "setQRAmaxResupplyCount",
    "resupply_below": "setQRAminCountforResupply",
}


def _emit_qra_definition(qra_def: dict, indent: str = "    ") -> list[str]:
    """Emit a ``VeafQRA:new():...:start()`` builder chain from a YAML definition."""
    lines: list[str] = []
    name = qra_def.get("name", "QRA")
    # Produce a valid Lua variable name from the display name
    var = re.sub(r"[^A-Za-z0-9_]", "_", name).lstrip("_") or "QRA_var"
    coalition = qra_def.get("coalition", "RED")
    enemy_coalitions: list = qra_def.get("enemy_coalitions") or []

    lines.append(f"{indent}local {var} = VeafQRA:new()")
    lines.append(f"{indent}    :setName({_lua_text(name)})")
    lines.append(f"{indent}    :setCoalition(coalition.side.{coalition})")
    for enemy in enemy_coalitions:
        lines.append(f"{indent}    :addEnnemyCoalition(coalition.side.{enemy})")

    if tz := qra_def.get("trigger_zone"):
        lines.append(f"{indent}    :setTriggerZone({_lua_text(tz)})")
    if zr := qra_def.get("zone_radius"):
        lines.append(f"{indent}    :setZoneRadius({zr})")
    lines.extend(_emit_follow_unit_and_links(qra_def, indent))

    for grp in qra_def.get("simple_groups") or []:
        lines.append(f"{indent}    :addGroup({_lua_text(grp)})")

    for gbc in qra_def.get("groups_by_enemy_count") or []:
        count = gbc.get("enemy_count", 1)
        groups: list = gbc.get("groups") or []
        groups_lua = "{" + ", ".join(_lua_text(g) for g in groups) + "}"
        # Without `random_pick` the tier sends every group it names; with it, that many drawn without
        # replacement (FEAT-OPPOSITION-SCALES-WITH-PLAYERS). It used to default to 1: a tier listing
        # two groups sent one of them.
        if (pick := gbc.get("random_pick")) is None:
            lines.append(f"{indent}    :setGroupsToDeployByEnemyQuantity({count}, {groups_lua})")
        else:
            lines.append(f"{indent}    :setRandomGroupsToDeployByEnemyQuantity({count}, {groups_lua}, {pick})")

    if dbr := qra_def.get("delay_before_rearming"):
        lines.append(f"{indent}    :setDelayBeforeRearming({dbr})")
    if dba := qra_def.get("delay_before_activating"):
        lines.append(f"{indent}    :setDelayBeforeActivating({dba})")
    if qra_def.get("react_on_helicopters"):
        lines.append(f"{indent}    :setReactOnHelicopters()")
    if qra_def.get("scale_with_opposition"):
        lines.append(f"{indent}    :setScaleWithOpposition()")
    # By default a dead QRA rearms once its zone is clear: with several players over the target, never.
    if qra_def.get("rearm_while_occupied"):
        lines.append(f"{indent}    :setNoNeedToLeaveZoneBeforeRearming()")
    if al := qra_def.get("airport_link"):
        lines.append(f"{indent}    :setAirportLink({_lua_text(al)})")
    # Where a command-driven element spawns, relative to the zone: the same setter as a wave zone's.
    if ro := qra_def.get("respawn_default_offset"):
        x, y = _number_pair(ro, "respawn_default_offset")
        lines.append(f"{indent}    :setRespawnDefaultOffset({x}, {y})")
    # Tested for presence, not truthiness: `groups_available: 0` is a QRA that starts empty.
    # Anything but a mapping is ignored here and reported by `validate`.
    logistics = qra_def.get("logistics")
    logistics = logistics if isinstance(logistics, dict) else {}
    for key, setter in QRA_LOGISTICS_SETTERS.items():
        if logistics.get(key) is not None:
            lines.append(f"{indent}    :{setter}({logistics[key]})")

    # `active_at_start: false` declares the QRA without arming it: the builder chain stops
    # before :start(). The QRA is still registered under its name by :setName(), so a
    # `qra.start` radio command (or a script) can arm it later.
    if qra_def.get("active_at_start", qra_def.get("start", True)):
        lines.append(f"{indent}    :start()")
    return lines


#: The follow modes of the ``opposition:`` block, as veafOpposition names them.
OPPOSITION_FOLLOW_MODES: frozenset[str] = frozenset({"off", "players", "airborne", "air_to_air"})

#: Every key of the ``opposition:`` block, with the field of ``veafOpposition.configure`` it sets.
OPPOSITION_KEYS: dict[str, str] = {
    "level": "level",
    "follow": "follow",
    "lower_after": "lowerAfter",
    "players_coalition": "playersCoalition",
}


def emit_opposition_block(block: object) -> tuple[list[str], list[str]]:
    """Emit the opposition level of a mission (FEAT-OPPOSITION-SCALES-WITH-PLAYERS).

    Two parts, because they belong on either side of the module block: the level is configured
    before the modules initialize, so a combat mission building its radio menu knows there is a level
    to offer, and the marker and radio menu are set up after them, once the radio and the command
    dispatcher exist.

    Args:
        block: the ``opposition:`` block of mission.yaml — ``level`` (the number of player aircraft the
            air opposition is sized for), ``follow`` (``off`` | ``players`` | ``airborne`` | ``air_to_air``),
            ``lower_after`` (seconds a lower count must hold before the level drops) and
            ``players_coalition`` (``BLUE`` | ``RED``, the coalition counted).

    Returns:
        The lines to emit before the module block, and the lines to emit after it.

    Raises:
        ValueError: on a block that is not a mapping, an unknown key, or a value veafOpposition cannot
            use — a level it would read as nothing is a mission sized for nobody, silently.
    """
    if not isinstance(block, Mapping):
        raise ValueError(f"opposition: must be a block of keys (level, follow, ...), not {block!r}")
    unknown = sorted(str(key) for key in block if key not in OPPOSITION_KEYS)
    if unknown:
        raise ValueError(f"opposition: unknown key(s) {', '.join(unknown)} (expected {', '.join(OPPOSITION_KEYS)})")
    fields: list[str] = []
    level = block.get("level")
    if level is not None:
        if isinstance(level, bool) or not isinstance(level, int) or level < 0:
            raise ValueError(f"opposition: level must be a whole number of aircraft, 0 or more, not {level!r}")
        fields.append(f"level = {level}")
    follow = block.get("follow")
    if follow is not None:
        if follow not in OPPOSITION_FOLLOW_MODES:
            raise ValueError(
                f"opposition: follow must be one of {', '.join(sorted(OPPOSITION_FOLLOW_MODES))}, not {follow!r}"
            )
        fields.append(f"follow = {_lua_text(follow)}")
    lower_after = block.get("lower_after")
    if lower_after is not None:
        if isinstance(lower_after, bool) or not isinstance(lower_after, int | float) or lower_after <= 0:
            raise ValueError(f"opposition: lower_after must be a number of seconds above 0, not {lower_after!r}")
        fields.append(f"lowerAfter = {_to_lua_scalar(lower_after)}")
    side = block.get("players_coalition")
    if side is not None:
        if side not in ("BLUE", "RED"):
            raise ValueError(f"opposition: players_coalition must be BLUE or RED, not {side!r}")
        fields.append(f"playersCoalition = coalition.side.{side}")
    configure = [
        "-- ── Opposition level ─────────────────────────────────────────────────────────",
        "if veafOpposition then",
        f"    veafOpposition.configure({{{', '.join(fields)}}})",
        "end",
        "",
    ]
    initialize = ["if veafOpposition then", "    veafOpposition.initialize()", "end", ""]
    return configure, initialize


# ---------------------------------------------------------------------------
# YAML-declared radio menus (FEAT-RADIO-YAML-MENUS, ADR 0011)
# ---------------------------------------------------------------------------

#: Closed action vocabulary for YAML-declared radio-menu commands. Maps an action
#: name to the tuple of item keys it requires. ``lua`` references a maker function
#: (verified at build time elsewhere). Consumed by both the generator and the
#: schema validator so the two never drift.
RADIO_MENU_ACTIONS: dict[str, tuple[str, ...]] = {
    "qra.start": ("qra",),
    "qra.stop": ("qra",),
    "airwave.start": ("airwave",),
    "airwave.stop": ("airwave",),
    "airwave.reset": ("airwave",),
    "flag.on": ("flag",),
    "flag.off": ("flag",),
    "flag.set": ("flag", "value"),
    "flag.increment": ("flag",),
    "flag.decrement": ("flag",),
    "message": ("text",),
    "lua": ("function",),
}


def _lua_closure(body: str) -> str:
    """Wrap a Lua statement in a no-argument closure: ``function() <body> end``."""
    return f"function() {body} end"


def _emit_action_call(item: dict) -> str:
    """Return the Lua for a command's function argument (plus optional params).

    This is everything after the label inside ``veafRadio.command("label", …)``:
    a self-contained closure for the vocabulary actions, or a maker function
    reference followed by its parameters for the ``lua`` action.

    Args:
        item: A command node, e.g. ``{"command": "…", "action": "flag.on", "flag": "a"}``.

    Returns:
        A Lua expression string.

    Raises:
        ValueError: If the action is unknown or a required target key is missing.
    """
    action = item.get("action")
    if action not in RADIO_MENU_ACTIONS:
        raise ValueError(f"unknown radio-menu action: {action!r}")
    for key in RADIO_MENU_ACTIONS[action]:
        if item.get(key) is None:
            raise ValueError(f"radio-menu action {action!r} requires '{key}'")

    if action == "lua":
        # A closure that looks the name up at click time, never a bare reference: this file loads
        # before mission-script.lua, where the maker defines the function, so a bare `demo.spawnCsar`
        # raised `attempt to index global 'demo'` and stopped the rest of the configuration
        # (FIX-DEMO-MISSION-FINDINGS ticket 01).
        fn = f"function(...) return {item['function']}(...) end"
        args = item.get("args")
        if not args:
            return fn
        if not isinstance(args, list):
            raise ValueError(f"radio-menu action 'lua' args must be a list, got {type(args).__name__}")
        args_lua = ", ".join(_to_lua_scalar(a) for a in args)
        ref = f"{fn}, {{{args_lua}}}"
        return ref

    if action in ("qra.start", "qra.stop"):
        method = action.split(".", 1)[1]
        name = _to_lua_scalar(item["qra"])
        return _lua_closure(f"local o = veafQraManager.get({name}); if o then o:{method}() end")

    if action in ("airwave.start", "airwave.stop", "airwave.reset"):
        method = action.split(".", 1)[1]
        name = _to_lua_scalar(item["airwave"])
        return _lua_closure(f"local o = veafAirWaves.get({name}); if o then o:{method}() end")

    if action in ("flag.on", "flag.off", "flag.set"):
        value = {"flag.on": 1, "flag.off": 0}[action] if action != "flag.set" else item["value"]
        flag = _to_lua_scalar(item["flag"])
        return _lua_closure(f"veafSpawn.missionMasterSetFlag({flag}, {_to_lua_scalar(value)})")

    if action in ("flag.increment", "flag.decrement"):
        inc = 1 if action == "flag.increment" else -1
        flag = _to_lua_scalar(item["flag"])
        return _lua_closure(f"veafSpawn.missionMasterAddValueToFlag({flag}, {inc})")

    # message
    text = _emit_lua_string(str(item["text"]))
    return _lua_closure(f"trigger.action.outText({text}, 15)")


def _emit_menu_node(node: dict, indent: str) -> list[str]:
    """Recursively emit one ``menu`` or ``command`` node as Lua lines (no trailing comma)."""
    if "menu" in node:
        name = _emit_lua_string(str(node["menu"]))
        items = node.get("items") or []
        if not items:
            return [f"{indent}veafRadio.menu({name})"]
        lines = [f"{indent}veafRadio.menu({name},"]
        for i, child in enumerate(items):
            child_lines = _emit_menu_node(child, indent + "    ")
            if i < len(items) - 1:
                child_lines[-1] += ","
            lines.extend(child_lines)
        lines.append(f"{indent})")
        return lines
    call = _emit_action_call(node)
    label = _emit_lua_string(str(node.get("command", "")))
    constructor = "veafRadio.securedCommand" if node.get("secured") else "veafRadio.command"
    return [f"{indent}{constructor}({label}, {call})"]


def _tree_has_secured_command(nodes: object) -> bool:
    """Whether any command of a menu tree is marked ``secured``."""
    if not isinstance(nodes, list):
        return False
    return any(
        isinstance(node, dict) and (_tree_has_secured_command(node.get("items")) or bool(node.get("secured")))
        for node in nodes
    )


def _emit_user_menus(user_menus: dict, indent: str = "    ") -> list[str]:
    """Emit a ``veafRadio.createUserMenu(...)`` call from a ``user_menus`` block.

    Args:
        user_menus: A ``{tree: [...], restrict_to_group?: "<name>"}`` mapping.
        indent: Leading indentation for the top-level call.

    Returns:
        The generated Lua lines. When ``restrict_to_group`` is set, its DCS group
        name is passed as the second argument (resolved to a group id at runtime).
    """
    tree = user_menus.get("tree") or []
    group = user_menus.get("restrict_to_group")
    if not group and _tree_has_secured_command(tree):
        # The runtime checks a secured command against the level of the group it was posted for; a
        # global menu has no group, and `veafRadio._proxyMethod` refuses every click on it.
        raise ValueError(
            "a radio menu with a secured command needs restrict_to_group: the security level is "
            "that of the group the menu is posted for, and a global menu has none"
        )
    lines = [f"{indent}veafRadio.createUserMenu(", f"{indent}    veafRadio.mainmenu("]
    for i, node in enumerate(tree):
        node_lines = _emit_menu_node(node, indent + "        ")
        if i < len(tree) - 1:
            node_lines[-1] += ","
        lines.extend(node_lines)
    if group:
        lines.append(f"{indent}    ),")
        lines.append(f"{indent}    {_lua_text(group)}")
    else:
        lines.append(f"{indent}    )")
    lines.append(f"{indent})")
    return lines


def _emit_module_radio_menu(
    name: str, target_key: str, verbs: list[str], group: str | None, secured: bool = False
) -> list[str]:
    """Emit the per-module ``radio_menu`` shortcut (mechanism 1) for QRA / AirWaves.

    Builds a single submenu named after the object, holding one command per verb
    (``start``/``stop``/``reset``), then delegates to :func:`_emit_user_menus`.

    Args:
        name: The object name (QRA / AirWave), used as submenu title and action target.
        target_key: The action target key — ``"qra"`` or ``"airwave"``.
        verbs: The verbs to expose, e.g. ``["start", "stop"]``.
        group: Optional DCS group name the menu is restricted to.
        secured: Emit the commands secured (``radio_menu_secured``): only a pilot of ``group`` with
            the required security level can run them. Open to every player otherwise
            (FIX-SCRATCH-MISSION-FINDINGS ticket 22).

    Returns:
        The generated Lua lines.

    Raises:
        ValueError: If ``secured`` is asked without a ``group`` — the runtime can only check the
            level of the group a command was posted for.
    """
    if secured and not group:
        raise ValueError(
            f"{name!r}: radio_menu_secured needs radio_menu_restrict_to_group — the security level "
            "is that of the group the menu is posted for, and a global menu has none"
        )
    items = [
        {
            "command": t(f"generated.radio_menu.{verb}", name=name),
            "action": f"{target_key}.{verb}",
            target_key: name,
            "secured": secured,
        }
        for verb in verbs
    ]
    user_menus: dict = {"tree": [{"menu": name, "items": items}]}
    if group:
        user_menus["restrict_to_group"] = group
    return _emit_user_menus(user_menus, indent="    ")


def collect_radio_lua_functions(mission_yaml: dict) -> list[str]:
    """Return the maker function names referenced by ``action: lua`` radio-menu items.

    Reads ``modules.RADIO.user_menus`` (accepting the ``modules`` or the legacy
    ``lua_modules`` key) and walks the menu tree.

    Args:
        mission_yaml: The parsed ``mission.yaml`` mapping.

    Returns:
        The referenced function symbols, in tree order (may contain duplicates).
    """
    modules = mission_yaml.get("lua_modules") or mission_yaml.get("modules") or {}
    radio = modules.get("RADIO") if isinstance(modules, dict) else None
    user_menus = radio.get("user_menus") if isinstance(radio, dict) else None
    if not isinstance(user_menus, dict):
        return []
    found: list[str] = []

    def _walk(nodes: object) -> None:
        if not isinstance(nodes, list):
            return
        for node in nodes:
            if not isinstance(node, dict):
                continue
            if "menu" in node:
                _walk(node.get("items"))
            elif node.get("action") == "lua" and node.get("function"):
                found.append(str(node["function"]))

    _walk(user_menus.get("tree"))
    return found


def _lua_defines_function(corpus: str, symbol: str) -> bool:
    """True if the Lua *corpus* defines *symbol* as a function.

    Recognises ``function <symbol>(`` / ``function <symbol>:`` and
    ``<symbol> = function`` for both plain and dotted (``table.fn``) names.
    """
    esc = re.escape(symbol)
    return re.search(rf"(function\s+{esc}\s*[(:])|({esc}\s*=\s*function)", corpus) is not None


def find_undefined_lua_functions(mission_yaml: dict, corpus: str) -> list[str]:
    """Return referenced ``action: lua`` functions **not** defined in the Lua *corpus*.

    Used at build time (abort) and by the ``validate`` command (error). The order of
    first appearance is preserved and duplicates are collapsed.

    Args:
        mission_yaml: The parsed ``mission.yaml`` mapping.
        corpus: The concatenated Lua source of the mission's scripts.

    Returns:
        The undefined function symbols, de-duplicated.
    """
    missing: list[str] = []
    for fn in collect_radio_lua_functions(mission_yaml):
        if fn not in missing and not _lua_defines_function(corpus, fn):
            missing.append(fn)
    return missing


def _emit_combat_mission(cm: dict, var_name: str, indent: str = "    ") -> list[str]:
    """Emit a ``veafCombatMission.AddMissionsWithSkillAndScale(...)`` call."""
    lines: list[str] = []
    name = cm.get("name", "")
    friendly_name = cm.get("friendly_name", "")
    secured = "true" if cm.get("secured", False) else "false"
    radio_menu = "true" if cm.get("radio_menu_enabled", True) else "false"
    briefing = str(cm.get("briefing", ""))
    elements: list = cm.get("elements") or []

    lines.append(f"{indent}{var_name}.AddMissionsWithSkillAndScale(")
    lines.append(f"{indent}    VeafCombatMission:new()")
    lines.append(f"{indent}    :setName({_lua_text(name)})")
    if friendly_name:
        lines.append(f"{indent}    :setFriendlyName({_lua_text(friendly_name)})")
    lines.append(f"{indent}    :setSecured({secured})")
    lines.append(f"{indent}    :setRadioMenuEnabled({radio_menu})")
    if briefing:
        briefing_lua = _lua_long_string(briefing.strip())
        lines.append(f"{indent}    :setBriefing({briefing_lua})")
    for elem in elements:
        elem_name = elem.get("name", "")
        groups: list = elem.get("groups") or []
        scalable = "true" if elem.get("scalable", True) else "false"
        groups_lua = "{" + ", ".join(_lua_text(g) for g in groups) + "}"
        lines.append(f"{indent}    :addElement(")
        lines.append(f"{indent}        VeafCombatMissionElement:new()")
        lines.append(f"{indent}        :setName({_lua_text(elem_name)})")
        lines.append(f"{indent}        :setGroups({groups_lua})")
        lines.append(f"{indent}        :setScalable({scalable})")
        lines.append(f"{indent}    )")
    lines.append(f"{indent})")
    return lines


#: Modules the build keeps under ``external_modules`` (lower-case key) rather than among the VEAF
#: modules, because they come with a community script — see ``_extract_external_and_qra``.
_EXTERNAL_MODULE_IDS: frozenset[str] = frozenset({"SKYNET", "CTLD", "CSAR"})


def _resolve_external_dep(external: dict, mod_id: str, dep: str) -> bool:
    """Auto-enable a dependency kept under ``external_modules``, the way VEAF dependencies are.

    Args:
        external: The ``external_modules`` mapping, mutated in place.
        mod_id: The module that requires *dep*.
        dep: The required module id, e.g. ``"SKYNET"``.

    Returns:
        Whether *external* was changed.
    """
    key = dep.lower()
    dep_cfg = external.get(key)
    if not isinstance(dep_cfg, dict):
        logger.warning(t("generator.dep_auto_resolution_missing", mod_id=mod_id, dep=dep))
        external[key] = {"enabled": True}
        return True
    if not dep_cfg.get("enabled"):
        logger.warning(t("generator.dep_auto_resolution_disabled", mod_id=mod_id, dep=dep))
        external[key] = {**dep_cfg, "enabled": True}
        return True
    return False


def _resolve_deps(effective: dict, external: dict | None = None) -> dict:
    """Auto-enable missing or disabled dependencies; return updated dict.

    For each enabled module that declares dependencies in ``_MODULE_DEPS``,
    any dependency that is absent or explicitly disabled is auto-added with
    ``enabled: true`` and a ``logger.warning`` is emitted.  The loop repeats
    until no more changes are needed (handles transitive dependency chains).

    A dependency on SKYNET, CTLD or CSAR is looked up in *external* when given: ``modules:`` puts
    those there, not among the VEAF modules, and reading only *effective* added a second SKYNET
    with default settings next to the declared one (#1273).

    Args:
        effective: The VEAF modules by id, mutated in place.
        external: The ``external_modules`` mapping, mutated in place; ``None`` resolves every
            dependency among *effective*.

    Returns:
        *effective*, with the dependencies it was missing.
    """
    changed = True
    while changed:
        changed = False
        for mod_id, deps in _MODULE_DEPS.items():
            cfg = effective.get(mod_id, {})
            if isinstance(cfg, dict) and not _get_module_enabled(cfg, True):
                continue  # explicitly disabled — skip dep check
            if mod_id not in effective:
                continue  # not requested — skip
            for dep in deps:
                if external is not None and dep in _EXTERNAL_MODULE_IDS and dep not in effective:
                    changed = _resolve_external_dep(external, mod_id, dep) or changed
                    continue
                dep_cfg = effective.get(dep, {})
                if isinstance(dep_cfg, dict) and not _get_module_enabled(dep_cfg, True):
                    logger.warning(t("generator.dep_auto_resolution_disabled", mod_id=mod_id, dep=dep))
                    dep_cfg["enabled"] = True
                    dep_cfg.pop("enable", None)
                    effective[dep] = dep_cfg
                    changed = True
                elif dep not in effective:
                    logger.warning(t("generator.dep_auto_resolution_missing", mod_id=mod_id, dep=dep))
                    effective[dep] = {"enabled": True}
                    changed = True
    return effective


# ---------------------------------------------------------------------------
# Public API
# ---------------------------------------------------------------------------


def enabled_module_config(mission_yaml: dict, module_id: str) -> dict | None:
    """Return a module's normalised config block, or ``None`` when it is not active.

    Accepts every shape a mission may write (``ID: true``, ``ID:``, ``ID: {enabled: …}``)
    and applies the same enable rule as the generator itself, so a caller reading a
    module's settings cannot disagree with what gets emitted.

    Args:
        mission_yaml: The effective ``mission.yaml`` mapping (internal ``lua_modules`` key).
        module_id: The module id, e.g. ``"ASSIST"``.

    Returns:
        The module's settings, or ``None`` when the mission omits or disables it.
    """
    modules: dict = mission_yaml.get("lua_modules") or {}
    if module_id not in modules:
        return None
    config = _normalize_module_cfg(modules[module_id])
    return config if _get_module_enabled(config, True) else None


#: Lua targets that a **documented** `mission:` field now governs, mapped to the field that governs
#: them. `module_settings:` is a migration path (see MISSION_YAML_REFERENCE, `#module-settings`), not a
#: permanent override, so once a setting has a typed field the leftover hatch entry yields to it.
#:
#: Kept as an explicit pair rather than derived: the two names have no mechanical relationship
#: (`hide_names_from_spawned_groups` -> `veaf.HideNamesFromSpawnedGroups`), and inventing a convention
#: to link them would be guessing on behalf of every future field. Add a line when a field is promoted.
_MODULE_SETTINGS_SUPERSEDED_BY = {
    "veaf.HideNamesFromSpawnedGroups": "hide_names_from_spawned_groups",
}


def _drop_superseded_module_settings(module_settings: Mapping[str, object], mission_cfg: Mapping[str, object]) -> dict:
    """Return `module_settings` without the entries a documented `mission:` field already sets.

    Both forms in one mission.yaml are two contradictory explicit requests, and the generated Lua can
    only honour the last assignment. Left alone the hatch wins, because it is emitted after the mission
    block — so the field the reference documents would silently do nothing.

    Args:
        module_settings: The mission's `module_settings:` mapping, possibly empty.
        mission_cfg: The `mission:` section.

    Returns:
        The mapping to emit, which is the same object's content minus any superseded key.
    """
    kept = {}
    for key, value in module_settings.items():
        field = _MODULE_SETTINGS_SUPERSEDED_BY.get(str(key))
        if field is not None and field in mission_cfg:
            logger.warning(t("generator.module_setting_superseded", setting=str(key), field=field))
            continue
        kept[key] = value
    return kept


def _warn_on_shadowed_module_settings(module_settings: Mapping[str, object], lines: Sequence[str]) -> None:
    """Report any `module_settings:` key a later module block assigns again.

    Args:
        module_settings: The mission's `module_settings:` mapping, possibly empty.
        lines: The generated Lua, in order.

    The cost of this class of defect is not the wrong value — it is that the setting *looks* applied.
    `verify-mission-c` set `veafSkynet.DynamicSpawn` through this hatch and the Skynet block reassigned
    it 145 lines further down, immediately before `initialize()`. The author could open the generated
    Lua, find their line, and be wrong; the mission ran with the feature off for two days and its own
    verification checks would have reported the default as a measurement.

    Reads the emitted Lua rather than a list of known blocks, so a block added later is covered without
    anyone remembering to update a list here. A warning rather than an error: shadowing is legitimate
    while a hatch is being migrated away from, and the build must still produce a mission.
    """
    if not module_settings:
        return

    for key in module_settings:
        name = str(key)
        # Where the hatch wrote it, and where anything wrote it last.
        occurrences = [i for i, line in enumerate(lines) if line.strip().startswith(f"{name} =")]
        if len(occurrences) < 2:
            continue
        logger.warning(
            t(
                "generator.module_setting_shadowed",
                setting=name,
                first=occurrences[0] + 1,
                last=occurrences[-1] + 1,
            )
        )


def _community_enabled(mission_yaml: dict, script_id: str) -> bool:
    """Return whether a community script is enabled, matching the build's enable rule.

    When the ``community_scripts`` section is absent or the id is not listed: an
    opt-out script is enabled, an opt-in script (e.g. TUM) is not. When listed, a
    dict uses its ``enabled`` flag (default true); ``None`` means disabled;
    otherwise the value's truthiness. Mirrors ``MissionBuilderWorker`` community
    parsing so the generated init matches what is actually injected.
    """
    from mission_tools.mission_constants import is_community_script_enabled_by_default

    comm = mission_yaml.get("community_scripts")
    if not isinstance(comm, dict) or not comm or script_id not in comm:
        return is_community_script_enabled_by_default(script_id)
    cfg = comm[script_id]
    if isinstance(cfg, dict):
        return bool(cfg.get("enabled", True))
    if cfg is None:
        return False
    return bool(cfg)


def _emit_check_table(check: dict[str, object]) -> str:
    """Render a step's resolved check descriptor as an inline Lua table.

    ``type`` leads, so a generated checklist reads the way the engine dispatches it.
    """
    ordered = ["type", *(key for key in check if key != "type")]
    fields = [f"{key} = {_emit_lua_value(check[key])}" for key in ordered if key in check]
    return "{" + ", ".join(fields) + "}"


def _emit_lua_value(value: object) -> str:
    """Render a scalar for embedding in a generated table, strings safely quoted."""
    return _emit_lua_string(value) if isinstance(value, str) else _to_lua_scalar(value)


def _emit_localized(text: str | dict[str, str], language: str) -> str:
    """Render a label or title as a Lua string literal.

    A **string** is emitted untouched: it may be a catalog key, and a key has to reach
    the engine as a key so ``veaf.t()`` resolves it in game. **Inline translations** are
    resolved here, in the mission's language — the same one the picture is rendered in,
    so the two can never disagree.
    """
    if isinstance(text, str):
        return _emit_lua_string(text)
    from veaf_libs.checklists import resolve_text  # noqa: PLC0415 - see the TYPE_CHECKING block

    return _emit_lua_string(resolve_text(text, {}, language))


def _emit_checklist_step(step: ChecklistStep, language: str) -> str:
    """Render one checklist step as an inline Lua table."""
    fields = [f"label = {_emit_localized(step.label, language)}"]
    if step.element is not None:
        fields.append(f"element = {_emit_lua_string(step.element)}")
    for carried in ("device", "command"):
        value = getattr(step, carried)
        if value is not None:
            fields.append(f"{carried} = {_to_lua_scalar(value)}")
    fields.append(f"check = {_emit_check_table(step.check_table())}")
    # Emitted only when set, so an ordinary checklist's Lua is byte-for-byte what it was before
    # the hatch existed — and so `devCondition` in a generated file is always a real one.
    if step.dev_condition:
        fields.append("devCondition = true")
    return "{" + ", ".join(fields) + "}"


def emit_checklists_lua(
    checklists: Sequence[Checklist],
    image_keys: Mapping[str, Sequence[str]] | None = None,
    indent: str = "    ",
    language: str | None = None,
) -> list[str]:
    """Render one ``veafAssist.registerChecklist()`` call per checklist.

    Args:
        checklists: The checklists the mission activates, already validated.
        image_keys: Per checklist id, the resource key of each progress state. Emitted
            so the engine indexes a list instead of rebuilding a name by concatenation;
            a checklist with no entry simply displays no picture.
        indent: Leading whitespace, so the block sits inside its ``if`` guard.

    Returns:
        The Lua lines (empty when there is nothing to register).
    """
    resolved_language = language or current_language()
    lines: list[str] = []
    for checklist in checklists:
        lines.append(f"{indent}veafAssist.registerChecklist({{")
        lines.append(f"{indent}    id = {_emit_lua_string(checklist.id)},")
        lines.append(f"{indent}    title = {_emit_localized(checklist.title, resolved_language)},")
        aircraft = ", ".join(_emit_lua_string(name) for name in checklist.aircraft)
        lines.append(f"{indent}    aircraft = {{{aircraft}}},")
        lines.append(f"{indent}    menu = {_emit_lua_string(checklist.menu)},")
        keys = (image_keys or {}).get(checklist.id)
        if keys:
            rendered = ", ".join(_emit_lua_string(key) for key in keys)
            lines.append(f"{indent}    images = {{{rendered}}},")
        lines.append(f"{indent}    steps = {{")
        for step in checklist.steps:
            lines.append(f"{indent}        {_emit_checklist_step(step, resolved_language)},")
        lines.append(f"{indent}    }},")
        lines.append(f"{indent}}})")
    return lines


#: Name of the local function the generated file runs each initialisation block through.
_GUARDED_INIT_FN = "veafGuardedInit"

#: Its definition, emitted once, before the first guarded block. `xpcall` rather than `pcall` so the
#: traceback is the failing module's, not the logger's; `debug` may be absent from the mission
#: sandbox, hence the guard.
_GUARDED_INIT_HELPER: tuple[str, ...] = (
    "-- One module's initialisation error must not take the others down (FIX-DEMO-MISSION-FINDINGS 02).",
    f"local function {_GUARDED_INIT_FN}(name, initialize)",
    "    local ok, err = xpcall(initialize, function(e)",
    "        if debug and debug.traceback then",
    "            return debug.traceback(tostring(e), 2)",
    "        end",
    "        return tostring(e)",
    "    end)",
    "    if not ok then",
    '        veaf.loggers.get(veaf.Id):error("%s init failed: %s", name, err)',
    "    end",
    "end",
    "",
)


def _emit_guarded_init(lines: list[str], name: str, block: list[str]) -> None:
    """Append *block* to *lines*, run through the guarded-init helper under *name*.

    Each module used to be initialised straight in the file, so the first one to raise stopped
    everything after it: on the demo mission a CTLD error left no combat zone, QRA, asset or IADS.
    Wrapped, the error is logged at ERROR with the module's name and the next module starts.

    The block is **not** re-indented: it may hold a multi-line long string (`[[ … ]]`), whose
    content indentation would change.

    Args:
        lines: The Lua being assembled; the helper's definition is added the first time.
        name: What the log calls the block, e.g. ``"CTLD"`` or a module id.
        block: The block's Lua lines, typically an ``if <module> then … end``.
    """
    if _GUARDED_INIT_HELPER[1] not in lines:
        lines.extend(_GUARDED_INIT_HELPER)
    lines.append(f"{_GUARDED_INIT_FN}({_lua_text(name)}, function()")
    lines.extend(block)
    lines.append("end)")


def generate_config_lua(
    mission_yaml: dict,
    header: str | None = None,
    checklists: Sequence[Checklist] | None = None,
    checklist_images: Mapping[str, Sequence[str]] | None = None,
    mission_channels: Mapping[int, Mapping[str, object]] | None = None,
    campaign_data: Mapping[str, object] | None = None,
    radio_presets: Sequence[Mapping[str, object]] | None = None,
) -> str:
    """Render ``veaf-config.lua`` from the full *mission_yaml* content dict.

    Parameters
    ----------
    mission_yaml:
        Parsed content of ``mission.yaml`` (from ``yaml.safe_load``).
    header:
        Comment text prepended after the separator line. Defaults to the
        localised generated-file header from the i18n catalog.
    checklists:
        Guided checklists the mission activates. Emitted **before** the module
        initialisation block, so ``veafAssist.initialize()`` sees a populated
        catalogue when it builds its radio menu. Nothing is emitted when empty,
        which is what keeps a mission that activates none of them free of cost.
    checklist_images:
        Per checklist id, the resource key of each rendered progress state.
    mission_channels:
        Per DCS airdrome id, the mission's own ``bases`` channel for that airfield
        (``{alias, title, freqs}``), which the ATIS and the welcome brief give beside the
        DCS tower. Nothing is emitted when empty.
    campaign_data:
        The campaign data table of a mission of a multi-mission campaign — what
        ``veaf-tools campaign next`` wrote to the file the ``CAMPAIGN`` module's
        ``data_file`` names. Emitted as ``veafCampaign.data`` before the module
        initialises; ignored when the module is not enabled.
    radio_presets:
        The named channels of the mission's radio plan (``{side, kind, name, title, freq, mod}``),
        which ``veafRadioPresets`` sends to DCSServerBot for the website's live radio. Nothing is
        emitted when empty.

    Returns
    -------
    str
        Complete Lua source ready to be written to ``veaf-config.lua``.
    """
    if header is None:
        raw = t("generated.config_lua.header")
        header = "\n".join(f"-- {line}" if not line.startswith("--") else line for line in raw.splitlines())
    sep = "-" * 141
    lines: list[str] = [sep, header, sep, ""]

    id_to_var = _build_id_to_var()

    # ── Mission identity ───────────────────────────────────────────────────
    mission_cfg: dict = mission_yaml.get("mission") or {}
    if mission_cfg:
        lines.append("-- ── Mission identity ─────────────────────────────────────────────────────────")
        if name := mission_cfg.get("name"):
            lines.append(f"veaf.config.MISSION_NAME = {_lua_text(name)}")
        export_path = mission_cfg.get("export_path")
        if export_path is not None:
            lua_ep = "nil" if not export_path else _lua_text(export_path)
            lines.append(f"veaf.config.MISSION_EXPORT_PATH = {lua_ep}")
        if era := mission_cfg.get("era"):
            lines.append(f"veaf.config.era = veaf.ERA.{era}")
        if mission_cfg.get("silence_atc_on_all_airbases"):
            lines.append("veaf.silenceAtcOnAllAirbases()")
        # Emitted only when actually given, the way `SecurityDisabled` and `DynamicSpawn` are: writing it
        # from a Python default would overwrite a `module_settings:` line silently, which is the defect
        # FIX-MODULE-SETTINGS-OVERWRITTEN was about. Silence here leaves `veaf.lua`'s own `true`.
        if "hide_names_from_spawned_groups" in mission_cfg:
            hide = "true" if mission_cfg["hide_names_from_spawned_groups"] else "false"
            lines.append(f"veaf.HideNamesFromSpawnedGroups = {hide}")
        lines.append("")

    # ── In-game message language ───────────────────────────────────────────
    # veaf.t() reads veaf.config.language. mission.yaml's mission.language is the
    # explicit per-mission choice; otherwise fall back to the tools' resolved
    # language (--lang / VEAF_LANG / user config / OS locale / "en"), so a mission
    # built by a French maker defaults to FR in-game and others to their locale.
    language = mission_cfg.get("language") or current_language()
    lines.append(f"veaf.config.language = {_lua_text(language)}")
    lines.append("")

    if mission_channels:
        lines.extend(_emit_mission_channels(mission_channels))
    if radio_presets:
        lines.extend(_emit_radio_presets(radio_presets))

    # ── Security ──────────────────────────────────────────────────────────
    security_cfg: dict = mission_yaml.get("security") or {}
    if security_cfg:
        lines.append("-- ── Security ─────────────────────────────────────────────────────────────────")
        if "disabled" in security_cfg:
            lines.append(f"veaf.SecurityDisabled = {'true' if security_cfg['disabled'] else 'false'}")
        # Both levels, deliberately. Levels rank L0 (90) > L1 (10) > L9 (1), and the gates that
        # matter — marker authentication (checkPassword_L1), the sensitive spawns
        # (veafSpawnCore:142), transport missions — accept L1 or L0 only. Emitting L9 alone gave
        # a password that could not authenticate a marker whatever it was set to; the
        # hand-written v5 missions set both for this exact reason.
        own_hashes: list = security_cfg.get("password_hashes") or []
        if own_hashes:
            # Replace, do not add (SECREV-2 / VMR-040). `veafSecurity.lua` ships two password hashes
            # common to every mission, and they live in a public repository — so declaring your own
            # used to *widen* the set rather than close it: the well-known password still opened the
            # mission. `password_MM` five lines below has always been replaced rather than extended;
            # there was no reason for the asymmetry.
            #
            # L0 is cleared too, and that is not incidental: `checkPassword_L1` accepts L1 **or L0**,
            # so leaving the shipped L0 hash in place would keep opening every L1 gate and make this
            # change decorative. Consequence to know: on a mission that declares its own hashes,
            # nothing grants the ADMIN tier by password any more — ADMIN comes from the pilot's level
            # in veaf-pilots.txt, which is how a server identifies its administrators anyway.
            lines.append("veafSecurity.password_L0 = {}")
            lines.append("veafSecurity.password_L1 = {}")
            lines.append("veafSecurity.password_L9 = {}")
        for hash_val in own_hashes:
            lines.append(f"veafSecurity.password_L1[{_lua_key(hash_val)}] = true")
            lines.append(f"veafSecurity.password_L9[{_lua_key(hash_val)}] = true")
        mm_hashes: list = security_cfg.get("password_mm_hashes") or []
        if mm_hashes:
            lines.append("veafSecurity.password_MM = {}")
            for hash_val in mm_hashes:
                lines.append(f"veafSecurity.password_MM[{_lua_key(hash_val)}] = true")
        lines.append("")

    # ── Global log level ──────────────────────────────────────────────────
    if global_log_level := mission_yaml.get("global_log_level"):
        lines.append("-- ── Global log level ─────────────────────────────────────────────────────────")
        lines.append(f"veaf.ForcedLogLevel = {_lua_text(global_log_level)}")
        lines.append("")

    # ── Settings ──────────────────────────────────────────────────────────
    settings: dict = mission_yaml.get("settings") or {}
    if settings:
        lines.append("-- ── Settings ─────────────────────────────────────────────────────────────────")
        for key, value in settings.items():
            lines.append(f"veaf.config.{key} = {_to_lua_scalar(value, f'veaf.config.{key}')}")
        lines.append("")

    # ── Module settings (FIX-CONVERT-V5-SILENT-LOSSES ticket 04) ──────────
    # `settings:` above writes `veaf.config.<key>` only. A v5 mission also set scalars straight on
    # a module table — `veafSkynet.DelayForStartup`, `veafRadio.RadioMenuName` — and half of them
    # reached neither mission.yaml nor the generated Lua (#725). Keyed by the full Lua target so a
    # setting nobody enumerated is carried too.
    module_settings: dict = mission_yaml.get("module_settings") or {}
    # A documented `mission:` field beats a leftover hatch entry for the same Lua target: without this
    # the hatch is emitted later and wins, so the field the reference documents would do nothing.
    module_settings = _drop_superseded_module_settings(module_settings, mission_yaml.get("mission") or {})
    if module_settings:
        lines.append("-- ── Module settings ──────────────────────────────────────────────────────────")
        for key, value in module_settings.items():
            # Guarded, not generic-to-a-fault: this must stay a migration path for VEAF settings,
            # not a hatch letting a mission.yaml assign anywhere in the Lua runtime.
            if not re.fullmatch(r"veaf\w*(?:\.\w+)+", str(key)):
                raise ValueError(
                    f"module_settings: {key!r} is not a VEAF module setting "
                    "(expected something like 'veafSkynet.DelayForStartup')"
                )
            lines.append(f"{key} = {_to_lua_scalar(value, str(key))}")
        lines.append("")

    # ── Guided checklists ─────────────────────────────────────────────────
    # Registered before the module block: veafAssist.initialize() reads the catalogue
    # to build its radio menu, so the data has to be there first.
    if checklists:
        lines.append("-- ── Guided checklists (assistance) ───────────────────────────────────────────")
        lines.append("if veafAssist then")
        lines.extend(emit_checklists_lua(checklists, checklist_images, language=language))
        lines.append("end")
        lines.append("")

    # ── CTLD 2 start-up (FIX-CTLD-NEVER-INITIALIZED) ──────────────────────
    # CTLD 2's own configuration is the mission's ctld-config.yaml, injected as CTLD_userConfig.lua
    # right before CTLD.lua (ADR 0016) — except for the airbase-logistics settings, which VEAF Lua
    # reads at runtime from veaf.config and which are therefore emitted here (FEAT-CTLD-AIRBASE-
    # LOGISTICS ticket 05). What CTLD itself needs is the start-up call: CTLD_userConfig.lua sets
    # ctld.dontInitialize, and veaf.lua only *registers* CTLD as a module (order 50), a registration
    # consumed solely by veaf.initialize() — which this generated file never calls, initializing each
    # module one by one instead. Without the line below the engine never starts: no radio menu, and
    # the first spawnFob dies inside CTLD on a configuration that was never loaded.
    #
    # Emitted BEFORE the module block on purpose. Order 50 puts CTLD ahead of veafGrass (150)
    # and veafAssets (160), the two modules that call into it; a generated file has no
    # ordering but its own, so the call has to come first here too. The veaf.config settings are
    # written before it so veafTransportMission, initialized later in the module block, resolves them.
    if _community_enabled(mission_yaml, "ctld"):
        lines.append("-- ── CTLD 2 ───────────────────────────────────────────────────────────────────")
        lines.append("-- Configuration lives in ctld-config.yaml (edit it with ctld-tools); this only starts it.")
        # Only the keys the maker actually set are written; an absent one falls back to its default in
        # veafTransportMission. `_to_lua_scalar` renders a boolean as a real Lua true/false, never a
        # string — `"false"` is truthy in Lua and would silently enable the feature for a maker who
        # typed the word instead of the value, which is exactly what the validator also rejects.
        ctld_cfg = mission_yaml.get("community_scripts", {}).get("ctld")
        if isinstance(ctld_cfg, dict):
            for setting_key in (
                "manage_airbase_logistics",
                "airbase_logistics_radius",
                "airbase_occupation_radius",
                "airbase_logistics_tick",
            ):
                if setting_key in ctld_cfg:
                    lines.append(
                        f"veaf.config.{setting_key} = {_to_lua_scalar(ctld_cfg[setting_key], f'veaf.config.{setting_key}')}"
                    )
        if _initialized_by_mission(ctld_cfg):
            _emit_initialized_by_mission(lines, "ctld")
        else:
            _emit_guarded_init(lines, "CTLD", ["if ctld then", "    veaf.ctld_initialize()", "end"])
        lines.append("")

    opposition_block = mission_yaml.get("opposition")
    opposition_init: list[str] = []
    if opposition_block is not None:
        opposition_configure, opposition_init = emit_opposition_block(opposition_block)
        lines.extend(opposition_configure)

    # ── Module configuration + initialization ─────────────────────────────
    # Accept both `modules:` (new) and `lua_modules:` (legacy) keys.
    raw_lua_modules: dict = mission_yaml.get("lua_modules") or {}
    lua_modules: dict = {k: _normalize_module_cfg(v) for k, v in raw_lua_modules.items()}
    qra_section: dict = mission_yaml.get("qra") or {}
    cap_missions: list = mission_yaml.get("cap_missions") or []
    combat_missions_data: list = mission_yaml.get("combat_missions") or []
    # Copied: the dependency check below may add to it, and the caller's mission must not change.
    external_modules: dict = dict(mission_yaml.get("external_modules") or {})

    if lua_modules:
        # ── MODUX-002: error on mandatory modules with any enable/enabled key ──
        effective_modules: dict = dict(lua_modules)
        for mandatory_id in MANDATORY_MODULES:
            mcfg = effective_modules.get(mandatory_id, {})
            if isinstance(mcfg, dict) and ("enable" in mcfg or "enabled" in mcfg):
                bad_val = mcfg.get("enabled", mcfg.get("enable"))
                logger.error(t("builder.mandatory_module_enable", module=mandatory_id, value=bad_val))

        # ── MODUX-003: auto-resolve missing/disabled dependencies ─────────
        effective_modules = _resolve_deps(effective_modules, external_modules)

        lines.append("-- ── Module configuration + initialization ────────────────────────────────────")
        lines.append("")

        # Determine full ordered list: known order + unknown modules + INTERPRETER
        known_order_set = set(_MODULE_INIT_ORDER)
        all_module_ids = {m["id"] for m in get_modules()}
        extra_ids = [mid for mid in effective_modules if mid not in known_order_set and mid in all_module_ids]
        ordered_ids = [mid for mid in _MODULE_INIT_ORDER if mid != "INTERPRETER"] + extra_ids + ["INTERPRETER"]

        # ── MODUX-001: track category to emit comment headers ─────────────
        current_category: str | None = None

        for mod_id in ordered_ids:
            mod_cfg: dict | None = effective_modules.get(mod_id)
            if mod_cfg is None:
                continue

            # Emit category header when entering a new category
            cat = _MODULE_TO_CATEGORY.get(mod_id)
            if cat and cat != current_category:
                current_category = cat
                lines.append(f"-- ── {cat} ──")
                lines.append("")

            enabled = _get_module_enabled(mod_cfg, True)
            log_level: str | None = mod_cfg.get("logLevel")

            if not enabled:
                # Disabled: emit only the setConfig(enable=false)
                lines.append(f'veaf.setConfig("{mod_id}", "enable", false)')
                if log_level:
                    lines.append(f'veaf.setConfig("{mod_id}", "logLevel", {_lua_text(log_level)})')
                lines.append("")
                continue

            # Per-module log level override
            if log_level:
                lines.append(f'veaf.setConfig("{mod_id}", "logLevel", {_lua_text(log_level)})')

            # Additional setConfig keys (not special keys handled elsewhere)
            for key, value in mod_cfg.items():
                if key in _SKIP_SETCONFIG_KEYS:
                    continue
                lines.append(
                    f'veaf.setConfig("{mod_id}", {_lua_text(key)}, {_to_lua_scalar(value, f"{mod_id}.{key}")})'
                )

            if _initialized_by_mission(mod_cfg):
                _emit_initialized_by_mission(lines, mod_id)
                lines.append("")
                continue

            var_name = id_to_var.get(mod_id)
            if not var_name:
                lines.append(f"-- {t('generated.config_lua.module_skipped', id=mod_id)}")
                lines.append("")
                continue

            block = [f"if {var_name} then"]
            _emit_module_body(
                block, mod_id, mod_cfg, var_name, qra_section, cap_missions, combat_missions_data, campaign_data
            )
            block.append("end")
            _emit_guarded_init(lines, mod_id, block)
            lines.append("")

    lines.extend(opposition_init)

    # ── Community-script enable flags (FIX-VEAF-MODULE-GATING) ────────────
    # Tell the framework which community libs the mission disabled, so its runtime
    # integration gates (`if ctld and veaf.isEnabled("ctld")`) leave that lib's
    # global alone — e.g. when the mission ships its own version via custom_scripts.
    # MiST is never reported here — see _NEVER_REPORTED_AS_DISABLED.
    from mission_tools.mission_constants import get_community_script_files

    disabled_community = [
        s["id"]
        for s in get_community_script_files()
        if s["id"] not in _NEVER_REPORTED_AS_DISABLED and not _community_enabled(mission_yaml, s["id"])
    ]
    if disabled_community:
        lines.append("-- ── Community scripts disabled (VEAF leaves their globals alone) ──────────────")
        for sid in disabled_community:
            lines.append(f'veaf.setConfig("{sid}", "enable", false)')
        lines.append("")

    # ── External modules ──────────────────────────────────────────────────
    skynet_cfg: dict = external_modules.get("skynet") or {}
    if skynet_cfg.get("enabled"):
        include_red = skynet_cfg.get("include_red_in_radio", False)
        debug_red = skynet_cfg.get("debug_red", False)
        include_blue = skynet_cfg.get("include_blue_in_radio", False)
        debug_blue = skynet_cfg.get("debug_blue", False)
        r = "true" if include_red else "false"
        dr = "true" if debug_red else "false"
        b = "true" if include_blue else "false"
        db = "true" if debug_blue else "false"
        lines.append("-- ── Skynet-IADS ──────────────────────────────────────────────────────────────")
        skynet_block = ["if veafSkynet then"]
        # Emitted **only when the field is given**, the way `veaf.SecurityDisabled` is handled above.
        #
        # It used to be written unconditionally from a `False` default, right before `initialize()`. A
        # mission that set the same variable through the `module_settings:` hatch got it written ~145
        # lines earlier and silently undone here — the setting was visibly present in the generated Lua
        # and inert. That broke `verify-mission-c`, the mission whose job is to verify this very feature,
        # from 2026-08-20 until it was found on 2026-08-22: its Skynet checks ran with dynamic spawn off
        # and would have reported the documented default as a measurement.
        #
        # Not emitting the line is safe rather than a behaviour change: `veafSkynet.lua` already declares
        # `veafSkynet.DynamicSpawn = false`, so a mission that never mentions the field keeps that
        # default. An explicit `dynamic_spawn: false` is a statement and still overrides a hatch.
        if "dynamic_spawn" in skynet_cfg:
            ds = "true" if skynet_cfg["dynamic_spawn"] else "false"
            skynet_block.append(f"    veafSkynet.DynamicSpawn = {ds}")
        # The spotter network, emitted under the same rule and for the same reason: a line written
        # from a Python default lands after the `module_settings:` hatch and silently undoes it.
        #
        # The two numbers are written by a mission maker in the units a mission maker thinks in —
        # kilometres and km/h — and stored by the Lua in metres and metres per second. The conversion
        # happens here, once, rather than at every use inside the module.
        if "spotter_network" in skynet_cfg:
            sn = "true" if skynet_cfg["spotter_network"] else "false"
            skynet_block.append(f"    veafSkynet.SpotterNetwork = {sn}")
        radio_range_km = _skynet_number(skynet_cfg, "spotter_radio_range_km", "km", 20)
        if radio_range_km is not None:
            radio_range_m = radio_range_km * 1000
            skynet_block.append(
                f"    veafSkynet.SpotterRadioRange = {_to_lua_scalar(_whole_if_it_can_be(radio_range_m))}"
            )
        # km/h to m/s. A speed is exposed rather than a hop period on purpose: the period is
        # range / speed, so exposing both would let widening the range silently double how fast
        # an alert crosses the map.
        speed_kmh = _skynet_number(skynet_cfg, "spotter_propagation_speed_kmh", "km/h", 3600)
        if speed_kmh is not None:
            speed_ms = speed_kmh / 3.6
            skynet_block.append(
                f"    veafSkynet.SpotterPropagationSpeed = {_to_lua_scalar(_whole_if_it_can_be(speed_ms))}"
            )
        spotter_view = _spotter_view_mode(skynet_cfg)
        if spotter_view is not None:
            skynet_block.append(f"    veafSkynet.SpotterView = {_lua_text(spotter_view)}")
        # Skynet 3.5.0's last line of defence and coverage sweep, under the same "only when the
        # field is given" rule as everything above it. The radii are written in kilometres and
        # stored in metres, like the spotter range.
        if "last_line_of_defence" in skynet_cfg:
            lld = "true" if skynet_cfg["last_line_of_defence"] else "false"
            skynet_block.append(f"    veafSkynet.LastLineOfDefence = {lld}")
        # The example in the warning is each bound's own default, not a shared one: suggesting 10 for
        # the maximum would tell an author to collapse the 10-15 spread the feature exists for.
        for key, lua_name, example_km in (
            ("last_line_of_defence_min_radius_km", "LastLineOfDefenceMinRadius", 10),
            ("last_line_of_defence_max_radius_km", "LastLineOfDefenceMaxRadius", 15),
        ):
            radius_km = _skynet_number(skynet_cfg, key, "km", example_km)
            if radius_km is not None:
                skynet_block.append(
                    f"    veafSkynet.{lua_name} = {_to_lua_scalar(_whole_if_it_can_be(radius_km * 1000))}"
                )
        persistence_s = _skynet_number(skynet_cfg, "last_line_of_defence_persistence_s", "seconds", 45)
        if persistence_s is not None:
            skynet_block.append(
                f"    veafSkynet.LastLineOfDefencePersistence = {_to_lua_scalar(_whole_if_it_can_be(persistence_s))}"
            )
        coverage_s = _skynet_number(skynet_cfg, "coverage_refresh_interval_s", "seconds", 10)
        if coverage_s is not None:
            skynet_block.append(
                f"    veafSkynet.CoverageRefreshInterval = {_to_lua_scalar(_whole_if_it_can_be(coverage_s))}"
            )
        # Skynet's set-up warnings reach every player's screen (#1296): the Lua keeps them off by
        # default, so the line is written only when the key is given, under the same rule as above.
        if "setup_warnings_on_screen" in skynet_cfg:
            sw = "true" if skynet_cfg["setup_warnings_on_screen"] else "false"
            skynet_block.append(f"    veafSkynet.SetupWarningsOnScreen = {sw}")
        if _initialized_by_mission(skynet_cfg):
            _emit_initialized_by_mission(lines, "SKYNET")
        else:
            skynet_block.append(f"    veafSkynet.initialize({r}, {dr}, {b}, {db})")
        skynet_block.append("end")
        _emit_guarded_init(lines, "SKYNET", skynet_block)
        lines.append("")

    # No CTLD configuration block: CTLD 2 is configured by the mission's ctld-config.yaml,
    # injected as CTLD_userConfig.lua right before CTLD.lua by the builder. Its start-up call
    # is emitted above, before the module block, where its ordering is explained.
    # See docs/adr/0016-ctld2-sidecar-configuration.md.

    csar_cfg: dict = external_modules.get("csar") or {}
    if csar_cfg.get("enabled"):
        lines.append("-- ── CSAR configuration ───────────────────────────────────────────────────────")
        lines.append("-- Note: CSAR.lua must be loaded by mission-script.lua before this block.")
        csar_block = ["if csar then"]
        csar_props = {k: v for k, v in csar_cfg.items() if k not in ("enabled", INITIALIZED_BY_MISSION_KEY)}
        for key, value in csar_props.items():
            csar_block.append(f"    csar.{key} = {_to_lua_scalar(value, f'csar.{key}')}")
        if _initialized_by_mission(csar_cfg):
            _emit_initialized_by_mission(lines, "CSAR")
        else:
            csar_block.append("    csar.initialize()")
        csar_block.append("end")
        _emit_guarded_init(lines, "CSAR", csar_block)
        lines.append("")

    # TheUniversalMission (TUM) — community script with no config, only an init call.
    if _community_enabled(mission_yaml, "tum"):
        lines.append("-- ── TheUniversalMission (TUM) ────────────────────────────────────────────────")
        lines.append("-- Note: TheUniversalMission.lua must be loaded by mission-script.lua before this block.")
        _emit_guarded_init(lines, "TUM", ["if TUM then", "    TUM.initialize()", "end"])
        lines.append("")

    _warn_on_shadowed_module_settings(module_settings, lines)

    source = "\n".join(lines)
    # The last thing this function does is read back what it wrote. On 2026-09-01 a
    # generated file that did not parse shipped inside a `.miz` and was only found in
    # `dcs.log`, after the mission was loaded — DCS refuses the *whole* file, so nothing
    # initialised. Whatever the reason a value ends up malformed, this is the boundary
    # where the build learns about it instead of the player.
    check_lua_syntax(source)
    return source


def generate_mission_yaml_template(
    modules: list | None = None,
    enabled_module_ids: set[str] | None = None,
) -> str:
    """Produce a fully-commented ``mission.yaml`` template.

    Parameters
    ----------
    modules:
        List of :class:`~veaf_libs.lua_module_scanner.LuaModule` dicts.
        If *None*, :func:`get_modules` is called.
    enabled_module_ids:
        Set of module IDs to mark as ``enable: true`` (uncommented).
        All others are commented out.  If *None*, all modules appear
        as commented-out examples.
    """
    from mission_tools.mission_constants import get_community_script_files

    if modules is None:
        modules = get_modules()
    enabled_set: set[str] = enabled_module_ids or set()

    lines: list[str] = []

    # ── File header ───────────────────────────────────────────────────────
    lines.extend(_yaml_comment("generated.mission_yaml.header"))
    lines.append("")

    # ── YAML syntax quick reference (UX-005) ─────────────────────────────
    lines.extend(yaml_syntax_header())
    lines.append("")

    # ── Global log level ──────────────────────────────────────────────────
    lines.extend(global_log_level_section())
    lines.append("")

    # ── Mission identity ──────────────────────────────────────────────────
    lines.extend(mission_identity_section())
    lines.append("")

    # ── Security ──────────────────────────────────────────────────────────
    lines.extend(security_section())
    lines.append("")

    # ── Generic settings ──────────────────────────────────────────────────
    lines.extend(_yaml_comment("generated.mission_yaml.section.settings"))
    lines.append("# settings:")
    lines.append("#   MY_SETTING: my-value")
    lines.append("")

    # ── Module configuration (UX-003: unified modules: block) ────────────
    lines.extend(_yaml_comment("generated.mission_yaml.section.modules"))
    lines.append("#")
    lines.append("modules:")

    # Emit VEAF module entries in recommended order
    ordered_ids = _MODULE_INIT_ORDER
    all_module_map = {m["id"]: m for m in modules}
    all_ordered = [mid for mid in ordered_ids if mid in all_module_map]
    remaining = [mid for mid in all_module_map if mid not in set(ordered_ids)]

    current_category: str | None = None
    for mid in all_ordered + remaining:
        cat = _MODULE_TO_CATEGORY.get(mid)
        if cat and cat != current_category:
            current_category = cat
            mandatory_note = " (mandatory — cannot be disabled)" if cat == "Infrastructure" else ""
            lines.append(f"  # ── {cat}{mandatory_note} ──")
        is_enabled = mid in enabled_set
        yaml_key = f'"{mid}"' if not re.match(r"^[A-Za-z_]\w*$", mid) else mid
        if is_enabled:
            lines.extend(yaml_module_entry(yaml_key, mid))
            # Show init params example for known modules
            if mid in _MODULE_INIT_PARAMS:
                lines.append("    # init:")
                for yaml_k, default in _MODULE_INIT_PARAMS[mid]:
                    lines.append(f"    #   {yaml_k}: {_to_lua_scalar(default)}")
            # Show data subsections for special modules
            if mid == "RADIO":
                lines += [
                    "    # user_menus:            # Mission-Master F10 menus in YAML (FEAT-RADIO-YAML-MENUS)",
                    '    #   restrict_to_group: "MM Ctrl"   # optional: DCS group name; absent = global menu',
                    "    #   tree:",
                    '    #     - menu: "Flags"',
                    "    #       items:",
                    '    #         - { command: "Enable ALPHA", action: flag.on, flag: "alpha" }',
                    '    #         - { command: "Start QRA North", action: qra.start, qra: "QRA-North" }',
                ]
            if mid == "ASSETS":
                lines.append("    # assets:  # list of asset entries")
                lines.append("    #   - sort: 1")
                lines.append("    #     name: T1-Arco")
                lines.append('#     #     description: "Arco (KC-135)"')
                lines.append('#     #     information: "Tacan 64Y\\nU290.50"')
            elif mid == "NAMEDPOINTS":
                lines.append("    # custom_points:  # list of custom POIs")
                lines.append("    #   - name: Battle Area Alpha")
                lines.append('    #     lat: "41.123456"')
                lines.append('    #     lon: "44.987654"')
            elif mid == "QRA":
                lines += [
                    "    # silence_all: false",
                    "    # definitions:",
                    "    #   - name: Base QRA",
                    "    #     coalition: RED           # RED | BLUE | NEUTRAL",
                    "    #     enemy_coalitions:",
                    "    #       - BLUE",
                    "    #     trigger_zone: QRA zone",
                    "    #     zone_radius: 30000",
                    "    #     groups_by_enemy_count:",
                    "    #       - enemy_count: 1",
                    "    #         groups:",
                    "    #           - Group1",
                    "    #         random_pick: 1",
                    "    #     delay_before_rearming: 30",
                    "    #     delay_before_activating: 30  # seconds from the first intrusion to the scramble",
                    "    #     active_at_start: true    # false = declared but not armed (wait for qra.start)",
                ]
        else:
            lines.append(f"  # {yaml_key}:")
            lines.append("  #   enabled: false")

    # Emit community script entries in the same modules: block (UX-003).
    # SKYNET / CTLD / CSAR carry their config nested here too — there is no
    # separate external_modules: section any more (MODULES-UNIFY).
    for doc_line in _yaml_comment("generated.mission_yaml.section.external"):
        lines.append(f"  {doc_line}" if doc_line.startswith("#") else doc_line)
    lines.append("  # ── Community scripts ──")
    for script in get_community_script_files():
        sid = script["id"]
        upper = sid.upper()
        if upper == "SKYNET":
            lines += [
                f"  # {sid}:",
                "  #   enabled: false",
                "  #   include_red_in_radio: false",
                "  #   debug_red: false",
                "  #   include_blue_in_radio: false",
                "  #   debug_blue: false",
                "  #   dynamic_spawn: false     # integrate groups spawned during the mission into the IADS",
                "  #   spotter_network: false          # ground units see aircraft and pass the word along the radio net",
                "  #   spotter_radio_range_km: 20      # how far one unit can relay; below ~20 the net stays in islands",
                "  #   spotter_propagation_speed_kmh: 3600  # how fast an alert crosses the map (hop = range / speed)",
                '  #   spotter_view: "off"             # "off" | "on" | "radio" — F10 map view of who is seeing what.',
                "  #                                   # QUOTE IT: YAML reads a bare on/off as a boolean.",
                '  #                                   # "radio" puts an on/off in the F10 menu instead of drawing at once.',
                "  #                                   # The view is COALITION-wide: every pilot of that side sees it.",
                "  #   last_line_of_defence: true      # a dark site keeps a short radius of its own and lights up inside it",
                "  #   last_line_of_defence_min_radius_km: 10   # each site draws its own radius between the two bounds",
                "  #   last_line_of_defence_max_radius_km: 15",
                "  #   last_line_of_defence_persistence_s: 45   # how long it stays lit after the last pass",
                "  #   coverage_refresh_interval_s: 10          # how often the radar coverage graph is swept (0 = never)",
                "  #   setup_warnings_on_screen: false          # Skynet's set-up warnings on every player's screen (always in dcs.log)",
            ]
        elif upper == "CTLD":
            # CTLD 2's own configuration is the mission's ctld-config.yaml (ADR 0016), so it takes no
            # settings: block here — advertising one would invite writing values the build silently
            # drops. The flags VEAF itself reads are the exception and are shown expanded, disabled or
            # not: a flag nobody can see is a flag nobody knows about, which is the defect this option
            # was added for. `manage_logistics` is consumed by the builder; the four airbase-logistics
            # keys are emitted into veaf-config.lua for VEAF Lua (FEAT-CTLD-AIRBASE-LOGISTICS ticket 05).
            lines += [
                f"  # {sid}:                  # configured in ctld-config.yaml (edit it with ctld-tools)",
                "  #   enabled: false",
                "  #   manage_logistics: true   # register every carrier and FARP ammo dump as a CTLD loading point",
                "  #   manage_airbase_logistics: true   # register every airdrome as a CTLD logistic zone; false to opt out",
                "  #   airbase_logistics_radius: 250    # metres of logistic zone around each airfield's stand",
                "  #   airbase_occupation_radius: 2000  # metres a captured or neutral field probes for ground units",
                "  #   airbase_logistics_tick: 30       # seconds between two evaluations of every airfield",
            ]
        elif upper == "CSAR":
            lines += [
                f"  # {sid}:",
                "  #   enabled: false",
                f"  #   settings:                # {sid.lower()}.xxx = value pairs",
                "  #     enableAllslots: true",
            ]
        else:
            lines.append(f"  # {sid}: true")

    # ── CAP missions ──────────────────────────────────────────────────────
    lines.append("")
    lines.extend(_yaml_comment("generated.mission_yaml.section.cap"))
    lines += [
        "# cap_missions:",
        "#   - group_name: CAP Group",
        "#     menu_name: CAP",
        "#     briefing: CAP mission briefing",
        "#     default: false",
        "#     activated: true",
    ]

    # ── Combat missions ───────────────────────────────────────────────────
    lines.append("")
    lines.extend(_yaml_comment("generated.mission_yaml.section.combat"))
    lines += [
        "# combat_missions:",
        "#   - name: Mission Name",
        "#     friendly_name: Display Name",
        "#     secured: false",
        "#     radio_menu_enabled: true",
        "#     briefing: |",
        "#       Multi-line briefing text here.",
        "#     elements:",
        "#       - name: Element Name",
        "#         groups:",
        "#           - Group1",
        "#           - Group2",
        "#         scalable: true",
    ]

    # ── Build pipeline ─────────────────────────────────────────────────────
    lines.append("")
    lines.extend(pipeline_section())

    return "\n".join(lines) + "\n"
