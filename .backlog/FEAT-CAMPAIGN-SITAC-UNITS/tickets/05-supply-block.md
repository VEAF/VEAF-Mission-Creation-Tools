# 05 — A `supply` block: stocks, routes, deliveries and their phase

Status: ✅ done (VMCT #1410, merged)
Type: feature
Repository: VMCT (this one). Written **after** FEAT-CAMPAIGN-SUPPLY-STAGING, whose delivery phases it reports.

## Read

The PRD of the lot, decision 5. Code: `veafCampaignLogistics` (`stock`, `productionPerHour`, `supplyDelays`, `deliveries`, `deliveriesUnderway`, `networkText`), the helicopter records of `veafCampaignOps` (`helicoptersOut`), `veafCampaign.sitacTable` (`sides[side].resources`, `credits`). FEAT-CAMPAIGN-SUPPLY-STAGING adds the phases a delivery goes through: waiting for calm, waiting for the departure delay, staged convoy standing in view, on the road, in the air.

## To do (tests first, Lua: `poetry run test-lua`)

- A `supply` key in the `sitac` block, **per side**: `{ stock, per_hour, factories = [ { zone, standing, total } ], routes = [ { zone, source, kind, delay } ], deliveries = [ { zone, source, how, phase, eta, cost, route } ] }`.
  - `delay` and `eta` are **seconds**. `cost` is the **resource points** the delivery was paid (what the logistics code calls `delivery.cost`); it was called `points` in the first draft, which the site read as a path (found by the review of website-2026 #237, 2026-12-06).
  - `route` is the **path** of the delivery, as `[lat, lon]` pairs, so the map can draw each supply on its way (David, 2026-12-05 and 2026-12-06: the supply routes are shown by level, blue for the advanced pilot, both sides for the game master). A road convoy: the same axis as its entry in `units` (ticket 01). A supply helicopter: the line from where it took off to the zone it supplies. A staged convoy: the single point where it stands. A delivery waiting for calm or for its departure delay: the path it will take, from the source to the zone, as `supplyDelays` knows it.
  - `routes` is what `supplyDelays` gives for each zone of the side, with the source, its kind (factory or depot) and the delay in seconds; a zone no source reaches is listed as cut off.
  - `deliveries` lists what is on its way for that side: network deliveries (convoy, staged convoy) and supply helicopters, with the phase and the time left when it can be told.
- The `sides[side].resources` key stays as it is for the other readers; the bot decides what leaves (ticket 02): the **blue** stock at the visitor level, the blue `supply` at the advanced level, both sides at the game master's.
- The block is rebuilt at each save, like the others; measure the size added and keep it small.
- Docs: where the `sitac` block is described, FR + EN; CHANGELOG.

## Done when

A state written by a running campaign carries `supply` for both sides with stocks, routes and the deliveries under way with their phase; with tests.

## Flight check (with players, does not block)

After a save during a delivery: the delivery appears in `supply` with its phase, and its phase changes at the next save.

## Delivered (2026-12-06)

Code: `veafCampaignLogistics.sitacSupply(side)` (with `deliveryPhase`), called by `veafCampaign.sitacSupply()` into `sitacTable`; `veafCampaign.convoyAxis(record)` is now the one place the F10 axis becomes `[lat, lon]` pairs, shared by `units` and `supply`, so a convoy's `route` is the same in both. A staged convoy's record now keeps `spot`, where it stands.

Shape decisions the ticket left open:

- A zone no source reaches is a route `{ zone, cut_off = true }`, with no `source`, `kind` or `delay`.
- `how` takes four values: `convoy` (a road convoy exists), `staged` (a staged convoy stands), `helicopter`, and `timer` (David, 2026-12-06: nothing physical exists, only the delay, so the map can say it is not a convoy: a zone repaired with no convoy, or a zone that supplies itself before its staged convoy appears). Phases: `waiting_calm`, `waiting_delay`, `staged`, `on_road`; `in_the_air` and `landed` for a helicopter.
- A supply helicopter (only `resupply` records; a `capture` helicopter takes a zone and supplies nothing, so it is not listed) carries `cost`, `eta` and `route`. Its record (`sendHelicopter`) now keeps `cost` (the unit price paid, as `paidSortie` pays it), `start` (where it was put in the world), `landing` (the spot it was sent to) and `speed` (the m/s its timeout assumes); how it is paid and flown is unchanged. `eta` is the distance from the helicopter to its landing spot over `speed` (0 once landed, absent only when the helicopter cannot be read); `route` runs from the exact take-off point to the landing spot.
- A staged convoy whose staging is over but whose zone cannot be supplied reads `waiting_calm` (no `eta`), its convoy still standing; a road convoy that has arrived reads `on_road` with `eta` 0, or `waiting_calm` when the zone cannot be supplied.
- A road convoy's `eta` is the straight line from its lead vehicle to the zone at `assault_speed`: an under-estimate. `waiting_calm` has an `eta` only when the hold is a recent loss; for an enemy near or on the ground it has none.
- A delivery not started runs from its source to its zone as two points, not through the hops in between (`supplyDelays` keeps the source, not the path).

### Size measure

No Campagne-server state file is available here; measured with `veafCampaign.serialize` on a mock of five zones (one factory), with the short coordinates of the mock: **a factory 50 bytes, a route 77, a delivery with a two-point route 133, a helicopter 113 before it carried `cost` and `eta`, about 130 after (about 200 with real coordinates)**; the whole block, two sides, one convoy and one helicopter: **785 bytes**. Real coordinates run to 17 digits: add about 60 bytes per delivery (four coordinates). A campaign of 15 zones a side, 3 factories, `max_deliveries` (3) convoys and `max_helicopters` (2) in the air: **about 15 x 80 + 3 x 50 + 5 x 200 = 2.4 KB per side, under 5 KB for the block**, against the 14.5 KB `sitac` block and the 842 KB state. To confirm on a real state: read the `supply` size of a file written by the Campagne server.
