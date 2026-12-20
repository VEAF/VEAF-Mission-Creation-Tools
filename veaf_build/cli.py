"""
VEAF Tools - Build and Release CLI

Compiles VEAF Tools executables and prepares a release.

This script automates the complete build and release process:
1. Validates prerequisites (PyInstaller, Git, etc.)
2. Builds the Lua scripts artifact
3. Compiles Python executables (veaf-tools, veaf-tools-updater)
4. Creates a release package (published.zip)
5. Optionally publishes to GitHub

Usage:
    veaf-build build --version 6.0.2
    veaf-build publish --version 6.0.2
    veaf-build build-and-publish --version 6.0.2
    veaf-build --help
"""

import json
import os
import sys
import zipfile
from hashlib import sha256
from pathlib import Path
from typing import Any

import typer
import yaml
from veaf_libs.dcs_bridge_capture import DEFAULT_SERVE_URL  # type: ignore[import-not-found]
from veaf_libs.dcs_bridge_session import BridgeSession  # type: ignore[import-not-found]
from veaf_libs.logger import console, logger  # type: ignore[import-not-found]
from veaf_libs.progress import spinner_context  # type: ignore[import-not-found]
from veaf_tools.helpers import confirm  # type: ignore[import-not-found]

from veaf_build.docs_version_stamp import read_version
from veaf_build.github import version_is_prerelease
from veaf_build.worker import PAUSE_MESSAGE, VERBOSE_HELP, BuildAndReleaseWorker

CONFIG_FILE: str = "veaf-tools-config.yaml"

app = typer.Typer(
    help="VEAF Tools Build and Release CLI",
    no_args_is_help=True,
)


def load_config() -> dict[str, Any]:
    """Load configuration from veaf-tools-config.yaml if it exists."""
    config_path = Path.cwd() / CONFIG_FILE

    if not config_path.exists():
        return {}

    try:
        with open(config_path, encoding="utf-8") as f:
            config = yaml.safe_load(f)
            if config is None:
                return {}
            logger.debug(f"Loaded configuration from {config_path}")
            return config
    except Exception as e:
        logger.warning(f"Failed to load configuration file: {e}")
        return {}


def _resolve_version(version: str | None, published_zip: Path = Path("published.zip")) -> str:
    """Resolve the release version when ``--version`` may be omitted.

    It used to read a ``package.json`` the repository does not have, and stopped (FIX-DOC-REVIEW-6-44-CLI 06).

    Args:
        version: The ``--version`` value, which wins when given.
        published_zip: The package whose ``veaf-version.json`` stamps the version ``build`` gave it.

    Returns:
        The explicit version, else the one stamped in *published_zip*, else the ``pyproject.toml`` base.
    """
    if version:
        return version
    if published_zip.exists():
        try:
            with zipfile.ZipFile(published_zip) as zf:
                if stamped := json.loads(zf.read("veaf-version.json")).get("version"):
                    return str(stamped)
        except (KeyError, ValueError, zipfile.BadZipFile):
            logger.warning(f"{published_zip} carries no readable version stamp")
    return read_version(Path(__file__).resolve().parent.parent / "pyproject.toml")


def _resolve_token(token: str | None, config: dict[str, Any]) -> str:
    """Resolve GitHub token from argument, config file, or environment."""
    github_config = config.get("github", {})
    effective_token = token or github_config.get("token") or os.getenv("GITHUB_TOKEN")
    if not effective_token:
        logger.error(
            "GitHub token not provided. Use --token, set GITHUB_TOKEN env var, or add to veaf-tools-config.yaml"
        )
        sys.exit(1)
    return effective_token


# ============================================================================
# Commands
# ============================================================================


@app.command()
def build(
    version: str | None = typer.Option(
        None,
        help="Semantic version for the release (e.g., '6.0.2'). If not specified, computed: the pyproject.toml base plus a build number taken from the previous published.zip, incremented",
    ),
    skip_lua: bool = typer.Option(False, help="Skip Lua script build"),
    skip_python: bool = typer.Option(False, help="Skip Python executable build"),
    dev: bool = typer.Option(False, "--dev", help="Build in development mode"),
    output: str = typer.Option(".", help="Output directory for release package"),
    verbose: bool = typer.Option(False, help=VERBOSE_HELP),
    pause: bool = typer.Option(False, help="Pause when finished"),
) -> None:
    """Build VEAF Tools without publishing to GitHub."""
    logger.set_verbose(verbose)
    console.print("[bold green]VEAF Tools Build[/bold green]")
    config = load_config()

    worker = BuildAndReleaseWorker(
        version=version,
        skip_lua=skip_lua,
        skip_python=skip_python,
        development_build=dev,
        output_path=Path(output),
        verbose=verbose,
        config=config,
    )
    worker.run()

    if pause:
        input(PAUSE_MESSAGE)


