"""Tests for `add_air_group` — a flight on the ramp, parking resolved from the capture.

Uses Kobuleti (Caucasus airdrome id 24), which the bundled parking data covers, so the resolution path
runs against real captured stands rather than a mock.
"""

import zipfile
from pathlib import Path

import pytest
from mission_tools.miz_tools import read_miz
from veaf_mission_mcp.add_air_group import add_air_group


def _caucasus_miz(tmp_path: Path, extra_group_lua: str = "") -> Path:
    """A minimal Caucasus `.miz`, optionally carrying an extra pre-placed group."""
    blue_country = '["country"] = { ' + extra_group_lua + " }"
    lua = (
        'mission = { ["theatre"] = "Caucasus", '
        '["coalition"] = { ["blue"] = { ' + blue_country + ' }, ["red"] = { ["country"] = { } } }, '
        '["coalitions"] = { ["blue"] = { }, ["red"] = { } } }'
    ).encode()
    path = tmp_path / "m.miz"
    with zipfile.ZipFile(path, "w") as zf:
        zf.writestr("mission", lua)
        zf.writestr("options", b"options = {\n}\n")
        zf.writestr("warehouses", b"warehouses = {\n}\n")
        zf.writestr("theatre", b"Caucasus")
        zf.writestr("l10n/DEFAULT/dictionary", b"dictionary = {\n}\n")
        zf.writestr("l10n/DEFAULT/mapResource", b"mapResource = {\n}\n")
    return path


def _slot_group(mission_content: dict, name: str) -> dict:
    for coalition in mission_content["coalition"].values():
        countries = coalition.get("country")
        for country in countries.values() if isinstance(countries, dict) else (countries or []):
            planes = (country.get("plane") or {}).get("group")
            for group in planes.values() if isinstance(planes, dict) else (planes or []):
                if group.get("name") == name:
                    return group
    raise AssertionError(f"group {name!r} not found")


def _units(group: dict) -> list:
    u = group["units"]
    return list(u.values()) if isinstance(u, dict) else u


class TestParkingStart:
    def test_a_two_ship_takes_two_stands(self, tmp_path: Path) -> None:
        miz = _caucasus_miz(tmp_path)
        result = add_air_group(
            miz,
            coalition="blue",
            country_id=2,
            country_name="USA",
            name="Viper",
            unit_type="F-16C_50",
            count=2,
            start="parking-cold",
            airfield="Kobuleti",
        )
        assert result["airdrome_id"] == 24
        assert len(result["stands"]) == 2 and len(set(result["stands"])) == 2  # two distinct stands

        group = _slot_group(read_miz(miz).mission_content, "Viper")
        units = _units(group)
        assert len(units) == 2
        for unit in units:
            assert unit["parking"] == unit["parking_id"]  # parking_id = parking (measured 2026-08-15)
            assert unit["skill"] == "High"  # a ramp flight is AI by default
        wp = (
            group["route"]["points"]
            if isinstance(group["route"]["points"], list)
            else list(group["route"]["points"].values())
        )[0]
        assert (wp["type"], wp["action"]) == ("TakeOffParking", "From Parking Area")
        assert wp["airdromeId"] == 24 and wp["ETA_locked"] is True

    def test_hot_start_writes_the_hot_pair(self, tmp_path: Path) -> None:
        miz = _caucasus_miz(tmp_path)
        add_air_group(
            miz,
            coalition="blue",
            country_id=2,
            country_name="USA",
            name="Viper",
            unit_type="F-16C_50",
            start="parking-hot",
            airfield="Kobuleti",
        )
        group = _slot_group(read_miz(miz).mission_content, "Viper")
        wp = (
            group["route"]["points"]
            if isinstance(group["route"]["points"], list)
            else list(group["route"]["points"].values())
        )[0]
        assert (wp["type"], wp["action"]) == ("TakeOffParkingHot", "From Parking Area Hot")

    def test_units_sit_on_aircraft_stands_only(self, tmp_path: Path) -> None:
        # Only AIRCRAFT_STAND_TYPES (68/72/104) are offered; a unit never lands on a runway threshold
        # (16), a helipad (40) or a small-fighter spot (100).
        from veaf_libs.dcs_parking import AIRCRAFT_STAND_TYPES, stands_for_airbase

        by_number = {s.parking: s for s in stands_for_airbase("Caucasus", 24)}
        miz = _caucasus_miz(tmp_path)
        result = add_air_group(
            miz,
            coalition="blue",
            country_id=2,
            country_name="USA",
            name="Viper",
            unit_type="F-16C_50",
            count=3,
            start="parking-cold",
            airfield="Kobuleti",
        )
        for spot in result["stands"]:
            assert by_number[spot].term_type in AIRCRAFT_STAND_TYPES


