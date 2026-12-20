"""Data models of a multi-mission campaign (FEAT-MULTI-MISSION-CAMPAIGN).

Two structures, kept apart on purpose:

- :class:`CampaignDefinition` is what the author declares in ``campaign.yaml``. The tools read it
  and never rewrite it.
- :class:`CampaignState` is what the campaign has become. It is rewritten after every mission, and
  the mission's own state file (ticket 05) has the same shape, so merging one into the other is a
  replacement per zone rather than a translation.
"""

from __future__ import annotations

from dataclasses import dataclass, field
from datetime import date
from typing import Any

#: The coalitions that can own a zone. A neutral zone has lost its whole garrison and waits to be
#: captured (tickets 02 and 04).
SIDES: tuple[str, ...] = ("blue", "red", "neutral")

#: The coalitions that play: they have a reserve, objectives can be theirs.
COALITIONS: tuple[str, ...] = ("blue", "red")

#: The eras `veafCasMission`'s generators know (`veaf.ERA` in `veaf.lua`).
ERAS: tuple[str, ...] = ("MODERN", "COLD_WAR", "WW2")

#: What a zone can be besides a garrisoned position. A logistics zone feeds its side's reserve
#: between missions (ticket 06). In a persistent campaign (FEAT-DYNAMIC-CAMPAIGN ticket 11) a factory
#: is a few buildings that make its owner's resources, and a depot speeds and stores its supply network. A civilian zone
#: (FEAT-CAMPAIGN-DIRECTED-OBJECTIVES 03) is a refugee camp or a hospital: civilian buildings, counted, never rebuilt.
ZONE_KINDS: tuple[str, ...] = ("logistics", "factory", "depot", "civilian")

#: How a campaign is played: mission after mission (`episodic`, FEAT-MULTI-MISSION-CAMPAIGN), or as one
#: mission that runs on a server, saves itself and reloads where it stopped (`persistent`,
#: FEAT-DYNAMIC-CAMPAIGN).
MODES: tuple[str, ...] = ("episodic", "persistent")

#: How many missions the objectives are sized for when `campaign.yaml` does not say.
DEFAULT_MISSIONS = 10

#: The version of the campaign state's format. A state written in another version is refused
#: rather than half-read.
STATE_FORMAT_VERSION = 1

#: Each generator parameter of a size class, with the range `veafCasMission` accepts for it — the
#: same bounds its marker parser applies (`veafCasMission.MarkerSpec`).
SIZE_PARAMETER_RANGES: dict[str, tuple[int, int]] = {"size": (1, 5), "defense": (0, 5), "armor": (0, 5)}

#: The categories a side's ground reserve is counted in (ticket 06).
RESERVE_CATEGORIES: tuple[str, ...] = ("armor", "air_defense", "transport")

#: Seconds one side has to hold a neutral zone alone to capture it (ticket 04).
DEFAULT_CAPTURE_SECONDS = 120

#: Seconds between two writes of the state file during a flight (ticket 05).
DEFAULT_STATE_WRITE_SECONDS = 60

#: The mission folder, in the campaign folder, every mission is copied from (ticket 09).
DEFAULT_MISSION_TEMPLATE = "template"

#: The bounds of a zone's radius, in metres: a few vehicles at the least, a sector at the most.
ZONE_RADIUS_RANGE: tuple[int, int] = (200, 20000)

#: When a campaign mission starts when `campaign.yaml` does not say: half an hour after sunrise on
#: the campaign's ground, a clock time (``"06:30"``) or a solar expression the build's weather
#: variants accept (``"sunset-45*60"``).
DEFAULT_START_TIME = "sunrise+30*60"


@dataclass(frozen=True)
class CampaignRules:
    """The fixed rules of the turn played between two missions (ticket 08)."""

    logistics_output: dict[str, int] = field(default_factory=lambda: {"armor": 2, "air_defense": 1, "transport": 1})
    """What each logistics zone adds to its owner's reserve after every mission."""
    repairs_per_mission: int = 4
    """How many lost garrison units each side gets back from its reserve after every mission."""
    counter_attack: bool = True
    """Whether a neutral zone bordered by one side only is retaken by it between missions."""
    assault_convoys: bool = True
    """Whether, in flight, each side sends an assault convoy to a neutral zone it borders."""
    assault_seconds: int = 600
    """Seconds between a zone becoming such a target and the convoy leaving for it."""
    intel_seconds: int = 1200
    """Seconds between a convoy leaving and the other side hearing of it; 0 tells it at once."""


@dataclass(frozen=True)
class SizeClass:
    """How big a zone's garrison is, as parameters of `veafCasMission`'s generators."""

    name: str
    size: int
    defense: int
    armor: int
    long_range_sam: bool = False
    medium_range_sam: bool = False


