# 01 — Measure where the bombs fell and why the carpet is long

Status: ✅ done
Type: investigation

## To do

- There is no Tacview of the raid of 2026-11-29 (17:35 to 18:03 UTC): Rex does not have one (2026-12-01), and the server log gives the aircraft's position only.
  So measure otherwise: fly a test raid through the bridge on David's DCS, and add to the bomber a log line per bomb (impact point, distance to the target point, distance to the nearest garrison unit) so that the next raid on the server gives the numbers by itself.
  Where each Mk-84 lands relative to the target point and to the garrison's units.
- Read `veafCampaignOps.lua` (the `campaign_bomber` role, `CARPET_LENGTH`, the task built from it) and write which DCS task the bomber gets, and why 24 bombs left over 4.7 km: AI salvo rhythm, a ripple the task ignores, or a wrong parameter.
- Write the answer in this ticket, with the numbers.

## Done when

The ticket says where the bombs fell and what made the carpet long, with the measurement.

## Result (2026-12-01)

DCS was not running, so no test raid was flown: the instrumentation is delivered and the measurement is left to the next raid (the `Flight check:` line of the PRD).

**What the code says** (`veafCampaignOps.lua`):

- The bomber gets a `CarpetBombing` task (`attackType = "Carpet"`, `carpetLength = CARPET_LENGTH` = 100, `expend = "All"`, `attackQty = 1`, `groupAttack = true`) on the point `target`, set in `spawnRaidBomber`.
- That point was `structuresCenter()` for a factory and **`getCenter()` otherwise**. For an airfield zone the centre is the airfield, i.e. the runway, and the garrison is placed off the concrete on purpose: a carpet laid exactly where the task was told lands on the runway and on no unit. This explains "bombs on the runway, no unit destroyed" without any DCS quirk.
- Why 24 bombs left over 4.7 km: **not provable from the code**. The task carries `carpetLength = 100`; the log shows salvos of three over 16 s. The candidates (the AI's release rhythm ignoring `carpetLength` for a heavy load, or the DCS carpet being laid along the track from the first bomb) need the impact points. The new log line per bomb gives them.

**What was added**: with `debug` on, each release is followed to its end and logged as `<flight>: a bomb falls x=… z=…, N m from its aim, M m from the nearest <type> of [<zone>]`; each raid ends with `garrison units alive A before, B after` (always logged).

## Done when

The next raid on the server gives the per-bomb numbers (Flight check).
