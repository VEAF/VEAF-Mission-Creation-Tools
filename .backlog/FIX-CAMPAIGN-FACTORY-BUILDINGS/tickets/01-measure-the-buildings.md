# 01 — Measure what each building takes before it dies

Status: 🧑 waiting-human
Type: investigation

## Read

See the PRD: one building of the Al-Safira factory survived 4 x 2000 lb according to David's report.
Nothing in our code or in DCS's Lua data tells how much a static takes.
The measure needs a running DCS with a mission loaded, so it is David's DCS through the bridge (`POST /api/exec`, see the memory note on the dcs-bridge); it cannot run from a session without it.

## To do

- A test mission (or the bridge on any loaded mission) in which every candidate is spawned alone, far from the others, with the same call the campaign uses (`coalition.addStaticObject`, same `shape_name` as `veafDcsSpawner.SHAPE_NAMES`):
  - factory types: `Workshop A`, `Tech combine`, `Tech hangar A`;
  - depot types: `Warehouse`, `Fuel tank`, `Tank`;
  - any other `Fortification` static that could stand in for one (read `dcsUnits.yaml`; list the ones you try and why).
- For each type, read its life before any damage if the API gives it (`getLife()` on the static; if the call does not exist, say so and rely on the next step).
- Then raise the damage until it dies: `trigger.action.explosion(position, power)` with `power` doubling from a small value, one fresh building per step, until the building is dead or a ceiling is reached. Write the `power` that kills each type, and the life left after each step when it can be read.
  The unit of `power` is the one DCS documents for `trigger.action.explosion`; write it down, and do not equate it to a bomb's weight unless a test says so.
- Calibrate against a real weapon: one real 2000 lb (Mk-84 or GBU-31) dropped on each type, by an AI bomber or a player, to see which types survive it. Say whether the explosion sweep above predicts it.
- Check the `-shell` marker too (David's case: `multiplier 10, radius 50`): which `power` it is equivalent to, if the code that handles the marker says (find it first), and whether it kills each type.
- Write the table in this ticket: type, life if readable, smallest `power` that kills it, survives a real 2000 lb (yes/no/not tried), the date and the DCS version. Keep what is reported and what is measured apart.
- Add the result to `known-limitations.yaml` (`kind: dcs`, dated), then regenerate `docs/agents/dcs-runtime-traps.md` (`poetry run python -m veaf_libs.known_limitations`).

## Done when

The ticket holds a measured table for every candidate building, and says which ones a 2000 lb bomb destroys.

## Flight check

None: the measure is the test.
