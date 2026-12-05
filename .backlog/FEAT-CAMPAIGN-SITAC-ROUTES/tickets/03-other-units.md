# 03 — Route of other displayed units

Status: 🚫 wontfix
Type: feature

The bonus asked for the route plan of any other unit the sitac draws. Of the units the block carries: players (out by decision: their plan is not what they fly), ejected pilots (no plan), zones (static), and the assault convoys, which already carry `from` / `to` (the zones they link; the path between is the road network, not a plan stored in the mission). The only AI aircraft with a Mission Editor plan worth drawing are the support aircraft, done in 02. Runtime-spawned AI (CAP, strikes, bombers) have no editor route: their plan is built at spawn and not read back.

Reopen if the control session wants the strike and CAP legs: they would have to be recorded at spawn.
