# 02 — Runway take-off, flights staggered

Status: ✅ done
Type: code (Lua runtime) + measurement

A raid's flights start on the runway (`From Runway`), never on the parking, one flight every `RAID_STAGGER` seconds in the package's order (BARCAP, SEAD, bomber). The spacing is measured in game (ticket 05) with the B-1B, the largest aircraft of the package.

Done when: the raid's flights are spawned on the runway one after the other, tests cover the order and the spacing, and the measurement shows no collision and the take-off times.

Result: the bomber spawns first, then escort, SEAD and BARCAP `RAID_STAGGER` (30 s) apart; DCS queues them on the runway itself (PRD, *Measured*).
