"""Tests for the wave-5 domain-knowledge oracle (introspection actions)."""

import json
import re
from pathlib import Path

import pytest
from veaf_mission_mcp.oracle import (
    _command_category,
    describe_authoring_guide,
    describe_known_limitations,
    describe_mission_prompt,
    describe_module,
    describe_naming_conventions,
    list_payloads,
    list_shortcuts,
    list_unit_types,
)
from veaf_mission_mcp.response_budget import MAX_RESPONSE_CHARS


def test_list_unit_types_returns_dcs_units_from_canonical_data() -> None:
    units = list_unit_types()["units"]
    assert units, "expected a non-empty DCS unit list from the bundled dcsUnits.yaml"
    sample = units[0]
    assert sample["type"] and "category" in sample


def test_list_unit_types_filters_by_category() -> None:
    all_units = list_unit_types()["units"]
    category = all_units[0]["category"]
    filtered = list_unit_types(category=category)["units"]
    assert filtered
    assert all(u["category"] == category for u in filtered)


def test_list_unit_types_filters_by_name_substring() -> None:
    all_units = list_unit_types()["units"]
    needle = all_units[0]["type"][:3].lower()
    filtered = list_unit_types(name_contains=needle)["units"]
    assert filtered
    assert all(needle in (u["type"] + u["name"]).lower() for u in filtered)


def test_list_shortcuts_includes_known_unit_alias() -> None:
    shortcuts = list_shortcuts()
    assert any("shilka" in entry["aliases"] for entry in shortcuts["units"])


def test_list_shortcuts_includes_composite_groups() -> None:
    assert list_shortcuts()["groups"], "expected composite spawn groups from veaf-units.yaml"


def test_list_shortcuts_filters_by_substring() -> None:
    filtered = list_shortcuts(name_contains="shilka")
    assert any("shilka" in e["aliases"] for e in filtered["units"])
    assert all(
        "shilka" in " ".join(e["aliases"]).lower() or "shilka" in e["unitType"].lower() for e in filtered["units"]
    )


def test_list_shortcuts_includes_command_aliases() -> None:
    # The #command shortcuts from veafShortcuts.buildDefaultList() (regression: the LLM
    # invented `-lrsam` because the real `-samLR` was invisible to the oracle).
    names = [alias for entry in list_shortcuts()["commands"] for alias in entry["aliases"]]
    assert "-samLR" in names
    assert "-samSR" in names


def test_list_shortcuts_commands_filtered_by_substring() -> None:
    filtered = list_shortcuts(name_contains="samLR")
    names = [alias for entry in filtered["commands"] for alias in entry["aliases"]]
    assert "-samLR" in names
    assert "-samSR" not in names  # filtered out


def test_list_shortcuts_command_entries_have_shape() -> None:
    commands = list_shortcuts()["commands"]
    assert commands
    entry = commands[0]
    assert "aliases" in entry and "description" in entry and "veafCommand" in entry


def test_list_shortcuts_commands_carry_their_random_parameters() -> None:
    """`-samLR` and `-samSR` share one command: only the `defense` range drawn on each use differs."""
    by_name = {entry["aliases"][0]: entry for entry in list_shortcuts()["commands"]}
    assert by_name["-samLR"]["randomParameters"]["defense"] == {"min": 4, "max": 5}
    assert by_name["-samSR"]["randomParameters"]["defense"] == {"min": 2, "max": 3}


def test_describe_known_limitations_returns_both_kinds_for_the_running_version() -> None:
    result = describe_known_limitations(full=True)
    assert result["veaf_tools_version"]
    kinds = {entry["kind"] for entry in result["limitations"]}
    assert kinds == {"dcs", "tool"}
    entry = result["limitations"][0]
    assert {"id", "kind", "area", "title", "symptom", "workaround"} <= set(entry)


def _short_ids(**filters: str) -> set[str]:
    """Return every id of a short listing of the known limitations, in either profile."""
    result = describe_known_limitations(**filters)
    if "by_area" in result:
        return {entry for ids in result["by_area"].values() for entry in ids}
    return {entry["id"] for entry in result["limitations"]}


