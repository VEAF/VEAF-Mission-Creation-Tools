"""Building the next mission of a campaign from its state (ticket 09)."""

from __future__ import annotations

import copy
import re
import shutil
from pathlib import Path
from typing import Any

import pytest
import yaml
from campaign_fixture import VALID
from campaign_fixture import mission_template as _template
from campaign_manager.briefing_prose import MissionPage
from campaign_manager.campaign_manager import initial_state, parse_campaign
from campaign_manager.campaign_worker import CAMPAIGN_FILE, STATE_FILE, CampaignWorker
from campaign_manager.models import CampaignDefinition, CampaignState
from campaign_manager.next_mission import (
    DATA_FILE,
    mission_data,
    mission_name,
    prepare_next_mission,
    strategic_situation,
)
from campaign_manager.radio_plan import RadioPlanWrite
from lua_runner import run_lua
from mission_tools.miz_tools import DcsMission
from typer.testing import CliRunner
from veaf_libs.blank_mission import generate_blank_mission
from veaf_libs.dcs_airdromes import airdrome_id_for_name
from veaf_libs.i18n import language, t
from veaf_libs.lua_config_generator import generate_config_lua
from veaf_libs.mission_validator import ERROR, WARNING
from veaf_mission_mcp.mission_folder import load_folder_mission
from veaf_mission_mcp.mission_settings import read_briefing, set_briefing

REPO = Path(__file__).resolve().parents[3]


def _campaign() -> CampaignDefinition:
    campaign, issues = parse_campaign(copy.deepcopy(VALID))
    assert campaign is not None, issues
    return campaign


def _airport(mission: DcsMission, name: str) -> dict[str, Any]:
    return mission.warehouses_content["airports"][airdrome_id_for_name("Caucasus", name)]


def _briefing(mission: DcsMission) -> str:
    """The situation text of the briefing, through the dictionary key when there is one."""
    text = mission.mission_content.get("descriptionText")
    dictionary = mission.dictionary_content or {}
    return str(dictionary.get(text, text))


# ---------------------------------------------------------------------------
# The data table
# ---------------------------------------------------------------------------


class TestTheDataTable:
    def test_it_carries_what_the_runtime_module_reads(self) -> None:
        campaign = _campaign()
        state = initial_state(campaign)
        state.mission = 2
        data = mission_data(campaign, state)
        assert (data["campaign"], data["mission"], data["missions"]) == ("Caucasus Front", 3, 8)
        assert (data["capture_seconds"], data["state_write_seconds"]) == (120, 60)
        assert data["objectives"] == [
            {"kind": "capture", "zones": ["Senaki"]},
            {"kind": "destroy", "zones": ["Gudauta depot"]},
        ]
        assert data["connections"] == [["Kobuleti", "Senaki"], ["Senaki", "Gudauta depot"]]
        assert data["sides"]["red"] == {"reserve": {"armor": 0, "air_defense": 0, "transport": 0}}

    def test_an_airfield_zone_is_placed_by_its_airbase_and_a_point_by_its_coordinates(self) -> None:
        data = mission_data(_campaign(), initial_state(_campaign()))
        senaki, depot = data["zones"][1], data["zones"][2]
        assert senaki["airbase"] == "Senaki-Kolkhi"
        assert "lat" not in senaki
        assert (depot["lat"], depot["lon"]) == (43.10, 40.58)
        assert depot["kind"] == "logistics"
        assert depot["garrison_list"] == ["sa8", "shilka", "T-72B"]
        assert depot["declared_side"] == "red"  # a side taking the zone draws its own

    def test_a_zone_carries_its_size_class_parameters_and_its_recorded_garrison(self) -> None:
        campaign = _campaign()
        state = initial_state(campaign)
        state.zones["Senaki"].garrison = [{"name": "g", "units": []}]
        senaki = mission_data(campaign, state)["zones"][1]
        assert senaki["size"] == {
            "size": 1,
            "defense": 5,
            "armor": 2,
            "long_range_sam": True,
            "medium_range_sam": False,
        }
        assert senaki["garrison"] == [{"name": "g", "units": []}]
        assert "garrison" not in mission_data(campaign, state)["zones"][0]


# ---------------------------------------------------------------------------
# The strategic briefing
# ---------------------------------------------------------------------------


