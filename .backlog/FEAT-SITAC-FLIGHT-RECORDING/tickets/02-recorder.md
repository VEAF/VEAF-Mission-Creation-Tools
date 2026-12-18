# 02 — The recorder

Status: ⬜ ready
Type: feature
Blocked by: 01

In the site's backend: the per-server switch (D1), the lease held while players are on the server (D2), the frames and the SITAC's object changes written as decided by ticket 01 (D3, D4, D5), the index in the database (server, mission, start and end, size), the 30-day purge (D6), the free-space floor (D10).
The recorder reuses the frame fetched for the viewers (D9).

Done when: tests cover the switch, a flight that starts and ends with the players, a backend restart in the middle of a flight (the file is closed and a new one opens, nothing is lost but the restart's gap), the purge, the floor; a real evening recorded on Privé 1, its size written here.
