# 01 — Log every bomb and missile impact with the nearest target and the distance

Status: ✅ done
Type: feature

## Read

The PRD of the lot. Code: `veafCampaignOps.trackBomb`, `onFlightEvent`, `describeImpact` in `src/scripts/veaf/veafCampaignOps.lua`; structures through `veafCampaign.structureIndex` and `VeafCampaignZone:structuresStanding`; the event subscription at the end of the file (`S_EVENT_SHOT`, `S_EVENT_KILL`, …).

## To do (tests first, Lua: `poetry run test-lua`)

- On `S_EVENT_SHOT` of **any** shooter (player or AI, campaign flight or not), when the weapon is a bomb or a missile (`weapon:getDesc().category`, not a SHELL or a ROCKET): follow it to its end as `trackBomb` does. Keep the existing campaign-bomber line unchanged.
- At the end point, search the nearest target and log one line, for example: `GBU-31(V)3/B fired by <unit> (<player or AI>) ends 12 m from <target> in [<zone>]`.
  Candidates: standing campaign structures (with their type), live garrison and convoy units of the zones. Search by distance in the plane. Beyond a radius (say 300 m), write `ends N m from [<nearest zone>]` with no target.
- A weapon that dies at a place that cannot be read (no last point): one line saying so, never an error.
- The same gate and logger as the existing `FLIGHT` lines.
- Docs: say it in `doc/mission-maker/PERSISTENT_CAMPAIGN.md` and `.en.md` where the debug log lines are described, if they are.
- CHANGELOG entry under `[Unreleased]`, appended at the end.

## Done when

A player's GBU-31 dropped on a campaign factory produces a log line with the nearest building and its distance; the line exists for AI bombers as before; with tests.

## Flight check (with players, does not block)

On a campaign server with debug on: drop one bomb on a structure and one 100 m away; the two lines read ~0-10 m and ~100 m.
