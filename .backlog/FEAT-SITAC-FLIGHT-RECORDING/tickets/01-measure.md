# 01 — Measure a real evening, with the recorder itself

Status: ✅ done — shipped, not checked in game; closed 2026-12-30 (David: production is the test), what to look for is in [untested-in-production](../../../docs/agents/untested-in-production.md)
Type: spike
Blocked by: 02 deployed, and a real evening on a recorded server

Reworked on 2026-12-19 (David: build first, the recorder measures itself): the recorder of ticket 02 logs, per recording, its size raw and compressed, the frames per view, and the time spent compressing.
After the first real evening on Privé 1, Privé 2 or Campagne:

- read those figures and write them here;
- compare the mission's cost while the lease is held all evening (D2) with an evening without it (DCS log, frame time, the server's CPU);
- tune the cadence settings of D12, or the format of D13 (a new version number; old files stay readable).

Done when: the figures are written here and the settings confirmed or changed.
