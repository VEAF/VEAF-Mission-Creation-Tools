# 01 — The `sitac` block carries the losses

Status: ✅ done (merged and deployed; in-game check in the PRD)

## What

1. A `losses` list in the `sitac` block, with no holes. Each entry: `side`, `kind` (`garrison`, `convoy`, `aircraft`), `type`, `role`, `group`, `lat`, `lon`, `mgrs`, `zone` when it has one, `at` (mission time of the loss) when known, `time` (real time of the loss, seconds since 1970 UTC, PRD decision 4) when known, `by` (the player name, or `ai`) when known, `detected`.
2. Garrison losses come from the records already kept (`alive = false`, at `diedX`/`diedZ`, else at the record's place). Record `at` and `by` in `onUnitLost` from the event that reports the death.
3. Convoy vehicles and aircraft: record each death (type, side, group, place, time, killer) in a list of the running mission, from the same dead/lost events. Not saved in the campaign state: it ends with the mission.
4. `detected`: true for the players' side; for the enemy side, true when the zone is detected now (`isDetected`, changed from « revealed » by David on 2026-12-13, PRD decision 1) or when `by` is a player of the players' side; false otherwise.
5. A garrison unit brought back (`alive = true` again) leaves `losses`.
6. `time` is written whenever the scripting environment gives `os.time()`: a garrison unit keeps it in its record (`diedAt`, saved, cleared when the unit is brought back); a convoy or aircraft loss holds it for the mission.

## Done when

- Lua tests: a garrison loss with and without `diedX`; a convoy vehicle and an aircraft destroyed; the detected rule in its four cases; a unit brought back drops out; the list has no holes; `time` written, saved for a garrison unit, cleared when it is brought back, absent without `os`.
- Checked in DCS: destroy a red convoy vehicle and a garrison unit; both show in grey on veaf.org at the wreck's place. Time limit: 5 minutes of game time after each kill.