class TestKnownLimitationsByArea:
    """FIX-OPEN-TRAINING-NORMANDY-FINDINGS 10: the whole text, 74 000 characters, overflowed a tool result."""

    def test_the_default_is_a_short_listing_that_fits_a_tool_result(self) -> None:
        result = describe_known_limitations()
        assert result["detail"] == "short"
        assert {"id", "kind", "area"} <= set(result["limitations"][0])
        # No title since FIX-LIMITATIONS-SHORT-LISTING: with them the listing reached 14 988 of its 15 000
        # characters; the ids already say what an entry is about.
        assert all(set(entry) <= {"id", "kind", "area", "theatres"} for entry in result["limitations"])
        assert len(json.dumps(result, ensure_ascii=False)) < 15_000
        assert sum(result["areas"].values()) == len(result["limitations"])

    @pytest.mark.usefixtures("compact")
    def test_the_compact_listing_is_the_ids_by_area(self) -> None:
        """MCP-CONTEXT-BUDGET: with their kind, area and theatres the listing was 13 008 characters."""
        result = describe_known_limitations()
        assert result["detail"] == "short"
        assert "limitations" not in result
        assert all(isinstance(entry, str) for ids in result["by_area"].values() for entry in ids)
        assert len(json.dumps(result, ensure_ascii=False, separators=(",", ":"))) < 6_000
        assert set(result["by_area"]["radio"]) == {
            e["id"] for e in describe_known_limitations(area="radio", full=True)["limitations"]
        }

    def test_the_short_listing_names_every_entry_of_the_full_text(self) -> None:
        assert _short_ids() == {entry["id"] for entry in describe_known_limitations(full=True)["limitations"]}

    def test_an_area_returns_its_entries_short(self) -> None:
        """Three areas in full were 46k characters in one call (FIX-OPENCODE-TEST-FINDINGS 06)."""
        result = describe_known_limitations(area="radio")
        assert result["detail"] == "short"
        assert result["limitations"] and {e["area"] for e in result["limitations"]} == {"radio"}
        assert all("symptom" not in entry for entry in result["limitations"])

    def test_an_area_in_full_on_request(self) -> None:
        result = describe_known_limitations(area="radio", full=True)
        assert result["detail"] == "full"
        assert all("symptom" in entry and "workaround" in entry for entry in result["limitations"])

    def test_the_three_largest_areas_read_short_stay_small(self) -> None:
        areas = describe_known_limitations()["areas"]
        largest = sorted(areas, key=areas.get, reverse=True)[:3]
        size = sum(len(json.dumps(describe_known_limitations(area=a), indent=2)) for a in largest)
        # 8 500, raised from 8 000 on 2026-12-13: develop alone read 7 962, so any new entry in the largest
        # areas broke it, and two lots hit it that day (#1483 moved its entry for that reason, #1484 too).
        # 9 000 on 2026-12-14: develop read about 8 490 and `scripting` had become the third largest area, so
        # FIX-CAMPAIGN-WALLCLOCK-NO-OS's entry, which belongs there, brought it to 8 607. Moving entries out of
        # their area to fit, as #1483 and #1484 did, hides them from an agent that reads that area.
        assert size < 9_000

    def test_one_or_several_ids_return_those_entries_in_full(self) -> None:
        first, second = sorted(_short_ids())[:2]
        assert [e["id"] for e in describe_known_limitations(id=first)["limitations"]] == [first]
        assert {e["id"] for e in describe_known_limitations(id=[first, second])["limitations"]} == {first, second}

    def test_an_unknown_id_is_refused(self) -> None:
        with pytest.raises(ValueError, match="no known limitation"):
            describe_known_limitations(id="no-such-limitation")

    def test_a_theatre_drops_the_entries_that_concern_other_theatres_only(self) -> None:
        ids = _short_ids(theatre="Normandy")
        assert "ai-ground-start-needs-a-parking-capture" not in ids  # Normandy ships its parking
        assert "marianas-placement-checks-nothing" not in ids
        everywhere = _short_ids()
        assert "ai-ground-start-needs-a-parking-capture" in _short_ids(theatre="Nevada")
        assert ids < everywhere  # an entry with no `theatres` is kept


def test_describe_known_limitations_filters_by_kind() -> None:
    assert {e["kind"] for e in describe_known_limitations(kind="dcs", full=True)["limitations"]} == {"dcs"}
    assert _short_ids(kind="dcs") < _short_ids()


def test_describe_known_limitations_is_in_the_catalogue() -> None:
    from veaf_mission_mcp.actions import register_default_actions
    from veaf_mission_mcp.catalog import ActionCatalog

    catalog = ActionCatalog()
    register_default_actions(catalog)
    assert "describe_known_limitations" in {spec.name for spec in catalog.list_catalog()}
    assert catalog.run_action("describe_known_limitations", {"kind": "tool"})["limitations"]


_MCP_DATA = Path(__file__).parents[3] / "src" / "python" / "veaf-tools" / "veaf_mission_mcp" / "data"


def test_describe_authoring_guide_returns_the_package_guide_whole_on_request() -> None:
    """FEAT-AI-ZERO-SETUP: the guide lives in the package it is served from, one copy."""
    raw = (_MCP_DATA / "authoring-guide.md").read_text(encoding="utf-8")
    rendered = re.sub(r" \{#[a-z0-9-]+\}$", "", raw, flags=re.MULTILINE)
    rendered = re.sub(r"^<!-- when: .+ -->\n", "", rendered, flags=re.MULTILINE)
    assert describe_authoring_guide("all") == {"guide": rendered}


def test_the_standard_profile_returns_the_whole_guide_by_default() -> None:
    """MCP-CONTEXT-BUDGET: Claude and the large-context clients read it whole, as before the lot."""
    assert describe_authoring_guide() == describe_authoring_guide("all")


