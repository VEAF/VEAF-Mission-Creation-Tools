"""Kola captured again on DCS 2.9.32 (FEAT-KOLA-2-9-32-CAPTURE).

Reaper captured Kola with `veaf-tools dcs capture-map --parking` after DCS 2.9.32.30490 added Honningsvåg,
Hasvik and Vardø to it. Before, the airdrome table missed the three, and Kola shipped no parking data.
"""

import json

import pytest
from veaf_libs.bundled_data import read_bundled_text
from veaf_libs.dcs_airdromes import airdrome_id_for_name
from veaf_libs.dcs_parking import aircraft_stands_for_airbase, has_theatre


def test_kola_ships_its_parking_data() -> None:
    capture = json.loads(read_bundled_text("veaf_libs", "data", "parking", "Kola.json"))
    assert has_theatre("Kola")
    assert capture["theatre"] == "Kola"
    assert len(capture["by_airbase"]) == 40
    assert sum(len(s) for s in capture["by_airbase"].values()) == 1249


@pytest.mark.parametrize(("name", "airdrome_id"), [("Honningsvag", 38), ("Hasvik", 39), ("Vardo", 40)])
def test_an_airfield_dcs_2_9_32_added_to_kola_resolves(name: str, airdrome_id: int) -> None:
    assert airdrome_id_for_name("Kola", name) == airdrome_id


def test_a_main_kola_airfield_has_aircraft_stands() -> None:
    airdrome_id = airdrome_id_for_name("Kola", "Honningsvag")
    assert airdrome_id is not None
    assert aircraft_stands_for_airbase("Kola", airdrome_id)
