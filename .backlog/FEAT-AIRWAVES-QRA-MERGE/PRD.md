# FEAT-AIRWAVES-QRA-MERGE — rebuild QRA on AirWaves instead of beside it

Status: ✅ done — R43 seen in game 2026-12-07, all five items, without a pilot

Origin: David, 2026-08-17, closing the six open AirWaves issues into one design:
[#185](https://github.com/VEAF/VEAF-Mission-Creation-Tools/issues/185) (replace the QRA module),
[#186](https://github.com/VEAF/VEAF-Mission-Creation-Tools/issues/186) (mobile zone, e.g. a carrier),
[#183](https://github.com/VEAF/VEAF-Mission-Creation-Tools/issues/183) (link a zone to airbases or
other entities), [#182](https://github.com/VEAF/VEAF-Mission-Creation-Tools/issues/182) (friendly
waves), [#179](https://github.com/VEAF/VEAF-Mission-Creation-Tools/issues/179) (no coming back once
dead), [#176](https://github.com/VEAF/VEAF-Mission-Creation-Tools/issues/176) (unimportant groups).

## The idea, in David's words

Redo QRA **on top of AirWaves** — a code optimisation, not a new feature. The six issues above are
not six tickets; they are the shape AirWaves needs in order to be the thing QRA is built on.

## What the numbers say

Two modules do neighbouring work: `veafAirWaves.lua` is **59 KB**, and the QRA trio
(`veafQraCore` + `veafQraLogistics` + `veafQraManager`) is **61 KB**. Roughly 120 KB to watch a zone,
decide that something should scramble, spawn it, and track whether it died.

And #185 never started: **`veafAirWaves.lua` mentions QRA not once** — grepped. So "replace the QRA
module" has been an intention for three years with no line of code behind it.

## Why it is a design lot before it is a refactor

A merge is only an optimisation if the two behaviours really are one behaviour with different
settings. That has to be established, not assumed. The questions to answer **first**, in writing:

- **What does QRA do that AirWaves cannot?** Its logistics half (`veafQraLogistics`) has no AirWaves
  equivalent, and the recent `active_at_start` and dynamic-slot work
  (`FIX-QRA-DYNSLOT-CATEGORY`, `FEAT-ACTIVATION-CONTROLS`) landed on QRA, not on waves.
- **What does AirWaves do that QRA cannot?** Waves, and the notion of a zone being *won* or *lost* —
  which is what #182 and #179 extend.
- **Are they one model?** A QRA is arguably a single-wave AirWave with a re-arm rule. If that holds,
  the merge is real. If it does not, this becomes "AirWaves gains five features" and QRA stays, and
  that is an acceptable outcome to reach explicitly rather than by drift.

## Decision (2026-10-05)

**Option b, one PR**: no merge of the behaviours, one shared base under both modules.
The written comparison is [comparison.md](comparison.md): a QRA and an air-wave zone look at the scene from opposite sides and their life cycles differ in shape, while the zone, drawing, altitude, group-choice and spawn code is duplicated.
The shared base carries #183 (entity link, generalising `airport_link`) and #186 (mobile zone); #182, #179 and #176 land in AirWaves alone; QRA and AirWaves keep their state machines, public API and labels.
Added on the way, at David's request: the QRA logistics declared in `mission.yaml` (ticket 08). And #1078 — QRA and waves reading a command's groups before a deferred spawn — is fixed in the shared spawn, now its only site.

## Migration is the hard half

Every VEAF mission declares QRAs in `mission.yaml`, and `FEAT-ACTIVATION-CONTROLS` added keys to that
schema this month. So:

- existing `modules.QRA` declarations must keep working, whatever happens underneath — a mission maker
  does not rewrite their mission because we merged two modules
- `convert-v5` extracts QRA chains (`_extract_qra_chains`), and that extraction has to keep landing
  somewhere valid
- the pilot-facing surface (F10 menu labels, messages) is localised since `FIX-RADIO-MENU-I18N`;
  a merge that changes label text changes 48 catalogue entries

## Scope

1. **The comparison**, written down: behaviour by behaviour, which module has it, what the merged
   model would look like. Ends with a go/no-go on the merge itself.
2. If go: the five AirWaves capabilities the issues ask for (#186 mobile zone, #183 entity link, #182
   friendly waves, #179 no return once dead, #176 unimportant groups), since they are what QRA needs
   from the host.
3. QRA rebuilt on that engine, with its YAML schema unchanged from the outside.
4. If no-go: say so, ship whichever of the five capabilities stand on their own, and close the rest.

## Definition of done

- [x] The comparison exists and carries an explicit go/no-go
- [x] An existing mission's `modules.QRA` block still works, unchanged, with a test proving it — the QRA Lua suite passes with no assertion changed (one test double now goes through `veaf.collectSpawnedGroup`, the real insertion point), and so does the generator sweep (`test_qra_keys_reach_the_lua.py`); the in-game check is R43 of `DCS-SESSION-TODO.md`
- [x] The six issues each either delivered or closed against the recorded decision — #185 answered by the comparison, the five others delivered
- [x] No pilot-facing label changed without its catalogue entry following — no label changed; three new messages added to the catalogue (`airwaves.msg_paused`, `msg_closed`, `msg_lost_friendlies`)

## Seen in game, 2026-12-07 (R43)

Demo test mission built from `develop` (6.42.0+10414c93), everything through the VEAF bridge, no pilot: an AI aircraft stands for the human. For a QRA its name is added to the zone's list of enemy humans (`_enemyHumanUnits`); for an air-wave zone the zone's `getPlayerUnitsNames` is replaced on the instance. The zone logic past that list is the shipped code.

| Item | Setup | Measured | Result |
|---|---|---|---|
| 1. An existing QRA, untouched | The demo's `QRA Sukhumi` (`airport_link` Sukhumi-Babushara, radius 40 km, 60 s before activating, 300 s before rearming); a blue F-15C orbiting 11 km from its centre at 6 000 m | `READY_WAITINGFORMORE` at once, `ACTIVE` and `QRA Sukhumi - Su-27 #2` spawned about 60 s later; Su-27s blown up and the intruder removed: `WILLREARM`, then `READY` again within the 300 s | ✅ |
| 2. QRA following the carrier | A QRA built through the bridge with `setFollowUnit("CVN-74 Stennis")`, radius 12.3 km, the carrier sailing at 7.7 m/s and 6 km from its start | Zone centre on the carrier all along (0 m). A Yak-52 orbiting 5 NM from where the carrier **started** (15 to 17 km from it now): no scramble in 89 s with a 20 s activation delay. A Yak-52 5 NM from where the carrier **is**: `ACTIVE` and a Su-27 spawned within 35 s | ✅ |
| 3. A wave deferred by 30 s, red players | Air-wave zone, red players, first wave `[0,0]_spawn cap, name fox3, delayed 30`, second wave `-cap fox3` | Zone `ACTIVE` with `hasPendingSpawns` true for 30 s, then `veafSpawn-f15-fox3 #0001` appears, **blue**; blown up: `WAITING_FOR_NEXTWAVE`, then wave 2 (`veafSpawn-f14a-fox3 #0001`) | ✅ |
| 3, alias form | Same, first wave `-cap fox3, delayed 30` | The wave spawned in the same tick as the command: `delayed` is dropped by any alias — [`FIX-DCS-CHECKS-2026-12-07`](../FIX-DCS-CHECKS-2026-12-07/PRD.md) ticket 04 | ❌ |
| 4. Friendly group shot down | Wave `{ groups = { "-cap fox3" }, friendlyGroups = { "[0,0]_spawn cap, name fox3" } }`; the friendly (red) F-15C blown up | `friendly groups are dead in R43 AW4`, `signalLostFriendlies()` with « R43 AW4 - perdu (plus d'alliés à défendre) », the zone restarts and deploys again | ✅ |
| 5. Closed once active | `setClosedOnceActive(true)`; p1 in the zone at activation, p2 flown in 29 s later | Roster = p1 only. p2: `signalClosed` at 0 s, flak from 31 s, destroyed at 62 s. p1: no escalation line, still alive | ✅ |

Not compared with a 6.27.0 log (item 1's re-opened case): the scramble happened, which is what the comparison would have tested.

## Former index entry

The row this lot had in `.backlog/README.md` until the index was split into short summaries (CHORE-BACKLOG-INDEX-SPLIT, 2026-10-03), kept verbatim.

**rebuild QRA on AirWaves instead of beside it.** David's idea, 2026-08-17, and it closes the six open AirWaves issues (#185, #186, #183, #182, #179, #176) into one design rather than six tickets. The numbers that make it worth doing: two modules do neighbouring work — `veafAirWaves.lua` is **59 KB** and the QRA trio **61 KB** — roughly 120 KB to watch a zone, scramble something, and track whether it died. And #185 never started: `veafAirWaves.lua` mentions QRA **not once**, so "replace the QRA module" has been an intention for three years with no code behind it. **A design lot before a refactor**, deliberately: a merge is only an optimisation if the two behaviours are one behaviour with different settings, and that must be established — a QRA is arguably a single-wave AirWave with a re-arm rule, but `veafQraLogistics` has no AirWaves equivalent and this month's `active_at_start` work landed on QRA. **No-go is an acceptable outcome**, reached explicitly rather than by drift. The hard half is migration: every VEAF mission declares QRAs in `mission.yaml`, so the schema must keep working from the outside, `convert-v5`'s extraction must still land somewhere valid, and a merge that reworded a pilot-facing label would move 48 catalogue entries