@pytest.mark.usefixtures("compact")
class TestGuideBySection:
    """MCP-CONTEXT-BUDGET: the whole guide was 41 555 characters, a sixth of a local model's context."""

    def test_the_default_is_the_essential_sections_and_an_index_of_the_others(self) -> None:
        result = describe_authoring_guide()
        # Under the 8 000 ceiling with a margin: run 13 got this answer cut, the recipe grown past it unnoticed; the margin
        # was 100 characters when FIX-MCP-LIST-CATALOG-COMPACT-CAP 03 made it 300 at least.
        assert len(json.dumps(result, ensure_ascii=False, separators=(",", ":"))) <= MAX_RESPONSE_CHARS - 300
        # The preamble said again what start_here says: derive the details, do not ask.
        assert "# Authoring VEAF missions" not in result["guide"]
        assert "## A simple mission, call by call" in result["guide"]
        assert "adapt_scaffold" in result["guide"] and '"command": "-armor"' in result["guide"]
        # Run 13 read the guide eight times looking for the support aircraft, and was cut off before placing them.
        assert "`activate_beacon`" in result["guide"] and "`E-3A`" in result["guide"]
        assert "## Combat zone vs QRA" not in result["guide"]
        assert {"combat-zone-vs-qra", "checklist", "after-scaffold"} <= set(result["sections"])
        assert all(result["sections"].values())
        assert "support aircraft" in result["sections"]["checklist"]
        assert "section" in result["read_more"]
        # Run 15 relearnt the mission from mission.yaml after each compaction: 13 reads of 6 000 characters.
        assert "`describe_mission`" in result["guide"] and "section `more`" in result["guide"]
        assert "JTAC" in result["sections"]["more"]
        # "always" in the index sent a model back to sections the recipe already covers.
        assert not any(when.startswith("always") for when in result["sections"].values())

    def test_the_more_section_gives_run_15_s_calls_whole(self) -> None:
        """Two QRAs with tiers, ground groups, a static, a JTAC, the briefing: nothing left to look up."""
        guide = describe_authoring_guide("more")["guide"]
        for call in ('"groups_by_enemy_count"', '"react_on_helicopters"', '"delay_before_activating"'):
            assert call in guide
        assert "`add_group`" in guide and '"keep_position": true' in guide and '"roe": "weapons_hold"' in guide
        assert '"category": "static"' in guide
        assert '"module_id": "ASSETS"' in guide and '"jtac": 1511' in guide and "replaces the whole" in guide
        assert "`set_briefing`" in guide
        # The delay counts from the intrusion (veafQraCore.lua, STATUS_READY_WAITINGFORMORE), not from the start.
        assert "not from the mission's start" in guide and "scale_with_opposition" in guide

    def test_the_default_answer_opens_on_when_a_mission_prompt_is_worth_its_weight(self) -> None:
        """Run 6: "a modern training mission" loaded the Open Training prompt, 77 622 characters, and built nothing."""
        routing = next(iter(describe_authoring_guide().items()))
        assert routing[0] == "start_here"
        assert "training" in routing[1] and "recipe" in routing[1]
        assert "open-training about" in routing[1]

    def test_the_default_and_the_index_cover_the_whole_guide(self) -> None:
        default = describe_authoring_guide()
        rest = describe_authoring_guide(list(default["sections"]))["guide"]
        whole = describe_authoring_guide("all")["guide"]
        preamble = whole[: whole.index("\n## ") + 1]
        assert len(default["guide"]) + len(rest) == len(whole) - len(preamble)
        # The preamble is left out because start_here says it: the user gives intent, the model decides the details.
        assert "do not" in preamble and "rather than ask" in default["start_here"]

    def test_one_section_comes_alone(self) -> None:
        guide = describe_authoring_guide("finish")["guide"]
        assert guide.startswith("## Finish: validate, then build\n")
        assert "## Report back" not in guide

    def test_an_unknown_section_is_refused_with_the_known_ones(self) -> None:
        with pytest.raises(ValueError, match="combat-zone-vs-qra"):
            describe_authoring_guide("nowhere")

    def test_every_guide_heading_carries_an_id_and_a_when_line(self) -> None:
        raw = (_MCP_DATA / "authoring-guide.md").read_text(encoding="utf-8")
        headings = re.findall(r"^## .*$", raw, flags=re.MULTILINE)
        ids = re.findall(r"^## .+ \{#([a-z0-9-]+)\}$", raw, flags=re.MULTILINE)
        assert len(ids) == len(headings) == len(set(ids))
        assert len(re.findall(r"^<!-- when: .+ -->$", raw, flags=re.MULTILINE)) == len(ids)


def _whole(kind: str, lang: str = "en", part: str | None = None) -> str:
    """Read a mission prompt's part page after page, as a client does."""
    result = describe_mission_prompt(kind, lang, part)
    text = result["prompt"]
    while "next_section" in result:
        result = describe_mission_prompt(kind, lang, part, result["next_section"])
        text += result["prompt"]
    return text


def test_describe_authoring_guide_reads_the_bundled_copy_in_the_executable(
    tmp_path: Path, monkeypatch: pytest.MonkeyPatch
) -> None:
    """In the exe, the copy the build bundles is the one read."""
    bundled = tmp_path / "veaf_mission_mcp" / "data" / "authoring-guide.md"
    bundled.parent.mkdir(parents=True)
    bundled.write_text("bundled guide", encoding="utf-8")
    monkeypatch.setattr("sys._MEIPASS", str(tmp_path), raising=False)
    assert describe_authoring_guide()["guide"] == "bundled guide"


def test_describe_authoring_guide_is_in_the_catalogue() -> None:
    from veaf_mission_mcp.actions import register_default_actions
    from veaf_mission_mcp.catalog import ActionCatalog

    catalog = ActionCatalog()
    register_default_actions(catalog)
    assert "Authoring VEAF missions" in catalog.run_action("describe_authoring_guide", {})["guide"]


