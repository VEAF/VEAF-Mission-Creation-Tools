# 03 — SEAD salvo, then home

Status: ✅ done
Type: code (Lua runtime) + measurement

The raid's SEAD gets one attack per emitting radar of the defence zone it goes for (search and track radars), weapon ARM, `expend = "All"` (split between the radars when there are several), `groupAttack = true`, with *RTB on out of ammo* set for ARMs and a route that turns home after the push.

Done when: the route carries those tasks (tests), and the measurement shows the missiles leave together and the flight turns home.

Result: one `AttackUnit` per radar (`radarsOf`), given when the SEAD spawns; the salvo and the turn home are measured (PRD, *Measured*).
