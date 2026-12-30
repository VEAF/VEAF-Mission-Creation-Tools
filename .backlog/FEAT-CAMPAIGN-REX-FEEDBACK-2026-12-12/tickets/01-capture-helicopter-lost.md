# 01 — A bought capture helicopter dies at once, and no other can be bought

Status: ✅ done — shipped, not checked in game; closed 2026-12-30 (David: production is the test), what to look for is in [untested-in-production](../../../docs/agents/untested-in-production.md)

Rex, 2026-12-12: « les hélicos de capture ne fonctionnent pas, on en a spawné un, il est mort direct, et après, impossible d'en spawner un nouveau, aucun message après le message de décès du premier ».

Two defects:
1. The helicopter dies right after its spawn. Find why in the Campagne server's DCS log of 2026-12-12 evening (file `dcs-20261213-091328.log`, copied on 2026-12-13 to `D:\dev\_VEAF\tmp\logs\campagne-2026-12-12\` on David's PC with the 08/12 log, the live log and `debrief.log`; grep `capture`, `sendHelicopter`, the death event): spawned inside a zone's air defence, on an obstacle, in the air at the wrong height?
2. After its death, buying another one does nothing and says nothing. `veafCampaignOps.sendHelicopter(…, "capture")` (called from `veafCampaignEconomy.lua` around line 946) likely keeps the dead helicopter as « underway » for the zone. A dead helicopter must free its slot, and a refused purchase must always say why (and not take the credits).

Done when: the log shows the cause of the death, a test covers « helicopter dies → a new one can be bought », and a refused purchase sends its reason to the buyer.

## Findings (2026-12-13)

The death, in `dcs-20261213-091328.log` (2026-12-12): the UH-1H `blue supply Bassel Al-Assad` spawned at 20:42:16 near the centre of Jisr al-Shughur, took off at 20:42:52, `ai abort mission` at 20:42:57; at 20:43:01 the follower found no live unit and wrote "gone: the group no longer exists" — wrong, the unit was still in the world: `eject` at 20:43:07, `engine shutdown` at 20:43:47, `crash` at 20:45:10.
No `shot`, `hit` or `kill` names it.
It was damaged at its take-off by something the log does not say (a building, a tree, a power line?): recorded as `ai-helicopter-lost-at-take-off-no-hit` in the known limitations.

The block: the code never kept the dead helicopter as under way, and a shop purchase does not look at the helicopters under way at all (a test now proves a second one can be bought).
The log holds no second `capture` purchase and no Lua error after 20:43; a refused purchase was told on screen but never logged, so the log cannot say whether Rex's next click was refused or never reached the shop.

Done:
- a bought helicopter lost before it got 5 km from its start (`veafCampaignOps.HELICOPTER_REFUND_RADIUS`) gives its credits back once, as a bought flight that never took off (FIX-CAMPAIGN-BOUGHT-FLIGHT-STUCK);
- every refused purchase is logged with its reason;
- a lost helicopter's log line says what DCS still answers of it (unit still in the world, life, in the air, distance from its start).

Left, in game (local check on David's DCS, through the bridge):
- buy a capture helicopter from Jisr al-Shughur toward Bassel Al-Assad on Oronte, deadline 2 min of game time after the spawn: it must have left the ground and be more than 1 km away; otherwise read its life and its position, and look at what stands around its take-off point;
- buy a second one right after: the menu must answer (bought, or refused with its reason).
