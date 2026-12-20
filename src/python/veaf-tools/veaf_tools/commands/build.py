import re
import tempfile
from datetime import datetime
from pathlib import Path

import typer
import yaml
from aircrafts_injector import AircraftGroupsInjectorWorker, AircraftGroupsYAMLValidator
from aircrafts_injector.catalogue import (
    CatalogueUnreadable,
    catalogue_file_has_groups,
    catalogue_has_groups,
    filter_by_era,
    filter_by_sides,
    load_catalogue,
    unknown_unit_types,
)
from mission_builder import MissionBuilderREADME, MissionBuilderWorker
from mission_builder.mission_builder_worker import ensure_default_mission_yaml
from mission_builder.training_variants import variant_profiles, with_training_profiles
from presets_injector import PresetsInjectorWorker
from presets_injector.presets_injector_worker import remove_presets_kneeboard_pages
from rich.markdown import Markdown
from spawn_data_injector import SpawnDataInjectorWorker
from veaf_libs.build_profiles import canonical_profile_name, pipeline_step_subflag
from veaf_libs.mission_validator import dynamic_slot_sides
from veaf_libs.paths import resolve_path
from veaf_libs.probe_refueling_adapter import probe_refueling_adapter_enabled
from veaf_libs.shipped_defaults import shipped_default_file
from veaf_libs.yaml_validator import validate_yaml_file
from warehouses_injector import WarehousesInjectorWorker
from waypoints_injector import WaypointsInjectorWorker
from weather_injector import WeatherInjectorWorker

from veaf_tools.app import (
    DEFAULT_MISSION_FILE,
    PAUSE_HELP,
    README_HELP,
    VERBOSE_HELP,
    VERSION,
    app,
    console,
    logger,
    t,
    tn,
)
from veaf_tools.helpers import _update_build_config_in_yaml, confirm

#: Characters not allowed in a Windows/DCS file name (used to sanitize names).
_UNSAFE_NAME_CHARS = r'[\\/:*?"<>|\x00-\x1f]'


def _resolve_output_mission(
    mission_name_or_file: str | None,
    p_mission_folder: Path,
    default_mission_file: str,
) -> tuple[Path, str]:
    """Resolve the output ``.miz`` path and its base name for a build.

    - An explicit ``*.miz`` argument is used as-is (absolute, or relative to the
      current directory).
    - A bare mission name yields ``<sanitized-name>_<date>.miz`` anchored in
      *p_mission_folder* (absolute). When the argument is the default and a
      ``mission.yaml`` is present, its ``mission.name`` field supplies the name,
      and ``mission.date_suffix: false`` drops the ``_<date>``
      (FEAT-CAMPAIGN-MISSION-FILE: a server that replaces the file keeps its name).
    - The default with no ``mission.name`` yields ``mission_<date>.miz`` in the
      mission folder, never ``mission.miz``: in the vanilla flow that file is the
      copy of the source mission, and the build must not overwrite it
      (FIX-DOC-REVIEW-6-44-CLI 02).

    Anchoring a bare-name output in the mission folder keeps the path absolute so
    every pipeline step (build, presets, weather, …) agrees on its location.

    Args:
        mission_name_or_file: The CLI argument (mission name, ``.miz`` file, or
            the default sentinel).
        p_mission_folder: The resolved mission folder.
        default_mission_file: The sentinel default value (e.g. ``mission.miz``).

    Returns:
        A tuple of (output mission path, mission base name).
    """
    name_source: str = mission_name_or_file or default_mission_file
    dated = True

    # When the default is used, prefer the mission.yaml name if available.
    if name_source == default_mission_file:
        mission_yaml_path = p_mission_folder / "mission.yaml"
        if mission_yaml_path.exists():
            validate_yaml_file(mission_yaml_path)
            with mission_yaml_path.open("r", encoding="utf-8") as fh:
                peek_yaml: dict = yaml.safe_load(fh) or {}
            yaml_mission = peek_yaml.get("mission") or {}
            if yaml_name := yaml_mission.get("name"):
                name_source = str(yaml_name)
                dated = yaml_mission.get("date_suffix") is not False
        if name_source == default_mission_file:
            name_source = Path(default_mission_file).stem

    # An explicit .miz file is used directly; a bare name becomes
    # "<name>_<date>.miz" inside the mission folder.
    if name_source.lower().endswith(".miz"):
        p_output_mission = resolve_path(path=name_source)
        return p_output_mission, p_output_mission.stem

    safe_name = re.sub(_UNSAFE_NAME_CHARS, "_", name_source).strip(" .")
    if not safe_name:
        logger.warning(t("cmd.build.invalid_mission_name", name=repr(name_source)))
        safe_name = "mission"
    date_part = f"_{datetime.now().strftime('%Y%m%d')}" if dated else ""
    p_output_mission = p_mission_folder / f"{safe_name}{date_part}.miz"
    return p_output_mission, safe_name


