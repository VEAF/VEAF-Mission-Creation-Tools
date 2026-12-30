# 03 — No negative cloud base

Status: ✅ done
Type: fix

[Issue 1571](https://github.com/VEAF/VEAF-Mission-Creation-Tools/issues/1571): for an airfield above the clouds' base, the `sitac` block gave a negative `base_ft` (Damascus, 615 m, under a base at 300 m: -1000).

`_sitacCloudsOf` now follows the ATIS: a base that is not above the reference goes without `base_ft`, the coverage alone.
The site already shows a coverage with no height (`frontend/src/utils/campaignWeather.ts`).
It holds for the live map of a server and for a campaign, which read the same function.

Left as it is: the surface figures are read twice per airfield, a small cost the issue mentions in passing.
