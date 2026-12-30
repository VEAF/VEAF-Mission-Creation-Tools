# 03 — The website draws weapons in flight and the impacts layer

Status: ✅ done — shipped, not checked in game; closed 2026-12-30 (David: production is the test), what to look for is in [untested-in-production](../../../docs/agents/untested-in-production.md)

In real time, each weapon is a small icon by category (missile, bomb, rocket salvo) coloured by side, with a trail of its last few positions, gone when it leaves the list.
An « Impacts » layer, game master only and hideable, draws each impact with a popup: weapon, shooter, time, target hit, salvo count.

Done when: the game master sees a missile fly and its impact stay after the real-time switch is off; a pilot sees neither.
