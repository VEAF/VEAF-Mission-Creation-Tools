# FEAT-RADIO-RECORDING-REPLAY — record the radios, replay a flight with them on the SITAC

Status: ✅ done — gateway recording, replay on the SITAC and in the Tacview zip, documented; closed 2026-12-19

Origin: David, 2026-12-17, after the flight on « Verrou de Goudaouta »: « enregistrer les radios sur le serveur et les synchroniser avec un replay (sur la SITAC, idéalement dans Tacview) ».

## The need

After a flight, hear what was said on the radios at the moment it was said, while seeing where everyone was.
Three parts, in David's order (2026-12-17):

1. **Record** every SRS transmission of a server, with its time, its sender and its frequency.
2. **Tacview**: the radios in the flight's Tacview file. Not in this lot: proposed on [VEAF/VEAF-Servers#59](https://github.com/VEAF/VEAF-Servers/issues/59), the Replays page, because the audio track is built where that page indexes and cuts the `.acmi`.
3. **Replay on the SITAC**: a past flight on the website's map, with a time bar and the radios.

## What exists

- **VEAF-SRS-Gateway** already has one listening connection per server, marked `Gateway`, that receives every transmission and assembles it by sender and frequency. It keeps no audio: only the transmissions in progress and the last 50, metadata only, in memory (`receiver.py`, README « Réception »). The audio arrives as Opus, 16 kHz mono, 40 ms frames, as SRS sends it.
- **Tacview** files are written on the DCS server, `Documents\Tacview\<instance>`, kept 14 days. Measured: 3.3 MB for the 75 minutes of 2026-12-17. VEAF-Servers#59 makes them reachable through the bot's `/api/v1/replays` routes, members only.
- **The SITAC** draws only the live state; nothing on the map reads the past.

## Decisions

Recommended by Claude on 2026-12-17. D1 to D3, which concern people's voices, were confirmed by David on 2026-12-18 as written: « tout ça me va très bien ».

| # | Decision | Default |
|---|---|---|
| D1 | Recording is switched on per server | On for the servers David names; off everywhere else |
| D2 | The players are told | A line in the server's message of the day and on SRS connection, and a page of the doc saying what is kept, for how long, and who can hear it |
| D3 | Retention | 30 days, then deleted; a member can have a recording of his own voice removed |
| D4 | Who hears a replay | Members of the site, once the mission has ended; never live, never the public |
| D5 | What is recorded | What is transmitted, not what each pilot heard: distance, terrain and the radio effects are not applied |
| D6 | The gateway's own messages (TTS, website radio) | Recorded too, marked as such |
| D7 | Storage | Opus as received, one file per transmission, with its metadata in an index; no silence stored |
| D8 | The clock | Each transmission keeps the real time and the mission time: the mission clock stops when the server pauses, the real one does not |

## Tickets

- [01 — Record in the gateway](tickets/01-record-in-the-gateway.md) (VEAF-SRS-Gateway)
- [02 — Replay on the SITAC](tickets/02-replay-on-the-sitac.md) (website-2026, after VEAF-Servers#59)
- [03 — Documentation](tickets/03-documentation.md)

The Tacview part is on VEAF-Servers#59, « Proposition : la radio dans le Tacview ».
