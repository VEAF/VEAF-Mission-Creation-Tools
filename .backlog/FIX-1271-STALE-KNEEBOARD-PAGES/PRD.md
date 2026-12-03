# FIX-1271-STALE-KNEEBOARD-PAGES — the build removes the VEAF kneeboard pages it no longer generates

Status: 🔄 in-progress

Issue [#1271](https://github.com/VEAF/VEAF-Mission-Creation-Tools/issues/1271). With `presets: false` or `presets: { kneeboards: false }`, the presets kneeboard pages written by an earlier build stayed in the built mission: `extract` had put them in the mission folder, and the build copies the folder as it is. David chose option 1 (2026-12-03): the build removes the VEAF pages it no longer generates, and only those — never a page the mission maker added by hand.

## Read (2026-12-03)

- The presets step writes `KNEEBOARD/<type>/IMAGES/presets[-<coalition>][_<n>].png` per aircraft type, plus `KNEEBOARD/IMAGES/00-veaf-calibration.png` (ADR 0012, since #569 on 2026-07-09). Before that it wrote `KNEEBOARD/IMAGES/presets-<preset>.png`.
- `write_miz` already takes `removed_files`; the briefing kneeboard uses it for its own stale pages.
- With `presets: false` the presets worker does not run at all, so the cleanup cannot live in the worker alone.

## Decided

One lot, one ticket, one branch `fix/1271-stale-kneeboard-pages`; the PR closes #1271.

| # | Ticket |
|---|---|
| 01 | [Remove the stale VEAF presets pages at build](tickets/01-remove-stale-presets-pages.md) |
