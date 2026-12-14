# 04 — Friendly assault convoys that leave on their own and need the players

Status: ⬜ ready

Approved by David, 2026-12-14.

Rex, 2026-12-12: « on pourrait forcer le dynamisme un peu plus, pourquoi ne pas avoir des convois bleus qui partent de nos objectifs pour attaquer les bases ennemies, et du coup on doit les supporter », then « on y a accès dans la boutique oui, mais on n'a pas vraiment tendance à s'en servir ».

What exists: the campaign already plans automatic assaults for the sides listed in `attacks`; Oronte's `campaign.yaml` (in `D:\dev\_VEAF\tmp\dynamic-syria`) has `attacks: [red]` (line 111). The players can buy an assault in the shop, and rarely do.

1. First step, no code: try `attacks: [red, blue]` on Oronte, on the local server, and measure how often a blue convoy leaves and how far it gets without help.
2. If it works, say it in the campaign doc as a campaign setting, and propose it as the default for new campaigns.
3. The players must know a friendly convoy left and needs cover: the same message and SITAC line as an enemy one (with the reminder of FIX-CAMPAIGN-CONVOY-INTEL-REMINDER), plus a campaign task « escort the convoy to X » (task board of `veafCampaignEconomy.lua`).

Done when: a blue convoy leaves on its own, the players are told, and an escort task appears; tests cover the task.

Bound by the « Constraint on every automatic sortie » of the [PRD](../PRD.md): back-off on failures, a budget per hour, a reserve, one at a time.