class TestRefusals:
    def test_an_unknown_airfield_is_refused(self, tmp_path: Path) -> None:
        miz = _caucasus_miz(tmp_path)
        with pytest.raises(ValueError, match="unknown airfield"):
            add_air_group(
                miz,
                coalition="blue",
                country_id=2,
                country_name="USA",
                name="V",
                unit_type="F-16C_50",
                start="parking-cold",
                airfield="Nowhere",
            )

    def test_a_parking_start_without_an_airfield_is_refused(self, tmp_path: Path) -> None:
        miz = _caucasus_miz(tmp_path)
        with pytest.raises(ValueError, match="airfield"):
            add_air_group(
                miz,
                coalition="blue",
                country_id=2,
                country_name="USA",
                name="V",
                unit_type="F-16C_50",
                start="parking-cold",
            )

    def test_an_occupied_stand_is_refused_naming_the_holder(self, tmp_path: Path) -> None:
        # Pre-place a group on Kobuleti stand "43", then request that exact stand.
        pre = (
            '[1] = { ["name"] = "USA", ["plane"] = { ["group"] = { [1] = { ["name"] = "Sitting Duck", '
            '["units"] = { [1] = { ["name"] = "sd1", ["parking"] = "43" } }, '
            '["route"] = { ["points"] = { [1] = { ["airdromeId"] = 24 } } } } } } }'
        )
        miz = _caucasus_miz(tmp_path, pre)
        with pytest.raises(ValueError, match="Sitting Duck"):
            add_air_group(
                miz,
                coalition="blue",
                country_id=2,
                country_name="USA",
                name="V",
                unit_type="F-16C_50",
                start="parking-cold",
                airfield="Kobuleti",
                parking=["43"],
            )

    def test_auto_selection_skips_an_occupied_stand(self, tmp_path: Path) -> None:
        pre = (
            '[1] = { ["name"] = "USA", ["plane"] = { ["group"] = { [1] = { ["name"] = "Parked", '
            '["units"] = { [1] = { ["name"] = "p1", ["parking"] = "1" } }, '
            '["route"] = { ["points"] = { [1] = { ["airdromeId"] = 24 } } } } } } }'
        )
        miz = _caucasus_miz(tmp_path, pre)
        result = add_air_group(
            miz,
            coalition="blue",
            country_id=2,
            country_name="USA",
            name="V",
            unit_type="F-16C_50",
            count=1,
            start="parking-cold",
            airfield="Kobuleti",
        )
        assert "1" not in result["stands"]

    def test_an_explicit_parking_list_sets_the_flight_size(self, tmp_path: Path) -> None:
        # A count that disagrees with the parking list would index past the chosen stands; the list
        # wins, so two stands means two aircraft whatever count says.
        miz = _caucasus_miz(tmp_path)
        result = add_air_group(
            miz,
            coalition="blue",
            country_id=2,
            country_name="USA",
            name="Pair",
            unit_type="F-16C_50",
            count=1,
            start="parking-cold",
            airfield="Kobuleti",
            parking=["15", "14"],
        )
        assert result["stands"] == ["15", "14"]
        assert len(_units(_slot_group(read_miz(miz).mission_content, "Pair"))) == 2

    def test_an_unknown_start_is_refused(self, tmp_path: Path) -> None:
        miz = _caucasus_miz(tmp_path)
        with pytest.raises(ValueError, match="Unknown start"):
            add_air_group(
                miz,
                coalition="blue",
                country_id=2,
                country_name="USA",
                name="V",
                unit_type="F-16C_50",
                start="carrier",
            )


