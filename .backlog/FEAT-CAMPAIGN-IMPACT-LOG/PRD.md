# FEAT-CAMPAIGN-IMPACT-LOG — say where each bomb or missile ends, and how far from the nearest target

Status: ✅ done

Origin: David, 2026-12-04, after the factory measure (FIX-CAMPAIGN-FACTORY-BUILDINGS): a 2000 lb GBU-31(V)3/B destroys every candidate building, and the damage is local to the model (an explosion 10, 20 or 80 m from the centre of a Workshop A did nothing).
So a bomb that "hit the factory" and left a building standing is, most likely, a bomb that fell beside it. Nothing in the log says by how much.
David's words: when a munition falls near a target or on one, pick the target nearest to where it fell and say how far: "bomb X, fired by Y, hit 12 m from target Z".

## What exists

`veafCampaignOps.trackBomb` (`src/scripts/veaf/veafCampaignOps.lua`) follows a released bomb and logs where it ends, **only for the AI bombers of the campaign** (`flight.role == "bomber"`) and only against `flight.aim`, behind `veafCampaign.debugging()`.
`onFlightEvent` logs the release (`FLIGHT … releases …`) for campaign flights only.
A player's bomb, and any bomb not from a campaign bomber, leaves no impact line.

## What David wants

For any shooter (players included) and any bomb or missile: where it ended, the nearest target to that point, and the distance.
Nearest target = the nearest of: a campaign structure (factory, depot building), a live ground unit of a campaign zone's garrison, a convoy unit; stated with its zone when it has one. No target within a radius: say so and give the distance to the nearest zone.

## Decided here (the lot's own defaults; the child session may refine with the code at hand)

- Same gate as the existing `FLIGHT` lines (`veafCampaign.debugging()`), same logger.
- Bombs and missiles only. Gun shells and rockets are out: a burst is hundreds of lines.
- One line per weapon, at its end, reusing the tracking of `trackBomb` generalised beyond `flight.role == "bomber"` and `flight.aim`.

| Ticket | What |
|---|---|
| [01](tickets/01-impact-log.md) | Log every bomb and missile impact with the nearest target and the distance |
| [02](tickets/02-known-limitations.md) | Write the factory measure into `known-limitations.yaml` and regenerate the traps page |
| [03](tickets/03-life-after-the-blast.md) | List every unit within 300 m of an impact with its life after the blast, in percent |
