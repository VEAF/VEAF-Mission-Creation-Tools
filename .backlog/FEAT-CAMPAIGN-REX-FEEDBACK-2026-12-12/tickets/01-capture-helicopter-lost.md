# 01 — A bought capture helicopter dies at once, and no other can be bought

Status: ⬜ ready

Rex, 2026-12-12: « les hélicos de capture ne fonctionnent pas, on en a spawné un, il est mort direct, et après, impossible d'en spawner un nouveau, aucun message après le message de décès du premier ».

Two defects:
1. The helicopter dies right after its spawn. Find why in the Campagne server's DCS log of 2026-12-12 evening (file `dcs-20261213-091328.log`, copied on 2026-12-13 to `D:\dev\_VEAF\tmp\logs\campagne-2026-12-12\` on David's PC with the 08/12 log, the live log and `debrief.log`; grep `capture`, `sendHelicopter`, the death event): spawned inside a zone's air defence, on an obstacle, in the air at the wrong height?
2. After its death, buying another one does nothing and says nothing. `veafCampaignOps.sendHelicopter(…, "capture")` (called from `veafCampaignEconomy.lua` around line 946) likely keeps the dead helicopter as « underway » for the zone. A dead helicopter must free its slot, and a refused purchase must always say why (and not take the credits).

Done when: the log shows the cause of the death, a test covers « helicopter dies → a new one can be bought », and a refused purchase sends its reason to the buyer.
