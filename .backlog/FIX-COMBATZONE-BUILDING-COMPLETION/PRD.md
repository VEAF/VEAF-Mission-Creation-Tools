# FIX-COMBATZONE-BUILDING-COMPLETION — a combat zone of destroyed buildings announces its end

Status: ⬜ ready

Origin: the flight of 2026-12-17 on Privé 1, mission « Verrou de Goudaouta » (Caucasus), reported by Paluche and David.

## What was reported

- The end-of-mission message never came, with the target depot bombed.
- Paluche says one of the buildings still stands. David's first report was the opposite way round: an object DCS holds as not destroyed, seen destroyed by the pilots. Which building, and where it was seen (in game, F10 map, website), is not known.

## What is established

- The zone `DEPOT-GOUDAOUTA` holds six static buildings and nothing else: two `.Ammunition depot`, `Tank`, `Tank 2`, `Tank 3`, `Warehouse`. The operation `OPERATION-VERROU-GOUDAOUTA` has this zone as its only tasking order.
- DCS raised a `dead` event for each of the six, between t=1876.9 and t=1880.2, and lists all six in the `graveyard` of `debrief.log`.
- The mission ran for 43 more minutes. The zone's watchdog runs every 60 s and the operation's too: both messages were due within about two minutes.
- `dcs.log` shows no VEAF script error. It does not record `outText`, so the missing message rests on the pilots' report.
- The mission's script already holds `veafCombatZone.getStandingStatic` (FIX-OBJECTIVE-COMPLETION).
- Ruled out by reading the code: the name the zone registers is the one the static is created with, although the group's name and the unit's differ in the mission.

## Hypothesis, not proven

`getStandingStatic` counts a static as standing unless `isExist()` is false or `getLife()` is 0 or less. That was measured on 2026-10-01 on one `Ural-375` placed as a static, never on a building. A destroyed building may answer otherwise, and one such answer keeps the zone open for good.

## Evidence kept

`D:\dev\_VEAF\tmp\verrou-goudaouta-2026-12-17\` on DAVID-BUREAU: the mission flown (`…_20261216_SITAC.miz`), `dcs-flight.log` and `debrief.log`.

## Tickets

- [01 — Measure in DCS](tickets/01-measure-in-dcs.md)
- [02 — Fix the completion](tickets/02-fix-the-completion.md), once 01 has named the cause