class TestAirAndRunway:
    def test_an_air_start_needs_no_airfield(self, tmp_path: Path) -> None:
        miz = _caucasus_miz(tmp_path)
        add_air_group(
            miz,
            coalition="blue",
            country_id=2,
            country_name="USA",
            name="CAP",
            unit_type="F-16C_50",
            count=2,
            start="air",
            position={"x": -300000.0, "y": 600000.0},
            altitude_ft=20000,
        )
        group = _slot_group(read_miz(miz).mission_content, "CAP")
        units = _units(group)
        assert len(units) == 2
        assert units[0]["alt"] == pytest.approx(6096.0)  # 20000 ft
        assert "parking" not in units[0]
        assert group["lateActivation"] is False

    def test_a_second_flight_of_the_same_name_is_refused(self, tmp_path: Path) -> None:
        """Kolkhida test mission, 2026-10-10: a second `TEST A-10C air` was written beside the first,
        and `remove_group` then took both (FIX-MCP-SESSION-PREP-FINDINGS ticket 02)."""
        miz = _caucasus_miz(tmp_path)
        spec = {
            "coalition": "blue",
            "country_id": 2,
            "country_name": "USA",
            "name": "TEST A-10C air",
            "unit_type": "A-10C_2",
            "start": "air",
            "position": {"x": -300000.0, "y": 600000.0},
            "skill": "Client",
        }
        add_air_group(miz, **spec)
        with pytest.raises(ValueError, match="'TEST A-10C air'.*already"):
            add_air_group(miz, **spec)

    def test_late_activation_and_loadout_in_one_call(self, tmp_path: Path) -> None:
        """FIX-SCRATCH-MISSION-FINDINGS ticket 06: it used to take a second call to
        `set_group_properties`, and the pylons a third."""
        miz = _caucasus_miz(tmp_path)
        add_air_group(
            miz,
            coalition="blue",
            country_id=2,
            country_name="USA",
            name="CAP",
            unit_type="F-16C_50",
            start="air",
            position={"x": -300000.0, "y": 600000.0},
            late_activation=True,
            pylons={1: {"CLSID": "{AIM-9M}"}},
        )
        group = _slot_group(read_miz(miz).mission_content, "CAP")
        assert group["lateActivation"] is True
        pylons = _units(group)[0]["payload"]["pylons"]
        first = next(iter(pylons.values())) if isinstance(pylons, dict) else pylons[0]
        assert first["CLSID"] == "{AIM-9M}"

    def test_an_air_start_without_a_position_is_refused(self, tmp_path: Path) -> None:
        miz = _caucasus_miz(tmp_path)
        with pytest.raises(ValueError, match="position"):
            add_air_group(
                miz,
                coalition="blue",
                country_id=2,
                country_name="USA",
                name="CAP",
                unit_type="F-16C_50",
                start="air",
            )

    def test_a_runway_start_uses_the_field(self, tmp_path: Path) -> None:
        miz = _caucasus_miz(tmp_path)
        add_air_group(
            miz,
            coalition="blue",
            country_id=2,
            country_name="USA",
            name="Scramble",
            unit_type="F-16C_50",
            start="runway",
            airfield="Kobuleti",
        )
        group = _slot_group(read_miz(miz).mission_content, "Scramble")
        wp = (
            group["route"]["points"]
            if isinstance(group["route"]["points"], list)
            else list(group["route"]["points"].values())
        )[0]
        assert (wp["type"], wp["action"]) == ("TakeOff", "From Runway")
        assert wp["airdromeId"] == 24


class TestCoalitions:
    def test_the_country_lands_in_coalitions(self, tmp_path: Path) -> None:
        miz = _caucasus_miz(tmp_path)
        add_air_group(
            miz,
            coalition="blue",
            country_id=2,
            country_name="USA",
            name="Viper",
            unit_type="F-16C_50",
            start="parking-cold",
            airfield="Kobuleti",
        )
        content = read_miz(miz).mission_content
        assert content["coalitions"]["blue"] == [2]


class TestAircraftCategory:
    """A helicopter flight must land under `helicopter`, not `plane` (FIX-MCP-AIRCRAFT-CATEGORY).

    Found in game on 2026-08-16, by David opening a generated test mission in the Mission Editor:
    the two CTLD helicopter slots showed as AIRPLANE GROUP with `UH-1H` in red — unflyable. The
    action hard-coded `category="plane"`, and no assertion here looked at the category, so every
    test passed while every helicopter it produced was broken.
    """

    def _group_under(self, mission_content: dict, category: str, name: str) -> dict | None:
        for coalition in mission_content["coalition"].values():
            countries = coalition.get("country")
            for country in countries.values() if isinstance(countries, dict) else (countries or []):
                groups = (country.get(category) or {}).get("group")
                for group in groups.values() if isinstance(groups, dict) else (groups or []):
                    if group.get("name") == name:
                        return group
        return None

    def test_a_helicopter_flight_lands_under_helicopter(self, tmp_path: Path) -> None:
        miz = _caucasus_miz(tmp_path)
        result = add_air_group(
            miz,
            coalition="blue",
            country_id=2,
            country_name="USA",
            name="Dustoff",
            unit_type="UH-1H",
            count=1,
            start="parking-cold",
            airfield="Kobuleti",
            skill="Client",
        )
        assert result["category"] == "helicopter"
        content = read_miz(miz).mission_content
        assert self._group_under(content, "helicopter", "Dustoff") is not None
        assert self._group_under(content, "plane", "Dustoff") is None

    def test_a_plane_flight_still_lands_under_plane(self, tmp_path: Path) -> None:
        miz = _caucasus_miz(tmp_path)
        result = add_air_group(
            miz,
            coalition="blue",
            country_id=2,
            country_name="USA",
            name="Viper",
            unit_type="F-16C_50",
            count=1,
            start="parking-cold",
            airfield="Kobuleti",
        )
        assert result["category"] == "plane"
        assert self._group_under(read_miz(miz).mission_content, "plane", "Viper") is not None

    def test_an_unclassifiable_type_warns_instead_of_guessing_silently(self, tmp_path: Path) -> None:
        miz = _caucasus_miz(tmp_path)
        result = add_air_group(
            miz,
            coalition="blue",
            country_id=2,
            country_name="USA",
            name="Modded",
            unit_type="NoSuchModType",
            count=1,
            start="parking-cold",
            airfield="Kobuleti",
        )
        assert result["category"] == "plane"
        assert any("NoSuchModType" in w for w in result["warnings"])


