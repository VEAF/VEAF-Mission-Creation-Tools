# FEAT-CAMPAIGN-SITAC-GAME-MASTER — the game master on the SITAC: tasks on the campaign board, and actions in the running mission

Status: ✅ done — shipped, not checked in game; closed 2026-12-30 (David: production is the test), what to look for is in [untested-in-production](../../docs/agents/untested-in-production.md)

Status before it closed: every part merged and deployed; waiting for David's in-game check

Origin: David, 2026-12-13: « regroupe les fonctionnalités pour contrôler et GCI en un lot et celles pour game master en un autre lot ». This lot merges FEAT-CAMPAIGN-GAME-MASTER-TASKS, FEAT-CAMPAIGN-SITAC-ACTIONS; their tickets are renumbered in that order, and each former PRD is a part below, unchanged but for the numbers.

## Part A — the game master posts tasks on the campaign board: attack, defend, and free tasks {#part-a}

Formerly FEAT-CAMPAIGN-GAME-MASTER-TASKS.
Origin: David, 2026-12-11: « le joueur Game Master devrait pouvoir créer des "missions" comme la campagne (attaquer truc, défendre machin, etc.) », then « a+b ».

### What exists

The campaign's **task board** (`veafCampaignEconomy`, « Task board (ticket 07) »):
- `candidateTasks` posts, from the situation, `intercept` (an enemy raid out), `attack` (the weakest enemy zone on the front), `capture` (a neutral zone we border), `resupply` (our most damaged zone), `air` (air superiority); `refreshTasks` fills `tasks.count` places;
- `post` gives a task its reward (`tasks.rewards`, else `REWARDS`), an F10 mark for the players' side, and an announcement;
- `taskState` judges each kind « done » or « withdrawn », and the board pays and closes it.
The game master cannot post one, and there is no « defend » kind.

The game master's slot has no group, so he sees no `USAGE_ForGroup` radio menu: in game, his channel is the F10 **marker command**.

### Decisions (David, 2026-12-11: a + b)

- **a. The game master posts tasks of the existing kinds**, on the zone he names, with the reward he sets (else the kind's default). A new kind **`defend`**: hold a friendly zone for a duration, or until the enemy assault convoy heading for it is destroyed; done when that happens with the zone still ours, withdrawn if it falls.
- **b. Free tasks**: a target that is a group or a point, not only a zone (« détruire ce convoi », « escorter ce ravitailleur »), with a text he writes. When the mission can judge it (the target group destroyed), it closes and pays alone; otherwise the game master closes it, paid or cancelled.
- **The channel**: a marker command, game master level, `_task` (exact syntax decided in ticket 01, along the existing marker grammar): post, list, close. The website reaches it later through [FEAT-CAMPAIGN-SITAC-GAME-MASTER](../FEAT-CAMPAIGN-SITAC-GAME-MASTER/PRD.md), which runs marker commands.
- **Same board**: a game master task takes no place from the automatic ones (they fill `tasks.count` around it), shows like them on the F10 map and on the SITAC, and is announced like them.

### Scope

| # | Ticket | Repository |
|---|---|---|
| 01 | [The `_task` marker command: post, list, close](tickets/01-task-marker-command.md) | VMCT |
| 02 | [The `defend` kind](tickets/02-defend-kind.md) | VMCT |
| 03 | [Free tasks: a group or point target, a written text](tickets/03-free-tasks.md) | VMCT |
| 04 | [The SITAC shows defend and free tasks](tickets/04-sitac.md) | VMCT, `VEAF/DCSServerBot` if a key must pass, `VEAF/website-2026` |
| 05 | [Documentation and the in-game check](tickets/05-docs-check.md) | VMCT |

One VMCT PR for 01 to 03 and 05; ticket 04's website part follows it.

### Out of scope

- Tasks for the AI side.
- Posting from the website (FEAT-CAMPAIGN-SITAC-GAME-MASTER).

## Part B — act in the running mission from the SITAC: marker commands at a map point, and the campaign menus {#part-b}

Formerly FEAT-CAMPAIGN-SITAC-ACTIONS.
Origin: David, 2026-12-11: « encore un lot pour plus tard : permettre des actions dans la mission. Spawn (fumées, éclairage, -shell, etc.) ; menus de la campagne (boutique, etc.) pour faire la même chose qu'un joueur ».
Paused on purpose at first; back to ready on David's word, 2026-12-13.

### The need

A user of the website's campaign map acts in the running mission without being in DCS, or from a second screen while flying:
- **at a point of the map**: what a pilot types in an F10 marker today — smoke, illumination flare, `-shell` (artillery), and the other VEAF marker commands his level allows;
- **in the campaign menus**: what a pilot of his side does from the F10 radio menu — the shop (buy an item for a zone), and the other campaign actions a player has.

### What exists

- `veafCommands.execute(pos, text, coalition, …)` runs any VEAF marker command at a position; the bridge's `run_keyphrase` already uses it (see [FEAT-LIVE-GAME-MASTER](../FEAT-LIVE-GAME-MASTER/PRD.md), whose ticket 01 found its signature mismatch).
- `veafCampaignEconomy.buy({ itemId, zoneName })` buys a shop item for a side, refused with no credit taken when the side cannot pay or the zone no longer suits. The players' credits are pooled by side.
- The bot's campaign plugin already passes requests to the mission ([FEAT-CAMPAIGN-SITAC-REALTIME](../FEAT-CAMPAIGN-SITAC-REALTIME/PRD.md) opens its lease that way), with the website's key and role check.
- The website has its own roles (`User.roles`): visitor, advanced pilot, controller ([FEAT-CAMPAIGN-SITAC-CONTROLLER](../FEAT-CAMPAIGN-SITAC-CONTROLLER/PRD.md)), game master.

### Recommendations to confirm when the lot is taken

1. **Same rules as in game.** The website role maps to a VEAF security level: advanced pilot and controller get the pilot's level (the marker commands a pilot types without a password), the game master the admin level; a visitor gets nothing. Each action runs through the same functions as in game, so a command refused in game is refused from the site (layers rule: the site and the bot are thin adapters, the logic stays in VMCT).
2. **On behalf of the user's side.** A purchase is paid from his side's pooled credits, as a pilot's; the user's side is the players' side of the campaign (the AI side is the game master's only).
3. **Traced.** Every action is written in `dcs.log` with the website user's name and role, and shown in game to his side as a pilot's purchase is (« <name> (site) achète … »).
4. **Bounded.** The bot limits the rate per user (a few actions a minute) so a script or a double click cannot empty the credits or flood the map.
5. **The map gives the point.** A right click (long press on a touch screen) on the map opens the list of commands allowed at that point; the campaign menus live in a panel of the full-screen page.

### Scope (three repositories, in order)

| # | Ticket | Repository |
|---|---|---|
| 06 | [The mission runs a website action and answers](tickets/06-mission-action-command.md) | VMCT (this one) |
| 07 | [The bot's action route: role, level, rate, trace](tickets/07-bot-action-route.md) | `VEAF/DCSServerBot` |
| 08 | [The map's action menu and the campaign panel](tickets/08-site-actions.md) | `VEAF/website-2026` |
| 09 | [Documentation and the in-game check](tickets/09-docs-check.md) | VMCT (this one) |

### Out of scope

- Raw Lua from the website, at any role.
- Claude acting in the mission (FEAT-LIVE-GAME-MASTER: the bridge, from the conversation).
- Actions for the visitor.