#: The shipped size classes. A campaign overrides any parameter of them, or declares new ones.
#:
#: Measured on 2026-10-06, 40 draws each with the real spawn data: an outpost averages 23 units
#: (12 to 36), an airfield 51 (35 to 74), of which its long-range battery is about 20. The first
#: values, CAS-mission sizes 2 and 4 drawn through `generateCasGroup`, gave 49 and 119 — about a
#: thousand ground units for the 12-zone example campaign.
#:
#: The airfield class drew a long-range battery in every airfield zone until 2026-11-17: on the first server
#: flight of a persistent campaign, two SA-5 17 nautical miles apart put the whole front under 240 km of
#: missile reach. A long-range SAM is now a zone's own `long_range_sam`, capped and spaced by
#: `long_range_sams` (FEAT-DYNAMIC-CAMPAIGN ticket 20).
#:
#: The air defence went up on 2026-11-18 (FIX-CAMPAIGN-SECOND-SERVER-FLIGHT ticket 12): at defence 3 an airfield
#: drew one group of short-range infrared SAMs (Strela-10, Strela-1) and an outpost a Shilka alone, "pas très
#: réaliste" for a base like Aleppo. Defence 5 draws one group of level 4 or 5 (SA-8, SA-15, Tunguska) in the
#: modern era — two until FIX-CAMPAIGN-THIRD-SERVER-FLIGHT ticket 08, 32 air defence units at Aleppo; defence 3 a Strela-10 or a Strela-1. Each era keeps its own table for a level.
DEFAULT_SIZE_CLASSES: dict[str, SizeClass] = {
    "outpost": SizeClass("outpost", size=1, defense=3, armor=1),
    "airfield": SizeClass("airfield", size=1, defense=5, armor=2),
}

#: The share of the enemy nation's capacity a chained mission's economy never falls below (`economy.floor`).
DEFAULT_ECONOMY_FLOOR = 0.3

#: How many zones of a declared side may hold a long-range SAM, by default.
DEFAULT_LONG_RANGE_SAM_CAP = 2

#: The least distance between two zones holding a long-range SAM, in metres, by default.
DEFAULT_LONG_RANGE_SAM_SPACING = 120000

#: How many zones of a declared side may hold a medium-range SAM (an SA-11, an SA-6, a Hawk), by default
#: (FEAT-CAMPAIGN-AIR-DEFENCE-VARIETY 02). An estimate to tune after an evening on the server, not a measure.
DEFAULT_MEDIUM_RANGE_SAM_CAP = 3

#: The least distance between two zones holding a medium-range SAM, in metres, by default: an estimate too,
#: about twice the 30 to 40 km such a battery reaches.
DEFAULT_MEDIUM_RANGE_SAM_SPACING = 60000


@dataclass(frozen=True)
class ZoneLocation:
    """Where a zone stands: on an airfield, or at coordinates."""

    airfield: str | None = None
    lat: float | None = None
    lon: float | None = None


@dataclass(frozen=True)
class CampaignZone:
    """One zone of the campaign, as declared."""

    name: str
    location: ZoneLocation
    size: str
    side: str
    kind: str | None = None
    garrison: tuple[str, ...] | None = None
    """An explicit list of aliases or DCS types that replaces the draw, or ``None`` to draw."""
    radius: int = 2000
    """Metres around the zone's centre: where its garrison stands and where ground holds it."""
    display_name: str | None = None
    """How the briefing names the zone to the players ("Dépôt de Khobi"); the name stays the key."""
    intel: str | None = None
    """What the intelligence says of the zone when the enemy holds it, in place of the generated text."""
    long_range_sam: bool | None = None
    """Whether the zone holds a long-range SAM; ``None`` follows its size class."""
    medium_range_sam: bool | None = None
    """Whether the zone holds a medium-range SAM; ``None`` follows its size class."""

    @property
    def label(self) -> str:
        """The zone's name as the players read it."""
        return self.display_name or self.name


#: The objective kinds only a persistent mission judges, in Lua at run time (FEAT-CAMPAIGN-CHAINED-MISSIONS 01), with
#: how each is written in `campaign.yaml`: a count (`intercept_convoys: 3`) or a zone's name (`spare: Poti`); and since
#: FEAT-CAMPAIGN-DIRECTED-OBJECTIVES, a group's name (`destroy_group: Hermon radar`) or a mapping (`defend_site`,
#: `escort_convoy`, `deny_area`).
PERSISTENT_OBJECTIVE_KINDS: tuple[str, ...] = (
    "intercept_convoys",
    "intercept_raids",
    "destroy_battery",
    "spare",
    "destroy_group",
    "defend_site",
    "escort_convoy",
    "deny_area",
)

