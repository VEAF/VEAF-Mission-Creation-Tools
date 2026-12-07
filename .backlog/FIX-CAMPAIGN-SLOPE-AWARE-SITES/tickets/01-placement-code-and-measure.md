# 01 — Find where a site's position is chosen, and measure what DCS tolerates

Status: 🚫 won't fix (steps 1 and 2 done; step 3, the tolerance per type, was never measured and is no longer needed — see the PRD)

1. Read the code that places a SAM site and an artillery site in the campaign (shop purchase, garrison, defence tables, reinforcement): list every place that picks a position, and say which of them can land on a slope.
2. Reproduce the case: the IRIS-T SLM on waypoint 9 of the Oronte campaign (Rex's report). Read the terrain height around it and say whether the slope explains the failure to deploy.
3. Measure in game, per type (IRIS-T SLM, one long-range SAM, one medium-range SAM, one artillery piece): the steepest slope at which the site deploys. Write the values with the date to `veaf_libs/data/known-limitations.yaml` (`kind: dcs`), then regenerate `docs/agents/dcs-runtime-traps.md`.

Test: a measurement, not a unit test. The ticket ends with a table: type, slope tried, deployed or not.

Done when: the placement points are listed, the cause of the waypoint 9 case is stated with its measurement, and the tolerance of each type is written down.

## Findings, 2026-12-07 (steps 1 done, steps 2 and 3 waiting for a DCS session)

Status of the in-game measurements: **not measured** (the waypoint 9 cause, below, was found without them). No DCS runs on DAVID-BUREAU (no `DCS.exe` process, `dcs-serve` ports 8080 and 12080 closed), and the campaign server (`foothold2`, mission `Campagne_Oronte`, paused, no player) has only read-only log access from here. The probe of PR #1426 (`01-slope-probe.lua`, syntax checked with DCS's `luae.exe`, never run, not merged) does steps 2 and 3 in one DCS session on the Syria map; it needs David's local DCS, or the coordinates of waypoint 9.

### Where a position is chosen (step 1)

Nothing in the list below looks at the terrain height, only at the surface type, the concrete and the scenery.

| # | Place | What picks the spot | Slope-blind? | Site it can concern |
|---|---|---|---|---|
| 1 | `veafCampaign.placeGarrisonGroup`, `veafCampaign.lua:608` | `veaf.findPointInZone(center, radius, false)` (`veaf.lua:1780`): a random point of the circle on `veaf.DRIVABLE_TERRAIN`, then `veafCasMission.placeGroup` (`veafCasMission.lua:1127`) → `veafUnits.placeGroup` (`veafUnits.lua:708`) → `settleGroup` (`veafUnits.lua:594`: scenery only). Retried up to 10 times, only for concrete and buildings (`:621`). | yes | everything below goes through it |
| 2 | `composeGarrison`, `:858` — air defence group (`:884`) and armour platoon (`:876`) | #1 | yes | short-range SAM (the platoon also carries air defence vehicles); no artillery type is drawn by `generateArmorPlatoon` |
| 3 | `drawGarrison` batteries, `:965` — `long_range_sam`, `medium_range_sam` | #1 | yes | long and medium-range SAM |
| 4 | `VeafCampaignZone:addUpgrade`, `:1159`, called by the shop at `veafCampaignEconomy.lua:1266` | #1 | yes | **IRIS-T SLM** (`iristslm`), Hawk, NASAMS, Patriot, Avenger, Rapier, Gepard, armour |
| 5 | `drawGarrison` with `garrison_list`, `:949`, and `composeHelicopterGarrison`, `:905` | #1 | yes | whatever the list declares (an explicit list may hold artillery); the helicopter garrison is infantry |
| 6 | `VeafCampaignZone:spawnGroup`, `:1193` (waking a zone, a delivery, a respawn) | none: it spawns the **recorded** position; only a unit on concrete is moved, by `nearestOffConcrete` (`:589`, `LAND`/`ROAD` only) | yes | it carries #1's choice forward, and a site moved off the concrete lands on ground nobody measured either |
| 7 | reinforcement convoys (`veafCampaignLogistics.lua`) | the units rejoin the group at its recorded positions (comment at `veafCampaign.lua:1242`) | inherits #6 | — |
| 8 | `spawnStagedConvoy`, `veafCampaignLogistics.lua:708`: `veaf.findSpawnPoint(center, 250, 15)` | scenery clearance only (`veaf.lua:1335`), not slope | yes, but trucks, not a site | none |
| 9 | `drawStructures`, `veafCampaign.lua:1850`; flights, `veafCampaignOps.lua:640` ("flat spot" in the comment means clear of scenery) | surface type, concrete, scenery | yes | none (factory buildings, helicopter landing) |

`veaf.findSpawnPoint` and `Disposition.getSimpleZones` (`known-limitations.yaml`: `disposition-getsimplezones-is-a-lottery`) are scenery tools: neither is documented to consider slope. Not measured.

Artillery: the campaign places no artillery site of its own. A price for it exists (`veafCampaign.lua:227`), but no generator or shop upgrade draws an artillery piece; it can only come from an explicit `garrison_list` (#5) or a player's VEAF spawn (outside the campaign's code).

### The waypoint 9 case (step 2)

Waypoint 9 is the zone **Jisr al-Shughur** (`veaf-config.lua` of `Campagne_Oronte.miz` on the server: lat 35.814, lon 36.318, radius 2000, `waypoint = 9`). Read on 2026-12-07 from the server's `persistent.state` (saved 2026-12-06 23:37 local) and `dcs.log`:

| Group (upgrade) | Units in the saved record |
|---|---|
| Aleppo upgrade 2 iristslm | STR x1, CP x1, LN x4, M1083 x2 |
| Abu al-Duhur upgrade 1 iristslm | STR x1, CP x1, LN x4, M1083 x2 |
| **Jisr al-Shughur upgrade 1 iristslm** | **LN x4, M1083 x2: no radar (STR), no command post (CP)** |

- The `iristslm` group is 7 units (STR, CP, 4 LN, 1 to 2 M1083). Jisr's record holds 6: **the radar and the command post are not there**, neither alive nor dead. `recordPlaced` (`veafCampaign.lua:762`) drops, without a log line, every unit whose spot is on concrete, near a building (15 m) or fails `checkPositionForUnit`; that is the only place a placed unit can vanish from the record. The two units that went are the ones at the middle of the block (cells 41 and 34 of the 7 x 11 disposition), in a town.
- Every spawn of that group since 2026-12-05 15:14 UTC logs `Skynet: you have added an SAM site that Skynet IADS can not handle: Jisr al-Shughur upgrade 1 iristslm`. Aleppo and Abu al-Duhur never log it, and a launcher of Abu al-Duhur killed an L-39ZA on 2026-12-06 22:16 UTC.
- The four launchers stand at x 87780 to 88040, z 41550 to 41779 (lat 35.824, lon 36.330, about 1 km north of the zone's centre).
- Terrain there, from a public DEM (SRTM, about 90 m, **not DCS's own height data**, so indicative): 127 to 182 m within 250 m of the group, neighbouring 50 m steps up to 20 to 35 degrees (median 2.3, 90th percentile 18.8). Hilly ground at the edge of the Orontes valley: a slope is plausible there, **but not measured in DCS**.

**Verdict.** The failure of waypoint 9 has a **proven cause that is not the slope**: the site was recorded without its radar and its command post, so an IRIS-T battery with four launchers and no radar cannot engage, and Skynet refuses it. Why those two units were dropped (building within 15 m, concrete, or the water check) is not logged and not measured. Whether the slope also keeps the launchers from deploying stays unknown until measured in DCS. The slope fix of ticket 02 would not have fixed this site by itself: **the drop in `recordPlaced` has to be logged (unit, reason) and a group that loses its radar or command post has to be placed again whole**. That belongs to ticket 02's scope or to a ticket of its own (to decide).

Do we already hold the terrain data? No: `veaf_libs/data/clear-ground/` holds only `Caucasus` and `GermanyCW`, as scenery clearance radii around the airfields (no height); `dcs-maps.yaml`, `theatre-bounds.yaml` and `airdromes.yaml` hold no height grid either. Height is read at runtime through `land.getHeight`.

### Table (step 3)

| Type | Slope tried | Deployed |
|---|---|---|
| IRIS-T SLM | not measured | — |
| long-range SAM | not measured | — |
| medium-range SAM | not measured | — |
| artillery piece | not measured | — |

`known-limitations.yaml` is left unchanged: nothing measured, nothing estimated.

### To finish (needs a DCS session, David's)

1. `slopeProbe.at(88000, 41650)` (probe not merged) on Syria (the Jisr al-Shughur IRIS-T site above) to read DCS's own slope there.
2. On the Syria map, `slopeProbe.find` then `slopeProbe.spawnIris` at 0, 3, 6, 9, 12, 15 and 20 degrees; look at whether the launchers raise their missiles and the radar turns. Same with one long-range SAM, one medium-range SAM and one artillery piece (spawn with `-sa10`-style VEAF aliases, then read their footprint slope with `slopeProbe.slope`).
3. Fill the table, write the four values with the date in `known-limitations.yaml`, regenerate the traps page.
