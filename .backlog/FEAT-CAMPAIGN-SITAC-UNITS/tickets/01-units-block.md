# 01 — A `units` block in the `sitac` block

Status: 🔄 in-progress (PR open, to review)
Type: feature
Repository: VMCT (this one)

## Read

The PRD of the lot. Code: `veafCampaign.sitacTable` and its helpers (`sitacSupport`, `sitacPlayers`, `drawTerritory`), `veafCampaign.isRevealed`, `hidesFrom`, the garrison records (`entry.garrison[].units[]`: `x`, `z`, `alive`, `type`, `homeX`), the convoy records (`veafCampaign.convoys`, `record.alive`, `axisFrom`/`axisTo`), `coord.LOtoLL`. The block is rebuilt at every save and the reload never reads it. Reader of the block: `VEAF/foothold-sitac` (`veaf_campaign.py`) and the bot plugin of FEAT-CAMPAIGN-BOT-PLUGIN.

## To do (tests first, Lua: `poetry run test-lua`)

- A `units` key in the `sitac` block, a list of `{ side, kind, type, group, lat, lon, zone }` (and `route` for a convoy: the points it follows, as `[lat, lon]` pairs):
  - every **living** garrison unit of every **blue** zone;
  - the living garrison units of **every red zone**, each tagged `detected = isRevealed(zone)` at the time of the save: the game master sees them all, the advanced level only those tagged `detected`, and the **bot** does that filtering (the state file is not public). Same tag on convoys, from what the players are told;
  - convoys of both sides as the players are told of them, with their route (the same axis the F10 map draws);
  - **no aircraft** of either side in this version.
- Every unit of `units`, and every entry of the existing `zones`, also carries `mgrs`, the string **DCS itself computes** from `coord.LLtoMGRS` for that point (grid zone, 100 km square, then easting and northing to 1 m, 5 + 5 digits, for example `37S BV 12345 67890`). The site displays it without converting anything. Write the cost of the conversion at each save in the ticket (it runs for every unit once a minute).
- Garrison units are written at their **current** position (they wander and scatter), not at home.
- Measure the size added on a state taken from the Campagne server and write it in the ticket. Set a ceiling (say 100 KB); if it is exceeded, round the coordinates, then drop what is not drawn; as a last resort move the block to a file of its own and say so.
- Do not touch what the existing keys carry: the garrison stays counts only there.
- Docs: the persistent-campaign page (`doc/mission-maker/PERSISTENT_CAMPAIGN.md` and `.en.md`) where the `sitac` block is described; CHANGELOG; the `foothold-sitac` fixture `persistent.state` if it carries a `sitac` block (note it for that repository, do not edit it here).

## Done when

A state file written by a running campaign carries `units`, with the blue garrisons, the revealed red garrisons and the convoys with their routes, and every red garrison tagged `detected` or not by its zone's reveal; with tests for each of the three cases and the size measure written down.

## Flight check (with players, does not block)

After a save: `units` lists the blue garrisons; overfly a red zone to reveal it, wait a save, its units read `detected = true`; wait for the reveal to end, they read `false`.

## Delivered (2026-12-05)

Shape written: one entry per living garrison unit, and **one entry per convoy vehicle** (the first of each convoy carries `route`, the F10 axis as two `[lat, lon]` pairs, so the route is not repeated per vehicle). A convoy vehicle's `zone` is its destination; a neutral zone's garrison is not listed; a red convoy is `detected` once `record.reported` (the players were told). `mgrs` goes through `veafGeo.toStringMGRS(coord.LLtoMGRS(lat, lon), 5)`.

### Size measure

No Campagne-server state file is available from the cloud session, so this is **per unit**, measured with `veafCampaign.serialize` on entries with full-precision coordinates: **about 215 bytes per unit** (route: about 90 more, once per convoy). Added size = 215 bytes x (living garrison units + convoy vehicles).
The ceiling of 100 KB is reached at **about 465 units**: a campaign with more living units than that exceeds it. The unit count of the live state is the thing to read on the server (the state is 842 KB today); if it is over, the next step of the ticket applies (round `lat`/`lon` to 5 decimals, about 20 bytes per unit saved, then drop `group`/`zone`, then a file of its own). Not done here: nothing to decide it on.

### Cost of the MGRS conversion

One `coord.LLtoMGRS` call per unit and per zone at every save (one per minute of mission time). In the test harness the mock costs 0.003 s per 2000 conversions, which says nothing of DCS's own cost: **to measure in game** (time `veafCampaign.sitacTable()` on a campaign server).
