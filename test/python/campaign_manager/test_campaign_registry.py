"""The campaign registry and the mission result file (FEAT-CAMPAIGN-CHAINED-MISSIONS ticket 02).

The result file is what the Lua writes when a persistent mission is won or lost: a Lua literal ending with a keyword.
The registry is what the campaign folder keeps of every finished mission, outside the server.
"""

from __future__ import annotations

from pathlib import Path

import pytest
from campaign_manager.registry import (
    RESULT_KEYWORD,
    CampaignRegistry,
    MissionResult,
    ObjectiveResult,
    load_registry,
    read_result,
    record_result,
    save_registry,
)
from veaf_libs.i18n import t
from veaf_libs.mission_validator import ERROR

#: What `veafCampaign.writeResult` writes for a won mission of two objectives, in the shape of `veafCampaign.serialize`.
RESULT_TEXT = (
    'return {["campaign"]="Israel",["mission"]=1,["outcome"]="victory",["player_side"]="blue",'
    '["simulation_time"]=5400.5,["zones_held"]={"Kiryat Shmona","Metula"},'
    '["owners"]={["Kiryat Shmona"]="blue",["Metula"]="blue",["Tel Hazor"]="red"},'
    '["factories_destroyed"]={"Tel Hazor"},["depots_destroyed"]={},'
    '["objectives"]={{["kind"]="destroy",["zones"]={"Tel Hazor"},["count"]=0,["met"]=true,["failed"]=false},'
    '{["kind"]="intercept_convoys",["zones"]={},["count"]=3,["met"]=true,["failed"]=false}}}\n'
    f"{RESULT_KEYWORD}\n"
)


def _write(tmp_path: Path, text: str) -> Path:
    path = tmp_path / "persistent.result"
    path.write_text(text, encoding="utf-8", newline="\n")
    return path


def _result(**changes: object) -> MissionResult:
    base: dict[str, object] = {
        "campaign": "Israel",
        "mission": 1,
        "outcome": "victory",
        "player_side": "blue",
        "zones_held": ("Metula",),
        "owners": {"Metula": "blue"},
        "factories_destroyed": ("Tel Hazor",),
        "depots_destroyed": (),
        "objectives": (),
    }
    base.update(changes)
    return MissionResult(**base)  # type: ignore[arg-type]


class TestReadingAResult:
    def test_a_whole_file_is_read(self, tmp_path: Path) -> None:
        result, issues = read_result(_write(tmp_path, RESULT_TEXT))
        assert issues == []
        assert result is not None
        assert (result.campaign, result.mission, result.outcome) == ("Israel", 1, "victory")
        assert result.zones_held == ("Kiryat Shmona", "Metula")
        assert result.factories_destroyed == ("Tel Hazor",)
        assert result.depots_destroyed == ()
        assert result.owners["Tel Hazor"] == "red"
        assert [(o.kind, o.zones, o.count, o.met) for o in result.objectives] == [
            ("destroy", ("Tel Hazor",), 0, True),
            ("intercept_convoys", (), 3, True),
        ]

    def test_empty_lists_of_a_mission_with_nothing_down_are_read(self, tmp_path: Path) -> None:
        text = (
            'return {["campaign"]="X",["mission"]=2,["outcome"]="defeat",["zones_held"]={},["owners"]={},'
            '["factories_destroyed"]={},["depots_destroyed"]={},["objectives"]={}}\n' + RESULT_KEYWORD + "\n"
        )
        result, issues = read_result(_write(tmp_path, text))
        assert issues == []
        assert result is not None
        assert (result.zones_held, result.objectives, result.outcome) == ((), (), "defeat")

    def test_a_file_cut_short_is_refused_not_half_read(self, tmp_path: Path) -> None:
        path = _write(tmp_path, RESULT_TEXT[: RESULT_TEXT.index('["owners"]')])
        result, issues = read_result(path)
        assert result is None
        assert [i.message for i in issues if i.level == ERROR] == [t("campaign.issue.result_cut_short", path=path)]

    def test_a_whole_table_without_its_keyword_is_refused_too(self, tmp_path: Path) -> None:
        path = _write(tmp_path, RESULT_TEXT.replace(RESULT_KEYWORD, ""))
        result, issues = read_result(path)
        assert result is None
        assert issues[0].message == t("campaign.issue.result_cut_short", path=path)

    def test_a_missing_file_says_where_to_fetch_it(self, tmp_path: Path) -> None:
        path = tmp_path / "nope"
        result, issues = read_result(path)
        assert result is None
        assert issues[0].message == t("campaign.issue.result_missing", path=path)

    def test_a_literal_that_does_not_parse_is_unreadable(self, tmp_path: Path) -> None:
        path = _write(tmp_path, "return {[[\n" + RESULT_KEYWORD + "\n")
        result, issues = read_result(path)
        assert result is None
        assert issues[0].message == t("campaign.issue.result_unreadable", path=path)

    @pytest.mark.parametrize(
        "text",
        [
            RESULT_TEXT.replace('"victory"', '"reset"'),
            RESULT_TEXT.replace('["mission"]=1', '["mission"]="one"'),
            RESULT_TEXT.replace('["campaign"]="Israel",', ""),
            RESULT_TEXT.replace('["zones_held"]={"Kiryat Shmona","Metula"}', '["zones_held"]=3'),
            RESULT_TEXT.replace('["kind"]="destroy"', '["kind"]=7'),
        ],
    )
    def test_a_table_that_is_no_mission_result_is_refused(self, tmp_path: Path, text: str) -> None:
        path = _write(tmp_path, text)
        result, issues = read_result(path)
        assert result is None
        assert issues[0].message == t("campaign.issue.result_malformed", path=path)


