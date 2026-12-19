# FEAT-CAMPAIGN-SITAC-ENEMY-AIRCRAFT — the SITAC shows the enemy aircraft: all to the game master, the ones our radars see to the advanced pilot

Status: ✅ done (VMCT #1476, VEAF/DCSServerBot #14, website-2026 #281; deployed 2026-12-13; closed on David's word: no enemy aircraft were airborne on the Campagne server to check on veaf.org, the check will be done in real play in the coming days)

Origin: David, 2026-12-10: « il semble que les avions ennemis ne soient pas reportés sur la SITAC ».
They are not, by decision of [FEAT-CAMPAIGN-SITAC-UNITS](../FEAT-CAMPAIGN-SITAC-UNITS/PRD.md): « No red aircraft in this version (no detection exists for them; they would need a rule of their own) ».
`sitacUnitRefs` only lists zone garrisons and convoys, so even the game master's `full` view has no enemy aircraft: CAP, raids, bombers and QRA never leave the mission.

## Decisions (David, 2026-12-10: options a + b)

- **a. Game master: every enemy AI aircraft.** The `units` list carries the enemy side's AI aircraft and helicopters in flight, `kind = "aircraft"`, with `detected = false` unless b says otherwise. The `full` view shows them all.
- **b. Advanced pilot: the ones the players' side radars see.** An enemy aircraft is `detected = true` when **any radar** of the players' side detects it: AWACS, EWR, SAM search and tracking radars, warships, AI fighters and helicopters with a radar. `Controller:getDetectedTargets(Controller.Detection.RADAR, Controller.Detection.DLINK)` on the controller of each group holding one. The `advanced` view already drops `detected = false` units, so it shows only these.
  Changed by David on 2026-12-12 (option a): « les autres unités (avions, hélicos, SAM) voient les ennemis aussi ». It was AWACS and EWR only. Visual and optical detection stay out (turned down: not on a controller's screen); a human pilot's radar does not count (DCS gives no access to it).
- Option c (everyone sees every enemy aircraft) is turned down: it would show what no one in the mission can know.
- Without any radar of the players' side alive, the advanced pilot sees no enemy aircraft. That is the intended picture, the controller's one.
- An aircraft carries what a controller reads: type, family (`role`), group, position (lat, lon, MGRS), altitude, heading, speed. The live feed of [FEAT-CAMPAIGN-SITAC-REALTIME](../FEAT-CAMPAIGN-SITAC-REALTIME/PRD.md) already carries heading, altitude and speed for the players' aircraft; the enemy aircraft use the same fields.
- Human pilots of the enemy side (PvP) are out: the sitac's `players` list already has them.
- Three repositories in order, as FEAT-CAMPAIGN-SITAC-UNITS: this repository (the block), the bot plugin (the views), the website (the drawing).

## Scope

| # | Ticket |
|---|---|
| 01 | [The `units` list carries the enemy AI aircraft](tickets/01-aircraft-in-units.md) |
| 02 | [An enemy aircraft our radars see is `detected`](tickets/02-radar-detection.md) |
| 03 | [The bot views let the aircraft through](tickets/03-bot-views.md) |
| 04 | [The website draws the enemy aircraft](tickets/04-site-drawing.md) |

## Out of scope

- The friendly AI aircraft other than the support (CAP, escorts of the players' side): a later lot if asked.
- A track of past positions.
