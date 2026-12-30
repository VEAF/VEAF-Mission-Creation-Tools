# 01 — The transport menu keeps its entries

Status: ✅ done
Type: fix

Origin: [#1561](https://github.com/VEAF/veaf-mission-creation-tools/issues/1561).

`veafTransportMission` removed its F10 entries by English titles, so in a French mission they piled up; "Drop zone information" was never removed, in any language.
The menu is now built once, as `veafCasMission`'s: each entry answers when no mission runs, or when the smoke or the flare was already asked for.
Same defect as [FIX-DOC-REVIEW-CODE-DEFECTS ticket 08](../../FIX-DOC-REVIEW-CODE-DEFECTS/tickets/08-transport-mission-french-menu.md).