@app.command(name="build-standalone")
def build_standalone(
    version: str | None = typer.Option(
        None,
        help="Semantic version for the build (e.g., '6.0.2'). If not specified, computed: the pyproject.toml base plus a build number taken from the previous published.zip, incremented",
    ),
    output: str = typer.Option(
        ".", help="Output directory used to auto-resolve the version (the binary lands in dist/)"
    ),
    with_updater: bool = typer.Option(
        False, "--with-updater", help="Also build the veaf-tools-updater binary (cross-platform updater)"
    ),
    verbose: bool = typer.Option(False, help=VERBOSE_HELP),
    pause: bool = typer.Option(False, help="Pause when finished"),
) -> None:
    """Build the standalone `veaf-tools` executable(s) for the current platform.

    Produces `dist/veaf-tools` (`veaf-tools.exe` on Windows) with no release package.
    With `--with-updater`, also builds `dist/veaf-tools-updater`. Used by the Linux/macOS
    CI jobs to publish per-OS binaries.
    """
    logger.set_verbose(verbose)
    console.print("[bold green]VEAF Tools Standalone Build[/bold green]")
    config = load_config()

    # No skip_lua flag here: run_standalone never runs the Lua-bundle step, so the
    # flag would be dead/misleading. _scan_lua_modules (the exe's modules JSON) still runs.
    worker = BuildAndReleaseWorker(
        version=version,
        output_path=Path(output),
        verbose=verbose,
        config=config,
    )
    exe_path = worker.run_standalone(with_updater=with_updater)
    console.print(f"[bold green]✓[/bold green] Built standalone executable: {exe_path}")

    if pause:
        input(PAUSE_MESSAGE)


@app.command(name="build-logs")
def build_logs(
    version: str | None = typer.Option(
        None,
        help="Semantic version stamped into the executable (e.g., '6.0.2'). If not specified, auto-computed as for build-standalone",
    ),
    verbose: bool = typer.Option(False, help=VERBOSE_HELP),
) -> None:
    """Build the `veaf-logs` executable from its Go module, with the version stamped in.

    Needs the Go toolchain. Produces `dist/veaf-logs.exe`. Leaves the rest of `dist/` alone.
    """
    logger.set_verbose(verbose)
    console.print("[bold green]VEAF Logs Build[/bold green]")
    worker = BuildAndReleaseWorker(version=version, verbose=verbose, config=load_config())
    exe_path = worker.build_veaf_logs()
    console.print(f"[bold green]✓[/bold green] Built veaf-logs executable: {exe_path}")


@app.command(name="build-kit")
def build_kit(
    version: str | None = typer.Option(None, help="Version stamped in the kit's zip name."),
    exe: str = typer.Option("dist/veaf-tools.exe", "--exe", help="Built veaf-tools executable to bundle."),
    bridge_zip: str | None = typer.Option(
        None, "--bridge-zip", help="VEAF-dcs-bridge release zip to take dcs-serve.exe (+ the Lua) from."
    ),
    bridge_lua: str | None = typer.Option(
        None,
        "--bridge-lua",
        help="Local dcs-bridge.lua for the bundled missions (default: from the zip, else download).",
    ),
    output: str = typer.Option("dist", "--output", help="Directory the kit zip is written to."),
    verbose: bool = typer.Option(False, help=VERBOSE_HELP),
) -> None:
    """Assemble the map-capture kit zip handed to helpers collecting DCS map data.

    Bundles the `veaf-tools` executable, the bridge server (from a VEAF-dcs-bridge release
    zip when given), a ready bridge mission per supported theatre, and the procedure. No
    `dcs-serve.yaml` is shipped: the server generates its own key on first launch, so the
    artifact carries no secret.
    """
    logger.set_verbose(verbose)
    from veaf_libs.dcs_bridge_capture import resolve_bridge_lua  # type: ignore[import-not-found]

    from veaf_build import kit as kit_mod

    resolved_version = _resolve_version(version)
    repo_root = Path(__file__).parent.parent
    zip_path = Path(output) / f"veaf-map-capture-kit-{resolved_version}.zip"
    staging = Path(output) / "kit-staging"
    zip_source = Path(bridge_zip) if bridge_zip else None

    # Prefer the Lua shipped in the bridge release (matches dcs-serve.exe), else download it.
    lua_path: Path | None = Path(bridge_lua) if bridge_lua else None
    if lua_path is None and zip_source is not None:
        lua_path = kit_mod.extract_bridge_lua(zip_source, staging.parent / "bridge-lua")
    if lua_path is None:
        lua_path = resolve_bridge_lua(None)

    console.print(f"[cyan]Assembling the map-capture kit {resolved_version}...[/cyan]")
    result = kit_mod.assemble_kit(
        staging,
        zip_path,
        veaf_tools_exe=Path(exe),
        procedure_md=repo_root / "doc" / "developer" / "capture-airbases.md",
        bridge_lua=lua_path,
        bridge_zip=zip_source,
    )
    if zip_source is None:
        console.print("[yellow]⚠ no --bridge-zip: the kit ships without dcs-serve.exe[/yellow]")
    console.print(f"[green]✓ kit written: {result} ({result.stat().st_size / 1e6:.1f} MB)[/green]")


