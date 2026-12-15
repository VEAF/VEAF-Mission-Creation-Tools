# 01 — Measure the live feed's cost on a full server

Status: ✅ done (2026-12-15)

Repository: VMCT (measurement only, no code shipped).

The feed sends every player's aircraft each `realtime.players_seconds` (1 s) and passes over the ground units in batches, only while a lease is open (someone watches).
An Open Training mission has far more units than the campaign, and 30 players or more.

1. On the local server, load the busiest Open Training mission (most groups) with the feed running, using the campaign's functions as they are: time `livePlayers`, `liveAircraft` and one ground pass (`os.clock` around each, in the mission environment), and the size of one `campaignLivePlayers` message.
2. Repeat with the lease closed: it must cost nothing.
3. Write the numbers here, and the batch size and periods the module of ticket 02 should start with.

Done when: the numbers are written, with the mission, the unit count and the DCS version. Deadline in game: 20 min of game time.

## Results (2026-12-15)

**Setup.** DCS 2.9.33.31054, dedicated server (`--server --norender`, profile `DCS.sitaclive`) on DAVID-BUREAU (8 cores, 16 threads).
Mission: Open Training Caucasus v6 (`VEAF_OpenTraining_Caucasus_ICAO_UGTB_20261215.miz`, VMCT 6.43.0), the busiest of the nine: 750 units and 578 groups in the mission table, 209 client slots.
The script [measure/sitac-measure.lua](../measure/sitac-measure.lua) was appended to the build's `veaf-scripts.lua`, ran in the mission environment (`os.clock`, unsanitised on this machine) and wrote its numbers to `dcs.log` (`SITACMEASURE`).
Sending is the bot's own: `net.lua2json`, then one UDP datagram on the loopback.

**Limits of the measure.**
`os.clock` ticks by the millisecond on Windows: a single reading is ±1 ms, so the players were timed over 10 runs and the ground per pass.
No human joined: 30 and 60 « players » are the mission's active AI aircraft dressed up (`getPlayerName` answers), read by the campaign's own `livePlayers`.
The ground pass is the one ticket 02 needs: `coalition.getGroups` for both sides, ground and ships, activated groups only, each unit through the campaign's `sitacUnitRecordOf` and `sitacUnitOf`.

**Units.** At start: 557 units in `coalition.getGroups`, 413 alive and activated, of which 385 ground units and ships.
With the 26 combat zones activated: 980 units, 836 activated, **810 ground units and ships** (red ground 90 → 489).
Red aircraft: 116 units listed, 7 activated — late-activated groups are listed by `coalition.getGroups` (a known trap): the module must filter on `isActive`.

| Measure | 385 ground units | 810 ground units |
|---|---|---|
| `livePlayers`, 30 players | 1.9 ms (0.06 ms each) | 0.7 ms (0.02 ms each) |
| `livePlayers`, 60 players | 1.1 ms | 1.4 ms (0.02 ms each) |
| `liveAircraft` (7 red AI aircraft) | 0.2 to 0.3 ms | 0.3 to 0.4 ms |
| radar pass (`radarDetectedNames`, 28-29 groups asked) | ≤ 1 ms | ≤ 1 ms |
| `campaignLivePlayers` message, 30 / 60 players | 11.5 KB / 21.0 KB | 11.6 KB / 21.0 KB |
| ground pass, batch 50: total, worst batch | 6 ms, 1 ms (8 batches) | 14 ms, 1 ms (17 batches) |
| ground pass, batch 100: total, worst batch | 5 ms, 2 ms (4 batches) | 69 ms, **16 ms** (9 batches) |
| ground message, batch 50 / 100 | 15.9 KB / 30.8 KB | 15.8 KB / 31.2 KB |
| one ground pass, all batches | 117 KB | 247 KB |

About 300 bytes per ground unit and 350 per player, once in JSON. A batch of 50 or 100 stays one UDP datagram (65 000 bytes).
The 16 ms batch at 100 is a single outlier (likely a garbage collection); at 50 no batch went over 1 ms.

**Lease.** A 20 s lease ran the real campaign loop: 19 `campaignLivePlayers` in 19 s and 7 `campaignLiveUnits`, **all empty** — the campaign's ground pass reads its own zones (`sitacUnitRefs`), and an Open Training has none: this is what ticket 02 fixes.
Lease run out: the loop stopped (`realtimeLoop` nil), and no message of the feed in the next 60 s (one message of another module, `radioPresets`).
With no lease, no function of the feed is scheduled: nothing runs.

**What ticket 02 starts with.**
- Players every 1 s, ground pass every 3 s, ground batches of **50** every 0.1 s: the campaign's settings, kept.
- Worst case measured (810 ground units, 60 players): about 1.5 ms of Lua per second for the players and 14 ms per 3 s for the ground, **≈ 6 ms of Lua per second** of lease, in slices of 1 ms at most.
- Bandwidth toward the bot at that load: ≈ 21 KB/s for the players and ≈ 82 KB/s for the ground (247 KB every 3 s).
- The lease stays the only switch; no batching of the players' message (21 KB at 60 players, one datagram).
