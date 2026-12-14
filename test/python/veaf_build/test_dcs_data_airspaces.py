"""Tests for the airspace files of the SITAC and LotATC (FEAT-SITAC-AIRSPACES tickets 01, 02 and 04).

The openAIP API is stubbed at the HTTP level: a local server answers what the real one would, so the client's
paging, headers, errors and retries run for real.
"""

from __future__ import annotations

import json
import re
import threading
from collections.abc import Iterator
from http.server import BaseHTTPRequestHandler, HTTPServer
from pathlib import Path
from typing import Any
from urllib.parse import parse_qs, urlparse

import pytest
import yaml

from veaf_build.dcs_data import airspaces as A

KEY = "test-key-0123456789abcdef-SECRET"
BOX: A.Box = (40.0, 40.0, 42.0, 44.0)  # min_lat, min_lon, max_lat, max_lon


def _item(_id: str, kind: int, ring: list[tuple[float, float]], name: str = "ZONE", **extra: Any) -> dict[str, Any]:
    """An openAIP item; ``ring`` as (lat, lon), written as GeoJSON (lon, lat) and closed."""
    coords = [[lon, lat] for lat, lon in ring] + [[ring[0][1], ring[0][0]]]
    item = {
        "_id": _id,
        "name": name,
        "type": kind,
        "icaoClass": 3,
        "country": "GE",
        "geometry": {"type": "Polygon", "coordinates": [coords]},
        "lowerLimit": {"value": 0, "unit": 1, "referenceDatum": 0},
        "upperLimit": {"value": 95, "unit": 6, "referenceDatum": 2},
        "frequencies": [{"value": "118.100", "unit": 2, "name": "TOWER"}],
    }
    item.update(extra)
    return item


INSIDE = [(41.0, 41.0), (41.0, 42.0), (41.5, 42.0), (41.5, 41.0)]
OUTSIDE = [(45.0, 41.0), (45.0, 42.0), (46.0, 42.0)]
CROSSING = [(41.0, 43.0), (41.0, 45.0), (41.5, 45.0), (41.5, 43.0)]  # its eastern half beyond max_lon 44


class _Api:
    """What the stub server answers, and what it saw."""

    def __init__(self) -> None:
        self.pages: dict[str, list[list[dict[str, Any]]]] = {}
        self.status: list[int] = []  # statuses to answer first, one per request, before the pages
        self.requests: list[dict[str, Any]] = []


@pytest.fixture
def api() -> Iterator[tuple[_Api, str]]:
    state = _Api()

    class Handler(BaseHTTPRequestHandler):
        def do_GET(self) -> None:  # noqa: N802 - the http.server name
            query = {k: v[0] for k, v in parse_qs(urlparse(self.path).query).items()}
            state.requests.append({"query": query, "key": self.headers.get("x-openaip-api-key")})
            if state.status:
                code = state.status.pop(0)
                self.send_response(code)
                if code == 429:
                    self.send_header("Retry-After", "2")
                self.end_headers()
                return
            pages = state.pages.get(query["country"], [[]])
            page = int(query.get("page", "1"))
            body: dict[str, Any] = {
                "page": page,
                "limit": int(query.get("limit", "1000")),
                "totalCount": sum(len(p) for p in pages),
                "totalPages": len(pages),
                "items": pages[page - 1],
            }
            if page < len(pages):
                body["nextPage"] = page + 1
            payload = json.dumps(body).encode()
            self.send_response(200)
            self.send_header("Content-Type", "application/json")
            self.end_headers()
            self.wfile.write(payload)

        def log_message(self, *args: Any) -> None:
            return

    server = HTTPServer(("127.0.0.1", 0), Handler)
    thread = threading.Thread(target=server.serve_forever, daemon=True)
    thread.start()
    yield state, f"http://127.0.0.1:{server.server_port}/api/airspaces"
    server.shutdown()