@app.command()
def publish(
    version: str | None = typer.Option(
        None,
        help="Semantic version for the release (e.g., '6.0.2'). If not specified, the version stamped in published.zip, else the pyproject.toml base",
    ),
    token: str | None = typer.Option(
        None,
        help="GitHub Personal Access Token with 'repo' scope (or use GITHUB_TOKEN env var)",
    ),
    force: bool = typer.Option(
        False,
        help="Force publish even if the release already exists (deletes it, then creates it again)",
    ),
    prerelease: bool = typer.Option(
        False,
        help="Mark as pre-release (e.g. RC). Requires a semver pre-release version "
        "(--version 6.9.21-rc1): the release workflow keys off the '-' suffix to leave "
        "published-latest untouched. Test with: veaf-tools-updater --tag published-v<version>",
    ),
    ci: bool = typer.Option(
        False,
        "--ci",
        help="Non-interactive CI mode: skip all prompts and use RELEASE_NOTES.md as-is.",
    ),
    verbose: bool = typer.Option(False, help=VERBOSE_HELP),
    pause: bool = typer.Option(False, help="Pause when finished"),
) -> None:
    """
    Publish existing release to GitHub (without recompiling).

    Use this after running 'build' and editing RELEASE_NOTES.md.
    It will publish the already-compiled artifacts to GitHub.

    For pre-release testing without affecting production users, publish a semver
    pre-release version (e.g. --version 6.9.21-rc1 --prerelease). The release workflow
    keys off the '-' suffix, so published-latest is left untouched; test with:
        veaf-tools-updater --tag published-v<version>
    """
    logger.set_verbose(verbose)
    console.print("[bold green]VEAF Tools Publish[/bold green]")
    config = load_config()

    version = _resolve_version(version)
    effective_token = _resolve_token(token, config)

    # A pre-release must carry a semver pre-release suffix: the release workflow keys off the
    # '-' in the version to decide whether to move published-latest, so --prerelease on a plain
    # version (e.g. 6.9.20) would publish a "pre-release" locally yet still let CI advance
    # published-latest — the exact trap that shipped dev to production once.
    if prerelease and not version_is_prerelease(version):
        logger.error(
            f"--prerelease needs a semver pre-release version (got '{version}'). "
            f"Re-run with e.g. --version {version}-rc1, so the release workflow leaves "
            "published-latest on the current stable."
        )
        sys.exit(1)

    # Verify that published.zip exists
    published_zip = Path("published.zip")
    if not published_zip.exists():
        logger.error(f"Release package not found at {published_zip}. Run 'veaf-build build' first.")
        sys.exit(1)

    if not ci:
        # Prepare release notes (interactive — ask to overwrite if exists)
        console.print("\n[bold cyan]Preparing release notes...[/bold cyan]")
        with spinner_context("Loading release notes handler..."):
            worker = BuildAndReleaseWorker(version=version, verbose=verbose, config=config)

        release_notes_path = worker.prepare_release_notes()

        # Pause for editing release notes
        console.print(
            "\n[bold yellow]⏸️  Pause: Edit RELEASE_NOTES.md and press Enter to continue publishing...[/bold yellow]"
        )
        console.print(f"File location: {release_notes_path.resolve()}")
        input(PAUSE_MESSAGE)

    try:
        # Calculate SHA256
        with spinner_context("Calculating SHA256..."):
            with open(published_zip, "rb") as f:
                package_hash = sha256(f.read()).hexdigest()

        # Publish to GitHub
        with spinner_context("Publishing to GitHub..."):
            publisher_worker = BuildAndReleaseWorker(
                version=version,
                github_token=effective_token,
                verbose=verbose,
                config=config,
                prerelease=prerelease,
            )
            publisher_worker._do_publish_to_github(published_zip, package_hash, force=force, skip_git_tags=ci)

        # Display release information
        from rich.table import Table

        release_url = f"https://github.com/{publisher_worker.github_owner}/{publisher_worker.github_repo}/releases/tag/published-v{version}"
        table = Table(title=f"[bold green]Release v{version} Published[/bold green]")
        table.add_column("Property", style="cyan")
        table.add_column("Value", style="green")
        table.add_row("Version", f"v{version}")
        table.add_row("Package", published_zip.name)
        table.add_row("SHA256", f"{package_hash[:16]}...")
        table.add_row("Size", f"{published_zip.stat().st_size / (1024 * 1024):.1f} MB")
        table.add_row("URL", release_url)
        console.print("")
        console.print(table)
        console.print("")

    except Exception as e:
        logger.error(f"Publishing failed: {e}")
        sys.exit(1)

    if pause:
        input(PAUSE_MESSAGE)


@app.command(name="publish-local")
def publish_local(
    target: str = typer.Argument(..., help="Local VEAF mission folder to deploy the build into."),
    published_zip: str = typer.Option(
        "published.zip", help="Path to the built published.zip (default: ./published.zip)."
    ),
    verbose: bool = typer.Option(False, help=VERBOSE_HELP),
    pause: bool = typer.Option(False, help="Pause when finished"),
) -> None:
    """Deploy a built release into a local mission folder (no GitHub).

    Reproduces the end state of publishing to GitHub then running the updater in the
    mission folder: extracts published.zip into <target>/published/ and moves
    veaf-tools.exe / veaf-tools-updater.exe to <target>/. Run `veaf-build build` first.
    """
    from veaf_build.worker import deploy_published_locally

    logger.set_verbose(verbose)
    console.print("[bold green]VEAF Tools Local Publish[/bold green]")

    zip_path = Path(published_zip)
    if not zip_path.exists():
        logger.error(f"Release package not found at {zip_path}. Run 'veaf-build build' first.")
        sys.exit(1)

    target_path = Path(target)
    target_path.mkdir(parents=True, exist_ok=True)

    moved = deploy_published_locally(zip_path, target_path)
    console.print(f"[green]Deployed {zip_path.name} into {target_path.resolve()}[/green]")
    console.print(f"  published/ refreshed; executables at root: {', '.join(moved) or 'none'}")

    if pause:
        input(PAUSE_MESSAGE)