def _resolve_build_variants(yaml_data: dict, explicit_profile: str | None) -> list[str]:
    """Return the build-variant profile names to emit, or ``[]`` for a single build.

    Multi-variant emission (FOOTHOLD-V6-006) lets one mission folder yield several
    ``.miz`` in a single ``build`` — one per build profile listed in the top-level
    ``build_variants:`` key (e.g. ``[MODERN, COLD_WAR]``). An explicit ``--profile``
    is the escape hatch: it forces a single build of just that profile, so ``[]`` is
    returned. ``[]`` is also returned when ``build_variants:`` is absent or not a
    list; blank/empty entries are dropped.

    Args:
        yaml_data: The parsed ``mission.yaml`` mapping.
        explicit_profile: The ``--profile`` CLI value, or ``None``.

    Returns:
        The ordered variant profile names, or ``[]`` for a single build.
    """
    if explicit_profile is not None:
        return []
    raw = yaml_data.get("build_variants")
    if not isinstance(raw, list):
        return []
    return [str(v) for v in raw if v]


def _variant_output_mission(base_output: Path, base_name: str, variant: str) -> tuple[Path, str]:
    """Suffix the output ``.miz`` path and base name with *variant*.

    ``Foothold_20260618.miz`` + ``MODERN`` → ``Foothold_20260618_MODERN.miz`` and a
    base name ``Foothold_MODERN`` (used for weather variants). The variant is
    sanitized like a file name so an exotic profile name stays path-safe.

    Args:
        base_output: The single-build output path.
        base_name: The single-build mission base name.
        variant: The variant (build profile) name.

    Returns:
        A ``(path, base_name)`` tuple suffixed with the variant.
    """
    safe = re.sub(_UNSAFE_NAME_CHARS, "_", variant).strip(" .") or "variant"
    suffixed = base_output.with_name(f"{base_output.stem}_{safe}{base_output.suffix}")
    return suffixed, f"{base_name}_{safe}"


