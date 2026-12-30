# 06 — Docs and the in-game check

Status: ✅ done — shipped, not checked in game; closed 2026-12-30 (David: production is the test), what to look for is in [untested-in-production](../../../docs/agents/untested-in-production.md)

Repository: VMCT (`doc/`, FR and EN), the website's help if it has one.

1. Say what a mission maker gets for free (the live map of his server), what it costs, and that a campaign gets more.
2. In game, on a VEAF server running an Open Training mission: open its live map with a pilot flying; at t+2 min of game time the pilot shows with his card; close the map and check the feed stops (no more messages in the bot log within one lease).
3. `poetry run docs-check`; refresh the support bot's page index if a page is added.
