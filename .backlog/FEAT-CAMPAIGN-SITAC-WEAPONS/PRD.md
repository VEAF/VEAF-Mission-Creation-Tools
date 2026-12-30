# FEAT-CAMPAIGN-SITAC-WEAPONS — missiles, bombs and rockets on the game master's real-time SITAC, and their impacts kept

Status: ✅ done — shipped, not checked in game; closed 2026-12-30 (David: production is the test), what to look for is in [untested-in-production](../../docs/agents/untested-in-production.md)

Status before it closed: merged and deployed 2026-12-14 (VMCT #1505, bot #26, website #302, Campagne republished); waits on David's in-game check: a missile, a bomb and a rocket salvo shown in flight, then their impacts, within 5 min of game time after the first shot

Origin: David, 2026-12-10: « tu crois qu'on pourrait ajouter les missiles et les bombes à la SITAC, en mode "temps réel" ? ».

Depends on [FEAT-CAMPAIGN-SITAC-REALTIME](../FEAT-CAMPAIGN-SITAC-REALTIME/PRD.md): its live feed and its lease carry the weapons. Start once David has checked it in game.
Precondition met on 2026-12-14: David used the real time and the radar on the Campagne server that evening; the implementation started the same day.

## How

- `S_EVENT_SHOT` gives the weapon object: missile, bomb or rocket. Guns go through `S_EVENT_SHOOTING_START` and stay out.
- The mission keeps the weapons in flight while the real-time lease is open, and drops one when `isExist()` turns false (impact or self-destruct). Its last position is the impact.
- At each 1 s tick of the live feed, each weapon in flight is sent: position, altitude, heading, its DCS type, its category (missile, bomb, rocket), the shooter's name and side.

## Decisions (David, 2026-12-10)

1. **Missiles and bombs in the real-time feed, game master only.** The live route is already his only; showing enemy shots to a pilot would give away what he cannot see.
   **Changed by David on 2026-12-16**: « le GM voit toutes les armes, le pilote (contrôleur) uniquement les armes de son camp » (ticket 04).
2. **Rockets: one icon per salvo.** The rockets one aircraft fires within a short window (a setting, about 1 s) are one salvo: one tracked object (the first rocket), with the count in its popup. A Hydra pod is 19 objects; the feed carries one.
3. **Impacts kept, in this lot.** Each impact is recorded in the `sitac` block for the running mission, so the game master sees them outside real time too: place, time, weapon type, shooter, and what it hit when DCS says so (`S_EVENT_HIT` on that weapon). Same lifetime as the convoy and aircraft wrecks of [FEAT-CAMPAIGN-SITAC-LOSSES](../FEAT-CAMPAIGN-SITAC-LOSSES/PRD.md): until the end of the mission, never across missions. Capped (a setting, the latest few hundred) so a long evening does not swell the state file.
4. **The drawing.** A weapon in flight: a small icon by category, coloured by side, with a short trail of its last positions. An impact: a mark on an « Impacts » layer that can be hidden, its popup giving the weapon, the shooter, the time and the target hit.

## Known limits (said to David, accepted)

- At 1 s, a fast missile is a few spaced points; a MANPADS or a short AAA shot may show once or not at all. A guided bomb or a long-range missile reads well.
- Cluster submunitions are not followed: only the dispenser shows.

## Scope (three repositories, in order)

| # | Ticket | Repository |
|---|---|---|
| 01 | [The mission tracks weapons in flight and records impacts](tickets/01-mission-weapons.md) | VMCT (this one) |
| 02 | [The bot carries the weapons in the live table and the impacts to the game master](tickets/02-bot-weapons.md) | `VEAF/DCSServerBot` |
| 03 | [The website draws weapons in flight and the impacts layer](tickets/03-site-weapons.md) | `VEAF/website-2026` |
| 04 | [A pilot and a controller see their own side's weapons in flight](tickets/04-own-side-weapons.md) | `VEAF/DCSServerBot`, `VEAF/website-2026` |
| 05 | [The impacts of the weapons DCS cannot name](tickets/05-unnamed-weapon-impacts.md) | VMCT, `VEAF/website-2026` |
| 06 | [A true flight level on the contact cards](tickets/06-true-flight-level.md) | VMCT, `VEAF/DCSServerBot`, `VEAF/website-2026` |

## Out of scope

- Shells and gun bursts.
- Weapons for the visitor, and the enemy's for a pilot or a controller.
- Impacts kept across missions.
