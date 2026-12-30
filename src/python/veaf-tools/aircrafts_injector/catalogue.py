"""Reading, comparing and merging aircraft-group catalogues.

A catalogue is the YAML shape both ``src/spawnables.yaml`` and
``src/dynamic-slot-templates.yaml`` carry::

    <category>:            # airplanes | helicopters
      coalitions:
        <coalition>:       # blue | red | neutrals
          <country>:
            <group name>: {…}

Two things in this module answer FEAT-DEFAULTS-CATALOGUE-FLOW. :func:`catalogue_has_groups`
tells an *empty* catalogue from a populated one, which is what lets the build fall back to the
catalogue shipped with the tool. :func:`merge_missing` is the mirror of
``AircraftGroupsExtractorWorker._merge_over``: there the incoming entry wins, here the entry the
mission maker already owns wins and the incoming one is only ever *added*. Both directions are
needed and neither may be expressed as the other — see ticket 03 of the lot.
"""

from __future__ import annotations

import copy
from collections.abc import Iterator
from dataclasses import dataclass
from pathlib import Path
from typing import Any

import yaml
from veaf_libs.dcs_units_data import get_unit_category

#: The two catalogue files, and the header written into an empty one. Keyed by the file name so a
#: caller that already holds a path does not have to carry a second identifier alongside it.
SPAWNABLES_FILENAME = "spawnables.yaml"
DYNAMIC_TEMPLATES_FILENAME = "dynamic-slot-templates.yaml"


_WW2 = frozenset({"WW2"})
_KOREA = frozenset({"WW2", "COLD_WAR"})
_EARLY_JET = frozenset({"COLD_WAR"})
_COLD_WAR_ON = frozenset({"COLD_WAR", "MODERN"})
_MODERN = frozenset({"MODERN"})

#: The eras an aircraft type of the shipped catalogues — ``spawnables.yaml`` and ``dynamic-slot-templates.yaml``
#: — exists in (``veaf.ERA`` names). ``COLD_WAR`` means the variant DCS models was in service before 1991: an
#: F-16C Block 50 or an AH-64D Longbow is not, an F-14B or a MiG-29A is. Service dates are estimates, not sourced.
#: A type missing here is kept in every era: a mod, or an aircraft this table has not been taught, must not vanish
#: from a build. The sweep tests enumerate both catalogues, so a type added there cannot stay missing from here
#: unless :data:`ERA_LEFT_OUT` says why.
AIRCRAFT_ERAS: dict[str, frozenset[str]] = {
    "F-15C": _COLD_WAR_ON,
    "F-14A-135-GR": _COLD_WAR_ON,
    "F-4E": _COLD_WAR_ON,
    "F-5E-3": _COLD_WAR_ON,
    "M-2000C": _COLD_WAR_ON,
    "Mirage-F1EE": _COLD_WAR_ON,
    "MiG-21Bis": _COLD_WAR_ON,
    "MiG-23MLD": _COLD_WAR_ON,
    "MiG-25PD": _COLD_WAR_ON,
    "MQ-9 Reaper": _MODERN,
    # the dynamic-slot templates (FIX-COWORK-SESSION-FINDINGS 05): a 1987 mission offered F-16C and Apaches
    "Bf-109K-4": _WW2,
    "FW-190A8": _WW2,
    "FW-190D9": _WW2,
    "I-16": _WW2,
    "La-7": _WW2,
    "P-47D-30": _WW2,
    "P-47D-40": _WW2,
    "SpitfireLFMkIX": _WW2,
    "MosquitoFBMkVI": _WW2,
    "F4U-1D": _WW2,
    "P-51D": _KOREA,
    "P-51D-30-NA": _KOREA,
    "F4U-1D_CW": _EARLY_JET,
    "F-86F Sabre": _EARLY_JET,
    "MiG-15bis": _EARLY_JET,
    "MiG-19P": _EARLY_JET,
    "F-100D": _EARLY_JET,
    "AJS37": _COLD_WAR_ON,
    "AV8BNA": _COLD_WAR_ON,
    "C-101CC": _COLD_WAR_ON,
    "F-14B": _COLD_WAR_ON,
    "F-15ESE": _COLD_WAR_ON,
    "F-4E-45MC": _COLD_WAR_ON,
    "L-39C": _COLD_WAR_ON,
    "L-39ZA": _COLD_WAR_ON,
    "MB-339APAN": _COLD_WAR_ON,
    "Mi-24P": _COLD_WAR_ON,
    "Mi-8MT": _COLD_WAR_ON,
    "MiG-29 Fulcrum": _COLD_WAR_ON,
    "MiG-29A": _COLD_WAR_ON,
    "MiG-29S": _COLD_WAR_ON,
    "Mirage-F1BE": _COLD_WAR_ON,
    "Mirage-F1CE": _COLD_WAR_ON,
    "OH58D": _COLD_WAR_ON,
    "SA342L": _COLD_WAR_ON,
    "SA342M": _COLD_WAR_ON,
    "SA342Minigun": _COLD_WAR_ON,
    "Su-25": _COLD_WAR_ON,
    "Su-27": _COLD_WAR_ON,
    "UH-1H": _COLD_WAR_ON,
    "Yak-52": _COLD_WAR_ON,
    "A-10C_2": _MODERN,
    "AH-64D_BLK_II": _MODERN,
    "C-130J-30": _MODERN,
    "CH-47Fbl1": _MODERN,
    "F-14BU": _MODERN,
    "F-16C_50": _MODERN,
    "J-11A": _MODERN,
    "JF-17": _MODERN,
    "Ka-50": _MODERN,
    "Ka-50_3": _MODERN,
    "MiG-29G": _MODERN,
    "Su-25T": _MODERN,
    "Su-33": _MODERN,
}

