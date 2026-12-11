# FEAT-CAMPAIGN-GAME-MASTER-TASKS — the game master posts tasks on the campaign board: attack, defend, and free tasks

Status: ⬜ ready

Origin: David, 2026-12-11: « le joueur Game Master devrait pouvoir créer des "missions" comme la campagne (attaquer truc, défendre machin, etc.) », then « a+b ».

## What exists

The campaign's **task board** (`veafCampaignEconomy`, « Task board (ticket 07) »):
- `candidateTasks` posts, from the situation, `intercept` (an enemy raid out), `attack` (the weakest enemy zone on the front), `capture` (a neutral zone we border), `resupply` (our most damaged zone), `air` (air superiority); `refreshTasks` fills `tasks.count` places;
- `post` gives a task its reward (`tasks.rewards`, else `REWARDS`), an F10 mark for the players' side, and an announcement;
- `taskState` judges each kind « done » or « withdrawn », and the board pays and closes it.
The game master cannot post one, and there is no « defend » kind.

The game master's slot has no group, so he sees no `USAGE_ForGroup` radio menu: in game, his channel is the F10 **marker command**.

## Decisions (David, 2026-12-11: a + b)

- **a. The game master posts tasks of the existing kinds**, on the zone he names, with the reward he sets (else the kind's default). A new kind **`defend`**: hold a friendly zone for a duration, or until the enemy assault convoy heading for it is destroyed; done when that happens with the zone still ours, withdrawn if it falls.
- **b. Free tasks**: a target that is a group or a point, not only a zone (« détruire ce convoi », « escorter ce ravitailleur »), with a text he writes. When the mission can judge it (the target group destroyed), it closes and pays alone; otherwise the game master closes it, paid or cancelled.
- **The channel**: a marker command, game master level, `_task` (exact syntax decided in ticket 01, along the existing marker grammar): post, list, close. The website reaches it later through [FEAT-CAMPAIGN-SITAC-ACTIONS](../FEAT-CAMPAIGN-SITAC-ACTIONS/PRD.md), which runs marker commands.
- **Same board**: a game master task takes no place from the automatic ones (they fill `tasks.count` around it), shows like them on the F10 map and on the SITAC, and is announced like them.

## Scope

| # | Ticket | Repository |
|---|---|---|
| 01 | [The `_task` marker command: post, list, close](tickets/01-task-marker-command.md) | VMCT |
| 02 | [The `defend` kind](tickets/02-defend-kind.md) | VMCT |
| 03 | [Free tasks: a group or point target, a written text](tickets/03-free-tasks.md) | VMCT |
| 04 | [The SITAC shows defend and free tasks](tickets/04-sitac.md) | VMCT, `VEAF/DCSServerBot` if a key must pass, `VEAF/website-2026` |
| 05 | [Documentation and the in-game check](tickets/05-docs-check.md) | VMCT |

One VMCT PR for 01 to 03 and 05; ticket 04's website part follows it.

## Out of scope

- Tasks for the AI side.
- Posting from the website (FEAT-CAMPAIGN-SITAC-ACTIONS).