def _client(url: str, sleeps: list[float] | None = None) -> A.OpenAipClient:
    waits = sleeps if sleeps is not None else []
    return A.OpenAipClient(KEY, url=url, pause=0.5, sleep=waits.append)


# -------------------------------------------------------------------------------------------------- the client


def test_the_client_pages_through_every_page_with_the_key_header_and_pauses_between(api: tuple[_Api, str]) -> None:
    state, url = api
    state.pages["GE"] = [[_item("a", 4, INSIDE)], [_item("b", 7, INSIDE)], [_item("c", 1, INSIDE)]]
    sleeps: list[float] = []
    items = _client(url, sleeps).fetch_country("GE")
    assert [i["_id"] for i in items] == ["a", "b", "c"]
    assert [r["query"]["page"] for r in state.requests] == ["1", "2", "3"]
    assert {r["key"] for r in state.requests} == {KEY}
    assert all(r["query"]["country"] == "GE" and r["query"]["limit"] == "1000" for r in state.requests)
    assert sleeps == [0.5, 0.5]


def test_a_refused_key_stops_with_an_error_that_does_not_carry_the_key(api: tuple[_Api, str]) -> None:
    state, url = api
    state.status = [401]
    with pytest.raises(A.AirspacesError, match="HTTP 401") as error:
        _client(url).fetch_country("GE")
    assert KEY not in str(error.value)


def test_a_429_waits_what_the_server_asks_then_retries(api: tuple[_Api, str]) -> None:
    state, url = api
    state.status = [429]
    state.pages["GE"] = [[_item("a", 4, INSIDE)]]
    sleeps: list[float] = []
    assert len(_client(url, sleeps).fetch_country("GE")) == 1
    assert sleeps == [2.0]
    assert len(state.requests) == 2


def test_a_429_that_never_ends_gives_up(api: tuple[_Api, str]) -> None:
    state, url = api
    state.status = [429] * 3
    client = A.OpenAipClient(KEY, url=url, retries=2, sleep=lambda _: None)
    with pytest.raises(A.AirspacesError, match="HTTP 429"):
        client.fetch_country("GE")


def test_another_http_error_stops(api: tuple[_Api, str]) -> None:
    state, url = api
    state.status = [500]
    with pytest.raises(A.AirspacesError, match="HTTP 500"):
        _client(url).fetch_country("GE")


def test_the_cache_answers_without_a_client_and_a_refresh_fetches_again(tmp_path: Path, api: tuple[_Api, str]) -> None:
    state, url = api
    state.pages["GE"] = [[_item("a", 4, INSIDE)]]
    with pytest.raises(A.AirspacesError, match="not cached"):
        A.fetch_cached(None, "GE", tmp_path)
    import datetime as dt

    items, fetched = A.fetch_cached(_client(url), "GE", tmp_path, today=dt.date(2026, 12, 14))
    assert (len(items), fetched) == (1, "2026-12-14")
    assert A.fetch_cached(None, "GE", tmp_path) == (items, "2026-12-14")
    A.fetch_cached(_client(url), "GE", tmp_path, refresh=True)
    assert len(state.requests) == 2


# ------------------------------------------------------------------------------------------------------ the key


def test_the_key_comes_from_the_option_then_the_variable_then_the_file(tmp_path: Path) -> None:
    key_file = tmp_path / ".openaip-key"
    key_file.write_text(" from-file \n", encoding="utf-8")
    assert A.read_api_key(" opt ", {A.KEY_VARIABLE: "env"}, key_file) == "opt"
    assert A.read_api_key(None, {A.KEY_VARIABLE: "env"}, key_file) == "env"
    assert A.read_api_key(None, {}, key_file) == "from-file"
    with pytest.raises(A.AirspacesError, match="no openAIP key"):
        A.read_api_key(None, {}, tmp_path / "absent")


# ---------------------------------------------------------------------------------------- types and clipping


