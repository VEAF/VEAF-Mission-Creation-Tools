# FIX-CAMPAIGN-GROUP-LOSES-RADAR — a SAM site recorded without its radar or command post is dead, and nothing says so

Status: ✅ done — 01 and 02 shipped in 6.43.0; closed by David, 2026-12-30: nothing to repair, the Oronte campaign restarted from scratch on 2026-12-21, on a build that holds the fix

Rex, 2026-12-07: the IRIS-T site on waypoint 9 of the Oronte campaign (zone Jisr al-Shughur) does not deploy. He suspected a slope. The investigation of ticket 01 of `FIX-CAMPAIGN-SLOPE-AWARE-SITES` found another cause, read from the server's `persistent.state` and `dcs.log` on 2026-12-07.

## Read (2026-12-07)

- The `iristslm` group is 7 units: radar (STR), command post (CP), four launchers (LN), one to two M1083 lorries.
- Jisr al-Shughur's record holds 6: `LN x4, M1083 x2`. The radar and the command post are in the record neither alive nor dead. The two other IRIS-T sites (Aleppo, Abu al-Duhur) are whole, and a launcher of Abu al-Duhur killed an L-39ZA on 2026-12-06.
- `recordPlaced` (`veafCampaign.lua:762`) drops, with no log line, every placed unit whose spot is on concrete, within 15 m of a building, or refused by `veafUnits.checkPositionForUnit`. It is the only place a placed unit can vanish from the record. The two missing units were at the middle of the block, in a town.
- Every spawn of that group since 2026-12-05 logs `Skynet: you have added an SAM site that Skynet IADS can not handle: Jisr al-Shughur upgrade 1 iristslm`. A battery of launchers with no radar cannot engage.
- The same loss can hit any group with a part that cannot be replaced (a radar, a command post): the three SAM sites, the long- and medium-range batteries, the NASAMS, the Patriot.
- The slope is not measured and is not the cause here: the terrain was read from a public DEM, not from DCS.

## Scope

Three tickets: [01 — log every unit dropped, with the reason](tickets/01-log-dropped-units.md), [02 — place again a group that lost its radar or command post](tickets/02-replace-the-whole-group.md), [03 — repair the Jisr al-Shughur site on the server](tickets/03-repair-jisr-al-shughur.md).
