"""Write one airfield file per theatre for the website's SITAC diagrams (FEAT-SITAC-AIRFIELD-DIAGRAMS).

The website draws each airfield in vector over the campaign map: runways with their numbers, parking stands,
the frequencies, TACAN and ILS with its extended centreline. Everything comes from data VMCT already commits,
none of it read twice:

- the airfield's name, place and elevation: ``veaf_libs/data/airdrome-positions.yaml``;
- the tower frequencies and the TACAN: ``veaf_libs/data/airfield-frequencies.yaml``, the table the ATIS reads;
- the ILS: the frequency captures (``airfield_freq_dumps/``), read from ``Beacons.lua`` with the TACAN;
- the parking stands: the slimmed table of ``veaf_libs/data/parking/``;
- the runways: the runway captures (``airbase_dumps/runways/``), ``Airbase:getRunways()`` as DCS returned it.

Positions are converted with :func:`veaf_libs.coordinates.xy_to_latlon`, the projection the rest of VMCT uses,
so a diagram falls on the SITAC's units. Coordinates are rounded to 5 decimals (about a metre), lengths to the
metre, and nothing the website does not draw is written.

Run via ``veaf-build airfield-diagrams --output <folder>``; see ``doc/developer/airfield-diagrams.md``.
"""

from __future__ import annotations

import json
import math
from dataclasses import dataclass, field
from pathlib import Path
from typing import Any

import yaml
from veaf_libs.coordinates import xy_to_latlon  # type: ignore[import-not-found]

from veaf_build.dcs_data.airfield_freqs import AIRBASE_DUMPS_DIR, DEFAULT_OUTPUT, DUMPS_DIR, load_dumps

_DATA = DEFAULT_OUTPUT.parent

#: The runway captures, beside the airbase and parking dumps.
RUNWAY_DUMPS_DIR = AIRBASE_DUMPS_DIR / "runways"

#: A runway name further than this from both of its runway's directions is another runway's (schema note on
#: ``getRunways``: at a field with several runways, element k carries the name of runway ceil(k / 2)).
_NAME_TOLERANCE_DEG = 40.0

#: ``Term_Type`` 16 is a spawn point on the runway, not a parking stand (``veaf_libs/dcs_parking.py``).
_RUNWAY_SPAWN_POINT = "16"

#: An ILS belongs to a runway when its course is within this of the runway's axis…
_ILS_AXIS_TOLERANCE_DEG = 5.0
#: …and its localizer within this of the runway's centreline, in metres.
_ILS_OFFSET_TOLERANCE_M = 200.0


@dataclass
class Sources:
    """What the airfield files are made of, per theatre.

    Attributes:
        positions: Theatre -> ``[{name, id, lat, lon, elevation?}]`` (``airdrome-positions.yaml``).
        frequencies: Theatre -> airdrome id -> ``{uhf?, vhf?, fm?, tacan?}`` (``airfield-frequencies.yaml``).
        ils: Theatre -> airdrome id -> ILS records (``airfield_freqs.parse_ils``).
        parking: Theatre -> airdrome id -> ``[{x, y, t}]`` (the slimmed parking table).
        runways: Theatre -> airdrome id -> runway elements as captured, values as strings.
    """

    positions: dict[str, list[dict[str, Any]]]
    frequencies: dict[str, dict[int, dict[str, Any]]] = field(default_factory=dict)
    ils: dict[str, dict[int, list[dict[str, Any]]]] = field(default_factory=dict)
    parking: dict[str, dict[int, list[dict[str, Any]]]] = field(default_factory=dict)
    runways: dict[str, dict[int, list[dict[str, str]]]] = field(default_factory=dict)


def load_sources(
    data_dir: Path = _DATA, freq_dumps_dir: Path = DUMPS_DIR, runway_dumps_dir: Path = RUNWAY_DUMPS_DIR
) -> Sources:
    """Read every committed source.

    Args:
        data_dir: The ``veaf_libs/data`` folder.
        freq_dumps_dir: The frequency captures, which carry the ILS.
        runway_dumps_dir: The runway captures.

    Returns:
        The sources, every theatre that has some.
    """
    positions = yaml.safe_load((data_dir / "airdrome-positions.yaml").read_text(encoding="utf-8"))["theatres"]
    frequencies = yaml.safe_load((data_dir / "airfield-frequencies.yaml").read_text(encoding="utf-8"))["theatres"]
    ils = {
        theatre: {int(r["id"]): r["ils"] for r in records if r.get("ils")}
        for theatre, records in load_dumps(freq_dumps_dir).items()
    }
    parking: dict[str, dict[int, list[dict[str, Any]]]] = {}
    for path in sorted((data_dir / "parking").glob("*.json")):
        doc = json.loads(path.read_text(encoding="utf-8"))
        parking[doc["theatre"]] = {int(k): v for k, v in doc["by_airbase"].items()}
    runways: dict[str, dict[int, list[dict[str, str]]]] = {}
    for path in sorted(runway_dumps_dir.glob("*.json")):
        doc = json.loads(path.read_text(encoding="utf-8"))
        runways[doc["theatre"]] = {int(k): v for k, v in doc["runways_by_airbase"].items()}
    return Sources(
        positions=positions,
        frequencies={t: {int(k): v for k, v in entries.items()} for t, entries in frequencies.items()},
        ils=ils,
        parking=parking,
        runways=runways,
    )


