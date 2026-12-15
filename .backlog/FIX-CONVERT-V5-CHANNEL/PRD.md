# FIX-CONVERT-V5-CHANNEL — convert-v5 silently drops or changes nine things

Status: ⬜ ready

## What

`veaf-tools convert v5` (VMCT 6.43.0, develop `dca0b978c`) was run on The Channel Open Training on 2026-12-15 (PR VEAF/VEAF-Open-Training-WW2-TheChannel#2).
It produced a mission that validates and builds, but it silently dropped or changed nine things from the v5 mission.
Two of them, the QRA and the combat mission, removed gameplay with no warning in the report.
Every defect was compensated by hand in the Channel repository. That repository is the reference for the expected output: commit `655e31f` is the raw converter output, and commits `a78fea6` and `816332b` are the hand fixes.

## Why

`convert-v5` is the documented path for the remaining v5 missions (Open Trainings, club and player missions).
A conversion that loses content without saying so is only caught by a line-by-line comparison with the v5 `missionConfig.lua`, which a mission maker will not do.
Rule for every fix: either convert the element, or list it in the report as not converted. Never drop it silently.

## Done when

- Running `convert-v5` on the Channel v5 sources (commit `f19121f` of the Channel repo) gives a `mission.yaml` equivalent to the hand-fixed one for defects 1–5, 7, 8 and 9, and `presets.yaml` equivalent to the v5 radios (defect 6).
- Each defect has a regression test built from the matching v5 snippet.

Asked by David (2026-12-15). Ticket: [01](tickets/01-the-nine-defects.md).
