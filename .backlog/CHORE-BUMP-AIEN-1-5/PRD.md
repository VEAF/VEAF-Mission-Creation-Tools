# CHORE-BUMP-AIEN-1-5 — AIEN 1.5, and the drift watch stops watching Hercules

Status: ⬜ ready

Issue #1442 (the vendored artifact drift watch, 2026-12-07) reports two things.

1. AIEN moved upstream from `v1.4.0191` to `v1.5.0.0201` (Chromium18/AIEN). AIEN is on in seven Open Training missions (`AIEN: true`: Caucasus, Falklands, GermanyCW, Marianas, Normandy, PersianGulf, Sinai); the campaign turns it off.
2. It asks for a manual re-check of `hercules`, but `src/scripts/community/Hercules_Cargo.lua` no longer exists: the entry in `vendored.yaml` watches a file VMCT does not ship. The missions only name the Hercules in their CTLD configuration, which does not depend on that script.

Decided by David (2026-12-15): one lot for both.

Tickets: [01](tickets/01-aien-1-5-and-drop-hercules.md).
