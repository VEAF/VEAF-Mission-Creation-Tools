# 01 — Find where a site's position is chosen, and measure what DCS tolerates

Status: 🧑 waiting-human (step 1 done; steps 2 and 3 need a DCS session)

1. Read the code that places a SAM site and an artillery site in the campaign (shop purchase, garrison, defence tables, reinforcement): list every place that picks a position, and say which of them can land on a slope.
2. Reproduce the case: the IRIS-T SLM on waypoint 9 of the Oronte campaign (Rex's report). Read the terrain height around it and say whether the slope explains the failure to deploy.
3. Measure in game, per type (IRIS-T SLM, one long-range SAM, one medium-range SAM, one artillery piece): the steepest slope at which the site deploys. Write the values with the date to `veaf_libs/data/known-limitations.yaml` (`kind: dcs`), then regenerate `docs/agents/dcs-runtime-traps.md`.

Test: a measurement, not a unit test. The ticket ends with a table: type, slope tried, deployed or not.

Done when: the placement points are listed, the cause of the waypoint 9 case is stated with its measurement, and the tolerance of each type is written down.

## Findings, 2026-12-07 (steps 1 done, steps 2 and 3 waiting for a DCS session)

Status of the in-game measurements: **not measured.** No DCS runs on DAVID-BUREAU (no `DCS.exe` process, `dcs-serve` ports 8080 and 12080 closed), and the campaign server (`foothold2`, mission `Campagne_Oronte`, paused, no player) has only read-only log access from here. The probe in [`01-slope-probe.lua`](01-slope-probe.lua) (syntax checked with DCS's `luae.exe`, never run) does steps 2 and 3 in one DCS session on the Syria map; it needs David's local DCS, or the coordinates of waypoint 9.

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

What the DCS log of the campaign server says (`dcs.log`, read 2026-12-07 through the bot's read-only log tool): IRIS-T SLM batteries stand in Aleppo, Abu al-Duhur and Jisr al-Shughur. **At least one launcher of Abu al-Duhur ("upgrade 1 iristslm #5") fired and killed an L-39ZA on 2026-12-06 22:16 UTC**, so an IRIS-T deploys in that mission on at least one spot. The Jisr al-Shughur battery reports `CHAP_IRISTSLM_LN x4` and no `STR` or `CP` line, unlike the other two: either its radar and command post are dead, or they never spawned. The log carries no coordinates, and no line ties any of them to "waypoint 9": **which zone or position Rex means is not known** (to ask Rex), so the slope there is not measured and the slope hypothesis is **neither proved nor refuted**.

### Table (step 3)

| Type | Slope tried | Deployed |
|---|---|---|
| IRIS-T SLM | not measured | — |
| long-range SAM | not measured | — |
| medium-range SAM | not measured | — |
| artillery piece | not measured | — |

`known-limitations.yaml` is left unchanged: nothing measured, nothing estimated.

### To finish (needs a DCS session, David's)

1. Rex's position for waypoint 9 (zone name or coordinates) → `slopeProbe.at(x, z)`.
2. On the Syria map, `slopeProbe.find` then `slopeProbe.spawnIris` at 0, 3, 6, 9, 12, 15 and 20 degrees; look at whether the launchers raise their missiles and the radar turns. Same with one long-range SAM, one medium-range SAM and one artillery piece (spawn with `-sa10`-style VEAF aliases, then read their footprint slope with `slopeProbe.slope`).
3. Fill the table, write the four values with the date in `known-limitations.yaml`, regenerate the traps page.