@app.command(name="build-and-publish")
def build_and_publish(
    version: str | None = typer.Option(
        None,
        help="Semantic version for the release (e.g., '6.0.2'). If not specified, computed: the pyproject.toml base plus a build number taken from the previous published.zip, incremented",
    ),
    token: str | None = typer.Option(
        None,
        help="GitHub Personal Access Token with 'repo' scope (or use GITHUB_TOKEN env var)",
    ),
    skip_lua: bool = typer.Option(False, help="Skip Lua script build"),
    skip_python: bool = typer.Option(False, help="Skip Python executable build"),
    dev: bool = typer.Option(False, "--dev", help="Build in development mode"),
    output: str = typer.Option(".", help="Output directory for release package"),
    ci: bool = typer.Option(
        False,
        "--ci",
        help="Non-interactive CI mode: skip all prompts and use RELEASE_NOTES.md as-is.",
    ),
    verbose: bool = typer.Option(False, help=VERBOSE_HELP),
) -> None:
    """
    Build VEAF Tools and publish to GitHub (combined workflow).

    Builds everything, then pauses to let you edit RELEASE_NOTES.md
    before publishing to GitHub.
    """
    logger.set_verbose(verbose)
    console.print("[bold green]VEAF Tools Build & Publish[/bold green]")
    config = load_config()

    effective_token = _resolve_token(token, config)

    try:
        # Step 1: Build
        console.print("\n[bold cyan]Step 1: Building...[/bold cyan]")
        worker = BuildAndReleaseWorker(
            version=version,
            skip_lua=skip_lua,
            skip_python=skip_python,
            development_build=dev,
            output_path=Path(output),
            verbose=verbose,
            config=config,
        )
        worker.run()
        # Without --version the build computed one (pyproject base + build number): publish that one.
        version = worker.version

        if not ci:
            # Step 2: Prepare release notes (interactive)
            console.print("\n[bold cyan]Step 2: Preparing release notes...[/bold cyan]")
            release_notes_path = worker.prepare_release_notes()

            # Step 3: Pause for editing release notes
            console.print(
                "\n[bold yellow]⏸️  Pause: Edit RELEASE_NOTES.md and press Enter to continue publishing...[/bold yellow]"
            )
            console.print(f"File location: {release_notes_path.resolve()}")
            input(PAUSE_MESSAGE)

        # Step 4: Publish
        step_num = 3 if not ci else 2
        console.print(f"\n[bold cyan]Step {step_num}: Publishing to GitHub...[/bold cyan]")
        published_zip = Path(output) / "published.zip"
        if not published_zip.exists():
            logger.error(f"Release package not found at {published_zip}")
            sys.exit(1)

        with spinner_context("Calculating SHA256..."):
            with open(published_zip, "rb") as f:
                package_hash = sha256(f.read()).hexdigest()

        with spinner_context("Publishing to GitHub..."):
            publish_worker = BuildAndReleaseWorker(
                version=version,
                github_token=effective_token,
                verbose=verbose,
                config=config,
            )
            publish_worker._do_publish_to_github(published_zip, package_hash, force=False, skip_git_tags=ci)

        from rich.table import Table

        release_url = f"https://github.com/{publish_worker.github_owner}/{publish_worker.github_repo}/releases/tag/published-v{version}"
        table = Table(title=f"[bold green]Release v{version} Published[/bold green]")
        table.add_column("Property", style="cyan")
        table.add_column("Value", style="green")
        table.add_row("Version", f"v{version}")
        table.add_row("Package", published_zip.name)
        table.add_row("SHA256", f"{package_hash[:16]}...")
        table.add_row("Size", f"{published_zip.stat().st_size / (1024 * 1024):.1f} MB")
        table.add_row("URL", release_url)
        console.print("")
        console.print(table)
        console.print("")

    except Exception as e:
        logger.error(f"Build and publish failed: {e}")
        sys.exit(1)


def _capture_airfield_freqs(
    dcs_path: str | None,
    requested: list[str],
    wait: int,
    missions_dir: str | None,
    serve_url: str,
    api_key: str | None,
    bridge_lua: str | None,
) -> None:
    """Guide the user through DCS, one theatre after the other, and capture each one's frequencies.

    The journey of ``veaf-tools dcs clear-ground-sweep``: write the mission to load, say what to do in
    DCS, wait until that map is loaded (nothing to press), capture, then the next map — and at the end,
    that DCS can be closed.

    Args:
        dcs_path: The DCS install (its terrains, and ``Beacons.lua`` for the TACAN).
        requested: Theatres to capture; empty means every installed one not captured yet.
        wait: Seconds to wait for each map.
        missions_dir: Where to write the missions; defaults to the Missions folder of the last-played DCS.
        serve_url: Where ``dcs-serve`` is expected; one is started when none answers.
        api_key: The key of a ``dcs-serve`` the user started, if any.
        bridge_lua: A local ``dcs-bridge.lua`` to embed in the capture missions, or ``None`` to download it.

    Raises:
        typer.Exit: On a missing ``--dcs-path``, no ``dcs-serve``, a map never loaded, or a failed capture.
    """
    from veaf_libs.dcs_bridge_capture import resolve_bridge_lua  # type: ignore[import-not-found]
    from veaf_libs.dcs_bridge_session import open_session  # type: ignore[import-not-found]
    from veaf_libs.diagnostics import find_dcs_write_dirs  # type: ignore[import-not-found]

    from veaf_build.dcs_data import airfield_freqs_session as session

    if not dcs_path:
        console.print("[red]--airfield-freqs --capture requires --dcs-path <DCS World install>[/red]")
        raise typer.Exit(code=1)
    install = Path(dcs_path)
    installed, set_aside = session.installed_theatres(install)
    if set_aside:
        console.print(
            f"[yellow]⚠ no blank mission can be made for {', '.join(set_aside)} (not in theatre-defaults.yaml): "
            "not captured.[/yellow]"
        )
    try:
        theatres = session.theatres_to_capture(installed, requested)
    except ValueError as exc:
        console.print(f"[red]✗ {exc}[/red]")
        raise typer.Exit(code=1) from exc
    if not theatres:
        console.print(
            "[green]Every installed theatre is already captured. Name one with --theatre to recapture it.[/green]"
        )
        return
    write_dirs = find_dcs_write_dirs()
    if not missions_dir and not write_dirs:
        console.print("[red]✗ no Saved Games/DCS folder found: pass --missions-dir.[/red]")
        raise typer.Exit(code=1)
    target_dir = Path(missions_dir) if missions_dir else write_dirs[0] / "Missions" / "VEAF-capture-frequencies"
    try:
        bridge_path = resolve_bridge_lua(bridge_lua)
        bridge = open_session(serve_url, api_key=api_key)
    except (RuntimeError, OSError) as exc:
        console.print(f"[red]✗ {exc}[/red]")
        raise typer.Exit(code=1) from exc
    try:
        _capture_each_theatre(theatres, target_dir, install, bridge_path, bridge, wait)
    finally:
        bridge.close()


