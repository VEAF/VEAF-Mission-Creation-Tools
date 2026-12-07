# FIX-DCS-CHECKS-2026-12-07 — what the in-game checks of 2026-12-07 found

Status: ⬜ ready

Origin: the checks run without a pilot on 2026-12-07 (R59, R41, R42 of `DCS-SESSION-TODO.md`), on the demo test mission built from `develop` (6.42.0+10414c93), everything read through the VEAF bridge.
Two defects came out of them; one lot, one branch, one PR.

| # | Status | Ticket |
|---|---|---|
| [01](tickets/01-escort-a-group-added-by-script.md) | ⬜ | An escort does not follow a group added by script (`-awacs` escort, `-escort` on a spawned airplane) |
| [02](tickets/02-cap-chases-out-of-its-zone.md) | ⬜ | A CAP chases a leaving target far out of its zone, with no watchdog order |
