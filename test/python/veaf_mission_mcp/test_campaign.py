"""The campaign actions of the MCP (FEAT-MULTI-MISSION-CAMPAIGN ticket 09)."""

from __future__ import annotations

import copy
from pathlib import Path

import pytest
import yaml
from campaign_fixture import PROSE, VALID
from campaign_manager.campaign_worker import CAMPAIGN_FILE, STATE_FILE, CampaignWorker
from veaf_libs.blank_mission import generate_blank_mission
from veaf_mission_mcp.actions import register_default_actions
from veaf_mission_mcp.campaign import campaign_apply, campaign_briefing, campaign_next, campaign_status
from veaf_mission_mcp.catalog import ActionCatalog
from veaf_mission_mcp.mission_settings import read_briefing, set_briefing


def _campaign_folder(tmp_path: Path) -> Path:
    (tmp_path / CAMPAIGN_FILE).write_text(yaml.safe_dump(copy.deepcopy(VALID)), encoding="utf-8")
    template = tmp_path / "template"
    for relative, content in generate_blank_mission("Caucasus").items():
        path = template / "src" / "mission" / relative
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_bytes(content)
    (template / "mission.yaml").write_text("mission:\n  name: m\n", encoding="utf-8")
    CampaignWorker(tmp_path).init()
    return tmp_path


def _state_file(folder: Path, mission: int = 1) -> Path:
    from luadata.io.write import write

    current = yaml.safe_load((folder / STATE_FILE).read_text(encoding="utf-8"))
    current["mission"] = mission
    current["zones"]["Senaki"]["owner"] = "blue"
    for zone in current["zones"].values():
        for key in [k for k, v in zone.items() if v is None]:
            del zone[key]
    path = folder / f"mission-{mission:02d}.state"
    write(str(path), current, prefix="return ")
    return path


def test_the_three_actions_run_through_the_catalog(tmp_path: Path) -> None:
    """The wiring, not the handlers: what Claude actually calls."""
    catalog = ActionCatalog()
    register_default_actions(catalog)
    folder = _campaign_folder(tmp_path)
    assert catalog.run_action("campaign_status", {"campaign_folder": str(folder)})["mission"] == 0
    applied = catalog.run_action(
        "campaign_apply", {"campaign_folder": str(folder), "state_file": str(_state_file(folder))}
    )
    assert applied["mission"] == 1
    assert catalog.run_action("campaign_next", {"campaign_folder": str(folder)})["mission"] == 2


def test_status_reads_the_campaign(tmp_path: Path) -> None:
    status = campaign_status(_campaign_folder(tmp_path))
    assert (status["campaign"], status["mission"], status["missions"], status["outcome"]) == (
        "Caucasus Front",
        0,
        8,
        "running",
    )
    assert status["zones"]["Senaki"] == {
        "owner": "red",
        "strength_percent": None,
        "kind": None,
        "neighbours": ["Kobuleti", "Gudauta depot"],
    }
    assert status["objectives"][0] == {"kind": "capture", "zones": ["Senaki"], "met": False}
    assert status["last_mission"] is None


def test_status_before_init_is_refused(tmp_path: Path) -> None:
    (tmp_path / CAMPAIGN_FILE).write_text(yaml.safe_dump(copy.deepcopy(VALID)), encoding="utf-8")
    with pytest.raises(ValueError, match="campaign init"):
        campaign_status(tmp_path)


def test_apply_then_status_tells_what_changed(tmp_path: Path) -> None:
    folder = _campaign_folder(tmp_path)
    result = campaign_apply(folder, _state_file(folder))
    assert result["mission"] == 1
    assert result["objectives"][0]["met"] is True
    assert any("Senaki" in change for change in result["changes"])
    assert result["debriefing"]["en"].startswith("DEBRIEFING — Caucasus Front, mission 1 of 8")
    status = campaign_status(folder)
    assert status["mission"] == 1
    assert status["last_mission"]["mission"] == 1