def test_the_authoring_guide_sends_a_mission_request_to_the_mission_prompts() -> None:
    """A user who only says "create a mission" must reach the prompts without naming them."""
    guide = describe_authoring_guide("all")["guide"]
    assert "describe_mission_prompt" in guide
    assert "objective" in guide and "open-training" in guide and "persistent-campaign" in guide


@pytest.mark.parametrize(
    ("kind", "stem"),
    [
        ("objective", "new-objective-mission"),
        ("open-training", "new-open-training-mission"),
        ("persistent-campaign", "new-persistent-campaign"),
    ],
)
@pytest.mark.parametrize("lang", ["fr", "en"])
def test_describe_mission_prompt_returns_each_shipped_prompt(kind: str, stem: str, lang: str) -> None:
    expected = (_MCP_DATA / "mission-prompts" / f"{stem}.{lang}.md").read_text(encoding="utf-8")
    assert describe_mission_prompt(kind, lang, part="all") == {"kind": kind, "lang": lang, "prompt": expected}


class TestMissionPromptParts:
    """FIX-OPENCODE-TEST-FINDINGS 06: sections 4-9 of the objective prompt, 21k of its 34k, serve only after approval.

    Read up front, they were carried through every turn of the scenario discussion.
    """

    @pytest.mark.parametrize("lang", ["fr", "en"])
    def test_the_objective_prompt_starts_with_the_scenario_part(self, lang: str) -> None:
        result = describe_mission_prompt("objective", lang)
        assert result["part"] == "scenario"
        scenario = _whole("objective", lang)
        assert "## 2." in scenario and "## 4." not in scenario
        assert "part: build" in scenario, "the scenario part says how to load the rest"
        assert len(scenario) < 16_000

    @pytest.mark.parametrize("lang", ["fr", "en"])
    def test_the_standard_profile_returns_a_part_whole(self, lang: str) -> None:
        result = describe_mission_prompt("objective", lang)
        assert "next_section" not in result and "sections" not in result
        assert result["next_part"] == "build"

    @pytest.mark.usefixtures("compact")
    @pytest.mark.parametrize("lang", ["fr", "en"])
    def test_the_compact_profile_pages_a_part_by_section(self, lang: str) -> None:
        """MCP-CONTEXT-BUDGET: the Open Training prompt was one 55 635-character answer."""
        result = describe_mission_prompt("open-training", lang)
        assert len(result["prompt"]) <= 7_000 and result["next_section"]
        assert _whole("open-training", lang) == describe_mission_prompt("open-training", lang, part="all")["prompt"]

    @pytest.mark.usefixtures("compact")
    @pytest.mark.parametrize("kind", ["open-training", "persistent-campaign"])
    def test_part_build_of_a_prompt_in_one_part_starts_it(self, kind: str) -> None:
        """PR #1349 review: `part: build` on a prompt in one part raised a bare StopIteration in compact.

        The standard profile answers it with the whole prompt; compact answers with that prompt's first page.
        """
        assert describe_mission_prompt(kind, "en", part="build") == describe_mission_prompt(kind, "en")

    @pytest.mark.usefixtures("compact")
    @pytest.mark.parametrize("lang", ["fr", "en"])
    def test_the_scenario_s_last_page_points_at_the_build_part(self, lang: str) -> None:
        result = describe_mission_prompt("objective", lang)
        while "next_section" in result:
            assert "next_part" not in result
            result = describe_mission_prompt("objective", lang, section=result["next_section"])
        assert result["next_part"] == "build"

    @pytest.mark.parametrize("profile", ["standard", "compact"])
    @pytest.mark.parametrize("lang", ["fr", "en"])
    def test_the_build_part_is_the_rest(self, lang: str, profile: str, monkeypatch: pytest.MonkeyPatch) -> None:
        monkeypatch.setenv("VEAF_MCP_PROFILE", profile)
        whole = describe_mission_prompt("objective", lang, part="all")["prompt"]
        build = _whole("objective", lang, "build")
        assert build.startswith("## 4.")
        assert _whole("objective", lang) + "<!-- part: build -->\n" + build == whole

    def test_a_prompt_with_no_parts_comes_whole(self) -> None:
        result = describe_mission_prompt("open-training", "en")
        assert "part" not in result and "## 8." in _whole("open-training", "en")

    def test_an_unknown_part_is_refused(self) -> None:
        with pytest.raises(ValueError, match="part"):
            describe_mission_prompt("objective", "en", part="epilogue")


def test_describe_mission_prompt_defaults_to_english() -> None:
    assert describe_mission_prompt("objective")["lang"] == "en"


def test_describe_mission_prompt_refuses_an_unknown_kind() -> None:
    with pytest.raises(ValueError, match="objective, open-training"):
        describe_mission_prompt("campaign", "en")


def test_describe_mission_prompt_reads_the_bundled_copy_in_the_executable(
    tmp_path: Path, monkeypatch: pytest.MonkeyPatch
) -> None:
    bundled = tmp_path / "veaf_mission_mcp" / "data" / "mission-prompts" / "new-objective-mission.fr.md"
    bundled.parent.mkdir(parents=True)
    bundled.write_text("prompt embarqué", encoding="utf-8")
    monkeypatch.setattr("sys._MEIPASS", str(tmp_path), raising=False)
    assert describe_mission_prompt("objective", "fr")["prompt"] == "prompt embarqué"


