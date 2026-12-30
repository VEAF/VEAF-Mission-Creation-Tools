# FIX-CAMPAIGN-SITAC-SUPPORT-ORBIT — the SITAC draws the orbit the tankers and AWACS fly now, not their Mission Editor one

Status: ✅ done — shipped, not checked in game; closed 2026-12-30 (David: production is the test), what to look for is in [untested-in-production](../../docs/agents/untested-in-production.md)

Status before it closed: shipped (VMCT #1477); waiting for David's in-game check

Origin: David, 2026-12-10: on the web SITAC (veaf.org campaign map), the blue lines of the tankers and AWACS do not match where the aircraft are.

## Cause

The lines are the `route` (dashed) and `orbit` (thick) of each support in the `sitac` block, added by [FEAT-CAMPAIGN-SITAC-ROUTES](../FEAT-CAMPAIGN-SITAC-ROUTES/PRD.md).
`plannedRoute` in `veafCampaign.lua` reads them once from `veaf.getGroupData(name).route.points`, the Mission Editor's table, and caches them in `veafCampaign.supportRoutes`.
That lot chose it knowingly: « static, it does not follow the aircraft, nor an orbit the SUPPORT module moved ».

But in a campaign the orbit moves almost always:

- the SUPPORT module (`veafSupport.lua`) moves each asset out of the reach of the enemy air defence, then closer when the way is clear, through `veafMove.moveTanker`, which only calls `controller:setTask` and leaves the mission table unchanged;
- a player can move a tanker too (`_move tanker` marker, `moveTankerToMe` radio menu), through the same function.

So the SITAC keeps drawing the Mission Editor orbit while the aircraft flies another one, often tens of kilometres away.
The F10 map is right, because `veafSupport.drawMarks` redraws the leg at each move.

## Decisions

- The `orbit` of the `sitac` block is the orbit the aircraft has been told to fly **now**: its last move if it was moved, else its Mission Editor one.
- `veafMove.moveTanker` records the orbit it gives (start point, leg end, pattern, altitude, speed) by group name. That covers the SUPPORT module and the player moves in one place. A respawn (assets menu, shop) puts the aircraft back on its Mission Editor orbit: the record of that group is cleared there, as `veafSupport` already does for its own state on a birth.
- The `route` (dashed line) is no longer sent once the orbit has moved: the Mission Editor route leads to the old orbit and only misleads. It stays for a support that was never moved.
- No change on the website: it already draws what the block carries.

## Scope

| # | Ticket |
|---|---|
| 01 | [The sitac block carries the orbit flown now](tickets/01-current-orbit.md) |

## Out of scope

- The drawing on veaf.org (`VEAF/website-2026`).
- A real track of where the aircraft flew (a trail of past positions).
