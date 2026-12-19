# FEAT-CAMPAIGN-SITAC-UNITS — the website map has levels: visitor, advanced pilot, game master

Status: ✅ done — tickets 01 to 05 and 07 merged; ticket 06 moved to ticket 04 of FEAT-CAMPAIGN-SITAC-ELEVATION (2026-12-12)

Origin: David, 2026-12-05, after the plugin session of FEAT-CAMPAIGN-BOT-PLUGIN reported that the `public` view it shipped is **poorer than the current SITAC** (`foothold-sitac`): zones, front, territory and links only, where the SITAC also shows convoys, supply, credits and players.
David chose the levels below and answered "c" to the question of which units the advanced level sees.

## Decisions (David, 2026-12-05)

Three levels on the website map, each a Discord role (the website already maps a Discord role to a site role):

1. **Visitor** (no login, or a login with no campaign role): the map **as the SITAC shows it today**: zones, links, front, territory, convoys, supply, credits, players. The bot's `public` view must reach this parity.
2. **Advanced pilot**: on top, **the places of the units and their routes** (waypoints).
   Which units: **c**, the players' side units, plus the enemy units the campaign **already considers detected**. Nothing new is invented for detection: it is what the campaign already uses to hide a garrison (`veafCampaign.isRevealed(zone)`, `intel.seconds`, the overflight or spies) and what it already tells the players about convoys.
   - Blue: every garrison unit of every blue zone, blue convoys with their route.
   - Red: the garrison units of a zone that is **revealed now** (not the others), and red convoys as the players are told of them. **No red aircraft in this version** (no detection exists for them; they would need a rule of their own).
3. **Game master**: everything of the state file, **including every enemy unit, detected or not** (an option the advanced level does not have). Later, actions the game master can trigger on the mission (a smoke, for example). **Only the role name and the full view are built now; no action and no write route.**
5. **Resources and supply, by level** (David, 2026-12-05, second message):
   - **Visitor** (the "normal pilots"): the resources of the **players' side only** (blue). Today the `sitac` block's `sides` carries the stock of both sides, so the red stock must **not** reach the `public` view, which is a deliberate difference from the old SITAC.
   - **Advanced pilot**: on top, the **blue supply network**: where each supply stands (waiting for calm, leaving, on the road or in the air, convoy staged, ETA) and each zone's route and delay.
   - **Game master**: the same for **both sides**, so the enemy's resources and the state of the enemy's supply routes too.
4. **Coordinates on click** (all levels), in two steps (David, 2026-12-05):
   - **First**, a click on a **unit or a zone** shows its coordinates, in degrees-minutes-seconds with decimals and in MGRS. They are **DCS's own**: the latitude and longitude come from `coord.LOtoLL` as already written, and the MGRS string is written by VMCT from `coord.LLtoMGRS`, so the site converts nothing but a cut into degrees, minutes and seconds. No measure is needed. A unit's coordinates follow the visibility of the unit.
   - **Later**, on David's PC, a measure of DCS's conversion, then a click on an **arbitrary point** of the map gives its coordinates (ticket 06).

The data gateway stays the DCSServerBot plugin (lot FEAT-CAMPAIGN-BOT-PLUGIN, merged, not yet deployed): the bot filters by level, the website picks the view from the user's role. The file the bot reads is not public; the filtering is the bot's job.

## What exists (measured on 2026-12-05)

- The `sitac` block of `persistent.state` (`veafCampaign.sitacTable`) carries zones (garrison as counts only), connections, convoys (from, to, units), sides, players, playerStats, ejectedPilots, missions, support (with `route`/`orbit`), front, territory, bullseye. **No unit positions and no waypoints.**
- The state file is about 842 KB, rewritten every `save_seconds` (60 s of running mission time).
- Detection is per zone, not per unit: `revealedUntil`, `hidesFrom`, `isRevealed`.

## Scope (three repositories, in this order)

| # | Ticket | Repository |
|---|---|---|
| 01 | [A `units` block in the `sitac` block](tickets/01-units-block.md) | VMCT (this one) |
| 05 | [A `supply` block: stocks, routes, deliveries and their phase](tickets/05-supply-block.md) | VMCT (this one), after FEAT-CAMPAIGN-SUPPLY-STAGING |
| 02 | [Three views in the bot plugin, `public` at SITAC parity](tickets/02-bot-views.md) | `VEAF/DCSServerBot` |
| 03 | [Role ladder and unit layer on the website page](tickets/03-site-levels.md) | `VEAF/website-2026` |
| 04 | [Coordinates of a unit or a zone on click, DMS and MGRS](tickets/04-click-coordinates.md) | `VEAF/website-2026` (MGRS written by ticket 01) |
| 06 | [Coordinates of any point on click, after a measure in DCS](tickets/06-click-any-point.md) | `VEAF/website-2026`, with a measure on David's PC |
| 07 | [The game master's map starts as a pilot's, with switches for what only the game master sees](tickets/07-gamemaster-toggles.md) | `VEAF/website-2026` |

Tickets 01 and 05 (VMCT) first: 02 and 03 read what they write; 05 waits for FEAT-CAMPAIGN-SUPPLY-STAGING. Ticket 06 alone needs a measure in DCS (the conversion), which is David's DCS through the bridge.

## Open

- Red aircraft are out of this version, for the advanced level. The game master sees every unit the campaign tracks. If the advanced level should see aircraft, it needs its own rule (what makes a flight detected).
- The number of MGRS digits: 1 m is 5 + 5; ticket 01 writes that, ticket 06's measure confirms it.
- The size of the `units` block: **no ceiling** (David, 2026-12-06: the 100 KB figure was an unmeasured guess). The whole state is written, whatever its size, a batch per tick, by [FEAT-CAMPAIGN-SAVE-INCREMENTAL](../FEAT-CAMPAIGN-SAVE-INCREMENTAL/PRD.md); the `sitac` block stays inside the state. Measured the same day: the state is 853 KB, of which `scenery_destroyed` 768 KB, `zones` 68 KB, `sitac` 14.5 KB before this lot adds about 122 KB.

## One lot, one PR per repository

Three repositories, so three pull requests; each ticket says which.
