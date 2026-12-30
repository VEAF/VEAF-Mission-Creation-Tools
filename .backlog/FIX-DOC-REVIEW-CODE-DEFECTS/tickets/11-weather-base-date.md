# 11 — `base_date` does not do what its comments say

Status: ✅ done

`weather_injector/models/configuration.py:34` and `weather_injector_README.py:82,153` say `base_date` is the base date of all versions and relative dates count from it. The code only takes the sun from it, counts relative dates from today (`weather_injector_worker.py:585-589`), and computes the sun on `base_date` even when a version has its own `date`.

Done when the code or the comments are right and the other follows (David decides); PIPELINE_REFERENCE checked.

## Done

The comments follow the code: changing the code would move the date of existing missions.
