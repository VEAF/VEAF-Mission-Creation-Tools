# 03 — Live actions in the MCP server

Status: ⏸ paused

Repository: VMCT, `veaf_mission_mcp`.

`live_situation`, `live_command` and `live_message` call the bot routes of ticket 02 (D1).

## Rules

- **The server** is named as the bot names it (`foothold2_server`) or by its mission; the action lists the servers when none is given.
- **The position** is given as lat/lon, MGRS, a named point, a combat zone or a unit's name, and resolved by the tools; the action states the position it used, in lat/lon and MGRS, so Claude can say where it put things.
- **The coalition** of a `live_command` is explicit.
- **The key and the URL** come from the environment (`VEAF_BOT_URL`, `VEAF_BOT_LIVE_KEY`), never from a file in the repository.
- The MCP action catalogue page is updated in the same PR (lockstep).

## Done when

Each action has its tests against a fake bot (HTTP stubbed, not mocked at the function), including: the refused command, no mission running, the 403 of an unknown key.
`live_situation` is checked against a real server before the PR leaves, on an instance nobody is flying, chosen with David.
