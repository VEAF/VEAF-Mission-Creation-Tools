# 04 — The bot lets heading and speed through for ground units

Status: ✅ done — shipped, not checked in game; closed 2026-12-30 (David: production is the test), what to look for is in [untested-in-production](../../../docs/agents/untested-in-production.md)

The `advanced` whitelist of unit keys in `plugins/campaign/reader.py` adds `heading` and `speed`, so the views that see a ground unit get them; `full` keeps everything. `public` sees no unit, unchanged.

Done when: the plugin's tests cover `heading` and `speed` present in `advanced` and `full`, and no unit in `public`.