def test_describe_mission_prompt_is_in_the_catalogue() -> None:
    from veaf_mission_mcp.actions import register_default_actions
    from veaf_mission_mcp.catalog import ActionCatalog

    catalog = ActionCatalog()
    register_default_actions(catalog)
    result = catalog.run_action("describe_mission_prompt", {"kind": "open-training", "lang": "fr"})
    assert result["prompt"].startswith("# Prompt — construire une mission VEAF Open Training")


def test_describe_naming_conventions_lists_the_reserved_patterns() -> None:
    conventions = describe_naming_conventions()["conventions"]
    assert len(conventions) >= 8
    ids = {c["id"] for c in conventions}
    assert "combat_zone_membership" in ids
    assert "spawn_template" in ids
    for convention in conventions:
        assert convention["rule"] and convention["module"]


def test_describe_module_known_returns_doc_page() -> None:
    result = describe_module("QRA")
    assert result["known"] is True
    assert result["doc_page"].endswith(".md")


def test_describe_module_is_case_insensitive() -> None:
    assert describe_module("qra")["known"] is True


def test_describe_module_unknown() -> None:
    assert describe_module("NOSUCHMODULE")["known"] is False


def test_describe_module_reports_enabled_from_mission_yaml(tmp_path: Path) -> None:
    path = tmp_path / "mission.yaml"
    path.write_text("modules:\n  QRA: true\n  COMBATZONE: false\n", encoding="utf-8")
    assert describe_module("QRA", mission_yaml_path=path)["enabled"] is True
    assert describe_module("COMBATZONE", mission_yaml_path=path)["enabled"] is False


def test_command_category_classifies_known_families() -> None:
    assert _command_category(["-samLR"], "Random long range SAM battery") == "SAM"
    assert _command_category(["-aaa"], "Random AAA battery") == "AAA"
    assert _command_category(["-infantry"], "Dynamic infantry section") == "infantry"
    assert _command_category(["-armor"], "Random armor group") == "armor"
    assert _command_category(["-mortar"], "Mortar artillery team") == "artillery"


def test_command_category_falls_back_to_other() -> None:
    assert _command_category(["-zzz"], "something with no known family") == "other"


def test_list_shortcuts_commands_carry_a_category() -> None:
    commands = list_shortcuts()["commands"]
    assert commands, "expected a non-empty command alias list"
    assert all("category" in c for c in commands)


def test_list_unit_types_gives_the_ranges_where_dcs_has_one() -> None:
    """FIX-OPEN-TRAINING-SYRIA-FINDINGS 08: the Syria mission read them from a DCS dump by hand."""
    units = {u["type"]: u for u in list_unit_types(name_contains="Patriot")["units"]}
    assert units["Patriot ln"]["threat_range_m"] == 100000
    assert units["Patriot str"]["detection_range_m"] == 160000
    assert "threat_range_m" not in units["Patriot str"]


class TestListPayloads:
    """FIX-OPEN-TRAINING-SYRIA-FINDINGS 09: the loadouts the Mission Editor offers, by name."""

    def test_a_type_lists_its_loadouts_with_their_pylons(self) -> None:
        answer = list_payloads("MiG-31")
        by_name = {p["name"]: p["pylons"] for p in answer["payloads"]}
        assert by_name["R-40T*2,R-33*4"][1] == "{5F26DBC2-FB43-4153-92DE-6BBCE26CB0FF}"

    def test_without_a_type_it_lists_the_types(self) -> None:
        types = list_payloads()["types"]
        assert {"MiG-29S", "Su-27", "Su-30", "MiG-31", "Su-24M", "Tu-22M3", "F-15E"} <= set(types)

    def test_a_type_without_loadouts_is_refused_naming_those_that_have_some(self) -> None:
        with pytest.raises(ValueError, match="MiG-31"):
            list_payloads("SpitfireLFMkIX")  # no loadout file in the install, module or not


def test_the_action_takes_one_id_or_a_list_of_ids_without_a_oneof_schema() -> None:
    from veaf_mission_mcp.actions import register_default_actions
    from veaf_mission_mcp.catalog import ActionCatalog

    catalog = ActionCatalog()
    register_default_actions(catalog)
    first, second = sorted(_short_ids())[:2]
    assert [e["id"] for e in catalog.run_action("describe_known_limitations", {"id": first})["limitations"]] == [first]
    both = catalog.run_action("describe_known_limitations", {"ids": [first, second]})["limitations"]
    assert {e["id"] for e in both} == {first, second}
    spec = next(s for s in catalog.list_catalog() if s.name == "describe_known_limitations")
    assert "oneOf" not in json.dumps(spec.parameters_schema)


