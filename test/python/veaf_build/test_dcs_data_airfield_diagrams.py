"""Tests for the website's airfield files (FEAT-SITAC-AIRFIELD-DIAGRAMS ticket 02)."""

from __future__ import annotations

import json
import math
from pathlib import Path
from typing import Any

import pytest

from veaf_build.dcs_data import airfield_diagrams as D

# Batumi as the committed data hold it: its reference point, its ILS 13 (Beacons.lua), a parking stand, and a
# runway element shaped like what `Airbase:getRunways()` returns (course in radians, negative, as veafAirbases
# reads it). The runway is laid on the ILS axis so the two agree.
_ILS = {
    "callsign": "ILU",
    "freq": 110.3,
    "direction": -54.42,
    "localizer": [-356584.8, 618472.4],
    "glideslope": [-355396.8, 616600.5],
}
_LANDING = (-54.42 + 180) % 360  # 125.58: the beam points away from the runway
_DIR = (math.cos(math.radians(_LANDING)), math.sin(math.radians(_LANDING)))
# the runway's far end 300 m short of the localizer, its centre 1 200 m before that
_CENTRE = (-356584.8 - 1500 * _DIR[0], 618472.4 - 1500 * _DIR[1])


def _runway(**extra: str) -> dict[str, str]:
    element = {
        "index": "1",
        "Name": "13",
        "course": str(-math.radians(_LANDING)),
        "length": "2400",
        "width": "60",
        "position.x": str(_CENTRE[0]),
        "position.y": "10",
        "position.z": str(_CENTRE[1]),
    }
    element.update(extra)
    return element


def _sources(runways: list[dict[str, str]] | None = None) -> D.Sources:
    return D.Sources(
        positions={"Caucasus": [{"name": "Batumi", "id": 22, "lat": 41.609597, "lon": 41.600237, "elevation": 10.0}]},
        frequencies={"Caucasus": {22: {"name": "Batumi", "uhf": 260.0, "vhf": 131.0, "fm": 40.4, "tacan": "16X"}}},
        ils={"Caucasus": {22: [dict(_ILS)]}},
        parking={"Caucasus": {22: [{"x": -356017.9375, "y": 618172.1875, "t": "104"}]}},
        runways={"Caucasus": {22: runways}} if runways is not None else {},
    )


def _batumi(runways: list[dict[str, str]] | None = None) -> dict[str, Any]:
    return D.theatre_file("Caucasus", _sources(runways))["airfields"][0]


def test_an_airfield_carries_its_name_place_elevation_frequencies_and_tacan() -> None:
    batumi = _batumi()
    assert (batumi["id"], batumi["name"], batumi["elevation"]) == (22, "Batumi", 10)
    assert (batumi["lat"], batumi["lon"]) == (41.6096, 41.60024)
    assert batumi["freqs"] == {"uhf": 260.0, "vhf": 131.0, "fm": 40.4}
    assert batumi["tacan"] == "16X"


def test_parking_stands_are_placed_in_lat_lon_with_their_type() -> None:
    assert _batumi()["parking"] == [[41.60705, 41.60932, 104]]


def test_an_ils_gives_its_landing_course_and_starts_its_centreline_at_the_glideslope_without_runways() -> None:
    (ils,) = _batumi()["ils"]
    assert (ils["freq"], ils["callsign"]) == (110.3, "ILU")
    # a true course: the terrain's x axis points to grid north, 5.8° west of true north at Batumi (the Caucasus
    # projection's central meridian is 33° E, Batumi is at 41.6° E and 41.6° N: 8.6° x sin 41.6°)
    assert ils["course"] == pytest.approx(_LANDING + 5.8, abs=0.2)
    assert "runway" not in ils
    # the glideslope's foot on the localizer axis: within the runway, ~1 900 m from the localizer
    assert ils["threshold"] == pytest.approx([41.6136, 41.5917], abs=0.002)


def test_a_runway_gets_both_ends_their_numbers_its_length_and_width() -> None:
    (runway,) = _batumi([_runway()])["runways"]
    assert (runway["length"], runway["width"]) == (2400, 60)
    assert [end["number"] for end in runway["ends"]] == ["13", "31"]
    # the threshold of 13 is the north-west end, where an aircraft landing on 125° starts
    assert runway["ends"][0]["lat"] > runway["ends"][1]["lat"]
    assert runway["ends"][0]["lon"] < runway["ends"][1]["lon"]


def test_an_ils_on_a_runway_starts_at_that_runway_s_threshold_and_names_it() -> None:
    batumi = _batumi([_runway()])
    (ils,) = batumi["ils"]
    assert ils["runway"] == "13"
    threshold = batumi["runways"][0]["ends"][0]
    assert ils["threshold"] == [threshold["lat"], threshold["lon"]]


def test_a_runway_name_that_does_not_match_its_course_is_replaced_by_the_course() -> None:
    """At a field with several runways, element k > 1 carries the name of runway ceil(k / 2) (schema note)."""
    (runway,) = _batumi([_runway(Name="04")])["runways"]
    assert [end["number"] for end in runway["ends"]] == ["13", "31"]