def _build_plan(
    yaml_data: dict, explicit_profile: str | None, base_output: Path, base_name: str
) -> list[tuple[str | None, Path, str]]:
    """Return the ordered ``(profile, output_path, base_name)`` builds to run.

    A single entry (the unsuffixed output) for an ordinary build; one entry per
    declared ``build_variants:`` profile — each with a variant-suffixed output —
    for a multi-variant build (FOOTHOLD-V6-006). See :func:`_resolve_build_variants`.
    An explicit ``--profile`` is one build, suffixed like a variant: ``--profile LOCAL_TEST`` wrote the
    plain build's name, and one overwrote the other (FEAT-OBJECTIVE-MISSION-V2 09).
    A ``training:`` block adds, after the night's unsuffixed build, one ``TRAINING_<ROLE>`` build per
    role (FEAT-ROLE-TRAINING-VARIANTS); it is refused beside ``build_variants:``.

    Args:
        yaml_data: The parsed ``mission.yaml`` mapping.
        explicit_profile: The ``--profile`` CLI value, or ``None``.
        base_output: The single-build output ``.miz`` path.
        base_name: The single-build mission base name.

    Returns:
        The build plan — at least one entry.
    """
    variants = _resolve_build_variants(yaml_data, explicit_profile)
    training = variant_profiles(yaml_data)
    yaml_data = with_training_profiles(yaml_data)
    if explicit_profile is not None:
        canonical = canonical_profile_name(yaml_data, explicit_profile) or explicit_profile
        return [(explicit_profile, *_variant_output_mission(base_output, base_name, canonical))]
    if training and variants:
        # MODERN/COLD_WAR × roles would be eight .miz nobody asked for (FEAT-ROLE-TRAINING-VARIANTS).
        logger.error(t("training.with_build_variants"), exception_type=ValueError)
    if training:
        # The night's mission first, unsuffixed, then one training version per role.
        return [
            (explicit_profile, base_output, base_name),
            *((name, *_variant_output_mission(base_output, base_name, name)) for name in training),
        ]
    if not variants:
        return [(explicit_profile, base_output, base_name)]
    # Use each profile's canonical (declared-case) name for both the build and the
    # .miz suffix, so `build_variants: [test]` against a `TEST:` profile yields a
    # `_TEST` suffix and a case-correct resolution (FIX-BUILD-PROFILES).
    plan: list[tuple[str | None, Path, str]] = []
    for variant in variants:
        canonical = canonical_profile_name(yaml_data, variant) or variant
        plan.append((canonical, *_variant_output_mission(base_output, base_name, canonical)))
    return plan


def resolve_pipeline_step_file(pipeline_cfg: dict, mission_folder: Path, key: str, *candidates: str) -> Path | None:
    """Resolve the input file for a pipeline step, or ``None`` to skip it.

    A step is skipped when it is ``false`` or ``{enabled: false}``. A custom
    ``{file: …}`` path wins; otherwise the first existing default candidate is used.

    Args:
        pipeline_cfg: The ``pipeline:`` mapping from mission.yaml.
        mission_folder: The mission folder the candidates are resolved against.
        key: The pipeline step key (e.g. ``spawnable_aircrafts``).
        candidates: Default file paths (relative to *mission_folder*), tried in order.

    Returns:
        The resolved existing path, or ``None`` when the step is disabled or no file exists.
    """
    step_cfg = pipeline_cfg.get(key)
    if step_cfg is False or (isinstance(step_cfg, dict) and step_cfg.get("enabled") is False):
        return None
    if isinstance(step_cfg, dict) and "file" in step_cfg:
        p = mission_folder / step_cfg["file"]
        return p if p.exists() else None
    for candidate in candidates:
        p = mission_folder / candidate
        if p.exists():
            return p
    return None


def warn_unknown_aircraft_types(path: Path) -> list[str]:
    """Warn about each template of an aircraft catalogue whose type DCS does not know: a mod.

    Args:
        path: The catalogue being injected.

    Returns:
        The warnings logged, one per template and type.
    """
    try:
        catalogue = load_catalogue(path)
    except CatalogueUnreadable:
        return []  # the validator reports an unreadable file
    warnings = [
        t("cmd.build.aircraft_unknown_type", group=group, type=unit_type, file=path.name)
        for group, unit_type in unknown_unit_types(catalogue)
    ]
    for warning in warnings:
        logger.warning(warning)
    return warnings


