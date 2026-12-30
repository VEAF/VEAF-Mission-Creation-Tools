# 04 — The SITAC shows defend and free tasks

Status: ✅ done — shipped, not checked in game; closed 2026-12-30 (David: production is the test), what to look for is in [untested-in-production](../../../docs/agents/untested-in-production.md)

The `sitac` block's missions carry the new kinds: `defend` with its end time, `free` with its text and its target's place (group position or point) instead of a zone. If the bot's views whitelist the mission keys, `text`, `target` and `ends` are let through to the views that see the missions. The website draws them like the other missions, at their target's place, with the text in the popup.

Done when: a game master task shows on the SITAC with its kind, reward and text; the tests of each repository cover the new keys.