class TestTheStrategicBriefing:
    def _state(self) -> tuple[CampaignDefinition, CampaignState]:
        campaign = _campaign()
        state = initial_state(campaign)
        state.mission = 1
        state.zones["Senaki"].owner = "neutral"
        state.zones["Gudauta depot"].garrison = [
            {"name": "g", "units": [{"type": "T-72B", "alive": True}, {"type": "T-72B", "alive": False}]}
        ]
        state.sides["red"].reserve = {"armor": 4, "air_defense": 1, "transport": 0}
        state.history = [
            {"mission": 1, "changes": [{"kind": "owner", "zone": "Senaki", "from": "red", "to": "neutral"}]}
        ]
        return campaign, state

    def test_it_says_the_front_the_last_mission_the_enemy_and_the_objectives(self) -> None:
        campaign, state = self._state()
        with language("en"):
            text = strategic_situation(campaign, state)
        assert text.splitlines() == [
            "STRATEGIC SITUATION — mission 2 of 8",
            "",
            "Held by blue: Kobuleti",
            "Held by red: Gudauta depot",
            "Neutral, open to capture: Senaki",
            "",
            "Since mission 1:",
            "- Senaki: red → neutral",
            "",
            "Enemy reserve: 4 armour, 1 air defence, 0 transport.",
            "- Gudauta depot: garrison at 50%",
            "",
            "Campaign objectives:",
            "[ ] capture Senaki",
            "[ ] destroy Gudauta depot",
            "7 mission(s) planned left, this one included.",
        ]

    def test_it_is_written_in_french_too(self) -> None:
        campaign, state = self._state()
        with language("fr"):
            text = strategic_situation(campaign, state)
        assert "SITUATION STRATÉGIQUE — mission 2 sur 8" in text
        assert "- Gudauta depot : garnison à 50 %" in text

    def test_a_garrison_not_drawn_yet_is_an_estimate(self) -> None:
        campaign = _campaign()
        with language("en"):
            text = strategic_situation(campaign, initial_state(campaign))
        assert "- Senaki: garrison strength unknown (estimated from intelligence)" in text
        assert "Since mission" not in text


# ---------------------------------------------------------------------------
# The mission folder
# ---------------------------------------------------------------------------


