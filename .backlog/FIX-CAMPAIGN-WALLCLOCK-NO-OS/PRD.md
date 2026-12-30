# FIX-CAMPAIGN-WALLCLOCK-NO-OS — the campaign's real time when DCS sanitizes `os`

Status: ✅ done — shipped, not checked in game; closed 2026-12-30 (David: production is the test), what to look for is in [untested-in-production](../../docs/agents/untested-in-production.md)

`veafCampaign.wallClock()` reads the real time with `os.time()`.
On the VEAF production servers, `MissionScripting.lua` sanitizes `os` and leaves `io` and `lfs` open (measured 2026-12-14 on `C:\DCS World OpenBeta Server\Scripts\MissionScripting.lua`).
So `wallClock()` returns nil in production, silently, and three values go missing:

- `veafCampaign.startedAt`, published as `started` in the SITAC block: the website needs it to show the controller's contact card, so callsign renaming does not work on veaf.org;
- `unit.diedAt`, the time of a garrison loss on the map's timeline;
- `loss.time`, the time of a convoy or aircraft loss (FEAT-CAMPAIGN-SITAC-LOSSES).

The tests passed on David's PC, where `os` is open.
David chose (2026-12-14, option a) a fallback through `io` and `lfs`: write a small file, read its modification time.

| # | Ticket |
|---|---|
| 01 | [Real time through `io` + `lfs` when `os` is sanitized](tickets/01-wallclock-io-lfs-fallback.md) |

Done when: `wallClock()` returns the real time with `os` absent and `io` + `lfs` present, Lua tests cover the three environments, the trap is a `kind: dcs` known limitation, and the website shows the controller's contact card on a campaign mission run on a VEAF server.