def test_the_guide_has_every_new_mission_adapt_the_scaffold_first() -> None:
    """A 6.30.0 test mission kept the scaffold's presets, date, waypoints, warbirds and SKYNET: false.

    The checklist was in the guide, deep under a section written for an Open Training; it now comes
    right after the routing and names each file, Skynet included (FEAT-AI-ZERO-SETUP).
    """
    guide = describe_authoring_guide("all")["guide"]
    section = guide.index("## Right after `scaffold_mission` — every new mission")
    assert section < guide.index("## Always ground yourself in the oracle")
    checklist = guide[section : guide.index("## Always ground yourself in the oracle")]
    for item in ("presets.yaml", "versions.yaml", "waypoints.yaml", "dynamic-slot-templates.yaml", "SKYNET"):
        assert item in checklist, item


@pytest.mark.parametrize("kind", ["objective", "open-training", "persistent-campaign"])
@pytest.mark.parametrize("lang", ["fr", "en"])
def test_a_mission_prompt_names_no_skill_that_does_not_ship(kind: str, lang: str) -> None:
    """The plugin and its skill are gone: a prompt asking to load it sends the assistant nowhere."""
    prompt = _whole(kind, lang)
    assert "veaf-mission-editor:" not in prompt
    assert "describe_authoring_guide" in prompt


def test_the_parking_limitation_says_dynamic_slots_are_not_concerned() -> None:
    """FIX-MISSION-LANGUAGE-FOLLOWS-USER 02: listed by its id alone, `no-parking-data-outside-three-theatres`
    made an AI tell the user GermanyCW had "no parking places for the dynamic slots" — DCS places those
    players itself; the capture only serves the ground and runway starts of the flights the tools place.
    """
    entry = describe_known_limitations(id="ai-ground-start-needs-a-parking-capture")["limitations"][0]
    assert "dynamic slots" in entry["title"].lower()


@pytest.mark.parametrize("kind", ["objective", "open-training", "persistent-campaign"])
def test_an_english_prompt_builds_an_english_mission(kind: str) -> None:
    """FIX-MISSION-LANGUAGE-FOLLOWS-USER: the English prompts told the assistant to write the mission, its
    briefing and its README in French, and an English-speaking user got a French mission.
    """
    prompt = describe_mission_prompt(kind, "en", part="all")["prompt"]
    assert "mission.language: fr" not in prompt
    assert "in French" not in prompt
    assert "mission.language: en" in prompt


class TestListCountries:
    """FIX-OPENCODE-TEST-FINDINGS 03: the AI read dcs-countries.yaml out of the exe's unpacked files."""

    def test_finds_a_country_by_name_or_short_code(self) -> None:
        from veaf_mission_mcp.oracle import list_countries

        turkey = list_countries(name_contains="turk")["countries"]
        assert [(c["id"], c["name"]) for c in turkey] == [(3, "Turkey")]
        assert any(c["name"] == "USA" for c in list_countries(name_contains="usa")["countries"])

    def test_lists_them_all_in_id_order(self) -> None:
        from veaf_mission_mcp.oracle import list_countries

        ids = [c["id"] for c in list_countries()["countries"]]
        assert ids == sorted(ids) and len(ids) > 80

    def test_the_action_is_in_the_catalogue(self) -> None:
        from veaf_mission_mcp.server import CATALOG

        assert CATALOG.run_action("list_countries", {"name_contains": "syria"})["countries"][0]["name"] == "Syria"


class TestNoShellParsing:
    """FIX-OPENCODE-TEST-FINDINGS 08: "open the built .miz and check" sent the AI to unzip it in PowerShell."""

    def test_the_guide_forbids_reading_a_mission_through_a_shell(self) -> None:
        guide = describe_authoring_guide("all")["guide"]
        assert "never through a shell" in guide
        assert "inspect_built_mission" in guide

    @pytest.mark.parametrize(
        "name",
        [
            "authoring-guide.md",
            "mission-prompts/new-objective-mission.en.md",
            "mission-prompts/new-objective-mission.fr.md",
            "mission-prompts/new-open-training-mission.en.md",
            "mission-prompts/new-open-training-mission.fr.md",
        ],
    )
    def test_nothing_asks_to_open_a_miz_by_hand(self, name: str) -> None:
        text = (_MCP_DATA / name).read_text(encoding="utf-8").lower()
        for phrase in ("open the built `.miz`", "open the produced `.miz`", "ouvre le `.miz`", "veaf_libs/data/"):
            assert phrase not in text, phrase
        assert "inspect_built_mission" in text


@pytest.mark.parametrize(
    ("lang", "doctrine", "level"),
    [
        ("en", "Flown as the aircraft is flown", "The level of the opposition"),
        ("fr", "Volé comme l'appareil se vole", "Le niveau de l'opposition"),
    ],
)
def test_the_objective_prompt_plans_the_route_and_asks_the_level(lang: str, doctrine: str, level: str) -> None:
    """FIX-COWORK-SESSION-FINDINGS 09 and 10: the route designed after the aircraft, two candidates measured."""
    scenario = _whole("objective", lang)
    assert doctrine in scenario and level in scenario
    assert "**two**" in scenario or "**deux**" in scenario
    build = _whole("objective", lang, "build")
    assert "set_route" in build and "`basemap: topo`" in build and "password-hash" in build


