"""The ``mapResource`` entries of the removed v5 triggers go with them (FIX-CONVERT-V5-CHANNEL defect 7)."""

from __future__ import annotations

from pathlib import Path

from mission_builder.mission_builder_worker import MissionBuilderWorker
from mission_tools.miz_tools import DcsMission


def _worker(folder: Path, mission_yaml: str = "", migrate_from_v5: bool = True) -> MissionBuilderWorker:
    (folder / "mission.yaml").write_text(mission_yaml, encoding="utf-8")
    worker = MissionBuilderWorker(
        mission_folder=folder, output_mission=folder / "out.miz", dynamic_mode=None, migrate_from_v5=migrate_from_v5
    )
    worker.dcs_mission = DcsMission(
        file_path=Path("dummy.miz"),
        mission_content={
            "trig": {
                "conditions": {
                    1: 'return(c_predicate(getValueDictByKey("DictKey_ActionText_10601")) )',
                    2: "return(c_time_after(5))",
                },
                "actions": {
                    1: 'a_do_script_file(getValueResourceByKey("DictKey_ActionText_10202"));'
                    'a_do_script_file(getValueResourceByKey("DictKey_ActionText_10205"));'
                    'a_do_script_file(getValueResourceByKey("DictKey_ActionText_10207"));'
                    'a_out_sound(getValueResourceByKey("ResKey_shared"));',
                    2: 'a_out_sound(getValueResourceByKey("ResKey_shared"));'
                    'a_do_script_file(getValueResourceByKey("DictKey_ActionText_102"));',
                },
            },
            "trigrules": {1: {"actions": {1: {"file": "DictKey_ActionText_10202"}}}, 2: {"comment": "mine"}},
        },
        dictionary_content={"DictKey_ActionText_10601": "return false -- scripts"},
        map_resource_content={
            "DictKey_ActionText_10202": "mist.lua",
            "DictKey_ActionText_10205": "WeatherMark.lua",
            "DictKey_ActionText_10207": "Hercules_Cargo.lua",
            "DictKey_ActionText_102": "mine.lua",
            "ResKey_shared": "horn.ogg",
            "ResKey_unused": "spare.ogg",
        },
    )
    return worker


def test_only_what_the_removed_triggers_alone_used_goes(tmp_path: Path) -> None:
    worker = _worker(tmp_path)
    worker.clear_veaf_triggers()
    assert worker.dcs_mission is not None
    assert worker.dcs_mission.map_resource_content == {
        "DictKey_ActionText_102": "mine.lua",
        "ResKey_shared": "horn.ogg",
        "ResKey_unused": "spare.ogg",
    }
    assert list(worker.dcs_mission.mission_content["trigrules"]) == [2]


def test_the_scripts_v6_does_not_ship_are_reported(tmp_path: Path) -> None:
    worker = _worker(tmp_path)
    worker.clear_veaf_triggers()
    assert worker.v5_scripts_not_carried == ["WeatherMark.lua", "Hercules_Cargo.lua"]


def test_a_declared_custom_script_is_not_lost(tmp_path: Path) -> None:
    worker = _worker(tmp_path, "custom_scripts:\n  scripts:\n    - path: src/scripts/WeatherMark.lua\n")
    worker.clear_veaf_triggers()
    assert worker.v5_scripts_not_carried == ["Hercules_Cargo.lua"]


def test_nothing_is_touched_without_the_v5_migration(tmp_path: Path) -> None:
    worker = _worker(tmp_path, migrate_from_v5=False)
    worker.clear_veaf_triggers()
    assert worker.dcs_mission is not None
    assert len(worker.dcs_mission.map_resource_content) == 6
    assert worker.v5_scripts_not_carried == []
