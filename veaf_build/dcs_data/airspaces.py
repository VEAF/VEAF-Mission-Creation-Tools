"""Real airspaces per theatre, for the website's SITAC and for LotATC (FEAT-SITAC-AIRSPACES).

DCS knows no airspace. This module takes them from two sources and writes one file per theatre:

- **openAIP** (https://www.openaip.net, CC BY-NC 4.0, attribution required): its Core API gives each country's
  airspaces as polygons, with type, class, vertical limits and frequencies. The countries of each theatre are
  data (``airspaces.yaml``); the polygons are clipped to the theatre's box (``theatre-bounds.yaml``).
- **zones drawn by hand** (``airspaces-by-hand.yaml``), for the countries openAIP leaves empty (Syria). Each zone
  names its source; a zone without one is refused.

The files are frozen in ``airspaces/airspaces-<Theatre>.json``: the website and the servers never call openAIP,
and the API key stays on the PC that fetched (``--api-key``, ``OPENAIP_API_KEY`` or ``~/.openaip-key``).
:func:`lotatc_file` turns a theatre file into a LotATC drawing file (LotATC manual, annex "Draw JSON Format").

Run via ``veaf-build airspaces`` and ``veaf-build airspaces-lotatc``; see ``doc/developer/airspaces.md``.
"""

from __future__ import annotations

import datetime as dt
import json
import math
import os
import time
import uuid
from collections.abc import Callable, Iterable, Mapping
from dataclasses import dataclass, field
from pathlib import Path
from typing import Any

import requests
import yaml

from veaf_build.dcs_data.airfield_freqs import DEFAULT_OUTPUT

_HERE = Path(__file__).parent
_DATA = DEFAULT_OUTPUT.parent

#: The theatre -> countries table.
THEATRES_FILE = _HERE / "airspaces.yaml"
#: The zones drawn by hand, with their sources.
HAND_FILE = _HERE / "airspaces-by-hand.yaml"
#: The theatre boxes the geocoder already uses.
BOUNDS_FILE = _DATA / "theatre-bounds.yaml"
#: Where the frozen theatre files are committed.
DEFAULT_OUTPUT_DIR = _HERE / "airspaces"
#: Where the raw API answers are cached: outside the repository.
DEFAULT_CACHE_DIR = Path.home() / ".cache" / "veaf" / "openaip"
#: The file the key is read from when neither the option nor the variable gives it.
DEFAULT_KEY_FILE = Path.home() / ".openaip-key"
KEY_VARIABLE = "OPENAIP_API_KEY"

API_URL = "https://api.core.openaip.net/api/airspaces"
PAGE_LIMIT = 1000

#: openAIP's type codes worth showing a controller, from the API's own schema
#: (https://api.core.openaip.net/api/system/specs/v1/schema.json, read 2026-12-14). FIR, UIR, airways, ADIZ,
#: gliding sectors and the rest are dropped.
KEPT_TYPES: dict[int, str] = {
    1: "R",
    2: "D",
    3: "P",
    4: "CTR",
    7: "TMA",
    8: "TRA",
    9: "TSA",
    13: "ATZ",
    14: "MATZ",
    26: "CTA",
    36: "MCTR",
}
#: ``icaoClass``; 8 is "Unclassified / Special Use Airspace", written as no class.
_CLASSES: dict[int, str] = {0: "A", 1: "B", 2: "C", 3: "D", 4: "E", 5: "F", 6: "G"}
#: Vertical limit ``unit`` and ``referenceDatum``.
_UNITS: dict[int, str] = {0: "m", 1: "ft", 6: "FL"}
_DATUMS: dict[int, str] = {0: "GND", 1: "MSL", 2: "STD"}

OPENAIP_SOURCE_ID = "openaip"
OPENAIP_ATTRIBUTION = "Espaces aériens : openAIP (CC BY-NC 4.0)"

#: Coordinates are rounded to 4 decimals (about 10 m): an airspace boundary is not drawn finer.
_DECIMALS = 4
#: A clipped polygon smaller than this (square degrees) is a sliver along the box's edge, dropped.
_MIN_AREA = 1e-6
#: Points closer than this (degrees, about 30 m) to the simplified outline are dropped: openAIP draws some US
#: class C and D boundaries with 10 000 points.
_SIMPLIFY_TOLERANCE = 0.0003
#: A hand-drawn circle becomes a polygon of this many points.
_CIRCLE_POINTS = 48
_NM = 1852.0
_EARTH_RADIUS_M = 6371008.8

Box = tuple[float, float, float, float]  # min_lat, min_lon, max_lat, max_lon