def era_filtered_catalogue(path: Path, era: str | None, workdir: Path) -> tuple[Path | None, int]:
    """A shipped aircraft catalogue, without the aircraft that did not exist in the mission's era.

    Args:
        path: The shipped catalogue.
        era: The mission's era (``WW2``, ``COLD_WAR``, ``MODERN``), or ``None`` when unknown.
        workdir: Where a filtered copy is written, when there is one.

    Returns:
        ``(path to inject, groups left out)``. The path is *path* itself when nothing is left out (a
        modern or unknown era, an unreadable file), a copy under *workdir* when some groups are, and
        ``None`` when none of the catalogue's aircraft existed in that era.
    """
    if not era or era == "MODERN":
        return path, 0
    try:
        catalogue = load_catalogue(path)
    except CatalogueUnreadable:
        return path, 0  # the validator reports it
    filtered, removed = filter_by_era(catalogue, era)
    if not removed:
        return path, 0
    if not catalogue_has_groups(filtered):
        return None, removed
    copy_path = workdir / path.name
    copy_path.write_text(yaml.safe_dump(filtered, sort_keys=False, allow_unicode=True), encoding="utf-8")
    return copy_path, removed


def side_filtered_catalogue(path: Path, sides: set[str] | None, workdir: Path) -> tuple[Path | None, int]:
    """A dynamic-slot template catalogue, without the templates of a side that has no slot base.

    Args:
        path: The catalogue to inject.
        sides: The sides with a base offering slots; ``None`` when unknown, and nothing is left out.
        workdir: Where a filtered copy is written, when there is one.

    Returns:
        ``(path to inject, groups left out)``: *path* itself when nothing is left out, a copy under
        *workdir* when some groups are, ``None`` when no side keeps any.
    """
    if sides is None:
        return path, 0
    try:
        catalogue = load_catalogue(path)
    except CatalogueUnreadable:
        return path, 0  # the validator reports it
    filtered, removed = filter_by_sides(catalogue, sides)
    if not removed:
        return path, 0
    if not catalogue_has_groups(filtered):
        return None, removed
    workdir.mkdir(parents=True, exist_ok=True)
    copy_path = workdir / path.name
    copy_path.write_text(yaml.safe_dump(filtered, sort_keys=False, allow_unicode=True), encoding="utf-8")
    return copy_path, removed


def resolve_aircraft_catalogue(
    pipeline_cfg: dict, mission_folder: Path, key: str, candidate: str
) -> tuple[Path | None, bool]:
    """Resolve an aircraft-group catalogue, falling back to the one shipped with the tool.

    The two aircraft-group steps differ from every other pipeline step in one way: their input is
    a **catalogue**, most of which nobody edits. `prepare` used to copy it into the mission folder,
    where it froze — a folder prepared in June never sees a template added since, however often
    its owner updates the tool (FEAT-DEFAULTS-CATALOGUE-FLOW).

    So an absent or **empty** mission file now means "use the shipped catalogue", not "inject
    nothing". Switching the step off is said in `mission.yaml` (``<key>: false``), and an explicit
    ``{file: …}`` is taken at its word — a typo there skips the step rather than quietly injecting
    a catalogue the maker did not name.

    Args:
        pipeline_cfg: The ``pipeline:`` mapping from mission.yaml.
        mission_folder: The mission folder being built.
        key: The pipeline step key (``spawnable_aircrafts`` or ``dynamic_slot_templates``).
        candidate: The default file path relative to *mission_folder*, e.g. ``src/spawnables.yaml``.

    Returns:
        The catalogue to inject and whether it is the shipped one, or ``(None, False)`` when the
        step is disabled or no catalogue can be found.
    """
    step_cfg = pipeline_cfg.get(key)
    if step_cfg is False or (isinstance(step_cfg, dict) and step_cfg.get("enabled") is False):
        return None, False
    if isinstance(step_cfg, dict) and "file" in step_cfg:
        return resolve_pipeline_step_file(pipeline_cfg, mission_folder, key, candidate), False

    local = mission_folder / candidate
    if local.is_file():
        try:
            if catalogue_file_has_groups(local):
                return local, False
        except CatalogueUnreadable:
            # A file broken by a hand edit is not an empty file. Falling back here would pass over
            # it in silence and build a different mission than the maker wrote; handing it on
            # instead lets the validator report it, exactly as it did before the fallback existed.
            return local, False
    shipped = shipped_default_file(mission_folder, candidate)
    return shipped, shipped is not None


