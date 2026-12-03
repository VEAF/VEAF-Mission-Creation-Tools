"""Recognising the aircraft groups the build injected into a mission (#1316).

The build injects the aircraft catalogues — ``spawnables.yaml`` and ``dynamic-slot-templates.yaml``, the
mission's own or the ones shipped with the tool — at **every** build. Those groups are build output, not
mission source: handed back by ``extract`` they froze in ``src/mission/mission``, and the shipped warbird
templates there made the next build detect WW2 in a modern mission (#1316).

They are recognised by the slot password the injector locks every one of them with. Its value is a salted
hash captured once from the Mission Editor, so a password a maker sets in the editor gets another salt and
never matches it; and the Mission Editor writes it back as it found it. ``dynSpawnTemplate`` is no such
mark: it is the DCS feature a maker ticks on a template group of their own.

The groups injected before 6.6.0 (2026-06-21) carry no password and are not recognised.
"""

from __future__ import annotations

from typing import Any

from veaf_libs.mission_table import CATEGORIES, indexed

# FIX-TEMPLATE-SLOTS-VISIBLE: locked slot password applied to injected templates,
# as defence-in-depth on top of hiddenOnPlanner/hiddenOnMFD. DCS stores the slot
# password as a non-reversible salted `salt:hash` at group level (the hashing
# algorithm is not public, so we cannot generate one from a plaintext at build —
# this constant is a fixed hash captured from the DCS Mission Editor). The
# plaintext is the deliberately-trivial, throwaway word "motdepasse" — this is
# not an access secret, it just stops a template slot being taken by accident
# (and templates are already hidden from the briefing slot list anyway).
TEMPLATE_SLOT_PASSWORD = "PmJhVFN21Er:LOlEElfvfTfCCEQAkDRvYhpPnZZAzp88mgo_m5Twv0I"


def is_build_injected_group(group: object) -> bool:
    """Whether a mission group is one the build injected from an aircraft catalogue.

    Args:
        group: A group table of the parsed mission, or anything else.

    Returns:
        True when the group carries the injector's slot password.
    """
    return isinstance(group, dict) and group.get("password") == TEMPLATE_SLOT_PASSWORD


def remove_build_injected_groups(mission_content: dict[str, Any]) -> list[str]:
    """Remove, in place, every group the build injected from an aircraft catalogue.

    A container left empty is dropped rather than kept as ``group = {}``, as
    ``mission_builder.group_removal.remove_groups`` does; a container that loses nothing is left exactly
    as it was. The groups kept are written back as a list, so a ``1..N`` dict comes back without a hole.

    Args:
        mission_content: The parsed DCS ``mission`` table (mutated).

    Returns:
        The names of the groups removed, in table order.
    """
    removed: list[str] = []
    coalitions = mission_content.get("coalition")
    if not isinstance(coalitions, dict):
        return removed
    for coalition in coalitions.values():
        if not isinstance(coalition, dict):
            continue
        for country in indexed(coalition.get("country")):
            if not isinstance(country, dict):
                continue
            for category in CATEGORIES:
                container = country.get(category)
                if not isinstance(container, dict):
                    continue
                groups = indexed(container.get("group"))
                kept = [group for group in groups if not is_build_injected_group(group)]
                if len(kept) == len(groups):
                    continue
                removed += [str(group.get("name", "")) for group in groups if is_build_injected_group(group)]
                if kept:
                    container["group"] = kept
                else:
                    del country[category]
    return removed
