"""A persistent campaign's radio plan (FEAT-DYNAMIC-CAMPAIGN ticket 20, David's plan of 2026-11-17).

The first server evening flew on the scaffold's Open Training plan of the Caucasus: Batumi and Kutaisi on the
kneeboards of a Syria campaign, carriers that were not there, no AWACS. David's plan for a persistent campaign:

- **VHF** (the airfields' radio in the VEAF convention): channel 1 "Home Base", which each pilot sets to the field
  he took off from, then the players' side's airfields, with the frequencies DCS gives them on this theatre, then
  the side's rear bases outside the campaign's zones (FIX-CAMPAIGN-RADIO-REAR-BASES), then the VEAF flights (so a
  flight on a tanker's UHF still talks on the VHF);
- **UHF**: the AWACS and the tankers, one common air-to-ground frequency ("Air-Sol"), then the VEAF flights.

The build needs a frequency on every channel — a channel with none is dropped and leaves the kneeboard — so Home
Base carries a placeholder no airfield of DCS uses (VHF 118.025, UHF 230.025, checked against
``airfield-frequencies.yaml``): the kneeboard reads "Home Base", the pilot overwrites it.

A radio holds 20 presets. When a list is longer, its last channels give way: the VEAF flights, which come after the
airfields and the support; `campaign next` names each channel it dropped.
"""

from __future__ import annotations

import re
from collections.abc import Sequence
from dataclasses import dataclass, field
from pathlib import Path
from typing import Any

import yaml
from veaf_libs.tankers import with_refuelling

from campaign_manager.models import CampaignDefinition

#: The plan's file, in the mission folder.
PRESETS_FILE = "src/presets.yaml"

#: The channel collection the plan writes its own channels into.
COLLECTION = "campaign"

#: Home Base's placeholder: frequencies no airfield of any theatre uses, so a pilot who forgets to set it
#: calls nobody.
_HOME_BASE_VHF = 118.025
HOME_BASE = {"title": "Home Base", "kind": "airfield", "freqs": {"vhf": _HOME_BASE_VHF, "uhf": 230.025}}

#: The common air-to-ground frequency, free on every theatre.
AIR_TO_GROUND = {"title": "Air-Sol", "freqs": {"uhf": 305.0}}

#: How many presets a radio of the plan fills.
CHANNELS = 20

#: The radio each channel list of the plan feeds, as `campaign next` names it.
RADIOS = {"primary_1": "UHF", "primary_2": "VHF"}

#: The VEAF flights, in the shipped plan's order, when the plan has no `flights` collection.
FLIGHTS = ("Archer", "Arctic", "Ninja", "Pinder", "Bengal", "Blade")

_SUFFIX = re.compile(r" \(.*\)$")


def _key(name: str) -> str:
    return re.sub(r"[^a-z0-9]", "", _SUFFIX.sub("", name).lower())


def _airport_aliases(presets: dict[str, Any], names: list[str]) -> list[str]:
    """The plan's alias of each airfield, from the `airports-*` collection that holds the most of them."""
    wanted = {_key(name) for name in names}
    best: dict[str, str] = {}
    for collection_name, collection in (presets.get("channels_collection") or {}).items():
        if str(collection_name).startswith("airports-") and isinstance(collection, dict):
            keys = {_key(str(alias)): str(alias) for alias in collection}
            if len(set(keys) & wanted) > len(set(best) & wanted):
                best = keys
    return [best[_key(name)] for name in names if _key(name) in best]


def _vhf(presets: dict[str, Any], alias: str) -> float | None:
    """A channel's VHF frequency, from whichever collection of the plan holds it."""
    for collection in (presets.get("channels_collection") or {}).values():
        if isinstance(collection, dict) and alias in collection:
            frequency = ((collection[alias] or {}).get("freqs") or {}).get("vhf")
            return float(frequency) if frequency is not None else None
    return None


