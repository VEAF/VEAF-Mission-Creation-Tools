"""Build the next mission of a campaign from its state (ticket 09).

What the tools apply is everything the state decides: who owns each airbase, and so where each side's
dynamic slots are; the campaign data table the runtime module reads (garrisons with their losses,
reserves, destroyed scenery); the `CAMPAIGN` module in `mission.yaml`; and the factual half of the
strategic briefing. The mission itself — objectives, packages, the narrative — is designed on top of
that folder afterwards, by Claude through the MCP, never instead of it.
"""

from __future__ import annotations

import re
import shutil
import unicodedata
from dataclasses import dataclass, field
from pathlib import Path
from typing import Any

import yaml
from mission_tools.mission_yaml_editor import load_yaml, save_yaml
from veaf_libs.ctld_config import CTLD_CONFIG_FILENAME
from veaf_libs.dcs_airdromes import airdrome_id_for_name, airdromes_for_theatre
from veaf_libs.i18n import language, t
from veaf_mission_mcp.airbase import set_airbase_coalition
from veaf_mission_mcp.mission_folder import load_folder_mission
from veaf_mission_mcp.mission_settings import read_briefing, set_briefing

from campaign_manager.briefing_prose import BriefingProse, MissionPage
from campaign_manager.mission_conditions import MissionConditions, fit_folder_cloud_base, set_conditions
from campaign_manager.models import COALITIONS, CampaignDefinition, CampaignState, Objective
from campaign_manager.national_economy import NationalEconomy
from campaign_manager.objective_waypoints import flight_plan_numbers, write_objective_waypoints, zone_waypoint_numbers
from campaign_manager.radio_plan import complete_campaign_kinds, write_campaign_radio_plan
from campaign_manager.turn_manager import describe_change, enemy_of, evaluate_objectives, garrison_strength, outcome

#: The data table, in the mission folder, the build turns into `veafCampaign.data`.
DATA_FILE = "src/campaign-data.yaml"

#: The factual part of the strategic briefing, one file per language, at the mission folder's root.
BRIEFING_FILE = "strategic-situation.{lang}.txt"

#: The languages the briefing is written in.
BRIEFING_LANGUAGES: tuple[str, ...] = ("fr", "en")

#: What a mission folder copied from the template leaves behind: build output is not a template.
_NOT_COPIED = shutil.ignore_patterns("build", "*.miz.bak", "__pycache__")

#: What ends a campaign mission's name: the server's DCSServerBot MizEdit skips a mission carrying it,
#: so the date, time and weather the campaign fixed reach the players (FIX-CAMPAIGN-MISSION-1-FINDINGS
#: ticket 08). The build appends its date after it, so the server's filter looks for it anywhere.
NO_MIZEDIT_MARKER = "NoMizedit"

#: The `security:` keys a squadron's mission must not carry: with none, a pilot listed in the server's
#: `veaf-pilots.txt` passes by his level and nobody types a password (ticket 10).
_SECURITY_OVERRIDES = ("disabled", "password_hashes", "password_mm_hashes")


@dataclass(frozen=True)
class NextMissionReport:
    """What `campaign next` produced."""

    mission: int
    folder: Path
    created: bool
    """Whether the folder was copied from the template now, rather than refreshed."""
    airbases: list[str]
    deck: Path | None = None
    """The strategic briefing deck written next to the folder, or ``None`` when it could not be."""
    conditions: MissionConditions | None = None
    """The date, time and weather fixed in a folder created now; ``None`` on a refresh, which keeps them."""
    mission_deck: Path | None = None
    """The mission briefing deck, written when the folder holds a built mission."""
    waypoints: bool = False
    """Whether `src/waypoints.yaml` was written from the objectives; ``False`` when an edited one was kept."""
    name: str = ""
    """The mission's name, written into `mission.yaml`; the build appends its date to it, unless it is the campaign's
    `mission_file`."""
    security_restored: bool = False
    """Whether security overrides (`disabled`, passwords) were removed from `mission.yaml`."""
    interpreter_commands: list[str] = field(default_factory=list)
    """The `#veafInterpreter` commands a persistent campaign's mission holds: they spawn afresh at every
    restart, outside the save."""
    economy: NationalEconomy | None = None
    """The enemy's economy computed for a chained mission from the factories the players destroyed before."""
    slot_airbases: list[str] = field(default_factory=list)
    """The airfields a persistent campaign's `warehouses.yaml` lists for the player side: every airfield zone,
    whatever its owner, so one captured in flight has its slots ready."""
    dropped_channels: dict[str, list[str]] = field(default_factory=dict)
    """The channels the radio plan written now had no preset for, by radio (``"UHF"``, ``"VHF"``)."""
    stale_briefing: list[str] = field(default_factory=list)
    """The DCS briefing's fields a refresh kept although `dcs_briefing` would write them otherwise now."""


