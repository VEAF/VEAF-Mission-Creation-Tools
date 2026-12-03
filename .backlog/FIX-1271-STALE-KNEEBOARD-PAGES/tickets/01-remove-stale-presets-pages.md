# 01 — Remove the stale VEAF presets pages at build

Status: 🔄 in-progress
Type: fix

## To do

- First, failing tests (TDD): a stale VEAF presets page and the calibration page leave the archive when the build no longer generates them; a page the mission maker added survives.
- Recognise a VEAF presets page by its path; the presets step drops the ones it did not write this time; with the step disabled, the build drops them all.

## Done when

A mission built with `presets: false` or `kneeboards: false` carries no VEAF presets page and keeps the mission maker's own pages; with tests.
