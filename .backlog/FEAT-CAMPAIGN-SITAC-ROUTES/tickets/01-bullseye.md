# 01 — The `sitac` block carries the bullseye

Status: ✅ done — merged in #1404
Type: feature

## What

`veafCampaign.sitacTable()` adds `bullseye`, one entry per side the mission declares one for:

```json
"bullseye": {"blue": {"latitude": 36.5, "longitude": 37.2}, "red": {"latitude": 35.9, "longitude": 37.3}}
```

`{}` when no side has one. Source: the mission table's vec2 (`y` is the runtime `z`), through `coord.LOtoLL`.

## Done when

Tests for both sides, one side, none; documented in `PERSISTENT_CAMPAIGN.md` / `.en.md`; CHANGELOG.
