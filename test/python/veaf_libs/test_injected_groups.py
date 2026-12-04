"""Recognising and removing the aircraft groups the build injected into a mission (#1316)."""

from __future__ import annotations

from typing import Any

from veaf_libs.injected_groups import (
    TEMPLATE_SLOT_PASSWORD,
    is_build_injected_group,
    remove_build_injected_groups,
)


def _group(name: str, unit_type: str, *, injected: bool) -> dict[str, Any]:
    """A plane group, with or without the injector's mark."""
    group: dict[str, Any] = {"name": name, "dynSpawnTemplate": True, "units": [{"type": unit_type}]}
    if injected:
        group["password"] = TEMPLATE_SLOT_PASSWORD
    return group


def _mission(*groups: dict[str, Any], container: Any = None) -> dict[str, Any]:
    """A mission table with *groups* under one blue country's planes."""
    return {
        "coalition": {
            "blue": {"country": [{"id": 80, "name": "CJTF Blue", "plane": {"group": container or list(groups)}}]}
        }
    }


def _plane_groups(mission: dict[str, Any]) -> Any:
    return mission["coalition"]["blue"]["country"][0].get("plane", {}).get("group")


class TestIsBuildInjectedGroup:
    def test_a_group_carrying_the_injectors_password_is_injected(self) -> None:
        assert is_build_injected_group(_group("Bf-109K-4 Template", "Bf-109K-4", injected=True))

    def test_a_template_the_maker_placed_is_not(self) -> None:
        """`dynSpawnTemplate` alone is a DCS feature a maker uses too: it is no proof of injection."""
        assert not is_build_injected_group(_group("Bf-109K-4 Template", "Bf-109K-4", injected=False))

    def test_another_password_is_not_the_mark(self) -> None:
        group = _group("Spit", "SpitfireLFMkIX", injected=False)
        group["password"] = "abc:def"
        assert not is_build_injected_group(group)

    def test_anything_but_a_dict_is_not(self) -> None:
        assert not is_build_injected_group(None)
        assert not is_build_injected_group("Bf-109K-4 Template")


class TestRemoveBuildInjectedGroups:
    def test_removes_the_injected_groups_and_keeps_the_makers(self) -> None:
        mission = _mission(
            _group("Bf-109K-4 Template", "Bf-109K-4", injected=True),
            _group("My Spitfire", "SpitfireLFMkIX", injected=False),
            _group("A-10C II Template", "A-10C_2", injected=True),
        )
        removed = remove_build_injected_groups(mission)
        assert removed == ["Bf-109K-4 Template", "A-10C II Template"]
        assert [g["name"] for g in _plane_groups(mission)] == ["My Spitfire"]

    def test_drops_a_container_it_empties(self) -> None:
        """As the Mission Editor writes it, and as `group_removal.remove_groups` does."""
        mission = _mission(_group("Bf-109K-4 Template", "Bf-109K-4", injected=True))
        remove_build_injected_groups(mission)
        assert "plane" not in mission["coalition"]["blue"]["country"][0]

    def test_a_dict_shaped_container_comes_back_without_a_hole(self) -> None:
        """A 1..N dict with a key missing is a holed Lua table, and a holed table breaks the build."""
        container = {
            1: _group("Bf-109K-4 Template", "Bf-109K-4", injected=True),
            2: _group("My Spitfire", "SpitfireLFMkIX", injected=False),
            3: _group("My Mustang", "P-51D", injected=False),
        }
        mission = _mission(container=container)
        remove_build_injected_groups(mission)
        assert [g["name"] for g in _plane_groups(mission)] == ["My Spitfire", "My Mustang"]

    def test_a_mission_without_injected_groups_is_left_as_it_was(self) -> None:
        container = {1: _group("My Spitfire", "SpitfireLFMkIX", injected=False)}
        mission = _mission(container=container)
        assert remove_build_injected_groups(mission) == []
        assert _plane_groups(mission) is container

    def test_a_malformed_table_raises_nothing(self) -> None:
        assert remove_build_injected_groups({}) == []
        assert remove_build_injected_groups({"coalition": "nonsense"}) == []
        assert remove_build_injected_groups({"coalition": {"blue": {"country": [None, {"plane": "x"}]}}}) == []
