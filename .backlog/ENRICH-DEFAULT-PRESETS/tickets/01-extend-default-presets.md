# ENRICH-DEFAULT-PRESETS-001 — extend the default presets coverage

Status: ✅ done — superseded by the role-based `channel_lists` of ADR 0010 (David, 2026-12-30)
Type: feat
Files: `src/defaults/mission-folder/src/presets.yaml`, `doc/`

## What to build

With Tripack, extend the default `presets.yaml` preset collections to cover more
airframes/coalitions with default radio plans; keep the existing collections working.
Validate that each added aircraft yields a correct kneeboard.

## Acceptance criteria

- [ ] More airframes/coalitions covered by default preset collections
- [ ] Existing three collections still work
- [ ] Each added aircraft yields a correct kneeboard

## Blocked by

None — can start immediately (collaboration with Tripack; not urgent, post-current-batch)
