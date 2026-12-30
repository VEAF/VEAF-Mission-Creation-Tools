# 01 — Filter airfields and airspaces by the selected side

Status: ✅ done — shipped, not checked in game; closed 2026-12-30 (David: production is the test), what to look for is in [untested-in-production](../../../docs/agents/untested-in-production.md)
Repository: `VEAF/website-2026`, campaign map (`CampaignMap.vue`, the airfield and airspace layers).

1. In the controller's view, the « Aérodromes » layer shows only the airfields the selected side holds (the campaign's zones give the owner); the selected side is the view's side (blue for David).
2. The « Espaces aériens » layer shows only the airspaces that belong to those airfields.
   An airspace has no owner in openAIP: tie an airport airspace (CTR, ATZ, TMA, CTA) to the airfield it serves (name, or the field inside it), and hide it when that field is not held by the side.
   Airspaces tied to no campaign airfield, decided by David (2026-12-14): restricted, prohibited and danger areas (R, P, D) stay visible to everyone, since they are hazards, not ownership; the others (an FIR-wide CTA, for instance) are hidden.
3. A field that changes hands updates the layers at the next refresh.
4. The game master's full view is unchanged (he sees everything); say in the PR what the pilots' view does.

Done when: on Oronte, a controller sees only blue fields and their CTRs, a captured field appears or disappears at the next refresh, and tests cover the filter and the tie between an airspace and its field.
