# CHORE-BUMP-AIEN-1-5 — AIEN 1.5, and the drift watch stops watching Hercules

Status: ✅ done

**Superseded on 2026-12-17**: David decided to remove AIEN ([CHORE-REMOVE-AIEN](../CHORE-REMOVE-AIEN/PRD.md)). The in-game check (step 3) ran the same day; its results are kept for the record.
Hercules stays out of the drift watch, the part of this lot that remains.

Issue #1442 (the vendored artifact drift watch, 2026-12-07) reports two things.

1. AIEN moved upstream from `v1.4.0191` to `v1.5.0.0201` (Chromium18/AIEN). AIEN is on in seven Open Training missions (`AIEN: true`: Caucasus, Falklands, GermanyCW, Marianas, Normandy, PersianGulf, Sinai); the campaign turns it off.
2. It asks for a manual re-check of `hercules`, but `src/scripts/community/Hercules_Cargo.lua` no longer exists: the entry in `vendored.yaml` watches a file VMCT does not ship. The missions only name the Hercules in their CTLD configuration, which does not depend on that script.

## What the fork really holds (checked 2026-12-15)

- `VEAF/AIEN` branch `stable` is upstream `Chromium18/AIEN` `stable` as of 2025-04-13 (`f239b4bb`), with **no VEAF commit**: upstream is 63 commits ahead, 0 behind. VEAF's upstream PRs #17, #18 and #19 were merged there; #20 (the pluggable logging, branch `feat-logging-system-revamp`) was closed.
- Our changes live **only in the vendored copy** `src/scripts/community/AIEN.lua` (build `1.0 0154-VEAF-2025.04.29`): the VEAF logger (`AIEN.Logger`, `AIEN.p`), `AIEN.config.AIEN_icl_tag` (17d3a9b4d), `dontInitialize = true` (VEAF initialises it), the `groupSA` guard for a nil `og.sa` (00b650cf6, FIX-MARTEAU-PLAY-FINDINGS), and stylua formatting.
- `vendored.yaml` pins the upstream reference at `v1.4.0191`, which is wrong: our code is upstream 2025-04-13, before `v1.0.7.0164`. So we are four releases behind, not one.
- « Rebase the fork » therefore means nothing: there is nothing of ours on it.

Decided by David (2026-12-15): one lot for both; then « vérifie la version du fork et agis en conséquence ».

Tickets: [01](tickets/01-aien-1-5-and-drop-hercules.md).
