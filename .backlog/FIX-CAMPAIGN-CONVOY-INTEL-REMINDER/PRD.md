# FIX-CAMPAIGN-CONVOY-INTEL-REMINDER — a pilot who joins late still hears of the enemy columns on the road, and every pilot hears one close in

Status: ✅ done — shipped, not checked in game; closed 2026-12-30 (David: production is the test), what to look for is in [untested-in-production](../../docs/agents/untested-in-production.md)

Status before it closed: shipped (VMCT #1478); waiting for David's in-game check

Origin: David, 2026-12-11, on the Campagne server (`Campagne_Oronte`): « y'a un convoi rouge en train d'attaquer Jisr et les joueurs disent qu'ils n'ont eu aucun message ».

## What the log shows

- 2026-12-10 21:58 UTC: the red assault convoy `Bassel Al-Assad - Jisr al-Shughur assault` leaves, 10 units, 78 km of road. The campaign is persistent, so `intelAt` is `now`: blue is told at once, through `veafCampaign.reportConvoy`, one message shown 20 s, and the axis line on the F10 map.
- 22:23 UTC: the convoy is 45 km out; the server empties and DCS pauses.
- 2026-12-11 19:44 UTC: a pilot joins, the simulation resumes, the convoy rolls on (17 km out at 21:00).
- Nothing tells tonight's pilots: the message went once, 22 hours earlier, to other people. Only the F10 line and the website SITAC show the column.

`reportConvoy` is « once » by design (FEAT-CAMPAIGN-INTEL-DELAY). The gap is a pilot who was not there at that moment, and a pilot who was there but missed 20 s of text.

## Decisions (David, 2026-12-11: a + b)

- **a. A reminder when a pilot takes a slot.** The pilot (his group only, not the whole side) gets the list of the enemy columns already reported to his side and still on the road: kind (assault or supply), from, to, distance left. Nothing when there is none.
- **b. An alert when an assault column closes in.** When an enemy assault convoy, already reported, comes within `intel_close_km` (default 15 km) of its target, the whole targeted side gets one message: « Une colonne ennemie est à 15 km de Jisr al-Shughur. ». Once per convoy; a convoy that turns back and comes in again does not repeat it. Supply convoys are left out: they do not attack.
- The F10 situation report stays as it is (option c, set aside).

## Scope

| # | Ticket |
|---|---|
| 01 | [Reminder of the enemy columns on the road when a pilot takes a slot](tickets/01-reminder-on-slot.md) |
| 02 | [Alert when an enemy assault column closes in on its target](tickets/02-alert-close-in.md) |

One PR. Both messages in `veafI18n.lua` (FR and EN), the campaign doc page on intelligence says when each comes.