class AirspacesError(Exception):
    """A fetch or a data file that cannot be used; the message never carries the key."""


# --------------------------------------------------------------------------------------------- the key and the API


def read_api_key(option: str | None, env: Mapping[str, str] | None = None, key_file: Path = DEFAULT_KEY_FILE) -> str:
    """Find the openAIP key: the option, else the variable, else the key file.

    Args:
        option: ``--api-key``, if given.
        env: The environment (``os.environ`` by default).
        key_file: The file read last.

    Returns:
        The key, stripped.

    Raises:
        AirspacesError: No key anywhere.
    """
    env = os.environ if env is None else env
    for candidate in (option, env.get(KEY_VARIABLE)):
        if candidate and candidate.strip():
            return candidate.strip()
    if key_file.is_file():
        key = key_file.read_text(encoding="utf-8").strip()
        if key:
            return key
    raise AirspacesError(f"no openAIP key: pass --api-key, set {KEY_VARIABLE}, or write it in {key_file}")


@dataclass
class OpenAipClient:
    """Pages through ``/api/airspaces`` for one country, pausing between calls and retrying on HTTP 429.

    Attributes:
        api_key: Sent in the ``x-openaip-api-key`` header, never logged.
        url: The endpoint (a local server in the tests).
        pause: Seconds between two calls: the API is rate-limited.
        retries: How many times a 429 is retried before giving up.
        sleep: Waits; replaced in the tests.
        session: The HTTP session.
    """

    api_key: str
    url: str = API_URL
    pause: float = 1.0
    retries: int = 5
    sleep: Callable[[float], None] = time.sleep
    session: requests.Session = field(default_factory=requests.Session)

    def _get(self, params: dict[str, Any]) -> dict[str, Any]:
        for attempt in range(self.retries + 1):
            response = self.session.get(
                self.url, params=params, headers={"x-openaip-api-key": self.api_key}, timeout=60
            )
            if response.status_code == 429 and attempt < self.retries:
                retry_after = response.headers.get("Retry-After", "")
                self.sleep(float(retry_after) if retry_after.isdigit() else self.pause * 2 ** (attempt + 1))
                continue
            if response.status_code in (401, 403):
                raise AirspacesError(f"openAIP refused the key (HTTP {response.status_code})")
            if response.status_code != 200:
                raise AirspacesError(f"openAIP answered HTTP {response.status_code} for {params}")
            body: dict[str, Any] = response.json()
            return body
        raise AirspacesError(f"openAIP kept answering HTTP 429 for {params}")  # pragma: no cover - loop exits above

    def fetch_country(self, country: str) -> list[dict[str, Any]]:
        """Every airspace openAIP files under one country.

        Args:
            country: ISO 3166-1 alpha-2 code.

        Returns:
            The raw items, every page.

        Raises:
            AirspacesError: The key is refused, or the API fails.
        """
        items: list[dict[str, Any]] = []
        page = 1
        while True:
            body = self._get({"country": country, "limit": PAGE_LIMIT, "page": page})
            items.extend(body.get("items", []))
            next_page = body.get("nextPage")
            if not next_page or page >= int(body.get("totalPages", page)):
                return items
            page = int(next_page)
            self.sleep(self.pause)


def fetch_cached(
    client: OpenAipClient | None, country: str, cache_dir: Path, refresh: bool = False, today: dt.date | None = None
) -> tuple[list[dict[str, Any]], str]:
    """A country's raw airspaces, from the cache when it has them.

    Args:
        client: Used when the cache has nothing or ``refresh`` is set; ``None`` means the cache only.
        country: ISO code.
        cache_dir: One ``<CC>.json`` per country, ``{"fetched": date, "items": [...]}``.
        refresh: Fetch again even if cached.
        today: The fetch date written (today by default).

    Returns:
        ``(items, fetched)``, the fetch date as ``YYYY-MM-DD``.

    Raises:
        AirspacesError: Nothing cached and no client.
    """
    path = cache_dir / f"{country}.json"
    if path.is_file() and not refresh:
        cached = json.loads(path.read_text(encoding="utf-8"))
        return cached["items"], cached["fetched"]
    if client is None:
        raise AirspacesError(f"{country} is not cached in {cache_dir} and no key was given")
    items = client.fetch_country(country)
    fetched = (today or dt.date.today()).isoformat()
    cache_dir.mkdir(parents=True, exist_ok=True)
    path.write_text(json.dumps({"fetched": fetched, "items": items}), encoding="utf-8")
    client.sleep(client.pause)
    return items, fetched


# ------------------------------------------------------------------------------------------------ the geometry


