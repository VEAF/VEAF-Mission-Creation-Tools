# 05 — The impacts of the weapons DCS cannot name

Status: ✅ done
Type: feature
Repositories: VMCT, then `VEAF/website-2026` for the text

## Measured on the campaign, 2026-12-16

A blue F-16 fired AGM-88F from a mod its server does not have.
Nothing showed on the game master's map, neither the missiles nor their impacts.

- The DCS log holds **no `shot` event** for them, while every stock weapon of the same pilot has one.
- Their `hit` events came at t=6122.2 to 6123.0 (21:19:18 UTC): several per target, on `RPC_5N62V` (killed), `generator_5i57`, `ZIL-131 KUNG` and `RLS_19J6`, with the pilot as initiator and **no weapon**.
- The stock AGM-88C fired on `private1_server` the day before has its `shot` and its name in each `hit`.

Without a shot and without a weapon object, the flight cannot be followed. The impact can be recorded.
David, 2026-12-16: « Oui, ajoute » to showing these impacts with « arme inconnue » and the shooter's name.

## What

1. An `S_EVENT_HIT` that gives no weapon object and no weapon name becomes an impact in `missionImpacts`: place and target of the first hit, shooter, side, time, with a category of its own (`unknown`) and no name.
2. **One impact per strike**: the hits of one shooter within a short time and a short distance are one impact. Two missiles on two targets stay two.
3. **Not a weapon, no impact**: a gun hit names its gun, leave it out as today. A collision and a crash into a unit may raise a hit without a weapon: find out from real DCS logs, and leave them out.
4. A weapon the mission already follows never gives a second impact.
5. The website says « Arme inconnue » / « Unknown weapon », with the shooter and what was hit, and follows the losses slider like any impact. Check first what the map does today with a category it does not know: if one text is enough, it is a small pull request of its own.
6. The trap goes into `known-limitations.yaml` (`kind: dcs`, with the date and the measurement above): a weapon of a mod the server lacks raises no shot, and its hits carry no weapon.

## Done when

Lua tests replay the events above: one impact per strike, none for a gun, a collision or a followed weapon. The documentation says why such a weapon is not seen in flight.

## Found in the logs, 2026-12-16

Item 3 was wrong on one point: a **player's** gun hit does not name its gun (M-61, Campagne server, 2026-12-12); only an AI's does.
`S_EVENT_SHOOTING_START` and `S_EVENT_SHOOTING_END` tell it apart.

Item 4 matters more than expected: some hits of stock missiles (AGM-65F, AGM-65D, AIM-120C) and every hit of a CBU-97's submunitions have no weapon either.
They give their target to the weapon the mission follows, whose impact had none until now.

No collision was found in the server logs read (Campagne, Private 1, Public 1).
The local combat logs of November 2026 hold some between AI units: the unit itself is the weapon of the hit, its type given, so it is no unnamed hit.
A player's own collision is not measured: it is left out by distance, a shooter less than 100 m from what it hits.

The same logs hold a hit whose weapon object gives no type and no name, and one whose shooter is a parked vehicle of the map, of no side: the first is an unnamed hit, the second gives no impact.
