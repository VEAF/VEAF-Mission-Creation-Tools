# 02 — The recorder

Status: ⬜ ready
Type: feature
Blocked by: 01

In the site's backend: the per-server switch (D1), start and stop by a member, the automatic stop and the schedules (D2–D2c), the lease held while the recorder runs, the frames and the SITAC's object changes written as decided by ticket 01 (D3, D4, D5), the index in the database (server, mission, start and end, size), the 30-day purge (D6), the free-space floor (D10).
The recorder reuses the frame fetched for the viewers (D9).

In the SITAC: the start and stop button, the schedules, the red dot (D2d).

Done when: tests cover the switch, a start and a stop by hand, the stop 30 min after the starter left (and when the starter was never there), a schedule that starts and ends, two schedules that overlap, the access rule, a backend restart in the middle of a flight (the file is closed and a new one opens, nothing is lost but the restart's gap), the purge, the floor; a real evening recorded on Privé 1, its size written here.
