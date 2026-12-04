# 01 — A zone garrison's vehicles wander and disperse

Status: ✅ done
Type: feature (design call)

## Read

Rex, 2026-11-29: "Et les véhicules ne bougent pas après avoir été attaqués."

Rex's answer, 2026-11-30: it is the vehicles of an objective's garrison; in Foothold they move all the time.

## Decided (David, 2026-11-30)

A zone garrison's vehicles **wander** inside their zone and **disperse** when attacked, with a setting to choose between wandering and static (static stays available for a mission maker who wants a predictable target).

## To do

- A setting in `dynamic_settings.py` and the shipped `campaign.yaml` (with its comments): garrison behaviour `wander` or `static`; wander range, pause between moves.
- Wandering: ground vehicles of a zone garrison go to a random point inside the zone now and then; air-defence groups under Skynet and static objects stay put.
- Dispersion: a garrison group that takes a hit scatters for a while, then settles.
- The zone's record (a garrison "as it was") must not depend on where a vehicle stands now: revival and removal keep working. Tests first for that, and for the pure parts (when to move, where to).
- Measure the AI load of a campaign evening with wandering on (Foothold's comparison is in FEAT-DYNAMIC-CAMPAIGN ticket 10).
- Docs (FR and EN): the campaign page. CHANGELOG entry.

## Done when

With the setting on `wander`, a zone's vehicles move around and scatter when hit; on `static` nothing moves; the zone's record stays right; with tests.

## Implemented (2026-11-30)

- Settings: `dynamic.garrison` (`behaviour` `wander` or `static`, `wander_range` 400 m, `pause` 600 s, `disperse_seconds` 90 s), checked in `dynamic_settings.py`, defaulted in `veafCampaign.DYNAMIC_DEFAULTS` and written with comments in the shipped persistent `campaign.yaml`. A multi-mission campaign never wanders.
- What moves: armour, artillery and lorries (DCS categories `Armor`, `Artillery`, `Unarmed`). Infantry, air defence, SAM sites (`isSamGroup`, the groups Skynet commands) and statics stay put.
- How: the garrison's main group mixes infantry, vehicles and short-range air defence in one DCS group, and an order moves a whole group. At spawn (`spawnGroup`, whole group only) the vehicles leave it and form platoons (`clusterUnits`: within 60 m of the platoon's first unit, six at most), each its own DCS group `<group> - mobile N`. The units keep their names, so the record (`unitIndex`, losses, `reinforce`, the save) is untouched. A reinforcement group (`+N`) does not wander.
- Wandering: at every beat `wanderGarrison` sends each awake platoon whose time has come to a point within `wander_range` of where it was drawn, never beyond 80% of the zone's radius from its centre (the capture counts the ground held within that radius), on land or road and off the buildings. The pause is between half and one and a half times `pause`, so the platoons do not move together. A platoon that lost a unit since its last move was attacked: it waits twice `disperse_seconds` before moving again.
- Dispersion: DCS's own "disperse on attack" option (`AI.Option.Ground.id.DISPERSE_ON_ATTACK`) is set on each platoon at spawn, for `disperse_seconds`. Nothing listens to hits: no event handler was added.
- The record: wandering changes nothing recorded. A zone that sleeps destroys its platoons; a wake, or a whole-group respawn, takes any old platoon out first and puts the units back at their recorded places. Tests (`TestVeafCampaignGarrisonWander`) pin it: positions unchanged after a move, a loss on a platoon unit recorded once, a dead vehicle revived by `reinforce` at its recorded place, a woken zone back as drawn.

### AI load

Not measured: the campaign cannot be run in game from here.
By reasoning: orders go to the platoons of the awake zones only, at most 12 zones. A garrison has about 3 to 8 platoons; with the default pause an order goes out every 10 minutes per platoon, so an evening at full size is about 30 to 50 platoons, 3 to 5 orders per minute, each one a two-point route over under 400 m. DCS's ground pathfinding runs once per order, not per beat, and the vehicles stop at the end of the route. The cost that would show is the vehicles moving (DCS simulates a moving vehicle more than a parked one), not the orders. Foothold moves its units all the time, with more groups. `pause` and `wander_range` are the two knobs if the server's frame time shows it; `static` removes it all.
A DCS group per platoon adds 3 to 8 groups per awake garrison against one before: the wake budget (`wake_units_per_beat`) counts units, so the wake is no heavier.

## Flight check

On the Campagne server: the vehicles of a garrison move; hit them and they scatter; the zone is still repaired and captured as before.
