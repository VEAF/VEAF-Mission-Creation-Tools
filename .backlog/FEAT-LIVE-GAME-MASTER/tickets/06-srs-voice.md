# 06 — A voice on SRS

Status: ⏸ paused

Repositories: VMCT, `VEAF/DCSServerBot` (the `voice` of `POST /live/message`, ticket 02).

When Claude plays blue and warns the players concerned (D3), the warning is also spoken on their SRS frequency.

## How

- `live_message` gains an optional `voice`: one or more frequencies, their modulations, and a station name (« Magic », « Darkstar », « Kutaisi Tower »); the coalition is the message's.
- The mission speaks it through its existing path: `veafRadio` sends `srsSay` to the bot (`dcsbot.sendBotTable`), whose `srsgateway` plugin posts it to the VEAF SRS gateway on the right SRS port (VMCT #1438, 2026-12-07). Nothing runs on the SRS host, and no new transport is written.
- The frequencies come from the mission when Claude does not give them: the AWACS's or the tower's, read through `live_situation`.
- No gateway, or a server without the `srsgateway` plugin: the text still goes, and the action says the voice did not.

## Done when

- Tests: the `srsSay` table built for one and for two frequencies; the text still sent when the voice fails.
- Heard once before the PR leaves: a phrase spoken on 251 AM, in French, on an instance nobody is flying, chosen with David.