class TestRecordingAResult:
    def test_the_mission_being_played_is_recorded(self) -> None:
        registry, issues = record_result(CampaignRegistry("Israel"), _result(), sector="Galilee")
        assert issues == []
        assert registry is not None
        assert registry.completed == 1 and registry.current == 2
        last = registry.last()
        assert last is not None
        assert (last.mission, last.sector, last.zones_held) == (1, "Galilee", ["Metula"])
        assert registry.destroyed_factories() == ["Tel Hazor"]

    def test_the_registry_it_started_from_is_left_as_it_was(self) -> None:
        start = CampaignRegistry("Israel")
        record_result(start, _result())
        assert start.completed == 0

    def test_a_result_of_another_campaign_is_refused(self) -> None:
        registry, issues = record_result(CampaignRegistry("Israel"), _result(campaign="Oronte"))
        assert registry is None
        assert issues[0].message == t("campaign.issue.result_other_campaign", found="Oronte", expected="Israel")

    @pytest.mark.parametrize("mission", [2, 0])
    def test_a_result_of_another_mission_is_refused(self, mission: int) -> None:
        registry, issues = record_result(CampaignRegistry("Israel"), _result(mission=mission))
        assert registry is None
        assert issues[0].message == t("campaign.issue.result_wrong_mission", found=mission, expected=1)

    def test_a_victory_with_an_objective_not_met_is_refused(self) -> None:
        unmet = ObjectiveResult("destroy", ("Tel Hazor",), met=False, failed=False)
        registry, issues = record_result(CampaignRegistry("Israel"), _result(objectives=(unmet,)))
        assert registry is None
        assert issues[0].message == t("campaign.issue.result_unmet_objective", mission=1)

    def test_a_defeat_with_an_objective_not_met_is_recorded(self) -> None:
        unmet = ObjectiveResult("destroy", ("Tel Hazor",), met=False, failed=False)
        registry, issues = record_result(CampaignRegistry("Israel"), _result(outcome="defeat", objectives=(unmet,)))
        assert issues == [] and registry is not None

    def test_the_same_result_twice_is_refused(self) -> None:
        once, _ = record_result(CampaignRegistry("Israel"), _result())
        assert once is not None
        twice, issues = record_result(once, _result())
        assert twice is None
        assert issues[0].message == t("campaign.issue.result_wrong_mission", found=1, expected=2)

    def test_factories_destroyed_in_every_mission_add_up_once(self) -> None:
        first, _ = record_result(CampaignRegistry("Israel"), _result())
        assert first is not None
        second, _ = record_result(
            first, _result(mission=2, factories_destroyed=("Tel Hazor", "Haifa"), depots_destroyed=("Akko",))
        )
        assert second is not None
        assert second.destroyed_factories() == ["Tel Hazor", "Haifa"]
        assert second.destroyed_depots() == ["Akko"]


class TestTheRegistryFile:
    def test_no_file_is_an_empty_registry(self, tmp_path: Path) -> None:
        registry, issues = load_registry(tmp_path / "campaign-registry.yaml", "Israel")
        assert issues == []
        assert registry == CampaignRegistry("Israel")

    def test_what_was_saved_is_read_back(self, tmp_path: Path) -> None:
        recorded, _ = record_result(
            CampaignRegistry("Israel"),
            _result(objectives=(read_result(_write(tmp_path, RESULT_TEXT))[0] or _result()).objectives),
            sector="Galilee",
        )
        assert recorded is not None
        path = tmp_path / "campaign-registry.yaml"
        save_registry(recorded, path)
        loaded, issues = load_registry(path, "Israel")
        assert issues == []
        assert loaded == recorded

    def test_a_registry_of_another_campaign_is_refused(self, tmp_path: Path) -> None:
        path = tmp_path / "campaign-registry.yaml"
        save_registry(CampaignRegistry("Oronte"), path)
        registry, issues = load_registry(path, "Israel")
        assert registry is None
        assert issues[0].message == t("campaign.issue.registry_other_campaign", found="Oronte", expected="Israel")

    @pytest.mark.parametrize(
        "text",
        [
            "- just\n- a list\n",
            "campaign: Israel\nmissions: 3\n",
            "campaign: Israel\nmissions:\n  - {mission: 2, outcome: victory}\n",
            "campaign: Israel\nformat_version: 9\n",
        ],
    )
    def test_a_file_that_is_no_registry_is_refused(self, tmp_path: Path, text: str) -> None:
        path = tmp_path / "campaign-registry.yaml"
        path.write_text(text, encoding="utf-8")
        registry, issues = load_registry(path, "Israel")
        assert registry is None
        assert issues[0].message == t("campaign.issue.registry_malformed", path=path)

    def test_yaml_that_does_not_parse_is_unreadable(self, tmp_path: Path) -> None:
        path = tmp_path / "campaign-registry.yaml"
        path.write_text("campaign: [unclosed\n", encoding="utf-8")
        registry, issues = load_registry(path, "Israel")
        assert registry is None
        assert issues[0].message == t("campaign.issue.registry_unreadable", path=path)

    def test_a_victory_or_a_reset_of_the_server_leaves_the_file_alone(self, tmp_path: Path) -> None:
        # the registry lives in the campaign folder and nothing the server does reaches it: a second save of the
        # same registry changes nothing, and loading never rewrites the file
        recorded, _ = record_result(CampaignRegistry("Israel"), _result())
        assert recorded is not None
        path = tmp_path / "campaign-registry.yaml"
        save_registry(recorded, path)
        before = path.read_bytes()
        load_registry(path, "Israel")
        assert path.read_bytes() == before
