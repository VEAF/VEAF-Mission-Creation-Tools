# 03 — A moved tanker comes back in DCS's Tanker menu after 2.5 min, not 1

Status: ✅ done — shipped, not checked in game; closed 2026-12-30 (David: production is the test), what to look for is in [untested-in-production](../../../docs/agents/untested-in-production.md)
Type: fix

## Measured, 2026-12-07

R59 item 1, Persian Gulf Open Training built from `develop` (6.42.0+10414c93), David on « Stennis F/A-18C #2 », engines running.
Arco 1 moved through the bridge with `veafMove.moveTankerToMe({{"Arco 1", 270}, "Stennis F/A-18C #2-1"})` at 16:13:42 UTC.

| Time after the move | Tanker menu (David) | Arco 1 heading |
|---|---|---|
| ~20 s | absent | 49° (its heading before the move) |
| 59 s | – | 273° |
| 81 / 95 / 110 s | – | 253° / 245° / 241° |
| ~120 s | absent | – |
| 151 s | present | – |

`dcs.log`: `wcTanker::onEvent:4`, `(wcTanker)enterToState_:1` at 16:16:13.662, 151 s after the move. That pair of lines marks the Tanker task starting; `onEvent:5` with `enterToState_:3` marks it removed, at the move.
FIX-DCS-CHECKS-2026-12-04 ticket 01 put the tasks on a waypoint « a minute of flight ahead » (`veafMove.TANKER_TASKS_POINT_SECONDS`, `_tankerTasksPoint`); on 2026-12-04, before that fix, it took about 3 min.

## Lead (not proven)

The teleported tanker keeps the heading it had before the move (49°), while the moved route leads at 270°. It turns about first, so it reaches the tasks waypoint well after a minute, or circles to reach it (a waypoint inside the turn radius).
To check: give the teleported unit the heading of its first leg, or put the tasks waypoint ahead **along the tanker's heading after the move**, then measure again with the `wcTanker` log lines.

## Done when

A tanker moved by `veafMove` is back in DCS's Tanker menu about a minute after the move, measured with the `wcTanker::onEvent:4` line.

## Done, 2026-12-13

Cause, read in the code: a teleport reads the group as it is (`veafDcsSpawner.getCurrentGroupData`), heading included, and nothing changed that heading. `moveTanker` teleports the tanker three minutes behind the leg start, on the leg's own line, and puts the tasks waypoint 45 s ahead of it towards the approach point; with the tanker still facing 49° and the leg at 270°, that waypoint was behind it and inside its turn.
Fix: `VeafGroupSpawn:facing(heading)` turns every teleported unit; `moveTanker` teleports the tanker facing its leg, and `teleportEscort` its escort the same way. Tests: `test_a_teleported_tanker_faces_its_first_leg` (`test_veafMove.lua`), `test_a_teleport_can_face_a_new_heading` (`test_veafDcsSpawner.lua`).
A move without `teleport` keeps the tanker where it is and was not measured as slow; it is unchanged.

To check in game: the R59 run again (`veafMove.moveTankerToMe({{"Arco 1", 270}, …})`), with the `wcTanker::onEvent:4` line about 60 s after the move, and the tanker's heading 270° at the first read.
