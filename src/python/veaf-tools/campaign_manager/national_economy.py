"""The national economy of a campaign of chained missions (FEAT-CAMPAIGN-CHAINED-MISSIONS ticket 04).

A mission only holds the factories of its own sector, but the enemy nation has all the factories of the campaign.
What the players destroyed in the earlier missions must weigh on the next ones, so `campaign next` **computes** the
enemy's starting stock and background production from the factories it has left.

The rule, with `F` the factories the enemy declares in the whole campaign, `D` those the registry says are destroyed,
`b` the background production an hour, `p` what a factory makes an hour, `s` the starting stock:

    capacity   = b + p × F                 what the nation makes with every factory
    remaining  = b + p × (F − D)           what it makes now
    target     = max(remaining, floor × capacity)
    start'     = round(s × target / capacity)
    background' = round(target − p × V)    V = the enemy factories this mission holds; the runtime adds their share

With nothing destroyed `target` is `capacity`: the economy is the declared one, whatever the sector. The floor only
bites when the players destroyed most of the nation, so that a mission stays playable. One factory per mission at
least (`campaign validate` refuses a sector without one) gives the players something to destroy in every mission.

What flies is paid from a second stock, the air stock (FEAT-CAMPAIGN-AIR-ECONOMY): each airfield zone a side holds
makes `air.per_base_per_hour` of it. The runtime computes the air stock's start and ceiling and counts the bases as
they change hands, so nothing is carried between missions: the economy only says how many airbases the enemy starts
the mission with, and what they make.
"""

from __future__ import annotations

from dataclasses import dataclass, replace
from typing import Any

from campaign_manager.models import DEFAULT_ECONOMY_FLOOR, CampaignDefinition
from campaign_manager.registry import CampaignRegistry

__all__ = [
    "DEFAULT_ECONOMY_FLOOR",
    "NationalEconomy",
    "enemy_factories",
    "enemy_of",
    "national_economy",
    "with_national_economy",
]

#: What `veafCampaign.DYNAMIC_DEFAULTS` gives when the campaign says nothing (kept in step by a test).
DEFAULT_START = 1000
DEFAULT_BACKGROUND_PER_HOUR = 60
DEFAULT_FACTORY_PER_HOUR = 180
DEFAULT_AIR_PER_BASE_PER_HOUR = 120


@dataclass(frozen=True)
class NationalEconomy:
    """What the enemy nation makes, and what its next mission starts with."""

    side: str
    """The side computed: the players' enemy."""
    factories: int
    """The factories the enemy declares in the whole campaign."""
    destroyed: int
    """Those the registry says are destroyed."""
    in_mission: int
    """The enemy factories the coming mission holds."""
    capacity_per_hour: int
    remaining_per_hour: int
    share: float
    """The share of the capacity the mission starts with, the floor applied."""
    floor_applied: bool
    start: int
    background_per_hour: int
    airbases: int = 0
    """The airfield zones the enemy holds when the coming mission starts."""
    air_per_hour: int = 0
    """What they make of its air stock an hour, all standing."""


def _declared(value: Any, side: str, default: int) -> int:
    """Read a setting that is a number or a table per side."""
    if isinstance(value, dict):
        value = value.get(side, default)
    return value if isinstance(value, int) and not isinstance(value, bool) else default


def enemy_of(campaign: CampaignDefinition) -> str:
    """Return the side opposed to the players.

    Args:
        campaign: The campaign.

    Returns:
        ``red`` for blue players, ``blue`` otherwise.
    """
    return "red" if campaign.player_side == "blue" else "blue"


def enemy_factories(campaign: CampaignDefinition) -> list[str]:
    """Return the zones the enemy declares as factories.

    Args:
        campaign: The campaign, or one mission's view of it.

    Returns:
        The factories' names, in the campaign's order.
    """
    enemy = enemy_of(campaign)
    return [zone.name for zone in campaign.zones if zone.kind == "factory" and zone.side == enemy]


def national_economy(
    campaign: CampaignDefinition, registry: CampaignRegistry, view: CampaignDefinition
) -> NationalEconomy:
    """Compute the enemy's economy for the mission about to be built.

    Args:
        campaign: The whole campaign, with its sectors.
        registry: What the finished missions did.
        view: The coming mission's view of the campaign.

    Returns:
        The economy, the floor applied.
    """
    side = enemy_of(campaign)
    resources = campaign.dynamic.get("resources") or {}
    per_factory = int((campaign.dynamic.get("factory") or {}).get("per_hour", DEFAULT_FACTORY_PER_HOUR))
    background = _declared(resources.get("background_per_hour"), side, DEFAULT_BACKGROUND_PER_HOUR)
    start = _declared(resources.get("start"), side, DEFAULT_START)
    factories = enemy_factories(campaign)
    destroyed = len(set(registry.destroyed_factories()) & set(factories))
    in_mission = len(enemy_factories(view))
    airbases = sum(1 for zone in view.zones if zone.side == side and zone.location.airfield)
    per_base = _declared(
        (campaign.dynamic.get("air") or {}).get("per_base_per_hour"), side, DEFAULT_AIR_PER_BASE_PER_HOUR
    )
    capacity = background + per_factory * len(factories)
    remaining = background + per_factory * (len(factories) - destroyed)
    floor = campaign.economy_floor * capacity
    target = max(remaining, floor)
    share = target / capacity if capacity else 1.0
    return NationalEconomy(
        side=side,
        factories=len(factories),
        destroyed=destroyed,
        in_mission=in_mission,
        capacity_per_hour=capacity,
        remaining_per_hour=remaining,
        share=share,
        floor_applied=remaining < floor,
        start=round(start * share),
        background_per_hour=max(0, round(target - per_factory * in_mission)),
        airbases=airbases,
        air_per_hour=per_base * airbases,
    )


def with_national_economy(
    view: CampaignDefinition, economy: NationalEconomy, campaign: CampaignDefinition
) -> CampaignDefinition:
    """Give a mission's view the economy computed for the enemy, the players' own side keeping what is declared.

    Args:
        view: The coming mission's view of the campaign.
        economy: The computed economy.
        campaign: The whole campaign, for the players' own declared values.

    Returns:
        The view with `dynamic.resources.start` and `background_per_hour` set per side.
    """
    resources = dict(campaign.dynamic.get("resources") or {})
    player = campaign.player_side
    resources["start"] = {
        player: _declared(resources.get("start"), player, DEFAULT_START),
        economy.side: economy.start,
    }
    resources["background_per_hour"] = {
        player: _declared(resources.get("background_per_hour"), player, DEFAULT_BACKGROUND_PER_HOUR),
        economy.side: economy.background_per_hour,
    }
    return replace(view, dynamic={**view.dynamic, "resources": resources})
