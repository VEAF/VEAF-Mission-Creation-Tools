# 02 — Make the raid hit the garrison

Status: ⬜ ready
Type: fix

## Read

The campaign counts a zone's damage by the deaths of its units, so a raid that kills nothing does nothing.
Rex asks for guided weapons (JDAM) that hit what is on the ground.

## To do

- After ticket 01, pick the fix that follows from its measurement. Candidates: a tighter carpet on the zone's centre of mass; an attack task on the garrison's groups (the AI picks a weapon and a target per unit); guided weapons in the bomber's loadout (the price of the raid, `prices.bomber`, follows).
- First, a failing test on the pure part (target choice, loadout, price).
- A raid that kills nothing says so in the log, so the next evening shows it without Tacview.
- Docs: the campaign page where the bombers are described. CHANGELOG entry.

## Done when

A bomber raid on a garrisoned zone kills units of its garrison; with tests.

## Flight check

On the Campagne server: a bought raid kills garrison units, and the log counts them.
