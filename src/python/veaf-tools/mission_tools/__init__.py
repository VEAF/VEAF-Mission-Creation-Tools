"""
VEAF Mission Mission Tools Package

This package provides tools to work on VEAF mission files.
"""

from .aircraft_group_sort import (
    KIND_DYNAMIC_TEMPLATE,
    KIND_SPAWNABLE,
    SPAWNABLE_NAME_PREFIX,
    classify_aircraft_group,
)
from .mission_constants import (
    DCS_BRIDGE_ARTIFACT,
    DEFAULT_SCRIPTS_LOCATION,
    GENERATED_LUA_ARTIFACTS,
    SPAWN_DATA_ARTIFACT,
    VEAF_SCRIPTS_LOADING_DYNAMIC_COMMENT,
    VEAF_SCRIPTS_LOADING_STATIC_COMMENT,
    collect_files_from_globs,
    get_community_script_files,
    get_community_sound_files,
    get_generated_lua_artifacts,
    get_legacy_script_files,
    get_mission_data_files,
    get_mission_files_to_cleanup_on_extract,
    get_mission_script_files,
    get_optin_community_script_ids,
    get_retired_community_script_files,
    get_veaf_script_files,
    is_community_script_enabled_by_default,
    mission_scripts_referencing_mist,
)
from .miz_tools import (
    DcsMission,
    Group,
    create_miz,
    extract_miz,
    extract_resources,
    read_mission_folder,
    read_miz,
    write_miz,
)

__all__ = [
    "mission_scripts_referencing_mist",
    "classify_aircraft_group",
    "KIND_SPAWNABLE",
    "KIND_DYNAMIC_TEMPLATE",
    "SPAWNABLE_NAME_PREFIX",
    "read_miz",
    "read_mission_folder",
    "write_miz",
    "create_miz",
    "extract_miz",
    "extract_resources",
    "DcsMission",
    "Group",
    "DEFAULT_SCRIPTS_LOCATION",
    "GENERATED_LUA_ARTIFACTS",
    "SPAWN_DATA_ARTIFACT",
    "VEAF_SCRIPTS_LOADING_DYNAMIC_COMMENT",
    "VEAF_SCRIPTS_LOADING_STATIC_COMMENT",
    "DCS_BRIDGE_ARTIFACT",
    "get_generated_lua_artifacts",
    "get_community_script_files",
    "get_optin_community_script_ids",
    "is_community_script_enabled_by_default",
    "get_community_sound_files",
    "get_mission_data_files",
    "get_mission_script_files",
    "get_veaf_script_files",
    "get_mission_files_to_cleanup_on_extract",
    "get_legacy_script_files",
    "get_retired_community_script_files",
    "collect_files_from_globs",
]