def mission_data(
    campaign: CampaignDefinition, state: CampaignState, numbers: dict[str, int] | None = None
) -> dict[str, Any]:
    """Return the campaign data table of the next mission: `veafCampaign.data` at run time.

    Zones carry their position as the runtime can resolve it — an airbase name, or coordinates the
    runtime converts with `coord.LLtoLO` — so the tools need no projection of their own.

    Args:
        campaign: The validated campaign.
        state: The campaign state the mission starts from.
        numbers: Each zone's waypoint number in the flight plan, when the mission folder's is known; else the
            numbers `campaign next` writes for a persistent campaign.

    Returns:
        Plain data, with the structure the state file has on its way back.
    """
    zones = []
    if numbers is None:
        numbers = zone_waypoint_numbers(campaign, state)
    for zone in campaign.zones:
        zone_state = state.zones[zone.name]
        size = campaign.size_classes[zone.size]
        entry: dict[str, Any] = {
            "name": zone.name,
            "radius": zone.radius,
            "owner": zone_state.owner,
            "size": {
                "size": size.size,
                "defense": size.defense,
                "armor": size.armor,
                "long_range_sam": campaign.has_long_range_sam(zone),
                "medium_range_sam": campaign.has_medium_range_sam(zone),
            },
        }
        if zone.location.airfield:
            entry["airbase"] = zone.location.airfield
        else:
            entry["lat"], entry["lon"] = zone.location.lat, zone.location.lon
        if zone.label != zone.name:
            # the name the players read, the dossier's: the name above stays the key
            entry["label"] = zone.label
        if zone.kind:
            entry["kind"] = zone.kind
        if zone.name in numbers:
            # its steerpoint in the players' flight plan, shown with its name on the map and in the messages
            entry["waypoint"] = numbers[zone.name]
        if zone.garrison:
            # the declared side's garrison: a side that takes the zone draws its own instead
            entry["garrison_list"] = list(zone.garrison)
            entry["declared_side"] = zone.side
        if zone_state.garrison is not None:
            entry["garrison"] = zone_state.garrison
        zones.append(entry)
    return {
        "format_version": state.format_version,
        "campaign": campaign.name,
        "mission": state.mission + 1,
        "missions": campaign.missions,
        "capture_seconds": campaign.capture_seconds,
        "assault_convoys": campaign.rules.assault_convoys,
        "assault_seconds": campaign.rules.assault_seconds,
        "intel_seconds": campaign.rules.intel_seconds,
        "state_write_seconds": campaign.state_write_seconds,
        "objectives": [_objective_data(o) for o in campaign.objectives],
        "zones": zones,
        "connections": [list(connection) for connection in campaign.connections],
        "sides": {side: _side_data(campaign, state, side) for side in COALITIONS},
        "scenery_destroyed": state.scenery_destroyed,
        **_persistent_data(campaign),
    }


def _objective_data(objective: Objective) -> dict[str, Any]:
    """An objective as the runtime reads it: its kind, its zones, and its count when it has one.

    Args:
        objective: One of the campaign's objectives.

    Returns:
        Plain data; a count only for the objectives that count.
    """
    entry: dict[str, Any] = {"kind": objective.kind, "zones": list(objective.zones)}
    if objective.count is not None:
        entry["count"] = objective.count
    # FEAT-CAMPAIGN-DIRECTED-OBJECTIVES: what the new kinds carry, only when they carry it
    for key in ("target", "hold_seconds", "limit", "ceiling"):
        value = getattr(objective, key)
        if value is not None:
            entry[key] = value
    if objective.kind == "deny_area":
        entry["ground"] = objective.ground
    return entry


def _side_data(campaign: CampaignDefinition, state: CampaignState, side: str) -> dict[str, Any]:
    """A side's part of the data table: its reserve, unless a persistent campaign gave it none.

    An episodic campaign always counts its reserves, an empty one meaning nothing left. A persistent
    campaign that declares no reserve for a side means it draws for free: the runtime does that when
    the side has no `reserve` at all.

    Args:
        campaign: The validated campaign.
        state: The campaign state the mission starts from.
        side: ``blue`` or ``red``.

    Returns:
        ``{"reserve": {...}}``, or an empty table.
    """
    if campaign.mode == "persistent" and side not in campaign.declared_reserves:
        return {}
    return {"reserve": dict(state.sides[side].reserve)}


def _persistent_data(campaign: CampaignDefinition) -> dict[str, Any]:
    """What only a persistent campaign's mission carries: its mode, and its live play's settings.

    Args:
        campaign: The validated campaign.

    Returns:
        ``{"persistent": True, "player_side", "dynamic"}``, or an empty table for an
        episodic campaign.
    """
    if campaign.mode != "persistent":
        return {}
    data: dict[str, Any] = {
        "persistent": True,
        "player_side": campaign.player_side,
        "dynamic": campaign.dynamic,
    }
    if campaign.garrison_types:
        data["garrison_types"] = campaign.garrison_types
    data.update(campaign.directed)
    return data


