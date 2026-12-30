# FEAT-SITAC-RADAR-TRIANGULATION — locate the enemy radars from the RWRs that hear them

Status: ⏸ paused — David, 2026-12-30: its first step is a measurement with a pilot in a cockpit, and no such flight is planned

David, 2026-12-17: « est-ce qu'on sait comment détecter les émissions radar ? genre avoir des triangulations +/- précises en fonction du nombre de RWR qui détectent et du temps ? »
Then: « le mieux ça serait de taper vraiment dans le RWR. Par exemple un radar qui track émet plus d'énergie dans un cone plus étroit, donc se repère mieux ».

An enemy radar that emits gives itself away to every aircraft whose RWR hears it.
Each one gives a bearing with an error; crossed, the bearings give an ellipse on the live map, smaller with more aircraft, wider angles between them, and time.
A single aircraft is enough if it flies across the bearing, not if it flies straight at the radar.

## What is known, read on 2026-12-17, nothing measured in DCS

- `Unit.getRadar()` (mission) answers whether the unit's radar is on, **and the object it tracks**. The forum disagrees on whether it works for ground units and for players.
- `Controller:getDetectedTargets(Controller.Detection.RWR)` (mission) exists. Nothing reliable was found on what it answers for a player's aircraft.
- `LoGetTWSInfo()` (the player's own `Export.lua`, documented in DCS's `Scripts/Export.lua`) gives each emitter of the cockpit's RWR: `ID`, `Type`, `Azimuth`, `Power`, `Priority`, and `SignalType` (`scan`, `lock`, `missile_radio_guided`, `track_while_scan`). It only exists on the player's PC. Which modules fill it is not known.
- The mission knows the radar's exact position: DCS gives no bearing there, so **the error is ours to make**.
- [HoundElint](https://github.com/uriba107/DCS-Hound) does it from ELINT aircraft and pods, with the antenna's size and the radar's band for the error. It is GPL-3.0 and VMCT is Apache 2.0: **read its documentation, copy none of its code**. Its early versions shipped with VMCT v5.

## Decisions

The order of the tickets is David's (2026-12-17). The rest is proposed by the control session; each one holds unless David says otherwise.

| # | Question | Decision |
|---|---|---|
| D1 | Order | The measurements, then the RWR simulated by the mission, then the real RWR exported by the pilots who want to |
| D2 | What makes the error | The power received: the radar's mode, whether this aircraft is the one it tracks, the distance, the terrain, and the quality of the RWR |
| D3 | The mode | A scan: a wide error, one reading at each sweep. A track, for the aircraft tracked: a small error, read all the time. A track, for the others: only the antenna's side lobes, so a wider error than a scan's, or nothing |
| D4 | Time | It must not cancel the error by itself. Each receiver has a bias against each radar that drifts slowly, besides the noise: staying on the same bearing gains little, moving around gains a lot |
| D5 | A radar that goes off | Its ellipse stays, with the age of its last reading, then fades and goes. A radar that moved starts again |
| D6 | Who sees what | Each side the ellipses of its own aircraft, pilots and controllers alike, on any server's live map and on a campaign's. The game master sees both sides' |
| D7 | What the ellipse says | The type as an RWR names it (« SA-10 »), with its NATO name; never the unit's nor the group's name |
| D8 | No leak | The true position never leaves the mission with an ellipse: the bot and the browser only get the estimate. A radar already detected by other means keeps its symbol, and its ellipse goes |
| D9 | Which radars | Ground and ships. An aircraft moves too much between two readings |
| D10 | Cost | Nothing runs while nobody has the real time open, as for the weapons (FEAT-SITAC-LIVE-GAPS). The fixes stay in the mission's memory when the last reader leaves: the computing stops, not the memory |
| D11 | The limit | **2 ms a tick at most, one tick a second, on a full Open Training** (David, 2026-12-17: « attention à ne pas péter les performances de la mission »). It is the limit of the weapons in flight, and the two can run together: measured together too. Over it, the fixes get slower, never the mission |
| D12 | The switch | A setting of the mission turns the module off, and it is off by itself where nobody can see its result |
| D13 | A page reloaded | **Nothing is lost** (David, 2026-12-17: « si on recharge la page ça serait con de tout perdre »). The fixes live in the mission, never in the browser: a page that opens gets them all at once, with their true age |

## Performance

The danger is the number of pairs: 60 radars and 60 aircraft are 3,600 of them, each with a terrain check (`land.isVisible`), the dearest call.

1. **Cheap tests first**: the radar is on, the distance, the radar horizon. The terrain is asked last, for what is left.
2. **A slice at each tick**: a fixed number of pairs, the pass going on at the next tick, as the ground units are sent today. A pass may take 10 to 20 s: a fix is built over minutes.
3. **A ceiling** on the aircraft kept for one radar: those with the widest angles between them, the only ones that make the ellipse smaller.
4. **A memory**: a terrain check stays good for a pair that hardly moved; the list of the radars is read again every minute or so, not at each tick.
5. **Light geometry**: a fix is updated with each new bearing, never computed again from all the old ones.
6. **It slows down by itself**: the module times its slices, and takes smaller ones when they go over the limit.

D10 has a price: the first reader of a mission sees the ellipses build up from then on, and after a time with no reader at all, they are as old as that time (D5 ages them, and drops the oldest).
To weigh again once ticket 01 has measured the cost.

## Tickets

| # | Ticket | Repository |
|---|---|---|
| 01 | [The measurements in DCS](tickets/01-measurements.md) | VMCT (this one) |
| 02 | [The simulated RWR, in the mission](tickets/02-simulated-rwr.md) | VMCT |
| 03 | [The bot](tickets/03-bot.md) | `VEAF/DCSServerBot` |
| 04 | [The site and the documentation](tickets/04-site-doc.md) | `VEAF/website-2026`, VMCT |
| 05 | [The real RWR, as an option](tickets/05-real-rwr.md) | to decide after 01 |

Ticket 01 decides the rest: 02 is written again from what it finds, and 05 may be dropped.
It needs David or a pilot in a cockpit, for the readings of a player's RWR.