class TestFuelLoad:
    """`FIX-MCP-AUTHORING-GAPS` 04 — the flight was written with `payload.fuel = 0`, i.e. no fuel.

    Measured in game on 2026-08-18: a KC-135 and its two F-15C escorts created at 20 000 ft pitched
    straight into the ground on appearing. An air start is this action's most exposed path, and the
    parking starts hid the defect because DCS fuels a parked aircraft from the airfield's stock.
    """

    def _payloads(self, miz: Path, name: str, category: str = "plane") -> list[dict]:
        content = read_miz(miz).mission_content
        for coalition in content["coalition"].values():
            countries = coalition.get("country")
            for country in countries.values() if isinstance(countries, dict) else (countries or []):
                groups = (country.get(category) or {}).get("group")
                for group in groups.values() if isinstance(groups, dict) else (groups or []):
                    if group.get("name") == name:
                        return [u["payload"] for u in _units(group)]
        raise AssertionError(f"group {name!r} not found under {category!r}")

    def _air_start(self, miz: Path, **over: object) -> dict:
        params: dict = {
            "coalition": "blue",
            "country_id": 2,
            "country_name": "USA",
            "name": "Texaco",
            "unit_type": "KC-135",
            "start": "air",
            "position": {"x": 1000.0, "y": 2000.0},
        }
        params.update(over)
        return add_air_group(miz, **params)

    def test_the_tanker_that_fell_out_of_the_sky_is_fuelled(self, tmp_path: Path) -> None:
        miz = _caucasus_miz(tmp_path)
        self._air_start(miz)
        assert self._payloads(miz, "Texaco")[0]["fuel"] == 90700

    def test_every_aircraft_of_the_flight_is_fuelled(self, tmp_path: Path) -> None:
        miz = _caucasus_miz(tmp_path)
        self._air_start(miz, name="Escort", unit_type="F-15C", count=2)
        assert [p["fuel"] for p in self._payloads(miz, "Escort")] == [6103, 6103]

    def test_a_helicopter_is_fuelled_too(self, tmp_path: Path) -> None:
        miz = _caucasus_miz(tmp_path)
        self._air_start(miz, name="Hip", unit_type="Mi-8MT")
        assert self._payloads(miz, "Hip", "helicopter")[0]["fuel"] == 1929

    def test_a_parking_start_is_fuelled_as_well(self, tmp_path: Path) -> None:
        # It never showed the bug, the airfield filling the tanks; it is still written honestly.
        miz = _caucasus_miz(tmp_path)
        add_air_group(
            miz,
            coalition="blue",
            country_id=2,
            country_name="USA",
            name="Viper",
            unit_type="F-16C_50",
            start="parking-cold",
            airfield="Kobuleti",
        )
        assert self._payloads(miz, "Viper")[0]["fuel"] == 3249

    def test_an_explicit_load_is_written(self, tmp_path: Path) -> None:
        miz = _caucasus_miz(tmp_path)
        self._air_start(miz, fuel=12000)
        assert self._payloads(miz, "Texaco")[0]["fuel"] == 12000

    def test_a_fraction_of_capacity_is_written(self, tmp_path: Path) -> None:
        miz = _caucasus_miz(tmp_path)
        self._air_start(miz, name="Escort", unit_type="F-15C", fuel_fraction=0.5)
        assert self._payloads(miz, "Escort")[0]["fuel"] == pytest.approx(3051.5)

    def test_a_mod_type_is_created_without_a_fuel_key_and_warns(self, tmp_path: Path) -> None:
        miz = _caucasus_miz(tmp_path)
        result = self._air_start(miz, name="Modded", unit_type="NoSuchModType")
        assert "fuel" not in self._payloads(miz, "Modded")[0]
        assert any("fuel" in w for w in result["warnings"])

    def test_a_bad_explicit_load_fails_before_the_mission_is_touched(self, tmp_path: Path) -> None:
        miz = _caucasus_miz(tmp_path)
        before = miz.read_bytes()
        with pytest.raises(ValueError, match="not both"):
            self._air_start(miz, fuel=1000, fuel_fraction=0.5)
        assert miz.read_bytes() == before


