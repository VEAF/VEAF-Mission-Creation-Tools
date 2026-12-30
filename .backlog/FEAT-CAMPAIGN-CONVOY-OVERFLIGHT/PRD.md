# FEAT-CAMPAIGN-CONVOY-OVERFLIGHT — a low pass detects an enemy convoy

Status: ✅ done — shipped, not checked in game; closed 2026-12-30 (David: production is the test), what to look for is in [untested-in-production](../../docs/agents/untested-in-production.md)

Status before it closed: merged (VMCT #1519), the Campagne rebuilt and restarted 2026-12-16, waiting for David's check in game (15 minutes)

On 2026-12-16, pilots flew over an enemy convoy on the Syria campaign and did not see it on the website map in the Pilot view.
Read live at that moment: the column « Jisr al-Shughur - Hatay assault » (5 vehicles) was `informed`, and its vehicles had `detected = false` with a blue F-16 5.4 km away.

The map is right, the mission never detects it: `veafCampaignEconomy.checkOverflights` only looks at zones.
An enemy convoy's vehicles are `detected` by a radar of the players' side and by nothing else (FEAT-CAMPAIGN-SITAC-ENEMY-VISIBILITY, ticket 04), and DCS does not tell what a human pilot sees.

## Decisions (David, 2026-12-16: « Oui, 10 minutes »)

| # | Question | Decision |
|---|---|---|
| D1 | What detects a convoy | A player's aircraft of the players' side within **3 km** of one of its vehicles, less than `intel.overflight_altitude` (1,500 m) above the ground |
| D2 | For how long | **10 minutes** after the last pass; a new pass starts them again |
| D3 | What it shows | Every vehicle of that convoy, at its real position, to the whole side, while it moves |
| D4 | The in-game « Tâches » menu | It lists the enemy convoys too, with no more detail than the login reminder; a detected one adds its vehicles and its position |

- **Turned down, one hour** as for the zones: a convoy moves, and a single pass would follow it almost to its target.

## Tickets

| # | Ticket | Status |
|---|---|---|
| 01 | [The overflight detects a convoy](tickets/01-convoy-overflight.md) | ✅ |
| 02 | [Documentation, rebuild of the campaign, check in game](tickets/02-doc-deploy-check.md) | ✅ |
| 03 | [The enemy convoys in the in-game « Tâches » menu](tickets/03-convoys-in-tasks-menu.md), before ticket 02 | ✅ |