def _support_channels(campaign: CampaignDefinition, mission_folder: Path) -> dict[str, dict[str, Any]]:
    """A channel per AWACS and tanker of `dynamic.support.assets` and `economy.tanker`, on its group's frequency."""
    from mission_tools.miz_tools import read_mission_folder

    dynamic = campaign.dynamic or {}
    names = [str(name) for name in ((dynamic.get("support") or {}).get("assets") or [])]
    names += [name for name in campaign.shop_tankers() if name not in names]
    try:
        groups = {group.name: group for group in read_mission_folder(mission_folder).iter_groups() if group.name}
    except Exception:  # noqa: BLE001 — a mission that cannot be read gives no support channel, not a crash
        return {}

    # the AWACS first, then the tankers, each in the file's order
    def is_awacs(name: str) -> bool:
        group = groups.get(name)
        return group is not None and group.group_dcs.get("task") == "AWACS"

    names.sort(key=lambda name: not is_awacs(name))
    channels: dict[str, dict[str, Any]] = {}
    for name in names:
        group = groups.get(name)
        frequency = group.group_dcs.get("frequency") if group else None
        if isinstance(frequency, (int, float)) and frequency > 0:
            # David, 2026-11-17: a tanker's channel says whether it is a boom or a basket
            title = with_refuelling(name, str(group.unit_type or "")) if group else name
            channels[name.replace(" ", "-")] = {"title": title, "freqs": {"uhf": float(frequency)}}
    return channels


def full_radio_plan(
    campaign: CampaignDefinition,
    presets: dict[str, Any],
    support: dict[str, dict[str, Any]],
    rear_bases: Sequence[str] = (),
) -> dict[str, list[str]]:
    """The two channel lists of the players' side, before they are cut to the radio's presets.

    Args:
        campaign: The validated campaign.
        presets: The parsed plan, for its airfield collections and its flights.
        support: The support channels, alias -> definition.
        rear_bases: The side's airfields outside the campaign's zones, by their DCS name.

    Returns:
        ``{"primary_1": UHF aliases, "primary_2": VHF aliases}``, longer than `CHANNELS` when the plan has more.
    """
    side = campaign.player_side
    airfields = [zone.location.airfield for zone in campaign.zones if zone.side == side and zone.location.airfield]
    # a rear base the template gives the side (Akrotiri in the Israel campaign) is an airfield pilots take off from
    airfields += [name for name in rear_bases if name not in airfields]
    flight_channels = (presets.get("channels_collection") or {}).get("flights") or {}
    collection = [str(alias) for alias in flight_channels]
    # the shipped plan's flights first, in its order, then the collection's others
    flights = [flight for flight in FLIGHTS if not collection or flight in collection]
    flights += [flight for flight in collection if flight not in flights]
    # David, 2026-11-17: the flights on the VHF too, after the airfields, so a flight on a tanker's UHF still talks
    # on the other radio; only those with a VHF frequency, the build dropping a channel with none on its band
    airfield_aliases = _airport_aliases(presets, [str(name) for name in airfields])
    # a flight whose VHF is an airfield's of the list (Pinder 120.6 = Minakh on Syria) stays off that radio: the same
    # frequency twice is a channel wasted and a pilot who calls the tower (review of PR #1293)
    taken: set[float | None] = {_HOME_BASE_VHF, *(_vhf(presets, alias) for alias in airfield_aliases)}
    vhf_flights = []
    for flight in flights:
        frequency = ((flight_channels.get(flight) or {}).get("freqs") or {}).get("vhf")
        if frequency is not None and float(frequency) not in taken:
            vhf_flights.append(flight)
            taken.add(float(frequency))
    vhf = ["Home-Base", *airfield_aliases, *vhf_flights]
    uhf = [*support, "Air-Sol", *flights]
    return {"primary_1": uhf, "primary_2": vhf}