class TestUnarmedFlight:
    """FIX-OPEN-TRAINING-SYRIA-FINDINGS 01: an escort with no pylons escorts nothing."""

    def _add(self, tmp_path: Path, **overrides: object) -> dict:
        params: dict = {
            "coalition": "blue",
            "country_id": 2,
            "country_name": "USA",
            "name": "Escort Texaco 1",
            "unit_type": "F-15C",
            "count": 2,
            "start": "air",
            "position": {"x": 0.0, "y": 0.0},
            "task": "Escort",
        }
        params.update(overrides)
        return add_air_group(_caucasus_miz(tmp_path), **params)

    def test_an_unarmed_escort_warns_naming_the_group(self, tmp_path: Path) -> None:
        warnings = self._add(tmp_path).get("warnings", [])
        assert any("Escort Texaco 1" in w and "no weapons" in w for w in warnings)

    def test_an_armed_escort_does_not_warn(self, tmp_path: Path) -> None:
        result = self._add(tmp_path, pylons={1: {"CLSID": "{AIM-9M}"}})
        assert not any("no weapons" in w for w in result.get("warnings", []))

    def test_a_client_slot_does_not_warn(self, tmp_path: Path) -> None:
        result = self._add(tmp_path, skill="Client")
        assert not any("no weapons" in w for w in result.get("warnings", []))

    def test_a_tanker_does_not_warn(self, tmp_path: Path) -> None:
        result = self._add(tmp_path, unit_type="KC-135", count=1, task="Refueling", name="Texaco 1")
        assert "warnings" not in result


class TestLaserDrone:
    """FIX-OPEN-TRAINING-SYRIA-FINDINGS 06: the AFAC drone of GermanyCW-v6, lasing checked in game."""

    def test_an_afac_flight_gets_unlimited_fuel_and_a_circle_orbit(self, tmp_path: Path) -> None:
        miz = _caucasus_miz(tmp_path)
        add_air_group(
            miz,
            coalition="blue",
            country_id=2,
            country_name="USA",
            name="Reaper 1",
            unit_type="MQ-9 Reaper",
            start="air",
            position={"x": 0.0, "y": 0.0},
            altitude_ft=15000,
            speed_kt=160,
            task="AFAC",
        )
        group = _slot_group(read_miz(miz).mission_content or {}, "Reaper 1")
        assert group["task"] == "AFAC"
        first = group["route"]["points"]
        first = (list(first.values()) if isinstance(first, dict) else first)[0]
        tasks = first["task"]["params"]["tasks"]
        tasks = list(tasks.values()) if isinstance(tasks, dict) else tasks
        # As measured in GermanyCW-v6's src/mission/mission (Reaper 1 and 2), 2026-10-02.
        assert tasks == [
            {
                "id": "WrappedAction",
                "auto": False,
                "enabled": True,
                "number": 1,
                "params": {"action": {"id": "SetUnlimitedFuel", "params": {"value": True}}},
            },
            {
                "id": "Orbit",
                "auto": False,
                "enabled": True,
                "number": 2,
                "params": {"altitude": 4572.0, "pattern": "Circle", "speed": 82.31104, "speedEdited": True},
            },
        ]


class TestDcsPayloadByName:
    """FIX-OPEN-TRAINING-SYRIA-FINDINGS 09: a MiG-31 with the loadout the Mission Editor names."""

    def _add(self, tmp_path: Path, **extra: object) -> Path:
        miz = _caucasus_miz(tmp_path)
        add_air_group(
            miz,
            coalition="red",
            country_id=0,
            country_name="Russia",
            name="Foxhound",
            unit_type="MiG-31",
            start="air",
            position={"x": 0.0, "y": 0.0},
            task="Intercept",
            **extra,  # type: ignore[arg-type]
        )
        return miz

    def test_the_named_loadout_is_written(self, tmp_path: Path) -> None:
        miz = self._add(tmp_path, payload="R-40T*2,R-33*4")
        unit = _units(_slot_group(read_miz(miz).mission_content or {}, "Foxhound"))[0]
        pylons = unit["payload"]["pylons"]
        pylons = pylons if isinstance(pylons, dict) else dict(enumerate(pylons, start=1))
        assert pylons[1]["CLSID"] == "{5F26DBC2-FB43-4153-92DE-6BBCE26CB0FF}"

    def test_an_unknown_name_is_refused_with_the_types_list(self, tmp_path: Path) -> None:
        with pytest.raises(ValueError, match=r"R-60M\*4,R-33\*4"):
            self._add(tmp_path, payload="Everything")

    def test_both_pylons_and_payload_are_refused(self, tmp_path: Path) -> None:
        with pytest.raises(ValueError, match="give one loadout, not pylons and payload"):
            self._add(tmp_path, payload="R-40T*2,R-33*4", pylons={1: {"CLSID": "{X}"}})


