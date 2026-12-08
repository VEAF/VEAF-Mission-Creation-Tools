# 01 — destroy the placeholders when veaf.lua loads

Status: 🔄 in-progress

`veaf.destroyBuildPlaceholders()` destroys `VEAF-placeholder-blue` and `VEAF-placeholder-red` when they exist, and logs one line per group destroyed. It runs once, in the load-time block of `veaf.lua` (next to `veaf._discoverTriggerZones()` and `veaf.loadAirbasesLife0()`): `veaf.lua` is the first VEAF script every mission loads, before any module starts and looks for enemies, and it works with or without a generated configuration.

The names live in `veaf.BUILD_PLACEHOLDER_GROUPS`; a Python test checks they are exactly the names the builder injects.

## Done when

- luaunit: both placeholders destroyed and logged, any other group left alone, a placeholder already gone not destroyed twice.
- pytest: the runtime names equal the builder's.
- R60 of `DCS-SESSION-TODO.md` run: the log line appears and `coalition.addGroup` still creates a red group.
