"""The mission's named radio channels, for DCSServerBot and the VEAF website's live radio.

The build reads the mission's radio plan (the file of the ``presets`` step, ``src/presets.yaml`` by default: the ``channel_lists`` each coalition
projects onto its aircraft, resolved against ``channels_collection``) and writes the channels it uses
into ``veaf-config.lua``, as ``veafRadioPresets.Plan``. At run time ``veafRadioPresets`` sends that
list to DCSServerBot (``radioPresets``), which serves it to the website: each member picks "Magic" or
"Archer" instead of typing a frequency.

Only the plan's named channels are listed: an alias, or an entry with ``freq`` and ``title``. A bare
frequency in a channel list (``01: 30``) has no name to show, and a channel without a frequency in its
role's band is not on that radio either. A frequency written as text (``uhf: "282.2"``) counts, as in the
build.
"""

from __future__ import annotations

import math
from pathlib import Path
from typing import Any

import yaml

from presets_injector.presets_manager import ROLE_BANDS

#: The headings of the website's list, as the bot accepts them.
KINDS = ("airfield", "support", "carrier", "jtac", "flight", "beacon", "other")

#: The coalitions of ``channel_lists`` that become a ``side``.
SIDES = ("blue", "red", "neutral")


def _kind(collection: str, definition: dict[str, Any]) -> str:
    """The heading of a channel: its own ``kind``, else its collection's.

    Args:
        collection: The name of the ``channels_collection`` entry that defines it.
        definition: The channel's definition.

    Returns:
        ``flight`` for the ``flights`` collection, ``airfield`` for ``bases`` and ``airports-*``,
        ``other`` for any other one, unless the channel names a known ``kind`` itself.
    """
    own = definition.get("kind")
    if isinstance(own, str) and own in KINDS:
        return own
    if collection == "flights":
        return "flight"
    if collection == "bases" or collection.startswith("airports-"):
        return "airfield"
    return "other"


def _index(collections: object) -> dict[str, tuple[str, dict[str, Any]]]:
    """Each alias, with the collection and definition it resolves to.

    The first collection holding an alias wins, as when the build writes the presets into the aircraft
    (``RadioDefinition.add_channel_from_dict``).

    Args:
        collections: The ``channels_collection`` block.

    Returns:
        Alias -> ``(collection name, definition)``.
    """
    index: dict[str, tuple[str, dict[str, Any]]] = {}
    if not isinstance(collections, dict):
        return index
    for collection_name, collection in collections.items():
        if not isinstance(collection, dict):
            continue
        for alias, definition in collection.items():
            if isinstance(definition, dict) and str(alias) not in index:
                index[str(alias)] = (str(collection_name), definition)
    return index


def _frequency(value: object) -> float | None:
    """A frequency in MHz as the build reads it (``ChannelDefinition.add_freq``): a number, or its text.

    Args:
        value: The ``freqs`` value or the entry's ``freq``.

    Returns:
        The frequency rounded to the kHz, or None when it is not a positive number.
    """
    if isinstance(value, bool) or not isinstance(value, (int, float, str)):
        return None
    try:
        freq = float(value)
    except ValueError:
        return None
    return round(freq, 3) if math.isfinite(freq) and freq > 0 else None


def _modulation(entry: object, band: str) -> str:
    """``AM`` or ``FM``: the entry's own ``mod`` (0 = AM, 1 = FM, as in the aircraft), else its band's.

    Args:
        entry: The channel list's entry.
        band: The role's band (``uhf``, ``vhf`` or ``fm``).

    Returns:
        ``FM`` for the ``fm`` band, ``AM`` for ``uhf`` and ``vhf``.
    """
    mod = entry.get("mod") if isinstance(entry, dict) else None
    if mod in (0, 1) and not isinstance(mod, bool):
        return "FM" if mod == 1 else "AM"
    return "FM" if band == "fm" else "AM"


def _channel(entry: object, band: str, index: dict[str, tuple[str, dict[str, Any]]]) -> dict[str, Any] | None:
    """One entry of a channel list as the website gets it, without its side.

    An alias takes its frequency in the role's band from ``channels_collection``, as the build does. An entry
    without alias but with ``freq`` and ``title`` (``{freq: 251, title: Tower}``) is named after its title, under
    its own ``kind:`` or ``other``. A bare frequency has no name: left out.

    Args:
        entry: The channel list's entry.
        band: The role's band (``uhf``, ``vhf`` or ``fm``).
        index: The aliases, from :func:`_index`.

    Returns:
        ``{kind, name, title, freq, mod}``, or None when the entry cannot be named or has no frequency.
    """
    alias = entry if isinstance(entry, str) else entry.get("channel") if isinstance(entry, dict) else None
    if isinstance(alias, str) and alias:
        if alias not in index:
            return None
        collection, definition = index[alias]
        freqs = definition.get("freqs")
        freq = _frequency(freqs.get(band) if isinstance(freqs, dict) else None)
        if freq is None:
            return None
        return {
            "kind": _kind(collection, definition),
            "name": alias,
            "title": str(definition.get("title") or alias),
            "freq": freq,
            "mod": _modulation(entry, band),
        }
    if not isinstance(entry, dict):
        return None
    title = entry.get("title")
    freq = _frequency(entry.get("freq"))
    if not isinstance(title, str) or not title.strip() or freq is None:
        return None
    kind = entry.get("kind")
    return {
        "kind": kind if kind in KINDS else "other",
        "name": title.strip(),
        "title": title.strip(),
        "freq": freq,
        "mod": _modulation(entry, band),
    }


def radio_presets(presets: object) -> list[dict[str, Any]]:
    """The named channels the plan puts on each coalition's radios.

    Args:
        presets: The parsed ``presets.yaml``.

    Returns:
        ``{side, kind, name, title, freq, mod}`` per channel, in the plan's order (coalition, role, entry);
        a channel on two radios of one coalition with the same frequency is listed once.
    """
    if not isinstance(presets, dict) or not isinstance(presets.get("channel_lists"), dict):
        return []
    index = _index(presets.get("channels_collection"))
    result: list[dict[str, Any]] = []
    seen: set[tuple[str, str, float, str]] = set()
    for side, roles in presets["channel_lists"].items():
        if side not in SIDES or not isinstance(roles, dict):
            continue
        for role, entries in roles.items():
            band = ROLE_BANDS.get(str(role))
            if band is None or not isinstance(entries, dict):
                continue
            for entry in entries.values():
                channel = _channel(entry, band, index)
                if channel is None:
                    continue
                channel = {"side": side, **channel}
                key = (side, channel["name"], channel["freq"], channel["mod"])
                if key not in seen:
                    seen.add(key)
                    result.append(channel)
    return result


def mission_radio_presets(folder: Path, step: object = None) -> list[dict[str, Any]]:
    """The named channels of a mission folder's radio plan, for ``veaf-config.lua``.

    Args:
        folder: The mission folder.
        step: The mission's ``pipeline.presets``: the channels come from the file whose presets the aircraft
            get, and there are none when the step is off.

    Returns:
        See :func:`radio_presets`; empty without the presets file and when it does not parse (the
        presets step reports it, in its own words).
    """
    if step is False or (isinstance(step, dict) and step.get("enabled") is False):
        return []
    file = step.get("file") if isinstance(step, dict) else None
    path = folder / (file or "src/presets.yaml")
    if not path.is_file():
        return []
    try:
        presets = yaml.safe_load(path.read_text(encoding="utf-8-sig"))
    except yaml.YAMLError:
        return []
    return radio_presets(presets)