class TestTheMissionFolder:
    def test_the_first_run_copies_the_template_without_its_build_output(self, tmp_path: Path) -> None:
        _template(tmp_path)
        report = prepare_next_mission(_campaign(), initial_state(_campaign()), tmp_path, tmp_path / "m1")
        assert report.created
        assert report.mission == 1
        assert (tmp_path / "m1" / "src" / "mission" / "mission").is_file()
        assert not (tmp_path / "m1" / "build").exists()

    def test_every_campaign_airbase_goes_to_its_owner_and_a_neutral_one_offers_no_slot(self, tmp_path: Path) -> None:
        _template(tmp_path)
        campaign = _campaign()
        state = initial_state(campaign)
        state.zones["Senaki"].owner = "neutral"
        report = prepare_next_mission(campaign, state, tmp_path, tmp_path / "m1")
        assert report.airbases == ["Kobuleti", "Senaki-Kolkhi"]
        mission = load_folder_mission(tmp_path / "m1")
        assert (_airport(mission, "Kobuleti")["coalition"], _airport(mission, "Kobuleti")["dynamicSpawn"]) == (
            "BLUE",
            True,
        )
        senaki = _airport(mission, "Senaki-Kolkhi")
        assert (senaki["coalition"], senaki["dynamicSpawn"]) == ("NEUTRAL", False)

    def test_the_data_table_and_both_briefings_are_written(self, tmp_path: Path) -> None:
        _template(tmp_path)
        campaign = _campaign()
        prepare_next_mission(campaign, initial_state(campaign), tmp_path, tmp_path / "m1")
        data = yaml.safe_load((tmp_path / "m1" / DATA_FILE).read_text(encoding="utf-8"))
        assert data == mission_data(campaign, initial_state(campaign))
        assert "SITUATION STRATÉGIQUE" in (tmp_path / "m1" / "strategic-situation.fr.txt").read_text(encoding="utf-8")
        assert "STRATEGIC SITUATION" in (tmp_path / "m1" / "strategic-situation.en.txt").read_text(encoding="utf-8")

    def test_the_campaign_module_is_turned_on_and_the_rest_of_mission_yaml_kept(self, tmp_path: Path) -> None:
        _template(tmp_path)
        prepare_next_mission(_campaign(), initial_state(_campaign()), tmp_path, tmp_path / "m1")
        text = (tmp_path / "m1" / "mission.yaml").read_text(encoding="utf-8")
        assert "# the mission maker's comment, kept" in text
        mission_yaml = yaml.safe_load(text)
        assert mission_yaml["modules"]["CAMPAIGN"] == {"enabled": True, "data_file": DATA_FILE}
        assert mission_yaml["modules"]["UNITS"] is True
        assert mission_yaml["mission"] == {
            "name": "Campaign_Caucasus-Front_Mission_01_NoMizedit",
            "era": "MODERN",
            "silence_atc_on_all_airbases": True,
        }

    def test_a_second_run_refreshes_and_keeps_what_was_designed(self, tmp_path: Path) -> None:
        _template(tmp_path)
        campaign = _campaign()
        prepare_next_mission(campaign, initial_state(campaign), tmp_path, tmp_path / "m1")
        (tmp_path / "m1" / "src" / "designed.lua").write_text("-- Claude's work", encoding="utf-8")
        state = initial_state(campaign)
        state.zones["Kobuleti"].owner = "red"
        report = prepare_next_mission(campaign, state, tmp_path, tmp_path / "m1")
        assert not report.created
        assert (tmp_path / "m1" / "src" / "designed.lua").is_file()
        assert _airport(load_folder_mission(tmp_path / "m1"), "Kobuleti")["coalition"] == "RED"

    def test_a_second_run_completes_the_radio_plans_kinds_only(
        self, tmp_path: Path, monkeypatch: pytest.MonkeyPatch
    ) -> None:
        # the plan is written with the folder; a refresh only adds the `kind:` it lacks (review of PR #1462)
        from campaign_manager import next_mission

        calls: list[str] = []

        def write(campaign: CampaignDefinition, folder: Path, rear_bases: list[str]) -> RadioPlanWrite:
            calls.append("write")
            return RadioPlanWrite(written=True)

        monkeypatch.setattr(next_mission, "write_campaign_radio_plan", write)
        monkeypatch.setattr(next_mission, "complete_campaign_kinds", lambda campaign, folder: calls.append("kinds"))
        _template(tmp_path)
        campaign = _campaign()
        prepare_next_mission(campaign, initial_state(campaign), tmp_path, tmp_path / "m1")
        prepare_next_mission(campaign, initial_state(campaign), tmp_path, tmp_path / "m1")
        assert calls == ["write", "kinds"]

    def test_the_strategic_situation_is_the_missions_briefing(self, tmp_path: Path) -> None:
        # a mission built straight after `campaign next` flies with it, not with an empty briefing
        _template(tmp_path)
        campaign = _campaign()
        with language("fr"):
            prepare_next_mission(campaign, initial_state(campaign), tmp_path, tmp_path / "m1")
        assert _briefing(load_folder_mission(tmp_path / "m1")) == (
            tmp_path / "m1" / "strategic-situation.fr.txt"
        ).read_text(encoding="utf-8")

    def test_a_second_run_leaves_the_briefing_as_designed(self, tmp_path: Path) -> None:
        _template(tmp_path)
        campaign = _campaign()
        prepare_next_mission(campaign, initial_state(campaign), tmp_path, tmp_path / "m1")
        set_briefing(tmp_path / "m1", situation="Claude's narrative")
        prepare_next_mission(campaign, initial_state(campaign), tmp_path, tmp_path / "m1")
        assert _briefing(load_folder_mission(tmp_path / "m1")) == "Claude's narrative"

    # FIX-CAMPAIGN-NEXT-BRIEFING-REFRESH 01
    def test_a_refresh_says_which_fields_of_the_briefing_are_stale(self, tmp_path: Path) -> None:
        _template(tmp_path)
        campaign, page = _campaign(), MissionPage(title="La porte de Poti", tasks=())
        prepare_next_mission(campaign, initial_state(campaign), tmp_path, tmp_path / "m1", page=page)
        same = prepare_next_mission(campaign, initial_state(campaign), tmp_path, tmp_path / "m1", page=page)
        assert same.stale_briefing == []
        renamed = MissionPage(title="La porte de Khobi", tasks=())
        report = prepare_next_mission(campaign, initial_state(campaign), tmp_path, tmp_path / "m1", page=renamed)
        assert report.stale_briefing == ["sortie"]
        assert read_briefing(tmp_path / "m1")["sortie"] == "La porte de Poti"

    def test_a_refresh_in_another_language_is_not_stale(self, tmp_path: Path) -> None:
        _template(tmp_path)
        campaign = _campaign()
        with language("fr"):
            prepare_next_mission(campaign, initial_state(campaign), tmp_path, tmp_path / "m1")
        with language("en"):
            report = prepare_next_mission(campaign, initial_state(campaign), tmp_path, tmp_path / "m1")
        assert report.stale_briefing == []

    def test_a_refresh_told_to_writes_the_briefing_again(self, tmp_path: Path) -> None:
        _template(tmp_path)
        campaign = _campaign()
        prepare_next_mission(campaign, initial_state(campaign), tmp_path, tmp_path / "m1")
        written = read_briefing(tmp_path / "m1")["situation"]
        set_briefing(tmp_path / "m1", situation="An old text", red_task="Hold")
        report = prepare_next_mission(
            campaign, initial_state(campaign), tmp_path, tmp_path / "m1", refresh_briefing=True
        )
        assert report.stale_briefing == []
        assert read_briefing(tmp_path / "m1")["situation"] == written
        assert read_briefing(tmp_path / "m1")["red_task"] == "Hold"

    def test_a_missing_template_is_reported(self, tmp_path: Path) -> None:
        with pytest.raises(FileNotFoundError, match="template"):
            prepare_next_mission(_campaign(), initial_state(_campaign()), tmp_path, tmp_path / "m1")