def test_a_name_given_for_the_opposite_direction_numbers_the_opposite_end() -> None:
    (runway,) = _batumi([_runway(Name="31")])["runways"]
    assert [end["number"] for end in runway["ends"]] == ["13", "31"]


def test_a_runway_s_perimeter_wins_over_its_length_and_width() -> None:
    """The perimeter is the runway DCS draws; the length and width may be another runway's (schema note)."""
    along, across = _DIR, (-_DIR[1], _DIR[0])
    corners = [
        (_CENTRE[0] + a * 1600 * along[0] + c * 25 * across[0], _CENTRE[1] + a * 1600 * along[1] + c * 25 * across[1])
        for a, c in ((-1, -1), (1, -1), (1, 1), (-1, 1))
    ]
    perimeter = {f"perimeter.{i}.{k}": str(v) for i, (x, z) in enumerate(corners, 1) for k, v in (("x", x), ("y", z))}
    (runway,) = _batumi([_runway(**perimeter)])["runways"]
    assert (runway["length"], runway["width"]) == (3200, 50)


def _on_axis(along: float, across: float = 0.0) -> dict[str, Any]:
    """A runway spawn point ``along`` metres from the runway's centre, ``across`` metres off its centreline."""
    side = (-_DIR[1], _DIR[0])
    x = _CENTRE[0] + along * _DIR[0] + across * side[0]
    z = _CENTRE[1] + along * _DIR[1] + across * side[1]
    return {"x": x, "y": z, "t": "16"}


def test_the_runway_spawn_points_at_both_ends_give_the_runway_s_length() -> None:
    """At a field with several runways, element k > 1 carries another runway's length (measured 2026-12-14:
    Ben Gurion, Cologne, Frankfurt); the spawn points DCS puts at both ends of each runway measure its own."""
    sources = _sources([_runway()])
    sources.parking["Caucasus"][22] += [_on_axis(-1500, 3), _on_axis(1500, -3)]
    (runway,) = D.theatre_file("Caucasus", sources)["airfields"][0]["runways"]
    assert runway["length"] == 3000


def test_a_spawn_point_with_no_partner_at_the_other_end_does_not_count() -> None:
    """A crossing runway's end can sit on this runway's axis, on one side only."""
    sources = _sources([_runway()])
    sources.parking["Caucasus"][22] += [_on_axis(-1500), _on_axis(1500), _on_axis(-2200), _on_axis(900, 200)]
    (runway,) = D.theatre_file("Caucasus", sources)["airfields"][0]["runways"]
    assert runway["length"] == 3000


def test_an_element_off_its_runway_s_centre_is_moved_between_the_two_spawn_points_of_its_axis() -> None:
    """Abu Dhabi (Persian Gulf, 2026-12-14): elements 2 and 3 lie on the second runway's axis, 368 m and
    1 515 m from its centre. Both become that runway, drawn once."""
    sources = _sources(
        [
            _runway(),
            _runway(
                index="2",
                **{"position.x": str(_CENTRE[0] + 1000 * _DIR[0]), "position.z": str(_CENTRE[1] + 1000 * _DIR[1])},
            ),
        ]
    )
    sources.parking["Caucasus"][22] += [_on_axis(-1700), _on_axis(1300)]
    (runway,) = D.theatre_file("Caucasus", sources)["airfields"][0]["runways"]
    assert runway["length"] == 3000
    middle = [sum(end[k] for end in runway["ends"]) / 2 for k in ("lat", "lon")]
    centre = D._ll("Caucasus", _CENTRE[0] - 200 * _DIR[0], _CENTRE[1] - 200 * _DIR[1])
    assert middle == pytest.approx(centre, abs=1e-5)


def test_without_spawn_points_at_both_ends_the_captured_length_stays() -> None:
    sources = _sources([_runway()])
    sources.parking["Caucasus"][22].append(_on_axis(-1500))
    (runway,) = D.theatre_file("Caucasus", sources)["airfields"][0]["runways"]
    assert runway["length"] == 2400


def _laid(index: str, heading: float, name: str, offset: float) -> dict[str, str]:
    """A runway element on ``heading``, its centre ``offset`` metres north of Batumi's runway centre."""
    return _runway(
        index=index, Name=name, course=str(-math.radians(heading)), **{"position.x": str(_CENTRE[0] + offset)}
    )


def test_runway_k_takes_its_name_from_element_2k_minus_1() -> None:
    """Ramat David as DCS lists it (Syria, 2026-12-14): names 33, 15, 11 on runways laid on 327°, 110° and
    89°. Runway 2 is named by element 3; runway 3 has no name of its own and takes the course's."""
    elements = [_laid("1", 326.6, "33", 0), _laid("2", 110.3, "15", 3000), _laid("3", 88.7, "11", 6000)]
    numbers = ["/".join(end["number"] for end in r["ends"]) for r in _batumi(elements)["runways"]]
    assert numbers[:2] == ["15/33", "11/29"]
    assert numbers[2] != "11/29"


