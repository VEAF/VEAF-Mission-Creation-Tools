# 01 — The mission runs a website action and answers

Status: ✅ done — shipped, not checked in game; closed 2026-12-30 (David: production is the test), what to look for is in [untested-in-production](../../../docs/agents/untested-in-production.md)

A command the bot sends to the mission (the same channel as the real-time lease), of two kinds:
- `marker`: a position (lat, lon), a VEAF marker text, the coalition and the security level the bot computed; run through `veafCommands.execute` with that level, never above it;
- `campaign`: an action of the players' campaign menu (the shop's `buy`, and the other player actions) with its parameters.
The mission answers with the result (done, refused and why), logs the website user's name and role, and tells the side as for a pilot's action.

Done when: unit tests cover a marker command run at its level, a command above the level refused, a purchase paid and one refused for credits, and the trace; no new logic outside the existing functions.
