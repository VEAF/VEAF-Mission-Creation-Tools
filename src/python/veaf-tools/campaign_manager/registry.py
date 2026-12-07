"""The registry of a campaign of chained persistent missions (FEAT-CAMPAIGN-CHAINED-MISSIONS ticket 02).

A persistent mission keeps its state on the server and starts afresh when it is won, lost or reset. What the
campaign has done so far therefore lives **outside the server**, in the campaign folder:
`campaign-registry.yaml`, one record per finished mission. A reset of the server or a victory never touches it.

A finished mission tells the registry what it did through a small **result file** its Lua writes next to the
save (`persistent.result`: zones held, factories and depots down, objectives met). The result file ends with a
keyword, so that a file cut short is refused rather than half-read.
"""

from __future__ import annotations

import os
import tempfile
from dataclasses import dataclass, field
from pathlib import Path
from typing import Any

import yaml
from luadata.io.read import read as read_lua
from veaf_libs.atomic_replace import atomic_replace
from veaf_libs.i18n import t
from veaf_libs.mission_validator import ERROR, ValidationIssue

#: The registry's file name, in the campaign folder.
REGISTRY_FILE = "campaign-registry.yaml"

#: The comment a whole result file ends with (`veafCampaign.RESULT_KEYWORD`).
RESULT_KEYWORD = "-- VEAF-RESULT-COMPLETE"

#: The result file's name, next to the server's save (`veafCampaign.resultFileName`).
RESULT_FILE = "persistent.result"

#: The version of the registry's format: another one is refused rather than half-read.
REGISTRY_FORMAT_VERSION = 1

#: How a finished mission ended: a reset is no end of mission and leaves no result.
RESULT_OUTCOMES: tuple[str, ...] = ("victory", "defeat")


def _error(key: str, **kwargs: Any) -> ValidationIssue:
    return ValidationIssue(ERROR, t(f"campaign.issue.{key}", **kwargs))


@dataclass(frozen=True)
class ObjectiveResult:
    """What became of one objective of a finished mission."""

    kind: str
    zones: tuple[str, ...]
    met: bool
    failed: bool
    count: int | None = None
    """What an interception objective had counted."""


@dataclass(frozen=True)
class MissionResult:
    """What a finished mission's result file says."""

    campaign: str
    mission: int
    outcome: str
    player_side: str
    zones_held: tuple[str, ...]
    owners: dict[str, str]
    factories_destroyed: tuple[str, ...]
    depots_destroyed: tuple[str, ...]
    objectives: tuple[ObjectiveResult, ...]


@dataclass
class MissionRecord:
    """One finished mission, as the registry keeps it."""

    mission: int
    outcome: str
    zones_held: list[str]
    factories_destroyed: list[str]
    depots_destroyed: list[str]
    objectives: list[dict[str, Any]] = field(default_factory=list)
    sector: str | None = None
    """The sector the mission covered, when the campaign has sectors."""


@dataclass
class CampaignRegistry:
    """The history of a campaign of chained missions: one record per finished mission, oldest first."""

    campaign: str
    missions: list[MissionRecord] = field(default_factory=list)
    format_version: int = REGISTRY_FORMAT_VERSION

    @property
    def completed(self) -> int:
        """How many missions are finished."""
        return len(self.missions)

    @property
    def current(self) -> int:
        """The number of the mission being played or built: one after the last finished."""
        return self.completed + 1

    def last(self) -> MissionRecord | None:
        """Return the last finished mission, or ``None`` before the first ends."""
        return self.missions[-1] if self.missions else None

    def destroyed_factories(self) -> list[str]:
        """Return every factory destroyed in a finished mission, once, in the order they fell."""
        return _union(record.factories_destroyed for record in self.missions)

    def destroyed_depots(self) -> list[str]:
        """Return every depot destroyed in a finished mission, once, in the order they fell."""
        return _union(record.depots_destroyed for record in self.missions)


def _union(lists: Any) -> list[str]:
    seen: dict[str, None] = {}
    for names in lists:
        for name in names:
            seen.setdefault(name, None)
    return list(seen)


