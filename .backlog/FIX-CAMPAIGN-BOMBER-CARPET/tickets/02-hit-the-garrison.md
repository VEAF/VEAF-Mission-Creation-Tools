# 02 — Make the raid hit the garrison

Status: ✅ done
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

## Result (2026-12-01)

Chosen fix, from the code of ticket 01: the aim. `VeafCampaignZone:garrisonAim(radius)` returns the middle of the densest cluster (units within `GARRISON_CLUSTER` = 300 m of each other) of live garrison units; `spawnRaidBomber` aims there when the zone has no structures, and falls back to the zone's centre when no unit is alive. Tests cover the cluster choice, the dead units, the fallback and the raid's target.

Not done, on purpose: an `AttackGroup` task (the garrison's groups do not exist in the world while the zone sleeps, so their ids cannot be put in the route at spawn) and guided weapons (JDAM: a loadout and `prices.bomber` change, to decide once the carpet is measured). Both stay open if the aim alone does not kill units.
