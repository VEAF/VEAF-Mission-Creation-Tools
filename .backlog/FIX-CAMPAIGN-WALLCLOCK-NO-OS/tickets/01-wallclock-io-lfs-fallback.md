# 01 — Real time through `io` + `lfs` when `os` is sanitized

Status: ✅ done — shipped, not checked in game; closed 2026-12-30 (David: production is the test), what to look for is in [untested-in-production](../../../docs/agents/untested-in-production.md)

When `os.time` is unavailable, `veafCampaign.wallClock()` writes a fixed file under `lfs.writedir()` (`Logs\veafCampaign-clock.txt`), closes it and returns `lfs.attributes(path, "modification")`.
Every step runs under `pcall`; the result is nil only when `io` or `lfs` is missing or a step fails.
`io` and `lfs` come from the globals, or from `SERVER_CONFIG.getModule` like `veaf.writeLineToTextFile`.

Cost: `wallClock()` runs at mission start, on each unit death and on each loss, so a burst of deaths could write many files.
The file is written at most once per second of mission time: a call within a second of the last measurement returns that measurement plus the mission time elapsed since.
A single anchor for the whole mission was turned down: mission time stops while the server is paused, and the anchor would then lag the real time by the length of every pause.
The one-second window spans a pause only when the pause starts less than a second after a measurement; the error is then the length of that pause, once.

Done when: Lua tests cover `os` present (returns `os.time`), `os` absent with `io` + `lfs` present (returns the file's modification time, one write per mission second), and everything absent (nil).