def _capture_each_theatre(
    theatres: list[str], target_dir: Path, install: Path, bridge_path: Path, bridge: BridgeSession, wait: int
) -> None:
    """The loop of :func:`_capture_airfield_freqs`: one capture mission, one wait, one capture per map.

    Args:
        theatres: The maps to capture, in order.
        target_dir: Where to write the capture missions.
        install: The DCS install.
        bridge_path: The ``dcs-bridge.lua`` the missions embed.
        bridge: The open ``BridgeSession``.
        wait: Seconds to wait for each map.

    Raises:
        typer.Exit: On a map never loaded, or a failed capture.
    """
    from veaf_build.dcs_data import airfield_freqs_session as session

    console.print(
        f"\n[bold]{len(theatres)} map(s) to capture:[/bold] {', '.join(theatres)}\n"
        "For each one, the empty mission to load is written in DCS's Missions folder. Nothing to press here:\n"
        "this command sees the map arrive in DCS on its own, captures it in a second, and names the next one.\n"
    )
    for index, theatre in enumerate(theatres, start=1):
        mission = session.write_capture_mission(theatre, target_dir, bridge_path)
        console.print(
            f"[bold]({index}/{len(theatres)}) {theatre}[/bold] — in DCS:\n"
            f"  1. Mission > Open (or the Mission Editor), and open [bold]{mission}[/bold];\n"
            "  2. launch it, and take the [bold]spectator[/bold] slot (the mission holds no unit).\n"
            "  If DCS still has the previous map running, leave that mission first."
        )
        try:
            with console.status(f"Waiting for {theatre} to be loaded in DCS…"):
                session.wait_for_theatre(
                    bridge.run,
                    theatre,
                    wait,
                    on_other=lambda other: console.print(
                        f"  [yellow]DCS has {other} loaded — waiting for {theatre}.[/yellow]"
                    ),
                )
            path, records, tacans = session.capture_theatre(
                lambda code: bridge.run_in("gui", code, timeout=60.0), theatre, install
            )
            runway_path, runway_count = session.capture_runways(lambda code: bridge.run(code, timeout=60.0), theatre)
        except (TimeoutError, ValueError, RuntimeError) as exc:
            console.print(f"[red]✗ {exc}[/red]")
            console.print("[yellow]The maps captured so far are kept; run the same command again to resume.[/yellow]")
            raise typer.Exit(code=1) from exc
        sources = {s: sum(1 for r in records if r["source"] == s) for s in ("terrain", "radio", "none")}
        console.print(
            f"[green]✓ {theatre}: {len(records)} airfields (terrain config {sources['terrain']}, "
            f"Radio.lua {sources['radio']}, none {sources['none']}), {len(tacans)} TACAN → {path.name}; "
            f"{runway_count} runways → runways/{runway_path.name}[/green]\n"
        )
    console.print("[bold green]All maps captured — you can leave the mission and close DCS.[/bold green]")


@app.command(name="airfield-diagrams")
def airfield_diagrams(
    output: str = typer.Option(
        "build/airfield-diagrams", "--output", help="Folder the airfields-<Theatre>.json files are written to."
    ),
    theatre: list[str] = typer.Option([], "--theatre", help="A theatre to write (repeatable; default: every one)."),
    verbose: bool = typer.Option(False, help=VERBOSE_HELP),
) -> None:
    """Write one airfield file per theatre for the website's SITAC diagrams (FEAT-SITAC-AIRFIELD-DIAGRAMS).

    Runways, parking stands, frequencies, TACAN and ILS, from the data VMCT commits. See
    doc/developer/airfield-diagrams.md.
    """
    logger.set_verbose(verbose)
    from veaf_build.dcs_data import airfield_diagrams as diagrams

    written = diagrams.write_files(diagrams.load_sources(), Path(output), theatre)
    for path in written:
        console.print(f"  {path.name:<36} {path.stat().st_size / 1e3:7.1f} kB")
    console.print(f"[green]✓ {len(written)} airfield file(s) → {output}[/green]")


@app.command(name="nato-names")
def nato_names(
    output: str = typer.Option("build/nato-names", "--output", help="Folder the nato-names.json file is written to."),
    verbose: bool = typer.Option(False, help=VERBOSE_HELP),
) -> None:
    """Check the NATO names of the air defence types and write the website's file (FEAT-SITAC-NATO-NAMES).

    The table is veaf_libs/data/dcsUnits-nato-names.yaml. See doc/developer/nato-names.md.
    """
    logger.set_verbose(verbose)
    from veaf_build.dcs_data import nato_names as names

    table = names.load_table()
    errors = names.check(table, names.air_defence_types())
    if errors:
        for error in errors:
            console.print(f"[red]✗ {error}[/red]")
        raise typer.Exit(1)
    path = names.write_file(table, Path(output))
    named = sum(1 for entry in table["units"] if entry["nato"])
    console.print(f"[green]✓ {len(table['units'])} types, {named} with a NATO name → {path}[/green]")