# ---------------------------------------------------------------------------
# What a squadron's mission needs: its name, a silent ATC, the server's security
# (FIX-CAMPAIGN-MISSION-1-FINDINGS tickets 02, 08 and 10)
# ---------------------------------------------------------------------------


class TestTheMissionName:
    def test_it_names_the_campaign_the_mission_and_the_title_and_ends_in_the_marker(self) -> None:
        name = mission_name("Kolkhida", 2, "Couper le ravitaillement")
        assert name == "Campaign_Kolkhida_Mission_02_Couper-le-ravitaillement_NoMizedit"

    def test_without_a_title_there_is_no_title_part(self) -> None:
        assert mission_name("Kolkhida", 1, None) == "Campaign_Kolkhida_Mission_01_NoMizedit"

    def test_accents_spaces_and_punctuation_become_ascii_and_dashes(self) -> None:
        # the build keeps both in the file name, and an `é` in a server path already cost an SFTP glob
        name = mission_name("Front de l'Est", 12, "La porte de Poti — phase 1 !")
        assert name == "Campaign_Front-de-l-Est_Mission_12_La-porte-de-Poti-phase-1_NoMizedit"
        assert re.fullmatch(r"[A-Za-z0-9_-]+", name)

    def test_it_never_carries_icao_which_would_pick_a_weather_station(self) -> None:
        name = mission_name("ICAO", 3, "Toward ICAO")
        assert "icao_" not in name.lower()

    def test_campaign_next_writes_it_and_a_refresh_takes_the_title_written_since(self, tmp_path: Path) -> None:
        _template(tmp_path)
        campaign = _campaign()
        prepare_next_mission(campaign, initial_state(campaign), tmp_path, tmp_path / "m1")
        page = MissionPage(title="La porte de Poti", tasks=())
        report = prepare_next_mission(campaign, initial_state(campaign), tmp_path, tmp_path / "m1", page=page)
        expected = "Campaign_Caucasus-Front_Mission_01_La-porte-de-Poti_NoMizedit"
        assert report.name == expected
        assert yaml.safe_load((tmp_path / "m1" / "mission.yaml").read_text(encoding="utf-8"))["mission"]["name"] == (
            expected
        )


class TestTheSquadronSettings:
    def _mission_yaml(self, tmp_path: Path) -> dict[str, Any]:
        return yaml.safe_load((tmp_path / "m1" / "mission.yaml").read_text(encoding="utf-8"))

    def test_the_atc_is_silenced(self, tmp_path: Path) -> None:
        _template(tmp_path)
        prepare_next_mission(_campaign(), initial_state(_campaign()), tmp_path, tmp_path / "m1")
        assert self._mission_yaml(tmp_path)["mission"]["silence_atc_on_all_airbases"] is True

    def test_an_atc_left_on_on_purpose_is_kept(self, tmp_path: Path) -> None:
        _template(tmp_path)
        campaign = _campaign()
        prepare_next_mission(campaign, initial_state(campaign), tmp_path, tmp_path / "m1")
        text = (tmp_path / "m1" / "mission.yaml").read_text(encoding="utf-8")
        (tmp_path / "m1" / "mission.yaml").write_text(
            text.replace("silence_atc_on_all_airbases: true", "silence_atc_on_all_airbases: false"), encoding="utf-8"
        )
        prepare_next_mission(campaign, initial_state(campaign), tmp_path, tmp_path / "m1")
        assert self._mission_yaml(tmp_path)["mission"]["silence_atc_on_all_airbases"] is False

    def test_a_template_with_security_off_gives_a_mission_with_the_servers_security(self, tmp_path: Path) -> None:
        template = _template(tmp_path)
        (template / "mission.yaml").write_text(
            "mission:\n  name: m\nsecurity:\n  disabled: true\n  password_hashes:\n    - abc\n"
            "  password_mm_hashes:\n    - def\nmodules:\n  UNITS: true\n",
            encoding="utf-8",
        )
        report = prepare_next_mission(_campaign(), initial_state(_campaign()), tmp_path, tmp_path / "m1")
        assert report.security_restored
        assert "security" not in self._mission_yaml(tmp_path)
        assert self._mission_yaml(tmp_path)["modules"]["UNITS"] is True

    def test_a_template_without_security_settings_is_left_alone(self, tmp_path: Path) -> None:
        _template(tmp_path)
        report = prepare_next_mission(_campaign(), initial_state(_campaign()), tmp_path, tmp_path / "m1")
        assert not report.security_restored
        assert "security" not in self._mission_yaml(tmp_path)