def test_only_the_types_a_controller_uses_are_kept() -> None:
    kept = {k: A.convert(_item(str(k), k, INSIDE), BOX) is not None for k in range(37)}
    assert {k for k, v in kept.items() if v} == {1, 2, 3, 4, 7, 8, 9, 13, 14, 26, 36}
    assert not kept[10] and not kept[11] and not kept[15]  # FIR, UIR, airway


def test_a_zone_inside_is_written_with_its_limits_class_frequencies_and_source() -> None:
    record = A.convert(_item("a", 4, INSIDE, name=" KUTAISI CTR "), BOX)
    assert record is not None
    assert record["name"] == "KUTAISI CTR"
    assert (record["type"], record["class"], record["country"], record["source"]) == ("CTR", "D", "GE", "openaip")
    assert record["floor"] == {"value": 0, "unit": "ft", "ref": "GND"}
    assert record["ceiling"] == {"value": 95, "unit": "FL", "ref": "STD"}
    assert record["frequencies"] == [{"mhz": "118.100", "name": "TOWER"}]
    assert record["polygon"] == [[41.0, 41.0], [41.0, 42.0], [41.5, 42.0], [41.5, 41.0]]


def test_a_zone_outside_the_theatre_is_dropped() -> None:
    assert A.convert(_item("a", 4, OUTSIDE), BOX) is None


def test_a_zone_crossing_the_edge_is_cut_along_it() -> None:
    record = A.convert(_item("a", 7, CROSSING), BOX)
    assert record is not None
    assert max(lon for _, lon in record["polygon"]) == 44.0
    assert sorted(record["polygon"]) == sorted([[41.0, 43.0], [41.0, 44.0], [41.5, 44.0], [41.5, 43.0]])


def test_a_zone_wrapping_the_theatre_becomes_the_theatre_box() -> None:
    wrap = [(30.0, 30.0), (30.0, 50.0), (50.0, 50.0), (50.0, 30.0)]
    record = A.convert(_item("a", 26, wrap), BOX)
    assert record is not None
    assert sorted(record["polygon"]) == sorted([[40.0, 40.0], [40.0, 44.0], [42.0, 44.0], [42.0, 40.0]])


def test_a_sliver_along_the_edge_is_dropped() -> None:
    sliver = [(41.0, 43.99999), (41.0, 45.0), (41.00001, 45.0)]
    assert A.convert(_item("a", 4, sliver), BOX) is None


def test_unclassified_and_missing_class_write_no_class() -> None:
    assert A.convert(_item("a", 1, INSIDE, icaoClass=8), BOX)["class"] is None  # type: ignore[index]
    assert A.convert(_item("a", 1, INSIDE, icaoClass=None), BOX)["class"] is None  # type: ignore[index]


def test_an_airspace_filed_under_two_countries_is_written_once() -> None:
    theatre = A.Theatre("Caucasus", ["GE", "RU"], "(?i)caucasus", BOX)
    raw = {"GE": [_item("same", 4, INSIDE)], "RU": [_item("same", 4, INSIDE), _item("b", 7, INSIDE)]}
    data = A.theatre_file(theatre, raw, ["2026-12-14", "2026-12-13"])
    assert len(data["airspaces"]) == 2
    assert data["sources"]["openaip"]["date"] == "2026-12-13"
    assert data["sources"]["openaip"]["attribution"] == "Espaces aériens : openAIP (CC BY-NC 4.0)"


# -------------------------------------------------------------------------------------------- hand-drawn zones


def test_an_aip_coordinate_reads_as_printed() -> None:
    assert A.parse_dms("362700.78295N") == pytest.approx(36.450217, abs=1e-6)
    assert A.parse_dms("0370200.39441E") == pytest.approx(37.033443, abs=1e-6)
    assert A.parse_dms("360400N") == pytest.approx(36.066667, abs=1e-6)
    assert A.parse_dms("0573000W") == pytest.approx(-57.5)
    with pytest.raises(A.AirspacesError):
        A.parse_dms("36.45N")