def objective_label(campaign: CampaignDefinition, objective: Objective) -> str:
    """Say an objective in the current language, the zones by the name the players read.

    Args:
        campaign: The validated campaign.
        objective: One of its objectives.

    Returns:
        The objective as a short phrase.
    """
    labels = ", ".join(campaign.zone(name).label for name in objective.zones)
    return t(f"campaign.objective.{objective.kind}", zones=labels, count=objective.count, target=objective.target)


def strategic_situation(campaign: CampaignDefinition, state: CampaignState) -> str:
    """Write the factual part of the next mission's strategic briefing, in the current language.

    The front, what changed in the last mission, the enemy's state, the objectives and the missions
    left; for a persistent campaign, how it is won instead of the objectives and the missions left. The narrative — what the enemy intends, what is asked of the players — is not here.

    Args:
        campaign: The validated campaign.
        state: The campaign state the mission starts from.

    Returns:
        Plain text, one fact per line.
    """
    mission = state.mission + 1
    persistent = campaign.mode == "persistent"
    header = (
        t("campaign.briefing.header_persistent")
        if persistent
        else t("campaign.briefing.header", mission=mission, missions=campaign.missions)
    )
    lines = [header, ""]
    for side in (*COALITIONS, "neutral"):
        held = [zone.label for zone in campaign.zones if state.zones[zone.name].owner == side]
        if held:
            lines.append(t(f"campaign.briefing.held.{side}", zones=", ".join(held)))
    if state.history:
        last = state.history[-1]
        lines += ["", t("campaign.briefing.last_mission", mission=last["mission"])]
        lines += [f"- {describe_change(change)}" for change in last["changes"]] or [t("campaign.briefing.quiet")]
    enemy = enemy_of(campaign.player_side)
    reserve = state.sides[enemy].reserve
    lines.append("")
    # a persistent side with no reserve declared draws for free: "0 blindés" would be a lie
    if not persistent or enemy in campaign.declared_reserves:
        lines.append(
            t(
                "campaign.briefing.enemy_reserve",
                armor=reserve.get("armor", 0),
                air_defense=reserve.get("air_defense", 0),
                transport=reserve.get("transport", 0),
            )
        )
    for zone in campaign.zones:
        zone_state = state.zones[zone.name]
        if zone_state.owner != enemy:
            continue
        strength = garrison_strength(zone_state.garrison)
        if strength is None:
            lines.append(t("campaign.briefing.enemy_zone_unknown", zone=zone.label))
        else:
            lines.append(t("campaign.briefing.enemy_zone", zone=zone.label, strength=strength))
    lines += ["", t("campaign.briefing.objectives")]
    if persistent:
        if not campaign.objectives:
            # no objective declared: the runtime judges the mission on the zones held only
            lines.append(t("campaign.briefing.outcome.persistent"))
            return "\n".join(lines) + "\n"
        # the runtime judges the objectives as it flies (FEAT-CAMPAIGN-CHAINED-MISSIONS 01): none is met before the first flight
        lines += [f"- {objective_label(campaign, objective)}" for objective in campaign.objectives]
        lines.append(t("campaign.briefing.outcome.persistent_objectives"))
        return "\n".join(lines) + "\n"
    for objective, met in evaluate_objectives(campaign, state):
        mark = "[x]" if met else "[ ]"
        lines.append(f"{mark} {objective_label(campaign, objective)}")
    left = max(campaign.missions - state.mission, 0)
    lines.append(t(f"campaign.briefing.outcome.{outcome(campaign, state)}", left=left))
    return "\n".join(lines) + "\n"


def _enable_campaign_module(mission_yaml: Path, era: str) -> None:
    """Turn the `CAMPAIGN` module on in `mission.yaml`, pointed at the data file; set the era."""
    data = load_yaml(mission_yaml)
    modules = data.setdefault("modules", {})
    if modules is None:
        modules = data["modules"] = {}
    modules["CAMPAIGN"] = {"enabled": True, "data_file": DATA_FILE}
    mission = data.setdefault("mission", {})
    if mission is None:
        mission = data["mission"] = {}
    mission["era"] = era
    save_yaml(mission_yaml, data)


