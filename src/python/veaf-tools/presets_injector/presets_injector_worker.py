"""
Worker module for the VEAF Presets Injector Package.
"""

import copy
from dataclasses import dataclass, field
from pathlib import Path
from typing import Any

import yaml
from mission_tools import Group, write_miz
from mission_tools.miz_tools import list_members, rewrite_miz_members
from veaf_libs.group_injector_worker import GroupInjectorWorker
from veaf_libs.i18n import t, tn
from veaf_libs.logger import logger
from veaf_libs.progress import spinner_context

from .presets_manager import PresetDefinition, PresetsManager, is_presets_kneeboard_page, log_capacity_truncations
from .radio_frequency_validator import (
    ChannelFrequency,
    FrequencyIssue,
    collect_invalid_channel_frequencies,
    fits_human_radio,
    get_human_radio,
    get_valid_ranges,
    is_kneeboard_only,
    is_strict,
    validate_frequencies,
    validate_frequency,
    warn_invalid_channel_frequencies,
)

# FIX-DYNSLOT-RADIO-UNITS: a group's primary `frequency` is a VHF/UHF (or FM)
# radio. Anything below this is an ADF/HF channel (kHz, e.g. the Yak-52 ARK-15M
# at 0.625 MHz) that must never be promoted to the primary radio — DCS rejects
# the mission with "Fréquence invalide 0.625 MHz". Lowest real primary radio is
# FM at 30 MHz; ADF (≤ ~1.8 MHz) and HF sit well below.
_MIN_PRIMARY_RADIO_MHZ = 30.0


def _is_valid_primary_frequency(freq_mhz: float) -> bool:
    """Whether *freq_mhz* may be a group's primary radio frequency.

    A primary radio is VHF/UHF/FM; anything below ``_MIN_PRIMARY_RADIO_MHZ`` is an
    ADF/HF (kHz-range) channel that DCS rejects as a primary frequency. Used by the
    promotion guard, which has no per-aircraft context.
    """
    return freq_mhz >= _MIN_PRIMARY_RADIO_MHZ


def _is_valid_primary_frequency_for_unit(unit_type: str | None, freq_mhz: float) -> bool:
    """Whether *freq_mhz* may be *unit_type*'s primary radio frequency (build-time safety net).

    Like ``_is_valid_primary_frequency`` but spec-aware: a sub-VHF frequency is still
    valid when the aircraft's genuine primary radio is HF and DCS strictly validates it
    (e.g. the MiG-15bis RSI-6K at 3.75–5.0 MHz), or when it sits inside the aircraft's
    bounded ``HumanRadio`` — the range the Mission Editor itself checks (the La-7 at
    3.7–6.06 MHz since DCS 2.9.31). DCS itself writes and accepts that frequency on
    extract, so the blanket floor would be a false positive. Aircraft whose primary is
    VHF/UHF (Yak-52 ARK-15M, Ka-50 ARK-22…) keep the floor, so an ADF channel
    mistakenly promoted to the primary is still caught.
    """
    if _is_valid_primary_frequency(freq_mhz):
        return True
    if unit_type is None:
        return False
    if (human_radio := get_human_radio(unit_type)) is not None and human_radio.contains(freq_mhz):
        return True
    return is_strict(unit_type) and bool(validate_frequency(unit_type, freq_mhz))


def _report_path(path: Path | None, base: Path) -> str:
    """Name *path* in a committed report: relative to *base* when inside it, absolute otherwise.

    Args:
        path: The file to name; ``None`` when there is none.
        base: The report's folder.

    Returns:
        A POSIX relative path (``src/presets.yaml``), or the path as given when it lies outside *base*.
    """
    if path is None:
        return "—"
    try:
        return path.resolve().relative_to(base.resolve()).as_posix()
    except ValueError:
        return str(path)


@dataclass
class _PendingFreqWarning:
    """Aggregated data for a deferred radio-frequency warning keyed by unit_type."""

    group_names: list[str] = field(default_factory=list)
    channels: list[ChannelFrequency] = field(default_factory=list)
    coalition: str = "blue"
    aircraft_category: str = "plane"


#: The AI tasks whose frequency a pilot calls: an AWACS and a tanker are of no use off the radios.
_SUPPORT_TASKS = ("AWACS", "Refueling")