def test_an_afac_flight_on_the_ramp_gets_no_orbit_and_a_warning(tmp_path: Path) -> None:
    """Review of FIX-OPEN-TRAINING-SYRIA-FINDINGS 06: the orbit would circle the departure airfield."""
    miz = _caucasus_miz(tmp_path)
    result = add_air_group(
        miz,
        coalition="blue",
        country_id=2,
        country_name="USA",
        name="Reaper 1",
        unit_type="MQ-9 Reaper",
        start="parking-cold",
        airfield="Kobuleti",
        task="AFAC",
    )
    assert any("AFAC" in w and "air start" in w for w in result["warnings"])
    first = _slot_group(read_miz(miz).mission_content or {}, "Reaper 1")["route"]["points"]
    first = (list(first.values()) if isinstance(first, dict) else first)[0]
    assert "task" not in first or "Orbit" not in str(first["task"])


class TestLoadoutFrom:
    """FIX-OPEN-TRAINING-MARIANAS-FINDINGS ticket 03: an escort of a module aircraft with no DCS named
    payload had no sourced loadout but the catalogue's, which only the composites could copy."""

    _ESCORT = {
        "coalition": "blue",
        "country_id": 2,
        "country_name": "USA",
        "name": "Escort",
        "unit_type": "F-15C",
        "start": "air",
        "position": {"x": 0.0, "y": 0.0},
        "task": "Escort",
    }

    def test_an_escort_is_armed_from_a_template_of_the_shipped_catalogue(self, tmp_path: Path) -> None:
        miz = _caucasus_miz(tmp_path)
        result = add_air_group(miz, loadout_from="veafSpawn-F-15C - FOX3 - Radar ON - ECM ON - HARD X1", **self._ESCORT)
        assert "warnings" not in result
        unit = _units(_slot_group(read_miz(miz).mission_content or {}, "Escort"))[0]
        assert unit["payload"]["pylons"]

    def test_a_j11a_is_armed_from_its_dynamic_slot_template(self, tmp_path: Path) -> None:
        """The J-11A has no DCS named payload; its catalogue template was the empty table (ticket 04)."""
        miz = _caucasus_miz(tmp_path)
        escort = {
            **self._ESCORT,
            "unit_type": "J-11A",
            "coalition": "red",
            "country_id": 81,
            "country_name": "CJTF Red",
        }
        add_air_group(miz, loadout_from="J-11A Template Red", **escort)
        unit = _units(_slot_group(read_miz(miz).mission_content or {}, "Escort"))[0]
        clsids = {pylon["CLSID"] for pylon in unit["payload"]["pylons"].values()}
        assert "{B4C01D60-A8A3-4237-BD72-CA7655BC0FE9}" in clsids  # stations 5-6 of the v5 Marianas loadout

    def test_two_loadouts_at_once_are_refused(self, tmp_path: Path) -> None:
        miz = _caucasus_miz(tmp_path)
        with pytest.raises(ValueError, match="give one loadout"):
            add_air_group(
                miz, loadout_from="veafSpawn-F-15C - FOX3 - Radar ON - ECM ON - HARD X1", payload="x", **self._ESCORT
            )


class TestGunFighters:
    """FIX-OPEN-TRAINING-NORMANDY-FINDINGS 02: a WW2 fighter fights with its guns, and has no pylons to say so."""

    _FLIGHT = {
        "coalition": "blue",
        "country_id": 2,
        "country_name": "USA",
        "name": "Mustangs",
        "unit_type": "P-51D",
        "start": "air",
        "position": {"x": 0.0, "y": 0.0},
        "task": "CAP",
    }

    @pytest.mark.parametrize(
        "unit_type", ["P-51D", "SpitfireLFMkIX", "Bf-109K-4", "FW-190A8", "FW-190D9", "P-47D-30", "MosquitoFBMkVI"]
    )
    def test_a_gun_fighter_on_cap_does_not_warn(self, tmp_path: Path, unit_type: str) -> None:
        result = add_air_group(_caucasus_miz(tmp_path), **{**self._FLIGHT, "unit_type": unit_type})
        assert not any("no weapons" in w for w in result.get("warnings", []))

    def test_a_ww2_bomber_without_bombs_still_warns(self, tmp_path: Path) -> None:
        result = add_air_group(
            _caucasus_miz(tmp_path), **{**self._FLIGHT, "unit_type": "Ju-88A4", "task": "Ground Attack"}
        )
        assert any("no weapons" in w for w in result["warnings"])

    def test_a_modern_jet_without_missiles_still_warns(self, tmp_path: Path) -> None:
        """Every aircraft is written with `gun = 100`, so the gun alone must not count as armed."""
        result = add_air_group(_caucasus_miz(tmp_path), **{**self._FLIGHT, "unit_type": "F-15C"})
        assert any("no weapons" in w for w in result["warnings"])

    def test_loadout_from_a_gun_only_template_copies_no_pylons(self, tmp_path: Path) -> None:
        miz = _caucasus_miz(tmp_path)
        add_air_group(miz, **{**self._FLIGHT, "name": "P-51D Template"})
        result = add_air_group(miz, loadout_from="P-51D Template", **self._FLIGHT)
        assert not any("no weapons" in w for w in result.get("warnings", []))
        unit = _units(_slot_group(read_miz(miz).mission_content or {}, "Mustangs"))[0]
        assert not unit["payload"]["pylons"]
        assert unit["payload"]["gun"] == 100

    def test_loadout_from_a_group_found_nowhere_is_still_refused(self, tmp_path: Path) -> None:
        with pytest.raises(ValueError, match="no aircraft group named"):
            add_air_group(_caucasus_miz(tmp_path), loadout_from="No Such Template", **self._FLIGHT)


