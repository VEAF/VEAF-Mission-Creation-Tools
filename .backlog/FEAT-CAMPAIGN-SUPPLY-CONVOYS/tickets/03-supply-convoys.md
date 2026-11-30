# 03 — A delivery is a convoy that drives from its source zone, in waves

Status: ✅ done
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

## How a supply convoy reuses the convoy engine (written before the code, 2026-11-30)

Read in `veafCampaign.lua` (`sendConvoy`, `refreshConvoy`, `checkConvoyGoal`, `retireConvoy`, `absorbConvoy`, `planConvoyTime`, `followConvoyProgress`, `reportConvoy`) and `veafSpawn.spawnConvoy`.

**Reused as is**
- The spawn: `veafSpawn.spawnConvoy` from the source zone's centre to a named point on the target zone's centre, with `armorTypes` as the exact list of vehicles carried (`size` nil, `armor` nil: no transport company and no extra air defence, so what drives is what the delivery pays for). It already registers the route, orders the first leg after the delay DCS needs, and puts the group under the convoy watch of `veafGroundAI` (looks ahead, splits, falls back under fire).
- The record in `veafCampaign.convoys` (`name`, `side`, `from`, `to`, `sent`, `alive`, `sentAt`, `timeout`) and the per-beat loop (`refreshConvoy` ends a record with nobody alive, `followConvoyProgress` logs where it stands, `reportConvoy` tells the other side and draws the line on its map, `checkConvoyGoal` retires a convoy that did not arrive in time or fell back). The saved state lists it with the others.
- `planConvoyTime`: expected time on the road, the timeout after it.

**What differs, carried by `record.kind = "supply"`**
- It is not an assault: it does not count in `convoysUnderway` or `convoyUnderway` (the assault cap and the one-assault-per-target rule), it is not absorbed as a garrison when its side takes a zone (`absorbConvoy`), and it is not an enemy convoy that "stands at the gates" of a zone (`enemyAtTheGates`): it is unarmed trucks.
- `checkConvoyGoal`: "its target is its side's already" is its normal state, so that rule is skipped, and a timeout or a fall-back records no failure (`recordFailure` bans assaults on a target).
- `retireConvoy`: no reserve to give units back to; what comes back to the side's stock is the share of the delivery's points the survivors stand for.
- No `setConvoyObjective` (it is not driving into a garrison), no `DISPERSE_ON_ATTACK` change.
- Its own messages (the side's own people hear it leaves, the enemy hears of it), since the assault's say "assault".

**Fate** — the delivery (`veafCampaignLogistics.deliveries`) keeps a pointer to the record, and `arriveDeliveries` reads the three fates:
- *Arrived* — a living vehicle within the target zone's radius plus a margin (assault convoys were measured halting 2.04 to 2.08 km from the centre of a 2 000 m zone): after the two gates that stay (`under_fire_seconds`, `enemyAtTheGates`) the zone gets back what the survivors stand for (`zone:reinforce(worth)`), the convoy leaves the world, the points not spent go back to the stock. A convoy that finds the gates closed waits at the door; its timeout retires it if the zone never opens.
- *Destroyed* — the record has ended with nobody alive: nothing arrives, the points are lost, the log says so (`the red supply convoy for [Aleppo] was destroyed on the way: 24 point(s) lost`).
- *Retired* (timeout, fall-back, zone lost meanwhile) — the convoy leaves the world, the survivors' share goes back to the stock.

**Carried** — the first damaged group's dead units, cheapest first, at most `network.convoy_units` (6) vehicles; an air-defence group is carried whole, in one convoy, since `reinforce` respawns it whole. Infantry rides: a truck for four of them (the transport types `veafCasMission` uses for convoys), and the delivery's points stand for the whole load, shared by the vehicles that arrive. A bigger need is several convoys one after the other (one delivery per zone at a time, `network.max_deliveries` per side).

**Falls back to the timed delivery** (the previous behaviour, `hop_seconds` of delay, a spawn in place) when the source is the zone itself (a factory repairing itself: nothing to drive), when `network.convoy_units` is 0, when the convoy cannot be spawned, and for a cut-off zone repaired under `network.isolated_seconds`.

## Done when

A repair of a zone shows up as a convoy on the way, that players can stop, in several waves; with tests.

## Flight check

On the Campagne server: a convoy leaves the factory for a damaged zone, the zone is repaired when it arrives, and a destroyed convoy leaves the zone damaged.

## Done (2026-11-30)

As written above, with these points settled in the code:
- `veafCampaign.convoyLoad`, `convoyVehicles`, `convoyWorth` (what a convoy carries, what drives, what arrives of what was paid) and `veafCampaign.sendSupplyConvoy` (the spawn, the `supply` record, the messages); `veafCampaignLogistics.dispatchDeliveries` decides when a delivery drives, `arriveDeliveries` follows it (`followConvoyDelivery`, `mustWait`, `bringBack` shared with the timed delivery).
- Setting `network.convoy_units` (6, `0` = the previous timed delivery), in the Lua defaults, `dynamic_settings.py` and the shipped `campaign.yaml`.
- Arrival is a living vehicle within the zone's radius plus 500 m (`ARRIVAL_MARGIN`); the 500 m is an estimate read from the assault halts of 2026-10-08 (2.04 to 2.08 km from a 2 000 m zone), to check in flight.
- What arrives is the share of the vehicles still there (`cost × alive / sent`, rounded down), the rest of the points is lost; a convoy retired on its timeout or turned back (zone lost) gives its share back to the stock.
- The convoy watch (`veafGroundAI`) applies to it like to any convoy: it can split, hold and fall back. A fall-back or a timeout retires it, with no failure recorded against the target.
- Not driven: infantry has no convoy of its own, it rides in trucks of the era's transport types (one per four); the trucks are what the DCS group holds, so the share arriving is counted in vehicles.
- A convoy lost on the way (destroyed or retired) is not ordered again at once: the zone waits `network.hop_seconds` for the next round (David, 2026-11-30), so players shooting convoys in a loop do not drain the stock.
- Docs: `PERSISTENT_CAMPAIGN` FR and EN, network section and the settings table.
- Not done: the demo mission step (`VEAF-Demo-Mission-v6`, CLAUDE.md §9.9) — the demo is not a persistent campaign, there is nothing there to show a repair convoy on.

Flight check, still to do on the Campagne server with the squad (does not block): a convoy leaves the factory for a damaged zone and drives on a road; the zone is repaired when it arrives and not before; a destroyed convoy leaves it damaged; the convoy that halts short of the radius still counts as arrived; the vehicles of the convoys (an air-defence group's, soldiers' trucks) are spawned by `spawnConvoy` as asked; `world.removeJunk` on a ground wreck (ticket 01).
