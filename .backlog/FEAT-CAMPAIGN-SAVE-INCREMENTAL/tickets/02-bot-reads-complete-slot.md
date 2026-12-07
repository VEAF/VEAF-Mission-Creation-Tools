# 02 — The bot reads the newest complete slot, and keeps its last whole copy

Status: ✅ done (VEAF-DCSServerBot, branch veaf-3.0.5, commit 568b4eaa, merged with PR #5 on 2026-12-06; checked 2026-12-07: `reader.py` and its tests cover each case)
Type: feature
Repository: `VEAF/DCSServerBot` (plugin `campaign`), after ticket 01

## Read

The PRD of the lot. The plugin reads `persistent.state` of the campaign server's `Missions/Saves/<campaign>/` and serves the `sitac` block through `/serverapi/campaign/list` and `/sitac`. After ticket 01 that folder holds **two slots**, one of them being written most of the time, and a file is whole only if it ends with the keyword.

## To do (tests first)

- Read **both** slots; keep those whose last line is the keyword (`-- VEAF-STATE-COMPLETE <seq>`) and whose `seq` matches the header; serve the highest `seq`.
- If no slot is complete, serve the **last whole copy kept in memory**, not the cut file; if there is none (first read after a bot restart during a drain), answer the existing "no data" way, never a half-read table.
- A legacy file (no keyword, no `seq`) is accepted when it is the only one, as ticket 01's reload does.
- Cache by `(mtime, size)` per slot, so a read costs nothing when neither moved.
- Tests with fixtures: a whole slot, a cut slot, two whole slots (newer wins), a cut newer slot and a whole older one, a legacy file.
- README of the plugin; note in `VEAF/foothold-sitac` (fixture `persistent.state`) if it reads the same file, without editing it here.
- Restart of the bot is David's; say it in the PR.

## Done when

The bot never serves a state that is cut, and a campaign being written is always read from its last whole slot; with tests for each case above.