class TestGroupFrequency:
    """FIX-OPEN-TRAINING-NORMANDY-FINDINGS 13: 251 MHz is not tunable by a P-51D or a Fw 190, and the
    Mission Editor refuses to save a group written with it."""

    _FLIGHT = {
        "coalition": "blue",
        "country_id": 2,
        "country_name": "USA",
        "name": "Flight",
        "start": "air",
        "position": {"x": 0.0, "y": 0.0},
        "task": "CAP",
    }

    def _frequency(self, tmp_path: Path, **over: object) -> float:
        miz = _caucasus_miz(tmp_path)
        add_air_group(miz, **{**self._FLIGHT, **over})
        return _slot_group(read_miz(miz).mission_content or {}, "Flight")["frequency"]

    @pytest.mark.parametrize(
        ("unit_type", "expected"),
        [("P-51D", 124.0), ("FW-190A8", 38.4), ("FW-190D9", 38.4), ("Bf-109K-4", 40.0), ("F-15C", 251.0)],
    )
    def test_the_default_is_251_or_the_types_own(self, tmp_path: Path, unit_type: str, expected: float) -> None:
        assert self._frequency(tmp_path, unit_type=unit_type, skill="Client") == expected

    def test_a_type_with_no_radio_spec_keeps_251(self, tmp_path: Path) -> None:
        assert self._frequency(tmp_path, unit_type="NoSuchModType") == 251.0

    def test_an_explicit_frequency_the_airframe_can_tune_is_kept(self, tmp_path: Path) -> None:
        assert self._frequency(tmp_path, unit_type="P-51D", frequency_mhz=131.5) == 131.5

    def test_a_client_group_asking_for_an_untunable_frequency_is_refused_before_the_file_is_touched(
        self, tmp_path: Path
    ) -> None:
        miz = _caucasus_miz(tmp_path)
        before = miz.read_bytes()
        with pytest.raises(ValueError, match="refuses to save"):
            add_air_group(miz, **{**self._FLIGHT, "unit_type": "FW-190A8", "skill": "Client", "frequency_mhz": 251.0})
        assert miz.read_bytes() == before

    def test_an_ai_group_asking_for_an_untunable_frequency_is_warned(self, tmp_path: Path) -> None:
        result = add_air_group(
            _caucasus_miz(tmp_path), **{**self._FLIGHT, "unit_type": "P-51D", "frequency_mhz": 251.0}
        )
        assert any("251.0 MHz is outside P-51D" in w for w in result["warnings"])


class TestEmptyTemplateLoadout:
    def test_an_empty_template_of_a_modern_type_is_still_refused(self, tmp_path: Path) -> None:
        """Only a gun fighter's template is legitimately empty: the J-11A one was a defect, and stays a refusal."""
        miz = _caucasus_miz(tmp_path)
        flight = {
            "coalition": "blue",
            "country_id": 2,
            "country_name": "USA",
            "unit_type": "F-15C",
            "start": "air",
            "position": {"x": 0.0, "y": 0.0},
            "task": "CAP",
        }
        add_air_group(miz, name="Empty Template", **flight)
        with pytest.raises(ValueError, match="carries no pylons"):
            add_air_group(miz, name="Flight", loadout_from="Empty Template", **flight)