@app.command(name="airspaces")
def airspaces(
    theatre: list[str] = typer.Option([], "--theatre", help="A theatre to write (repeatable; default: every one)."),
    output: str | None = typer.Option(
        None, "--output", help="Folder of the airspaces-<Theatre>.json files (default: the committed folder)."
    ),
    cache: str | None = typer.Option(
        None, "--cache", help="Cache of openAIP's raw answers (default: ~/.cache/veaf/openaip, outside the repository)."
    ),
    api_key: str | None = typer.Option(
        None, "--api-key", help="openAIP key (default: OPENAIP_API_KEY, then ~/.openaip-key). Never printed."
    ),
    refresh: bool = typer.Option(False, "--refresh", help="Fetch again the countries already cached."),
    merge: bool = typer.Option(
        False, "--merge", help="Only put the hand-drawn zones in the existing files: no openAIP call, no key."
    ),
    verbose: bool = typer.Option(False, help=VERBOSE_HELP),
) -> None:
    """Write one airspace file per theatre: openAIP's zones clipped to the theatre, plus the hand-drawn ones.

    For the website's SITAC layer (FEAT-SITAC-AIRSPACES). See doc/developer/airspaces.md.
    """
    logger.set_verbose(verbose)
    from veaf_build.dcs_data import airspaces as spaces

    folder = Path(output) if output else spaces.DEFAULT_OUTPUT_DIR
    try:
        if merge:
            written = spaces.merge_files(theatre, folder)
        else:
            cache_dir = Path(cache) if cache else spaces.DEFAULT_CACHE_DIR
            written = spaces.build_files(theatre, folder, cache_dir, api_key, refresh)
    except spaces.AirspacesError as error:
        console.print(f"[red]✗ {error}[/red]")
        raise typer.Exit(1) from error
    for path in written:
        counts = spaces.count_by_type(path)
        detail = ", ".join(f"{kind} {count}" for kind, count in counts.items())
        console.print(f"  {path.name:<34} {sum(counts.values()):5} ({detail})")
    _, zones = spaces.load_hand_zones()
    positions = yaml.safe_load((spaces.BOUNDS_FILE.parent / "airdrome-positions.yaml").read_text(encoding="utf-8"))[
        "theatres"
    ]
    for zone, airfield, offset in spaces.hand_zone_offsets(zones, positions):
        flag = "[yellow]beyond 1 NM[/yellow]" if offset is None or offset > 1 else "ok"
        shown = "airfield not found" if offset is None else f"{offset:.1f} NM"
        console.print(f"  hand zone {zone} ↔ {airfield}: {shown} {flag}")
    console.print(f"[green]✓ {len(written)} airspace file(s) → {folder}[/green]")


@app.command(name="terrain-data")
def terrain_data(
    grid_dir: str | None = typer.Argument(
        None, help="Folder holding the <Theatre>.terrain grids (default: <VEAF home>/terrain)."
    ),
    output: str = typer.Option("dist", "--output", help="Directory the terrain-data.json manifest is written to."),
    do_publish: bool = typer.Option(
        False, "--publish", help="Upload to the terrain-data GitHub release (created, not latest, when missing)."
    ),
    verbose: bool = typer.Option(False, help=VERBOSE_HELP),
) -> None:
    """Check the swept elevation grids and publish them as the terrain-data release.

    Without --publish, only checks each grid, writes the manifest and lists what would be uploaded.
    veaf-tools downloads a theatre's grid from that release when the workstation has none. See
    doc/developer/terrain-data.md.
    """
    logger.set_verbose(verbose)
    from veaf_libs.terrain_elevation import local_grid_dir  # type: ignore[import-not-found]

    from veaf_build import terrain_data_publish

    source = Path(grid_dir) if grid_dir else local_grid_dir()
    try:
        files, manifest_path = terrain_data_publish.prepare(source, Path(output))
    except ValueError as e:
        logger.error(str(e))
        return
    rows = terrain_data_publish.describe(manifest_path)
    for row in rows:
        console.print(f"  {row['file']:<28} {row['bytes'] / 1e6:6.1f} MB")
    console.print(f"  {manifest_path.name:<28} {manifest_path.stat().st_size / 1e3:6.1f} kB -> {manifest_path}")
    console.print(f"[bold]{len(rows)} grids, {sum(r['bytes'] for r in rows) / 1e6:.1f} MB[/bold]")
    if not do_publish:
        console.print("[yellow]Nothing uploaded: add --publish to update the terrain-data release.[/yellow]")
        return
    try:
        dropped = terrain_data_publish.dropped_theatres(manifest_path)
    except RuntimeError as e:
        logger.error(str(e))
        return
    if dropped:
        logger.error(
            f"{', '.join(dropped)} published but not in {source}: publishing would withdraw them. "
            "Publish from a folder holding every published grid."
        )
        return
    terrain_data_publish.publish(files, manifest_path)
    console.print(f"[green]OK[/green] https://github.com/{terrain_data_publish.REPOSITORY}/releases/tag/terrain-data")