# ---------------------------------------------------------------------------
# The build: veaf-config.lua carries the table, and the runtime module reads it
# ---------------------------------------------------------------------------


class TestTheBuild:
    def test_the_config_sets_the_data_table_before_initialising_the_module(self) -> None:
        data = mission_data(_campaign(), initial_state(_campaign()))
        lua = generate_config_lua(
            {"lua_modules": {"CAMPAIGN": {"enable": True, "data_file": DATA_FILE}}}, campaign_data=data
        )
        body = lua[lua.index("if veafCampaign then") :]
        assert body.index("veafCampaign.data = {") < body.index("veafCampaign.initialize()")
        assert "data_file" not in lua  # a build-time setting, not a runtime one

    def test_the_builder_reads_the_data_file_the_module_names(self, tmp_path: Path) -> None:
        """The wiring, not only the generator: mission.yaml's `modules:` reaches the builder as `lua_modules`."""
        from mission_builder_factory import make_worker

        (tmp_path / "src").mkdir()
        (tmp_path / DATA_FILE).write_text("campaign: C\nzones: []\n", encoding="utf-8")
        worker = make_worker(mission_folder=tmp_path)
        enabled = {"lua_modules": {"CAMPAIGN": {"enable": True, "data_file": DATA_FILE}}}
        assert worker._campaign_data(enabled) == {"campaign": "C", "zones": []}
        assert worker._campaign_data({"lua_modules": {"CAMPAIGN": {"enable": False, "data_file": DATA_FILE}}}) is None
        assert worker._campaign_data({"lua_modules": {}}) is None

    def test_a_missing_data_file_builds_without_the_campaign(self, tmp_path: Path) -> None:
        from mission_builder_factory import make_worker

        worker = make_worker(mission_folder=tmp_path)
        assert worker._campaign_data({"lua_modules": {"CAMPAIGN": {"enable": True, "data_file": DATA_FILE}}}) is None

    def test_without_data_the_module_is_still_initialised(self) -> None:
        lua = generate_config_lua({"lua_modules": {"CAMPAIGN": {"enable": True}}})
        assert "veafCampaign.initialize()" in lua
        assert "veafCampaign.data =" not in lua

    def test_the_runtime_module_starts_from_the_generated_table(self) -> None:
        """The table goes through the real generator and the real module, under the DCS mocks."""
        campaign = _campaign()
        state = initial_state(campaign)
        state.zones["Senaki"].garrison = [
            {"name": "Senaki garrison", "units": [{"type": "T-72B", "x": 1, "z": 2, "heading": 0, "alive": True}]}
        ]
        lua = generate_config_lua(
            {"lua_modules": {"CAMPAIGN": {"enable": True}}}, campaign_data=mission_data(campaign, state)
        )
        data_line = next(line for line in lua.splitlines() if "veafCampaign.data = " in line)
        src = (REPO / "src" / "scripts" / "veaf").as_posix()
        mocks = (REPO / "test" / "lua").as_posix()
        result = run_lua(
            f"""
dofile("{mocks}/dcs_mocks.lua")
for _, m in ipairs({{"veaf","veafI18n","veafScheduler","veafMath","veafGeo","veafMissionDb","veafDcsSpawner",
  "dcsUnits","veafUnits","veafCasMission","veafEventHandler","veafLive","veafCampaign"}}) do dofile("{src}/" .. m .. ".lua") end
Airbase.getByName = function(name) return {{ getPoint = function() return {{ x = 100, y = 0, z = 200 }} end }} end
veafCasMission.generateCasGroup = function() return {{}} end
{data_line.strip()}
assert(veafCampaign.initialize())
local senaki = veafCampaign.zones["Senaki"]
print(veafCampaign.data.mission, senaki.entry.x, senaki.entry.z, #veafCampaign.zoneList, veafCampaign.zones["Gudauta depot"].entry.x ~= nil)
"""
        )
        assert result.returncode == 0, result.stderr
        assert result.stdout.split() == ["1", "100", "200", "3", "true"]


# ---------------------------------------------------------------------------
# Worker and command
# ---------------------------------------------------------------------------


