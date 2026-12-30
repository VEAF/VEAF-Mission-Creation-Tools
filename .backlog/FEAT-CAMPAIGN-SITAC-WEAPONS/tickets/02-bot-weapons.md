# 02 — The bot carries the weapons in the live table and the impacts to the game master

Status: ✅ done — shipped, not checked in game; closed 2026-12-30 (David: production is the test), what to look for is in [untested-in-production](../../../docs/agents/untested-in-production.md)

The live route passes the `weapons` list through to the game master, as the positions already are.
The `impacts` of the `sitac` block are kept in the `full` view only: the public and advanced whitelists leave them out.

Done when: the plugin's tests cover `weapons` in the live answer and `impacts` present in `full`, absent in `public` and `advanced`.
