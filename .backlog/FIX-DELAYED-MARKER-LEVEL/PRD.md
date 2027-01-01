# FIX-DELAYED-MARKER-LEVEL — a command put off or repeated keeps its author's level

Status: ✅ done — shipped, not checked in game; what to look for is in [untested-in-production](../../docs/agents/untested-in-production.md)

Origin: writing the pilot guide's missing section on `repeat` and `delay` (2027-01-01), the syntax was run against the code before being documented.

## The defect

`veafCommands` removes a marker as soon as its command is accepted.
The level of the author is read from that marker (`world.getMarkPanels`) at the moment the command runs, so a command that runs later found nobody: level -1, refused with « use the password ».

Measured on the mocks, a VEAF pilot on a server with security on:

| Marker | Before | After |
|---|---|---|
| `-armor!600` | never | at 600 s |
| `-armor, delayed 600` | never | at 600 s |
| `-armor, repeat 3, delay 300` | once | four times, every 300 s |
| `_spawn smoke, repeat 3, delay 300` (open to everyone) | four times | four times |

With security off, all of them already worked, which is why nobody saw it.

## The fix

The level is read when the marker is dropped and lent to the mark's id while the scheduled call runs (`veafSecurity.scheduleForAuthor`).

## Tickets

- [01 — the level outlives the marker](tickets/01-level-outlives-the-marker.md)
- [02 — the pilot guide explains repeat and delay](tickets/02-guide-repeat-and-delay.md)
