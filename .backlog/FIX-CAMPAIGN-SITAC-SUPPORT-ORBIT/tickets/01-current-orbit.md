# 01 — The sitac block carries the orbit flown now

Status: ✅ done (merged and deployed; in-game check in the PRD)

## What

1. `veafMove.moveTanker` records, by group name, the orbit it gives: start point, leg end, pattern, altitude, speed. Read the leg end from the route it builds, not from a second computation.
2. The record of a group is cleared when that group is born again (respawn), so a respawned asset is back on its Mission Editor orbit.
3. `veafCampaign.sitacSupport` sends that recorded orbit, in the shape `orbit = { pattern, altitude, speed, points }` already used, when it exists. Else it sends the Mission Editor orbit, as today.
4. When a recorded orbit exists, `route` is left out.

## Done when

- Lua tests cover: a support never moved (Mission Editor orbit and route, as today); one moved by `veafSupport` (new orbit, no route); one moved by a player marker (same); one respawned after a move (back to the Mission Editor orbit and route).
- Checked in DCS on a campaign mission: after a SUPPORT move, the line on veaf.org lies on the F10 leg and the aircraft flies on it. Time limit: the tanker must be on its new leg 10 minutes of game time after the move.
- `CHANGELOG.md` has its entry; the doc page of the campaign map says the line follows the moves.
