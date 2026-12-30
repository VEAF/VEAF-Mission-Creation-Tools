# FIX-TRIPACK-FIELD-REPORTS — three defects a 6.19.0 flight surfaced, one of them our own fix left half-applied

Status: ✅ done — shipped, not checked in game; closed 2026-12-30 (David: production is the test), what to look for is in [untested-in-production](../../docs/agents/untested-in-production.md)

Origin: Tripack's session of 2026-09-03 on `Snowfox_20260903.miz` (Persian Gulf), reported the same
evening with screenshots and `dcs.log`. Three reports, unrelated in the code and related in time:
they all came out of one flight against the current release. He sent the mission itself, its
Skynet-off twin and the mission sources on **2026-09-05**, which is what turned two of the three
open questions into measurements.

The log carries two missions built with different toolchains, which is what makes it worth reading:

| Mission loaded | VEAF | Skynet |
|---|---|---|
| 18:10:55, 18:17:01 | 6.16.0+87da906 | 3.4.0RP (10.09.2025), stock |
| 18:11:35, 18:17:51 | **6.19.0+01e150d** | **3.4.0RP-VEAF build 30.08.2026** |

Everything below was observed on the 6.19.0 pair.

## What he hit

| # | Report | Status of the diagnosis |
|---|---|---|
| 1 | *"tous mes sam sont inactifs … je n'arrive pas à afficher le statut, ni les contacts"*, with `SKYNET.enabled: true`. Re-run with Skynet switched off: *"les sam fonctionnent nickel, c'est donc skynet qui est pété"* | **root cause held**, see below |
| 2 | *"le déplacement automatique des unités CZ est un peu buggé"* — ZU-23s of a combat zone standing kilometres out to sea on the F10 map, while the editor has them on Abu Musa island | **partly**: a second defect on the same path is now fully explained (six naval groups never spawn, tickets 02+03); the sea-borne ZU-23s are still **not** explained, but the hypothesis is bounded |
| 3 | *"réaction bizarre des avions de la QRA, tout se déclenche mais ils font leur nav tranquilos … la semaine passée ils étaient méchants, rien touché de mon côté depuis"* | **cause held**: the clone drops the group's `task` (here `'CAP'`), a field MiST forwarded and the record does not carry |

## Report 1 — the fix of #908, not applied to its twin

`SkynetIADS:activate` schedules its contact-evaluation cycle with a **hardcoded start time of `1`**
— one second of mission time, long past by the time an IADS initialises (18:29:48 in the log, some
three minutes in). Skynet does this at three sites; `goSilentToEvadeHARM` is the only one that
passes an absolute future time.

