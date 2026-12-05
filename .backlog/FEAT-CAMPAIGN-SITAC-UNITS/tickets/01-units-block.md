# 01 — A `units` block in the `sitac` block

Status: ⬜ ready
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