@dataclass(frozen=True)
class SupportFrequencyGap:
    """An AWACS or a tanker of a coalition whose frequency no preset injected for that coalition carries."""

    group_name: str
    coalition: str
    task: str
    freq_mhz: float


def remove_presets_kneeboard_pages(miz_file_path: Path) -> list[str]:
    """Remove every kneeboard page of the presets step from a ``.miz``, for a build with that step disabled.

    Issue #1271: with ``presets: false`` the presets worker does not run, and the pages of an earlier build,
    back through the mission folder, stayed in the built mission. A page added by hand stays.

    Args:
        miz_file_path: The ``.miz`` to clean, rewritten in place only when it holds such a page.

    Returns:
        The members removed, sorted.
    """
    stale = sorted(member for member in list_members(miz_file_path) if is_presets_kneeboard_page(member))
    if stale:
        rewrite_miz_members(miz_file_path, {}, removed=set(stale))
        logger.info(tn("presets_injector.stale_kneeboard_pages", len(stale)))
    return stale


class PresetsInjectorWorker(GroupInjectorWorker):
    """
    Worker class that provides presets injection features.
    """

    def __init__(
        self,
        presets_file: Path | None,
        input_mission: Path | None,
        output_mission: Path | None,
        generate_kneeboards: bool = True,
    ):
        self.presets_file = presets_file
        # When False, radio presets are still injected but no kneeboard PNG is
        # generated (FEAT-PRESETS-KNEEBOARD-TOGGLE / pipeline.presets.kneeboards).
        self.generate_kneeboards = generate_kneeboards
        self.groups: dict[str, Group] = {}
        self.presets_manager: PresetsManager = PresetsManager()
        # ADR 0012: presets actually injected, keyed by (coalition, concrete
        # unit_type) — drives one kneeboard PNG per aircraft type.
        self._injected_presets: dict[tuple[str, str], PresetDefinition] = {}
        # Pending frequency warnings keyed by unit_type; aggregated before emission.
        self._pending_freq_warnings: dict[str, _PendingFreqWarning] = {}
        # Resolved frequency issues populated after process_groups(); used by generate_validation_report().
        self._freq_issues: list[FrequencyIssue] = []
        # unit_type → channel-1 frequency that was *not* promoted to the group's primary
        # because it falls outside the airframe's HumanRadio range; reported once per type.
        self._skipped_primary_promotions: dict[str, float] = {}
        # The frequency such a group stays on, so the log says what the type got and not only what it did not.
        self._kept_primary_frequencies: dict[str, float] = {}
        # AWACS and tankers no injected preset reaches; populated by process_groups().
        self.support_gaps: list[SupportFrequencyGap] = []
        super().__init__(config_file=presets_file, input_mission=input_mission, output_mission=output_mission)

    def load_config(self) -> Any:
        """Load configuration from YAML file."""
        presets_manager = PresetsManager()
        try:
            if self.presets_file:
                presets_manager.read_yaml(self.presets_file)
        except Exception as e:
            logger.error(
                t("presets_injector.error.load_config", path=self.presets_file, error=str(e)),
                exception_type=RuntimeError,
            )
        self.presets_manager = presets_manager
        return presets_manager

    def add_group(self, group: Group) -> None:
        if group.name:
            self.groups[group.name] = group

    def process_group(self, group: Group) -> None:
        """Collect the group; actual preset injection happens in process_groups()."""
        self.add_group(group)

    def _drop_out_of_range_channels(self, group: Group, preset_definition: PresetDefinition) -> PresetDefinition:
        """Return a copy of the preset with channels out of range for the aircraft removed.

        DCS refuses to save a mission if *any* radio channel is outside the
        aircraft's valid frequency ranges. Rather than overwrite a partially
        compatible radio with an unsaveable set, the out-of-range channels are
        dropped and the in-range ones kept. Empty presets and unknown aircraft
        (no spec data) are returned unchanged.

        Args:
            group: The aircraft group being processed.
            preset_definition: The preset resolved for that group.

        Returns:
            The preset to inject — the original when nothing is out of range, else
            a filtered copy.
        """
        if preset_definition == PresetDefinition.EMPTY or not group.unit_type:
            return preset_definition
        if get_valid_ranges(group.unit_type) is None:
            return preset_definition
        all_freqs = [
            ch.freq
            for radio in preset_definition.radios.values()
            for ch in radio.channels
            if isinstance(ch.freq, (int, float))
        ]
        invalid = set(validate_frequencies(group.unit_type, all_freqs))
        if not invalid:
            return preset_definition
        filtered = copy.deepcopy(preset_definition)
        for radio in filtered.radios.values():
            radio.channels = [
                ch for ch in radio.channels if not (isinstance(ch.freq, (int, float)) and ch.freq in invalid)
            ]
        return filtered

    def process_units(self, group: Group, preset_definition: PresetDefinition) -> int:
        nb_units_processed = 0
        # Drop channels DCS would reject for this aircraft (keeps the mission saveable);
        # the original preset is still used below to report which channels were dropped.
        inject_preset = self._drop_out_of_range_channels(group, preset_definition)
        if units := group.group_dcs.get("units", {}):
            for unit in [u for u in units if u.get("skill", "") in ["Client", "Player"]]:
                nb_units_processed += 1
                unit["Radio"] = inject_preset.to_dict()
                if inject_preset == PresetDefinition.EMPTY:
                    if "frequency" in group.group_dcs:
                        del group.group_dcs["frequency"]
                elif first_freq := inject_preset.get_freq_of_first_channel_of_first_radio():
                    # FM-primary radios (Gazelle, Ka-50…) have HumanRadio in VHF/UHF range:
                    # injecting the FM channel freq would make the ME flag it as invalid.
                    # Likewise an ADF/HF channel (sub-VHF, e.g. ARK-15M 0.625 MHz) must
                    # not become the primary frequency — DCS rejects it (FIX-DYNSLOT-RADIO-UNITS).
                    # Finally the channel must fall inside the airframe's own HumanRadio range,
                    # which can be far narrower than its preset range (FW-190: 38.4–42.4 MHz
                    # primary vs 38–156 MHz presets — FIX-PRIMARY-FREQ-HUMANRADIO). When it does
                    # not, the key is left alone so the group keeps DCS's valid default.
                    first_radio_type = next(iter(inject_preset.radios.values())).radio_type
                    if first_radio_type != "fm" and _is_valid_primary_frequency(first_freq):
                        unit_type = group.unit_type
                        if unit_type and not fits_human_radio(unit_type, first_freq):
                            self._skipped_primary_promotions[unit_type] = first_freq
                            kept = group.group_dcs.get("frequency")
                            if isinstance(kept, (int, float)):
                                self._kept_primary_frequencies[unit_type] = float(kept)
                        else:
                            group.group_dcs["frequency"] = first_freq

        if preset_definition != PresetDefinition.EMPTY and group.unit_type:
            channel_freqs = [
                ChannelFrequency(
                    freq_mhz=ch.freq,
                    radio_key=radio.name,
                    radio_collection=radio.collection_name or "",
                    radio_title=radio.title or radio.name,
                    channel=ch.number,
                    channel_title=ch.title or "",
                )
                for radio in preset_definition.radios.values()
                for ch in radio.channels
                if isinstance(ch.freq, (int, float))
            ]
            # Collect instead of warning immediately; emit aggregated per unit_type later.
            # Merge channel_freqs so subsequent groups with the same unit_type don't lose their invalids.
            key = group.unit_type
            if key not in self._pending_freq_warnings:
                self._pending_freq_warnings[key] = _PendingFreqWarning(
                    coalition=group.coalition or "blue",
                    aircraft_category=group.aircraft_type or "plane",
                )
            entry = self._pending_freq_warnings[key]
            entry.group_names.append(group.name or "")
            for ch in channel_freqs:
                if ch not in entry.channels:
                    entry.channels.append(ch)

        return nb_units_processed

    def _preset_radio_compatible(self, group: Group, preset_definition: PresetDefinition) -> bool:
        """Whether the resolved preset fits the aircraft's radio hardware.

        Returns ``False`` only when *every* preset frequency is out of range for a
        known aircraft — e.g. a UHF/VHF preset resolved (via an ``all`` fallback)
        for a Yak-52, whose only radio is the sub-MHz ARK-15M. Injecting such a
        preset would overwrite the correct radio with frequencies the DCS Mission
        Editor refuses to save, so the injection is skipped and the original radio
        kept. Empty presets and unknown aircraft (no spec data) are always
        treated as compatible.

        Args:
            group: The aircraft group being processed.
            preset_definition: The preset resolved for that group.

        Returns:
            ``True`` if at least one preset frequency is valid (or compatibility
            cannot be determined), ``False`` if the preset is wholly incompatible.
        """
        if preset_definition == PresetDefinition.EMPTY or not group.unit_type:
            return True
        if get_valid_ranges(group.unit_type) is None:
            return True
        freqs = [
            ch.freq
            for radio in preset_definition.radios.values()
            for ch in radio.channels
            if isinstance(ch.freq, (int, float))
        ]
        if not freqs:
            return True
        return len(validate_frequencies(group.unit_type, freqs)) < len(freqs)

    def _describe_skipped_promotion(self, unit_type: str, freq: float) -> str:
        """Say, for a type whose channel 1 could not become its primary frequency, what it got instead.

        Args:
            unit_type: The aircraft type.
            freq: The channel 1 frequency that was not promoted, in MHz.

        Returns:
            ``"<type> (<freq> MHz, primary limited to a–b MHz, stays on <kept> MHz)"``, each part only when known.
        """
        parts = [f"{freq} MHz"]
        if hr := get_human_radio(unit_type):
            parts.append(f"primary limited to {hr.min_mhz}–{hr.max_mhz} MHz")
        if (kept := self._kept_primary_frequencies.get(unit_type)) is not None:
            parts.append(f"stays on {kept} MHz")
        return f"{unit_type} ({', '.join(parts)})"

    def process_groups(self, silent: bool = False) -> None:
        """Inject presets into all human-piloted groups."""
        if not silent:
            logger.info(tn("presets_injector.processing_groups", len(self.groups)))

        nb_units_processed = 0
        nb_groups_without_preset = 0
        for group in [g for g in self.groups.values() if g.human_pilot]:
            if preset_definition := self.presets_manager.get_radios_for(
                coalition=group.coalition,
                aircraft_type=group.aircraft_type,
                unit_type=group.unit_type if group.unit_type is not None else "all",
            ):
                if not self._preset_radio_compatible(group, preset_definition):
                    logger.warning(
                        t(
                            "presets_injector.skip_incompatible_radio",
                            group=group.name,
                            unit_type=group.unit_type,
                        )
                    )
                    continue
                preset_definition.used_in_mission = True
                # ADR 0012: record the injected preset per (coalition, concrete
                # unit_type) so the kneeboard step renders one page per type.
                if group.unit_type:
                    self._injected_presets[(group.coalition, group.unit_type)] = preset_definition
                if is_kneeboard_only(group.unit_type or ""):
                    # Flaming Cliffs: the plate is recorded above, and that is the whole deliverable.
                    # These airframes expose no settable radio — 110 FC3 player slots across 40 real
                    # VEAF missions carry no `Radio` table, against 2105 non-FC3 slots that do — so
                    # writing one would put data in the mission that DCS has nowhere to read
                    # (FIX-RADIO-LAYOUT-GAPS ticket 03, David's decision of 2026-08-10). Their pilots
                    # dial these frequencies into SRS by hand, off the plate.
                    logger.debug(
                        f"Kneeboard-only preset '{preset_definition}' for group '{group.name}' "
                        f"(type: {group.unit_type}): plate rendered, nothing written into the mission"
                    )
                    continue
                logger.debug(
                    f"Injecting preset '{preset_definition}' into group '{group.name}' (type: {group.unit_type}, aircraft: {group.aircraft_type}, country: {group.country}, coalition: {group.coalition})"
                )
                group.group_dcs["radioSet"] = preset_definition != PresetDefinition.EMPTY
                group.group_dcs["communication"] = False
                nb_units_processed += self.process_units(group, preset_definition)
            else:
                nb_groups_without_preset += 1

        # FIX-RADIO-CAPACITY-FOLLOWUP: one warning for every radio the build cut, not one each.
        log_capacity_truncations(self.presets_manager._capacity_warned)

        if not silent and self._skipped_primary_promotions:
            details = ", ".join(
                self._describe_skipped_promotion(unit_type, freq)
                for unit_type, freq in sorted(self._skipped_primary_promotions.items())
            )
            logger.detail(t("presets_injector.primary_freq_not_promoted", details=details))

        if not silent:
            logger.detail(tn("presets_injector.injected", nb_units_processed))
            # A bare "0 injected" reads like a failure; say how many human groups had no
            # matching preset in presets.yaml so the outcome is unambiguous.
            if nb_groups_without_preset:
                logger.detail(tn("presets_injector.no_preset", nb_groups_without_preset))

        # FIX-DYNSLOT-RADIO-UNITS: a primary `frequency` below the VHF floor
        # (ADF/HF, e.g. an ARK-15M 0.625 MHz mistakenly set as the radio) makes
        # DCS refuse to save the mission ("Fréquence invalide 0.625 MHz"). Fail
        # the build now, with the offending groups, rather than shipping a .miz
        # the Mission Editor rejects.
        invalid_primary = [
            (g.name, freq)
            for g in self.groups.values()
            if g.human_pilot
            and isinstance((freq := g.group_dcs.get("frequency")), (int, float))
            and not _is_valid_primary_frequency_for_unit(g.unit_type, freq)
        ]
        if invalid_primary:
            details = ", ".join(f"{name} ({freq} MHz)" for name, freq in invalid_primary)
            logger.error(
                t("presets_injector.invalid_primary_frequency", min=_MIN_PRIMARY_RADIO_MHZ, details=details),
                exception_type=ValueError,
            )

        # Emit one warning per unit_type, listing all affected groups together.
        if self._pending_freq_warnings:
            warned_unit_types: dict[str, _PendingFreqWarning] = {}
            for unit_type, entry in self._pending_freq_warnings.items():
                if warn_invalid_channel_frequencies(
                    group_names=entry.group_names,
                    unit_type=unit_type,
                    channels=entry.channels,
                    coalition=entry.coalition,
                    aircraft_category=entry.aircraft_category,
                ) and is_strict(unit_type):
                    warned_unit_types[unit_type] = entry
            if warned_unit_types:
                yaml_lines = []
                for unit_type, entry in warned_unit_types.items():
                    yaml_lines.extend(
                        [
                            f"      {entry.coalition}:",
                            f"        {entry.aircraft_category}:",
                            f"          {unit_type}: none",
                        ]
                    )
                yaml_block = "\n".join(yaml_lines)
                logger.warning(t("presets_injector.freq_warn.disable_tip", yaml_block=yaml_block))
            # Collect all issues (strict + non-strict) for the validation report before clearing.
            self._freq_issues = sorted(
                (
                    issue
                    for unit_type, entry in self._pending_freq_warnings.items()
                    if (
                        issue := collect_invalid_channel_frequencies(
                            group_names=entry.group_names,
                            unit_type=unit_type,
                            channels=entry.channels,
                            coalition=entry.coalition,
                            aircraft_category=entry.aircraft_category,
                        )
                    )
                    is not None
                ),
                key=lambda i: (not i.strict, i.unit_type),
            )
            self._pending_freq_warnings.clear()

        self.support_gaps = self._find_support_gaps()
        for gap in self.support_gaps:
            logger.warning(
                t(
                    "presets_injector.support_gap",
                    group=gap.group_name,
                    task=gap.task,
                    freq=gap.freq_mhz,
                    coalition=gap.coalition,
                )
            )

    def _find_support_gaps(self) -> list[SupportFrequencyGap]:
        """Return the AWACS and tankers whose frequency is on no preset injected for their coalition.

        A coalition that received no preset is not checked: with no plan there is nothing to be missing from.

        Returns:
            The gaps, in the groups' order.
        """
        planned: dict[str, list[float]] = {}
        for (coalition, _), preset in self._injected_presets.items():
            planned.setdefault(coalition, []).extend(
                ch.freq
                for radio in preset.radios.values()
                for ch in radio.channels
                if isinstance(ch.freq, (int, float))
            )
        gaps = []
        for group in self.groups.values():
            task = group.group_dcs.get("task")
            freq = group.group_dcs.get("frequency")
            if group.human_pilot or task not in _SUPPORT_TASKS or not isinstance(freq, (int, float)):
                continue
            freqs = planned.get(group.coalition or "")
            if freqs is not None and not any(abs(freq - f) < 0.0005 for f in freqs):
                gaps.append(SupportFrequencyGap(group.name or "", group.coalition or "", str(task), float(freq)))
        return gaps

    def collect_freq_issues(self) -> list[FrequencyIssue]:
        """Return the resolved frequency issues collected during the last process_groups() call.

        Issues are populated during process_groups() before the pending warnings are cleared,
        so this method is safe to call after work() has completed.

        Returns:
            List of FrequencyIssue, strict types first, then informational, both sorted by unit_type.
        """
        return self._freq_issues

    def generate_validation_report(self, output_path: Path, mission_label: str | None = None) -> int:
        """Write a Markdown validation report of all radio frequency issues to output_path.

        Reports every aircraft type with out-of-range preset frequencies, split into two sections:
        - Critical (dcs_rejects_on_load): DCS will reject the mission at load.
        - Informational: DCS stores but ignores the frequencies.

        Missions commit this report, so it names no machine and no day: no date, and a file inside the
        report's folder is named relative to it (FIX-OPEN-TRAINING-CAUCASUS-FINDINGS ticket 04). The
        same findings from another worktree, machine or day write the same bytes.

        Args:
            output_path: Destination .md file.
            mission_label: How to name the mission; the build passes its base name, since the ``.miz``
                carries the build date. ``None`` names the input mission's file.

        Also lists the AWACS and tankers no preset reaches (`support_gaps`), and each channel a
        channel list drops for lacking its band.

        Returns:
            Total number of issues found, support gaps and dropped channels included (0 means all
            presets are valid).
        """
        issues = self.collect_freq_issues()
        strict_issues = [i for i in issues if i.strict]
        info_issues = [i for i in issues if not i.strict]

        lines: list[str] = [
            t("presets_injector.report.title"),
            "",
            f"{t('presets_injector.report.presets_file', path=_report_path(self.presets_file, output_path.parent))}  ",
            t(
                "presets_injector.report.mission",
                path=mission_label or _report_path(self.input_mission, output_path.parent),
            ),
            "",
        ]

        def _render_issue(issue: FrequencyIssue) -> list[str]:
            groups_str = ", ".join(f"`{g}`" for g in issue.group_names)
            ranges_str = ", ".join(f"{r.min_mhz}–{r.max_mhz} MHz ({r.modulation})" for r in issue.valid_ranges)
            block = [
                f"### {issue.unit_type}",
                f"{t('presets_injector.report.groups', groups=groups_str)}  ",
                t("presets_injector.report.valid_ranges", ranges=ranges_str),
                "",
                t("presets_injector.report.table_header"),
                "|---------|-------|-----------------|------------|-------|",
            ]
            for ch in issue.invalid_channels:
                block.append(
                    f"| {ch.channel} | {ch.channel_title or '—'} | {ch.freq_mhz} | {ch.radio_collection} | {ch.radio_key} |"
                )
            if not issue.strict:
                # `none` would strip every preset of the type, the ones in range too, to quiet a
                # frequency DCS ignores anyway: two assistants did just that (FEAT-AI-ZERO-SETUP).
                return [*block, "", t("presets_injector.report.info_no_action"), ""]
            block += [
                "",
                t("presets_injector.report.silence_hint"),
                "```yaml",
                "presets_assignments:",
                f"  {issue.coalition}:",
                f"    {issue.aircraft_category}:",
                f"      {issue.unit_type}: none",
                "```",
                "",
            ]
            return block

        if strict_issues:
            lines += [
                t("presets_injector.report.section_critical"),
                "",
                tn("presets_injector.report.affected_count", len(strict_issues)),
                "",
            ]
            for issue in strict_issues:
                lines += _render_issue(issue)

        if info_issues:
            lines += [
                t("presets_injector.report.section_info"),
                "",
                tn("presets_injector.report.affected_count", len(info_issues)),
                "",
            ]
            for issue in info_issues:
                lines += _render_issue(issue)

        if self.support_gaps:
            lines += [
                t("presets_injector.report.section_support"),
                "",
                t("presets_injector.report.support_header"),
                "|--------|------|-----------------|-----------|",
            ]
            lines += [f"| `{g.group_name}` | {g.task} | {g.freq_mhz} | {g.coalition} |" for g in self.support_gaps]
            lines.append("")

        dropped = self.presets_manager.dropped_channel_warnings()
        if dropped:
            lines += [t("presets_injector.report.section_dropped"), ""]
            lines += [f"- {message}" for message in dropped]
            lines.append("")

        total = len(issues) + len(self.support_gaps) + len(dropped)
        if not total:
            lines += [t("presets_injector.report.all_valid"), ""]

        output_path.write_text("\n".join(lines), encoding="utf-8")
        logger.info(tn("presets_injector.validation_report.written", total, path=output_path))
        return total

    def write_mission(self, silent: bool = False) -> None:
        """Write the mission file, including kneeboard pages if generated."""
        if not silent:
            logger.info(t("group_injector.writing_mission"))

        additional_files = {}
        if self.presets_manager.presets_images:
            # ADR 0012: keys are full kneeboard paths — per-type pages
            # (KNEEBOARD/<type>/IMAGES/presets[-<coalition>][_<n>].png) and the shared
            # calibration page (KNEEBOARD/IMAGES/00-veaf-calibration.png).
            for kneeboard_path, image in self.presets_manager.presets_images.items():
                additional_files[kneeboard_path] = image.getvalue()
            if not silent:
                logger.info(tn("presets_injector.kneeboard_pages", len(self.presets_manager.presets_images)))

        assert self.dcs_mission is not None
        # issue #1271: a page an earlier build wrote and this one does not (kneeboards off, a type no longer
        # flown) came back through the mission folder and stayed in the built mission
        stale = {
            member
            for member in list_members(self.dcs_mission.file_path)
            if is_presets_kneeboard_page(member) and member not in additional_files
        }
        write_miz(
            mission=self.dcs_mission,
            miz_file_path=self.output_mission,
            additional_files=additional_files,
            removed_files=stale,
        )
        if stale and not silent:
            logger.info(tn("presets_injector.stale_kneeboard_pages", len(stale)))

    def warn_foreign_airfields(self) -> int:
        """Warn once per channel a channel list names after an airfield of another theatre.

        On 2026-11-16 the Syria campaign flew with the Caucasus airfields on its kneeboards: `prepare
        --theatre Syria` had shipped the Caucasus plan, and nothing said so.

        Returns:
            The number of warnings given.
        """
        from presets_injector.airfield_channels_manager import foreign_airfield_aliases

        if not self.presets_file or not self.presets_file.is_file() or self.dcs_mission is None:
            return 0
        theatre = self.dcs_mission.theatre_content or ""
        try:
            presets = yaml.safe_load(self.presets_file.read_text(encoding="utf-8")) or {}
        except (OSError, yaml.YAMLError):
            return 0
        found = foreign_airfield_aliases(presets, theatre)
        for alias, other in found:
            logger.warning(t("presets_injector.foreign_airfield", channel=alias, other=other, theatre=theatre))
        return len(found)

    def warn_dropped_channels(self) -> int:
        """Warn once per channel a channel list drops for lacking its band: it reaches no aircraft.

        The drop was recorded and never read: three UHF-only channels on Syria-v6's VHF ``primary_2``
        list reached no aircraft for eight days while the README advertised them
        (FIX-OPEN-TRAINING-CAUCASUS-FINDINGS ticket 05).

        Returns:
            The number of warnings given.
        """
        messages = self.presets_manager.dropped_channel_warnings()
        for message in messages:
            logger.warning(message)
        return len(messages)

    def work(self, silent: bool = False) -> None:  # type: ignore[override]
        """Main work function."""
        with spinner_context(t("group_injector.spinner.reading", path=self.input_mission), silent=silent):
            self.read_mission(silent)

        assert self.dcs_mission is not None
        for group in self.dcs_mission.iter_groups():
            self.process_group(group)

        with spinner_context(t("presets_injector.spinner.processing_groups"), silent=silent):
            self.process_groups(silent)

        self.warn_dropped_channels()
        self.warn_foreign_airfields()

        if self.generate_kneeboards:
            with spinner_context(t("presets_injector.spinner.generating_images"), silent=silent):
                self.presets_manager.generate_type_images(self._injected_presets)

        with spinner_context(t("group_injector.spinner.writing"), silent=silent):
            self.write_mission(silent)
