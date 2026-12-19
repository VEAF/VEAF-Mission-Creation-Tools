# FIX-DCS-CHECKS-2026-12-07 — what the in-game checks of 2026-12-07 found

Status: 🧑 waiting-human — every ticket waits for its in-game check (DCS); see each ticket

Origin: the checks run without a pilot on 2026-12-07 (R59, R41, R42, R43, R57 of `DCS-SESSION-TODO.md`), on the demo test mission built from `develop` (6.42.0+10414c93), everything read through the VEAF bridge.
Five defects came out of them; one lot, one branch, one PR.

| # | Status | Ticket |
|---|---|---|
| [01](tickets/01-escort-a-group-added-by-script.md) | 🧑 | An escort does not follow a group added by script (`-awacs` escort, `-escort` on a spawned airplane) |
| [02](tickets/02-cap-chases-out-of-its-zone.md) | 🧑 | A CAP chases a leaving target far out of its zone, with no watchdog order |
| [03](tickets/03-moved-tanker-back-in-the-menu-later.md) | 🧑 | A moved tanker comes back in DCS's Tanker menu after 2.5 min, not 1 |
| [04](tickets/04-alias-drops-delayed.md) | ✅ | An alias command (`-cap …, delayed 30`) spawns at once: `veafShortcuts` drops `delayed` |
| [05](tickets/05-farp-menu-refresh-and-indestructible-farp.md) | 🧑 | A FARP laid around a landed helicopter is missing from its CTLD menu; an `Invisible FARP` does not die |