@pytest.mark.parametrize("module_id", ["CTLD", "ctld", "CSAR", "AIEN", "STTS", "TUM", "MIST"])
def test_describe_module_knows_the_community_scripts(module_id: str) -> None:
    """FEAT-OBJECTIVE-MISSION-V2 10: `describe_module CTLD` answered unknown."""
    result = describe_module(module_id)
    assert (result["known"], result["kind"], result["id"]) == (True, "community", module_id.upper())
    page = Path(__file__).parents[3] / result["doc_page"].split("#")[0]
    assert page.is_file()


def test_describe_module_reports_a_community_script_enabled(tmp_path: Path) -> None:
    path = tmp_path / "mission.yaml"
    path.write_text("modules:\n  CTLD:\n    enabled: true\n", encoding="utf-8")
    assert describe_module("ctld", mission_yaml_path=path)["enabled"] is True


def test_describe_module_reads_a_lower_case_key_and_a_community_default(tmp_path: Path) -> None:
    """pr-code-review of #1208: Foothold's scaffold writes `ctld: false`; an unlisted script runs by its default."""
    path = tmp_path / "mission.yaml"
    path.write_text("modules:\n  ctld: false\n", encoding="utf-8")
    assert describe_module("CTLD", mission_yaml_path=path)["enabled"] is False
    assert describe_module("CSAR", mission_yaml_path=path)["enabled"] is True
    assert describe_module("TUM", mission_yaml_path=path)["enabled"] is False


def test_describe_module_says_a_veaf_module_is_one() -> None:
    assert describe_module("QRA")["kind"] == "veaf"


#: What "Marteau du Golan" did by hand, as the objective prompt now asks it (FEAT-OBJECTIVE-MISSION-V2 01):
#: the part that must carry each rule, and the words that say it in each language.
_MARTEAU_RULES = {
    "fr": [
        ("scenario", "le renseignement s'attend à"),
        ("scenario", "create_cap_mission"),
        ("scenario", "hors de l'opération"),
        ("scenario", "mots-codes"),
        ("scenario", "Le Mission Maker n'est pas un pilote"),
        ("build", "docs/briefing-contenu.md"),
        ("build", "avant d'appeler `build_mission_briefing`"),
        ("build", "docs/fiche-mission-maker.md"),
        ("build", "chemin exact"),
        ("build", "n'a pas sa propre commande « Désactiver »"),
        ("build", "unités posées dans le bâti"),
        ("build", "code_words"),
        ("build", "recon_folder"),
        ("build", "menu_name"),
    ],
    "en": [
        ("scenario", "intelligence expects"),
        ("scenario", "create_cap_mission"),
        ("scenario", "outside the operation"),
        ("scenario", "Code words"),
        ("scenario", "The Mission Maker is no pilot"),
        ("build", "docs/briefing-contenu.md"),
        ("build", "before calling `build_mission_briefing`"),
        ("build", "docs/fiche-mission-maker.md"),
        ("build", "exact path"),
        ("build", 'has no "Deactivate" command of its own'),
        ("build", "units placed in buildings"),
        ("build", "code_words"),
        ("build", "recon_folder"),
        ("build", "menu_name"),
    ],
}


@pytest.mark.parametrize("lang", ["fr", "en"])
def test_the_objective_prompt_carries_what_marteau_du_golan_did_by_hand(lang: str) -> None:
    parts = {
        "scenario": _whole("objective", lang),
        "build": _whole("objective", lang, "build"),
    }
    missing = [words for part, words in _MARTEAU_RULES[lang] if words not in parts[part]]
    assert missing == []


def test_the_guide_says_an_operation_zone_has_no_deactivate_of_its_own() -> None:
    """FEAT-OBJECTIVE-MISSION-V2 07: what the Mission Maker may switch off alone stays outside the operation."""
    guide = describe_authoring_guide("all")["guide"]
    assert 'has no "Deactivate" command of its own' in guide
    assert "outside the operation" in guide


#: FEAT-MISSION-WIND-CHECK ticket 04 d: the old helicopter rule spoke of the DCS setting, which blows 2.1
#: times stronger 300-600 m above the ground; the rule now speaks of the simulated wind.
_SETTING_WIND_RULES = ("10 kt or less at the surface", "10 kt au plus au sol")


@pytest.mark.parametrize(("kind", "lang"), [(k, la) for k in ("objective", "open-training") for la in ("fr", "en")])
def test_the_helicopter_rule_speaks_of_the_simulated_wind(kind: str, lang: str) -> None:
    prompt = "\n".join(
        _whole(kind, lang, part) if part else _whole(kind, lang)
        for part in ((None, "build") if kind == "objective" else (None,))
    )
    assert not [rule for rule in _SETTING_WIND_RULES if rule in prompt]
    assert "20 kt" in prompt and "600 m" in prompt
    assert "mission-check" in prompt


def test_the_guide_s_helicopter_rule_speaks_of_the_simulated_wind() -> None:
    guide = describe_authoring_guide("all")["guide"]
    assert not [rule for rule in _SETTING_WIND_RULES if rule in guide]
    assert "simulated_wind" in guide and "20 kt" in guide and "mission-check" in guide