def test_a_circle_keeps_its_radius() -> None:
    ring = A.circle(35.48, 35.94, 15)
    assert len(ring) == 48
    assert all(A.distance_nm((35.48, 35.94), p) == pytest.approx(15, abs=0.01) for p in ring)


def _hand(tmp_path: Path, zones: list[dict[str, Any]]) -> Path:
    path = tmp_path / "hand.yaml"
    sources = {"aip": {"name": "AIP", "date": "2026-10-28", "attribution": "CTR : AIP"}}
    path.write_text(yaml.safe_dump({"sources": sources, "zones": zones}), encoding="utf-8")
    return path


_ZONE = {
    "theatre": "Syria",
    "airfield": "Aleppo",
    "name": "ALEPPO CTR",
    "type": "CTR",
    "class": "B",
    "floor": {"value": 0, "unit": "ft", "ref": "GND"},
    "ceiling": {"value": 0, "unit": "ft", "ref": "UNL"},
    "source": "aip",
    "reference": "ENR 2.1-2",
    "circle_dms": {"lat": "361100N", "lon": "0370800E", "radius_nm": 5},
}


def test_a_hand_zone_without_a_known_source_is_refused(tmp_path: Path) -> None:
    with pytest.raises(A.AirspacesError, match="unknown source"):
        A.load_hand_zones(_hand(tmp_path, [{**_ZONE, "source": "forum"}]))
    without = {k: v for k, v in _ZONE.items() if k != "reference"}
    with pytest.raises(A.AirspacesError, match="misses"):
        A.load_hand_zones(_hand(tmp_path, [without]))
    shapeless = {k: v for k, v in _ZONE.items() if k != "circle_dms"}
    with pytest.raises(A.AirspacesError, match="neither"):
        A.load_hand_zones(_hand(tmp_path, [shapeless]))


def test_the_committed_hand_zones_each_name_a_source_with_its_date_and_licence() -> None:
    sources, zones = A.load_hand_zones()
    assert zones, "the Syrian zones of ticket 02"
    for zone in zones:
        source = sources[zone["source"]]
        assert source["date"] and source["licence"] and source["url"] and source["attribution"]
        assert zone["reference"]


def test_the_committed_hand_zones_sit_on_their_dcs_airfield() -> None:
    _, zones = A.load_hand_zones()
    positions = yaml.safe_load((A.BOUNDS_FILE.parent / "airdrome-positions.yaml").read_text(encoding="utf-8"))
    offsets = A.hand_zone_offsets(zones, positions["theatres"])
    assert len(offsets) == len(zones)
    assert all(offset is not None and offset < 10 for _, _, offset in offsets), offsets


def test_merging_replaces_the_hand_zones_and_keeps_openaip(tmp_path: Path) -> None:
    sources, zones = A.load_hand_zones(_hand(tmp_path, [_ZONE, {**_ZONE, "theatre": "Caucasus", "name": "X"}]))
    openaip = A.convert(_item("a", 4, INSIDE), BOX)
    stale = {**_ZONE, "source": "old", "polygon": [[0, 0], [0, 1], [1, 1]]}
    data = {"theatre": "Syria", "sources": {"openaip": {}, "old": {}}, "airspaces": [openaip, stale]}
    merged = A.merge_hand_zones(data, sources, zones)
    assert [a["name"] for a in merged["airspaces"]] == ["ZONE", "ALEPPO CTR"]
    assert set(merged["sources"]) == {"openaip", "aip"}
    assert "theatre" not in merged["airspaces"][1] and "airfield" not in merged["airspaces"][1]
    again = A.merge_hand_zones(merged, sources, zones)
    assert again == merged


