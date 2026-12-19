# 02 — A bot route answers DCS's elevation and coordinates of a point

Status: ✅ done (merged and deployed; in-game check in the PRD)

Repository: `VEAF/DCSServerBot`, campaign plugin.

## What

1. A read route of the campaign plugin, for example `GET /serverapi/campaign/point?server=…&lat=…&lon=…`, with the same key and the same level gate as `/serverapi/campaign/sitac` (advanced pilot and up).
2. In the hook environment of the server running the campaign: convert the point with `Terrain.convertLatLonToMeters`, read `Terrain.GetHeight`, and DCS's MGRS (`Terrain.GetMGRScoordinates`, or `coord.LLtoMGRS` in the mission environment). **Check in the bot's code and in DCS which of these exist in the hook environment**, and write what was found in the PR.
3. Answer `{ elevation, mgrs, latitude, longitude, theatre }`, the latitude and longitude as DCS gives them back. Refuse a point outside the theatre, and answer « unavailable » when no server runs the campaign.
4. Rate limit per user: a markpoint is a click, not a stream.

## Done when

- Plugin tests with a mocked server.
- Checked on the live bot (David's go): an airfield's point gives its elevation and its MGRS as the F10 map does.