def enable_support_module(mission_yaml: Path, dynamic: dict[str, Any]) -> bool:
    """Turn the `SUPPORT` module on in `mission.yaml` with the campaign's `dynamic.support`.

    The AWACS and tankers are held by a module of their own (`veafSupport`), which a mission without a campaign
    may use too; a persistent campaign configures it from `campaign.yaml` and hands it its threats at run time.

    Args:
        mission_yaml: The mission's `mission.yaml`.
        dynamic: The campaign's `dynamic:` block.

    Returns:
        Whether the module was set; ``False`` when the campaign names no asset.
    """
    support = dict(dynamic.get("support") or {})
    if not support.get("assets"):
        return False
    data = load_yaml(mission_yaml)
    modules = data.setdefault("modules", {})
    if modules is None:
        modules = data["modules"] = {}
    modules["SUPPORT"] = {"enabled": True, **support}
    save_yaml(mission_yaml, data)
    return True


def enable_skynet_module(mission_yaml: Path, dynamic: dict[str, Any]) -> bool:
    """Turn the `SKYNET` module on in `mission.yaml`, for both sides, unless `dynamic.skynet.enabled` is false.

    Skynet creates a network for each coalition when it starts. The campaign spawns its garrisons later, zone by
    zone, and declares each of its SAM groups itself (`veafCampaign.declareToSkynet`), so the birth-event
    integration is left off: a group declared twice would only be refused, but the rule is one path per spawn.

    Args:
        mission_yaml: The mission's `mission.yaml`.
        dynamic: The campaign's `dynamic:` block.

    Returns:
        Whether the module was set; ``False`` when the campaign turns it off.
    """
    if (dynamic.get("skynet") or {}).get("enabled") is False:
        return False
    data = load_yaml(mission_yaml)
    modules = data.setdefault("modules", {})
    if modules is None:
        modules = data["modules"] = {}
    modules["SKYNET"] = {"enabled": True, "dynamic_spawn": False}
    save_yaml(mission_yaml, data)
    return True


def open_every_campaign_airfield(campaign: CampaignDefinition, mission_folder: Path) -> list[str]:
    """List every airfield zone of the campaign under the player side's `airports:` in `src/warehouses.yaml`.

    With no `airports:` list, the build stocks the airbases a side owns at build time only, so an airfield
    captured in flight had no slot to open (FIX-CAMPAIGN-THIRD-SERVER-FLIGHT ticket 01, Minakh). Listed, an
    airbase is stocked whatever its owner; DCS offers its slots to the side that holds it. An entry already
    there keeps its settings, and nothing else of the file changes.

    Args:
        campaign: The validated campaign.
        mission_folder: The mission folder.

    Returns:
        The airfields now listed; empty when the file is absent or does not declare the player side, which the
        build then leaves without slots, as the mission maker chose.
    """
    path = mission_folder / "src" / "warehouses.yaml"
    names = [zone.location.airfield for zone in campaign.zones if zone.location.airfield]
    if not names or not path.is_file():
        return []
    data = load_yaml(path)
    side = data.get(campaign.player_side) if isinstance(data, dict) else None
    if not isinstance(side, dict):
        return []
    airports = side.get("airports")
    if not isinstance(airports, dict):
        airports = side["airports"] = {}
    for name in names:
        if name not in airports:
            airports[name] = {}
    # the list replaces "every base of the side": a base the mission gives the side outside the campaign's zones
    # (a rear base set in the template) is listed by its id, or it would lose its slots
    for airport_id in rear_base_ids(campaign, mission_folder):
        if airport_id not in airports:
            airports[airport_id] = {}
    save_yaml(path, data)
    return names


def rear_base_ids(campaign: CampaignDefinition, mission_folder: Path) -> list[int]:
    """The airdrome ids of the bases the mission gives the player side outside the campaign's airfield zones.

    Args:
        campaign: The validated campaign.
        mission_folder: The mission folder.

    Returns:
        The ids, in the order of the mission's `warehouses` table.
    """
    zones = {
        airdrome_id_for_name(campaign.theatre, zone.location.airfield)
        for zone in campaign.zones
        if zone.location.airfield
    }
    table = load_folder_mission(mission_folder).warehouses_content or {}
    return [
        airport_id
        for airport_id, entry in (table.get("airports") or {}).items()
        if isinstance(entry, dict)
        and str(entry.get("coalition", "")).lower() == campaign.player_side
        and airport_id not in zones
    ]


def rear_base_names(campaign: CampaignDefinition, mission_folder: Path) -> list[str]:
    """The DCS names of the player side's rear bases (`rear_base_ids`); a base the theatre's table lacks is left out.

    Args:
        campaign: The validated campaign.
        mission_folder: The mission folder.

    Returns:
        The names, in the order of the mission's `warehouses` table.
    """
    names = {airport_id: name for name, airport_id in airdromes_for_theatre(campaign.theatre).items()}
    return [names[airport_id] for airport_id in rear_base_ids(campaign, mission_folder) if airport_id in names]


#: The F10 map view a persistent campaign's mission enforces when it sets none: the players see the enemy
#: their own side has detected, not every garrison, so its strength is learned by reconnaissance
#: (FEAT-DYNAMIC-CAMPAIGN ticket 08; David, 2026-11-15).
PERSISTENT_F10_VIEW = "fog_of_war"


