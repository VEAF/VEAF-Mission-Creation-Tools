# FEAT-CAMPAIGN-SITAC-CONTROLLER-ROLE — a controller role (GCI and air traffic control): the advanced pilot's picture, in real time

Status: ⬜ ready

Origin: David, 2026-12-11, after [FEAT-CAMPAIGN-SITAC-RADAR-VECTORS](../FEAT-CAMPAIGN-SITAC-RADAR-VECTORS/PRD.md): a player who works as GCI or air traffic controller needs the real-time picture without being game master. « Oui, un rôle GCI », then one role for both trades, named « Contrôleur ».

## Why the game master role does not fit

Real time is the game master's only ([FEAT-CAMPAIGN-SITAC-REALTIME](../FEAT-CAMPAIGN-SITAC-REALTIME/PRD.md)), and the game master sees **everything**: every enemy unit, every enemy aircraft, detected or not.
A controller's picture is his side and what its radars detect: the `advanced` view, which [FEAT-CAMPAIGN-SITAC-ENEMY-AIRCRAFT](../FEAT-CAMPAIGN-SITAC-ENEMY-AIRCRAFT/PRD.md) fills with the enemy aircraft an AWACS or an EWR of the players' side detects.

## Why one role for GCI and air traffic control

A role decides what a user may see. A GCI and an air traffic controller need the same data: their side in real time, and the detected enemy aircraft any advanced pilot already sees.
What differs is the tools: airfield diagrams, ILS and QNH for the controller ([FEAT-SITAC-AIRFIELD-DIAGRAMS](../FEAT-SITAC-AIRFIELD-DIAGRAMS/PRD.md), [FEAT-CAMPAIGN-SITAC-WEATHER](../FEAT-CAMPAIGN-SITAC-WEATHER/PRD.md)), radar vectors for the GCI. Those are layers each user switches on, not rights.

## Decisions (David, 2026-12-11, with the recommendations)

- **A website role `controller`**, shown « Contrôleur » (GCI and air traffic control), given in the website's admin like the game master's (roles are the website's own, `User.roles`). It sees the `advanced` view, plus the « Temps réel » switch and the « Radar » switch.
- **The live table is filtered as the `advanced` view is**: the players' side units and aircraft, and the enemy aircraft with `detected = true`. An undetected enemy aircraft never reaches a controller, live or not. The filter is the bot's, as for the other views: the website never receives what the role must not see.
- **Same lease as the game master's**: a controller's page opens and renews it; the mission does not care who asked.
- The game master keeps the `full` live table.

## Scope (three repositories, in order)

| # | Ticket | Repository |
|---|---|---|
| 01 | [The live table says which enemy aircraft are detected](tickets/01-live-detected.md) | VMCT (this one) |
| 02 | [The bot serves a filtered live table to the controller role](tickets/02-bot-controller-live.md) | `VEAF/DCSServerBot` |
| 03 | [The website's `controller` role: advanced view, real time and radar](tickets/03-site-controller-role.md) | `VEAF/website-2026` |

Starts after FEAT-CAMPAIGN-SITAC-REALTIME is checked in game and FEAT-CAMPAIGN-SITAC-ENEMY-AIRCRAFT is delivered (ticket 01 may fold into its ticket 02 if that lot is not started yet).

## Out of scope

- A controller for the AI side.
- Talking to the pilots from the website (SRS stays the channel).
- BRAA or bullseye tools.
