# 01 — Record in the gateway

Status: 🔄 in-progress — VEAF/VEAF-SRS-Gateway#11 open, not merged, not deployed
Type: feature
Repository: VEAF/VEAF-SRS-Gateway

The listening connection writes each finished transmission: the Opus frames as received, and in an index its server, frequency and modulation, coalition, sender (SRS name and, when SRS gives it, the DCS unit), start and end in real time, and the mission time (D8).
Only on the servers D1 switches on (`[[servers]]`, `record = true`).
Deletion after the retention of D3, by a periodic sweep.

An HTTP route, with the site's key, lists the transmissions of a server over a period, and serves one transmission's audio, or a mix of a period as Ogg Opus.
The README's sentence « ne garde aucun audio » changes with it.

Watch:

- **Disk.** Measure the size of an evening's flight on docker2, and the free space there.
- **Load.** The listening connection must not fall behind when it writes: measure with the load spike `spikes/s4_reception_load`.

Done when: tests cover writing, the index, the per-server switch, the sweep and the two routes; an evening's size is written here.

## Done (2026-12-18, VEAF/VEAF-SRS-Gateway#11)

- `record = true` per `[[servers]]` block, off by default; with no recorded server, no recorder exists and nothing is written. `[recording]` sets the folder, the retention, the API clients that read and delete (`site`), and the limits.
- One `.rec` file per transmission (the Opus frames as received, placed by packet number) and one SQLite index row; written by a thread of its own, so the listening connection never waits for the disk.
- The gateway's messages (`kind` = `gateway`) and the website radio (`web`, recorded when the gateway sends it, with the member id) are recorded too (D6).
- Routes, site key only: `GET /recordings` (a period), `GET /recordings/{id}/audio` (Ogg Opus), `GET /recordings/mix` (a period mixed, Ogg Opus, one mix at a time), `POST /recordings/delete` (a person's voice, by SRS name or member id, or by ids). Hourly sweep beyond 30 days.
- **Mission time (D8)**: SRS does not know it. The gateway takes it from the bot, `PUT /recordings/clock` (mission time, paused), and keeps it at the start of each transmission; `null` without a report in the last 5 minutes. The bot's `srsgateway` plugin does not send it yet: a follow-up in VEAF-DCSServerBot.

### Size and load

- Measured: about 81 bytes of Opus per 40 ms frame (S1), 836 KB on disk for 679 KB of Opus with the framing and the index (spike S4), so **about 10 MB per hour of speech**.
- An evening of 3 hours with about fifteen pilots speaks for about one hour, all frequencies together: **about 10 MB per evening and per recorded server** (estimate, not measured on a real flight). docker2 had 11 GB free out of 48 on 2026-12-18. Writing stops under 1 GB free.
- Load (`spikes/s4_reception_load/load_rx.py`, David's PC): 10 simultaneous speakers, 0.42 % of a core without recording, 0.47 % with it; 30 speakers, 0.94 % then 1.62 %. No packet lost.
- A mix of 3 hours holding 30 minutes of speech takes 13 s of CPU (David's PC), probably twice that on docker2.
