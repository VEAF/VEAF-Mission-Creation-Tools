# 02 — An enemy aircraft our radars see is `detected`

Status: ✅ done — in [#1476](https://github.com/VEAF/VEAF-Mission-Creation-Tools/pull/1476); checked in DCS on 2026-12-12 (`../in-game-check.py`: A, B, C, D PASS; 0.2 ms CPU per pass with 61 radar groups). A Patriot search radar reported nothing: known limitation `patriot-search-radar-reports-no-fighter`, and the lone SAM case was dropped (David, 2026-12-12)

## What

1. At each pass, ask every group of the players' side holding a working radar for `Controller:getDetectedTargets(Controller.Detection.RADAR, Controller.Detection.DLINK)`, each group once, and mark `detected = true` the enemy aircraft found there (David, 2026-12-12, option a: any radar, not only AWACS and EWR).
2. Which units count: any AI unit whose type carries a radar, read from DCS (`Unit:hasSensors(Unit.SensorType.RADAR)`, the attributes `AWACS`, `EWR`, `SAM SR`, `SAM TR` when DCS cannot say), never from a hand list of types. Aircraft count in the air only; a human pilot's radar never.
3. Measure first, in DCS: what the call returns (objects, `visible`, `type`, `distance` flags), and its CPU cost with many sensors (a campaign may have ~100 radar groups) and a dozen targets. Keep the call off the per-second path if it costs: a detection refreshed every 10 s is enough for a map.
4. A detection does not stick: an aircraft no radar sees any more goes back to `detected = false` at the next pass.

## Done when

- Lua tests with mocked controllers: seen by an AWACS, by an EWR, by a SAM radar alone, by a warship, by an AI fighter, by none; the radar dead; a unit with no radar and a human fighter do not count; radar and datalink asked.
- Checked in DCS: with the AWACS up, a red CAP in its range shows in the advanced view; out of its range, or with the AWACS dead, it does not; an EWR alone sees it. Time limit: 5 minutes of game time per case.
- The measured cost is written in the PR.