def _clip_edge(
    points: list[tuple[float, float]],
    inside: Callable[[tuple[float, float]], bool],
    cut: Callable[[tuple[float, float], tuple[float, float]], tuple[float, float]],
) -> list[tuple[float, float]]:
    out: list[tuple[float, float]] = []
    for i, current in enumerate(points):
        previous = points[i - 1]
        if inside(current):
            if not inside(previous):
                out.append(cut(previous, current))
            out.append(current)
        elif inside(previous):
            out.append(cut(previous, current))
    return out


def clip_to_box(ring: list[tuple[float, float]], box: Box) -> list[tuple[float, float]]:
    """Clip a ring of ``(lat, lon)`` to a box (Sutherland-Hodgman: the box is convex, the ring need not be).

    Args:
        ring: The polygon's points, closed or not.
        box: ``(min_lat, min_lon, max_lat, max_lon)``.

    Returns:
        The clipped ring, not closed; empty when nothing is inside.
    """
    if len(ring) > 1 and ring[0] == ring[-1]:
        ring = ring[:-1]
    min_lat, min_lon, max_lat, max_lon = box

    def at_lat(lat: float) -> Callable[[tuple[float, float], tuple[float, float]], tuple[float, float]]:
        def cut(a: tuple[float, float], b: tuple[float, float]) -> tuple[float, float]:
            t = (lat - a[0]) / (b[0] - a[0])
            return lat, a[1] + t * (b[1] - a[1])

        return cut

    def at_lon(lon: float) -> Callable[[tuple[float, float], tuple[float, float]], tuple[float, float]]:
        def cut(a: tuple[float, float], b: tuple[float, float]) -> tuple[float, float]:
            t = (lon - a[1]) / (b[1] - a[1])
            return a[0] + t * (b[0] - a[0]), lon

        return cut

    points = list(ring)
    for inside, cut in (
        (lambda p: p[0] >= min_lat, at_lat(min_lat)),
        (lambda p: p[0] <= max_lat, at_lat(max_lat)),
        (lambda p: p[1] >= min_lon, at_lon(min_lon)),
        (lambda p: p[1] <= max_lon, at_lon(max_lon)),
    ):
        if not points:
            break
        points = _clip_edge(points, inside, cut)
    return points


def _area(ring: list[tuple[float, float]]) -> float:
    return abs(sum(a[0] * b[1] - b[0] * a[1] for a, b in zip(ring, ring[1:] + ring[:1], strict=True))) / 2


def _round_ring(ring: Iterable[tuple[float, float]]) -> list[list[float]]:
    out: list[list[float]] = []
    for lat, lon in ring:
        point = [round(lat, _DECIMALS), round(lon, _DECIMALS)]
        if not out or out[-1] != point:
            out.append(point)
    if len(out) > 1 and out[0] == out[-1]:
        out.pop()
    return out


def _segment_distance(p: tuple[float, float], a: tuple[float, float], b: tuple[float, float]) -> float:
    dx, dy = b[0] - a[0], b[1] - a[1]
    if dx == 0 and dy == 0:
        return math.hypot(p[0] - a[0], p[1] - a[1])
    t = max(0.0, min(1.0, ((p[0] - a[0]) * dx + (p[1] - a[1]) * dy) / (dx * dx + dy * dy)))
    return math.hypot(p[0] - a[0] - t * dx, p[1] - a[1] - t * dy)


def _simplify_line(points: list[tuple[float, float]], tolerance: float) -> list[tuple[float, float]]:
    keep = [False] * len(points)
    keep[0] = keep[-1] = True
    stack = [(0, len(points) - 1)]
    while stack:
        first, last = stack.pop()
        best, index = 0.0, -1
        for i in range(first + 1, last):
            d = _segment_distance(points[i], points[first], points[last])
            if d > best:
                best, index = d, i
        if index >= 0 and best > tolerance:
            keep[index] = True
            stack += [(first, index), (index, last)]
    return [p for p, k in zip(points, keep, strict=True) if k]


def simplify(ring: list[tuple[float, float]], tolerance: float = _SIMPLIFY_TOLERANCE) -> list[tuple[float, float]]:
    """Drop the points of a ring that lie within ``tolerance`` of its outline (Douglas-Peucker).

    The ring is cut in two at the point farthest from its first one, so a closed outline keeps its shape.

    Args:
        ring: ``(lat, lon)`` points, not closed.
        tolerance: In degrees.

    Returns:
        The simplified ring, not closed; the ring itself when it has fewer than 5 points.
    """
    if len(ring) < 5:
        return ring
    far = max(range(len(ring)), key=lambda i: math.hypot(ring[i][0] - ring[0][0], ring[i][1] - ring[0][1]))
    if far == 0:
        return ring
    first = _simplify_line(ring[: far + 1], tolerance)
    second = _simplify_line(ring[far:] + ring[:1], tolerance)
    return first[:-1] + second[:-1]


