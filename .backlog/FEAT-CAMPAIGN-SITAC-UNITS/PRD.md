# FEAT-CAMPAIGN-SITAC-UNITS — the website map has levels: visitor, advanced pilot, game master

Status: ⬜ ready

Origin: David, 2026-12-05, after the plugin session of FEAT-CAMPAIGN-BOT-PLUGIN reported that the `public` view it shipped is **poorer than the current SITAC** (`foothold-sitac`): zones, front, territory and links only, where the SITAC also shows convoys, supply, credits and players.
David chose the levels below and answered "c" to the question of which units the advanced level sees.

## Decisions (David, 2026-12-05)

Three levels on the website map, each a Discord role (the website already maps a Discord role to a site role):

1. **Visitor** (no login, or a login with no campaign role): the map **as the SITAC shows it today**: zones, links, front, territory, convoys, supply, credits, players. The bot's `public` view must reach this parity.
2. **Advanced pilot**: on top, **the places of the units and their routes** (waypoints).
   Which units: **c**, the players' side units, plus the enemy units the campaign **already considers detected**. Nothing new is invented for detection: it is what the campaign already uses to hide a garrison (`veafCampaign.isRevealed(zone)`, `intel.seconds`, the overflight or spies) and what it already tells the players about convoys.
   - Blue: every garrison unit of every blue zone, blue convoys with their route.
   - Red: the garrison units of a zone that is **revealed now** (not the others), and red convoys as the players are told of them. **No red aircraft in this version** (no detection exists for them; they would need a rule of their own).
3. **Game master**: everything of the state file, and later actions on the mission. **Only the role name is reserved now; nothing is built for it**, no write route.

The data gateway stays the DCSServerBot plugin (lot FEAT-CAMPAIGN-BOT-PLUGIN, merged, not yet deployed): the bot filters by level, the website picks the view from the user's role. The file the bot reads is not public; the filtering is the bot's job.

## What exists (measured on 2026-12-05)

- The `sitac` block of `persistent.state` (`veafCampaign.sitacTable`) carries zones (garrison as counts only), connections, convoys (from, to, units), sides, players, playerStats, ejectedPilots, missions, support (with `route`/`orbit`), front, territory, bullseye. **No unit positions and no waypoints.**
- The state file is about 842 KB, rewritten every `save_seconds` (60 s of running mission time).
- Detection is per zone, not per unit: `revealedUntil`, `hidesFrom`, `isRevealed`.

## Scope (three repositories, in this order)

| # | Ticket | Repository |
|---|---|---|
| 01 | [A `units` block in the `sitac` block](tickets/01-units-block.md) | VMCT (this one) |
| 02 | [Three views in the bot plugin, `public` at SITAC parity](tickets/02-bot-views.md) | `VEAF/DCSServerBot` |
| 03 | [Role ladder and unit layer on the website page](tickets/03-site-levels.md) | `VEAF/website-2026` |

Ticket 01 first: 02 and 03 read what it writes.

## Open

- Red aircraft are out of this version. If wanted, they need their own rule (what makes a flight detected).
- The size of the `units` block: measured in ticket 01, with a ceiling; if it is too heavy it moves to a file of its own beside the state.

## One lot, one PR per repository

Three repositories, so three pull requests; each ticket says which.
