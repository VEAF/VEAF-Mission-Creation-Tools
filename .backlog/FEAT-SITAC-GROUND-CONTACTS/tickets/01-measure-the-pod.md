# 01 — Measure what DCS says of a player's pod

Status: ⬜ ready
Type: research

In DCS, with a player's F-16, first with a pod then without one, and again after a rearm on the ground, read `hasSensors(Unit.SensorType.OPTIC)`, `getSensors`, `getAmmo` and `getDesc`. Same with an aircraft whose sensor is built in (AH-64D, A-10C).

Then choose:

- **DCS tells the pod**: use it.
- **It does not**: a table of the types that carry a targeting sensor, the pod held to be there. Say so in the documentation.

The rule for the range is decided (David, 2026-12-30): detect within twice the height above the ground, 15 km at most, after 60 s in range, so that flying over a place is not enough. It is an estimate with no source, to tune once it is used.

**Done when** the measurements are in `known-limitations.yaml` with their date.
