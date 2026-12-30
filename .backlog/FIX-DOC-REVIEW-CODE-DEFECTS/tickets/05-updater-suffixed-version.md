# 05 — the updater installs a suffixed version without comparing it

Status: ✅ done

`veaf-tools-updater.py:403-421` does not compare a version with a suffix (`-rc1`): it always installs it, even over a newer release.

Done when a suffixed version is compared (6.44.0-rc1 < 6.44.0, and > 6.43.0) and not installed over a newer one; tested.

## Done

A release asked for by its tag (`--tag published-v…`) is still installed whatever is there: the documented way back to an older version.
