# 01 — A zone garrison's vehicles wander and disperse

Status: ⬜ ready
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

## Flight check

On the Campagne server: the vehicles of a garrison move; hit them and they scatter; the zone is still repaired and captured as before.
