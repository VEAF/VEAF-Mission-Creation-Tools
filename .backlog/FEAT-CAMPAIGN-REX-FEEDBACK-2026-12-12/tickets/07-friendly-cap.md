# 07 — A friendly CAP that goes up on its own

Status: ⬜ ready

Rex, 2026-12-13: « pareil pour de la CAP, ou une BARCAP, je ne sais pas, mais déployer ça automatiquement plutôt que de passer par le menu pour rendre ça plus dynamique, pourquoi pas ».

What exists: the enemy side keeps its CAP up on its own (`veafCampaignOps.lua`, `wantedCaps()` against `flightsUp(side, "cap")`, paid from its stock by `paidSortie`). The players' side gets a CAP only when a player buys it in the shop. Automatic assaults and supply already have a per-side list in the campaign settings (`attacks: [red]`, `supply: [red]` in Oronte's `campaign.yaml`); the CAP has none.

Proposal:
- a `cap: [red]` list, like `attacks` and `supply`, so a campaign can add `blue`; the default keeps today's behaviour (red only);
- a friendly CAP paid from the side's stock, not from the players' credits, placed as a BARCAP between the front and the friendly airfields;
- the players told when it goes up and where it orbits (message + SITAC), and how to call it (the same as a bought one).

Done when: with `cap: [red, blue]` a friendly CAP goes up on its own and is replaced when lost, with the stock paying for it; tests cover the setting and the payment; the campaign doc lists the setting.

Bound by the « Constraint on every automatic sortie » of the [PRD](../PRD.md): back-off on failures, a budget per hour, a reserve, one at a time.
