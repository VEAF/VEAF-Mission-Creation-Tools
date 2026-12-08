# 01 — The `sitac` block carries the front and the cells

Status: ✅ done — merged in #1403
Type: feature

## What

`veafCampaign.sitacTable()` adds two keys, built from `veafCampaign.territoryGeometry()` (the F10 map's cells and front, cached by owners):

```lua
front = {                      -- one entry per border segment; empty when one side holds every zone
  { { 36.46, 37.02 }, { 36.46, 37.20 } },   -- { { lat, lon }, { lat, lon } }
},
territory = {                  -- one entry per placed zone, in the campaign's order
  { zone = "Minakh", owner = "blue",         -- owner: "blue" | "red" | "neutral"
    polygon = { { 36.60, 36.90 }, { 36.60, 37.20 }, { 36.46, 37.20 }, { 36.46, 36.90 } } },  -- { lat, lon } points
},
```

Once written to `persistent.state` the block is a Lua literal; the same shape as JSON for a reader:

```json
"front": [[[36.46, 37.02], [36.46, 37.20]]],
"territory": [{"zone": "Minakh", "owner": "blue", "polygon": [[36.60, 36.90], [36.60, 37.20], [36.46, 37.20], [36.46, 36.90]]}]
```

- `front`: each segment is two `[lat, lon]` points; draw as a polyline per segment.
- `territory`: each `polygon` is an open ring of `[lat, lon]` points (do not repeat the first point); fill by `owner`. The outer edge is the zones' bounding box widened by `territory.margin`.
- Only placed zones appear in `territory`; a zone absent from it has no cell.

## Done when

- Tests in `test/lua/test_veafCampaignSitac.lua`: a front between zones of two owners, none when one owner holds all, follows an owner change, cells carry zone and owner, one computation shared with `frontSegments()`, nothing of the garrisons.
- Documented in `doc/mission-maker/PERSISTENT_CAMPAIGN.md` and `.en.md`; CHANGELOG entry; Lua gate and `docs-check` pass.