def hide_enemies_on_the_map(mission_yaml: Path) -> bool:
    """Set `mission.forced_options.f10_view` for a persistent campaign, unless the mission sets one.

    Args:
        mission_yaml: The mission's `mission.yaml`.

    Returns:
        Whether the view was set now; ``False`` when the mission already chose one.
    """
    data = load_yaml(mission_yaml)
    mission = data.setdefault("mission", {})
    if mission is None:
        mission = data["mission"] = {}
    options = mission.setdefault("forced_options", {})
    if options is None:
        options = mission["forced_options"] = {}
    if options.get("f10_view"):
        return False
    options["f10_view"] = PERSISTENT_F10_VIEW
    save_yaml(mission_yaml, data)
    return True


def _name_part(text: str) -> str:
    """``La porte de Poti`` → ``La-porte-de-Poti``: ASCII letters, digits and dashes only.

    A part ending in ``ICAO`` gets a dash after it: DCSServerBot reads the four letters after ``ICAO_`` in
    a file name as the weather station to fetch.
    """
    folded = unicodedata.normalize("NFKD", text).encode("ascii", "ignore").decode("ascii")
    part = re.sub(r"[^A-Za-z0-9]+", "-", folded).strip("-")
    return f"{part}-" if part.lower().endswith("icao") else part


def mission_name(campaign: str, number: int, title: str | None, *, fixed_conditions: bool = True) -> str:
    """Return the name of a campaign mission: `Campaign_<campaign>_Mission_<NN>_<title>_NoMizedit`.

    A persistent campaign's mission has no `_NoMizedit`: it runs for weeks, and the server's MizEdit preset gives it
    its real weather and time at each load (David, 2026-11-17).

    Args:
        campaign: The campaign's name.
        number: The mission's number in the campaign.
        title: The mission's title in `briefing.yaml`, or ``None`` before it is designed.
        fixed_conditions: Whether the campaign fixes the mission's date, time and weather, which the marker
            keeps the server from changing.

    Returns:
        The name, ASCII letters, digits, dashes and underscores only.
    """
    parts = ["Campaign", _name_part(campaign), "Mission", f"{number:02d}"]
    if title and _name_part(title):
        parts.append(_name_part(title))
    if fixed_conditions:
        parts.append(NO_MIZEDIT_MARKER)
    return "_".join(parts)


def mission_title(mode: str, page: MissionPage | None, prose: BriefingProse | None) -> str | None:
    """The title the mission's name carries: its page's, else a persistent campaign's operation.

    A persistent campaign written with `axes:` has no mission page; its single mission is the operation.

    Args:
        mode: The campaign's mode, ``episodic`` or ``persistent``.
        page: The coming mission's page of `briefing.yaml`, if any.
        prose: The whole `briefing.yaml`, if any.

    Returns:
        The title, or ``None`` when there is none to give.
    """
    if page:
        return page.title
    if mode == "persistent" and prose and prose.operation:
        return prose.operation
    return None


def _set_squadron_settings(mission_yaml: Path, name: str, *, dated: bool = True) -> bool:
    """Name the mission, silence the ATC unless told otherwise, and give it the server's security.

    Args:
        mission_yaml: The mission's `mission.yaml`.
        name: The name `mission_name` computed, or the campaign's `mission_file`.
        dated: Whether the build appends its date to the file's name; ``False`` writes `date_suffix: false`
            (FEAT-CAMPAIGN-MISSION-FILE), ``True`` removes it.

    Returns:
        Whether a security override was removed.
    """
    data = load_yaml(mission_yaml)
    mission = data.setdefault("mission", {})
    if mission is None:
        mission = data["mission"] = {}
    mission["name"] = name
    if dated:
        mission.pop("date_suffix", None)
    else:
        mission["date_suffix"] = False
    mission.setdefault("silence_atc_on_all_airbases", True)
    security = data.get("security")
    restored = isinstance(security, dict) and any(key in security for key in _SECURITY_OVERRIDES)
    if isinstance(security, dict):
        for key in _SECURITY_OVERRIDES:
            security.pop(key, None)
        if not security:
            del data["security"]
    save_yaml(mission_yaml, data)
    return restored


def opposition_for(players: tuple[int, int], player_side: str) -> dict[str, Any]:
    """Return the `opposition:` block of a mission flown by that many players.

    Sized for the most expected, and following the players airborne armed for air-to-air: a squadron
    that comes short, or whose pilots are not all flying CAP, meets the opposition of those who are,
    once the count has held for a few minutes (ticket 05).

    Args:
        players: The fewest and the most players expected.
        player_side: The coalition the players fly for.

    Returns:
        The block, as mission.yaml holds it.
    """
    return {"level": players[1], "follow": "air_to_air", "players_coalition": player_side.upper()}


