# 02 — The bomber leaves from a field it can taxi on

Status: ✅ done — shipped, not checked in game; closed 2026-12-30 (David: production is the test), what to look for is in [untested-in-production](../../../docs/agents/untested-in-production.md)

Measure in a local DCS, on Syria, which fields accept a B-1B spawned `From Runway`: the aircraft takes off within `takeoff_timeout`, no `No path found` in `dcs.log`. Hatay first (it failed on 2026-12-10), then the campaign's other fields with a runway long enough for the bomber.
Record the fields that fail, and the DCS behaviour, in `known-limitations.yaml` (`kind: dcs`, with the date).

Then the raid's origin is chosen among the fields that accept the bomber's type; when none is in reach, the bomber starts in the air over its field, as an air start already does for a zone whose airbase DCS does not know.
Where the list of fields lives (a setting per aircraft type, or the campaign's `mission.yaml`) is decided after the measure.

Done when: the measure is written in the PRD, unit tests cover the origin choice and the air-start fallback, and a `bomber_alone` bought with Hatay as the nearest field takes off.

## Done without the measure (2026-12-13)

No DCS session was available to this lot, so the ticket's safe fallback is implemented from what is already measured:

- `veafCampaignOps.BOMBER_RUNWAY_FIELDS = { Syria = { ["B-1B"] = { "Akrotiri", "Gaziantep" } } }`, a constant in the code, by theatre (review of #1481: a list for every map would have air-started every B-1B on Caucasus): the B-1B took off from Akrotiri (`runway-starts-wait-their-turn`, 2026-12-08) and from Gaziantep (the bought raids of FIX-CAMPAIGN-RAID-EFFECTIVENESS, 2026-12-08).
- `raidOrigin` returns the nearest listed field within `BOMBER_FIELD_REACH` (a quarter of `RAID_TIMEOUT` at `BOMBER_SPEED`: 396 km) and at least `bombers.min_distance` from the target; the nearest field is kept, on its runway, when it is listed, even beyond the reach; with none, the nearest field and `airStart`: the bomber spawns at its altitude over it (`spawnFlight`'s air start). A type or a theatre not listed is unchanged.
- The escort of an air-started bomber starts in the air beside it (`ESCORT_START_OFFSET`); the SEAD and BARCAP, which fly their own way, still take off from the runway.
- `known-limitations.yaml`: `b-1b-finds-no-taxi-path-at-hatay` (`kind: dcs`, 2026-12-10, Syria), rendered into `docs/agents/dcs-runtime-traps.md`.
- Tests: `test_the_bomber_leaves_from_the_nearest_field_it_can_taxi_on`, `test_with_no_field_it_can_taxi_on_in_reach_the_bomber_starts_in_the_air`.

## Left to measure (needs David's DCS)

1. In a local DCS on Syria, through the VEAF bridge (`dcs-serve`, `mission-check-prepare`): spawn one B-1B `From Runway` at each blue campaign field with a long enough runway, Hatay first. Deadline per field: airborne within `takeoff_timeout` (600 s game time), else stop and note it. Read `dcs.log` for `No path found`.
2. Add the fields that pass to `BOMBER_RUNWAY_FIELDS`, the ones that fail to the `known-limitations.yaml` entry, and decide then whether the list moves to a campaign setting.
3. Buy a `bomber_alone` whose nearest field is Hatay on the Campagne server: it must start in the air over Hatay (or leave from Gaziantep when it is within 396 km of the target) and reach its target.
