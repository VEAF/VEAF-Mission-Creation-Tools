# 01 — Targets seen by the players and the AI, and remembered

Status: ⬜ ready
Type: feature

1. Outside a campaign, compute for each side the ground targets it sees: the radar pass there is, plus the AI's visual and optical detection, plus the players' proximity (D2) with a line-of-sight test on the terrain.
2. Remember each contact per side: last known position, time last seen. A contact seen again is refreshed; one destroyed or older than the limit is forgotten; a mission restart forgets all.
3. Send with each unit, per side, how old the contact is and its last known position when it is no longer seen. Keep `detected` readable by the present bot and site: an older one shows the contact as it does today.
4. Distances and duration are settings of `veafLive`, documented.
5. Leave `radarScan` and the campaign's callers as they are (D6).

**Measure the cost**: time of a pass on the Syria Open Training (460 ground units) with 10 players. Test the distance before the terrain, spread the work over the ticks, at most one pass every `DETECTION_SECONDS`.

**Traps**: `land.isVisible` reads the terrain only, neither buildings nor trees. A point lying on the ground may hide itself: raise both ends. Measure both in DCS and add what surprises to `known-limitations.yaml`.

**Done when**, on a side's view with no AI radar around, a target shows once a helicopter comes close, stays after it left, does not follow a vehicle that moves unseen, and leaves when destroyed or after the limit. Targets behind a ridge stay hidden.
