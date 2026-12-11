# FEAT-CAMPAIGN-SITAC-ACTIONS — act in the running mission from the SITAC: marker commands at a map point, and the campaign menus

Status: ⏸ paused

Origin: David, 2026-12-11: « encore un lot pour plus tard : permettre des actions dans la mission. Spawn (fumées, éclairage, -shell, etc.) ; menus de la campagne (boutique, etc.) pour faire la même chose qu'un joueur ».
Paused on purpose: written now, taken later, on David's word.

## The need

A user of the website's campaign map acts in the running mission without being in DCS, or from a second screen while flying:
- **at a point of the map**: what a pilot types in an F10 marker today — smoke, illumination flare, `-shell` (artillery), and the other VEAF marker commands his level allows;
- **in the campaign menus**: what a pilot of his side does from the F10 radio menu — the shop (buy an item for a zone), and the other campaign actions a player has.

## What exists

- `veafCommands.execute(pos, text, coalition, …)` runs any VEAF marker command at a position; the bridge's `run_keyphrase` already uses it (see [FEAT-LIVE-GAME-MASTER](../FEAT-LIVE-GAME-MASTER/PRD.md), whose ticket 01 found its signature mismatch).
- `veafCampaignEconomy.buy({ itemId, zoneName })` buys a shop item for a side, refused with no credit taken when the side cannot pay or the zone no longer suits. The players' credits are pooled by side.
- The bot's campaign plugin already passes requests to the mission ([FEAT-CAMPAIGN-SITAC-REALTIME](../FEAT-CAMPAIGN-SITAC-REALTIME/PRD.md) opens its lease that way), with the website's key and role check.
- The website has its own roles (`User.roles`): visitor, advanced pilot, controller ([FEAT-CAMPAIGN-SITAC-CONTROLLER-ROLE](../FEAT-CAMPAIGN-SITAC-CONTROLLER-ROLE/PRD.md)), game master.

## Recommendations to confirm when the lot is taken

1. **Same rules as in game.** The website role maps to a VEAF security level: advanced pilot and controller get the pilot's level (the marker commands a pilot types without a password), the game master the admin level; a visitor gets nothing. Each action runs through the same functions as in game, so a command refused in game is refused from the site (layers rule: the site and the bot are thin adapters, the logic stays in VMCT).
2. **On behalf of the user's side.** A purchase is paid from his side's pooled credits, as a pilot's; the user's side is the players' side of the campaign (the AI side is the game master's only).
3. **Traced.** Every action is written in `dcs.log` with the website user's name and role, and shown in game to his side as a pilot's purchase is (« <name> (site) achète … »).
4. **Bounded.** The bot limits the rate per user (a few actions a minute) so a script or a double click cannot empty the credits or flood the map.
5. **The map gives the point.** A right click (long press on a touch screen) on the map opens the list of commands allowed at that point; the campaign menus live in a panel of the full-screen page.

## Scope (three repositories, in order)

| # | Ticket | Repository |
|---|---|---|
| 01 | [The mission runs a website action and answers](tickets/01-mission-action-command.md) | VMCT (this one) |
| 02 | [The bot's action route: role, level, rate, trace](tickets/02-bot-action-route.md) | `VEAF/DCSServerBot` |
| 03 | [The map's action menu and the campaign panel](tickets/03-site-actions.md) | `VEAF/website-2026` |
| 04 | [Documentation and the in-game check](tickets/04-docs-check.md) | VMCT (this one) |

## Out of scope

- Raw Lua from the website, at any role.
- Claude acting in the mission (FEAT-LIVE-GAME-MASTER: the bridge, from the conversation).
- Actions for the visitor.
