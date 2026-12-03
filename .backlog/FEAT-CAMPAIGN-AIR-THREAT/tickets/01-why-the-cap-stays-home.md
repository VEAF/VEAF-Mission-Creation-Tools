# 01 — Why the CAP does not come, and why there are too few

Status: ✅ done
Type: investigation then fix

## Cause (2026-12-01)

- **The CAP never leaves its circle.** A CAP is a `zone_defense` flight: a race-track over a zone and a watchdog (`veafSpawn.startCapWatchdog`) that gives an `EngageUnit` only to a target *its own aircraft detected* **and** that stands within the zone's radius of the zone's centre (`targetDistanceFromCapZoneCenter <= capZone.radius`). Nothing makes it fly toward a player outside the radius.
- **The radius is small**: `CAP_RADIUS` is 40 km at most, cut short of every enemy zone's air defence by 15 km (`capRadius`). The log says `red CAP over [Hama] from [Hama], radius 22 km, short of the air defence of [Abu al-Duhur]`, so a player at 40 km from Hama was out of reach.
- **Too few.** Campagne log, 2026-11-28 21:49 to 2026-11-29 18:00: four CAP flights (`red cap Hama` to `Hama 4`), always **one flight of two MiG-29A at a time** (wanted count `ceil(level / 3)`, the level being the fighters in the air; `max_flights` 4 is shared with the strikes). The first stayed up from 21:49 to 14:59 (17 h). Three were then shot down between 15:04 and 16:16 (an F-15E, then an F-16C), each replaced one to two minutes later; once red refused the 60 points (stock 154, reserve 100 kept) and sent the next 90 s later. The number of players in the air is not in the `CAMPAIGN` lines.

## To do

- Read the CAP's task and options in the campaign code (patrol zone, engagement range, `veafOpposition`): does the CAP leave its orbit for a player in its range, and how far.
- Count from the Campagne log (`CAMPAIGN DECISION` / `CAMPAIGN FLIGHT` lines, 2026-11-26 to 2026-11-29) how many red fighters were up at a time, against the number of players.
- Write the cause in this ticket, then fix it with a failing test first: engagement that commits toward a player in range; `cap_per_players` and `max_flights` retuned from the count.
- Docs: the campaign page. CHANGELOG entry.

## Done when

The cause is written, a red CAP commits on a player in its range, and the count of fighters follows the players; with tests.

## Flight check

On the Campagne server: an air-to-air armed blue pilot near a red zone is engaged by red fighters.