def test_a_zone_off_its_airfield_is_measured() -> None:
    zone = {"theatre": "Syria", "airfield": "Aleppo", "name": "Z", "polygon": [[36.0, 37.0], [36.0, 37.2]]}
    positions = {"Syria": [{"name": "Aleppo", "lat": 36.0, "lon": 37.1}]}
    [(name, airfield, offset)] = A.hand_zone_offsets([zone], positions)
    assert (name, airfield) == ("Z", "Aleppo") and offset == pytest.approx(0, abs=0.01)
    [(_, _, missing)] = A.hand_zone_offsets([{**zone, "airfield": "Nowhere"}], positions)
    assert missing is None
    assert A.hand_zone_offsets([{**zone, "airfield": None}], positions) == []


# ------------------------------------------------------------------------------------------- the files on disk


def _theatres() -> dict[str, A.Theatre]:
    return {"Caucasus": A.Theatre("Caucasus", ["GE"], "(?i)caucasus", BOX)}


def test_the_written_files_never_carry_the_key(tmp_path: Path, api: tuple[_Api, str]) -> None:
    state, url = api
    state.pages["GE"] = [[_item("a", 4, INSIDE), _item("b", 10, INSIDE), _item("c", 7, OUTSIDE)]]
    out, cache, lotatc = tmp_path / "out", tmp_path / "cache", tmp_path / "lotatc"
    hand = _hand(tmp_path, [])
    written = A.build_files([], out, cache, client=_client(url), theatres=_theatres(), hand_file=hand)
    written += A.write_lotatc_files([], lotatc, out, theatres=_theatres())
    written += A.merge_files([], out, theatres=_theatres(), hand_file=hand)
    files = [p for p in tmp_path.rglob("*") if p.is_file()]
    assert len(files) >= 3
    assert all(KEY not in p.read_text(encoding="utf-8") for p in files)
    assert A.count_by_type(written[0]) == {"CTR": 1}


def test_a_build_with_everything_cached_needs_no_key(tmp_path: Path, monkeypatch: pytest.MonkeyPatch) -> None:
    cache = tmp_path / "cache"
    cache.mkdir()
    (cache / "GE.json").write_text(json.dumps({"fetched": "2026-12-14", "items": [_item("a", 4, INSIDE)]}))
    monkeypatch.delenv(A.KEY_VARIABLE, raising=False)
    monkeypatch.setattr(A, "DEFAULT_KEY_FILE", tmp_path / "absent")
    [path] = A.build_files([], tmp_path / "out", cache, theatres=_theatres(), hand_file=_hand(tmp_path, []))
    assert json.loads(path.read_text(encoding="utf-8"))["airspaces"][0]["type"] == "CTR"


def test_an_unknown_theatre_is_refused() -> None:
    with pytest.raises(A.AirspacesError, match="unknown theatre"):
        A.merge_files(["Atlantis"], theatres=_theatres())


def test_the_theatre_table_gives_every_theatre_a_box_and_leaves_out_the_period_theatres() -> None:
    theatres = A.load_theatres()
    assert set(theatres) == {
        "Caucasus", "Syria", "SinaiMap", "PersianGulf", "Afghanistan", "Nevada", "Kola", "Falklands", "MarianaIslands"
    }  # fmt: skip
    for theatre in theatres.values():
        assert theatre.countries and re.compile(theatre.lotatc_mission)
        min_lat, min_lon, max_lat, max_lon = theatre.box
        assert min_lat < max_lat and min_lon < max_lon


def test_a_theatre_without_a_box_is_refused(tmp_path: Path) -> None:
    table = tmp_path / "t.yaml"
    table.write_text("theatres:\n  Atlantis: {countries: [XX], lotatc_mission: x}\n", encoding="utf-8")
    with pytest.raises(A.AirspacesError, match="no box"):
        A.load_theatres(table)


# ----------------------------------------------------------------------------------------------------- LotATC