class TestTankerTaskAlias:
    """FIX-DEMO-VIDEO-FINDINGS 01 and 04: a tanker added with the task ``Tanker`` — the word the AI reaches for —
    was stored under that task, which has no Texaco family and which no reader of the mission knows as a tanker."""

    _TANKER = {
        "coalition": "blue",
        "country_id": 2,
        "country_name": "USA",
        "unit_type": "KC-135",
        "start": "air",
        "position": {"x": 1000.0, "y": 2000.0},
    }

    def test_the_task_tanker_is_stored_as_refueling_and_named_texaco(self, tmp_path: Path) -> None:
        miz = _caucasus_miz(tmp_path)
        result = add_air_group(miz, name="Texaco 1", task="Tanker", **self._TANKER)
        group = _slot_group(read_miz(miz).mission_content, "Texaco 1")
        assert group["task"] == "Refueling"
        assert _units(group)[0]["callsign"]["name"].startswith("Texaco")
        assert any("'Tanker' is read as 'Refueling'" in w for w in result["warnings"])

    def test_the_canonical_task_says_nothing(self, tmp_path: Path) -> None:
        result = add_air_group(_caucasus_miz(tmp_path), name="Texaco 1", task="Refueling", **self._TANKER)
        assert "warnings" not in result


class TestAwacsDatalink:
    """FEAT-AWACS-EPLRS-IN-EDITOR: an AWACS without « EPLRS » sends nothing to the F-16 and F/A-18 datalinks.

    The Mission Editor adds the action to every new plane group; the tool does it for an AWACS.
    """

    def _add(self, tmp_path: Path, task: str, **extra: object) -> dict:
        miz = _caucasus_miz(tmp_path)
        add_air_group(
            miz,
            coalition="blue",
            country_id=2,
            country_name="USA",
            name="Magic",
            unit_type="E-3A",
            task=task,
            **(extra or {"start": "air", "position": {"x": 0.0, "y": 0.0}}),  # type: ignore[arg-type]
        )
        return read_miz(miz).mission_content or {}

    @staticmethod
    def _first_tasks(group: dict) -> list:
        points = group["route"]["points"]
        first = (list(points.values()) if isinstance(points, dict) else points)[0]
        tasks = (first.get("task") or {}).get("params", {}).get("tasks") or {}
        return list(tasks.values()) if isinstance(tasks, dict) else list(tasks)

    def test_an_awacs_gets_eplrs_on_naming_its_own_group(self, tmp_path: Path) -> None:
        group = _slot_group(self._add(tmp_path, "AWACS"), "Magic")
        tasks = self._first_tasks(group)
        assert tasks[0] == {
            "id": "WrappedAction",
            "auto": True,
            "enabled": True,
            "number": 1,
            "params": {"action": {"id": "EPLRS", "params": {"value": True, "groupId": group["groupId"]}}},
        }
        assert [t["number"] for t in tasks] == list(range(1, len(tasks) + 1))

    def test_the_build_check_finds_nothing_to_say(self, tmp_path: Path) -> None:
        from mission_builder.awacs_eplrs import find_awacs_without_eplrs

        assert find_awacs_without_eplrs(self._add(tmp_path, "AWACS")) == []

    def test_an_awacs_on_the_ramp_gets_it_too(self, tmp_path: Path) -> None:
        content = self._add(tmp_path, "AWACS", start="parking-cold", airfield="Kobuleti")
        tasks = self._first_tasks(_slot_group(content, "Magic"))
        assert tasks[0]["params"]["action"]["id"] == "EPLRS"

    def test_another_task_gets_no_eplrs(self, tmp_path: Path) -> None:
        tasks = self._first_tasks(_slot_group(self._add(tmp_path, "Transport"), "Magic"))
        assert all((t.get("params") or {}).get("action", {}).get("id") != "EPLRS" for t in tasks)


def test_the_composites_builder_turns_an_awacs_datalink_on_too() -> None:
    """`insert_air_group_into_content` (composites, carrier group) follows the same rule as `add_air_group`."""
    from mission_builder.awacs_eplrs import find_awacs_without_eplrs
    from veaf_mission_mcp.add_air_group import insert_air_group_into_content

    content = {"coalition": {"blue": {"country": []}, "red": {"country": []}}, "coalitions": {"blue": [], "red": []}}
    for name, task in (("Wizard", "AWACS"), ("Texaco", "Refueling")):
        insert_air_group_into_content(
            content,
            coalition="blue",
            country_id=2,
            country_name="USA",
            name=name,
            unit_type="E-3A" if task == "AWACS" else "KC-135",
            count=1,
            position={"x": 0.0, "y": 0.0},
            task=task,
            route=[{"x": 0.0, "y": 40000.0}],
        )
    assert find_awacs_without_eplrs(content) == []
    texaco = _slot_group(content, "Texaco")
    first = (
        list(texaco["route"]["points"].values())
        if isinstance(texaco["route"]["points"], dict)
        else texaco["route"]["points"]
    )[0]
    tasks = first["task"]["params"]["tasks"]
    assert all(t.get("params", {}).get("action", {}).get("id") != "EPLRS" for t in tasks.values())
