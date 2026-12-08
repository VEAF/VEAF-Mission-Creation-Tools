# 05 — the updater installs a suffixed version without comparing it

Status: ⬜ ready

`veaf-tools-updater.py:403-421` does not compare a version with a suffix (`-rc1`): it always installs it, even over a newer release.

Done when a suffixed version is compared (6.44.0-rc1 < 6.44.0, and > 6.43.0) and not installed over a newer one; tested.
