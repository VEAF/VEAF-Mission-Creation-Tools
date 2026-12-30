# 05 — Events: a JTAC on an objective, a convoy calling for support

Status: ✅ done — shipped, not checked in game; what to look for is in [untested-in-production](../../../docs/agents/untested-in-production.md)

Approved by David, 2026-12-14: the proposal below as written (both events, only while players are in the air, reward and penalty).

Rex, 2026-12-12: « en plus du menu, on pourrait avoir des événements, genre un JTAC qui spawn sur un objectif, genre un convoi d'assaut qui demande du soutien (quand on est là). Si on ne l'aide pas, on perd des points. »

Related: [FEAT-CONVOY-UNDER-FIRE](../../FEAT-CONVOY-UNDER-FIRE/PRD.md) (a convoy under fire calls for CAS and falls back, waiting for its in-game check), [FEAT-CAMPAIGN-SITAC-GAME-MASTER](../../FEAT-CAMPAIGN-SITAC-GAME-MASTER/PRD.md) (tasks posted by hand).

Proposal, approved by David on 2026-12-14:
- only while players are in the air;
- a « call for support » task when a friendly convoy is under fire (FEAT-CONVOY-UNDER-FIRE gives the trigger), with a reward if it survives and a penalty (credits) if it is destroyed;
- a JTAC that appears near an objective the players attack, as a campaign event, at most one at a time.

Done when: David has chosen which events; each chosen one has its trigger, its message, its reward and penalty, and its tests.

Bound by the « Constraint on every automatic sortie » of the [PRD](../PRD.md): back-off on failures, a budget per hour, a reserve, one at a time.

## Built (2026-12-30)

- **Support**: a friendly convoy, assault or supply, bought or not, that fires or is fired at while a player flies posts a `support` task, once per convoy. 200 credits when it arrives or nothing is fired for `retire_quiet_seconds`; `events.support_penalty` (150) credits lost when it is destroyed, nothing if no player flies any more.
- **JTAC**: the enemy zone that last lost a unit or a building, with a player flying within `events.jtac_range`, gets the shop's MQ-9 on laser code 1687, for `events.jtac_seconds`; one at a time, then `events.jtac_cooldown_seconds`. Paid from the air stock within the constraint. It is the help itself, so it has neither reward nor penalty.
- Every figure is an estimate, to tune.
