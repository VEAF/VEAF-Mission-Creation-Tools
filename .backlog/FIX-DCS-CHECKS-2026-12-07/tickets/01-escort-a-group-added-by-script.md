# 01 — An escort does not follow a group added by script

Status: ⬜ ready
Type: fix

## Measured, 2026-12-07

Demo test mission built from `develop` (6.42.0+10414c93), escorts spawned through the bridge, distances read every 45 s:

| Escorted group | Added by | Escort (`fox3`) after 3 min |
|---|---|---|
| `Texaco 1`, KC-135 | the Mission Editor | 3.9 → 2.6 → 1.0 → 0.45 NM, same altitude: follows |
| `AWACS E-3A #3` (`-awacs … side blue`, callsign `Magic1-1`) | `coalition.addGroup` | 3.5 → 6.9 → 10.5 → 14.3 NM, descending, then landed |
| `BLUE C130`, USA | `coalition.addGroup` (by hand, through the bridge) | 8.3 → 16.3 → 30.4 → 38.7 NM, descending |
| `NEUTRAL C130`, Switzerland | `coalition.addGroup` (by hand) | 9.3 → 18.0 → 26.9 → 35.6 NM, descending |

On 2026-12-04, the same `veafSpawn.spawnEscort` on `Overlord 1` (an editor E-3A) joined it within 2 min (R41).
So neither the callsign (FIX-DCS-CHECKS-2026-12-04 ticket 03 gives one now) nor the side is the cause: the escort task is built the same way (`veafAircraftSpawn.roles.air_escort`, `groupId = escorted:getID()`), and only the way the escorted group came into the mission differs.

## To do

1. Find why, in DCS, through the bridge: compare `Overlord 1` and a scripted AWACS (`getID()`, the group's table as `coalition.addGroup` received it, its route and task); try the `Escort` task pushed again a few seconds after the escorted group exists, then a `Follow` task, on a scripted group.
2. Fix the cause in VEAF if it is ours; if DCS refuses an `Escort` of a group added by script, write it in `known-limitations.yaml` (`kind: dcs`, dated, the table above) and choose with David what `-awacs, escort` and `-escort` do then (a `Follow` task, or refuse with a message).
3. R41 item 4 (a neutral airplane) can only be answered after: with a neutral airplane placed in the Mission Editor.

## Done when

An escort spawned for an `-awacs` AWACS stays within 2 NM of it after 3 min in game, or the limitation is written and the commands say so.