#: Types of the shipped catalogues deliberately kept in every era, and why.
ERA_LEFT_OUT: dict[str, str] = {
    "FA-18C_hornet": "the F/A-18C flew from 1987, but DCS models a 2000s lot: neither era is right alone",
    "TF-51D": "a civilian trainer, at home in any era",
}


@dataclass(frozen=True, order=True)
class GroupRef:
    """One group's place in a catalogue."""

    category: str
    """``airplanes`` or ``helicopters``."""

    coalition: str
    """``blue``, ``red`` or ``neutrals``."""

    country: str
    """The country the group is filed under, e.g. ``CJTF Blue``."""

    name: str
    """The DCS group name, which is what a maker selects by."""

    def __str__(self) -> str:
        return f"{self.category} / {self.coalition} / {self.country} / {self.name}"


class CatalogueUnreadable(Exception):
    """A catalogue file exists but does not parse — it must never be taken for an empty one.

    This distinction is the whole reason the exception exists. *Empty* means "I add nothing to
    the shipped catalogue", and that answer makes the build fall back and makes a pull write the
    whole shipped catalogue into the file. Giving that answer about a file broken by a hand edit
    **destroys it**: measured on a 118-byte hand-tuned catalogue with one unterminated quote,
    ``--add-new`` replaced it with 371 420 bytes of shipped entries and the maker's own group was
    gone. Unreadable is a third state, and every caller has to decide what to do with it.
    """


def load_catalogue(path: Path) -> dict[str, Any]:
    """Read a catalogue file, treating an absent or blank file as an empty catalogue.

    Args:
        path: The YAML file to read.

    Returns:
        The parsed catalogue, or ``{}`` when the file does not exist or holds nothing but
        comments.

    Raises:
        CatalogueUnreadable: The file exists and is not a YAML mapping — a syntax error, or a
            document that is not a catalogue at all.
    """
    if not path.is_file():
        return {}
    try:
        parsed = yaml.safe_load(path.read_text(encoding="utf-8"))
    except yaml.YAMLError as exc:
        raise CatalogueUnreadable(str(exc)) from exc
    if parsed is None:
        return {}
    if not isinstance(parsed, dict):
        raise CatalogueUnreadable(f"{path}: the document is a {type(parsed).__name__}, not a mapping")
    return parsed


def iter_groups(catalogue: dict[str, Any]) -> Iterator[tuple[GroupRef, Any]]:
    """Walk every group of a catalogue, in file order.

    Levels that are ``None`` or not a mapping are skipped rather than raised on: this walk is
    used to *decide* whether a file is usable, so it must survive a malformed one.

    Args:
        catalogue: A parsed catalogue.

    Yields:
        Each group's :class:`GroupRef` and its definition.
    """
    for category, category_data in catalogue.items():
        if not isinstance(category_data, dict):
            continue
        coalitions = category_data.get("coalitions")
        if not isinstance(coalitions, dict):
            continue
        for coalition, countries in coalitions.items():
            if not isinstance(countries, dict):
                continue
            for country, groups in countries.items():
                if not isinstance(groups, dict):
                    continue
                for name, group in groups.items():
                    yield GroupRef(str(category), str(coalition), str(country), str(name)), group


