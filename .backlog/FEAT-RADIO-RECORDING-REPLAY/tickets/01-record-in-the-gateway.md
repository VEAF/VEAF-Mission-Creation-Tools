# 01 — Record in the gateway

Status: ⬜ ready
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
