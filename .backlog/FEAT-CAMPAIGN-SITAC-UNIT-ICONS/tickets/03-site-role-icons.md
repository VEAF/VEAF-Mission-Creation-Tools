# 03 — The site draws one icon per family

Status: ✅ done (VEAF/website-2026#260; checked by David, 2026-12-12)
Type: feature
Repository: `VEAF/website-2026`

## To do (tests first)

- `CampaignMap.vue` picks a unit's icon from `u.role` (the PRD's table), colour by side as today; a unit without `role` keeps today's icon by `kind`.
- Font Awesome where it has the icon, a small inline SVG in the same style for the tank and the cannon.
- The family in the unit's tooltip, in French and English (`useCampaignMessages.ts`).
- A screenshot of the map with each family in the PR.

## Done when

The tests pass and the map shows one icon per family once the mission is rebuilt and the site redeployed.