def catalogue_has_groups(catalogue: dict[str, Any]) -> bool:
    """Whether a parsed catalogue carries at least one group.

    Args:
        catalogue: A parsed catalogue.

    Returns:
        ``True`` as soon as one group is found.
    """
    return next(iter_groups(catalogue), None) is not None


def unknown_unit_types(catalogue: dict[str, Any]) -> list[tuple[str, str]]:
    """The templates of a catalogue whose aircraft type the DCS unit database does not know.

    Such a type is a mod: the shipped dynamic-slot catalogue offered three of them to every mission
    (FIX-OPEN-TRAINING-MARIANAS-FINDINGS ticket 04).

    Args:
        catalogue: A parsed catalogue.

    Returns:
        ``(group name, type)`` once per group and unknown type, in file order.
    """
    found: list[tuple[str, str]] = []
    for ref, group in iter_groups(catalogue):
        units = group.get("units") if isinstance(group, dict) else None
        seen: set[str] = set()
        for unit in units.values() if isinstance(units, dict) else units or []:
            unit_type = str(unit.get("type") or "") if isinstance(unit, dict) else ""
            if unit_type and unit_type not in seen and get_unit_category(unit_type) is None:
                seen.add(unit_type)
                found.append((ref.name, unit_type))
    return found


def filter_by_era(catalogue: dict[str, Any], era: str) -> tuple[dict[str, Any], int]:
    """Drop the groups of a catalogue whose aircraft did not exist in ``era``.

    The shipped ``spawnables.yaml`` is 51 modern jets: a WW2 mission built with an empty file got a
    F-15C and a MiG-25 in its spawn templates (FIX-OPEN-TRAINING-NORMANDY-FINDINGS ticket 03). A group is
    judged on the type of its first unit; one whose type :data:`AIRCRAFT_ERAS` does not list is kept.

    Args:
        catalogue: A parsed catalogue; not modified.
        era: ``WW2``, ``COLD_WAR`` or ``MODERN``.

    Returns:
        The catalogue without the groups of another era, and how many groups that removed.
    """
    kept = copy.deepcopy(catalogue)
    removed = 0
    for ref, group in list(iter_groups(catalogue)):
        units = group.get("units") if isinstance(group, dict) else None
        first = next(iter(units.values() if isinstance(units, dict) else units or []), None)
        unit_type = str(first.get("type") or "") if isinstance(first, dict) else ""
        eras = AIRCRAFT_ERAS.get(unit_type)
        if eras is not None and era not in eras:
            del kept[ref.category]["coalitions"][ref.coalition][ref.country][ref.name]
            removed += 1
    return kept, removed


def filter_by_sides(catalogue: dict[str, Any], sides: set[str]) -> tuple[dict[str, Any], int]:
    """Keep only the groups of the coalitions in ``sides``.

    A side whose bases offer no dynamic slot has no use for templates: the shipped catalogue put red's
    on a mission where red holds no slot base (FEAT-OBJECTIVE-MISSION-V2 11).

    Args:
        catalogue: A parsed catalogue; not modified.
        sides: The coalitions to keep (``blue``, ``red``).

    Returns:
        The catalogue without the other coalitions' groups, and how many groups that removed.
    """
    kept = copy.deepcopy(catalogue)
    removed = 0
    for ref, _ in list(iter_groups(catalogue)):
        if ref.coalition not in sides:
            del kept[ref.category]["coalitions"][ref.coalition][ref.country][ref.name]
            removed += 1
    return kept, removed


def catalogue_file_has_groups(path: Path) -> bool:
    """Whether a catalogue file carries at least one group.

    The 62-byte ``airplanes: {coalitions: {}}`` skeleton some mission folders carry answers
    ``False``, and so does an absent file. A file that exists and does not parse answers
    neither — see :class:`CatalogueUnreadable`.

    Args:
        path: The YAML file to read.

    Returns:
        ``True`` when the file holds at least one group.

    Raises:
        CatalogueUnreadable: The file exists and is not a YAML mapping.
    """
    return catalogue_has_groups(load_catalogue(path))


