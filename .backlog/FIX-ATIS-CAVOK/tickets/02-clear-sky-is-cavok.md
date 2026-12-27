# 02 — A clear sky is CAVOK

Status: ✅ done
Type: fix

`veafWeatherData:isCavok()` answers true with no clouds when the visibility is 10 km or more, with no precipitation and no dust.
Tests: clear sky with a good visibility, a low visibility, a fog, precipitation, dust; the `sitac` block still has no `clouds` under a clear sky.
Doc: `veafWeather` (new CAVOK section) and `PERSISTENT_CAMPAIGN`, French and English.
