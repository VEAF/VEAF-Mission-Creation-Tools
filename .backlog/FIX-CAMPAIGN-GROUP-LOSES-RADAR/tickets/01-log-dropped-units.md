# 01 — Log every unit `recordPlaced` drops, with the reason

Status: ⬜ ready

`recordPlaced` (`src/scripts/veaf/veafCampaign.lua`) keeps a placed unit only if `checkPositionForUnit`, not on concrete and not on a building all hold. Today a refused unit disappears without a trace. Write one log line per dropped unit: zone, group, unit type, and which of the three tests refused it. Change nothing else in the function.

Test: Lua test in `test/lua/` with a group where one unit is on concrete, one near a building and one refused by `checkPositionForUnit`: three lines, three distinct reasons, the other units kept.

Done when: the three tests are covered, and the log of a campaign start names every unit dropped and why.