def _ll(theatre: str, x: float, z: float) -> list[float]:
    """Return ``[lat, lon]`` of a runtime ``(x, z)``, rounded to about a metre."""
    lat, lon = xy_to_latlon(theatre, x, z)
    return [round(lat, 5), round(lon, 5)]


def _bearing(lat1: float, lon1: float, lat2: float, lon2: float) -> float:
    """Return the true bearing from one point to another, in degrees."""
    p1, p2, dl = math.radians(lat1), math.radians(lat2), math.radians(lon2 - lon1)
    y = math.sin(dl) * math.cos(p2)
    x = math.cos(p1) * math.sin(p2) - math.sin(p1) * math.cos(p2) * math.cos(dl)
    return math.degrees(math.atan2(y, x)) % 360


def _angle_between(a: float, b: float) -> float:
    """Return the smallest angle between two headings, in degrees."""
    d = abs(a - b) % 360
    return min(d, 360 - d)


def _number(heading: float) -> str:
    """Return the runway number of a heading: ``04``, ``36``."""
    n = round(heading / 10) % 36
    return f"{n or 36:02d}"


def _unit(heading: float) -> tuple[float, float]:
    """Return the ``(x, z)`` unit vector of a grid heading (x north, z east)."""
    return math.cos(math.radians(heading)), math.sin(math.radians(heading))


@dataclass
class _Runway:
    """A runway in the terrain's metres: its centre, the heading it is laid along, its size and its name."""

    x: float
    z: float
    heading: float
    length: float
    width: float
    name: str


def _float(element: dict[str, str], key: str) -> float | None:
    try:
        return float(element[key])
    except (KeyError, ValueError):
        return None


def _perimeter_size(element: dict[str, str], heading: float) -> tuple[float, float] | None:
    """Return ``(length, width)`` measured on the runway's perimeter, or ``None`` without one.

    Its points come flattened as ``perimeter.<i>.x`` and ``perimeter.<i>.y`` (or ``.z``): a 2D point of DCS
    carries the east coordinate as ``y``.
    """
    points = []
    for i in range(1, 64):
        px = _float(element, f"perimeter.{i}.x")
        pz = _float(element, f"perimeter.{i}.y")
        if pz is None:
            pz = _float(element, f"perimeter.{i}.z")
        if px is None or pz is None:
            break
        points.append((px, pz))
    if len(points) < 4:
        return None
    along, across = _unit(heading), _unit(heading + 90)
    a = [px * along[0] + pz * along[1] for px, pz in points]
    c = [px * across[0] + pz * across[1] for px, pz in points]
    return max(a) - min(a), max(c) - min(c)


def _runway(element: dict[str, str]) -> _Runway | None:
    """Read one captured runway element, or ``None`` when it has no position or course.

    ``course`` is in radians, counted the other way round: the heading is ``-course`` in degrees, as
    ``veafAirbaseRunway:create`` reads it.
    """
    x, z, course = _float(element, "position.x"), _float(element, "position.z"), _float(element, "course")
    if x is None or z is None or course is None:
        return None
    heading = math.degrees(-course) % 360
    size = _perimeter_size(element, heading)
    length, width = size if size else (_float(element, "length") or 0.0, _float(element, "width") or 0.0)
    return _Runway(x, z, heading, length, width, element.get("Name", "").strip())


def _same_runway(a: _Runway, b: _Runway) -> bool:
    return math.hypot(a.x - b.x, a.z - b.z) < 10 and _angle_between(a.heading % 180, b.heading % 180) < 1


def _runway_ends(theatre: str, runway: _Runway) -> list[dict[str, Any]]:
    """Return both ends of a runway, each with its number, lowest number first.

    The end an aircraft landing on ``heading`` starts from carries the number of ``heading``. DCS's ``Name``
    gives that number when it matches one of the two directions; otherwise the true course gives it.
    """
    along = _unit(runway.heading)
    half = runway.length / 2
    start = (runway.x - half * along[0], runway.z - half * along[1])
    stop = (runway.x + half * along[0], runway.z + half * along[1])
    start_ll, stop_ll = _ll(theatre, *start), _ll(theatre, *stop)
    course = _bearing(start_ll[0], start_ll[1], stop_ll[0], stop_ll[1])
    start_number = _number(course)
    if runway.name.isdigit():
        named = int(runway.name) * 10
        if _angle_between(named, course) <= _NAME_TOLERANCE_DEG:
            start_number = _number(named)
        elif _angle_between(named, course + 180) <= _NAME_TOLERANCE_DEG:
            start_number = _number(named + 180)
    stop_number = _number(int(start_number) * 10 + 180)
    ends = [
        {"number": start_number, "lat": start_ll[0], "lon": start_ll[1], "_xz": start},
        {"number": stop_number, "lat": stop_ll[0], "lon": stop_ll[1], "_xz": stop},
    ]
    return sorted(ends, key=lambda end: end["number"])


