# FEAT-CAMPAIGN-SAVE-INCREMENTAL — the campaign save is written a little at a time, never in one frame

Status: ✅ done (VMCT #1412 and VEAF-DCSServerBot 568b4eaa; closed 2026-12-07 on David's word, the in-game checks are not run: usage will tell)

Origin: David, 2026-12-06, answering the question of the 100 KB ceiling in ticket 01 of FEAT-CAMPAIGN-SITAC-UNITS.
The ceiling was an unmeasured guess of mine, and it is the wrong answer: the cost to avoid is **one long frame**, not a big file.
David's design: take a **snapshot in memory** at one instant, then **drain it into the file a batch per tick**, with a **keyword at the end of the file** that says it is whole.

## What was measured (2026-12-06, the Campagne server)

`persistent.state` is 852 994 bytes, written every `save_seconds` (60 s of running mission time) by the DCS Lua thread, in one go:

| Key | Bytes | Share |
|---|---|---|
| `scenery_destroyed` (11 203 destroyed scenery objects) | 768 096 | 90 % |
| `zones` (570 living garrison units, structures, captures) | 68 241 | 8 % |
| `sitac` (the map block) | 14 566 | 1.7 % |
| `parts`, `convoys`, `sides` | 1 983 | 0.2 % |

FEAT-CAMPAIGN-SITAC-UNITS adds about 215 bytes per unit to `sitac`: about 122 KB for 570 units, +14 % on the file.

**The file is written twice per save today.** `veafCampaign.writeState` writes `persistent.state.tmp`, then moves it over the real file with `os.rename`; the VEAF servers sanitize `os` (measured 2026-10-03), so it writes the complete temporary and then **the real file again**. `readSave` falls back on the `.tmp` when the real file is cut short (#1146). About 1.7 MB per minute go to disk for 850 KB of state.

## Decisions (David, 2026-12-06)

1. **No size ceiling.** The whole state is written, whatever its size, in several steps.
2. **Snapshot, then drain.** One cheap tick copies into memory the raw data of the file (the units with their `x`, `z`, type, alive, group, zone, `detected`; the zones; the sides). No conversion, no serialization, no disk. Each following tick serializes and writes a batch of the stack; the last one writes the keyword and closes the file.
3. **The keyword ends the file.** A file without it is not whole. No `rename`: the VEAF servers have no `os`.
4. **Two slots in turn.** Two files, written in turn: the save always goes to the **older** one, so a crash during the drain leaves the other whole. The reload reads the newest **complete** slot. Because the current temporary already plays that role, the drain **replaces the double write**: one write per save, half the bytes written to disk.
5. **One logical state.** The `sitac` block stays inside the state (David refused two files for it: it weighs 14.5 KB now and nothing in it is useless for persistence). Separating `scenery_destroyed` is a different lot, [FEAT-CAMPAIGN-SCENERY-SAVE](../FEAT-CAMPAIGN-SCENERY-SAVE/PRD.md).

## Design notes

- **The keyword is a Lua comment** (for example `-- VEAF-STATE-COMPLETE <seq>` on the last line): the file stays loadable by `loadstring`, and any reader that does not know it still reads a whole file.
- **Which slot is newer:** a `seq` number (or the mission clock) written at the top of the state; the keyword line repeats it, so a cut file whose header is new and keyword missing is never taken for the newest.
- **A save that is not finished when the next is due:** the drain in progress ends; no new snapshot is taken. The file is a few seconds late, nothing else.
- **A save that cannot wait:** `endCampaign` and `onMissionEnd` call `writeState` and need the state written **before** the process goes. They keep a synchronous write (the same serializer, one go, into the older slot, keyword last). A test calls each.
- **A legacy file** (`persistent.state` with neither `seq` nor keyword, from before this lot) is read when no slot carries a keyword, then replaced by the first save.
- **Batch size** is a campaign setting (units per tick), default chosen from a measure of one batch in game; the snapshot tick is measured too.
- **A unit's place:** a garrison unit of an awake zone is written where the unit **is** (`Unit.getByName`), not at its spawn point: the mobile platoons of 6.42.0 drive in the world without `unit.x`/`unit.z` moving. Found by the review of #1407 (ticket 01 of SITAC-UNITS), which wrote the registered point. A unit not found in the world falls back on the record.

## Scope

| # | Ticket | Repository |
|---|---|---|
| 01 | [Snapshot, drain by batches, keyword, two slots, reload](tickets/01-snapshot-and-drain.md) | VMCT (this one) |
| 02 | [The bot reads the newest complete slot, and keeps its last whole copy](tickets/02-bot-reads-complete-slot.md) | `VEAF/DCSServerBot` |

## Out of scope

- `scenery_destroyed` (its own lot).
- Episodic campaigns' `mission-NN.state` files: same writer, but nobody reloads them mid-run; the lot may leave them on the synchronous path.

## Order

After FEAT-CAMPAIGN-SITAC-UNITS ticket 01 (PR #1407): the drain serializes what that ticket adds. The correction of the unit position found in its review is made **here**, once, in the snapshot.
