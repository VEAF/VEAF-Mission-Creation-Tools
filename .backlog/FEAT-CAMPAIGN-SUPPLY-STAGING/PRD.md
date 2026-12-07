# FEAT-CAMPAIGN-SUPPLY-STAGING — nothing reappears in a zone unseen, and a damaged factory repairs slowly

Status: ✅ done (closed 2026-12-07 on David's word, see DONE.md)

Origin: David, 2026-12-05, flying the Campagne server ("Bouclier de l'Oronte").
The Al-Safira garrison (a factory zone) was brought back 5 to 10 minutes after its factory was bombed and a red supply helicopter shot down.
Nothing in the sky or on the road had warned the pilots: the units, a SA-8 among them, popped in place under the aircraft that were strafing it.

The investigation of that evening (log of the Campagne server, state file, code) found:

- The zone's factory still had one building of three standing (`Tech hangar A`; the two others, `Workshop A` and `Tech combine`, were destroyed on 2026-12-03). A factory works while **any** building stands.
- A factory zone is its own supply source with a delay of **0 s** (`veafCampaignLogistics.supplyDelays`, `shortestDelays`). With no other zone to drive from, `dispatchDeliveries` makes no convoy (`drives` is false when `route.source == zone.name`): the delivery is a **timer, then a spawn in place**. That is the invisible case. The log shows it: `red supply for [Al-Safira] from [Al-Safira]: 99 points, there in 0 s`, then `6 of 6 dead unit(s) back` 10 s later, paid from red's stock (111 to 248 points).
- The only brake is `network.under_fire_seconds` (600 s after the zone's last loss), which **overlaps** the delivery delay (the later of the two wins): any delay below 10 min is invisible on a zone that has just been attacked.
- The helicopter and crate/troop circuits (`veafCampaign.deliver`, `veafCampaignOps` helicopter landing) check **nothing**: no "under fire", no enemy convoy, no enemy on the ground. They can also rebuild a factory building (`reinforceFromStock(...) or zone:repairStructure()`) as soon as the garrison is whole.
- Production already scales with the buildings standing (`factory.per_hour` × standing / total), but with a stock of 100+ points the side pays 99 points at once: production is never the limit on an evening.

## Decisions (David, 2026-12-05)

1. **Model B**: the supply delay starts when the zone has been quiet for `network.under_fire_seconds`, not in parallel with it (delays add up).
2. `network.under_fire_seconds` goes from **600 s to 300 s**.
3. **A factory's delay grows linearly with its buildings destroyed**: a fixed floor plus a slope per missing building. Not the inverse of the capacity (too steep: 0 → 5 → 20 min was refused).
   Slope: **5 min per destroyed building** (assumed, David did not restate it; confirm at the first flight).
   The floor of 2 min is only for a zone that supplies itself, and it is the **time the staged convoy stands in view** (decision 5).
   The slope also delays the departure of road convoys from a damaged factory to its neighbours.
   Result after the last loss, for a factory that supplies itself: 7 min (3 of 3), 12 min (2 of 3), 17 min (1 of 3).
4. **Nothing reappears by a timer in a zone.** Only a vehicle or a helicopter that arrives, as a player can see and shoot.
5. **Staged convoy** (David's design, replaces the timer): a zone that supplies itself gets, once calm and the delay elapsed, a **static convoy of trucks next to its buildings** and a message to the players' side, "supply of [zone] in 2 minutes, convoy spotted". After `network.staging_seconds` (default 120, a campaign setting) the convoy is removed and the zone reinforced, in proportion to the vehicles that survive (`convoyWorth`). All dead: the delivery is lost, as a destroyed road convoy is. Players can kill it.
   - **No F10 marker**: the point is to look for it.
   - **The convoy must be hot**: visible to a targeting pod in infrared (engines running), not a cold parked vehicle. How to get that from a stationary group in DCS is to be found, and is unproven (see ticket 01).
6. **A destroyed factory building stays destroyed at least 30 minutes**, even when a helicopter supplies the zone. Helicopters may still rebuild a building, after that delay. A zone taken before the end is not rebuilt.
7. **One rule decides whether a zone can be supplied**, for all four circuits (network, helicopter, crates, troops): refused when the zone lost a unit **or a building** less than `under_fire_seconds` ago, when an enemy convoy is within `network.threat_radius`, or when an enemy **ground** unit is in the zone. Aircraft overhead do not count: one A-10 in orbit must not freeze supplies by itself.
8. **Wrecks**: `world.removeJunk` replaces the 12 m spiral that moves a revived unit aside of its wreck. David confirmed the technique works (Open Training tools: `veafCombatZone`, `enableJunkCleanup`, junk cleanup since #271); no test mission is needed.
9. **A helicopter is sent to rebuild a factory building even when the garrison is whole** (David, 2026-12-06): once a building's 30 minutes have elapsed, its zone becomes a helicopter target (AI, purchase and tasks alike) although nothing else is damaged. Today a zone whose only damage is a building is never a target.

## Open (does not block the lot)

- Whether the AI's neutral-zone **capture** helicopter lands on a neutral zone where an enemy stands: to read in ticket 04, fix only if small, else note it in `known-limitations.yaml`.
- The 5 min slope is a first value, to tune on the server.

## Scope

| # | Ticket |
|---|---|
| 01 | [Staged convoy replaces the timer for a zone that supplies itself](tickets/01-staged-convoy.md) |
| 02 | [Quiet period first, then the delay; under-fire hold 300 s; a damaged factory's slope](tickets/02-delays.md) |
| 03 | [A destroyed factory building takes at least 30 minutes to be rebuilt](tickets/03-rebuild-delay.md) |
| 04 | [One rule decides whether a zone can be supplied](tickets/04-can-be-supplied.md) |
| 05 | [Clear the wreck with `world.removeJunk` before a unit is brought back](tickets/05-remove-junk.md) |
| 06 | [A helicopter is sent to rebuild a factory building even when the garrison is whole](tickets/06-helicopter-rebuilds-a-factory.md) |

## Out of scope

- The impact log (done in FEAT-CAMPAIGN-IMPACT-LOG, #1397 and #1405).
- Redeploying the Campagne mission: after the merge, by David, once the server is empty.
- Road convoys between two zones (they stay as they are, except the departure delay of ticket 02).

## One lot, one PR

Per David's preference for the fewest deliverables. The five tickets touch `veafCampaignLogistics.lua`, `veafCampaign.lua` and `veafCampaignOps.lua`; ticket 05 is small and independent.
