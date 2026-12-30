# FEAT-CAMPAIGN-DIRECTED-OBJECTIVES — red attacks a chosen target, and the objectives that need it: humanitarian convoy, refugee camp, zone interdiction

Status: ✅ done — shipped, not checked in game; closed 2026-12-30 (David: production is the test), what to look for is in [untested-in-production](../../docs/agents/untested-in-production.md)

Status before it closed: merged in #1540; ticket 02 waits for the local check in DCS (UN country 82, death of a declared static)

Origin: David, 2026-12-20. The Israel campaign becomes one persistent mission (FEAT-CAMPAIGN-CHAINED-MISSIONS ticket 06) and keeps « tous les trucs originaux (défense de convoi humanitaire, de camp de réfugiés, interdiction militaire d'une zone, etc.) ». This lot takes over ticket 07 of that lot and adds the two small objectives the campaign needs to replace objectives it cannot measure. Go given by David on 2026-12-20 (« go »).
The costing behind it is in the scenario note, section « Ticket 07 : ce que coûtent les objectifs originaux » (`C:\Users\David\AppData\Local\Claude-Data\claude_pzs8sxrjxfjjc\side-session-notes\local_06b1030f-b147-4d5e-b50b-be751b926954\campagne-israel-missions-enchainees.md`).

## Why a common brick first

Today red picks its own target: an assault convoy toward the weakest undefended blue zone, a CAS strike on the zone with most units. A refugee camp nobody attacks is defended by default, and a convoy nobody ambushes is escorted by default. Ticket 01 lets a campaign aim a red attack at a chosen target; tickets 02 to 04 use it.

## Tickets

| # | Ticket | Size |
|---|---|---|
| 01 | [A red attack aimed at a chosen target](tickets/01-directed-attack.md) | medium |
| 02 | [Escort a humanitarian convoy](tickets/02-humanitarian-convoy.md) | medium |
| 03 | [Defend a refugee camp or a hospital](tickets/03-civilian-site.md) | small |
| 04 | [Military interdiction of a zone](tickets/04-zone-interdiction.md) | small |
| 05 | [Destroy a named group: `destroy_group`](tickets/05-destroy-group.md) | small |
| 06 | [Hold a zone for N minutes](tickets/06-hold-for.md) | small |

One branch, one PR. VMCT only (`veafCampaign*.lua`, `campaign_manager` validation, `doc/`), plus the SITAC fields an objective needs if any (say so in the PR).

## Rule on every automatic sortie (David, 2026-12-13)

A directed attack is an automatic sortie: it must never drain the stocks in a loop. Budget per hour, a reserve kept, back-off after failures (`recordFailure`), one at a time per target, a log line per sortie and per refusal, and a worst-case test (every sortie lost at once, several simulated hours, the stock never under its reserve). Same rule as [FEAT-CAMPAIGN-REX-FEEDBACK-2026-12-12](../FEAT-CAMPAIGN-REX-FEEDBACK-2026-12-12/PRD.md).

## Out of scope

- Shooting down a red AWACS, a bridge of the scenery, CSAR: left out by the costing (2026-12-20).
- Writing the Israel campaign itself: ticket 06 of FEAT-CAMPAIGN-CHAINED-MISSIONS, after this lot.
