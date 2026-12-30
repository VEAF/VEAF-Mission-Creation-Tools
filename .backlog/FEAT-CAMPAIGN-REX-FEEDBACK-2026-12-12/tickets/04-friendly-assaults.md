# 04 — Friendly assault convoys that leave on their own and need the players

Status: ✅ done — shipped, not checked in game; what to look for is in [untested-in-production](../../../docs/agents/untested-in-production.md)

Approved by David, 2026-12-14.

Rex, 2026-12-12: « on pourrait forcer le dynamisme un peu plus, pourquoi ne pas avoir des convois bleus qui partent de nos objectifs pour attaquer les bases ennemies, et du coup on doit les supporter », then « on y a accès dans la boutique oui, mais on n'a pas vraiment tendance à s'en servir ».

What exists: the campaign already plans automatic assaults for the sides listed in `attacks`; Oronte's `campaign.yaml` (in `D:\dev\_VEAF\tmp\dynamic-syria`) has `attacks: [red]` (line 111). The players can buy an assault in the shop, and rarely do.

1. First step, no code: try `attacks: [red, blue]` on Oronte, on the local server, and measure how often a blue convoy leaves and how far it gets without help.
2. If it works, say it in the campaign doc as a campaign setting, and propose it as the default for new campaigns.
3. The players must know a friendly convoy left and needs cover: the same message and SITAC line as an enemy one (with the reminder of FIX-CAMPAIGN-CONVOY-INTEL-REMINDER), plus a campaign task « escort the convoy to X » (task board of `veafCampaignEconomy.lua`).

Done when: a blue convoy leaves on its own, the players are told, and an escort task appears; tests cover the task.

Bound by the « Constraint on every automatic sortie » of the [PRD](../PRD.md): back-off on failures, a budget per hour, a reserve, one at a time.

## Built (2026-12-30)

- The players' side listed in `attacks` sends its assaults through `veafCampaignEvents.sendAssault`: priced before it leaves, held by the hour's budget and the reserve of its ground stock, a target given up after two losses. An assault on a neutral zone waits for points instead of being lost.
- An `escort` task (300 credits), its mark on the convoy; a reminder to a pilot who takes a slot; a message when the convoy is `intel_close_km` from its target. The SITAC already showed the side's own convoys and their axis; the task joins them there. A bought assault has no such task: its reward would pay its price back.
- Point 1, the trial on the local server, was not run (nobody flies for checks any more). So the runtime default and the starter `campaign.yaml` stay `attacks: [red]`, the starter with a comment saying how to turn it on: making it the default for new campaigns is still to be decided.
