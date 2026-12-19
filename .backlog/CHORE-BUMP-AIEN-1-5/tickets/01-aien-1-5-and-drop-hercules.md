# 01 — AIEN 1.5, Hercules out of the watch

Status: ✅ done

**Superseded on 2026-12-17**: David decided to remove AIEN ([CHORE-REMOVE-AIEN](../../CHORE-REMOVE-AIEN/PRD.md)). The in-game check (step 3) ran the same day; its results are kept for the record.
Hercules stays out of the drift watch, the part of this lot that remains.

1. Take upstream `v1.5.0.0201` and re-apply our patches to it, as a patch on upstream (not a fork rebase): the VEAF logger, `AIEN_icl_tag`, `dontInitialize = true`, the `groupSA` guard (drop it if 1.5 fixed the nil `og.sa` itself — say which), then stylua. Get the exact list by diffing, after stylua on both, the vendored copy against upstream `f239b4bb`. Read the upstream changes from 2025-04-13 to 1.5 and list what changes for our missions (settings, menus, behaviour, performance).
   Then fix `vendored.yaml`: `vendoring: patched`, the source being upstream, the real pin, and a `manual_steps` that says how to redo this. Recommend to David whether to keep `VEAF/AIEN` (bring `stable` to 1.5 and carry our patches as commits there, so the next bump is a rebase) or archive it; do what he decides.
2. Remove the `hercules` entry from `vendored.yaml`, after checking with `git log` when and why `Hercules_Cargo.lua` left, and that nothing in the tools or the missions still loads it.
3. Check AIEN 1.5 in game on one Open Training mission (local server): it loads with no Lua error in `dcs.log` and reacts to a shot at an AI ground group. Deadline: 15 min of game time.
4. CHANGELOG entry; close #1442 from the PR.

Done when: the drift watch reports nothing for AIEN and Hercules, and the in-game check is written here.

## Outcome

Steps 1, 2 and 4 are done.
Step 3, the in-game check (R64), was run in DCS on 2026-12-17: see « Checked in DCS » below.
`poetry run check-vendored` reports nothing for AIEN, and Hercules is no longer in the list.

### The patches on `v1.5.0.0201`

Each is marked `VEAF` in `AIEN.lua` and has a test, but for `fId > 1`.

| Patch | Why |
|---|---|
| `dontInitialize = true` | the mission decides when AIEN starts |
| `AIEN_icl_tag` | only the groups whose name holds the tag are handled |
| a local `env` in front of DCS's | every message goes to the VEAF logger; replaces the embedded logger and the hundreds of rewritten lines of the former copy |
| `groupSA(og)` in place of `og.sa` | **kept**: 1.5 no longer raises on a missing `sa` (but in `AIEN_testReactions`), it skips the group, so a group hit from the start never calls counter-battery fire |
| `PHASE ~= "Initialization"` in `event_birth` | new in 1.5: the carriers are loaded with infantry at birth, even when AIEN is not started, so the Normandy Open Training (neither CTLD nor CSAR) would have dismounted soldiers from each vehicle that is hit |
| `skmsg ~= true` in `groupfireAtPoint`, and `fId > 1` in `update_ARTY` | upstream bug: it tests `skmsg == false`, which no caller passes, so no fire mission is announced to its side any more |
| the drone's name in `event_birth` | upstream bug: it reads a variable that is nil there when the detailed log is on |

`veaf.lua` sets two values: `initiative = false` (new in 1.5, true upstream: tanks and IFVs go on their own toward weaker enemies), and `AIEN_debugProcessDetail = false` (in 1.5 it writes at the info level every 0.2 s).

The upstream code was read before it was brought in: no network, no code loading.
It writes files (its tables, under `Logs`) only when DCS is desanitized and the detailed log is on, as before.

### What changes in a mission, from the 2025-04-13 code to 1.5

In a mission that does not start AIEN, almost nothing: the old and new copies were run side by side on the mocks.
The hit handler stops, suppresses and calls counter-battery fire as before; a group it makes react, rarely, now draws from 1.5's reactions.
In one that calls `AIEN.performPhaseCycle()`:

- a group under fire can also take cover behind the terrain, flank or retreat; these need a high skill, which a group spawned in game never has (AIEN gives it a draw from 2 to 5);
- logistics can evade;
- a withdrawal never goes toward the enemy;
- ground support is not called against a shooter more than 5 km away;
- air support exists, off by default, and stays off;
- `AIEN.onReaction`, `AIEN_testReactions` and `AIEN_testAirSupport` are new for scripts; `AIEN_testActions` is gone.

There is no F10 menu, before or after.

### Found on the way: AIEN is on in seven Open Trainings, and started in none

`AIEN: true` loads the script and `veaf.lua` configures it, but nothing calls `AIEN.performPhaseCycle()`.
The v5 template did, in `missionConfig.lua`; `dbfbcd10a` removed it, and the generated configuration does not write it.
No `mission-script.lua` of the seven missions calls it, nor the demo mission's or Marteau du Golan's.
So only the hit handler runs: a vehicle that is hit stops its group, armour hit from the air or by artillery holds its fire for a moment, and an artillery group of the side that was hit, in range and with a radar near, can fire at the shooter.
There are no automatic fire missions and no dismounts, and almost no reactions: only the groups the counter-battery has assessed.
Starting it, or turning it off, changes public missions: David's decision, not this lot's.
It is in the known limitations (`aien-is-loaded-and-never-started`).

### Recommendation on `VEAF/AIEN`

Archive it.
It holds no commit of ours, nothing is taken from it any more, and the patches are few, marked and tested here.

## Checked in DCS (R64, 2026-12-17)

A copy of the Caucasus Open Training, built from `develop` at `46798230d`, on a local headless server with nobody on it.
Each measurement started on a freshly loaded mission.

| Item | Result | Evidence |
|---|---|---|
| 1. It loads | passed | `AIEN: Loaded (BUT NOT INITIALIZED) 1.5.0201-VEAF-2026.12.17, released 2026.12.07`, no Lua error naming `AIEN.lua` |
| 2. It sees the hits | passed | two armoured platoons 1.5 km apart, placed at t=86 s; 13 lines `AIEN.event_hit, S_EVENT_HIT, coalition check return AI_consent true`; 13 units down to 4 by t=136 s |
| 3. It reacts, once started, with `develop` | **failed** | hits, but no `available actions` line and nobody moved, watched to t=349 s; the cause was found, so the 15 minutes were not waited for |
| 3. The same with the fix of [#1527](https://github.com/VEAF/VEAF-Mission-Creation-Tools/pull/1527) | passed | `S_EVENT_HIT, available actions 8`, `executeReactions, action success = true`; two red platoons hit by one Abrams launched smoke, then moved 180 m and 168 m by t=426 s |

Two upstream bugs, both fixed by #1527:

- a pass over the groups ended at the first group that was gone. The Open Training loses 142 groups at its start, so the passes assessed about two groups each; with the fix, the first pass takes 46 s and covers them all.
- the artillery pass dropped, for good, each living group it met before its assessment. A group spawned in game was one of them.

**Without #1527, starting AIEN in an Open Training does nothing visible.**

Two behaviours to know, both upstream's:

- each hit stops the group, so a group hit again and again stays where it is; it moves between two hits, or after them;
- a group in a very lethal fight dies before it moves: the reaction starts some 20 s after the hit, behind its smoke.

### What the started cycle costs

With the fix, at the normal log level: 116 groups, 414 active units, no player, no rendering, 60 s windows.

| | frames/s | p50 | p95 | p99 | longest | CPU cores |
|---|---|---|---|---|---|---|
| before `AIEN.performPhaseCycle()` | 66 to 68 | 14.5 ms | 21.5 to 29 ms | 31.6 ms | 106 to 124 ms | 0.22 to 0.28 |
| after | 66 to 67 | 14.5 ms | 20.5 to 29 ms | 31.6 ms | 114 to 126 ms | 0.27 to 0.32 |

The first call takes 24 ms, once.
Then about 308 steps a minute cost 9 ms a minute or less in all, 3 ms for the longest.
Not measured: with players, with every combat zone activated, and over an evening.