@pytest.mark.parametrize("lang", ["fr", "en"])
def test_the_persistent_campaign_prompt_names_only_actions_that_exist(lang: str) -> None:
    """FEAT-PERSISTENT-CAMPAIGN-AI 03: an action the prompt names and the catalogue lacks sends the AI nowhere."""
    import re

    from veaf_mission_mcp.actions import register_default_actions
    from veaf_mission_mcp.catalog import ActionCatalog

    catalog = ActionCatalog()
    register_default_actions(catalog)
    known = {spec.name for spec in catalog.list_catalog()} | {"capabilities"}
    prompt = _whole("persistent-campaign", lang)
    named = set(re.findall(r"`([a-z]+(?:_[a-z]+)+)`", prompt))
    actions = {
        name
        for name in named
        if name.split("_")[0]
        in {"campaign", "describe", "read", "edit", "list", "resolve", "scaffold", "validate", "build", "inspect"}
    }
    assert {"campaign_init", "campaign_validate", "campaign_next", "edit_mission_file"} <= actions
    assert actions <= known


@pytest.mark.usefixtures("compact")
def test_the_compact_profile_lists_loadouts_by_name() -> None:
    """Run 7: the MiG-29A's loadouts were 6 424 characters of CLSIDs; create_qra takes a loadout by its name."""
    payloads = list_payloads("MiG-29A")["payloads"]
    assert all(isinstance(name, str) for name in payloads)
    assert "R-73*2,R-60M*2,R-27R*2" in payloads


def test_the_standard_profile_lists_loadouts_with_their_pylons() -> None:
    assert "pylons" in list_payloads("MiG-29A")["payloads"][0]


@pytest.mark.parametrize(
    ("alias", "carrier"),
    [
        ("-sa8", "Osa 9A33 ln"),
        ("sa6", "Kub 1S91 str"),
        ("-armor", "T-72B"),
        ("-aaa", "ZSU-23-4 Shilka"),
        ("-shilka", "ZSU-23-4 Shilka"),
    ],
)
def test_an_alias_s_carrier_is_of_the_class_it_spawns(alias: str, carrier: str) -> None:
    from veaf_mission_mcp.oracle import alias_carrier_type

    assert alias_carrier_type(alias) == carrier


class TestGuideExamplesAreNotToReplay:
    """FIX-MCP-REPLAY-FINDINGS 01: a local model replayed the guide's example mission as it stood (Beslan, 2024-06-10)."""

    #: A call parameter that names the mission's folder, place, name or date: its value must be a placeholder.
    _PARAMETER = re.compile(
        r'"(?P<key>mission_path|target_folder|target|folder_path|miz_path|mission_yaml_path|theatre|query|mission_name'
        r'|date|start_time|sortie|zone_name)": "(?P<value>[^"]*)"'
    )

    def _texts(self) -> dict[str, str]:
        texts = {"guide": describe_authoring_guide("all")["guide"]}
        for kind in ("objective", "open-training", "persistent-campaign"):
            for lang in ("en", "fr"):
                texts[f"{kind}.{lang}"] = describe_mission_prompt(kind, lang, part="all")["prompt"]
        return texts

    def test_no_example_names_a_real_looking_mission_folder(self) -> None:
        for name, text in self._texts().items():
            assert not re.search(r"[A-Za-z]:\\?[A-Za-z]", text), f"{name} writes a drive path"

    def test_a_call_example_carries_placeholders_for_what_the_user_decides(self) -> None:
        for name, text in self._texts().items():
            for match in self._PARAMETER.finditer(text):
                value = match["value"]
                assert value.startswith("<") or "<" in value or value == "...", (
                    f"{name}: {match['key']} is {value!r}, an example the model would replay: write a <placeholder>"
                )

    #: A call parameter of the guide that a mission decides (its side's country, a unit type, a code): a placeholder, or
    #: one of these values, which stay valid on any map (FIX-MCP-LIST-CATALOG-COMPACT-CAP 02). The DCS default sides'
    #: countries (the tool adds one to its coalition when absent), DCS core types, the shipped plan's tanker, and the
    #: JTAC code with the frequency CTLD derives from it.
    _VALID_ANYWHERE = {
        "country_name": {"USA", "Russia"},
        "country_id": {"0", "2"},
        "type": {"MiG-29A", ".Command Center"},
        "unit_type": {"MiG-29A", "KC135MPRS"},
        "jtac": {"1511"},
        "freq": {"35.55"},
    }
    _MISSION_PARAMETER = re.compile(
        r'"(?P<key>template|era|language|country_name|country_id|type|unit_type|jtac|freq)": (?P<value>"[^"]*"|[0-9.]+)'
    )

    def test_a_guide_call_keeps_no_value_of_one_mission(self) -> None:
        """A replay copied Israel and a Merkava into a mission that had nothing to do with them."""
        guide = describe_authoring_guide("all")["guide"]
        found = list(self._MISSION_PARAMETER.finditer(guide))
        assert {match["key"] for match in found} >= {"language", "country_name", "type", "jtac"}
        for match in found:
            value = match["value"].strip('"')
            assert "<" in value or value in self._VALID_ANYWHERE.get(match["key"], set()), (
                f"guide: {match['key']} is {value!r}, a value of one mission: write a <placeholder>"
            )

    def test_the_recipe_sends_the_model_to_the_airfield_action_not_to_warehouses_yaml(self) -> None:
        recipe = describe_authoring_guide("recipe")["guide"]
        assert "list_airfield_aircraft" in recipe
        assert "leave `src/warehouses.yaml` alone" in recipe
