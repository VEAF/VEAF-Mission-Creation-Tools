# 02 — A training zone's targets are known to both sides

Status: ✅ done
Type: fix

1. An entry that belongs to an active `training` zone, static or unit, leaves with `detected` true for both sides.
2. Any other zone keeps the radar rule.
3. Say it in the pilot page of the live map and in the mission maker page of the combat zones, French and English.

**Done when** a blue pilot sees the targets of « Kobuleti - facile » with no radar detecting them, and does not see those of « Bataille de Beslan ».

## Done (2026-12-30)

`veafCombatZone.activeTrainingNames` gives the groups and statics of the active training zones; their entries leave with `detected` true for both sides. It holds for an AI aircraft such a zone spawned too.