@app.command(help=t("cmd.build.help"))
def build(
    readme: bool = typer.Option(False, help=README_HELP),
    verbose: bool = typer.Option(False, help=VERBOSE_HELP),
    no_veaf_triggers: bool = typer.Option(False, help=t("cmd.build.opt.no_veaf_triggers")),
    dynamic_mode: bool | None = typer.Option(
        None,
        "--dynamic-mode/--no-dynamic-mode",
        help=t("cmd.build.opt.dynamic_mode"),
    ),
    dev_mode: bool | None = typer.Option(
        None,
        "--dev-mode/--no-dev-mode",
        help=t("cmd.build.opt.dev_mode"),
    ),
    scripts_path: str = typer.Option(
        None,
        help=t("cmd.build.opt.scripts_path"),
    ),
    profile: str | None = typer.Option(
        None,
        "--profile",
        "-p",
        help=t("cmd.build.opt.profile"),
    ),
    migrate_from_v5: bool = typer.Option(True, help=t("cmd.build.opt.migrate_from_v5")),
    log_modules: str | None = typer.Option(
        None,
        help=t("cmd.build.opt.log_modules_detail"),
    ),
    mission_name_or_file: str | None = typer.Argument(
        None,
        help=t("cmd.build.opt.mission_name_or_file"),
    ),
    mission_folder: str | None = typer.Argument(".", help=t("cmd.build.opt.folder")),
    pause: bool = typer.Option(False, help=PAUSE_HELP),
) -> None:

    logger.set_verbose(verbose)

    # Set the title and version
    console.print(t("cmd.build.title", version=VERSION))

    if readme:
        if confirm(t("help.confirm_doc"), unattended=True):
            md_render = Markdown(MissionBuilderREADME)
            console.print(md_render)
        raise typer.Exit()

    # Resolve input mission folder
    p_mission_folder = resolve_path(path=mission_folder, default_path=Path.cwd(), should_exist=True)
    if not p_mission_folder.exists():
        logger.error(t("cmd.build.folder_not_found", path=p_mission_folder), exception_type=FileNotFoundError)

    # The default mission.yaml first: its mission.name names the first build too (FIX-DOC-REVIEW-6-44-CLI 02).
    ensure_default_mission_yaml(p_mission_folder, scripts_path)

    # Resolve the output mission path and base name (mission.yaml-aware).
    p_output_mission, mission_base_name = _resolve_output_mission(
        mission_name_or_file, p_mission_folder, DEFAULT_MISSION_FILE
    )

    mission_yaml_path = p_mission_folder / "mission.yaml"

    def _run_variant(variant_profile: str | None, variant_output: Path, variant_base_name: str) -> None:
        """Run the full build pipeline once, producing one ``.miz`` for *variant_profile*."""
        # Build the mission
        logger.step(t("pipeline.console.build"))
        worker = MissionBuilderWorker(
            dynamic_mode=dynamic_mode,
            dev_mode_override=dev_mode,
            scripts_path_override=scripts_path,
            log_modules_filter=log_modules,
            mission_folder=p_mission_folder,
            output_mission=variant_output,
            migrate_from_v5=migrate_from_v5,
            no_veaf_triggers=no_veaf_triggers,
            profile_name=variant_profile,
        )
        worker.work()

        # Persist build settings to mission.yaml when relevant CLI flags were explicitly given
        if mission_yaml_path.exists() and (dev_mode is not None or scripts_path is not None):
            _update_build_config_in_yaml(
                mission_yaml_path,
                dev_mode=worker.dev_mode,
                scripts_path=worker.scripts_path,
            )
            logger.info(t("cmd.build.settings_persisted", path=mission_yaml_path))

        # ── Auto-pipeline: run optional injection steps ───────────────────────────
        # Each step is auto-enabled when its config file is found in src/.
        # Override in mission.yaml under the `pipeline:` key.
        #   pipeline:
        #     presets: false                 # disable even if src/presets.yaml exists
        #     waypoints:
        #       file: custom/wp.yaml         # use a non-default path
        #     spawnable_aircrafts:
        #       mode: replace                # add (default) or replace
        #     dynamic_slot_templates: false  # disable dynamic-slot-templates.yaml injection
        #     weather: false

        def _step_file(key: str, *candidates: str) -> Path | None:
            """Return the resolved file for a pipeline step, or None to skip."""
            return resolve_pipeline_step_file(worker.pipeline_cfg, p_mission_folder, key, *candidates)

        def _inject_aircraft_step(step_key: str, candidate: str) -> None:
            """Inject one aircraft-group family file (spawnables or dynamic-slot templates)."""
            path, is_shipped = resolve_aircraft_catalogue(worker.pipeline_cfg, p_mission_folder, step_key, candidate)
            if not path:
                return
            with tempfile.TemporaryDirectory() as era_dir:
                if is_shipped:
                    # The shipped catalogues span every era: keep out the aircraft that did not fly in this
                    # mission's (FIX-OPEN-TRAINING-NORMANDY-FINDINGS ticket 03 for the spawnables; a 1987
                    # mission offered F-16C and Apaches on its dynamic slots, FIX-COWORK-SESSION-FINDINGS 05).
                    # A maker's own file is theirs, as written.
                    era = worker.mission_era()
                    path, removed = era_filtered_catalogue(path, era, Path(era_dir))
                    if path is None:
                        logger.step(t("pipeline.console.aircraft_no_era", file=Path(candidate).name, era=era))
                        return
                    if removed:
                        logger.detail(t("pipeline.console.aircraft_era_filtered", era=era, removed=removed))
                if (
                    is_shipped
                    and step_key == "dynamic_slot_templates"
                    and not pipeline_step_subflag(worker.pipeline_cfg, step_key, "all_sides", False)
                ):
                    # a side with no base offering slots has no use for the shipped templates (FEAT-OBJECTIVE-MISSION-V2
                    # 11); `all_sides: true` keeps them, for a side that captures one in game. A maker's own file is
                    # theirs, as written, like the era filter above.
                    sides = dynamic_slot_sides(p_mission_folder, worker.pipeline_cfg)
                    filtered, removed = side_filtered_catalogue(path, sides, Path(era_dir) / "sides")
                    if removed:
                        logger.detail(
                            t(
                                "pipeline.console.dynamic_templates_side_filtered",
                                sides=", ".join(sorted(sides or ())) or "-",
                                removed=removed,
                            )
                        )
                    if filtered is None:
                        return
                    path = filtered
                _inject_aircraft_file(path, is_shipped, step_key)

        def _inject_aircraft_file(path: Path, is_shipped: bool, step_key: str) -> None:
            """Validate and inject one catalogue file, already chosen and era-filtered."""
            mode = "add"
            step_cfg = worker.pipeline_cfg.get(step_key)
            if isinstance(step_cfg, dict):
                mode = step_cfg.get("mode", "add")
            validator = AircraftGroupsYAMLValidator(path)
            is_valid, _ = validator.validate()
            if is_valid:
                warn_unknown_aircraft_types(path)
                logger.info(t("pipeline.injecting_aircraft_mode", path=path, mode=mode))
                # Which catalogue, and where it came from: "spawnables.yaml" alone reads the same
                # whether it is the maker's file or the one shipped with the tool, and the whole
                # point of the fallback is that those are now two different files.
                if is_shipped:
                    logger.step(t("pipeline.console.aircraft_shipped", file=path.name, mode=mode))
                else:
                    logger.step(t("pipeline.console.aircraft", file=path.name, mode=mode))
                result = AircraftGroupsInjectorWorker(
                    input_yaml=path,
                    target_mission=variant_output,
                    output_mission=variant_output,
                    probe_refueling_adapter=probe_refueling_adapter_enabled(worker.mission_yaml),
                ).inject(mode=mode, silent=False)
                logger.detail(tn("pipeline.console.aircraft_done", result.groups_injected))
                if result.groups_skipped:
                    logger.detail(tn("pipeline.console.aircraft_skipped", result.groups_skipped))
            else:
                logger.warning(t("cmd.build.aircraft_validation_failed", path=path))
                console.print(t("pipeline.console.aircraft_invalid"))

        # Two independent steps (ADR 0002): spawnable aircraft groups and dynamic-slot templates.
        _inject_aircraft_step("spawnable_aircrafts", "src/spawnables.yaml")
        _inject_aircraft_step("dynamic_slot_templates", "src/dynamic-slot-templates.yaml")

        # AFTER the aircraft steps too, for the reason given for waypoints below: the slots injected from
        # YAML must exist to receive their radio presets. Before them, 0 of 64 dynamic-slot templates
        # got a Radio table on a mission started with `prepare` (FIX-SCRATCH-MISSION-FINDINGS ticket 04).
        presets_path = _step_file("presets", "src/presets.yaml")
        if presets_path:
            logger.info(t("pipeline.injecting_presets", path=presets_path))
            logger.step(t("pipeline.console.presets", file=presets_path.name))
            generate_kneeboards = pipeline_step_subflag(worker.pipeline_cfg, "presets", "kneeboards", True)
            presets_worker = PresetsInjectorWorker(
                presets_file=presets_path,
                input_mission=variant_output,
                output_mission=variant_output,
                generate_kneeboards=generate_kneeboards,
            )
            presets_worker.work()
            report_path = p_mission_folder / "presets-validation-report.md"
            issue_count = presets_worker.generate_validation_report(report_path, mission_label=variant_base_name)
            if issue_count == 0 and report_path.exists():
                report_path.unlink()
        else:
            # issue #1271: the presets pages of an earlier build, back through the mission folder
            remove_presets_kneeboard_pages(variant_output)

        # AFTER the two aircraft steps above, and that is the whole point of FIX-WAYPOINTS-STEP-TOO-EARLY: they
        # create the human-piloted slots a flight plan exists for. Running before them reached 1 slot in
        # 105 on the smoke-test mission — for declared waypoints, not only for anything automatic.
        #
        # Safe to run late, measured rather than assumed: none of those 105 slots has an empty route, so
        # appending cannot leave one starting in mid-air, and all 105 already carry a locked ETA, so the
        # injector's "lock point 1" fallback never fires. The injection is idempotent besides — a
        # same-named waypoint is replaced in place.
        waypoints_path = _step_file("waypoints", "src/waypoints.yaml")
        if waypoints_path:
            logger.info(t("pipeline.injecting_waypoints", path=waypoints_path))
            logger.step(t("pipeline.console.waypoints", file=waypoints_path.name))
            # `pipeline.waypoints.bullseye`, default true — the same shape as
            # `pipeline.presets.kneeboards`: a behaviour sub-flag defaults on, while the step itself
            # stays opt-in by the existence of waypoints.yaml. So a mission with no waypoints.yaml is
            # untouched, and one that already injects waypoints gains a correct bullseye.
            inject_bullseye = pipeline_step_subflag(worker.pipeline_cfg, "waypoints", "bullseye", True)
            WaypointsInjectorWorker(
                waypoints_file=waypoints_path,
                input_mission=variant_output,
                output_mission=variant_output,
                inject_bullseye=inject_bullseye,
            ).work()

        # Warn about pre-v6 files that are no longer injected (hard break — see ADR 0002).
        for _legacy in ("src/aircraft-templates.yaml", "src/templates.yaml"):
            if (p_mission_folder / _legacy).exists():
                logger.warning(t("cmd.build.orphan_aircraft_file", file=_legacy))

        # Dynamic-Slot warehouse wiring — must run after aircraft injection so the
        # dynSpawnTemplate groups (and their groupIds) exist for linkDynTempl.
        warehouses_path = _step_file("warehouses", "src/warehouses.yaml")
        if warehouses_path:
            logger.info(t("pipeline.injecting_warehouses", path=warehouses_path))
            logger.step(t("pipeline.console.warehouses", file=warehouses_path.name))
            wh_result = WarehousesInjectorWorker(
                config_file=warehouses_path,
                input_mission=variant_output,
                output_mission=variant_output,
            ).work()
            logger.detail(
                t(
                    "pipeline.console.warehouses_done",
                    airports=tn("pipeline.console.warehouses_airports", wh_result.airports_configured),
                    objects=tn("pipeline.console.warehouses_objects", wh_result.objects_configured),
                    templates=tn("pipeline.console.warehouses_templates", wh_result.templates_linked),
                )
            )

        # Spawn-data injection — always on (the framework spawn DB must ship), unless
        # explicitly disabled. Merges an optional per-mission src/spawn-groups.yaml
        # (which may hold both `units:` and `groups:`) over the framework data. Runs
        # before weather so every weather variant embeds the data. See ADR 0005.
        spawn_step_cfg = worker.pipeline_cfg.get("spawn_data")
        spawn_disabled = spawn_step_cfg is False or (
            isinstance(spawn_step_cfg, dict) and spawn_step_cfg.get("enabled") is False
        )
        if not spawn_disabled:
            spawn_data_path = _step_file("spawn_data", "src/spawn-groups.yaml")
            # Name the merged file in the header (like every other step); the step
            # still runs on the shipped framework data even when the file is absent.
            spawn_file_suffix = f" ({spawn_data_path.name})" if spawn_data_path else ""
            logger.step(t("pipeline.console.spawn_data", file=spawn_file_suffix))
            spawn_result = SpawnDataInjectorWorker(
                input_mission=variant_output,
                output_mission=variant_output,
                mission_data_file=spawn_data_path,
            ).work()
            if spawn_data_path:
                logger.info(t("pipeline.injecting_spawn_data", path=spawn_data_path))
            logger.detail(
                t(
                    "pipeline.console.spawn_data_done",
                    units=tn("pipeline.console.spawn_data_units", spawn_result.units),
                    groups=tn("pipeline.console.spawn_data_groups", spawn_result.groups),
                )
            )

        weather_path = _step_file("weather", "src/versions.yaml")
        if weather_path:
            logger.info(t("pipeline.injecting_weather", path=weather_path))
            logger.step(t("pipeline.console.weather", file=weather_path.name))
            weather_worker = WeatherInjectorWorker(
                config_file=weather_path,
                mission_file=variant_output,
                output_dir=p_mission_folder / "missions",
                mission_base_name=variant_base_name,
            )
            if created_files := weather_worker.work():
                logger.detail(tn("pipeline.console.weather_done", len(created_files)))

        logger.tech(t("msg.work_done"))

    # ── Variant selection (FOOTHOLD-V6-006) ───────────────────────────────────
    # One mission folder can yield several .miz in a single build — one per build
    # profile listed in build_variants: — unless an explicit --profile narrows it.
    peek_yaml: dict = {}
    if mission_yaml_path.exists():
        with mission_yaml_path.open("r", encoding="utf-8") as fh:
            peek_yaml = yaml.safe_load(fh) or {}
    plan = _build_plan(peek_yaml, profile, p_output_mission, mission_base_name)

    if len(plan) > 1:
        logger.info(tn("cmd.build.multivariant", len(plan), variants=", ".join(p or b for p, _, b in plan)))
    for variant_profile, v_output, v_base in plan:
        _run_variant(variant_profile, v_output, v_base)

    if pause:
        input(t("help.pause_msg"))
