# 01 — A tanker moved by `veafMove` stays in DCS's Tanker menu (#1378)

Status: ✅ done — seen in game 2026-12-07; the menu comes back in 2.5 min, not 1: the rest is FIX-DCS-CHECKS-2026-12-07 ticket 03
Type: fix

## Measured (R56, 2026-12-04)

Arco 1 (Persian Gulf Open Training) moved with « DÉPLACER » left DCS's native Tanker menu and came back once it flew past the first waypoint of its moved route, about three minutes away: its Tanker task sits on that waypoint (with the beacon, the unlimited fuel and the Orbit), and a group runs a waypoint's tasks once it reaches it. The radio frequency plays no part.

## Done

`veafMove.moveTanker` opens the moved route on a new waypoint a minute of flight ahead of the tanker (never beyond half way to the next waypoint), on the line to it, carrying every task the route had up to its orbit, the Orbit excepted, which stays on the refuelling leg. Tasks are moved, not copied. The mission record is untouched.
Tests: `TestVeafMoveTankerTasks` in `test_veafMove.lua`.
A minute and not less: a waypoint inside the tanker's turn radius makes the AI circle to reach it (the reason `teleportEscort` offsets its own first point).

## Seen in game, 2026-12-07

Persian Gulf Open Training built from `develop` 10414c93, David on « Stennis F/A-18C #2 », engines running; Arco 1 moved through the bridge with `veafMove.moveTankerToMe({{"Arco 1", 270}, "Stennis F/A-18C #2-1"})` at 16:13:42 UTC.

| Time after the move | Tanker menu (David) | Arco 1 heading |
|---|---|---|
| ~20 s | absent | 49° (its heading before the move) |
| 59 s | – | 273° |
| ~120 s | absent | 241° |
| 151 s | present | – |

`dcs.log`: `wcTanker::onEvent:4`, `(wcTanker)enterToState_:1` at 16:16:13.662, 151 s after the move: the Tanker task starts there. On 2026-12-04 it took about 3 min; the fix shortens it, and the minute intended is not reached.
Lead: the teleported tanker keeps its old heading (49°) while the moved route leads at 270°, so it turns about before it reaches the tasks waypoint. Filed as [`FIX-DCS-CHECKS-2026-12-07`](../../FIX-DCS-CHECKS-2026-12-07/PRD.md) ticket 03.
