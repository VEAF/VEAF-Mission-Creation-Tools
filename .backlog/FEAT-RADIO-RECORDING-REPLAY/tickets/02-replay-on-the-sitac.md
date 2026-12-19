# 02 — Replay on the SITAC

Status: ✅ done — delivered by FEAT-SITAC-FLIGHT-RECORDING (tickets 03 and 10, website-2026#337, #342)
Type: feature
Repository: VEAF/website-2026
Blocked by: 01, and for the positions FEAT-SITAC-FLIGHT-RECORDING (ticket 02) or VEAF-Servers#59, whichever comes first (FEAT-SITAC-FLIGHT-RECORDING D8): one player for both, built by ticket 03 of FEAT-SITAC-FLIGHT-RECORDING

A recorded flight opens on the SITAC in replay mode:

- the positions come from the flight's Tacview, through the Replays routes of #59;
- a time bar, play and pause, speed ×1 ×2 ×4, and a jump to a time;
- the transmissions as a list along the bar; a click jumps there and plays it; the aircraft that speaks lights up, as live;
- a choice of the frequencies to hear.

Who sees it: D4. The replay shows both sides and every frequency.

Done when: front tests cover the bar, the jumps and the sync of the audio with the positions; the backend tests cover the access rule; checked on the flight of a real evening.
