# 01 — The mission sends live positions to the bot while a lease is open

Status: ⬜ ready
Type: feature
Repository: VMCT (`src/scripts/veaf/`)

## Read

The PRD of the lot, decisions. The `units` block written by FEAT-CAMPAIGN-SITAC-UNITS ticket 01 already says which units the campaign tracks and how a unit is named and placed; the live table reuses its identifiers and its position format (`coord.LOtoLL`, MGRS), so the site can merge one over the other.

## To do (tests first)

- Find how DCSServerBot receives a table from the mission environment in the version VEAF runs (`dcsbot.sendBotTable` or its equivalent), and how the bot sends a command to the mission. Write down what was found, with the file of the bot that shows it; do not guess.
- A lease: a bot command opens or renews it for N seconds (default 60). No lease, no send.
- While the lease is open:
  - every `realtime.players_seconds` (default 1): every player-occupied unit, with position, heading, altitude, speed;
  - every `realtime.ground_seconds` (default 3): the campaign's ground units, in batches of `realtime.batch_units` per tick, so a pass spans several ticks when there are many.
- At each capture, a push asking the bot to refresh the campaign view from the state as it is now (zones, front, territory), whether a lease is open or not.
- The settings in `mission.yaml` (campaign block), with their defaults in `src/defaults/mission-folder/mission.yaml` (§9 item 7).
- Luaunit tests with the DCS mocks: no send without a lease, the lease expiry stops the send, the batches cover every unit once per pass, the capture push.
- Docs: the campaign page (FR and EN), CHANGELOG.

## Done when

The tests pass, `stylua` and `luacheck` are clean, and the live table's format is written in the ticket for ticket 02.