MiST tolerated it: its own 10 ms loop ran anything whose time had come *or gone*
([`mist.lua:1526`](../../src/scripts/community/mist.lua)). The compatibility module that replaced
MiST inside the fork ([#846](https://github.com/VEAF/VEAF-Mission-Creation-Tools/pull/846),
2026-08-30) hands the value straight to the native timer
([`skynet-iads-compiled.lua:197`](../../src/scripts/community/skynet-iads-compiled.lua)) — with a
docstring promising the floor it does not implement: *"a time already past means the next tick"*.

**This is the same defect as FIX-TUTORIAL-FIRST-RUN ticket 05**, found four days earlier on
`spawnSmoke` and fixed there by clamping in `veafScheduler`
([`veafScheduler.lua:139`](../../src/scripts/veaf/veafScheduler.lua)), whose comment records the
symptom in so many words: *"a dropped task leaves no trace at all: `spawnSmoke` reported success and
no smoke ever appeared."* The Skynet twin lives in another repository and was not carried along.

One dropped task explains all three of Tripack's symptoms at once:

- `evaluateContacts` never runs → the IADS never wakes the radars it darkened on registration → **every
  SAM inactive**;
- `printSystemStatus()` is called at the end of that same cycle
  ([`:1923`](../../src/scripts/community/skynet-iads-compiled.lua)) → the radio menu flips the flag and
  **nobody ever reads it** — status and contacts stay blank;
- Skynet off, the SAMs are untouched → **they work**.

No Skynet error anywhere in the log, which is exactly the signature: nothing raises, a task is lost.

## Report 2 — six naval groups of a combat zone never spawn

Certain, and reproduced identically on both 6.19.0 loads:

```
VEAF-SPAWNER|E|_drawOrigin|8777: no point within 0m of the requested spot is valid terrain
  for [CMBT_BANDAR_E_JASK - Cargo Ship]     (also - Navy)
  for [CMBT_HAVADARYA - Submarine]          (also - Navy, - Cargo Ship)
  for [CMBT_RAJAEI - Cargo Ship]
```

`_drawOrigin` returns `nil`, `_spawn` returns `false`, the group is not created. Upstream of it,
thirteen `findSpawnPoint` calls fail at 50 m — mechanical, since
[`acceptableGroundPoint`](../../src/scripts/veaf/veaf.lua) only ever accepts **dry land** and
[`spawnElement`](../../src/scripts/veaf/veafCombatZone.lua) calls it for every element of a zone,
ships included. A hull will never find its point.

**Measured 2026-09-05, and the answer inverts the log's suggestion.** The six are `ship` groups, so
they are validated against water and a hull at anchor passes. They are refused because the search
**succeeded**: they lie alongside a quay, `findSpawnPoint` finds dry land within 50 m and moves them
onto it, and the terrain check then correctly refuses a ship on a quay. The twelve ships whose search
*failed* are the ones that spawn — they sit far enough out that no land is within reach, so they keep
their declared position. The cross-check is exact: not one refused group appears among the thirteen
logged failures, and the nearest is 16 km away. Ticket 02 therefore fixes all six; ticket 03 keeps
the instrumentation that would have made this readable from the log alone.

The sea-borne ZU-23s stay unexplained, but the mission moved the question. This zone's five ZU-23s are
**one group spread over 4.3 km** — Tripack ringed the island with them. The spawn translates a whole
group by one offset measured against its first unit, so anchoring on the wrong unit displaces every
ZU-23 by kilometres. The earlier reasoning ruled that out on the spawn radius (50 m), which was the
wrong quantity to look at. Ticket 04 carries the three candidate anchors.

## Report 3 — a field the editor sets and the clone drops

The log gave nothing (`VEAF-QRA` speaks only at `debug`), and the first hypothesis — a route pushed
without its engagement tasks — was checked and ruled out: `getGroupRoute` does project each point's
`task`. The mission sources named the real one.

`QRA_SOUTH` deploys pre-placed groups, so it clones them. `CAP_AL_MINHAD-1` carries `task = 'CAP'`,
`taskSelected = true` and an `EngageTargetsInZone` on waypoint 2. The clone reads
`veafMissionDb.getGroupRecord`, whose ten fields do **not** include `task` — the word does not appear
anywhere in that file — and nothing puts it back before `coalition.addGroup`. So a CAP flight reaches
DCS with its per-waypoint engagement intact and **no mission task at all**.

MiST carried it (`mist.DBs[...].task = group_data.task`, `mist.lua:264`), which places the loss exactly
between the version where Tripack's QRA was *"méchante"* and the one where it is not. The same gap
drops `taskSelected`, `uncontrolled`, `frequency`, `modulation`, `communication` and `radioSet` from
**every** clone and respawn in the framework, not just the QRA's.

## Constraints

- **Ticket 01's change is in another repository.** The artefact here is compiled, so a local patch is
  overwritten by the next regeneration. `vendored.yaml` states the three steps and the one that gets
  forgotten: recompile, **run stylua**, re-apply the `RP-VEAF` label.
- Ticket 04 must not ship a guess: its cause is still unnamed, and the ticket says so rather than
  fixing the first plausible thing.
- Ticket 05's field list is **enumerated from the mission schema**, not sampled from the seven found
  in this mission — the sweep is the deliverable.
- Quality ratchet: `veafDcsSpawner` and `veafCombatZone` are touched by tickets 02/03, so their mypy
  exclusions — if any — go, and the Lua coverage floor moves with the tests added.

## Scope

| # | Ticket | Type | Status |
|---|--------|------|--------|
| 01 | [Skynet's scheduler keeps the promise its docstring makes](tickets/01-skynet-scheduler-floor.md) | fix | ✅ |
| 02 | [A zone's naval element looks for water, not for dry land](tickets/02-naval-elements-look-for-water.md) | fix | ✅ |
| 03 | [Why the terrain check refuses a ship already at sea](tickets/03-measure-the-naval-refusal.md) | fix | ✅ |
| 04 | [ZU-23s of a combat zone come up kilometres out to sea](tickets/04-units-displaced-out-to-sea.md) | fix | ✅ |
| 05 | [A cloned group loses the mission task the editor gave it](tickets/05-qra-scrambles-without-engaging.md) | fix | ✅ |

**All five are workable.** Tripack sent `Snowfox_20260903.miz`, its Skynet-off twin and the mission
sources on 2026-09-05, and the measurements below replaced three open questions with answers.

Ticket 04 was worked the same day and the hypothesis held: the offset that translates a zone's group
is read from **two sources** — the mission record's `units[1]` at one end, `Group:getUnit(1)` at the
other — and any disagreement between them moves the whole group by the spacing between two different
units. Measured on the real coordinates: 1 976 m and 3 340 m in the two scenarios that make them
disagree. The anchor is now read from the record by name, so they cannot. What is **not** established
is that either scenario occurred in Tripack's mission, which is why the ticket sits at 🧑 with an
in-game check queued rather than closed.

## All five landed — the lot waits only on the game

| # | | Shipped in |
|---|---|---|
| 01 | Skynet's scheduler floor | fork [#5](https://github.com/VEAF/Skynet-IADS/pull/5) + [#917](https://github.com/VEAF/VEAF-Mission-Creation-Tools/pull/917) |
| 02, 05 | naval terrain search, and the group fields a clone dropped | [#918](https://github.com/VEAF/VEAF-Mission-Creation-Tools/pull/918) |
| 03 | the refusal now names the surface it required | [#918](https://github.com/VEAF/VEAF-Mission-Creation-Tools/pull/918) |
| 04 | one anchor for the offset, and `#spawnradius=0` proven to be an identity spawn | [#921](https://github.com/VEAF/VEAF-Mission-Creation-Tools/pull/921) |

Two observations still need DCS started, both queued in
[`DCS-SESSION-TODO.md`](../../DCS-SESSION-TODO.md) and deliberately paired:

- **R12 + R13** rest on the same unproven wager — does the native timer discard a call scheduled for
  a time already elapsed? One session settles the smoke of FIX-TUTORIAL-FIRST-RUN and Skynet's
  contact cycle at once.
- **Ticket 04's trigger**: the mechanism is proven and the family removed, but nothing shows which
  scenario fired in Tripack's own mission. A `debug` run of it answers in three numbers.

Sourcery reviewed none of the four PRs: its weekly 250 000-character budget was spent when the first
one opened, so every merge here was CI-green-plus-David's-call rather than a clean review. Worth
re-reading when the budget resets.

**Two follow-ups came out of the lot rather than out of the reports**, and are recorded where they
belong instead of here:

- [`FEAT-COMBATZONE-ZONE-SPAWN-RADIUS`](../archive/FEAT-COMBATZONE-ZONE-SPAWN-RADIUS.md) — Tripack's
  revetments: a zone-level default, since the group tag and the mission-wide global already exist.
- The harness cannot see dispersion at all: `dcs_mocks` answers `math.random()` with a constant 0, so
  every draw lands on the centre and a dispersion assertion passes both ways. Written up in ticket
  04, and the reason `dcs_mocks.setRandomSequence` has to be driven by any test that means to
  exercise a radius.

## In-game check — 2026-10-03

From `FIX-IN-GAME-SESSION-2026-10-03`.

Ticket 01 verified (R13): Skynet woke up and every site fired at two unarmed F-16.
Ticket 05 verified: a QRA clone carrying `task = CAP` and `EngageTargetsInZone` fired an R-27 at an
intruder in its zone. Ticket 04 (the ZU-23 out at sea) was not run.

## Former index entry

The row this lot had in `.backlog/README.md` until the index was split into short summaries (CHORE-BACKLOG-INDEX-SPLIT, 2026-10-03), kept verbatim.

**three defects one 6.19.0 flight surfaced**, reported by Tripack on 2026-09-03 with screenshots and a `dcs.log` that happens to hold both a 6.16.0 and a 6.19.0 mission. (1) **Skynet is dead and says nothing**: every SAM inactive, IADS status and contacts blank, and *"même mission relancée en l'ayant coupé, les sam fonctionnent nickel"*. Root cause held — `SkynetIADS:activate` arms its contact cycle with a hardcoded start time of `1`, long past by the time an IADS initialises, and the compatibility module that replaced MiST in the fork (#846) hands it to the native timer while its own docstring promises the floor it does not implement. One lost task explains all three symptoms: no cycle, so no radar ever re-enabled and `printSystemStatus` never called. It is **the same defect as FIX-TUTORIAL-FIRST-RUN ticket 05**, fixed in `veafScheduler` four days earlier and not carried across the repository boundary. (2) On the combat-zone spawn path, the log proves a defect Tripack did not report: **six naval groups of three zones are never created**, refused by the terrain check, and upstream of them `findSpawnPoint` searches dry land for every element of a zone, hulls included — a ship can never satisfy it. Why the check then also refuses them is not established and ticket 03 measures it rather than guessing. (3) His actual report on that path — ZU-23s standing kilometres out to sea while the editor has them on Abu Musa — is **not explained**: the mission's spawn radius is 50 m and no path read produces a kilometre. (4) **QRA scrambles and never engages**, a regression against the week before with nothing touched on his side; the one plausible mechanism (a route pushed without its engagement tasks) was checked and ruled out, and the QRA says nothing at `INFO`. **Updated 2026-09-05 with his mission file**, which settled two of the three: the six naval groups are refused because the search *succeeded* — they lie alongside a quay, `findSpawnPoint` finds land within 50 m and drags them onto it, and the twelve ships whose search failed are precisely the ones that spawn (no refused group appears among the thirteen logged failures, nearest 16 km). And the QRA: `QRA_SOUTH` clones pre-placed groups, `CAP_AL_MINHAD-1` carries `task = 'CAP'`, and `veafMissionDb`'s record does not carry `task` at all — the word appears nowhere in that file — so a CAP flight reaches DCS with no mission task. MiST forwarded it (`mist.lua:264`), which dates the loss to the spawner refactor, and the same gap drops `taskSelected`, `uncontrolled`, `frequency`, `modulation`, `communication` and `radioSet` from **every** clone in the framework. Only the sea-borne ZU-23s keep no named cause, and even there the mission moved the question: the zone's five ZU-23s are one group spread over 4.3 km, so anchoring on the wrong unit displaces them by kilometres — the earlier reasoning had ruled that out on the 50 m spawn radius, the wrong quantity. All five tickets workable **All five tickets landed** (#917 + fork #5, #918, #921); the lot waits only on DCS — R12+R13 share one unproven wager about the native timer, and ticket 04's trigger is still unidentified even though its mechanism is fixed. Two follow-ups came out of the work rather than the reports: FEAT-COMBATZONE-ZONE-SPAWN-RADIUS, and the finding that the Lua harness cannot see dispersion at all — `dcs_mocks` answers `math.random()` with a constant 0, so every draw lands on the centre and a dispersion assertion passes whichever way it is written