def circle(lat: float, lon: float, radius_nm: float, points: int = _CIRCLE_POINTS) -> list[tuple[float, float]]:
    """A circle around a point as a ring of ``(lat, lon)`` (great-circle destination formula).

    Args:
        lat: The centre's latitude.
        lon: Its longitude.
        radius_nm: The radius, in nautical miles.
        points: How many points on the ring.

    Returns:
        The ring, not closed.
    """
    distance = radius_nm * _NM / _EARTH_RADIUS_M
    phi, lam = math.radians(lat), math.radians(lon)
    ring = []
    for k in range(points):
        bearing = 2 * math.pi * k / points
        phi2 = math.asin(math.sin(phi) * math.cos(distance) + math.cos(phi) * math.sin(distance) * math.cos(bearing))
        lam2 = lam + math.atan2(
            math.sin(bearing) * math.sin(distance) * math.cos(phi), math.cos(distance) - math.sin(phi) * math.sin(phi2)
        )
        ring.append((math.degrees(phi2), math.degrees(lam2)))
    return ring


def distance_nm(a: tuple[float, float], b: tuple[float, float]) -> float:
    """Great-circle distance between two ``(lat, lon)``, in nautical miles.

    Args:
        a: A point.
        b: Another.

    Returns:
        The distance.
    """
    phi1, phi2 = math.radians(a[0]), math.radians(b[0])
    dphi, dlam = phi2 - phi1, math.radians(b[1] - a[1])
    h = math.sin(dphi / 2) ** 2 + math.cos(phi1) * math.cos(phi2) * math.sin(dlam / 2) ** 2
    return 2 * _EARTH_RADIUS_M * math.asin(math.sqrt(h)) / _NM


# ---------------------------------------------------------------------------------------------- openAIP -> records


def _limit(raw: Mapping[str, Any] | None) -> dict[str, Any] | None:
    if not raw:
        return None
    return {
        "value": raw.get("value", 0),
        "unit": _UNITS.get(int(raw.get("unit", 1)), "ft"),
        "ref": _DATUMS.get(int(raw.get("referenceDatum", 1)), "MSL"),
    }


def convert(item: Mapping[str, Any], box: Box) -> dict[str, Any] | None:
    """One openAIP airspace as a record of the theatre file, or ``None`` when it is dropped.

    Dropped: a type not in :data:`KEPT_TYPES`, a geometry that is not a polygon, a polygon that falls outside the
    box (or only grazes its edge).

    Args:
        item: The raw API item.
        box: The theatre's box.

    Returns:
        ``{name, type, class, floor, ceiling, frequencies, country, source, polygon}``, the polygon as
        ``[[lat, lon], ...]`` not closed.
    """
    kind = KEPT_TYPES.get(int(item.get("type", -1)))
    geometry = item.get("geometry") or {}
    if kind is None or geometry.get("type") != "Polygon" or not geometry.get("coordinates"):
        return None
    ring = [(float(lat), float(lon)) for lon, lat in geometry["coordinates"][0]]
    clipped = simplify(clip_to_box(ring, box))
    if len(clipped) < 3 or _area(clipped) < _MIN_AREA:
        return None
    polygon = _round_ring(clipped)
    if len(polygon) < 3:
        return None
    country = item.get("country")
    return {
        "name": str(item.get("name", "")).strip(),
        "type": kind,
        "class": _CLASSES.get(int(item["icaoClass"])) if item.get("icaoClass") is not None else None,
        "floor": _limit(item.get("lowerLimit")),
        "ceiling": _limit(item.get("upperLimit")),
        "frequencies": [
            {"mhz": f["value"], "name": f.get("name", "")} for f in item.get("frequencies") or [] if f.get("value")
        ],
        "country": country if isinstance(country, str) else None,
        "source": OPENAIP_SOURCE_ID,
        "polygon": polygon,
    }


# -------------------------------------------------------------------------------------------- the data files


@dataclass
class Theatre:
    """A theatre of ``airspaces.yaml``.

    Attributes:
        name: The DCS theatre name.
        countries: The ISO codes openAIP is asked for.
        lotatc_mission: The regular expression of the LotATC file's ``mission`` key.
        box: The clipping box.
    """

    name: str
    countries: list[str]
    lotatc_mission: str
    box: Box


