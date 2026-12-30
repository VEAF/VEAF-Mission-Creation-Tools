# 01 — An escort does not follow a group added by script

Status: ⏸ paused — not fixed; the run below, without a pilot, at the next DCS session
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

## Read in the code, 2026-12-13 — nothing to fix blind

The escort is built the same way whatever it escorts (`veafAircraftSpawn.roles.air_escort`: an `Escort` task on its single waypoint, `groupId = escorted:getID()`), and the runs of R41 already ruled out, in game: the escort's single waypoint (`Overlord 1 escort` has one and follows), the task pushed again by `controller:setTask`, the escort's main task forced to `Escort`, the callsign, the side.
What still differs between an editor group and a group added by script, and that only DCS can tell apart:

| # | Hypothesis | Why it is plausible | What it would change |
|---|---|---|---|
| H1 | DCS does not resolve an `Escort` on a **group id VEAF allocated** | `veafDcsSpawner.addGroup` gives every scripted group an id from `veafMissionDb.getNextUnitId()`, which starts at 200 000; editor ids have three or four digits. The escort's own VEAF id is not the issue: it followed `Overlord 1`. | Let DCS allocate the group id (leave `groupId` out), or allocate group ids from a lower band |
| H2 | The `Escort` ends at once when the escorted group is **at the end of its route** | `lastWptIndexFlag = false` escorts to the end of the escorted route; the `-awacs` route is two points with the orbit on the first, spawned on it; a C-130 added by hand likely had a one-point route. The escort then flies its own route to its end, which looks like "descends, then lands". | Give `lastWptIndexFlag = true` with a `lastWptIndex` past the end, or a `Follow` |
| H3 | DCS refuses an `Escort` of any group added by script | none in the code; the fallback if H1 and H2 both fail | `known-limitations.yaml` (`kind: dcs`) and a `Follow` task instead (the recommendation, since a `Follow` flies alongside; whether it defends is then R41 item 2 again) |

## The discriminating run (VEAF bridge, `POST /api/exec`, any mission with VEAF, no pilot)

Each case spawns a C-130 east of the map's centre at FL200, then its escort with `veafSpawn.spawnEscort("fox3", <name>, "USA", true)`; read the escort-to-charge distance every 45 s for 3 min, as in the table above.

| Case | C-130 added with | Its route | Answers |
|---|---|---|---|
| A | `groupId = 200500` (VEAF's band) | four points, 100 km ahead | A fails, B follows → H1 |
| B | no `groupId` (DCS allocates) | same four points | B fails too → not H1 |
| C | no `groupId` | one point, on itself | C fails, B follows → H2 |
| D | case that failed, plus `escort:getController():setTask({ id = "Follow", params = { groupId = <id>, pos = { x = -500, y = 0, z = 500 }, lastWptIndexFlag = false } })` | | D follows → H3 with a `Follow` fallback |

Read each group's `getID()` first: if case B's DCS-allocated id is itself above 200 000, A and B do not separate H1 and the band has to be tested with a small explicit id (`groupId = 5000`, below the 6 900–30 000 band DCS reserves).

Status: waiting for that run in game (DCS needed; David launches it).