def _ils_record(theatre: str, ils: dict[str, Any], runways: list[tuple[_Runway, list[dict[str, Any]]]]) -> dict:
    """Return the website's view of one ILS: frequency, landing course, runway and where its centreline starts.

    The centreline starts at the threshold of the runway the localizer is aligned with; with no captured runway,
    at the foot of the glideslope on the localizer's axis, a few hundred metres into the runway.
    """
    lx, lz = ils["localizer"]
    beam = (ils.get("direction") or 0.0) % 360
    landing = (beam + 180) % 360
    far = _ll(theatre, lx + 1000 * _unit(beam)[0], lz + 1000 * _unit(beam)[1])
    loc = _ll(theatre, lx, lz)
    record: dict[str, Any] = {
        "freq": ils["freq"],
        "callsign": ils.get("callsign", ""),
        "course": round(_bearing(far[0], far[1], loc[0], loc[1]), 1),
    }
    for runway, ends in runways:
        if _angle_between(runway.heading % 180, landing % 180) > _ILS_AXIS_TOLERANCE_DEG:
            continue
        across = _unit(runway.heading + 90)
        if abs((lx - runway.x) * across[0] + (lz - runway.z) * across[1]) > _ILS_OFFSET_TOLERANCE_M:
            continue
        # the threshold is the end away from the localizer, which stands past the other one
        threshold = max(ends, key=lambda end: math.hypot(end["_xz"][0] - lx, end["_xz"][1] - lz))
        record["runway"] = threshold["number"]
        record["threshold"] = [threshold["lat"], threshold["lon"]]
        return record
    if ils.get("glideslope"):
        gx, gz = ils["glideslope"]
        b = _unit(beam)
        foot = (gx - lx) * b[0] + (gz - lz) * b[1]
        record["threshold"] = _ll(theatre, lx + foot * b[0], lz + foot * b[1])
    return record


def theatre_file(theatre: str, sources: Sources) -> dict[str, Any]:
    """Build one theatre's airfield file.

    Args:
        theatre: Runtime theatre name.
        sources: Output of :func:`load_sources`.

    Returns:
        ``{theatre, airfields: [...]}``, the airfields in the positions' order.
    """
    airfields = []
    freqs = sources.frequencies.get(theatre, {})
    ils_by_id = sources.ils.get(theatre, {})
    parking = sources.parking.get(theatre, {})
    runway_elements = sources.runways.get(theatre, {})
    for position in sources.positions.get(theatre, []):
        airdrome_id = int(position["id"])
        airfield: dict[str, Any] = {
            "id": airdrome_id,
            "name": position["name"],
            "lat": round(float(position["lat"]), 5),
            "lon": round(float(position["lon"]), 5),
        }
        if position.get("elevation") is not None:
            airfield["elevation"] = round(float(position["elevation"]))
        runways: list[tuple[_Runway, list[dict[str, Any]]]] = []
        for element in runway_elements.get(airdrome_id, []):
            runway = _runway(element)
            if runway and runway.length > 0 and not any(_same_runway(runway, kept) for kept, _ in runways):
                runways.append((runway, _runway_ends(theatre, runway)))
        if airdrome_id in runway_elements:
            airfield["runways"] = [
                {
                    "ends": [{k: v for k, v in end.items() if k != "_xz"} for end in ends],
                    "length": round(runway.length),
                    "width": round(runway.width),
                }
                for runway, ends in runways
            ]
        airfield["parking"] = [
            [*_ll(theatre, float(stand["x"]), float(stand["y"])), int(stand["t"])]
            for stand in parking.get(airdrome_id, [])
            if str(stand["t"]) != _RUNWAY_SPAWN_POINT
        ]
        entry = freqs.get(airdrome_id, {})
        bands = {band: entry[band] for band in ("uhf", "vhf", "fm") if band in entry}
        if bands:
            airfield["freqs"] = bands
        if entry.get("tacan"):
            airfield["tacan"] = entry["tacan"]
        if ils_by_id.get(airdrome_id):
            airfield["ils"] = [_ils_record(theatre, ils, runways) for ils in ils_by_id[airdrome_id]]
        airfields.append(airfield)
    return {"theatre": theatre, "airfields": airfields}


def write_files(sources: Sources, output_dir: Path, theatres: list[str] | None = None) -> list[Path]:
    """Write ``airfields-<Theatre>.json`` for every theatre with airfields, compact.

    Args:
        sources: Output of :func:`load_sources`.
        output_dir: Destination folder (created if missing).
        theatres: Only these theatres; every one when ``None`` or empty.

    Returns:
        The written paths, sorted by theatre.
    """
    output_dir.mkdir(parents=True, exist_ok=True)
    written = []
    for theatre in sorted(sources.positions):
        if theatres and theatre not in theatres:
            continue
        doc = theatre_file(theatre, sources)
        if not doc["airfields"]:
            continue
        path = output_dir / f"airfields-{theatre}.json"
        path.write_text(
            json.dumps(doc, ensure_ascii=False, separators=(",", ":")) + "\n", encoding="utf-8", newline="\n"
        )
        written.append(path)
    return written