def load_theatres(theatres_file: Path = THEATRES_FILE, bounds_file: Path = BOUNDS_FILE) -> dict[str, Theatre]:
    """Read the theatre table and give each theatre its box.

    Args:
        theatres_file: ``airspaces.yaml``.
        bounds_file: ``theatre-bounds.yaml``, keyed by lowercased theatre name.

    Returns:
        Theatre name -> :class:`Theatre`.

    Raises:
        AirspacesError: A theatre has no box, or a country is not a two-letter code.
    """
    table = yaml.safe_load(theatres_file.read_text(encoding="utf-8"))["theatres"]
    bounds = yaml.safe_load(bounds_file.read_text(encoding="utf-8"))
    theatres = {}
    for name, entry in table.items():
        countries = entry["countries"]
        bad = [c for c in countries if not (isinstance(c, str) and len(c) == 2)]
        if bad:
            raise AirspacesError(f"{name}: {bad} are not ISO country codes (quote NO, YAML reads it as false)")
        b = bounds.get(name.lower())
        if b is None:
            raise AirspacesError(f"{name} has no box in {bounds_file.name}")
        theatres[name] = Theatre(
            name, list(countries), entry["lotatc_mission"], (b["min_lat"], b["min_lon"], b["max_lat"], b["max_lon"])
        )
    return theatres


def parse_dms(text: str) -> float:
    """An AIP coordinate as printed, ``DDMMSS.ssN`` or ``DDDMMSS.ssE``, in decimal degrees.

    Args:
        text: The coordinate, hemisphere letter last.

    Returns:
        Degrees, negative south and west.

    Raises:
        AirspacesError: Not a coordinate.
    """
    text = text.strip().upper()
    hemisphere, digits = text[-1:], text[:-1]
    width = {"N": 2, "S": 2, "E": 3, "W": 3}.get(hemisphere)
    whole = digits.split(".")[0]
    if width is None or len(whole) != width + 4 or not whole.isdigit():
        raise AirspacesError(f"not an AIP coordinate: {text!r}")
    degrees = int(digits[:width]) + int(digits[width : width + 2]) / 60 + float(digits[width + 2 :]) / 3600
    return -degrees if hemisphere in "SW" else degrees


_HAND_REQUIRED = ("theatre", "name", "type", "floor", "ceiling", "source", "reference")


def load_hand_zones(hand_file: Path = HAND_FILE) -> tuple[dict[str, dict[str, Any]], list[dict[str, Any]]]:
    """Read the zones drawn by hand and check each names a known source.

    Args:
        hand_file: ``airspaces-by-hand.yaml``: ``sources`` (id -> name, date, licence, url) and ``zones``.

    Returns:
        ``(sources, zones)``, each zone as a record of the theatre file plus its ``theatre``, ``airfield`` and
        ``reference``.

    Raises:
        AirspacesError: A zone misses a field, names an unknown source, or has neither ``circle`` nor ``polygon``.
    """
    data = yaml.safe_load(hand_file.read_text(encoding="utf-8")) or {}
    sources: dict[str, dict[str, Any]] = data.get("sources") or {}
    zones = []
    for zone in data.get("zones") or []:
        missing = [key for key in _HAND_REQUIRED if not zone.get(key) and zone.get(key) != 0]
        if missing:
            raise AirspacesError(f"hand-drawn zone {zone.get('name')!r} misses {missing}")
        if zone["source"] not in sources:
            raise AirspacesError(f"hand-drawn zone {zone['name']!r} names an unknown source {zone['source']!r}")
        if "circle_dms" in zone:
            c = zone["circle_dms"]
            ring = circle(parse_dms(str(c["lat"])), parse_dms(str(c["lon"])), float(c["radius_nm"]))
        elif "polygon_dms" in zone:
            ring = [(parse_dms(str(lat)), parse_dms(str(lon))) for lat, lon in zone["polygon_dms"]]
        else:
            raise AirspacesError(f"hand-drawn zone {zone['name']!r} has neither circle_dms nor polygon_dms")
        zones.append(
            {
                "theatre": zone["theatre"],
                "airfield": zone.get("airfield"),
                "reference": zone["reference"],
                "name": zone["name"],
                "type": zone["type"],
                "class": zone.get("class"),
                "floor": dict(zone["floor"]),
                "ceiling": dict(zone["ceiling"]),
                "frequencies": [dict(f) for f in zone.get("frequencies") or []],
                "country": zone.get("country"),
                "source": zone["source"],
                "polygon": _round_ring(ring),
            }
            | ({"remarks": zone["remarks"]} if zone.get("remarks") else {})
        )
    return sources, zones


