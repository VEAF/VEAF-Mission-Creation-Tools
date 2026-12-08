# 01 — The mission sends live positions to the bot while a lease is open

Status: ✅ done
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

## What was found in DCSServerBot (`VEAF/DCSServerBot`, branch `veaf-3.0.5`)

- **Mission → bot.** `dcsbot.sendBotTable(tbl, channel)` exists in the mission environment: it is defined in `Scripts/net/DCSServerBot/DCSServerBot.lua` (UDP to the bot, `net.lua2json`, cut in chunks above `MAX_CHUNK`), loaded into the mission by the `mission` plugin's hook (`plugins/mission/lua/callbacks.lua`, `utils.loadScript('DCSServerBot.lua')`). The bot routes the table by its `command` to the plugins' `EventListener` methods decorated `@event(name=...)`, as `plugins/srsgateway/listener.py` does for `srsSay`.
- **Bot → mission.** `server.send_to_dcs({"command": X, ...})` reaches the hook environment, where `Scripts/net/DCSServerBot/DCSServerBotMain.lua` calls the function `dcsbot[X]` with the table; a plugin defines it in its `lua/commands.lua` (installed into each server by `core/data/impl/serverimpl.py` `_install_luas` at start), and reaches the mission with `net.dostring_in('mission', 'a_do_script(...)')`, as `plugins/gamemaster/lua/commands.lua` does for `do_script`.

## Done (2026-12-07)

- `veafCampaign.realtimeLease(seconds)` opens or renews the lease (60 s by default, 300 s at most); the loop stops by itself when it runs out. No lease, no send; no `dcsbot`, no send and no error.
- The settings went into the `dynamic.realtime` block of `campaign.yaml` (`players_seconds` 1, `ground_seconds` 3, `batch_units` 50), not `mission.yaml`: the dynamic settings live there (`DYNAMIC_DEFAULTS`, `campaign_manager/dynamic_settings.py`, `src/defaults/campaign-folder-persistent/campaign.yaml`).
- `sitacUnitRecords` was split into `sitacUnitRefs` (what each unit is, read in one go, no point and no conversion) and `sitacUnitRecordOf` (where it is now), so the live feed reads a batch per tick; the state file's `units` is unchanged.
- At a capture a save starts (or the next one, when one is being written: its snapshot predates the capture); once written, `campaignRefresh` is pushed, lease or not.
- Tests: `test/lua/test_veafCampaignRealtime.lua` (17), `test_campaign_persistent.py`; docs `PERSISTENT_CAMPAIGN` (FR/EN) section `#realtime` and settings table.

## The live tables, for ticket 02

Sent with `dcsbot.sendBotTable`, so each also carries the bot's `server_name` and `channel`.

| `command` | Fields |
|---|---|
| `campaignLivePlayers` | `time` (mission time), `players`: `[{name, playerName, coalition, unitType, latitude, longitude, altitude, heading, speed}]`: the `sitac.players` shape plus `name` (the unit), `heading` (degrees from the map's north, 0 to 360) and `speed` (m/s) |
| `campaignLiveUnits` | `time`, `pass` (1, 2… since the lease opened), `first` (rank in the pass of the batch's first unit), `count` (units in this batch), `total` (units in the pass), `last` (true on the batch that ends the pass), `units`: the `sitac.units` shape (`side, kind, type, group, lat, lon, mgrs, zone, detected, route`) plus `name` |
| `campaignRefresh` | `time`, `captures`: `[{zone, side}]` the save just written holds |

Lease command, bot → mission: `veafCampaign.realtimeLease(seconds)` in the mission environment.
