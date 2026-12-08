# 02 — Each support carries its planned route and orbit

Status: ✅ done — merged in #1404
Type: feature

## What

Each flying entry of `sitac.support` gains `route` and `orbit` (both absent when the mission holds no route, `orbit` absent without an Orbit task):

```json
{"name": "Arco", "kind": "tanker_boom", "side": "blue", "latitude": 36.2, "longitude": 36.6, "altitude": 7620,
 "frequency": 252.5, "tacan": "51Y", "alive": true,
 "route": [{"latitude": 36.0, "longitude": 37.0, "altitude": 3000, "speed": 150}],
 "orbit": {"pattern": "Race-Track", "altitude": 7620, "speed": 210,
           "points": [{"latitude": 36.1, "longitude": 37.2}, {"latitude": 36.1, "longitude": 37.6}]}}
```

`altitude` in metres, `speed` in m/s, `points` one for a `Circle`, two for a `Race-Track`. `pattern` is the editor's string, as is.

## Done when

Tests: race-track tanker, AWACS circle, no orbit, no route, support gone, read once and capped; documented; CHANGELOG.
