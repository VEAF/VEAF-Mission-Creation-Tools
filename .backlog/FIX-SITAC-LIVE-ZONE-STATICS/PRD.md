# FIX-SITAC-LIVE-ZONE-STATICS — the static targets of a combat zone on the live map

Status: ✅ done

David, 2026-12-21, after a flight on Privé 1 (Caucasus Open Training): « dans la SITAC on ne voit pas les unités de la CZ hélicoptères facile à Kobuleti ».

It was planned for the week of 2026-12-28, together with [VEAF/website-2026#356](https://github.com/VEAF/website-2026/issues/356) (the mission says it is a campaign): both change `veafLive.lua` and need the missions rebuilt. That issue is not part of this lot, and is still open: the missions rebuilt for this one will be rebuilt again for it, unless it lands first.

## What is known, read on 2026-12-21

- The targets of `combatZone_Kobuleti_Easy` are static objects; its briefing says so. Those of `combatZone_Akhalkalaki_Easy` too.
- Outside a campaign, the live map's ground units come from `coalition.getGroups` alone (`activeUnits`, `veafLive.groundRefs`). A static object is in no group, so it is never sent, to any view.
- The SITAC's recording of the flight (19:32 to 21:35 UTC) holds no red unit within 40 km of Kobuleti in any view, the game master's included.
- **Not established**: nothing in the DCS log says whether the zone was active during that flight. Ticket 01 starts by reproducing it with the zone activated.
- A side's view shows an enemy unit only when that side's radars detect it (`detectedBy`): on that flight the blue view held 1 red unit out of 92. Sending the statics alone would show them to the game master only.

## Decisions

Proposed by the control session on 2026-12-21; David asked for the lot on that basis.

| # | Question | Decision |
|---|---|---|
| D1 | Which statics | Those spawned by an **active** combat zone, and no other: the decoration of the bases stays out of the map |
| D2 | Who sees them | In a `training: true` zone, everybody: its targets, statics and units, are known to both sides without a radar detection. In any other zone, the present rule holds |
| D3 | A destroyed static | It leaves the map. `StaticObject.getByName` keeps answering after the destruction: use `veafCombatZone.getStandingStatic` |

## Tickets

- [01](tickets/01-send-zone-statics.md) — send the statics of the active zones
- [02](tickets/02-training-zone-known.md) — a training zone's targets are known to both sides
- [03](tickets/03-negative-cloud-base.md) — no negative cloud base for an airfield above the clouds' base (issue 1571)

## Closed without an in-game check (2026-12-30)

Everything was tested on the mocks. What to look at when production answers is in `docs/agents/untested-in-production.md`.

The demo mission has no step for it yet: `VEAF/VEAF-Demo-Mission-v6` was out of reach of the session. The step to add: activate the easy level of the Khoni training range, open the server's live map, and check that its static targets show, for a blue pilot too.