def test_the_limits_read_as_a_controller_reads_them() -> None:
    assert A.format_limit({"value": 0, "unit": "ft", "ref": "GND"}) == "GND"
    assert A.format_limit({"value": 95, "unit": "FL", "ref": "STD"}) == "FL95"
    assert A.format_limit({"value": 5000, "unit": "ft", "ref": "MSL"}) == "5000 ft MSL"
    assert A.format_limit({"value": 1500, "unit": "ft", "ref": "GND"}) == "1500 ft AGL"
    assert A.format_limit({"value": 0, "unit": "ft", "ref": "UNL"}) == "UNL"
    assert A.format_limit(None) == "?"


def test_the_lotatc_file_follows_the_draw_json_format() -> None:
    theatre = A.Theatre("Caucasus", ["GE"], "(?i)caucasus", BOX)
    data = A.theatre_file(theatre, {"GE": [_item("a", 4, INSIDE, name="KUTAISI CTR"), _item("b", 1, INSIDE)]}, ["d"])
    data["airspaces"][1]["ceiling"] = {"value": 0, "unit": "ft", "ref": "UNL"}
    data["airspaces"][1]["floor"] = {"value": 1000, "unit": "ft", "ref": "GND"}
    lotatc = A.lotatc_file(data, theatre.lotatc_mission)
    # the top level of the annex: drawings, enable (a string), format, and the mission filter
    assert (lotatc["enable"], lotatc["format"], lotatc["mission"]) == ("true", 3, "(?i)caucasus")
    assert "openAIP (CC BY-NC 4.0)" in lotatc["author"]
    ctr = next(d for d in lotatc["drawings"] if d["name"] == "KUTAISI CTR")
    assert ctr["type"] == "polygon" and len(ctr["points"]) >= 3
    assert set(ctr["points"][0]) == {"latitude", "longitude"}
    assert re.fullmatch(r"\{[0-9a-f-]{36}\}", ctr["id"])
    assert re.fullmatch(r"#[0-9a-f]{8}", ctr["color"]) and re.fullmatch(r"#[0-9a-f]{8}", ctr["colorBg"])
    assert ctr["visible"] is True and ctr["shared"] is False
    assert (ctr["floorAltitude"], ctr["ceilAltitude"]) == (0, round(9500 * 0.3048))
    assert "CTR D GND - FL95" in ctr["text"] and "openAIP" in ctr["description"]
    restricted = next(d for d in lotatc["drawings"] if d["name"] == "ZONE")
    assert "floorAltitude" not in restricted and "ceilAltitude" not in restricted  # AGL and unlimited
    assert all(d["type"] != "layer" for d in lotatc["drawings"])  # LotATC 2 drops nested groups
    assert re.search(lotatc["mission"], "VEAF_OpenTraining_Caucasus_ICAO_UGTB_20261214")
    assert not re.search(lotatc["mission"], "VEAF_OpenTraining_Syria_ICAO_LTAG_20261214")


def test_the_metres_of_a_limit_in_metres() -> None:
    theatre = A.Theatre("Caucasus", ["GE"], "x", BOX)
    item = _item("a", 4, INSIDE, upperLimit={"value": 1500, "unit": 0, "referenceDatum": 1})
    lotatc = A.lotatc_file(A.theatre_file(theatre, {"GE": [item]}, ["d"]), "x")
    assert lotatc["drawings"][0]["ceilAltitude"] == 1500


def test_the_written_json_is_one_airspace_per_line_and_reads_back(tmp_path: Path) -> None:
    data = {"theatre": "T", "sources": {}, "airspaces": [{"name": "A"}, {"name": "B"}]}
    path = A.write_json(data, tmp_path / "x.json")
    assert json.loads(path.read_text(encoding="utf-8")) == data
    assert len(path.read_text(encoding="utf-8").splitlines()) == 4
    empty = A.write_json({"theatre": "T", "airspaces": []}, tmp_path / "e.json")
    assert json.loads(empty.read_text(encoding="utf-8")) == {"theatre": "T", "airspaces": []}