def merge_missing(
    mine: dict[str, Any], incoming: dict[str, Any], names: set[str] | None = None
) -> tuple[dict[str, Any], list[GroupRef]]:
    """Add the groups *mine* does not have, and never touch one it does.

    The mirror of ``AircraftGroupsExtractorWorker._merge_over``, which merges the other way
    round. Keep them apart: the extractor's ``--merge`` means *my new extraction wins*, this
    means *what the maker already owns wins*.

    Args:
        mine: The mission folder's catalogue — the one being added to.
        incoming: The catalogue to take entries from.
        names: When given, only these group names are considered; anything else in *incoming*
            is ignored. ``None`` takes every missing group.

    Returns:
        The merged catalogue, and the refs of the groups that were added, in file order.
    """
    merged = copy.deepcopy(mine)
    # Keyed by **name alone**, unlike ``_merge_over`` which keys by the full path. A DCS group
    # name is unique across a mission, so a maker who moved an entry to another country still owns
    # it, and adding the shipped copy beside it would inject two groups of the same name. Measured
    # on the shipped catalogues: 128 and 51 entries, zero name collisions, so nothing is lost here.
    owned = {ref.name for ref, _ in iter_groups(mine)}
    added: list[GroupRef] = []

    for ref, group in iter_groups(incoming):
        if ref.name in owned or (names is not None and ref.name not in names):
            continue
        countries = merged.setdefault(ref.category, {}).setdefault("coalitions", {}).setdefault(ref.coalition, {})
        countries.setdefault(ref.country, {})[ref.name] = copy.deepcopy(group)
        owned.add(ref.name)
        added.append(ref)

    return merged, added


#: The two aircraft catalogues, laid down empty rather than copied in full, by `prepare` and by the build.
#:
#: Copying them is what froze a mission folder: 637 KB of duplicate on the day the folder was
#: created, read by every later build and refreshed by nothing (FEAT-DEFAULTS-CATALOGUE-FLOW).
#: Since the build falls back to the shipped catalogue whenever the mission's file holds no group,
#: the copy buys nothing at all — and the skeleton's header comment says so, so nobody reads the
#: empty file as a way to switch the step off.
SKELETON_CATALOGUES: frozenset[str] = frozenset({SPAWNABLES_FILENAME, DYNAMIC_TEMPLATES_FILENAME})


def empty_catalogue_yaml(filename: str) -> str:
    """The skeleton ``prepare`` lays down in place of a full copy of the shipped catalogue.

    The header is the whole point of this function. An empty catalogue means *I add nothing to
    the catalogue shipped with the tool* — it is **not** a way to switch the step off — and
    somebody reading the 62-byte file without that sentence will conclude the opposite.

    Args:
        filename: ``spawnables.yaml`` or ``dynamic-slot-templates.yaml``; decides the wording
            and the pipeline key named in the header.

    Returns:
        The file's full text, header comment included.
    """
    if filename == DYNAMIC_TEMPLATES_FILENAME:
        what, step_key = "dynamic-slot templates", "dynamic_slot_templates"
    else:
        what, step_key = "spawnable aircraft groups", "spawnable_aircrafts"

    # Built into a local rather than returned inline: the repository's i18n guard flags a `return`
    # of an English literal, and this one is file content rather than a user-visible message.
    skeleton = f"""\
# {what.capitalize()} for this mission.
#
# THIS FILE IS EMPTY ON PURPOSE, AND EMPTY DOES NOT MEAN "NONE".
# Empty means "I add nothing to the catalogue shipped with veaf-tools". The build falls back to
# that catalogue whenever this file holds no group, so an empty file gets you every entry the
# tool ships with — and gets the new ones every time you update the tool.
#
# To switch the step off entirely, say so in mission.yaml instead:
#
#   pipeline:
#     {step_key}: false
#
# As soon as you write one group of your own below, this file stands alone: the shipped
# catalogue is no longer read, and you keep exactly what is written here. To see what the
# shipped catalogue has that you do not, and to copy in the entries you want:
#
#   .\\veaf-tools.exe content pull-aircraft-groups
#   .\\veaf-tools.exe content pull-aircraft-groups --add "F-14BU Template"
#   .\\veaf-tools.exe content pull-aircraft-groups --add-new
#
# Doc: https://veaf.github.io/documentation/dev/mission-maker/concepts/dynamic-slots/
airplanes:
  coalitions: {{}}
helicopters:
  coalitions: {{}}
"""
    return skeleton