def test_apply_twice_is_refused(tmp_path: Path) -> None:
    folder = _campaign_folder(tmp_path)
    path = _state_file(folder)
    campaign_apply(folder, path)
    with pytest.raises(ValueError):
        campaign_apply(folder, path)


def test_next_returns_the_folder_and_both_briefings(tmp_path: Path) -> None:
    folder = _campaign_folder(tmp_path)
    result = campaign_next(folder)
    assert result["mission"] == 1
    assert result["created"] is True
    assert Path(result["folder"]) == folder / "missions" / "mission-01" / "mission"
    assert result["airbases"] == ["Kobuleti", "Senaki-Kolkhi"]
    assert "SITUATION STRATÉGIQUE" in result["strategic_situation"]["fr"]
    assert "STRATEGIC SITUATION" in result["strategic_situation"]["en"]
    assert Path(result["briefing_deck"]).name.endswith("_mission-01_briefing-campagne.pptx")
    assert Path(result["briefing_deck"]).is_file()


def test_the_briefing_action_runs_through_the_catalog(tmp_path: Path) -> None:
    catalog = ActionCatalog()
    register_default_actions(catalog)
    folder = _campaign_folder(tmp_path)
    (folder / "briefing.yaml").write_text(yaml.safe_dump(copy.deepcopy(PROSE), allow_unicode=True), encoding="utf-8")
    result = catalog.run_action("campaign_briefing", {"campaign_folder": str(folder)})
    assert Path(result["path"]).is_file()
    assert (result["prose"], result["map_offline"]) == (True, True)
    assert result["pages"] == 10
    assert "rules_of_engagement" in result["sections"]


def test_a_briefing_yaml_with_an_error_is_refused(tmp_path: Path) -> None:
    folder = _campaign_folder(tmp_path)
    (folder / "briefing.yaml").write_text("situation: 12\n", encoding="utf-8")
    with pytest.raises(ValueError, match="situation"):
        campaign_briefing(folder)


def test_next_without_a_template_is_refused(tmp_path: Path) -> None:
    folder = _campaign_folder(tmp_path)
    import shutil

    shutil.rmtree(folder / "template")
    with pytest.raises(ValueError, match="template"):
        campaign_next(folder)


def test_next_through_the_catalog_takes_tonights_players(tmp_path: Path) -> None:
    """FEAT-OPPOSITION-SCALES-WITH-PLAYERS: what Claude passes reaches mission.yaml."""
    catalog = ActionCatalog()
    register_default_actions(catalog)
    folder = _campaign_folder(tmp_path)
    result = catalog.run_action("campaign_next", {"campaign_folder": str(folder), "players": "5-7"})
    mission_yaml = yaml.safe_load((Path(result["folder"]) / "mission.yaml").read_text(encoding="utf-8"))
    assert mission_yaml["opposition"] == {"level": 7, "follow": "air_to_air", "players_coalition": "BLUE"}


def test_next_through_the_catalog_refreshes_a_stale_briefing(tmp_path: Path) -> None:
    """FIX-CAMPAIGN-NEXT-BRIEFING-REFRESH: an agent reads which fields are stale, and can write them."""
    catalog = ActionCatalog()
    register_default_actions(catalog)
    folder = str(_campaign_folder(tmp_path))
    created = catalog.run_action("campaign_next", {"campaign_folder": folder})
    set_briefing(Path(created["folder"]), situation="An old text")
    assert catalog.run_action("campaign_next", {"campaign_folder": folder})["stale_briefing"] == ["situation"]
    refreshed = catalog.run_action("campaign_next", {"campaign_folder": folder, "refresh_briefing": True})
    assert refreshed["stale_briefing"] == []
    assert read_briefing(Path(created["folder"]))["situation"] != "An old text"


