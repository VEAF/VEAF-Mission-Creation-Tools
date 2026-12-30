# 04 — National capacity and the starting stock

Status: ✅ done — shipped, not checked in game; closed 2026-12-30 (David: production is the test), what to look for is in [untested-in-production](../../../docs/agents/untested-in-production.md)

An economy that crosses the missions.

- The registry (ticket 02) carries the **national capacity** of each side: the sum of the production of every factory of the campaign, including those of past sectors.
- At every `campaign next`, `resources.start` and `background_per_hour` of the opposing side are **computed** from the remaining capacity (for example proportional, with a floor).
- Safeguards: **one factory per mission at least** and an economy **floor**, so a mission stays playable if the players destroyed nothing.
- The economy simulator of the documentation is used to tune the curve. Difficulty rising with depth is set elsewhere (garrison classes, number of SAMs, airfields): it is sector design, not code.

Done when: destroying a factory in mission N lowers the enemy's starting stock in N+1 by a documented rule, the floor holds when nothing was destroyed, and the simulator reproduces the computed values; tests cover the formula, the floor and the registry round trip.

Implemented 2026-12-06. Decisions: `campaign_manager/national_economy.py` computes, at each `campaign next` of a chained campaign, the enemy's `start` and `background_per_hour` from the registry (documented rule: capacity `b + p×F`, remaining `b + p×(F−D)`, target = max(remaining, `economy.floor` × capacity), default floor 30%); the starting stock is the declared one scaled by target ÷ capacity; the background carries the nation's factories outside the mission, since the runtime adds the mission's own. The runtime reads both per side (`veafCampaign.sideSetting`), the players' side keeps the declared values. One enemy factory per mission at least is a `campaign validate` error. **Reading to confirm**: the ticket says "the floor holds when nothing was destroyed"; with nothing destroyed the economy is the declared one (the floor never bites); the floor holds when most of the nation was destroyed. **Not done**: the economy simulator of the documentation was not used to tune the curve (the 30% floor and the proportional rule are untuned); the 3 defaults mirrored in Python are pinned to the Lua by a test.

Flight check: play two chained missions, destroy a factory in the first, and check the enemy's stock and hourly production at the start of the second (F10 situation report) against the line `campaign next` printed.
