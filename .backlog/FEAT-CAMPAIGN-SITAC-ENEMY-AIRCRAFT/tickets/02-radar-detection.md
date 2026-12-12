# 02 — An enemy aircraft our radars see is `detected`

Status: 🧑 waiting-human — implemented in [#1476](https://github.com/VEAF/VEAF-Mission-Creation-Tools/pull/1476); the in-game check (`../in-game-check.lua`) and the cost measurement wait for DCS to run

## What

1. At each pass, ask every alive AWACS and EWR of the players' side for `Controller:getDetectedTargets(Controller.Detection.RADAR)`, and mark `detected = true` the enemy aircraft found there.
2. Which units count: AWACS by attribute (`AWACS`), EWR by attribute (`EWR`). Read the attributes from DCS, not from a hand list of types.
3. Measure first, in DCS: what the call returns (objects, `visible`, `type`, `distance` flags), and its CPU cost with a few radars and a dozen targets. Keep the call off the per-second path if it costs: a detection refreshed every 10 s is enough for a map.
4. A detection does not stick: an aircraft no radar sees any more goes back to `detected = false` at the next pass.

## Done when

- Lua tests with mocked controllers: seen by an AWACS, seen by an EWR, seen by none, the radar dead.
- Checked in DCS: with the AWACS up, a red CAP in its range shows in the advanced view; out of its range, or with the AWACS dead, it does not. Time limit: 5 minutes of game time per case.
- The measured cost is written in the PR.
