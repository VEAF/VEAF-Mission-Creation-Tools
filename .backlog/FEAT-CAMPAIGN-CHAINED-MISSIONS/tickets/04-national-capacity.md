# 04 — National capacity and the starting stock

Status: ⬜ ready

An economy that crosses the missions.

- The registry (ticket 02) carries the **national capacity** of each side: the sum of the production of every factory of the campaign, including those of past sectors.
- At every `campaign next`, `resources.start` and `background_per_hour` of the opposing side are **computed** from the remaining capacity (for example proportional, with a floor).
- Safeguards: **one factory per mission at least** and an economy **floor**, so a mission stays playable if the players destroyed nothing.
- The economy simulator of the documentation is used to tune the curve. Difficulty rising with depth is set elsewhere (garrison classes, number of SAMs, airfields): it is sector design, not code.

Done when: destroying a factory in mission N lowers the enemy's starting stock in N+1 by a documented rule, the floor holds when nothing was destroyed, and the simulator reproduces the computed values; tests cover the formula, the floor and the registry round trip.
