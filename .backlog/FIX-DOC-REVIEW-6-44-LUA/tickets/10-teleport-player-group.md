# 10 — Teleporting a piloted group

Status: ✅ done
Type: fix
Repository: `VEAF/VEAF-Mission-Creation-Tools`

- Nothing prevents teleporting a group with a player in it; confirm in game what DCS does (with a deadline, see the DCS test rule), then refuse it if it breaks the player.

## Decision (2026-12-21)

Guard without DCS test, David 2026-12-21: nobody needs to teleport a player in a mission, and the guard removes the risk of kicking a player out or crashing DCS. `veafSpawn.teleport` — where the `_teleport` marker lands — refuses a group with a unit whose `getPlayerName()` is not nil and says so (`spawn.cannot_teleport_player`), unless `silent`. AI groups are unchanged. The test below is no longer needed.

## State (2026-12-20)

No DCS test was possible in the session that implemented the lot, and the code shows no certain defect: `_teleport` rebuilds the group from `veafDcsSpawner.getCurrentGroupData` and re-adds it under the same name (`coalition.addGroup` with an existing name replaces the group, see `dcs-runtime-traps.md`). A client unit keeps its editor record, skill `Client` included; what DCS does with a player inside a replaced group cannot be read from the code.

## What David must test (local DCS, no flight)

Deadline: 2 minutes of game time after the marker, then stop and note what happened.

1. Build a mission with a slot of one A-10C II on the ground, cold, and the game master slot.
2. Take the A-10 slot.
3. From the F10 map, put a marker `_teleport, name <the A-10's group name>` 2 km away, with the password if the mission asks for one.
4. Look at the cockpit and the F10 map.

| What you see | Conclusion |
|---|---|
| Still in the cockpit, the aircraft at the new place | DCS handles it: close the ticket, no guard |
| Thrown to spectators or to the slot list | Refuse the teleport of a group with a player in it, with a message |
| DCS freezes or crashes | Refuse it too, and record the trap in `known-limitations.yaml` |
| The aircraft stays where it was and nothing moves | The teleport is refused by DCS: add the message only |
