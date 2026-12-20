# FIX-CAMPAIGN-DIRECTED-FOLLOWUPS — four defects the simulator found while writing the Israel campaign

Status: 🔄 in-progress

Origin: the `campaign.yaml` of the Israel campaign (FEAT-CAMPAIGN-CHAINED-MISSIONS ticket 06), written on 2026-12-20 after FEAT-CAMPAIGN-DIRECTED-OBJECTIVES (#1540) and run for 9 game hours with 3 seeds in the simulator. Four defects showed; the campaign file works around two of them by switching red bombers off. David chose option (b) for ticket 03 on 2026-12-20 (« Oui, option (b) »).
The campaign file: `D:\dev\_VEAF\tmp\campagne-israel\campaign.yaml` (outside the repo); the scenario note `campagne-israel-missions-enchainees.md` in the control session's shared notes folder, section « Le `campaign.yaml` écrit ».

## Tickets

| # | Ticket | Status |
|---|---|---|
| 01 | [A red raid never targets a civilian site](tickets/01-raid-spares-civilian-sites.md) | ✅ |
| 02 | [A red raid can leave when its price plus the reserve reaches the air ceiling](tickets/02-raid-affordable-under-the-ceiling.md) | ✅ |
| 03 | [A failed objective is counted as failed, it does not end the persistent campaign](tickets/03-failed-objective-does-not-end-the-campaign.md) | ✅ |
| 04 | [A directed attack stops once its objective is settled](tickets/04-directed-attack-stops-when-settled.md) | ✅ |

One branch, one PR. The rule on every automatic sortie (PRD of FEAT-CAMPAIGN-DIRECTED-OBJECTIVES) still applies.

Done when: the four tickets are in; the Israel campaign file switches red bombers back on and restores `intercept_raids`, and the simulator runs clean on it.