#: The CTLD 2 crate section a persistent campaign adds: one "Zone supplies" crate per side, which the
#: runtime consumes to reinforce a friendly zone (FEAT-DYNAMIC-CAMPAIGN ticket 03). CTLD tells crates
#: apart by their weight, so these two are odd enough to clash with none of the shipped ones.
SUPPLY_CRATE_SECTION = "Campaign"
SUPPLY_CRATES: tuple[dict[str, Any], ...] = (
    {"unit": "M 818", "weight": 1009.01, "cratesRequired": 1, "side": 2},
    {"unit": "Ural-375", "weight": 1009.02, "cratesRequired": 1, "side": 1},
)

#: The one-man CTLD 2 troop group a persistent campaign adds, for the spy team (ticket 08).
SPY_GROUP: dict[str, Any] = {"inf": 1}

#: The two-man CTLD 2 troop group a persistent campaign adds, for the demolition team (ticket 15).
SAPPER_GROUP: dict[str, Any] = {"inf": 2}


def add_campaign_cargo(mission_folder: Path, dynamic: dict[str, Any]) -> list[str]:
    """Add to the mission's CTLD 2 catalogue what a persistent campaign's players carry.

    The "Zone supplies" crates, the spy team and the demolition team, under the names
    `dynamic.supply_crate`, `dynamic.intel.spy_troops` and `dynamic.demolition.troops` give, when the
    mission's `ctld-config.yaml` does not have them yet. A mission without that file has no CTLD 2, and
    is left alone.

    Args:
        mission_folder: The mission folder.
        dynamic: The campaign's live play settings.

    Returns:
        What was added, for the report: the crate's and the troop groups' names.
    """
    path = mission_folder / CTLD_CONFIG_FILENAME
    if not path.is_file():
        return []
    crate_name = str(dynamic.get("supply_crate") or "Zone supplies")
    spy_name = str((dynamic.get("intel") or {}).get("spy_troops") or "Spy")
    sapper_name = str((dynamic.get("demolition") or {}).get("troops") or "Sappers")
    data = load_yaml(path)
    facing = data.get("mm_facing")
    if not isinstance(facing, dict):
        return []
    added: list[str] = []
    crates = facing.setdefault("spawnableCrates", {})
    known_crates = {str(crate.get("desc")) for section in crates.values() for crate in (section or [])}
    if crate_name not in known_crates:
        crates[SUPPLY_CRATE_SECTION] = [{**crate, "desc": crate_name} for crate in SUPPLY_CRATES]
        added.append(crate_name)
    groups = facing.setdefault("loadableGroups", [])
    for name, group in ((spy_name, SPY_GROUP), (sapper_name, SAPPER_GROUP)):
        if name not in {str(known.get("name")) for known in groups}:
            groups.append({"name": name, **group})
            added.append(name)
    if added:
        save_yaml(path, data)
    return added


def _set_opposition(mission_yaml: Path, block: dict[str, Any]) -> None:
    """Write the `opposition:` block of `mission.yaml`, keeping the rest of the file.

    The level is the campaign's; any other key already in the block was designed in the mission
    folder (a follow mode, a delay) and is kept, the way a refresh keeps the rest of the design.

    Args:
        mission_yaml: The mission's `mission.yaml`.
        block: The block `opposition_for` computed.
    """
    data = load_yaml(mission_yaml)
    existing = data.get("opposition")
    designed = dict(existing) if isinstance(existing, dict) else {}
    data["opposition"] = {**block, **designed, "level": block["level"]}
    save_yaml(mission_yaml, data)


#: A unit or static named with a command the runtime interpreter runs at every mission start; the mission
#: file escapes the quotes of the name (`#veafInterpreter[\"-samLR\"]`), a YAML source does not.
_INTERPRETER_COMMAND = re.compile(r'#veafInterpreter\[\\?"(.*?)\\?"\]')


def interpreter_commands(mission_folder: Path) -> list[str]:
    """Find the interpreter commands a mission folder places: in its mission file and its YAML sources.

    In a persistent campaign they are outside the save: the interpreter runs them at every start, so what
    they spawn comes back whole after each restart, its losses forgotten, and nobody pays for it. What a
    persistent campaign places belongs in `campaign.yaml`, as zones and garrisons (FEAT-DYNAMIC-CAMPAIGN,
    David 2026-11-16).

    Args:
        mission_folder: The mission folder.

    Returns:
        The commands, each once, sorted.
    """
    source = mission_folder / "src"
    files = list((source / "mission").rglob("*")) + list(source.glob("*.yaml"))
    found: set[str] = set()
    for path in files:
        if path.is_file():
            found.update(_INTERPRETER_COMMAND.findall(path.read_text(encoding="utf-8", errors="replace")))
    return sorted(found)


