# 04 — The icon lights up on IDENT

Status: ✅ done — shipped, not checked in game; closed 2026-12-30 (David: production is the test), what to look for is in [untested-in-production](../../../docs/agents/untested-in-production.md)
Type: feature
Repository: `VEAF/website-2026`, campaign map.

Stops if ticket 15 found that SRS does not publish the IFF.

## What

1. In real time, an aircraft whose live entry has `ident: true` is highlighted on the map (a pulsing ring), for the controller and the game master.
2. The highlight lasts as long as the IDENT state, and at least 5 s, so a short IDENT is not missed between two refreshes.
3. The mode 3 code shows in the contact's data block (the « transpondeur » field of ticket 05) and in the contact card.

## Done when

Frontend tests on the highlight (on, minimum time, off) and on the code shown; checked on veaf.org: a pilot presses IDENT, his icon pulses.
