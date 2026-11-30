# 03 — A delivery is a convoy that drives from its source zone, in waves

Status: ⬜ ready
Type: feature

## Read

Rex, 2026-11-29: "ça serait plus cool si ces unités apparaissaient sur un autre objectif et faisaient le trajet", and "il n'y a pas vraiment de granularité dans les défenses".
Today a delivery is a minuteur then a spawn in place (`dispatchDeliveries` / `arriveDeliveries` in `veafCampaignLogistics.lua`).
The campaign already drives convoys (assault convoys, retreat on time, `veafGroundAI`).

## To do

- First, read the convoy code (`veafCampaign.convoys`, the assault convoy spawn and retirement) and write in this ticket how a supply convoy reuses it: same spawn, same follow loop, same fate (destroyed, retired, arrived).
- A delivery becomes a convoy from its source zone to the zone to repair, along the network's route, carrying the units the delivery pays for. The payment stays at the order (as today).
- Arrival revives the units it carries (`VeafCampaignZone:reinforce(points)`), not before. A convoy destroyed on the way brings nothing: its points are lost (the log says so), which is the point of intercepting it.
- Waves: one convoy carries at most a cap of units (a setting, reco 6 vehicles); a bigger need makes several deliveries, up to `network.max_deliveries`. Air-defence groups come whole, in one convoy, as `reinforce` requires.
- Both sides: red's convoys are for the players to stop; blue's must not be an unflyable burden (blue's convoys follow the same rules; players' CTLD supplies keep reinforcing at once).
- The existing gates stay (`under_fire_seconds`, `enemyAtTheGates`): a convoy waits at its source, or turns back, rather than arrive under fire.
- Settings in `dynamic_settings.py` and the shipped `campaign.yaml` with their comments.
- Tests first for the pure parts (what a convoy carries, what a destroyed one costs); the driving itself is a flight check.
- Docs (FR and EN): the campaign page, the network section. CHANGELOG entry.

## Done when

A repair of a zone shows up as a convoy on the way, that players can stop, in several waves; with tests.

## Flight check

On the Campagne server: a convoy leaves the factory for a damaged zone, the zone is repaired when it arrives, and a destroyed convoy leaves the zone damaged.
