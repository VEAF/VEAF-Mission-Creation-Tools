# FEAT-SRS-GATEWAY-BRIDGE — the mission speaks on SRS through DCSServerBot and the VEAF SRS gateway

Status: ✅ done — shipped, not checked in game; closed 2026-12-30 (David: production is the test), what to look for is in [untested-in-production](../../docs/agents/untested-in-production.md)

Status before it closed: built 2026-12-07; waits on the deployment of the bot plugin and of the gateway, then on an in-game check (*Left to check*)

Origin: David, 2026-12-07, study of [VEAF/VEAF-SRS-Gateway](https://github.com/VEAF/VEAF-SRS-Gateway) (`docs/ETUDE.md`).

## The problem

`veafRadio._transmitViaSRS` starts `DCS-SR-ExternalAudio.exe` through `os.execute` for every message: a command window and a process per message on the DCS machine, and the text of an F10 marker passing through the Windows shell (stripped of its dangerous characters since SECREV-2, but still a shell).

## The chain

Mission (`veafRadio`) → `dcsbot.sendBotTable` → `srsgateway` plugin of DCSServerBot (VEAF fork) → HTTPS → VEAF SRS gateway (a persistent service connected to every SRS server) → SRS.
The contract between the three is fixed by the gateway study; this lot is the mission's side.

## Decisions (taken 2026-12-07, not to reopen)

- The `os.execute` path stays when the bot is absent.
- `veafRadio.SRS_VIA_DCSSERVERBOT = false` forces the old path, for a server whose bot does not have the plugin yet.
- `CTLD.lua`, `DCS-SimpleTextToSpeech.lua` and the bot's `music` service do not change in this lot.
- `voice` is added to `transmitMessage` only: a sound file has no voice, and the gateway's `/play` takes none.

## Tickets

| # | Ticket | What it is |
|---|--------|------------|
| 01 | [send through the bot](tickets/01-send-through-the-bot.md) | `_transmitViaSRS` calls `dcsbot.sendBotTable` when the bot is there |

## Definition of done

- With the bot, a message or a sound file goes to `dcsbot.sendBotTable` in the contract's fields, and no exe is started.
- Without the bot, or with the setting off, the command line is exactly the one of before.
- Unit tests for both paths; API reference and the « Faire parler la mission » section updated in French and English.

## Left to check

After the bot plugin and the gateway are deployed: on one server, a `_radio transmit` marker and a beacon are heard on SRS, and no command window opens on the DCS machine.
