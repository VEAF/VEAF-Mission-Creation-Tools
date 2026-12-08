# FEAT-CAMPAIGN-SITAC-ROUTES — the SITAC shows the bullseye and the support aircraft's routes like the F10 map

Status: ✅ done — merged in #1404 (ticket 03 won't fix)

Origin: David, 2026-12-05: the web map `foothold-sitac` must show, as the DCS F10 map does, the bullseye and the track of the tankers and AWACS it already draws (as a point with name, frequency and TACAN), and, as a bonus, the route of other displayed units. Human aircraft are out: their plan is not what they fly.

## Decisions

- `sitac.bullseye` carries one `{ latitude, longitude }` per side the mission declares one for, read with `veaf.getBullseye(side)` (the mission table, the same source as the CAS and combat-zone reports). Nothing for a side with none. The runtime `coalition.getMainRefPoint` is not used: it is not in the test mocks and the mission table is static anyway.
- Each flying support carries `route` (its Mission Editor waypoints, `latitude`, `longitude`, `altitude` m, `speed` m/s) and `orbit` (`pattern`, `altitude`, `speed`, `points`) when a waypoint holds an Orbit task. A `Race-Track` has two points (the waypoint holding the task and the next one: DCS flies the leg between the two), a `Circle` one.
- The route is the **planned** one, from `veaf.getGroupData(name).route.points`: static, it does not follow the aircraft, nor an orbit the SUPPORT module moved. Read once per support and cached (`veafCampaign.supportRoutes`); capped at `veafCampaign.SITAC_MAX_ROUTE_POINTS` (40) waypoints.
- A support that is gone stays `{ name, alive = false }`, without route.
- This repository only: the drawing lives in `VEAF/foothold-sitac`.

## Scope

| # | Ticket |
|---|---|
| 01 | [The `sitac` block carries the bullseye](tickets/01-bullseye.md) |
| 02 | [Each support carries its planned route and orbit](tickets/02-support-routes.md) |
| 03 | [Route of other displayed units](tickets/03-other-units.md) — 🚫 wontfix |

## Out of scope

- Drawing in `foothold-sitac`.
- Human aircraft's routes.
