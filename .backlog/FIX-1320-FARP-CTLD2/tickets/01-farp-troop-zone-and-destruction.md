# 01 — Troop zone at the FARP, both zones removed at its destruction

Status: 🧑 waiting-human — the local check R57 (David's DCS, through the bridge, no pilot)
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