#: The zone kinds a persistent `destroy` objective can measure: it counts the buildings of a factory or a depot.
DESTROYABLE_ZONE_KINDS: tuple[str, ...] = ("factory", "depot")


@dataclass(frozen=True)
class Objective:
    """What winning means, one condition at a time."""

    kind: str
    """``capture`` (every zone owned by the player side), ``destroy`` (the zone's garrison gone, or in a persistent
    mission the buildings of its factory or depot), or one of `PERSISTENT_OBJECTIVE_KINDS`."""
    zones: tuple[str, ...]
    target_kind: str | None = None
    count: int | None = None
    """How many convoys or raids to intercept, for ``intercept_convoys`` and ``intercept_raids``."""
    target: str | None = None
    """The group, humanitarian convoy or area an objective names (``destroy_group``, ``escort_convoy``, ``deny_area``)."""
    hold_seconds: int | None = None
    """How long the condition must hold in a row (``capture``, ``defend_site``, ``deny_area``)."""
    limit: int | None = None
    """The most buildings lost (``defend_site``), entries (``deny_area``), or the fewest vehicles to arrive
    (``escort_convoy``)."""
    ground: bool = True
    """Whether a ``deny_area`` counts the enemy's ground units entering."""
    ceiling: int | None = None
    """Metres above the ground under which a ``deny_area`` counts the enemy's aircraft entering; ``None`` counts none."""


#: How many zones a sector's bridgehead holds: the zones of the earlier sectors that start blue in its mission
#: (FEAT-CAMPAIGN-CHAINED-MISSIONS 03). Chosen by the designer, not computed.
BRIDGEHEAD_RANGE: tuple[int, int] = (2, 4)

#: How many zones a mission covers at the most before `campaign validate` warns: the server's cost of a living theatre.
SECTOR_ZONES_WARNING = 14


@dataclass(frozen=True)
class Sector:
    """One mission of a campaign of chained persistent missions: the zones it covers, and what ends it."""

    name: str
    zones: tuple[str, ...]
    """The zones the mission adds, with their declared sides."""
    bridgehead: tuple[str, ...] = ()
    """The zones of earlier sectors that start blue in this mission; empty for the first sector."""
    objectives: tuple[Objective, ...] = ()
    """What ends the mission."""