class TestTheWorker:
    def _folder(self, tmp_path: Path) -> Path:
        (tmp_path / CAMPAIGN_FILE).write_text(yaml.safe_dump(copy.deepcopy(VALID)), encoding="utf-8")
        _template(tmp_path)
        return tmp_path

    def test_next_builds_mission_one_in_its_sub_folder(self, tmp_path: Path) -> None:
        folder = self._folder(tmp_path)
        worker = CampaignWorker(folder)
        worker.init()
        issues, report = worker.next()
        assert issues == []
        assert report is not None
        assert report.folder == folder / "missions" / "mission-01" / "mission"
        assert (report.folder / DATA_FILE).is_file()

    def test_next_before_init_is_reported(self, tmp_path: Path) -> None:
        folder = self._folder(tmp_path)
        issues, report = CampaignWorker(folder).next()
        assert report is None
        assert [i.message for i in issues] == [t("campaign.issue.not_started", path=folder / STATE_FILE)]

    def test_a_missing_template_is_an_error_not_a_crash(self, tmp_path: Path) -> None:
        (tmp_path / CAMPAIGN_FILE).write_text(yaml.safe_dump(copy.deepcopy(VALID)), encoding="utf-8")
        worker = CampaignWorker(tmp_path)
        worker.init()
        issues, report = worker.next()
        assert report is None
        assert [i.level for i in issues] == [ERROR]

    def test_the_command(self, tmp_path: Path) -> None:
        import veaf_tools.commands  # noqa: F401
        from veaf_tools.app import app

        folder = self._folder(tmp_path)
        CampaignWorker(folder).init()
        result = CliRunner().invoke(app, ["campaign-next", str(folder)])
        assert result.exit_code == 0, result.output
        assert (folder / "missions" / "mission-01" / "mission" / DATA_FILE).is_file()

    def test_the_command_names_the_channels_a_full_radio_dropped(
        self, tmp_path: Path, monkeypatch: pytest.MonkeyPatch
    ) -> None:
        # the Israel build lost the tanker Lion's VHF channel to Akrotiri without a word (2026-12-21)
        import veaf_tools.commands  # noqa: F401
        from campaign_manager import next_mission
        from veaf_tools.app import app

        monkeypatch.setattr(
            next_mission,
            "write_campaign_radio_plan",
            lambda campaign, folder, rear_bases: RadioPlanWrite(written=True, dropped={"VHF": ["Lusty", "Lion"]}),
        )
        folder = self._folder(tmp_path)
        CampaignWorker(folder).init()
        result = CliRunner().invoke(app, ["campaign-next", str(folder)])
        assert result.exit_code == 0, result.output
        assert "Lusty, Lion" in " ".join(result.output.split())

    def test_next_writes_the_strategic_briefing_deck_next_to_the_mission(self, tmp_path: Path) -> None:
        folder = self._folder(tmp_path)
        worker = CampaignWorker(folder)
        worker.init()
        _, report = worker.next()
        assert report is not None
        assert report.deck == folder / "missions" / "mission-01" / "Caucasus-Front_mission-01_briefing-campagne.pptx"
        assert report.deck.is_file()

    def test_an_error_in_briefing_yaml_does_not_stop_the_next_mission(self, tmp_path: Path) -> None:
        folder = self._folder(tmp_path)
        (folder / "briefing.yaml").write_text("situation: 12\n", encoding="utf-8")
        worker = CampaignWorker(folder)
        worker.init()
        issues, report = worker.next()
        assert report is not None and report.deck is None
        assert issues and all(issue.level == WARNING for issue in issues)

    def test_a_deck_that_cannot_be_drawn_does_not_stop_the_next_mission(
        self, tmp_path: Path, monkeypatch: pytest.MonkeyPatch
    ) -> None:
        from campaign_manager import campaign_worker

        def full_disk(*args: Any, **kwargs: Any) -> None:
            raise OSError("no space left on device")

        monkeypatch.setattr(campaign_worker, "campaign_deck", full_disk)
        folder = self._folder(tmp_path)
        worker = CampaignWorker(folder)
        worker.init()
        issues, report = worker.next()
        assert report is not None and report.deck is None
        assert [issue.message for issue in issues] == [
            t("campaign.issue.deck_failed", error=OSError("no space left on device"))
        ]

    def test_the_briefing_command(self, tmp_path: Path) -> None:
        import veaf_tools.commands  # noqa: F401
        from veaf_tools.app import app

        folder = self._folder(tmp_path)
        CampaignWorker(folder).init()
        result = CliRunner().invoke(app, ["campaign-briefing", str(folder)])
        assert result.exit_code == 0, result.output
        assert (folder / "missions" / "mission-01" / "Caucasus-Front_mission-01_briefing-campagne.pptx").is_file()


class TestTheDcsBriefing:
    """2026-11-17: the sortie, the opening lines and the blue tasks were typed by hand, and lost with the folder."""

    def test_it_comes_from_briefing_yaml_then_the_facts(self) -> None:
        from campaign_manager.briefing_prose import BriefingProse, MissionPage, Titled
        from campaign_manager.next_mission import dcs_briefing

        campaign = _campaign()
        page = MissionPage(title="La porte de Poti", tasks=(Titled("Prendre Poti", ("Sécuriser le port.",)),))
        prose = BriefingProse(operation="Kolkhida", texts={"mission": {"mission": ("Reprendre Senaki.",)}})
        with language("fr"):
            fields = dcs_briefing(campaign, initial_state(campaign), page, prose)
        assert fields["sortie"] == "La porte de Poti"
        assert fields["blue_task"] == "1. Prendre Poti : Sécuriser le port."
        assert fields["situation"].startswith("OPÉRATION KOLKHIDA\nReprendre Senaki.\n\n")

    def test_without_briefing_yaml_the_facts_alone(self) -> None:
        from campaign_manager.next_mission import dcs_briefing, strategic_situation

        campaign = _campaign()
        state = initial_state(campaign)
        assert dcs_briefing(campaign, state, None, None) == {"situation": strategic_situation(campaign, state)}