def merge_hand_zones(
    theatre_file: dict[str, Any], sources: Mapping[str, Mapping[str, Any]], zones: Iterable[Mapping[str, Any]]
) -> dict[str, Any]:
    """Replace the theatre file's hand-drawn zones with the current ones (``--merge``).

    Args:
        theatre_file: A theatre file, openAIP zones and older hand zones.
        sources: The hand sources.
        zones: Every hand zone; only the file's theatre's are kept.

    Returns:
        A new theatre file: the openAIP zones, then the hand zones, and the sources they cite.
    """
    theatre = theatre_file["theatre"]
    mine = [{k: v for k, v in z.items() if k not in ("theatre", "airfield")} for z in zones if z["theatre"] == theatre]
    kept = [a for a in theatre_file["airspaces"] if a["source"] == OPENAIP_SOURCE_ID]
    file_sources = {k: v for k, v in theatre_file["sources"].items() if k == OPENAIP_SOURCE_ID}
    for zone in mine:
        file_sources[zone["source"]] = dict(sources[zone["source"]])
    return {**theatre_file, "sources": file_sources, "airspaces": kept + mine}


def theatre_file(theatre: Theatre, raw: Mapping[str, list[dict[str, Any]]], fetched: Iterable[str]) -> dict[str, Any]:
    """The theatre file from openAIP's raw answers.

    An airspace filed under two of the theatre's countries is written once (same openAIP ``_id``).

    Args:
        theatre: The theatre.
        raw: Country -> raw items.
        fetched: The fetch dates; the oldest is written.

    Returns:
        ``{theatre, sources, airspaces}``.
    """
    seen: set[str] = set()
    airspaces = []
    for country in theatre.countries:
        for item in raw.get(country, []):
            key = str(item.get("_id", id(item)))
            if key in seen:
                continue
            record = convert(item, theatre.box)
            if record is not None:
                seen.add(key)
                airspaces.append(record)
    airspaces.sort(key=lambda a: (a["type"], a["name"]))
    return {
        "theatre": theatre.name,
        "sources": {
            OPENAIP_SOURCE_ID: {
                "name": "openAIP",
                "url": "https://www.openaip.net",
                "licence": "CC BY-NC 4.0",
                "attribution": OPENAIP_ATTRIBUTION,
                "date": min(fetched, default=""),
            }
        },
        "airspaces": airspaces,
    }


def write_json(data: Mapping[str, Any], path: Path) -> Path:
    """Write a compact JSON file (one airspace per line, so a diff stays readable).

    Args:
        data: A theatre file or a LotATC file.
        path: Where.

    Returns:
        The path.
    """
    path.parent.mkdir(parents=True, exist_ok=True)
    head = {k: v for k, v in data.items() if k not in ("airspaces", "drawings")}
    listed = "airspaces" if "airspaces" in data else "drawings"
    body = ",\n".join(json.dumps(item, ensure_ascii=False, separators=(",", ":")) for item in data[listed])
    text = json.dumps(head, ensure_ascii=False, separators=(",", ":"))[:-1]
    text += f',"{listed}":[\n{body}\n]}}\n' if body else f',"{listed}":[]}}\n'
    path.write_text(text, encoding="utf-8", newline="\n")
    return path


def hand_zone_offsets(
    zones: Iterable[Mapping[str, Any]], positions: Mapping[str, list[Mapping[str, Any]]]
) -> list[tuple[str, str, float | None]]:
    """How far each hand-drawn zone's centre is from the DCS airfield it surrounds (ticket 02, check 4).

    The centre is the mean of the polygon's points; the airfield's place is its reference point
    (``airdrome-positions.yaml``).

    Args:
        zones: The hand zones, with their ``theatre`` and ``airfield``.
        positions: Theatre -> ``[{name, lat, lon}]``.

    Returns:
        ``(zone, airfield, offset in NM)``; the offset is ``None`` when the airfield is not found.
    """
    out: list[tuple[str, str, float | None]] = []
    for zone in zones:
        airfield = zone.get("airfield")
        if not airfield:
            continue
        match = next((p for p in positions.get(zone["theatre"], []) if p["name"] == airfield), None)
        polygon = zone["polygon"]
        centre = (sum(p[0] for p in polygon) / len(polygon), sum(p[1] for p in polygon) / len(polygon))
        offset = None if match is None else distance_nm(centre, (float(match["lat"]), float(match["lon"])))
        out.append((zone["name"], airfield, offset))
    return out


# ------------------------------------------------------------------------------------------------------- LotATC

