# 03 — List every unit within 300 m of an impact with its life after the blast

Status: ✅ done
Type: feature

## Read

Ticket 01 (the impact line) and `veafCampaignOps.trackShot` in `src/scripts/veaf/veafCampaignOps.lua`. Measure of the buildings: `.backlog/FIX-CAMPAIGN-FACTORY-BUILDINGS/tickets/01-measure-the-buildings.md` (Tech hangar A 500, Workshop A 1600, Tech combine 1000).

## What it is

On 2026-12-05 two GBU-38 were logged "47 m" and "111 m from Tech hangar A" and the log said nothing about the building's life, so David could not tell whether a bomb that fell near it damaged it.
When a bomb or missile ends, write one more line: the weapon, who fired it, and every target within 300 m (buildings, garrison units, convoy units), nearest first, each with its distance and its life after the blast in percent. Log only, same gate and logger as the other `FLIGHT` lines; no message to players; nothing new tracked in flight.

## Decided

- The life is read once with a single `veaf.scheduleFunction` `IMPACT_LIFE_DELAY` (2 s) after the end event. **2 s is a starting value, not measured**: no DCS was running when the ticket was written. Raise it if a flight check shows lives from before the blast.
- Units: `getLife() / getLife0()`. Gone from the world or life under 1: `dead`. `getLife0` unreadable: `life ?`.
- Statics: DCS gives `getLife()` and no initial life, so the percent is told against the measured life of the type (`STRUCTURE_LIFE`) and the line says `(table)`; an unknown type prints `life ? (N left)`, never a guessed percent.
- A unit or building the blast itself killed is already marked dead in the record when the end is seen: it stays a target if its death (`veafCampaignOps.lastDeath`, from the `S_EVENT_DEAD`/`CRASH`/`KILL` events) is under `IMPACT_LOSS_WINDOW` (5 s) old; older wrecks are not listed.
- Cap: 12 entries (`IMPACT_LIST_CAP`), then `… and N more`. One line per weapon, never one per submunition.
- The radius is the existing `IMPACT_TARGET_RADIUS` (300 m); the campaign has no settings block for debug-log constants.

## Done when

An impact with targets within 300 m writes a second line after the delay with the list and the lives; none otherwise; tests cover the order, the radius edge, the cap, the percent, a dead unit, an unreadable life, the table fallback, the killed-by-this-bomb case and the scheduled read.

## Flight check (with players, does not block)

After a campaign evening on a server with debug on: a bomb dropped near the Al-Safira Tech hangar A shows its percent life in `dcs.log`. Compare with the building's state in game; if the percent is still 100 % for a building that visibly took damage, raise `IMPACT_LIFE_DELAY`.