def _persistent_dcs_briefing(campaign: CampaignDefinition, prose: BriefingProse | None) -> dict[str, str]:
    """A persistent campaign's DCS briefing: the situation, the axes of effort, and the kneeboard for the rest.

    No objectives of the day: the campaign has none (David, 2026-11-17).
    """
    lines: list[str] = []
    if prose and prose.operation:
        lines.append(t("campaign.dcs_briefing.operation", operation=prose.operation.upper()))
    if prose:
        lines.extend(prose.text("mission", "mission"))
        for part in ("political", "economic", "enemy_course_of_action"):
            lines.extend(prose.text("situation", part))
    lines.append(t("campaign.dcs_briefing.persistent"))
    axes = prose.effort() if prose else ()
    axis_lines = [f"{index}. {axis.title}" for index, axis in enumerate(axes, start=1)]
    if axis_lines:
        lines.extend(["", t("campaign.dcs_briefing.axes"), *axis_lines, t("campaign.dossier.axes.note")])
    lines.extend(["", t("campaign.dcs_briefing.kneeboard")])
    fields = {"situation": "\n".join(lines)}
    title = prose.operation if prose and prose.operation else campaign.name
    fields["sortie"] = title
    if axis_lines:
        fields["blue_task"] = "\n".join(axis_lines)
    return fields


def dcs_briefing(
    campaign: CampaignDefinition, state: CampaignState, page: MissionPage | None, prose: BriefingProse | None
) -> dict[str, str]:
    """The DCS briefing of a mission folder just created: what `briefing.yaml` says, then the facts.

    The Syria campaign's sortie name, its opening lines and its blue tasks were typed into the mission table by
    hand, and a mission folder created afresh lost them (2026-11-17). `briefing.yaml` already holds them: the
    operation, the mission statement and the coming mission's tasks.

    Args:
        campaign: The validated campaign.
        state: The state the mission starts from.
        page: The coming mission's page of `briefing.yaml`, or ``None``.
        prose: The whole `briefing.yaml`, or ``None``.

    Returns:
        The fields of `set_briefing`: ``situation`` always, ``sortie`` and ``blue_task`` when written.
    """
    if campaign.mode == "persistent":
        return _persistent_dcs_briefing(campaign, prose)
    head: list[str] = []
    if prose and prose.operation:
        head.append(t("campaign.dcs_briefing.operation", operation=prose.operation.upper()))
    head.extend(prose.text("mission", "mission") if prose else ())
    if campaign.mode == "persistent" and head:
        head.append(t("campaign.dcs_briefing.persistent"))
    situation = strategic_situation(campaign, state)
    fields = {"situation": "\n".join(head) + "\n\n" + situation if head else situation}
    title = page.title if page else (prose.operation if prose else None)
    if title:
        fields["sortie"] = title
    if page and page.tasks:
        fields["blue_task"] = "\n".join(
            f"{index}. {task.title} : {' '.join(task.text)}".rstrip(" :")
            for index, task in enumerate(page.tasks, start=1)
        )
    return fields


def stale_briefing_fields(mission_folder: Path, briefings: list[dict[str, str]]) -> list[str]:
    """The fields of a mission folder's DCS briefing that are not what `campaign next` would write now.

    Args:
        mission_folder: The mission folder.
        briefings: What `dcs_briefing` gives now, in each language: the folder may have been written in another one
            than today's.

    Returns:
        The names of the fields that match none of them, line endings and spaces around a line aside.
    """

    def lines(text: str) -> list[str]:
        return [line.strip() for line in text.strip().splitlines()]

    stored = read_briefing(mission_folder)
    return [
        name
        for name in briefings[0]
        if all(lines(stored[name]) != lines(briefing[name]) for briefing in briefings if name in briefing)
    ]


