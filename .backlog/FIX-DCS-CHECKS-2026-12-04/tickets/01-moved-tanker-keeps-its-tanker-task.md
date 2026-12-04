# 01 — A tanker moved by `veafMove` stays in DCS's Tanker menu (#1378)

Status: 🧑 waiting-human — R59 item 1 in `DCS-SESSION-TODO.md`
Type: fix

## Measured (R56, 2026-12-04)

Arco 1 (Persian Gulf Open Training) moved with « DÉPLACER » left DCS's native Tanker menu and came back once it flew past the first waypoint of its moved route, about three minutes away: its Tanker task sits on that waypoint (with the beacon, the unlimited fuel and the Orbit), and a group runs a waypoint's tasks once it reaches it. The radio frequency plays no part.

## Done

`veafMove.moveTanker` opens the moved route on a new waypoint a minute of flight ahead of the tanker (never beyond half way to the next waypoint), on the line to it, carrying every task the route had up to its orbit, the Orbit excepted, which stays on the refuelling leg. Tasks are moved, not copied. The mission record is untouched.
Tests: `TestVeafMoveTankerTasks` in `test_veafMove.lua`.
A minute and not less: a waypoint inside the tanker's turn radius makes the AI circle to reach it (the reason `teleportEscort` offsets its own first point).