#: Line colour, fill colour (``#AARRGGBB``), brush (1 solid) and line style (1 solid, 2 dash) per type.
_LOTATC_STYLE: dict[str, tuple[str, str, int]] = {
    "CTR": ("#ff2f6fff", "#142f6fff", 1),
    "MCTR": ("#ff2f6fff", "#142f6fff", 2),
    "ATZ": ("#ff2fb0ff", "#102fb0ff", 1),
    "MATZ": ("#ff2fb0ff", "#102fb0ff", 2),
    "TMA": ("#ff9a6fff", "#00000000", 1),
    "CTA": ("#ff9a6fff", "#00000000", 2),
    "R": ("#ffff3b30", "#22ff3b30", 1),
    "P": ("#ffd00000", "#33d00000", 1),
    "D": ("#ffffa000", "#18ffa000", 2),
    "TRA": ("#ffb040ff", "#10b040ff", 2),
    "TSA": ("#ffb040ff", "#10b040ff", 2),
}
_FT = 0.3048


def format_limit(limit: Mapping[str, Any] | None) -> str:
    """A vertical limit as a controller reads it: ``GND``, ``FL95``, ``5000 ft MSL``, ``1500 ft AGL``.

    Args:
        limit: ``{value, unit, ref}``.

    Returns:
        The text; ``?`` when unknown.
    """
    if not limit:
        return "?"
    value, unit, ref = limit.get("value", 0), limit.get("unit", "ft"), limit.get("ref", "MSL")
    if ref == "UNL":
        return "UNL"
    if unit == "FL":
        return f"FL{value}"
    if ref == "GND" and not value:
        return "GND"
    return f"{value} {unit} {'AGL' if ref == 'GND' else ref}"


def _metres(limit: Mapping[str, Any] | None) -> float | None:
    """A limit in metres for LotATC's ``floorAltitude``/``ceilAltitude``; ``None`` when not above sea level."""
    if not limit:
        return None
    value, unit, ref = float(limit.get("value", 0)), limit.get("unit", "ft"), limit.get("ref", "MSL")
    if ref == "UNL":
        return None
    if unit == "FL":
        return round(value * 100 * _FT)
    if ref == "GND":
        return 0 if value == 0 else None
    return round(value * _FT if unit == "ft" else value)


def lotatc_file(theatre_data: Mapping[str, Any], mission: str) -> dict[str, Any]:
    """A LotATC drawing file for one theatre (annex "Draw JSON Format": ``drawings``, ``enable``, ``mission``).

    The drawings are a flat list of polygons, no group: a LotATC 2 client drops nested groups. Each carries its
    limits in its label and the source in its description; the file's ``author`` carries the attribution.

    Args:
        theatre_data: A theatre file.
        mission: The regular expression the mission's name must match.

    Returns:
        The file, ready for ``userdb/drawings/blue/``.
    """
    sources = theatre_data["sources"]
    drawings = []
    for index, zone in enumerate(theatre_data["airspaces"]):
        color, fill, line = _LOTATC_STYLE.get(zone["type"], ("#ffffffff", "#00000000", 1))
        limits = f"{format_limit(zone['floor'])} - {format_limit(zone['ceiling'])}"
        kind = zone["type"] + (f" {zone['class']}" if zone.get("class") else "")
        freqs = " ".join(f"{f['name']} {f['mhz']}".strip() for f in zone.get("frequencies", []))
        source = sources.get(zone["source"], {})
        drawing: dict[str, Any] = {
            "type": "polygon",
            "id": "{"
            + str(uuid.uuid5(uuid.NAMESPACE_URL, f"veaf-airspace/{theatre_data['theatre']}/{index}/{zone['name']}"))
            + "}",
            "name": zone["name"],
            "text": f"{zone['name']}\n{kind} {limits}",
            "description": f"{kind} {limits} {freqs}".strip()
            + f" — {source.get('attribution') or source.get('name', '')}",
            "author": "VEAF",
            "timestamp": "",
            "visible": True,
            "shared": False,
            "color": color,
            "colorBg": fill,
            "brushStyle": 1,
            "lineStyle": line,
            "lineWidth": 1,
            "font": {"color": color, "font": "LotAtc Sans"},
            "points": [{"latitude": lat, "longitude": lon} for lat, lon in zone["polygon"]],
        }
        floor, ceiling = _metres(zone["floor"]), _metres(zone["ceiling"])
        if floor is not None:
            drawing["floorAltitude"] = floor
        if ceiling is not None:
            drawing["ceilAltitude"] = ceiling
        drawings.append(drawing)
    attribution = "; ".join(s.get("attribution") or f"{s.get('name')} ({s.get('date')})" for s in sources.values())
    return {
        "author": f"VEAF - {attribution}",
        "enable": "true",
        "format": 3,
        "mission": mission,
        "drawings": drawings,
    }