def prepare_next_mission(
    campaign: CampaignDefinition,
    state: CampaignState,
    campaign_folder: Path,
    mission_folder: Path,
    players: tuple[int, int] | None = None,
    page: MissionPage | None = None,
    prose: BriefingProse | None = None,
    refresh_briefing: bool = False,
) -> NextMissionReport:
    """Create, or refresh, the next mission's folder from the campaign state.

    A folder that does not exist yet is copied from the campaign's mission template, and its date, start
    time and weather are fixed there, one mission and no weather variant. One that does is only
    refreshed — the campaign files rewritten, the airbases set again — so the design already done in
    it, date, time and weather included, survives a second run.

    Args:
        campaign: The validated campaign.
        state: The campaign state the mission starts from.
        campaign_folder: The campaign folder, holding the mission template.
        mission_folder: Where the next mission goes.
        players: How many players are expected tonight, beating `campaign.yaml`'s `players`; with
            neither, the mission's `opposition:` block is left as it is.
        page: The coming mission's page of `briefing.yaml`, whose tasks name the zones its waypoints go
            to; ``None`` for the campaign's objectives.
        prose: The whole `briefing.yaml`, or ``None``.
        refresh_briefing: Whether to write the DCS briefing again on a folder that exists, over what it holds.

    Returns:
        What was produced.

    Raises:
        FileNotFoundError: The template has no `mission.yaml`.
    """
    template = campaign_folder / campaign.mission_template
    created = not mission_folder.exists()
    if created:
        if not (template / "mission.yaml").is_file():
            raise FileNotFoundError(t("campaign.issue.no_template", path=template))
        shutil.copytree(template, mission_folder, ignore=_NOT_COPIED)

    airbases = []
    for zone in campaign.zones:
        if zone.location.airfield:
            owner = state.zones[zone.name].owner
            set_airbase_coalition(
                mission_folder, name=zone.location.airfield, coalition=owner, dynamic_spawn=owner in COALITIONS
            )
            airbases.append(zone.location.airfield)

    # the flight plan first: the zones' numbers are read from what it holds, kept or written
    waypoints = write_objective_waypoints(campaign, page, mission_folder, created=created, state=state)
    numbers = flight_plan_numbers(campaign, mission_folder)
    data_path = mission_folder / DATA_FILE
    data_path.parent.mkdir(parents=True, exist_ok=True)
    data_path.write_text(
        yaml.safe_dump(mission_data(campaign, state, numbers), allow_unicode=True, sort_keys=False), encoding="utf-8"
    )
    for lang in BRIEFING_LANGUAGES:
        with language(lang):
            text = strategic_situation(campaign, state)
        (mission_folder / BRIEFING_FILE.format(lang=lang)).write_text(text, encoding="utf-8")
    stale_briefing: list[str] = []
    if created or refresh_briefing:
        # the mission flies with the facts even if nobody designs it further
        set_briefing(mission_folder, **dcs_briefing(campaign, state, page, prose))
    else:
        # a refresh leaves the briefing alone, since what was written on top of them is design, and says it is stale
        briefings = []
        for lang in BRIEFING_LANGUAGES:
            with language(lang):
                briefings.append(dcs_briefing(campaign, state, page, prose))
        stale_briefing = stale_briefing_fields(mission_folder, briefings)
    _enable_campaign_module(mission_folder / "mission.yaml", campaign.era)
    if campaign.mode == "persistent":
        add_campaign_cargo(mission_folder, campaign.dynamic)
        enable_support_module(mission_folder / "mission.yaml", campaign.dynamic)
        enable_skynet_module(mission_folder / "mission.yaml", campaign.dynamic)
        hide_enemies_on_the_map(mission_folder / "mission.yaml")
        slot_airbases = open_every_campaign_airfield(campaign, mission_folder)
    else:
        slot_airbases = []
    # rewritten on every run: the title arrives with the design, and a test copy is the one that turns
    # security off, never the campaign
    persistent = campaign.mode == "persistent"
    # a persistent campaign may name its file, with no date: the server browser shows it, and a redeploy replaces it
    name = campaign.mission_file or mission_name(
        campaign.name, state.mission + 1, mission_title(campaign.mode, page, prose), fixed_conditions=not persistent
    )
    security_restored = _set_squadron_settings(
        mission_folder / "mission.yaml", name, dated=campaign.mission_file is None
    )
    expected = players or campaign.players
    if expected:
        _set_opposition(mission_folder / "mission.yaml", opposition_for(expected, campaign.player_side))
    # date, time and weather are fixed once, when the folder is created: a refresh keeps what was set since
    # a persistent campaign leaves them to the server's MizEdit preset, which sets them at each load
    conditions = set_conditions(campaign, state, mission_folder) if created and not persistent else None
    # a base outside the preset's range, which a template may carry and a persistent campaign never rewrites
    fit_folder_cloud_base(mission_folder)
    # the radio plan too: written with the folder, the mission maker's afterwards (radio_plan); a refresh only adds
    # the `kind:` a folder written before them lacks, for the website's radio headings
    dropped_channels: dict[str, list[str]] = {}
    if created:
        rear_bases = rear_base_names(campaign, mission_folder) if persistent else []
        dropped_channels = write_campaign_radio_plan(campaign, mission_folder, rear_bases).dropped
    else:
        complete_campaign_kinds(campaign, mission_folder)
    return NextMissionReport(
        mission=state.mission + 1,
        folder=mission_folder,
        created=created,
        airbases=airbases,
        conditions=conditions,
        waypoints=waypoints,
        name=name,
        security_restored=security_restored,
        interpreter_commands=interpreter_commands(mission_folder) if campaign.mode == "persistent" else [],
        slot_airbases=slot_airbases,
        dropped_channels=dropped_channels,
        stale_briefing=stale_briefing,
    )