class TestTheSupportModule:
    """2026-11-17: the AWACS and tankers are held by the SUPPORT module, configured from `dynamic.support`."""

    def test_the_campaign_turns_it_on_with_its_settings(self, tmp_path: Path) -> None:
        from campaign_manager.next_mission import enable_support_module

        mission_yaml = tmp_path / "mission.yaml"
        mission_yaml.write_text("modules:\n  MOVE: true\n", encoding="utf-8")
        assert enable_support_module(mission_yaml, {"support": {"assets": ["AWACS Magic"], "margin": 40000}})
        modules = yaml.safe_load(mission_yaml.read_text(encoding="utf-8"))["modules"]
        assert modules["SUPPORT"] == {"enabled": True, "assets": ["AWACS Magic"], "margin": 40000}
        assert modules["MOVE"] is True

    def test_no_asset_no_module(self, tmp_path: Path) -> None:
        from campaign_manager.next_mission import enable_support_module

        mission_yaml = tmp_path / "mission.yaml"
        mission_yaml.write_text("modules: {}\n", encoding="utf-8")
        assert not enable_support_module(mission_yaml, {})


class TestTheSkynetModule:
    """FEAT-CAMPAIGN-SKYNET 01: a persistent campaign's SAM sites run under Skynet, both sides, unless it says not."""

    def test_the_campaign_turns_it_on_for_both_sides(self, tmp_path: Path) -> None:
        from campaign_manager.next_mission import enable_skynet_module

        mission_yaml = tmp_path / "mission.yaml"
        mission_yaml.write_text("modules:\n  SKYNET: false\n  MOVE: true\n", encoding="utf-8")
        assert enable_skynet_module(mission_yaml, {})
        modules = yaml.safe_load(mission_yaml.read_text(encoding="utf-8"))["modules"]
        # the campaign declares each SAM group itself (ticket 03): no birth-event integration on top of it
        assert modules["SKYNET"] == {"enabled": True, "dynamic_spawn": False}
        assert modules["MOVE"] is True

    def test_the_generated_lua_initializes_it(self, tmp_path: Path) -> None:
        from campaign_manager.next_mission import enable_skynet_module

        mission_yaml = tmp_path / "mission.yaml"
        mission_yaml.write_text("modules: {}\n", encoding="utf-8")
        enable_skynet_module(mission_yaml, {})
        from mission_builder.mission_builder_worker import _normalize_mission_yaml

        normalized = _normalize_mission_yaml(yaml.safe_load(mission_yaml.read_text(encoding="utf-8")))
        lua = generate_config_lua(normalized)
        assert "veafSkynet.DynamicSpawn = false" in lua
        assert "veafSkynet.initialize(false, false, false, false)" in lua

    def test_a_campaign_that_turns_it_off_keeps_it_off(self, tmp_path: Path) -> None:
        from campaign_manager.next_mission import enable_skynet_module

        mission_yaml = tmp_path / "mission.yaml"
        mission_yaml.write_text("modules:\n  SKYNET: false\n", encoding="utf-8")
        assert not enable_skynet_module(mission_yaml, {"skynet": {"enabled": False}})
        assert yaml.safe_load(mission_yaml.read_text(encoding="utf-8"))["modules"]["SKYNET"] is False


class TestAPersistentCampaignsConditions:
    """David, 2026-11-17: the server's MizEdit gives a persistent campaign its real weather at each load."""

    def test_its_name_carries_no_nomizedit(self) -> None:
        from campaign_manager.next_mission import mission_name

        assert mission_name("Northern Syria", 1, "Bouclier", fixed_conditions=False) == (
            "Campaign_Northern-Syria_Mission_01_Bouclier"
        )
        assert mission_name("Northern Syria", 1, "Bouclier").endswith("_NoMizedit")

    def test_with_axes_and_no_mission_page_its_title_is_the_operation(self) -> None:
        from campaign_manager.briefing_prose import BriefingProse, MissionPage, Titled
        from campaign_manager.next_mission import mission_title

        prose = BriefingProse(operation="Bouclier de l'Oronte", axes=(Titled("Couper", ()),))
        assert mission_title("persistent", None, prose) == "Bouclier de l'Oronte"
        assert mission_title("persistent", MissionPage(title="Jour 1", tasks=()), prose) == "Jour 1"
        assert mission_title("episodic", None, prose) is None
        assert mission_title("persistent", None, None) is None


