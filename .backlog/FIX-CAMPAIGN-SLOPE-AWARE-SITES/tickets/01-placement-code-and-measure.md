# 01 — Find where a site's position is chosen, and measure what DCS tolerates

Status: ⬜ ready

1. Read the code that places a SAM site and an artillery site in the campaign (shop purchase, garrison, defence tables, reinforcement): list every place that picks a position, and say which of them can land on a slope.
2. Reproduce the case: the IRIS-T SLM on waypoint 9 of the Oronte campaign (Rex's report). Read the terrain height around it and say whether the slope explains the failure to deploy.
3. Measure in game, per type (IRIS-T SLM, one long-range SAM, one medium-range SAM, one artillery piece): the steepest slope at which the site deploys. Write the values with the date to `veaf_libs/data/known-limitations.yaml` (`kind: dcs`), then regenerate `docs/agents/dcs-runtime-traps.md`.

Test: a measurement, not a unit test. The ticket ends with a table: type, slope tried, deployed or not.

Done when: the placement points are listed, the cause of the waypoint 9 case is stated with its measurement, and the tolerance of each type is written down.
