# 03 — The replay on the SITAC

Status: ✅ done — VEAF/website-2026#337, deployed 2026-12-19
Type: feature
Blocked by: 02

A saved recording, or the buffer for `ROLE_SITAC_BUFFER`, opens on the SITAC in replay mode: a time bar, play and pause, speed ×1 ×2 ×4 ×8, a jump to a time, the view chosen (D9).
The map shows the frame of that moment and the SITAC's objects as they were then; the radio plays along, the aircraft that speaks lights up as live. For the buffer, the radio comes straight from the SRS gateway (D14a); for a saved recording, from its own copy.
From the buffer: mark a start and an end while watching, then save that selection (D4).
This is the player of ticket 02 of FEAT-RADIO-RECORDING-REPLAY: build it once, for both lots.

Done when: front tests cover the bar, the jumps, the change of view and the audio sync; backend tests cover the access rules; a real evening replayed.