def test_next_with_an_error_in_briefing_yaml_calls_nothing_stale(tmp_path: Path) -> None:
    """FIX-CAMPAIGN-NEXT-BRIEFING-REFRESH: the briefing is not compared without the prose it was written from."""
    folder = _campaign_folder(tmp_path)
    created = campaign_next(folder)
    set_briefing(Path(created["folder"]), situation="An old text")
    (folder / "briefing.yaml").write_text("situation: 12\n", encoding="utf-8")
    assert campaign_next(folder)["stale_briefing"] == []


def test_next_refuses_a_wrong_count_of_players(tmp_path: Path) -> None:
    with pytest.raises(ValueError, match="players"):
        campaign_next(_campaign_folder(tmp_path), "lots")


def test_the_descriptions_carry_the_sizing_rule() -> None:
    catalog = ActionCatalog()
    register_default_actions(catalog)
    assert "never a single fixed pair" in catalog.describe_action("create_qra").description
    assert "players" in catalog.describe_action("campaign_next").parameters_schema["properties"]


# --- campaign_init / campaign_validate (FEAT-PERSISTENT-CAMPAIGN-AI 01) --------------------------


def test_init_with_the_example_lays_it_down_and_starts_nothing(tmp_path: Path) -> None:
    from veaf_mission_mcp.campaign import campaign_init

    result = campaign_init(tmp_path / "Georgie", example="persistent")

    assert result == {"started": False, "copied": [str(tmp_path / "Georgie" / CAMPAIGN_FILE)]}
    assert not (tmp_path / "Georgie" / STATE_FILE).exists()


def test_init_without_example_starts_the_campaign(tmp_path: Path) -> None:
    from veaf_mission_mcp.campaign import campaign_init

    (tmp_path / CAMPAIGN_FILE).write_text(yaml.safe_dump(copy.deepcopy(VALID)), encoding="utf-8")
    result = campaign_init(tmp_path)

    assert result == {"started": True, "state_file": str(tmp_path / STATE_FILE), "warnings": []}
    assert (tmp_path / STATE_FILE).exists()


def test_init_refuses_with_the_tools_message(tmp_path: Path) -> None:
    from veaf_mission_mcp.campaign import campaign_init

    with pytest.raises(ValueError, match="campaign.yaml"):
        campaign_init(tmp_path)
    (tmp_path / CAMPAIGN_FILE).write_text("campaign: {}\n", encoding="utf-8")
    with pytest.raises(ValueError, match="campaign.yaml"):
        campaign_init(tmp_path, example="persistent")


def test_validate_reports_without_raising(tmp_path: Path) -> None:
    from veaf_mission_mcp.campaign import campaign_validate

    raw = copy.deepcopy(VALID)
    raw["campaign"]["era"] = "VIKING"
    (tmp_path / CAMPAIGN_FILE).write_text(yaml.safe_dump(raw), encoding="utf-8")
    result = campaign_validate(tmp_path)

    assert result["valid"] is False
    assert len(result["errors"]) == 1 and "VIKING" in result["errors"][0]


def test_validate_a_clean_campaign(tmp_path: Path) -> None:
    from veaf_mission_mcp.campaign import campaign_validate

    assert campaign_validate(_campaign_folder(tmp_path)) == {"valid": True, "errors": [], "warnings": []}


def test_init_and_validate_run_through_the_catalog(tmp_path: Path) -> None:
    """The wiring: what Claude actually calls, from the example to a started campaign."""
    catalog = ActionCatalog()
    register_default_actions(catalog)
    folder = tmp_path / "Georgie"
    laid = catalog.run_action("campaign_init", {"campaign_folder": str(folder), "example": "persistent"})
    assert laid["started"] is False
    checked = catalog.run_action("campaign_validate", {"campaign_folder": str(folder)})
    assert checked["errors"] == []
    started = catalog.run_action("campaign_init", {"campaign_folder": str(folder)})
    assert started["started"] is True