class TestAPersistentDcsBriefing:
    """2026-11-17: the situation, the axes of effort, the kneeboard for the rest; no objectives of the day."""

    def test_campaign_next_hands_an_axes_only_briefing_yaml_on(
        self, tmp_path: Path, monkeypatch: pytest.MonkeyPatch
    ) -> None:
        # found on the Syria campaign: with `axes:` and no mission page, campaign next dropped briefing.yaml,
        # so the mission lost its title and its DCS briefing its axes
        from campaign_manager import next_mission

        raw = copy.deepcopy(VALID)
        raw["campaign"].update({"mode": "persistent", "objectives": []})
        (tmp_path / CAMPAIGN_FILE).write_text(yaml.safe_dump(raw), encoding="utf-8")
        (tmp_path / "briefing.yaml").write_text(
            yaml.safe_dump({"operation": "Bouclier", "axes": [{"title": "Couper le réseau", "text": "Saraqib."}]}),
            encoding="utf-8",
        )
        _template(tmp_path)
        written: dict[str, Any] = {}
        monkeypatch.setattr(next_mission, "set_briefing", lambda _folder, **texts: written.update(texts))
        worker = CampaignWorker(tmp_path, tile_cache=tmp_path, tile_fetch=lambda _url: None)
        worker.init()
        _, report = worker.next()
        assert report is not None
        mission_yaml = (report.folder / "mission.yaml").read_text(encoding="utf-8")
        assert "Campaign_Caucasus-Front_Mission_01_Bouclier" in mission_yaml
        assert written["blue_task"] == "1. Couper le réseau"
        # FEAT-CAMPAIGN-SKYNET 01: a persistent campaign's mission starts Skynet
        assert yaml.safe_load(mission_yaml)["modules"]["SKYNET"] == {"enabled": True, "dynamic_spawn": False}

    def test_a_changed_briefing_yaml_warns_then_is_written_on_demand(self, tmp_path: Path) -> None:
        # FIX-CAMPAIGN-NEXT-BRIEFING-REFRESH: renamed « Le Rameau d'Olivier », the mission kept the old operation name
        raw = copy.deepcopy(VALID)
        raw["campaign"].update({"mode": "persistent", "objectives": []})
        (tmp_path / CAMPAIGN_FILE).write_text(yaml.safe_dump(raw), encoding="utf-8")
        prose_file = tmp_path / "briefing.yaml"
        axes = [{"title": "Couper le réseau", "text": "Saraqib."}]
        prose_file.write_text(yaml.safe_dump({"operation": "Bouclier", "axes": axes}), encoding="utf-8")
        _template(tmp_path)
        worker = CampaignWorker(tmp_path, tile_cache=tmp_path, tile_fetch=lambda _url: None)
        worker.init()

        def stale(refresh: bool = False) -> bool:
            issues, report = worker.next(refresh_briefing=refresh)
            assert report is not None, issues
            return any("--refresh-briefing" in issue.message for issue in issues)

        assert not stale()
        assert not stale()
        folder = tmp_path / "missions" / "mission-01" / "mission"
        prose_file.write_text(yaml.safe_dump({"operation": "Rameau", "axes": axes}), encoding="utf-8")
        assert stale()
        assert read_briefing(folder)["sortie"] == "Bouclier"
        assert not stale(refresh=True)
        assert read_briefing(folder)["sortie"] == "Rameau"
        assert not stale()

        # a broken briefing.yaml rewrites nothing, and is not taken for a stale briefing
        prose_file.write_text("situation: 12\n", encoding="utf-8")
        assert not stale()
        issues, report = worker.next(refresh_briefing=True)
        assert report is None
        assert any("situation" in issue.message for issue in issues)
        assert read_briefing(folder)["sortie"] == "Rameau"

    def test_situation_axes_and_the_kneeboard(self) -> None:
        from campaign_manager.briefing_prose import BriefingProse, Titled
        from campaign_manager.next_mission import dcs_briefing

        raw = copy.deepcopy(VALID)
        raw["campaign"].update({"mode": "persistent", "objectives": []})
        campaign, _ = parse_campaign(raw)
        assert campaign is not None
        prose = BriefingProse(operation="Bouclier", axes=(Titled("Couper le réseau", ("Prendre Saraqib.",)),))
        with language("fr"):
            fields = dcs_briefing(campaign, initial_state(campaign), None, prose)
        assert fields["sortie"] == "Bouclier"
        assert fields["blue_task"] == "1. Couper le réseau"
        assert fields["situation"].startswith("OPÉRATION BOUCLIER")
        assert "voir la planchette" in fields["situation"]
        assert "Mission" not in fields["situation"]
