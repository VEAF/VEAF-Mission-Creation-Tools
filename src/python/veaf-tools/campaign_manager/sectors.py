"""The mission a sector of a chained campaign makes (FEAT-CAMPAIGN-CHAINED-MISSIONS ticket 03).

A campaign of chained persistent missions declares every zone of the theatre once, and groups them in `sectors`.
Each sector is one mission: its own zones, plus a **bridgehead** of a few zones of the earlier sectors that start
blue. The mission is built from a *view* of the campaign — the same definition cut down to that mission — so that
everything that builds a mission (the data table, the briefing, the dossier, the kneeboard) works on it unchanged.
"""

from __future__ import annotations

from dataclasses import replace

from campaign_manager.models import CampaignDefinition


def mission_view(campaign: CampaignDefinition, mission: int) -> CampaignDefinition:
    """Cut a campaign down to one of its missions.

    The view keeps the sector's zones and its bridgehead, in the campaign's order, with the connections between
    them. A bridgehead zone is the players' side whatever it was declared as, and draws a garrison of its own side,
    not the list it was declared with. The view has the sector's objectives, and no sectors.

    Args:
        campaign: The validated campaign, with sectors.
        mission: The mission's number, from 1.

    Returns:
        The campaign as that mission sees it.

    Raises:
        IndexError: The campaign has no such mission.
    """
    if not 1 <= mission <= len(campaign.sectors):
        raise IndexError(mission)
    sector = campaign.sectors[mission - 1]
    included = {*sector.zones, *sector.bridgehead}
    zones = tuple(
        replace(zone, side=campaign.player_side, garrison=None, intel=None) if zone.name in sector.bridgehead else zone
        for zone in campaign.zones
        if zone.name in included
    )
    connections = tuple((a, b) for a, b in campaign.connections if a in included and b in included)
    return replace(
        campaign,
        objectives=sector.objectives,
        zones=zones,
        connections=connections,
        missions=len(campaign.sectors),
        mission_file=f"{campaign.mission_file}_{mission:02d}" if campaign.mission_file else None,
        sectors=(),
    )