@dataclass(frozen=True)
class CampaignDefinition:
    """A whole `campaign.yaml`, validated."""

    name: str
    theatre: str
    era: str
    missions: int
    player_side: str
    objectives: tuple[Objective, ...]
    size_classes: dict[str, SizeClass]
    zones: tuple[CampaignZone, ...]
    connections: tuple[tuple[str, str], ...]
    reserves: dict[str, dict[str, int]] = field(default_factory=dict)
    """Each coalition's ground reserve at the start, by category."""
    rules: CampaignRules = field(default_factory=CampaignRules)
    capture_seconds: int = DEFAULT_CAPTURE_SECONDS
    state_write_seconds: int = DEFAULT_STATE_WRITE_SECONDS
    mission_template: str = DEFAULT_MISSION_TEMPLATE
    """The mission folder, relative to the campaign folder, every mission starts as a copy of."""
    start_date: date | None = None
    """The first mission's date, or ``None`` to keep the template's."""
    start_time: str = DEFAULT_START_TIME
    """When each mission starts, as a clock time or a solar expression."""
    players: tuple[int, int] | None = None
    """The fewest and the most players the squadron expects, or ``None`` when the campaign does not say."""
    mode: str = "episodic"
    """One of `MODES`."""
    mission_file: str | None = None
    """The mission's file name, without `.miz` and with no date (`campaign.mission_file`), or ``None`` for the computed one."""
    dynamic: dict[str, Any] = field(default_factory=dict)
    """The live play's settings (`dynamic:`), checked, with the aircraft resolved to payloads."""
    economy_floor: float = DEFAULT_ECONOMY_FLOOR
    """The share of the enemy's capacity its economy never falls below in a chained mission (`economy.floor`)."""
    garrison_types: dict[str, Any] = field(default_factory=dict)
    """The tables the garrisons are drawn from instead of the runtime's (`garrison_types:`), checked."""
    declared_reserves: tuple[str, ...] = ()
    """The coalitions `sides:` gives a reserve to. A persistent campaign's other side draws for free."""
    long_range_sam_cap: int = DEFAULT_LONG_RANGE_SAM_CAP
    """How many zones of a declared side may hold a long-range SAM (`long_range_sams.per_side`)."""
    long_range_sam_spacing: int = DEFAULT_LONG_RANGE_SAM_SPACING
    """The least distance between two of them, in metres (`long_range_sams.min_spacing`)."""
    medium_range_sam_cap: int = DEFAULT_MEDIUM_RANGE_SAM_CAP
    """How many zones of a declared side may hold a medium-range SAM (`medium_range_sams.per_side`)."""
    medium_range_sam_spacing: int = DEFAULT_MEDIUM_RANGE_SAM_SPACING
    """The least distance between two of them, in metres (`medium_range_sams.min_spacing`)."""
    sectors: tuple[Sector, ...] = ()
    """The missions of a campaign of chained persistent missions, in flying order; empty for a campaign that is one mission."""
    directed: dict[str, Any] = field(default_factory=dict)
    """The groups, humanitarian convoys, areas and directed attacks of a persistent campaign, checked
    (`campaign_manager.directed`)."""

    def shop_tankers(self) -> list[str]:
        """The tankers `dynamic.economy.tanker` names: one name or a list of them, the boom and the basket.

        Returns:
            The names, in the file's order; empty when none is named.
        """
        named = (self.dynamic.get("economy") or {}).get("tanker")
        if isinstance(named, str):
            return [named]
        return [str(name) for name in named] if isinstance(named, list) else []

    def has_long_range_sam(self, zone: CampaignZone) -> bool:
        """Return whether a zone holds a long-range SAM: its own flag, else its size class's.

        Args:
            zone: One of the campaign's zones.

        Returns:
            ``True`` when its garrison draws a long-range battery.
        """
        if zone.long_range_sam is not None:
            return zone.long_range_sam
        size = self.size_classes.get(zone.size)
        return size is not None and size.long_range_sam

    def has_medium_range_sam(self, zone: CampaignZone) -> bool:
        """Return whether a zone holds a medium-range SAM: its own flag, else its size class's.

        Args:
            zone: One of the campaign's zones.

        Returns:
            ``True`` when its garrison draws a medium-range battery.
        """
        if zone.medium_range_sam is not None:
            return zone.medium_range_sam
        size = self.size_classes.get(zone.size)
        return size is not None and size.medium_range_sam

    def has_sam_battery(self, zone: CampaignZone) -> bool:
        """Return whether a zone holds a long- or a medium-range SAM.

        Args:
            zone: One of the campaign's zones.

        Returns:
            ``True`` when its garrison draws either battery.
        """
        return self.has_long_range_sam(zone) or self.has_medium_range_sam(zone)

    def zone(self, name: str) -> CampaignZone:
        """Return the zone of that name.

        Args:
            name: The zone's name, as declared.

        Returns:
            The zone.

        Raises:
            KeyError: No zone has that name.
        """
        for zone in self.zones:
            if zone.name == name:
                return zone
        raise KeyError(name)

    def neighbours(self, name: str) -> tuple[str, ...]:
        """Return the zones connected to one, in the order the connections declare them.

        Args:
            name: The zone's name.

        Returns:
            The names of the zones it is connected to.
        """
        return tuple(b if a == name else a for a, b in self.connections if name in (a, b))


@dataclass
class ZoneState:
    """What a zone has become."""

    owner: str
    garrison: list[dict[str, Any]] | None = None
    """The drawn composition with its losses (ticket 02), or ``None`` until it is drawn."""
    capture: dict[str, Any] | None = None
    """The capture in progress (ticket 04), or ``None``."""
    warehouse: dict[str, Any] | None = None
    """The airbase warehouse as the last mission left it (ticket 06), or ``None``."""


@dataclass
class SideState:
    """What a coalition holds at the campaign level."""

    reserve: dict[str, int] = field(default_factory=dict)
    """Ground units held back, by category (ticket 06)."""


@dataclass
class CampaignState:
    """What the campaign has become after a number of missions."""

    format_version: int
    campaign: str
    mission: int
    """How many missions have been applied: 0 before the first is flown."""
    zones: dict[str, ZoneState]
    sides: dict[str, SideState]
    scenery_destroyed: list[dict[str, Any]] = field(default_factory=list)
    """Scenery objects destroyed so far (ticket 07)."""
    convoys: list[dict[str, Any]] = field(default_factory=list)
    """The assault convoys a mission sent (FEAT-OPPOSITION-SCALES-WITH-PLAYERS ticket 04): in a state
    file only, ``{name, side, from, to, sent, alive, absorbed}`` with unit types. The merge settles
    them, so the campaign state never keeps one."""
    history: list[dict[str, Any]] = field(default_factory=list)
    """One entry per mission applied: what changed, for the next briefing (tickets 08 and 09), and the
    date the mission was flown on (``date``, ``YYYY-MM-DD``), which the next mission's date follows."""
