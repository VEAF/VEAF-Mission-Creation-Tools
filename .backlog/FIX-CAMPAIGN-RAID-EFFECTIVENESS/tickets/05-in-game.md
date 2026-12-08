# 05 — In-game measurements

Status: 🧑 waiting-human — raid 5 (PRD): the climb works, but the bomber was hit by its own GBU-38, and the respawn finding behind `targetsReplaced` did not reproduce; David decides what next
Type: check (David's DCS, no pilot; everything through the bridge)

On a copy of the campaign mission carrying the bridge (`Campagne_Oronte_R60.miz`), aircraft and targets spawned on Cyprus, away from the campaign's zones; probes in `D:\dev\_VEAF\tmp\raid-checks-2026-12-08\`.

1. Runway: a BARCAP, a SEAD and a B-1B spawned on Akrotiri's runway 30 s apart: take-off times, collisions.
2. SEAD: two F/A-18C against a Kub battery: the time of each HARM's launch, where the flight goes after.
3. JDAM: a B-1B with GBU-38 against eight vehicles: releases per pass, impacts, kills, for each task tried.
4. The code of this lot loaded in the mission: a raid bought in the shop, escorted then unescorted.

Done when: the numbers are in the PRD, and any surprising DCS behaviour is in `known-limitations.yaml`.

## Left to measure (next DCS session)

Steps 1–3 done, step 4 half done: the escorted raid works (PRD, *The bought raids*); the unescorted one does not.

1. ~~Wait for David's choice on the unescorted bomber's route~~: (a), a climb point, done in the branch.
2. Load the branch's `veafCampaignOps.lua` and `veafCampaignEconomy.lua` in the running mission (probe `reload2.lua` in `D:\dev\_VEAF\tmp\raid-checks-2026-12-08\`, which keeps the state but not `effects`; then `pay.lua`).
3. Buy `bomber_alone` on Idlib (`buy2.lua`), with deadlines set before: climbing straight toward its climb point, 50 km out, never back over its field; at its altitude and armed within 8 min; release within 20 min; stop at 23 min whatever happens. Compare each position with the one before (`track.lua`, every 20 s).
4. Once armed, spawn Idlib's garrison group again (`zone:spawnGroup(1)`): `dcs.log` must show "its targets were spawned again" within 10 s, and the bomber must still release.
5. A new raid needs the last raid's aircraft gone first (`closeold.lua`, then `clear.lua`): the group names are reused per field.

