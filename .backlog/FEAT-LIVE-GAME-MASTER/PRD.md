# FEAT-LIVE-GAME-MASTER — Claude acting in a running mission while the squadron flies

Status: ⏸ paused — rewritten 2026-12-14 on the bot and the SRS gateway; paused by David the same day (« ça reste en pause »).

David, 2026-10-06, while scoping [`FEAT-MULTI-MISSION-CAMPAIGN`](../FEAT-MULTI-MISSION-CAMPAIGN/PRD.md): he would like Claude to intervene **live** during a flight — spawn things, destroy others, move convoys, send radio messages to the players.
Written up 2026-10-08 on the `dcs-serve` bridge; rewritten 2026-12-14 (David: « réécris ») because two bricks shipped since then do most of the transport, on the servers the squadron flies on.

## The need

During a flight, the game master is a human in the game master slot, typing marker commands on the F10 map, or since December a website user acting from the campaign map.
The lot lets Claude be that game master from the conversation: David (or whoever runs the session) says « envoie un convoi de ravitaillement vers Senaki » or « les bleus traînent, ajoute une patrouille de MiG-29 au nord de la zone »; Claude reads the situation, acts, and says what it did and where.

What it is not: an autonomous director that runs the mission on its own between two messages.
Claude acts when asked, in the conversation; a loop that watches the mission and decides alone is out of this lot.

## What changed since the first write-up (read 2026-12-14)

1. **The bot already runs a marker command in a running mission, at a level.**
   FEAT-CAMPAIGN-SITAC-GAME-MASTER (December 2026): the website posts `POST /serverapi/campaign/action` to the bot (DCSServerBot fork, `plugins/campaign`); the bot hands the mission a request, and the mission runs it through `veafCommands.executeAs(pos, text, side, level, author)` and answers (`veafCampaignEconomy.websiteAction`).
   It works on dcs.veaf.org today, through the bot's REST API behind Caddy: no tunnel, no new port.
   Its limit: it is reached through a campaign key, and its entry lives in the campaign economy module, so it only serves a campaign mission.
2. **The mission already speaks on SRS.**
   Since VMCT #1438 (2026-12-07), `veafRadio` sends `srsSay` to the bot (`dcsbot.sendBotTable`); the bot's `srsgateway` plugin finds the SRS port of the server that sent it and posts it to the VEAF SRS gateway (docker2), which speaks it.
   The first write-up's voice (running `DCS-SR-ExternalAudio.exe` on the SRS host over SSH) has no reason to exist any more.
3. **The level is carried for real.** `veafCommands.executeAs` checks the caller's level; the defect the first write-up found in the bridge (`veafCommands.execute` called with the level in the `route` slot) does not concern this path.

## What the lot delivers

1. **One mission entry for a remote command, in any mission running the VEAF scripts** (ticket 01): the campaign's `websiteAction` marker path, moved out of the campaign module, so a campaign and a training mission answer the same way.
2. **Bot routes for any server, not only a campaign** (ticket 02): run a command, read the situation, send a message, each with its own API key for Claude and a fixed level.
3. **Live actions in the VMCT MCP server** (ticket 03), the same server Claude already uses to author the mission:
   - `live_situation` — read: players and their slots, groups by coalition near a point or a zone, the combat zones and their state, the campaign zones and their owner when the mission is part of a campaign;
   - `live_command` — run one VEAF marker command at a position (`_spawn`, `_destroy`, `_move`, `-sa6`, every alias);
   - `live_message` — a text message to everyone, one coalition, or one group, for a duration, and optionally spoken on SRS.
   They call the bot, never raw Lua: Claude cannot send code to a running mission through these actions, by construction.
4. **A journal of what the game master did** (ticket 04): every remote action written to `dcs.log` with one prefix, and readable in game by admins.
5. **The campaign counts it** (ticket 05): a garrison unit destroyed by a command is a loss in the state file, like one the players kill.
6. **A voice** (ticket 06): the message spoken through the mission's own `srsSay` path.
7. **Documentation** (ticket 07) and **the in-game check** (ticket 08).

## Decisions

| # | Question | Decision |
|---|---|---|
| D1 | Where the live actions live | in the VMCT MCP server, **calling the bot's REST API** (rewritten 2026-12-14; it was « calling the bridge with an `operator` token »). The bot is the transport, as for the website. |
| D2 | What Claude does without asking during a flight | **free by default** (David, 2026-10-08): the person running the session allows the live actions in Claude Code's permissions, and Claude acts on a request without a further go. A budget only makes sense in a campaign, and that is the campaign's question. |
| D3 | What the players see of it | **it depends on the side Claude plays** (David, 2026-10-08). Playing red, nothing is shown: the players meet the enemy, not its game master. Playing blue, Claude decides from the situation whether the players concerned need warning, and warns them by text and voice. |
| D4 | The reach | **the servers of dcs.veaf.org first**, through the bot (rewritten 2026-12-14; it was « local first, dcs.veaf.org later through an SSH tunnel »). A mission on David's PC is reached only if a bot runs there; the bridge is not part of this lot. |
| D5 | What Claude spawns, in a campaign | out of this lot (David, 2026-10-08): what may be spawned in a campaign is the campaign's question, for players and Claude alike. What Claude spawns is not added to a garrison. |
| D6 | Claude's level | **a fixed level per key, set in the bot's config**: 90 (admin) for the key David gives Claude. Recommendation of 2026-12-14; David confirms it when he takes the lot out of pause. |

D1, D4 and D6 as rewritten are recommendations: David confirms them when he takes the lot out of pause.

## Out of scope

- An autonomous director that acts between two messages without being asked.
- Raw Lua from the conversation into a running mission.
- A spawn budget, and what may be spawned in a campaign (D2, D5).
- The `dcs-serve` bridge's own defect (`veafCommands.execute` called with the level in the `route` slot, `VEAF/VEAF-dcs-bridge`, `_veaf_execute_lua`): it belongs to the bridge's backlog, not to this path. Recorded here so it is not lost.

## Tickets

- [01 — one mission entry for a remote command](tickets/01-mission-remote-entry.md)
- [02 — bot routes for any server](tickets/02-bot-live-routes.md)
- [03 — live actions in the MCP server](tickets/03-mcp-live-actions.md)
- [04 — the game master's journal](tickets/04-game-master-journal.md)
- [05 — the campaign counts what a command destroys](tickets/05-campaign-counts-destroys.md)
- [06 — a voice on SRS](tickets/06-srs-voice.md)
- [07 — documentation, skill, known limitations](tickets/07-docs-skill-limitations.md)
- [08 — the in-game check](tickets/08-in-game-check.md)

Order: 01 and 02 (the mission and the bot), then 03, then 04 to 06, then 07 and 08. One PR per repository: VMCT, `VEAF/DCSServerBot`.
