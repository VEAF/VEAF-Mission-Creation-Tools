# 05 — A `supply` block: stocks, routes, deliveries and their phase

Status: ⬜ ready
Type: feature
Repository: VMCT (this one). Written **after** FEAT-CAMPAIGN-SUPPLY-STAGING, whose delivery phases it reports.

## Read

The PRD of the lot, decision 5. Code: `veafCampaignLogistics` (`stock`, `productionPerHour`, `supplyDelays`, `deliveries`, `deliveriesUnderway`, `networkText`), the helicopter records of `veafCampaignOps` (`helicoptersOut`), `veafCampaign.sitacTable` (`sides[side].resources`, `credits`). FEAT-CAMPAIGN-SUPPLY-STAGING adds the phases a delivery goes through: waiting for calm, waiting for the departure delay, staged convoy standing in view, on the road, in the air.

## To do (tests first, Lua: `poetry run test-lua`)

- A `supply` key in the `sitac` block, **per side**: `{ stock, per_hour, factories = [ { zone, standing, total } ], routes = [ { zone, source, kind, delay } ], deliveries = [ { zone, source, how, phase, eta, points } ] }`.
  - `routes` is what `supplyDelays` gives for each zone of the side, with the source, its kind (factory or depot) and the delay in seconds; a zone no source reaches is listed as cut off.
  - `deliveries` lists what is on its way for that side: network deliveries (convoy, staged convoy) and supply helicopters, with the phase and the time left when it can be told.
- The `sides[side].resources` key stays as it is for the other readers; the bot decides what leaves (ticket 02): the **blue** stock at the visitor level, the blue `supply` at the advanced level, both sides at the game master's.
- The block is rebuilt at each save, like the others; measure the size added and keep it small.
- Docs: where the `sitac` block is described, FR + EN; CHANGELOG.

## Done when

A state written by a running campaign carries `supply` for both sides with stocks, routes and the deliveries under way with their phase; with tests.

## Flight check (with players, does not block)

After a save during a delivery: the delivery appears in `supply` with its phase, and its phase changes at the next save.
