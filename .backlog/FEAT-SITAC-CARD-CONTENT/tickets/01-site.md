# 01 — The site

Status: ✅ done — shipped, not checked in game; closed 2026-12-30 (David: production is the test), what to look for is in [untested-in-production](../../../docs/agents/untested-in-production.md)
Type: feature

1. **The label.** Take the grid of checkboxes (`scope-block-fields`) out of `ScopeSettings.vue` into a component of its own, shown in the « Fiches » tab of `ScopePanel.vue` under the controller's profiles, in « Réglages » otherwise (PRD, D1). The stored setting (`block`) keeps its shape: nobody loses their choices.
2. **The sheet.** A list of fields, stored with the other radar settings (`campaignScopePrefs.ts`), all shown by default and for a browser that has no setting yet. `sheetLines`, the BRAA list and `ContactCardForm.vue` follow it (PRD, D2 and D3).
3. **The tab.** « Fiches » has two titled parts, « Étiquette sur la carte » and « Fiche de l'avion », above the report settings already there. A user without the tab finds the fields of the sheet they can see in « Réglages ».
4. **Nothing lost.** `save` of `ContactCardForm.vue` writes a hidden field's current value back, or leaves it out (PRD, D7). The backend shares a card between controllers: another one may have filled a field that this one hides.

« Revenir aux valeurs des avions » keeps its meaning: it resets the report settings only.

Done when: tests cover the place of the checkboxes under each profile, each field hidden and shown, the default, an older stored setting, and a save with a hidden mission, zone and note that leaves the three unchanged; both languages have the new strings.

To check on the site: under Contrôleur, untick « Armement » and « Zone », reload the page, open two aircraft: both stay hidden, and the zone set before comes back when it is ticked again.