def campaign_radio_plan(
    campaign: CampaignDefinition,
    presets: dict[str, Any],
    support: dict[str, dict[str, Any]],
    rear_bases: Sequence[str] = (),
) -> dict[str, list[str]]:
    """The two channel lists of the players' side, each cut to the radio's `CHANNELS` presets.

    Args:
        campaign: The validated campaign.
        presets: The parsed plan, for its airfield collections and its flights.
        support: The support channels, alias -> definition.
        rear_bases: The side's airfields outside the campaign's zones, by their DCS name.

    Returns:
        ``{"primary_1": UHF aliases, "primary_2": VHF aliases}``.
    """
    full = full_radio_plan(campaign, presets, support, rear_bases)
    return {radio: entries[:CHANNELS] for radio, entries in full.items()}


@dataclass
class RadioPlanWrite:
    """What `write_campaign_radio_plan` did."""

    written: bool
    """Whether the file was written; ``False`` for a multi-mission campaign, a folder with no plan, or no change."""
    dropped: dict[str, list[str]] = field(default_factory=dict)
    """The channels a full list had no preset for, by radio (``"UHF"``, ``"VHF"``); only the radios that lost some."""


def _indent(line: str) -> int:
    return len(line) - len(line.lstrip(" "))


def _replace_list(lines: list[str], side: str, radio: str, entries: list[str]) -> list[str]:
    """Replace the entries of `channel_lists.<side>.<radio>`, its key line kept."""
    start = next((i for i, line in enumerate(lines) if line.startswith("channel_lists:")), None)
    if start is None:
        return lines
    side_line = next((i for i in range(start + 1, len(lines)) if lines[i].strip().startswith(f"{side}:")), None)
    if side_line is None:
        return lines
    head = next(
        (
            i
            for i in range(side_line + 1, len(lines))
            if lines[i].strip().startswith(f"{radio}:") and _indent(lines[i]) > _indent(lines[side_line])
        ),
        None,
    )
    if head is None:
        return lines
    end = head + 1
    while end < len(lines) and lines[end].strip() and _indent(lines[end]) > _indent(lines[head]):
        end += 1
    pad = " " * (_indent(lines[head]) + 2)
    written = [f"{pad}{index:02d}: {alias}" for index, alias in enumerate(entries, start=1)]
    return [*lines[: head + 1], *written, *lines[end:]]


def _with_collection(lines: list[str], channels: dict[str, dict[str, Any]]) -> list[str]:
    """Put the plan's own collection first under `channels_collection`, replacing a previous one."""
    start = next((i for i, line in enumerate(lines) if line.startswith("channels_collection:")), None)
    if start is None:
        return lines
    # a previous campaign collection goes: written by this module, rewritten whole
    head = next(
        (i for i in range(start + 1, len(lines)) if lines[i].split("#")[0].rstrip() == f"    {COLLECTION}:"), None
    )
    if head is not None:
        end = head + 1
        while end < len(lines) and lines[end].strip() and _indent(lines[end]) > 4:
            end += 1
        lines = [*lines[:head], *lines[end:]]
    block = [f"    {COLLECTION}: # written by `campaign next`: the campaign's own channels"]
    for alias, definition in channels.items():
        freqs = ", ".join(f"{band}: {value}" for band, value in definition["freqs"].items())
        block.append(f"      {alias}:")
        block.append(f"        title: {definition['title']}")
        # the collection's name gives the website no heading: each channel says its own
        if definition.get("kind"):
            block.append(f"        kind: {definition['kind']}")
        block.append(f"        freqs: {{ {freqs} }}")
    return [*lines[: start + 1], *block, *lines[start + 1 :]]


