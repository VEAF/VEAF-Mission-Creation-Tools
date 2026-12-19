"""
Worker module for the VEAF Mission Extractor Package.
"""

import shutil
import tempfile
from pathlib import Path

import yaml
from mission_tools import (
    DEFAULT_SCRIPTS_LOCATION,
    extract_miz,
    get_community_script_files,
    get_generated_lua_artifacts,
    get_legacy_script_files,
    get_mission_files_to_cleanup_on_extract,
    get_retired_community_script_files,
    get_veaf_script_files,
    read_miz,
    write_miz,
)
from veaf_libs.base_worker import BaseWorker
from veaf_libs.build_profiles import pipeline_step_enabled_anywhere
from veaf_libs.i18n import t
from veaf_libs.injected_groups import remove_build_injected_groups
from veaf_libs.logger import logger
from veaf_libs.progress import spinner_context
from warehouses_injector import record_editor_closures


class MissionExtractorWorker(BaseWorker):
    """
    Worker class that extracts a .miz mission file to a VEAF mission folder.
    """

    def __init__(
        self,
        mission_folder: Path,
        input_mission_path: Path,
        keep_community_scripts: bool = False,
        refresh: bool = False,
    ):
        """
        Initialize the worker with parameters for both use cases.

        Args:
            mission_folder: Destination VEAF mission folder.
            input_mission_path: The ``.miz`` to extract.
            keep_community_scripts: When True, do not strip the known community
                scripts (CTLD, CSAR, Skynet, …) — used when adopting a third-party
                mission whose own (possibly customized) copies must be preserved
                iso-functionally. Defaults to False (VEAF re-injects them).
            refresh: When True, overwrite scripts already present in
                ``src/scripts/`` with the freshly-extracted versions instead of
                keeping the old copy — used by ``convert-other --update`` to
                re-import a newer upstream ``.miz`` (FOOTHOLD-V6-005). Defaults to
                False (first-time adoption keeps any existing copy).
        """

        self.input_mission_path = input_mission_path
        self.mission_folder = mission_folder
        self.keep_community_scripts = keep_community_scripts
        self.refresh = refresh

        if not (self.input_mission_path and self.input_mission_path.is_file()):
            logger.error(
                t("extractor.mission_not_found", path=self.input_mission_path),
                exception_type=FileNotFoundError,
            )

        if self.mission_folder and not self.mission_folder.is_dir():
            logger.error(
                t("extractor.output_folder_not_found", path=self.mission_folder),
                exception_type=FileNotFoundError,
            )

    def extract_mission(self) -> None:
        """Extract the files from the .miz mission to the VEAF mission folder"""

        def rm_file_or_dir(path: Path):
            try:
                if path.exists():
                    if path.is_dir():
                        shutil.rmtree(path)
                    elif path.is_file():
                        path.unlink()
            except FileNotFoundError:
                pass  # no need for error if the file is already non-existent
            except PermissionError:
                # A warning, not an error: `logger.error` raises, and this path deliberately carries
                # on. Silent is what it must not be — the extraction continues with a stale file in
                # place (SECREV-2 / VMR-052).
                logger.warning(t("extractor.warn.delete_denied", path=path))

        def mv_file_or_dir(path: Path, new_path: Path):
            try:
                if new_path:
                    new_parent = new_path.parent
                    if not new_parent.exists():
                        new_parent.mkdir(parents=True, exist_ok=True)
                    # shutil.move cannot overwrite an existing destination file on
                    # Windows (os.rename fails); drop it first so refresh overwrites.
                    if new_path.is_file():
                        new_path.unlink()
                if path and path.exists():
                    shutil.move(path, new_path)
            except FileNotFoundError:
                pass  # no need for error if the file is already non-existent
            except PermissionError:
                # The second one, which the finding did not mention (SECREV-2 / VMR-052).
                logger.warning(t("extractor.warn.move_denied", path=path, new_path=new_path))

        # Create a temporary folder
        with tempfile.TemporaryDirectory() as temp_dir_name:
            temp_dir: Path = Path(temp_dir_name)

            # Normalize the mission to a temporary file
            temp_mission_file = temp_dir / "temp_mission.miz"
            logger.debug(
                f"Normalizing the mission file {self.input_mission_path} to a temporary file {temp_mission_file}"
            )
            dcs_mission = read_miz(self.input_mission_path)
            # The groups the build injects from an aircraft catalogue come back from it at every build:
            # handed back as source, the shipped warbird templates made the next build of a modern
            # mission detect WW2 (#1316).
            if dcs_mission.mission_content:
                if removed := remove_build_injected_groups(dcs_mission.mission_content):
                    logger.info(t("extractor.injected_groups_removed", count=len(removed)))
            # A base the build opened and the maker closed in the Mission Editor came back open at the
            # next build; `warehouses.yaml` is where the build reads that it must stay closed (#1122).
            if self._warehouses_step_enabled():
                record_editor_closures(dcs_mission, self.mission_folder / "src" / "warehouses.yaml")
            write_miz(dcs_mission, temp_mission_file)

            # Extract the mission .miz file
            logger.debug(f"Extracting the mission file {temp_mission_file} to the folder {temp_dir}")
            extract_miz(miz_file_path=temp_mission_file, extracted_folder_path=temp_dir)

            # Delete the temporary mission file
            temp_mission_file.unlink()

            # Remove the VEAF, community, and legacy VEAF
            # VEAF and legacy entries are (path, dest) tuples; community entries are dicts.
            script_files: list[tuple[str, str]] = list(get_veaf_script_files()) + list(get_legacy_script_files())
            if not self.keep_community_scripts:
                script_files += [(s["path"], s["dest"]) for s in get_community_script_files()]
                script_files += get_retired_community_script_files()
            for veaf_file_in_mission in [Path(dest) / Path(path).name for path, dest in script_files]:
                file_in_temp: Path = temp_dir / veaf_file_in_mission
                rm_file_or_dir(file_in_temp)

            # Remove the Lua the build injects by map resource (spawn data, dcs-bridge).
            # Those lists above only know files that exist in the repository; a generated
            # artifact matches none of them, so it used to be moved into src/scripts/ by the
            # *.lua sweep below and handed back as a mission source
            # (FIX-EXTRACT-GENERATED-ARTIFACTS-01).
            for artifact_name in get_generated_lua_artifacts(dcs_mission.map_resource_content):
                rm_file_or_dir(temp_dir / DEFAULT_SCRIPTS_LOCATION / artifact_name)

            # Create the src and src/scripts folders if needed
            src_scripts_folder = self.mission_folder / "src" / "scripts"
            src_folder = src_scripts_folder.parent
            if not src_scripts_folder.exists():
                src_scripts_folder.mkdir(parents=True, exist_ok=True)

            # Remove or move the extracted mission files (remove unwanted files or move files not present in the src folder)
            for file_in_mission, move_to_mission_src_folder_if_not_exist in get_mission_files_to_cleanup_on_extract():
                file_in_temp = temp_dir / file_in_mission
                remove = True
                if move_to_mission_src_folder_if_not_exist:
                    file_in_mission_name = Path(file_in_mission).name
                    file_in_mission_src_folder: Path = src_folder / "scripts" / file_in_mission_name
                    # refresh: overwrite the existing copy instead of keeping it.
                    remove = file_in_mission_src_folder.exists() and not self.refresh
                if remove:
                    rm_file_or_dir(file_in_temp)  # delete temp file
                else:
                    mv_file_or_dir(file_in_temp, file_in_mission_src_folder)

            # Remove or move the additional mission script files (remove LUA files present in the src/scripts folder or move files not present)
            temp_mission_dir = temp_dir / "l10n" / "DEFAULT"
            for file_in_temp in temp_mission_dir.glob("*.lua"):
                file_in_mission_src_folder = src_scripts_folder / file_in_temp.name
                # refresh: overwrite the existing script with the fresh upstream copy.
                if file_in_mission_src_folder.exists() and not self.refresh:
                    rm_file_or_dir(file_in_temp)  # delete temp file
                else:
                    mv_file_or_dir(file_in_temp, file_in_mission_src_folder)

            # Copy all the extracted files to the mission folder
            shutil.copytree(src=temp_dir, dst=self.mission_folder / "src" / "mission", dirs_exist_ok=True)

    def _warehouses_step_enabled(self) -> bool:
        """Whether a build of this folder runs the warehouses step, as the build itself decides it.

        With the step off, the build never opened a base, so a closed one is no choice of the maker's:
        recording it would keep it closed the day the step is switched back on — tripack's own setup
        while #1122 was open (`pipeline: { warehouses: false }`, slots set by hand in the editor).

        Returns:
            True when ``mission.yaml`` is absent or unreadable (the step runs by default), or when the
            base config or one of its profiles leaves the step enabled.
        """
        mission_yaml = self.mission_folder / "mission.yaml"
        try:
            raw = yaml.safe_load(mission_yaml.read_text(encoding="utf-8")) if mission_yaml.is_file() else None
        except (OSError, yaml.YAMLError):
            raw = None
        return pipeline_step_enabled_anywhere(raw if isinstance(raw, dict) else {}, "warehouses")

    def work(self, silent: bool = False) -> None:
        """Main work function."""

        # Extract the mission
        with spinner_context(
            f"Extracting mission {self.input_mission_path}...",
            done_message=f"Mission file '{self.input_mission_path}' extracted to '{self.mission_folder}'.",
            silent=silent,
        ):
            self.extract_mission()
