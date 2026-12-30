# 03 — Ground units carry heading and speed

Status: ✅ done — shipped, not checked in game; closed 2026-12-30 (David: production is the test), what to look for is in [untested-in-production](../../../docs/agents/untested-in-production.md)

`sitacUnitOf` adds `heading` (degrees true, 0 to 360) and `speed` (m/s) to every ground unit it sends: a unit standing still sends speed 0. The live table's ground entries (FEAT-CAMPAIGN-SITAC-REALTIME, every `realtime.ground_seconds`) carry the same two fields.
A dead unit or a recorded wreck sends neither.

Done when: unit tests cover a moving unit, a still one, and the live ground entry; the SITAC doc lists the two fields.