def test_a_parallel_runway_without_a_name_takes_its_neighbour_s() -> None:
    """Frankfurt (GermanyCW): two parallel runways, one name given for each end of the first."""
    elements = [_laid("1", 259.2, "25", 0), _laid("2", 259.2, "7", 800)]
    numbers = ["/".join(end["number"] for end in r["ends"]) for r in _batumi(elements)["runways"]]
    assert numbers == ["07/25", "07/25"]


def test_a_runway_element_listed_twice_is_drawn_once() -> None:
    assert len(_batumi([_runway(), _runway(index="2")])["runways"]) == 1


def test_an_element_without_a_position_is_skipped() -> None:
    assert _batumi([{"index": "1", "Name": "13"}])["runways"] == []


def test_an_airfield_without_frequencies_or_ils_has_neither_key() -> None:
    sources = _sources()
    sources.frequencies.clear()
    sources.ils.clear()
    batumi = D.theatre_file("Caucasus", sources)["airfields"][0]
    assert not {"freqs", "tacan", "ils"} & set(batumi)


def test_write_names_each_file_after_its_theatre_and_writes_compact_json(tmp_path: Path) -> None:
    written = D.write_files(_sources(), tmp_path)
    assert written == [tmp_path / "airfields-Caucasus.json"]
    text = written[0].read_text(encoding="utf-8")
    assert "\n" not in text.strip()
    assert json.loads(text)["theatre"] == "Caucasus"


def test_write_can_be_limited_to_some_theatres(tmp_path: Path) -> None:
    assert D.write_files(_sources(), tmp_path, ["Syria"]) == []


def test_the_committed_data_give_a_file_for_every_theatre_with_airfields(tmp_path: Path) -> None:
    """The real sources, end to end: every theatre VMCT knows the airfields of, and Batumi's ILS on the map."""
    written = {p.name for p in D.write_files(D.load_sources(), tmp_path)}
    for theatre in ("Caucasus", "Syria", "PersianGulf", "MarianaIslands", "SinaiMap", "GermanyCW", "Normandy"):
        assert f"airfields-{theatre}.json" in written
    caucasus = json.loads((tmp_path / "airfields-Caucasus.json").read_text(encoding="utf-8"))
    batumi = next(a for a in caucasus["airfields"] if a["name"] == "Batumi")
    assert batumi["tacan"] == "16X"
    assert batumi["ils"][0]["freq"] == 110.3
    assert batumi["parking"]


def test_the_command_writes_the_files_of_the_theatres_asked(tmp_path: Path) -> None:
    from typer.testing import CliRunner

    from veaf_build.cli import app

    result = CliRunner().invoke(app, ["airfield-diagrams", "--output", str(tmp_path), "--theatre", "Caucasus"])
    assert result.exit_code == 0, result.output
    assert [p.name for p in tmp_path.glob("*.json")] == ["airfields-Caucasus.json"]


def test_a_spawn_point_on_the_runway_is_not_a_parking_stand() -> None:
    sources = _sources()
    sources.parking["Caucasus"][22].append({"x": -356000.0, "y": 618000.0, "t": "16"})
    assert D.theatre_file("Caucasus", sources)["airfields"][0]["parking"] == [[41.60705, 41.60932, 104]]


def _north_south(runway_heading: float, beam: float) -> dict[str, Any]:
    """Batumi's localizer with its beam on ``beam``, and a runway laid on ``runway_heading`` 1 500 m before it."""
    landing = math.radians((beam + 180) % 360)
    centre = (_ILS["localizer"][0] - 1500 * math.cos(landing), _ILS["localizer"][1] - 1500 * math.sin(landing))
    element = _runway(
        course=str(-math.radians(runway_heading)), **{"position.x": str(centre[0]), "position.z": str(centre[1])}
    )
    sources = _sources([element])
    sources.ils["Caucasus"][22][0]["direction"] = beam
    return D.theatre_file("Caucasus", sources)["airfields"][0]


@pytest.mark.parametrize(("runway_heading", "beam"), [(179.8, 0.3), (0.2, -0.4), (359.7, 179.9)])
def test_an_ils_finds_a_north_south_runway_whichever_side_of_north_the_two_headings_fall(
    runway_heading: float, beam: float
) -> None:
    (ils,) = _north_south(runway_heading, beam)["ils"]
    assert "runway" in ils


def test_a_north_south_runway_listed_on_either_side_of_north_is_drawn_once() -> None:
    twice = [_runway(course=str(-math.radians(179.9))), _runway(index="2", course=str(-math.radians(0.1)))]
    assert len(_batumi(twice)["runways"]) == 1


def test_a_localizer_without_a_course_is_left_out() -> None:
    sources = _sources()
    sources.ils["Caucasus"][22][0]["direction"] = None
    assert "ils" not in D.theatre_file("Caucasus", sources)["airfields"][0]
