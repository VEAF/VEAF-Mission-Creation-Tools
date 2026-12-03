# FIX-1320-FARP-CTLD2 — a VEAF FARP is a CTLD troop zone again, and loses both zones when destroyed

Status: 🧑 waiting-human — the local check R57 of `DCS-SESSION-TODO.md`: troops at a `-farp`, then nothing left once it is destroyed (David's DCS, through the bridge, no pilot)

Issue [#1320](https://github.com/VEAF/VEAF-Mission-Creation-Tools/issues/1320), opened by Sharko on 2026-11-19. David, 2026-12-03: fix it now.

## Read (2026-12-03)

- `veafGrass.buildFarpUnits` registered a FARP with `CTLDZoneManager:registerFOBAsLogistic` only, anchored to a point. In 5.x it went into `ctld.builtFOBS` and `ctld.logisticUnits`, so CTLD v1 made it a troop pickup point within 150 m and a logistic point while its static lived.
- CTLD 2 never removes a zone anchored to a point: `CTLDAnchoredZone:isAlive()` is true without an anchor unit, and `CTLDZoneManager:onDead` only handles zones linked to a unit.
- The airfield logistics (`veafTransportMission.lua`, `registerTroopZone` and `serveLogisticZone`) register the troop zone with the logistic zone, same name, point, radius and coalition.
- `registerFOBAsLogistic`, `registerFOBAsTroopZone`, `unregisterLogistic` and `unregisterTroopZone` are identical in CTLD 2.1.0 (vendored) and 2.1.1 (CHORE-BUMP-SKYNET-AND-CTLD).
- A destroyed static is still found by name, with `isExist()` false and `getLife()` 0 (dcs-runtime-traps, measured 2026-10-01 on a truck; not measured on a FARP).

## Decided

One lot, one ticket, one branch `fix/1320-farp-ctld2`; the PR closes #1320.

| # | Ticket |
|---|---|
| 01 | [Troop zone at the FARP, both zones removed at its destruction](tickets/01-farp-troop-zone-and-destruction.md) |