# ---------------------------------------------------------------------------------------------- the commands


def _selected(theatres: Mapping[str, Theatre], names: Iterable[str]) -> list[Theatre]:
    wanted = list(names)
    unknown = [n for n in wanted if n not in theatres]
    if unknown:
        raise AirspacesError(f"unknown theatre(s) {unknown}; known: {sorted(theatres)}")
    return [theatres[n] for n in wanted] if wanted else list(theatres.values())


def build_files(
    names: Iterable[str],
    output: Path = DEFAULT_OUTPUT_DIR,
    cache_dir: Path = DEFAULT_CACHE_DIR,
    api_key: str | None = None,
    refresh: bool = False,
    client: OpenAipClient | None = None,
    theatres: Mapping[str, Theatre] | None = None,
    hand_file: Path = HAND_FILE,
) -> list[Path]:
    """Fetch (or read from the cache), clip, add the hand-drawn zones, write one file per theatre.

    The key is only looked for when a country must be fetched.

    Args:
        names: The theatres; every one of ``airspaces.yaml`` when empty.
        output: The folder of the ``airspaces-<Theatre>.json`` files.
        cache_dir: The raw answers' cache.
        api_key: ``--api-key``.
        refresh: Fetch again what is cached.
        client: The client to use (the tests'); built from the key otherwise.
        theatres: The theatre table (``airspaces.yaml`` by default).
        hand_file: The hand-drawn zones.

    Returns:
        The written files.
    """
    selected = _selected(theatres or load_theatres(), names)
    sources, zones = load_hand_zones(hand_file)
    countries = {c for t in selected for c in t.countries}
    missing = refresh or any(not (cache_dir / f"{c}.json").is_file() for c in countries)
    if client is None and missing:
        client = OpenAipClient(read_api_key(api_key))
    raw: dict[str, list[dict[str, Any]]] = {}
    fetched: dict[str, str] = {}
    for country in sorted(countries):
        raw[country], fetched[country] = fetch_cached(client, country, cache_dir, refresh)
    written = []
    for theatre in selected:
        data = theatre_file(theatre, raw, [fetched[c] for c in theatre.countries])
        written.append(write_json(merge_hand_zones(data, sources, zones), output / f"airspaces-{theatre.name}.json"))
    return written


def merge_files(
    names: Iterable[str],
    output: Path = DEFAULT_OUTPUT_DIR,
    theatres: Mapping[str, Theatre] | None = None,
    hand_file: Path = HAND_FILE,
) -> list[Path]:
    """Put the current hand-drawn zones in the committed theatre files, without calling openAIP (``--merge``).

    Args:
        names: The theatres; every one when empty.
        output: The folder of the theatre files.
        theatres: The theatre table.
        hand_file: The hand-drawn zones.

    Returns:
        The rewritten files (a theatre without a file is skipped).
    """
    sources, zones = load_hand_zones(hand_file)
    written = []
    for theatre in _selected(theatres or load_theatres(), names):
        path = output / f"airspaces-{theatre.name}.json"
        if path.is_file():
            data = json.loads(path.read_text(encoding="utf-8"))
            written.append(write_json(merge_hand_zones(data, sources, zones), path))
    return written


def write_lotatc_files(
    names: Iterable[str],
    output: Path,
    source_dir: Path = DEFAULT_OUTPUT_DIR,
    theatres: Mapping[str, Theatre] | None = None,
) -> list[Path]:
    """One LotATC drawing file per theatre, from the committed theatre files.

    Args:
        names: The theatres; every one when empty.
        output: Where the ``VEAF-Airspaces-<Theatre>.json`` files go (``userdb/drawings/blue/`` on a server).
        source_dir: The committed theatre files.
        theatres: The theatre table, for each one's ``lotatc_mission``.

    Returns:
        The written files.
    """
    written = []
    for theatre in _selected(theatres or load_theatres(), names):
        data = json.loads((source_dir / f"airspaces-{theatre.name}.json").read_text(encoding="utf-8"))
        written.append(
            write_json(lotatc_file(data, theatre.lotatc_mission), output / f"VEAF-Airspaces-{theatre.name}.json")
        )
    return written


def count_by_type(path: Path) -> dict[str, int]:
    """How many airspaces of each type a theatre file holds, for the command's report.

    Args:
        path: A theatre file.

    Returns:
        Type -> count.
    """
    counts: dict[str, int] = {}
    for airspace in json.loads(path.read_text(encoding="utf-8"))["airspaces"]:
        counts[airspace["type"]] = counts.get(airspace["type"], 0) + 1
    return dict(sorted(counts.items()))
