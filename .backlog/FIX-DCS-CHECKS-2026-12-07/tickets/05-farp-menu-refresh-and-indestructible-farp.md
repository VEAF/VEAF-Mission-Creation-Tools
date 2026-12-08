# 05 — A FARP laid around a landed helicopter is missing from its CTLD menu; an `Invisible FARP` does not die

Status: ⬜ ready
Type: fix

## Measured, 2026-12-07

R57, demo test mission built from `develop` (6.42.0+10414c93), David in the Kutaisi UH-1H-2 slot on the ground, through the VEAF bridge.

1. `-farp, name Test` laid 80 m in front of the landed helicopter registered both CTLD zones (`FOB logistic zone 'Test'`, `FOB troop zone 'Test'`), and CTLD placed the helicopter in both (`isInZone` true, `hasPickup` true). The troop menu still showed only *Vérifier la cargaison*, after closing and reopening it. `CTLDTroopManager:refreshMenuSection` called through the bridge brought *Embarquer / Extraire* → *Charger depuis Test*.
   CTLD rebuilds those sections when the helicopter lands or takes off, or on `OnTroopZoneUpdated`; `registerFOBAsTroopZone` evidently does not raise it.
2. `trigger.action.explosion` on the `Invisible FARP` static at 1 000, 5 000 and 20 000: found, `isExist()` true, `getLife()` 3600 each time. (The 1 000 one, 79 m away, killed the helicopter.) VEAF's removal of the two zones runs, and was seen, only when the static disappears (`StaticObject:destroy()`): `FARP Test destroyed: removing its CTLD logistic and troop zones` within 15 s.

## To do

- Write the measurement of item 2 in `veaf_libs/data/known-limitations.yaml` (`kind: dcs`, dated 2026-12-07) and regenerate `docs/agents/dcs-runtime-traps.md`: an `Invisible FARP` static does not die from explosions; the issue's case (a FARP destroyed in a fight) then needs its visible statics or a scripted removal.
- Item 1: raise CTLD's troop-zone update after `registerFOBAsTroopZone` / `registerFOBAsLogistic` (in VEAF/CTLD, or from `veafGrass` once the zones are registered), so a helicopter already on the ground sees the new FARP.

## Done when

A FARP laid around a landed helicopter shows in its CTLD menu at once, and the trap is in `known-limitations.yaml`.
