# 01 — Troop zone at the FARP, both zones removed at its destruction

Status: ✅ done — seen in game 2026-12-07 (R57)
Type: fix

## To do

- First, failing tests (TDD): a FARP built by `buildFarpUnits` is a troop zone beside its logistic zone; a destroyed FARP leaves neither zone.
- Register the troop zone with the logistic zone, as the airfield logistics do; watch the FARP static and unregister both zones when it is gone.

## Done when

A helicopter landed within 150 m of a VEAF FARP can board troops, and a destroyed FARP offers neither crates nor troops; with tests.

## Done

- `veafGrass.buildFarpUnits`: when `registerFOBAsLogistic` accepts the FARP, `registerFOBAsTroopZone` with the same name, point, radius (CTLD's default, 150 m) and coalition, then `veafGrass.watchFarpCtldZones`. A name CTLD refuses gets neither, as before.
- `veafGrass.watchFarpCtldZones`: every `FARP_ZONES_WATCH_PERIOD` (10 s), reads the FARP static; the first time it is gone (`isExist()` false, `getLife()` 0, or no longer found by name once found) it unregisters both zones and stops. A name that never resolves keeps its zones: it says nothing about the FARP.
- Found on the way, fixed on David's go (2026-12-03): an editor FARP's record carries the coalition **name** (`"blue"`), which `buildFarpUnits` handed CTLD as is, so its zones matched no coalition (pre-existing, the logistic zone too). The record's `coalitionId` is now handed instead (`farp.coalitionId or farp.coalition`); `editor-farp-ctld-zones-serve-no-coalition` fixed in 6.42.0. Tests: blue gives 2, neutral gives 0.
- Not done: honouring CTLD's own `troopPickupAtFARP` setting, which gates the troop zone of CTLD's FARP scenes; the issue does not ask for it.
- Tests (`test_veafGrass.lua`, `TestVeafGrassFarpCtldZones`): the troop zone with the logistic zone's arguments; both zones removed once after destruction; none removed while the FARP stands; removed when the static vanishes after being found; kept when it was never found; nothing registered nor watched when CTLD refuses the name.
- Docs: `veafGrass.md` / `.en.md`, section *FARP et CTLD* / *FARPs and CTLD* (`#farp-ctld`). `known-limitations.yaml`: `farps-were-no-troop-pickup-zones-and-outlived-their-destruction`, fixed in 6.42.0.

## In-game check

R57 of `DCS-SESSION-TODO.md`.

## Seen in game, 2026-12-07 (R57)

Demo test mission built from `develop` (6.42.0+10414c93), `FARP Khoni` standing for the editor FARP, David in the Kutaisi UH-1H-2 slot on the ground, the rest through the VEAF bridge.

| Step | Measured | Result |
|---|---|---|
| 1. No `destroyed` line for the editor FARP | none, at load nor an hour later | ✅ |
| 2. `getTroopZoneAtPoint(FARP Khoni, 2)` / `1` | a zone / nil | ✅ |
| 3. `-farp, name Test` 80 m from the helicopter | `FOB logistic zone 'Test' r=150m` and `FOB troop zone 'Test' r=150m` | ✅ |
| 4. CTLD menu in the helicopter | *Commandes de troupes* → *Embarquer / Extraire* → *Charger depuis Test*; *Demander de l'équipement* → *Test* | ✅, after a menu refresh (below) |
| 5. `trigger.action.explosion` on the FARP static, power 1 000, 5 000, 20 000 | `Invisible FARP` found, `isExist()` true, `getLife()` 3600 each time: it does not die | measured |
| 6. The static removed (`StaticObject:destroy()`) | within 15 s: `FARP Test destroyed: removing its CTLD logistic and troop zones`, then `logistic zone 'Test' unregistered` and `troop zone 'Test' unregistered`; both zones nil | ✅ |

The troop menu did not show the FARP at first: CTLD rebuilds a helicopter's troop and crate sections when it lands or takes off, or on `OnTroopZoneUpdated`, and the FARP was laid around a helicopter already on the ground. A refresh through the bridge (`refreshMenuSection`) brought it. A pilot who lands at a FARP after it is laid gets the refresh at landing.
Step 5's answer: an `Invisible FARP` resists explosions, so the removal runs only when the static disappears (a script, a mission rebuild). Filed with the menu refresh as [`FIX-DCS-CHECKS-2026-12-07`](../../FIX-DCS-CHECKS-2026-12-07/PRD.md) ticket 05.
