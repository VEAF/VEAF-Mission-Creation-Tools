# 08 — veafTransportMission piles up its menu entries in French

Status: ✅ done

Done by [FIX-REVIEW-ISSUES-2026-12-28 ticket 01](../../FIX-REVIEW-ISSUES-2026-12-28/tickets/01-transport-menu.md) (#1561).

`smokeTarget`, `flareTarget`, `smokeReset` and `flareReset` remove their radio entries by their English label written in the code (`veafRadio.delCommand(..., "Request smoke on drop zone")`). In a French mission nothing is removed: the smoke and flare entries pile up.

Done when the entries are removed by the label actually shown (the translated one, or a handle kept at creation); tested in French and English.