def _strings(value: Any) -> tuple[str, ...] | None:
    """Read a list of names a Lua table gave: an empty table reads as a dict, a missing one as ``None``."""
    if isinstance(value, dict) and not value:
        return ()
    if isinstance(value, list) and all(isinstance(item, str) for item in value):
        return tuple(value)
    return None


def _objective_result(raw: Any) -> ObjectiveResult | None:
    if not isinstance(raw, dict) or not isinstance(raw.get("kind"), str):
        return None
    zones = _strings(raw.get("zones", {}))
    count = raw.get("count")
    if zones is None or (count is not None and (isinstance(count, bool) or not isinstance(count, int | float))):
        return None
    return ObjectiveResult(
        kind=raw["kind"],
        zones=zones,
        met=raw.get("met") is True,
        failed=raw.get("failed") is True,
        count=int(count) if count is not None else None,
    )


def read_result(path: Path) -> tuple[MissionResult | None, list[ValidationIssue]]:
    """Read the result file a finished mission wrote, refusing a file cut short.

    Args:
        path: The file, fetched from the server's ``Saved Games``.

    Returns:
        The result, or ``None`` with the issue that prevented reading it.
    """
    if not path.is_file():
        return None, [_error("result_missing", path=path)]
    try:
        text = path.read_text(encoding="utf-8")
    except (OSError, UnicodeDecodeError):
        return None, [_error("result_unreadable", path=path)]
    if not text.rstrip().endswith(RESULT_KEYWORD):
        return None, [_error("result_cut_short", path=path)]
    try:
        raw = read_lua(str(path))
    except Exception:  # luadata raises bare Exceptions on a malformed literal
        return None, [_error("result_unreadable", path=path)]
    result = _result_from_dict(raw)
    if result is None:
        return None, [_error("result_malformed", path=path)]
    return result, []


def _result_from_dict(raw: Any) -> MissionResult | None:
    if not isinstance(raw, dict):
        return None
    held = _strings(raw.get("zones_held", {}))
    factories = _strings(raw.get("factories_destroyed", {}))
    depots = _strings(raw.get("depots_destroyed", {}))
    owners = raw.get("owners")
    raw_objectives = raw.get("objectives", {})
    if isinstance(raw_objectives, dict) and not raw_objectives:
        raw_objectives = []
    mission = raw.get("mission")
    if (
        held is None
        or factories is None
        or depots is None
        or not isinstance(owners, dict)
        or not isinstance(raw_objectives, list)
        or not isinstance(raw.get("campaign"), str)
        or not isinstance(raw.get("outcome"), str)
        or raw["outcome"] not in RESULT_OUTCOMES
        or isinstance(mission, bool)
        or not isinstance(mission, int | float)
    ):
        return None
    objectives = [_objective_result(item) for item in raw_objectives]
    if any(item is None for item in objectives):
        return None
    return MissionResult(
        campaign=raw["campaign"],
        mission=int(mission),
        outcome=raw["outcome"],
        player_side=str(raw.get("player_side", "blue")),
        zones_held=held,
        owners={str(name): str(owner) for name, owner in owners.items()},
        factories_destroyed=factories,
        depots_destroyed=depots,
        objectives=tuple(item for item in objectives if item is not None),
    )


def record_result(
    registry: CampaignRegistry, result: MissionResult, sector: str | None = None
) -> tuple[CampaignRegistry | None, list[ValidationIssue]]:
    """Add a finished mission to the registry, refusing a result that is not the mission being played.

    Args:
        registry: The registry as it stands; left untouched.
        result: What the mission's result file says.
        sector: The sector the mission covered, when the campaign has sectors.

    Returns:
        The registry with the mission added, or ``None`` with the issue that refused the result.
    """
    if result.campaign != registry.campaign:
        return None, [_error("result_other_campaign", found=result.campaign, expected=registry.campaign)]
    if result.mission != registry.current:
        return None, [_error("result_wrong_mission", found=result.mission, expected=registry.current)]
    if result.outcome == "victory" and any(not item.met for item in result.objectives):
        return None, [_error("result_unmet_objective", mission=result.mission)]
    record = MissionRecord(
        mission=result.mission,
        outcome=result.outcome,
        zones_held=list(result.zones_held),
        factories_destroyed=list(result.factories_destroyed),
        depots_destroyed=list(result.depots_destroyed),
        objectives=[
            {
                "kind": item.kind,
                "zones": list(item.zones),
                "met": item.met,
                "failed": item.failed,
                **({"count": item.count} if item.count is not None else {}),
            }
            for item in result.objectives
        ],
        sector=sector,
    )
    return (
        CampaignRegistry(registry.campaign, [*registry.missions, record], registry.format_version),
        [],
    )