def test_the_committed_theatre_files_are_those_of_the_table_and_hold_the_syrian_zones() -> None:
    files = {p.name for p in A.DEFAULT_OUTPUT_DIR.glob("airspaces-*.json")}
    assert files == {f"airspaces-{name}.json" for name in A.load_theatres()}
    syria = json.loads((A.DEFAULT_OUTPUT_DIR / "airspaces-Syria.json").read_text(encoding="utf-8"))
    hand = [a for a in syria["airspaces"] if a["source"] != "openaip"]
    assert {"ALEPPO CTR", "LATAKIA CTR"} <= {a["name"] for a in hand}
    assert all(a["source"] in syria["sources"] for a in syria["airspaces"])


def test_norway_unquoted_is_caught(tmp_path: Path) -> None:
    table = tmp_path / "t.yaml"
    table.write_text("theatres:\n  Kola: {countries: [NO, FI], lotatc_mission: kola}\n", encoding="utf-8")
    with pytest.raises(A.AirspacesError, match="not ISO country codes"):
        A.load_theatres(table)


def test_a_dense_outline_is_simplified_and_keeps_its_shape() -> None:
    # a square of side 1 degree drawn with 400 points, its edges dead straight
    side = [i / 100 for i in range(100)]
    ring = (
        [(41.0, 41.0 + t) for t in side]
        + [(41.0 + t, 42.0) for t in side]
        + [(42.0, 42.0 - t) for t in side]
        + [(42.0 - t, 41.0) for t in side]
    )
    simplified = A.simplify(ring)
    assert sorted(simplified) == sorted([(41.0, 41.0), (41.0, 42.0), (42.0, 42.0), (42.0, 41.0)])
    bumped = ring[:50] + [(40.9, 41.5)] + ring[51:]  # a corner 0.1 degree out stays
    assert (40.9, 41.5) in A.simplify(bumped)
    assert A.simplify(ring[:4]) == ring[:4]


# ------------------------------------------------------------------------------------------------- the commands


def test_the_lotatc_command_writes_every_theatre(tmp_path: Path) -> None:
    from typer.testing import CliRunner

    from veaf_build.cli import app

    result = CliRunner().invoke(app, ["airspaces-lotatc", "--output", str(tmp_path), "--theatre", "Syria"])
    assert result.exit_code == 0, result.output
    data = json.loads((tmp_path / "VEAF-Airspaces-Syria.json").read_text(encoding="utf-8"))
    assert re.search(data["mission"], "Campagne_Oronte") and re.search(data["mission"], "VEAF_Foothold_Syria_ICAO_LCRA")
    assert any(d["name"] == "ALEPPO CTR" for d in data["drawings"])


def test_the_merge_command_reports_each_hand_zone_offset(tmp_path: Path) -> None:
    import shutil

    from typer.testing import CliRunner

    from veaf_build.cli import app

    shutil.copy(A.DEFAULT_OUTPUT_DIR / "airspaces-Syria.json", tmp_path)
    result = CliRunner().invoke(app, ["airspaces", "--merge", "--theatre", "Syria", "--output", str(tmp_path)])
    assert result.exit_code == 0, result.output
    assert "ALEPPO CTR" in result.output and "NM" in result.output
    assert (tmp_path / "airspaces-Syria.json").read_bytes() == (
        A.DEFAULT_OUTPUT_DIR / "airspaces-Syria.json"
    ).read_bytes()


def test_the_command_reports_an_error_without_a_traceback(tmp_path: Path) -> None:
    from typer.testing import CliRunner

    from veaf_build.cli import app

    result = CliRunner().invoke(app, ["airspaces", "--merge", "--theatre", "Atlantis", "--output", str(tmp_path)])
    assert result.exit_code == 1
    assert "unknown theatre" in result.output
