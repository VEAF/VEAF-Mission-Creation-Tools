# 01 — Measure the live feed's cost on a full server

Status: 🔄 in-progress

Repository: VMCT (measurement only, no code shipped).

The feed sends every player's aircraft each `realtime.players_seconds` (1 s) and passes over the ground units in batches, only while a lease is open (someone watches).
An Open Training mission has far more units than the campaign, and 30 players or more.

1. On the local server, load the busiest Open Training mission (most groups) with the feed running, using the campaign's functions as they are: time `livePlayers`, `liveAircraft` and one ground pass (`os.clock` around each, in the mission environment), and the size of one `campaignLivePlayers` message.
2. Repeat with the lease closed: it must cost nothing.
3. Write the numbers here, and the batch size and periods the module of ticket 02 should start with.

Done when: the numbers are written, with the mission, the unit count and the DCS version. Deadline in game: 20 min of game time.
