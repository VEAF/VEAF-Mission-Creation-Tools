# 02 — Write the factory measure into `known-limitations.yaml`

Status: ⬜ ready
Type: doc

## Read

`.backlog/FIX-CAMPAIGN-FACTORY-BUILDINGS/tickets/01-measure-the-buildings.md` holds the measured table (2026-12-04). Rules: CLAUDE.md §9 item 8 (`kind: dcs`, dated, the value and what it broke, not the conclusion).

## To do

- Add to `src/python/veaf-tools/veaf_libs/data/known-limitations.yaml` a `kind: dcs` entry, dated 2026-12-04: life per static type (Workshop A 1600, Tech combine 1000, Tech hangar A 500, Warehouse 400, Fuel tank 5, Tank 5), `trigger.action.explosion` removes 2.5 x `power` of life at the point of impact, and the damage is local to the model (nothing at 10, 20 or 80 m from a Workshop A's origin), and a GBU-31(V)3/B destroyed all four buildings tried.
  Say what it broke: a report of a building "that 4 x 2000 lb did not destroy" (2026-12-03) that was most likely a miss.
- Regenerate: `poetry run python -m veaf_libs.known_limitations`; commit the regenerated `docs/agents/dcs-runtime-traps.md`.

## Done when

The entry is in the YAML and the traps page is regenerated; the existing known-limitations test passes.

## Flight check

None.
