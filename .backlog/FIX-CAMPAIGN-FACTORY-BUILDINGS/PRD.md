# FIX-CAMPAIGN-FACTORY-BUILDINGS — measure how much each factory building takes, then choose the types

Status: ✅ done (2026-12-04) — measured: a 2000 lb GBU-31(V)3/B destroys every candidate; the default types stay, ticket 02 won't fix

Origin: the Campagne evening of 2026-12-03. David dropped 4 x 2000 lb on the Al-Safira factory.
The `dcs.log` shows one building lost at 20:53:34 UTC (`factory [Al-Safira]: a building destroyed, 2 of 3 standing`), then a second at 21:38:18 UTC (`1 of 3 standing`), 45 minutes later.
David reports, not measured, that his last bombs fell right on the big building with the chimneys (the `Tech combine`, shape `kombinat`, by its name and shape — not proven) and did not destroy it, and that he then destroyed it with a `-shell, multiplier 10, radius 50` marker.
The log gives neither the type of the building lost nor the marker's parameters.

## Why it matters

A factory is a set of 3 static buildings drawn from `dynamic.factory.types` (`Workshop A`, `Tech combine`, `Tech hangar A`) and keeps working while any of them stands.
A building that bombs do not destroy makes the factory a target no player can finish: the lever "destroy the factory" is lost (FEAT-CAMPAIGN-SUPPLY-CONVOYS, ticket 02).
The same holds for a depot (`network.depot_types`: `Warehouse`, `Fuel tank`, `Tank`).

## What is known

- Our spawn code (`veafDcsSpawner.addStatic`, `coalition.addStaticObject`) sets no invulnerability flag and treats the three types alike.
- `db.Units.lua` of DCS gives the same fields to all three (`Rate = 100`, category `Fortification`): no hit-point figure there.
- The `Tech combine` is destructible (David destroyed it).
- Not known: how much each type takes, what a 2000 lb bomb does to each, and so which types are fit for a factory or a depot.

## Decided (David, 2026-12-03)

Do not change the default types on an impression: measure first, on every building we envisaged for factories and depots, then choose.
A first attempt to drop `Tech combine` was done by a child session and **stopped before any push**: its work is kept in the local branch `fix/factory-drop-tech-combine` (one WIP commit, worktree `eager-faraday-b77b54`).
Ticket 02 reuses it after the measure; its `known-limitations.yaml` entry states David's report as a measurement and must be rewritten.

| Ticket | What |
|---|---|
| [01](tickets/01-measure-the-buildings.md) | Measure what each building takes before it dies (✅ 2026-12-04) |
| [02](tickets/02-choose-the-types.md) | Choose the factory and depot types from the measure, and change the defaults (🚫 no type to drop) |
