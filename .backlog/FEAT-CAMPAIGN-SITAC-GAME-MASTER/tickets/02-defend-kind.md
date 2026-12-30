# 02 — The `defend` kind

Status: ✅ done — shipped, not checked in game; closed 2026-12-30 (David: production is the test), what to look for is in [untested-in-production](../../../docs/agents/untested-in-production.md)

`defend` on a friendly zone, with a duration or not:
- done when the duration runs out with the zone still ours, or, without a duration, when no enemy assault convoy heads for it any more after one did (destroyed or retired);
- withdrawn when the zone falls.
A reward default in `REWARDS` and `tasks.rewards`, FR and EN texts for the mark and the announcement.

Done when: unit tests cover done by duration, done by the convoy destroyed, withdrawn on capture.
