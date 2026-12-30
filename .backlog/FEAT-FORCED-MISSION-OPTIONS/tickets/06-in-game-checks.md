# 06 — In-game checks

Status: ✅ done — shipped, not checked in game; closed 2026-12-30 (David: production is the test), what to look for is in [untested-in-production](../../../docs/agents/untested-in-production.md)

## Done when

`DCS-SESSION-TODO.md` R52 is run:

- the enforced options and the F10 view per role, as a player and as a spectator sees them;
- the carrier deck lights during VEAF air operations;
- three editor actions the study could only read: `a_scenery_destruction_zone`, `a_zone_increment_resize`, and the *Paratroopers drop* task written straight into the mission.

Each result goes to this lot, the tips page or `known-limitations.yaml`.

Once R52 has passed, add the enforced options and the deck lights to `VEAF/VEAF-Demo-Mission-v6` (`tour/steps.yaml`, CLAUDE.md §9 item 9).
Not before: the F10 view per role comes from the editor's code only, and the demo should not show a shape DCS has not been seen to apply.