def complete_campaign_kinds(campaign: CampaignDefinition, mission_folder: Path) -> bool:
    """Add the `kind:` a channel of the plan's own collection lacks, in a folder written before it had one.

    The plan is written once, with the folder; afterwards it is the mission maker's. So nothing else changes: no
    list, no channel, no `kind:` already there. Home Base gets ``airfield``, each AWACS and tanker ``support``;
    the air-to-ground channel stays without, which the website reads as ``other``.

    Args:
        campaign: The validated campaign.
        mission_folder: The mission folder.

    Returns:
        Whether the file was written; ``False`` for a multi-mission campaign, a folder with no plan, or nothing
        missing.
    """
    path = mission_folder / PRESETS_FILE
    if campaign.mode != "persistent" or not path.is_file():
        return False
    with open(path, encoding="utf-8", newline="") as handle:
        text = handle.read()
    newline = "\r\n" if "\r\n" in text else "\n"
    lines = text.split(newline)
    start = next((i for i, line in enumerate(lines) if line.startswith("channels_collection:")), None)
    head = (
        None
        if start is None
        else next(
            (i for i in range(start + 1, len(lines)) if lines[i].split("#")[0].rstrip() == f"    {COLLECTION}:"),
            None,
        )
    )
    if head is None:
        return False
    kinds = {"Home-Base": str(HOME_BASE["kind"])}
    kinds.update(dict.fromkeys(_support_channels(campaign, mission_folder), "support"))
    end = head + 1
    while end < len(lines) and lines[end].strip() and _indent(lines[end]) > 4:
        end += 1
    block = lines[head + 1 : end]
    completed: list[str] = []
    index = 0
    while index < len(block):
        alias = block[index].split("#")[0].strip().rstrip(":")
        children_end = index + 1
        while children_end < len(block) and _indent(block[children_end]) > _indent(block[index]):
            children_end += 1
        children = block[index + 1 : children_end]
        completed += [block[index], *children]
        has_kind = any(child.strip().startswith("kind:") for child in children)
        # a channel written in flow style (`Home-Base: { title: ... }`) has no child line to stand beside: left as is
        if alias in kinds and children and not has_kind:
            completed.append(f"{' ' * _indent(children[0])}kind: {kinds[alias]}")
        index = children_end
    updated = newline.join([*lines[: head + 1], *completed, *lines[end:]])
    if updated == text:
        return False
    try:
        yaml.safe_load(updated)
    except yaml.YAMLError:
        # a plan edited by hand in a shape this text edit does not foresee: left untouched rather than broken
        return False
    with open(path, "w", encoding="utf-8", newline="") as handle:
        handle.write(updated)
    return True


def write_campaign_radio_plan(
    campaign: CampaignDefinition, mission_folder: Path, rear_bases: Sequence[str] = ()
) -> RadioPlanWrite:
    """Write a persistent campaign's radio plan into the mission folder's `src/presets.yaml`.

    Args:
        campaign: The validated campaign.
        mission_folder: The mission folder.
        rear_bases: The side's airfields outside the campaign's zones, by their DCS name.

    Returns:
        Whether the file was written, and the channels the radios had no preset for.
    """
    path = mission_folder / PRESETS_FILE
    if campaign.mode != "persistent" or not path.is_file():
        return RadioPlanWrite(written=False)
    with open(path, encoding="utf-8", newline="") as handle:
        text = handle.read()
    presets = yaml.safe_load(text) or {}
    support = _support_channels(campaign, mission_folder)
    full = full_radio_plan(campaign, presets, support, rear_bases)
    lists = {radio: entries[:CHANNELS] for radio, entries in full.items()}
    dropped = {RADIOS[radio]: entries[CHANNELS:] for radio, entries in full.items() if len(entries) > CHANNELS}
    newline = "\r\n" if "\r\n" in text else "\n"
    lines = text.split(newline)
    support_kind = {alias: {**definition, "kind": "support"} for alias, definition in support.items()}
    lines = _with_collection(lines, {"Home-Base": HOME_BASE, "Air-Sol": AIR_TO_GROUND, **support_kind})
    for radio, entries in lists.items():
        lines = _replace_list(lines, campaign.player_side, radio, entries)
    updated = newline.join(lines)
    if updated == text:
        return RadioPlanWrite(written=False, dropped=dropped)
    with open(path, "w", encoding="utf-8", newline="") as handle:
        handle.write(updated)
    return RadioPlanWrite(written=True, dropped=dropped)