def registry_to_dict(registry: CampaignRegistry) -> dict[str, Any]:
    """Return the registry as plain data, the shape its file has.

    Args:
        registry: The registry.

    Returns:
        A dict `yaml` can dump.
    """
    missions = []
    for record in registry.missions:
        entry: dict[str, Any] = {"mission": record.mission}
        if record.sector:
            entry["sector"] = record.sector
        entry.update(
            outcome=record.outcome,
            zones_held=record.zones_held,
            factories_destroyed=record.factories_destroyed,
            depots_destroyed=record.depots_destroyed,
            objectives=record.objectives,
        )
        missions.append(entry)
    return {"format_version": registry.format_version, "campaign": registry.campaign, "missions": missions}


def registry_from_dict(raw: Any) -> CampaignRegistry | None:
    """Read a registry from plain data.

    Args:
        raw: What the file held.

    Returns:
        The registry, or ``None`` when the data is not one.
    """
    if not isinstance(raw, dict) or not isinstance(raw.get("campaign"), str):
        return None
    entries = raw.get("missions") or []
    if not isinstance(entries, list):
        return None
    records = []
    for entry in entries:
        if (
            not isinstance(entry, dict)
            or isinstance(entry.get("mission"), bool)
            or not isinstance(entry.get("mission"), int)
        ):
            return None
        lists = [entry.get(key) or [] for key in ("zones_held", "factories_destroyed", "depots_destroyed")]
        if not all(isinstance(names, list) for names in lists) or not isinstance(entry.get("outcome"), str):
            return None
        objectives = entry.get("objectives") or []
        if not isinstance(objectives, list):
            return None
        records.append(
            MissionRecord(
                mission=entry["mission"],
                outcome=entry["outcome"],
                zones_held=[str(name) for name in lists[0]],
                factories_destroyed=[str(name) for name in lists[1]],
                depots_destroyed=[str(name) for name in lists[2]],
                objectives=[item for item in objectives if isinstance(item, dict)],
                sector=str(entry["sector"]) if entry.get("sector") else None,
            )
        )
    if [record.mission for record in records] != list(range(1, len(records) + 1)):
        return None
    return CampaignRegistry(raw["campaign"], records, raw.get("format_version", REGISTRY_FORMAT_VERSION))


def save_registry(registry: CampaignRegistry, path: Path) -> None:
    """Write the registry, atomically: a write cut short leaves the previous file whole.

    Args:
        registry: The registry.
        path: The target file, replaced.
    """
    text = yaml.safe_dump(registry_to_dict(registry), allow_unicode=True, sort_keys=False)
    fd, temp = tempfile.mkstemp(dir=path.parent, prefix=f".{path.name}.", suffix=".tmp")
    with os.fdopen(fd, "w", encoding="utf-8", newline="\n") as handle:
        handle.write(text)
    atomic_replace(temp, path)


def load_registry(path: Path, campaign: str) -> tuple[CampaignRegistry | None, list[ValidationIssue]]:
    """Read the registry of a campaign, or start an empty one when the file does not exist yet.

    Args:
        path: The registry file.
        campaign: The campaign's name; a registry of another campaign is refused.

    Returns:
        The registry, or ``None`` with the issue that prevented reading it.
    """
    if not path.is_file():
        return CampaignRegistry(campaign), []
    try:
        raw = yaml.safe_load(path.read_text(encoding="utf-8"))
    except (yaml.YAMLError, OSError, UnicodeDecodeError):
        return None, [_error("registry_unreadable", path=path)]
    registry = registry_from_dict(raw)
    if registry is None or registry.format_version != REGISTRY_FORMAT_VERSION:
        return None, [_error("registry_malformed", path=path)]
    if registry.campaign != campaign:
        return None, [_error("registry_other_campaign", found=registry.campaign, expected=campaign)]
    return registry, []
