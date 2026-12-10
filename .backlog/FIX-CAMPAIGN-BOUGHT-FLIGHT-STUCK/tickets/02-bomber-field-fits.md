# 02 — The bomber leaves from a field it can taxi on

Status: ⬜ ready

Measure in a local DCS, on Syria, which fields accept a B-1B spawned `From Runway`: the aircraft takes off within `takeoff_timeout`, no `No path found` in `dcs.log`. Hatay first (it failed on 2026-12-10), then the campaign's other fields with a runway long enough for the bomber.
Record the fields that fail, and the DCS behaviour, in `known-limitations.yaml` (`kind: dcs`, with the date).

Then the raid's origin is chosen among the fields that accept the bomber's type; when none is in reach, the bomber starts in the air over its field, as an air start already does for a zone whose airbase DCS does not know.
Where the list of fields lives (a setting per aircraft type, or the campaign's `mission.yaml`) is decided after the measure.

Done when: the measure is written in the PRD, unit tests cover the origin choice and the air-start fallback, and a `bomber_alone` bought with Hatay as the nearest field takes off.