@app.command(name="update-dcs-data")
def update_dcs_data(
    countries: bool = typer.Option(False, "--countries", help="Regenerate the DCS country name->id table."),
    units: bool = typer.Option(False, "--units", help="Regenerate the DCS units database (YAML + dcsUnits.lua)."),
    radio: bool = typer.Option(False, "--radio", help="Regenerate the DCS aircraft radio specs."),
    airdromes: bool = typer.Option(
        False,
        "--airdromes",
        help="Regenerate the airdrome name->id and position tables from the dcs-world-schema reference data "
        "(committed runtime dumps for a theatre it lacks).",
    ),
    parking: bool = typer.Option(
        False, "--parking", help="Regenerate the bundled parking-stand table from committed parking dumps."
    ),
    airfield_freqs: bool = typer.Option(
        False,
        "--airfield-freqs",
        help="Regenerate the airfield ATC-frequency table and the default airports-* channel collections "
        "from the committed captures (with --capture: capture the running theatre first, needs --dcs-path; "
        "with --dcs-path alone: read TACAN and ILS again from the install's Beacons.lua).",
    ),
    cockpit_controls: bool = typer.Option(
        False, "--cockpit-controls", help="Regenerate the cockpit-control indexes (needs --dcs-path)."
    ),
    payloads: bool = typer.Option(
        False, "--payloads", help="Regenerate the DCS default loadouts table from an install (needs --dcs-path)."
    ),
    aircraft: str | None = typer.Option(
        None, "--aircraft", help="With --cockpit-controls: index only this module folder, e.g. F-16C."
    ),
    cities: bool = typer.Option(
        False,
        "--cities",
        help="Merge the towns of --dcs-path's terrains into cities.yaml and render veafCities.lua "
        "(without --dcs-path: re-render only).",
    ),
    dcs_path: str | None = typer.Option(
        None,
        "--dcs-path",
        help="Path to a DCS World install (for --airfield-freqs, --cockpit-controls, --cities, --payloads).",
    ),
    inject_bridge: str | None = typer.Option(
        None, "--inject-bridge", help="With --airdromes: embed the dcs-bridge into this .miz (makes a bridge mission)."
    ),
    capture: bool = typer.Option(
        False,
        "--capture",
        help="With --airdromes: capture airdromes from the running bridge mission, then merge. "
        "With --airfield-freqs: capture each theatre's ATC frequencies through the VEAF bridge.",
    ),
    theatre: list[str] | None = typer.Option(
        None,
        "--theatre",
        help="With --airfield-freqs --capture: a map to capture (repeatable; default every installed one not captured yet).",
    ),
    wait: int = typer.Option(
        900, "--wait", min=0, help="With --airfield-freqs --capture: seconds to wait for each map."
    ),
    missions_dir: str | None = typer.Option(
        None,
        "--missions-dir",
        help="With --airfield-freqs --capture: where to write the missions to load (default: DCS's Missions folder).",
    ),
    serve_url: str = typer.Option(DEFAULT_SERVE_URL, "--serve-url", help="dcs-serve base URL for --capture."),
    api_key: str | None = typer.Option(
        None, "--api-key", envvar="DCS_BRIDGE_API_KEY", help="dcs-serve superuser Bearer token for --capture."
    ),
    bridge_lua: str | None = typer.Option(
        None,
        "--bridge-lua",
        help="Local dcs-bridge.lua to embed for --inject-bridge and --airfield-freqs --capture (default: download).",
    ),
    all_data: bool = typer.Option(False, "--all", help="Regenerate every datamine-sourced artifact."),
) -> None:
    """Regenerate the DCS reference data committed in this repository.

    Datamine-sourced artifacts are generated from the Quaggles/dcs-lua-datamine
    dump at the pinned ref (`veaf_build.dcs_data.datamine.DATAMINE_REF`), and the
    airdromes from the dcs-world-schema reference database at a pinned release
    (`veaf_build.dcs_data.reference`), so the output is reproducible and CI fails if
    a committed artifact drifts. With no flag, every pure artifact (countries, units,
    airdromes) is regenerated; radio (manual overlays) and airfield-freqs / cities /
    payloads / cockpit-controls (install-dependent) are excluded from --all and must
    be requested explicitly.
    """
    from veaf_build.dcs_data import countries as countries_provider
    from veaf_build.dcs_data import units as units_provider
    from veaf_build.dcs_data import units_lua
    from veaf_build.dcs_data.datamine import DATAMINE_REF

    run_all = all_data or not (
        countries or units or radio or airdromes or parking or airfield_freqs or cockpit_controls or cities or payloads
    )
    ref_short = DATAMINE_REF[:8]

    if airdromes or run_all:
        from pathlib import Path

        from veaf_libs import dcs_bridge_capture as capture_mod  # type: ignore[import-not-found]

        from veaf_build.dcs_data import airdromes as airdromes_provider

        # --inject-bridge and --capture belong to --airdromes: a plain run never touches DCS.
        inject_bridge = inject_bridge if airdromes else None
        capture_airbases = capture and airdromes

        if inject_bridge:
            lua = capture_mod.resolve_bridge_lua(bridge_lua)
            res = capture_mod.inject_bridge(Path(inject_bridge), lua)
            console.print(
                f"[green]✓ dcs-bridge injected into {inject_bridge} (trigger #{res['trigger_index']})[/green]"
            )

        if capture_airbases:
            console.print(f"[cyan]Capturing airbases from the running mission via {serve_url}...[/cyan]")
            # Falls back to the api_key in a dcs-serve.yaml / dcs-client.yaml nearby.
            key = capture_mod.resolve_api_key(api_key)
            theatre, airbases = capture_mod.capture_airbases(serve_url, key)
            dump_path = capture_mod.write_airbase_dump(theatre, airbases, airdromes_provider.DUMPS_DIR)
            console.print(f"[green]✓ captured theatre '{theatre}' ({len(airbases)} airbases) → {dump_path}[/green]")

        # Regenerate from the reference and the committed dumps, unless the run only injected the bridge.
        if capture_airbases or not inject_bridge:
            from veaf_build.dcs_data.reference import REFERENCE_TAG, open_reference

            console.print(
                f"[cyan]Generating airdrome tables (dcs-world-schema {REFERENCE_TAG}, dumps for the rest)...[/cyan]"
            )
            with open_reference() as connection:
                count = airdromes_provider.generate(reference=airdromes_provider.reference_airbases(connection))
            console.print(f"[green]✓ {count} airfields written[/green]")

    if parking:
        from veaf_build.dcs_data import parking as parking_provider

        console.print("[cyan]Generating slimmed parking table from committed parking dumps...[/cyan]")
        written = parking_provider.generate()
        console.print(f"[green]✓ parking data written for {written} theatre(s)[/green]")

    if airfield_freqs:
        from veaf_build.dcs_data import airfield_freqs as airfield_freqs_provider

        if capture:
            _capture_airfield_freqs(dcs_path, theatre or [], wait, missions_dir, serve_url, api_key, bridge_lua)
        elif dcs_path:
            # no DCS running needed: TACAN and ILS are a file of the install (FEAT-SITAC-AIRFIELD-DIAGRAMS)
            # `pathlib.Path`: this function imports `Path` again further down, which makes the name local here
            import pathlib

            for name, (tacans, ils) in airfield_freqs_provider.refresh_beacons(pathlib.Path(dcs_path)).items():
                console.print(f"[green]✓ {name}: {tacans} TACAN, {ils} airfields with an ILS (Beacons.lua)[/green]")

        console.print("[cyan]Generating airfield ATC-frequency table and channel collections from dumps...[/cyan]")
        count = airfield_freqs_provider.generate()
        console.print(
            f"[green]✓ {count} airfields → {airfield_freqs_provider.DEFAULT_OUTPUT.name} "
            f"and the airports-* collections of the default presets.yaml[/green]"
        )

    if cities:
        from pathlib import Path

        from veaf_build.dcs_data import cities as cities_provider

        replaced = cities_provider.generate([Path(dcs_path)] if dcs_path else [])
        for theatre, count in sorted(replaced.items()):
            console.print(f"[green]✓ {theatre}: {count} towns[/green]")
        console.print("[green]✓ veafCities.lua rendered from cities.yaml[/green]")

    if cockpit_controls:
        if not dcs_path:
            console.print("[red]--cockpit-controls requires --dcs-path <DCS World install>[/red]")
            raise typer.Exit(code=1)
        from pathlib import Path

        from veaf_build.dcs_data import cockpit_controls as cockpit_controls_provider

        console.print(f"[cyan]Indexing cockpit controls from {dcs_path}...[/cyan]")
        written = cockpit_controls_provider.generate(Path(dcs_path), only=aircraft)
        if not written:
            console.print("[yellow]No indexed module is installed here — nothing written.[/yellow]")
        for module, (control_count, skipped) in written.items():
            console.print(f"[green]✓ {module}: {control_count} controls[/green]")
            if skipped:
                console.print(
                    f"  [yellow]{skipped} element(s) skipped — built in a shape the parser cannot read[/yellow]"
                )

    if payloads:
        if not dcs_path:
            console.print("[red]--payloads requires --dcs-path <DCS World install>[/red]")
            raise typer.Exit(code=1)
        from pathlib import Path

        from veaf_build.dcs_data import payloads as payloads_provider

        unreadable: list[Path] = []
        count = payloads_provider.generate(Path(dcs_path), skipped=unreadable)
        console.print(f"[green]✓ {count} loadouts → {payloads_provider.DEFAULT_OUTPUT.name}[/green]")
        for path in unreadable:
            console.print(f"  [yellow]skipped {path.name}: real Lua (computed CLSIDs), not readable as data[/yellow]")

    if run_all or countries:
        console.print(f"[cyan]Generating DCS country table (datamine@{ref_short})...[/cyan]")
        count = countries_provider.generate()
        console.print(f"[green]✓ {count} countries written[/green]")

    if run_all or units:
        console.print(f"[cyan]Generating DCS units database (datamine@{ref_short})...[/cyan]")
        count = units_provider.generate()
        rendered = units_lua.generate()
        console.print(f"[green]✓ {count} units written (dcsUnits.yaml + dcsUnits.lua: {rendered})[/green]")

    # Radio is regenerated only when explicitly requested (--radio), even under --all. The generator
    # applies dcs-radio-specs-overrides.yaml (#680) and rewrites only the tagged blocks of the doc
    # page (#734): nothing is left to re-apply by hand (FIX-DOC-REVIEW-6-44-CLI 05).
    if radio:
        console.print(f"[cyan]Generating DCS radio specs (datamine@{ref_short})...[/cyan]")
        from veaf_build.radio_specs_updater import main as update_radio

        update_radio()
        console.print("[green]✓ radio specs written[/green]")
    elif run_all:
        console.print("[yellow]Skipping radio specs under --all: regenerate them with --radio.[/yellow]")


@app.command()
def about() -> None:
    """Show information about the VEAF Tools build system."""
    url = "https://www.veaf.org"
    console.print(__doc__)
    console.print("[bold green]The VEAF - Virtual European Air Force[/bold green]")
    console.print(
        "The VEAF is a community of virtual pilots dedicated to creating and flying high-quality missions in DCS World."
    )
    console.print(f"Website: {url}", style="blue")
    # Same prompt, same abort as `veaf-tools about` had (FIX-ABOUT-NONINTERACTIVE).
    if confirm("Do you want to open the VEAF website in your browser?"):
        typer.launch(url)


def main() -> None:
    """Main entry point."""
    try:
        app()
    finally:
        logger.stop_status()
