# DCS runtime traps — things that raise no error and cost you an afternoon

Read this before writing anything that **places, delays, activates or lights up** something in a
mission. Everything here is a measured value with the date it was measured and the mistake it caused.
Nothing here is inferred from reading DCS's Lua: this repository has been wrong that way more than
once, and each time the error looked like working code.

Companion pages, each deeper on one subject:

- [`dcs-coordinates.md`](dcs-coordinates.md) — `x`/`y`/`z` mean different things in a mission table
  and in the runtime API. **The single most expensive confusion in this repository.**
- [`module-initialisation.md`](module-initialisation.md) — what is loaded when, and in what order.
- [`../exploration/DCS-UNATTACHED-PLAYER-ROLES.md`](../exploration/DCS-UNATTACHED-PLAYER-ROLES.md) —
  what a game master is, from the scripting side.
- [`../exploration/DCS-HOOK-ENVIRONMENT-BOUNDARIES.md`](../exploration/DCS-HOOK-ENVIRONMENT-BOUNDARIES.md)
  — what the hook environment can and cannot reach.

**Adding a trap is the point — but not on this page.** The traps that matter to someone building a
mission live in [`known-limitations.yaml`](../../src/python/veaf-tools/veaf_libs/data/known-limitations.yaml),
`kind: dcs`: that file ships in the executable and the MCP action `describe_known_limitations`
serves it, so an agent working without this repository sees them too. The sections below are
**generated** from it — edit the file, then run `poetry run python -m veaf_libs.known_limitations`;
a test fails when this page and the file disagree. When a DCS behaviour surprises you, write the
measurement rather than the conclusion: the value, the date, and what it broke.

Only the traps that concern **writing scripts** rather than building a mission are written by hand,
at the end of this page.

<!-- BEGIN GENERATED from src/python/veaf-tools/veaf_libs/data/known-limitations.yaml -->

## Spawning and timing {#spawning}

### `Disposition.getSimpleZones` counts vehicles as obstacles, honours neither its radius nor its clearance, and is not deterministic {#disposition-getsimplezones-is-a-lottery}

Measured **2026-09-26**.

The undocumented `Disposition` singleton is the only DCS API that knows where the forests are,
so it is what every scenery-aware placement in this codebase rests on. **It proposes points; it
does not answer questions**, and three of its four parameters mean less than they look.

Measured on GermanyCW-v6, `getSimpleZones(point, searchRadius, posRadius, attempts)`:

| Asked | What comes back |
|---|---|
| `searchRadius = 1000` | candidates at up to **2769 m** |
| `posRadius = 183` (clearance) | a candidate **blocked in 12 directions out of 12 at 10 m** |
| the same call, five times in a row | nearest candidate at **1335, 1476, 1404, 1355, 1293 m** — and a sixth found one at **153 m** |

The last line is the one that hurts: the scatter is not noise around a value, it is the
difference between "there is a clearing 150 m away" and "there is nothing within a kilometre".

The *small* query — "is there a patch of 5 m free within 20 m of this point?" — **is** reliable
and repeatable: 12 repetitions on the same points gave 0/12 against 12/12, with identical
candidate counts. So the singleton is dependable as a probe and unreliable as an oracle.

**But it counts VEHICLES, not just scenery — and that has invalidated more measurements here
than anything else on this page.** It answers "is there room free here", and a tank occupies
room. Measured in game on 2026-09-26 (GermanyCW-v6), the same points probed twice, seconds
apart, the only difference being whether the group was standing on them:

| group | with its vehicles | group destroyed |
|---|---|---|
| `combatZone_Brocken` EWR, 3 vehicles | **3 / 3 blocked** | **0 / 3** |
| `combatZone_Borkenberge_Hard` S-300, 14 vehicles | **12 / 14 blocked** | **0 / 14** |

Fifteen of seventeen vehicles reported as "standing in trees" were standing in nothing but each
other. A tight SAM battery cannot pass this test wherever you put it, so **any count of "units
in scenery" taken after a spawn is largely a count of groups blocking themselves**. Three such
figures — 81, then 76, then 69 — were published before this was found.

It also explains, and disposes of, a "blindness" reported earlier the same day: probed from
inside `veafUnits.settleGroup` witness points answered "clear" and answered "blocked" one second
later. `settleGroup` runs **before the units exist**; the control ran after they had spawned.
Two different questions, not a singleton that lies.

**So probe where no vehicle of the group exists yet** — which is where `settleGroup` probes
anyway. Measured there, vehicles genuinely under trees on arrival were **22**, not 76, and
**4** after `settleGroup` had done its work.
**The clearance you ask for decides whether it answers at all.** Same point, varying nothing but
`posRadius`:

| asked | 5 | 10 | 20 | 40 | 80 | 120 | 200 | 300 |
|---|---|---|---|---|---|---|---|---|
| candidates over 3 draws | 30 | 30 | 30 | 30 | 30 | 30 | 21 | **0** |

Ask for a group's own footprint — 58 to 486 m on real groups — and it returns nothing, every
time. This is what made `veafUnits.settleGroup` inert: 31 calls in one activation of 25 combat
zones, **one** group translated, 30 giving up with no candidate to examine.

Some places are out of reach entirely: for them it returns **zero at every clearance, down to
5 m**, and no parameter will help.

A blindness inside the spawn's own call stack was reported on 2026-09-26 and **did not survive
remeasurement** the same evening: the same witness points answer the truth from inside
`settleGroup`, before and after its large draws, with 25 zones firing at once. Over 20 groups,
17 get candidates in flight, and replaying the identical queries from a quiet frame recovers
none.

**What to do:** **Use the small query as a probe, and never use the large one to find a clearing.** To find
open ground, sweep the neighbourhood yourself — offsets on rings of growing radius, closest
first — and ask the small query about each point you would use. It is 0.38 ms a call against
12 ms for the large one, and it gives the same answer every time. This is what
`veafUnits.settleGroup` does since FIX-PLACEMENT-IGNORES-SCENERY ticket 12, and what
`veafGrass.findClearBearing` asks about a FARP escort's wanted spot since
FIX-PLACEMENT-MOVES-ON-CLEAR-GROUND ticket 03 — reading that spot off the nearest large-query
candidate never worked: the nearest one measured in game was 43.9 m away.

If you do use the large query, treat what it returns as *suggestions*: verify every point with
the small query, draw several times and merge, ask for little clearance (21 candidates at 200 m,
none at 300 m), and never let the radius or the clearance you asked for stand in for a
measurement.

Moving the query out of the spawn flow is **not** required, and was measured to buy nothing.
Deferring the spawn itself is a trap in its own right — the group name a spawn returns feeds
`veafSkynet.declareSpawn`, convoy routing and `veaf.readyForCombat`, so delaying creation
silently empties all three.

*What it cost:* Three rounds on the same defect, two of them shipped green and inert. Ticket 08 of
FIX-PLACEMENT-IGNORES-SCENERY assumed the **radius** was honoured, so its acceptance test could
never pass and it displaced nothing, ever. Ticket 10 assumed the **clearance** was honoured and
wrote it into a comment — "a candidate is scenery-free by construction" — and translated groups
into the middle of woods; released in 6.25.0, measured inert the same day.

### A grid of scenery probes 50 m apart steps over a copse; 25 m apart it does not {#scenery-probe-grid-steps-over-copses}

Measured **2026-09-28**.

The small `Disposition.getSimpleZones` probe answers "blocked" only where its whole 20 m disc is
covered, so a wood smaller than the gap between two probes can sit between them unseen. Measured
on Caucasus, on an empty mission, 12 points compared with rings probed every 20 m:

| probe spacing | worst error on the clear radius |
|---|---|
| 25 m | −20 / +10 m |
| 50 m | **+130 m** — 170 m promised where a copse stood 60 m away |
| 200 m | **+200 m**, several points |

Costs, same session: **0.15 to 0.17 ms** a probe on an empty Caucasus mission, **190 ms** a call
across `dcs-serve` whatever it carries. On GermanyCW the same sweep ran at about **0.3 ms** a
probe (1.45 M cells in 8 min), in line with the 0.38 ms measured there on 2026-09-26.

**What to do:** Sweep at 25 m where groups are placed, and never read a clear radius off a coarser grid. Batch
thousands of probes per call: the call, not the probe, is what costs.

*What it cost:* The whole-map 200 m pass FEAT-CLEAR-GROUND-AT-AUTHORING first planned would have promised
clearings in woods; ticket 01 measured it before it was built.

### A late-activated group is fully visible to the scripting API before it is activated {#late-activated-group-is-visible}

Measured **2026-09-21**.

On a group whose activation was still thirty seconds away:

| Asked | Answer |
|---|---|
| `coalition.getGroups(side, category)` | **returns it** |
| `Group:isExist()` | **true** |
| `Unit:isExist()` | **true** |
| `Unit:inAir()` | **true** |
| `Unit:isActive()` | **false** — the only one that tells the truth |

`lateActivation = true` hides a group from the map and from nothing else.

**What to do:** When sweeping for real units, test `Unit:isActive()`. `veaf.isUnitAlive(unit)` already does it
(`unit:isExist() and unit:isActive()`) and is the right thing to call.

*What it cost:* The one shipped product bug on this list: `veafSkynet.listHostileAircraft` reported a parked,
unactivated intruder as an airborne contact, so the spotter network woke real SAM sites for an
aircraft that did not exist — in every mission using late activation.

### `start_time` on an aircraft group does not delay its spawn {#start-time-does-not-delay-an-air-spawn}

Measured **2026-09-21**.

A group with `start_time = 90` in the mission table was **airborne at t = 9 s**. Late activation
is no substitute: the group stops being drawn, never stops being seen (entry above).

**What to do:** The only real delay is not putting the group in the mission at all, and building it with
`coalition.addGroup` from a scheduled function.

*What it cost:* Two failed attempts in a row at the same requirement.

### The mission's `start_time` is on the theatre's clock, with a fixed offset {#mission-clock-is-theatre-local}

Measured **2026-09-24**.

Caucasus 2022-06-29 at 01:28 is pitch dark (sunrise 01:43 UTC there), so not UTC. GermanyCW,
Ramstein 1980-06-01 at 04:58 is dawn with the sun not up: UTC+2 (sunrise 03:28 UTC; +1 would
have put the sun 30 min up). One fixed offset per map — `veafTime.getTimezone()` in game,
`weather_injector/utils/theatre_offsets.py` at build. Not the IANA zone: DCS models no daylight
saving time. GermanyCW was measured in June only; whether DCS keeps +2 in winter is not known.

**What to do:** Write a mission start time in the theatre's local time; the `sunrise…` / `sunset…` weather
variants already do (since FIX-SCRATCH-MISSION-FINDINGS 02).

*What it cost:* Every solar-time weather variant of every v6 mission started 2 to 4 hours early until 02 fixed it.

### Some static types placed without a `shape_name` are refused at mission load, and the object never exists {#static-without-shape-name-is-refused}

Measured **2026-09-28**.

`dcs.log` at load: `ERROR APP (Main): unknown static shape_name, category Fortification, type:
.Command Center` (and `category Warehouse, type: .Ammunition depot`). DCS does not create the
object, and nothing in the mission file, the build or a scripting call says so afterwards.
Many other types spawn without the field (Warehouse, Bunker, Barracks 2, Fuel tank, Tank, aircraft
statics): DCS resolves the shape itself for most types, not all.

**What to do:** Write the `shape_name` the Mission Editor writes — the unit database carries it for every static
(`dcsUnits.yaml`, from the datamine's `ShapeName`). `add_group` writes it, and `validate` reports a
static that lacks it.

*What it cost:* 4 objectives of GermanyCW-v6, placed by the MCP before it wrote the field, missing in game; a combat zone drew 4 elements from 3.

### A helicopter added by script on open ground takes off on its own unless it is `uncontrolled` {#scripted-helicopter-leaves-the-ground}

Measured **2026-10-02**.

Five Mi-8MT added with `coalition.addGroup` on the Kobuleti runway, side by side, watched for
five minutes:

| Group data | What DCS did |
|---|---|
| no route | engine started at once, **hovered 5–12 m up** for five minutes |
| one `TakeOffGround` point | sat cold, engine started at T+80 s, **took off at T+278 s**, landed at T+466 s |
| one `TakeOffGroundHot` point | took off at T+11 s, landed at T+193 s |
| `TakeOffGround` + `uncontrolled = true` | stayed on the ground, engine off |
| category `AIRPLANE` | refused: `Invalid Unit Module: "Mi-8MT"`, no group |

None of this raises an error: the group exists, `isExist()` is true, and a helicopter meant to
sit as a target is gone a few minutes later.

**What to do:** To keep a scripted helicopter where it was put, give it one `TakeOffGround` waypoint **and**
`uncontrolled = true`. Whether the controller's `Start` command then wakes it up is not measured.

*What it cost:* Measured for FEAT-HELICOPTER-SPAWN (DCS-SESSION-TODO R23): the obvious fix — submitting the
group under `HELICOPTER` — would have produced a hovering helicopter.

### A scripted helicopter given a `Land` waypoint lands on the nearest airfield's parking, not on the point {#helicopter-land-waypoint-goes-to-the-nearest-airfield}

Measured **2026-10-02**.

A Mi-8MT added by script on the Kobuleti runway with a waypoint of type `Land`:

| `Land` point | What it did |
|---|---|
| 1.2 km away, at the other end of the runway | passed 291 m from it, came back round, landed **1 678 m from it** on Kobuleti's parking |
| 3 km away on open ground, 2.85 km from the field | passed 193 m from it at 59 m/s, turned back, landed on Kobuleti's parking again |

(DCS-SESSION-TODO R24, R25.) No error: the group exists, it is on the ground, not where it was sent.

**What to do:** Give the helicopter a `Land` **task** (`{ id = "Land", params = { point, durationFlag } }`) on a
turning point instead of a `Land` waypoint.

*What it cost:* The first two readings of `task transport` (FEAT-HELICOPTER-SPAWN).

### A scripted helicopter given a `Land` task in a forest hovers at its edge and never lands {#helicopter-hovers-at-a-forest-edge}

Measured **2026-10-02**.

A Mi-8MT given a `Land` task on a point inside a forest, near Kobuleti, flew to it, slowed, and
then hovered **8 to 34 m above the open field at the forest's edge, 106–121 m from the point**,
for minutes, without touching down (DCS-SESSION-TODO R26, R27; David watching). The same task on
open grass put it down 30 m from its point in 90 s (R28).

**What to do:** Send a helicopter to open ground. `task transport` moves the landing point to a clearing within
300 m when the scenery search finds one, but that search accepts gaps of 10 m, and the DCS call
under it is a lottery (`disposition-getsimplezones-is-a-lottery`).

### `StaticObject.getByName` keeps returning a static after its destruction {#destroyed-static-is-still-returned-by-getbyname}

Measured **2026-10-01**.

A static destroyed in game is still found by name: `StaticObject.getByName` returns an object whose
`isExist()` is **false** and `getLife()` is **0**, and which still answers `getCoalition()`.
Measured on Caucasus with a red `Ural-375` static blown up by `trigger.action.explosion` (power 500):
10 s and 70 s after the explosion, both reads gave `isExist=false life=0`.

**What to do:** Never take "found by name" for "still there": test `isExist()` and `getLife() > 0`.
`veafCombatZone.getStandingStatic` does both, and is what the combat zone watchdog and its F10
report now use.

*What it cost:* The combat zone watchdog counted every static it found, so **a zone holding a static never
completed** — and the F10 report kept listing the destroyed targets. Found by the test mission of
FEAT-OBJECTIVE-MISSION-PROMPT, whose static zone stayed open with its truck destroyed.

### `world.searchObjects` still finds ground units after their destruction {#destroyed-units-are-still-found-by-searchobjects}

Measured **2026-10-06**.

A volume search (`world.searchObjects(Object.Category.UNIT, …)`) around a garrison destroyed by
explosions keeps returning its units with their coalition, as if they still held the ground.
Measured on Caucasus at Senaki with a red garrison killed by `-shell`: without a filter the zone
stayed contested by red for minutes, two blue M1A2 in it and no live red unit on the F10 map; with
`isExist()` and `getLife() >= 1` tested, the same search right after the last death answered nobody.
Which of the two tests rejects the wrecks was not isolated.

**What to do:** Filter every object a search returns: `isExist()` true and `getLife()` at least 1.
`veafCampaign.holdsGround` does both.

*What it cost:* A campaign zone whose garrison was destroyed could never be captured: the wrecks held it for the
side that had lost it. Found in the first two-mission test of FEAT-MULTI-MISSION-CAMPAIGN.

### `Unit.getByName` answers nil for units that share a name {#unit-getbyname-misses-units-sharing-a-name}

Measured **2026-10-06**.

DCS accepts two units with the same name — it spawns both — but then resolves neither by that name.
On the v6 demo test mission, `[r]-Armored Platoon#10344` held two units both named
`[r]-Armored Platoon#10344 - MBT T-72B` (ids 200108 and 200109): `Unit.getByName` of that name
returned **nil**, and `veaf.findUnitsInCircle`, whose result is keyed by name, returned it once.
A first reading on 2026-10-05 blamed the « [CH] » vehicle pack; the units it could not resolve had
duplicate names.

**What to do:** Give every unit a unique name — `veafSpawnGround` numbers them `<group> - <type> #<n>` since
FIX-DUPLICATE-UNIT-NAMES. And once you hold the object — from `coalition.getGroups`,
`Group:getUnits`, a search — act on the object rather than looking it up again by name, as
`veafSpawn.destroy` (radius) and `veafMove.changeTanker` do since FIX-DEMO-RECETTE-FINDINGS.

*What it cost:* `_destroy, radius 2000` (`-menage`) left both tanks alive at 1 358 m and 1 405 m: the name lookup
missed them, and nothing said so.

### An aircraft spawned with a single waypoint and no task lands at the nearest airfield {#aircraft-at-the-end-of-its-route-lands}

Measured **2026-10-01**.

A group whose route is one waypoint at its own position has reached the end of its route the
moment it exists, and DCS does what it does then: it lands. Measured in the Tacview of *Ligne
rouge d'At Tanf*: the Sayqal QRA pair of MiG-29S appeared at **5 262 m**, descended in turns,
flared on runway 090 at 695 m and was gone **four and a half minutes** after appearing — three
scrambles (2 700 s, 3 990 s, 5 160 s), no interception. Nothing raises; the group simply never
does what it was placed for.

**What to do:** Give a flight a route that keeps it busy (an orbit, a `SwitchWaypoint` loop) and a task. A QRA or
an air wave does it for a group tasked `CAP` or `Intercept` whose route engages no aircraft: it is
cloned with the `zone_defense` role (FEAT-AIRCRAFT-ROLES), and the build says so. Any other group
placed this way still lands.

*What it cost:* Three scrambles of a QRA that defended nothing, on a mission built by the MCP's `create_qra`.

### `land.getHeight` never answers below 0: ground under sea level reads 3 m on Syria {#dcs-ground-is-never-below-sea-level}

Measured **2026-10-01**.

The whole Syria map swept every 250 m (12.1 M points, `veaf-tools dcs terrain-sweep`) holds no
height below 0: the sea reads 0, and every point measured where the real ground lies under sea
level reads **exactly 3 m** — Lake Tiberias (real surface about −210 m), the Jordan valley at
Beit She'an, Jericho (about −250 m), the north of the Dead Sea (about −430 m). The real figures
are approximate, from general knowledge; the DCS ones are measured.

**What to do:** Take a ground height from DCS's terrain (`terrain_elevation`), never from a real-world source:
in the Jordan rift the two differ by hundreds of metres, and it is DCS's that the aircraft flies
over.

*What it cost:* None yet — found while sweeping the elevation grid. A briefing that took a target's altitude from a
real-world map would have given a negative figure DCS does not have.

### A static created by script shows on the F10 map even when it is submitted `hidden = true` {#dcs-scripted-static-ignores-hidden}

Measured **2026-09-19**.

Measured by Tripack on a v6 Cyprus mission, from a blue Hornet slot and as Tactical Commander
(#953): the neutral sandbags placed **hidden** in the Mission Editor and touched by no script stay
off the map, while the identical ones a combat zone puts back — removed by deactivating the zone,
recreated by activating it again — are on the map. VEAF submits `hidden = true` to
`coalition.addStaticObject` for them (`test_the_static_the_zone_puts_back_is_still_hidden`), so it
is DCS that does not apply it to an object a script created. A **group** behaves the other way,
measured on 2026-10-03: a Su-27 pair `hidden = true` in the editor, recreated twice by
`coalition.addGroup` as a QRA, never showed on a blue F10 map (`optview_all`) that did show a
non-hidden red Shilka and red MiG-29S. DCS keeps `hidden` on a recreated group, drops it on a
recreated static.

**What to do:** Keep a decoration that must stay hidden out of every combat zone, or name it so that no zone takes
it over: the editor's own copy is the only one DCS hides.

### An aircraft spawned a few metres above the ground is not lifted: it flies into what stands there {#aircraft-spawned-too-low-is-not-lifted}

Measured **2026-10-03**.

`coalition.addGroup` takes an aircraft's altitude as given. A MiG-21 spawned 15 m above flat
farmland in Caucasus (`_spawn cap, side red, alt 2`) was in the air, hit shrubs and trees within a
second (`HIT` on `SHRUB`, `GREEN_ASH`, `EUROPEAN_BEECH`) and crashed (`PILOT_DEAD`, `CRASH`).
Nothing raises: the spawn succeeds and the aircraft dies.

**What to do:** Spawn an aircraft well above what stands on the ground. Not being under the terrain is not enough.
VEAF floors every aircraft it gives a role (`-cap`, a QRA or a wave defending its zone) at
`veafAircraftSpawn.MINIMUM_CLEARANCE_METRES` (150 m) above the ground under its spawn point, spawn
and patrol alike; the MiST-derived spawner lifts a requested altitude into a band for the same reason.

*What it cost:* `FIX-AIR-SPAWN-ALTITUDE-GUARD` had to choose between refusing and lifting; this measurement is what
settles that refusing only a point under the terrain leaves the crash in place.

### `trigger.smokeColor` and `trigger.flareColor` keys are `Red`, `Green`… — `RED` is nil, and DCS then refuses the call {#colour-enums-are-capitalised}

Measured **2026-10-03**.

Read in game: `trigger.smokeColor` is `Blue=4 Green=0 Orange=3 Red=1 White=2` and
`trigger.flareColor` is `Green=0 Red=1 White=2 Yellow=3`. `trigger.smokeColor.RED` is `nil`, and
`trigger.action.smoke(point, nil)` raises "Parameter #2 (color) missed" — inside a scheduled
function that is a line in `dcs.log` and no smoke. The two tables also disagree from 3 up: smoke 3
is orange, flare 3 is yellow; smoke 4 is blue, and there is no flare 4.

**What to do:** Write the keys as DCS does, and never pass a smoke colour where a flare colour is expected beyond
red, green and white.

*What it cost:* Every coloured smoke and flare asked from a VEAF map marker, and the smokes and flares of `-farp`,
failed this way until `FIX-IN-GAME-SESSION-2026-10-03`; the unit tests compared `nil` with `nil`.

### A Group or Unit object kept in a script follows its id: a group created later with the same id answers for it {#a-dcs-object-is-its-id}

Measured **2026-10-03**.

A DCS object handed to a script is `{ id_ = n }` and nothing more. A combat zone deactivated
(`Group:destroy()`) and activated again respawned its SA-6 under a new name, `#10211` → `#10212`,
with the template's group id, 44, both times. The `Group` object Skynet had kept for `#10211`
then answered `isExist() == true`, `getSize() == 5` and `getName() == "…#10212"`, while
`Group.getByName("…#10211")` returned nil. Nothing raises: the old object simply speaks for the
new group.

**What to do:** Never take "the object I kept still exists" for "the thing I kept still exists". Look it up by
name, or compare the name it answers with the one you stored — which is what the Skynet sweep of
`veafSkynetIadsHelper.lua` does since FIX-IN-GAME-SESSION-2026-10-03.

*What it cost:* The vanished-sites sweep, written to drop a deactivated zone's SAM site from the IADS, kept every
such site for the rest of the mission: one more site per deactivation and reactivation.

### A heavy aircraft spawned on a `SmallSizeFighter` stand (`Term_Type` 100) is moved elsewhere without a word, or seated inside a hangar {#heavy-aircraft-on-a-small-fighter-stand-is-moved-or-clips}

Measured **2026-10-03**.

`coalition.addGroup` accepts the request and raises nothing either way. Three C-130s on GermanyCW,
each asked for the free type-100 stand of one airfield (`parking` = its `Term_Index`), read 10 s later:

| Airfield, stand | Where the C-130 ended up |
|---|---|
| Wittstock #97 | on the stand, 1.8 m off it — **2 m from a `HANGAR_COVERED_02_GREEN`**, i.e. inside it |
| Altes Lager #93 | **1 473 m away**, on stand #67 (type 104) |
| Bremen #13 | **339 m away**, on stand #1 (type 104) |

Type 100 is not Syrian only, as the parking captures of Caucasus, Persian Gulf and Syria
suggested: GermanyCW has some too (Ramstein, Wittstock, Altes Lager, Bremen at least).

**What to do:** Seat an aircraft only on the stand types its airframe fits: the tools offer 68, 72 and 104
(`AIRCRAFT_STAND_TYPES`) and leave 100 out. After spawning on a named stand, read the unit's
position back rather than trusting the stand you asked for.

### `Airbase:getPoint()` lands about a kilometre from the runways' centre {#airbase-getpoint-is-not-the-runways-centre}

Measured **2026-10-08**.

On 13 theatres, the point `getPoint()` returns for an airdrome is 300 m to 1.4 km (median per
theatre) from the middle of its runway thresholds, where the terrain's reference point — what the
Mission Editor and the `dcs-world-schema` reference data give — sits at a median 0 m. Nothing
says so: it is a valid point on the airfield's side. VMCT's airfield positions were captured with
`getPoint()` until FEAT-DCS-REFERENCE-DATA moved them to the reference point.

**What to do:** For "where is this airfield", use the shipped positions (`list_airfields`), which are the
reference points. In game, take a runway's position from `Airbase:getRunways()` rather than
`getPoint()` when the runway is what matters.

### `coalition.addGroup` with the name of an existing group replaces it {#addgroup-with-an-existing-name-replaces-the-group}

Measured **2026-10-08**.

A two-truck group spawned, then `coalition.addGroup` called again with the same group name and three
trucks: one group of that name afterwards, **the same group id**, three units, and the first group's
units gone (`Unit.getByName` nil) — in the same call and three seconds later.

**What to do:** Rebuilding a group under its own name is a replacement, not a duplicate; it is how the convoy merges
its unarmed vehicles back. It cannot carry damage over: the units come back whole.

### `land.getSurfaceType` answers `RUNWAY` for a whole airfield's concrete: taxiways, aprons and stands too {#an-airfields-concrete-is-all-runway-surface}

Measured **2026-10-09**.

Sampled every 20 m over 4 km around Batumi and Senaki-Kolkhi (Caucasus), with the fiddle hook:
all 12 of Batumi's stands and all 70 of Senaki's stand on `RUNWAY`, and `RUNWAY` cells reach more
than 300 m from the runway centreline — 1 059 cells at Batumi where the runway alone (2 070 × 60 m)
makes about 310. A terrain check that accepts `RUNWAY` (`veaf.DRIVABLE_TERRAIN`, kept for the dams
DCS reports as `RUNWAY`) therefore places vehicles on runways, taxiways and parking alike: on
*Kolkhida* mission 1 a Patriot on Batumi's runway and armour on Senaki's.

**What to do:** To keep something off an airfield, refuse the `RUNWAY` surface for each unit's own position
(`veafCampaign.isOnConcrete`), not only for the group's anchor: a group spreads its units around it.

### AI groups starting hot on Senaki-Kolkhi's open stands deadlock on the taxiway {#ai-groups-deadlock-on-senaki-open-stands}

Measured **2026-11-16**.

Senaki-Kolkhi's free stands with the lowest `Term_Index`, 2 to 6, are open stands (`Term_Type` 104)
lined on the strip that leads to the runway threshold; 7 to 69 are mostly shelters (68). DCS seats
a group added by script on the stand its unit's `parking` asks for. Measured through dcs-bridge:

| Stands | Result |
|---|---|
| 2-6 imposed: 2 MiG-29A, 2 MiG-27K, 1 Tu-22M3, three groups | deadlocked on the strip |
| none imposed (DCS chooses): MiG-29A on 2 and 4, Tu-22M3 on 6, MiG-27K in shelters 14/15 | the MiG-27K leave; the MiG-29A and the Tu-22M3 deadlocked 7 min and more |
| MiG-29A in shelters 15/16, Tu-22M3 alone on 6 | all take off |

Nothing is raised or logged: the aircraft just stop, 70 m apart.

**What to do:** Seat fighters in shelters first and keep the open stands for aircraft too large for a shelter
(`getParking` gives no stand size, so they are listed by type). The campaign does so since then.

*What it cost:* The dynamic campaign's raid package (BARCAP, SEAD, bomber) never left Senaki.

### A client helicopter placed on an aircraft stand is seated elsewhere when the player takes the slot {#client-helicopter-on-an-aircraft-stand-is-seated-elsewhere}

Measured **2026-10-10**.

Two CH-47F (`CH-47Fbl1`) client slots, `TakeOffParking` on `Term_Type` 104 stands of Caucasus, the
unit's `parking` the stand's `Term_Index` (checked against `Airbase:getParking()` in the running
mission: Term_Index 24 is Kobuleti's stand 24, Term_Index 6 Batumi's stand 6). Taken by a player and
read back through the fiddle hook:

| Stand asked | Where DCS seated it |
|---|---|
| Kobuleti #24 | **1 201 m** from the stand, 209 m from the airfield's reference point |
| Batumi #6 (2026-10-09) | 244 m from the stand |

Nothing is raised or logged. The same slots set to `TakeOffGround` 40 m from the stand were seated
exactly there (40 m).

**What to do:** For a helicopter that must start at a given place — inside an airfield's CTLD logistic circle, for
one — use a ground start (`TakeOffGround`, `From Ground Area`) at that point, not a stand. After a
stand start, read the unit's position back rather than trusting the stand.

*What it cost:* A CH-47F on Kobuleti's stand 24, the very centre of the field's 250 m CTLD logistic circle, started
1.2 km outside it: no crate and no troops offered (Kolkhida test mission, R47 item 1).

### « SCENERY REMOVE OBJECTS ZONE » (`a_remove_scene_objects`) leaves the forest standing {#scenery-remove-objects-zone-leaves-the-forest}

Measured **2026-10-12**.

A zone of 80 m around a FARP in a wood, and the editor's action removing the scene objects in it
one second after mission start (`triggerOnce`, `c_time_after(1)`, `objects_mask` 1 « TREES ONLY »,
the shape the Marianas v5 used for its Tinian FARP and DCS's own mission generator writes). Single
player, looked at from the F12 view:

| Where | Call | Trees within 80 m |
|---|---|---|
| MarianaIslands, Merizo (-22300, -12450) | the trigger | still there, up to the FARP's square |
| Caucasus, near Batumi (-353825, 620825) | the trigger | still there |
| the same | `a_remove_scene_objects(<zoneId>, 0)` (« ALL »), called in the server's mission environment | still there |
| the same | `a_remove_scene_objects("<zone name>", 0)` | still there |

The trigger did fire — its `mission.trig.func` entry cleared itself — the zone was where it should
be (`trigger.misc.getZone`: centre and 80 m radius), every call returned without error, and
`dcs.log` says nothing. Why the forest is not removed is not known: the action is implemented in
the engine, not in Lua.

**What to do:** Do not count on clearing trees by trigger. Put a FARP on ground that is already clear: `add_farp`
moves a pad off scenery where the clear-ground catalogue covers the place, and
`veaf-tools dcs farp-spot` lists flat, clear spots near a point in DCS.

*What it cost:* `add_farp` gained a `clear_scenery_radius` option built on this action (FIX-FARP-PLACEMENT ticket
02, #1125); it removed nothing on two maps and was taken out before any release.

### The small `Disposition.getSimpleZones` query can say « no room » on open grass {#disposition-small-query-blocks-open-grass}

Measured **2026-10-12**.

The small query — a free 5 m spot within 20 m — was taken as the measure of trees
(`disposition-getsimplezones-is-a-lottery`). Near Sukhumi on Caucasus (-223575, 567550), with no
unit and no building within 80 m, it found **0 free points of 48** on rings of 40 to 70 m around a
FARP, and 0 of 48 at a point 300 m away, while the F12 view showed open grass around the pad. On
the same day, on MarianaIslands, it answered 10 of 10 at the spot the Marianas v6 probe had chosen
for FARP Merizo.

**What to do:** A point the small query calls free is free; a point it calls blocked may not be. Treat its « no »
as « not shown free », and look in game before concluding that a place is wooded.

*What it cost:* `veaf-tools dcs farp-spot` keeps only the points this query calls free: it can miss a usable spot.
Neither what it lists nor what it leaves out has been checked by eye yet.

### On Syria, `Disposition.getSimpleZones` does not see some forests (Akamas peninsula, Ceyhan) {#disposition-blind-to-akamas-forest}

Measured **2026-11-12**.

The probe every clear-ground tool rests on answers "free" inside a wood it cannot see. Measured on
Syria, on the Akamas peninsula (Cyprus):

| Asked | Answer |
|---|---|
| `veaf-tools dcs clear-ground-sweep`, 6 km around (x=13764, y=-326975) | **0 blocked cells of 58 081** |
| `veaf-tools dcs clear-ground-check` on the Akamas range of the Syria Open Training | its vehicles **on clear ground** |
| in game (David), a T-72 at (13404, -326775) | **in the middle of a wood** |

A second forest, 8 km east of the Ceyhan FARP (Turkey, near MGRS YF69):

| Asked | Answer |
|---|---|
| `veaf-tools dcs clear-ground-check` on the whole Syria Open Training, 2026-11-12 | 11 vehicles off clear ground, all of them sanctuary groups: the 8 vehicles of the Ceyhan helicopter range, around (218900, 11100), **on clear ground** |
| in game (David, 2026-11-15), the same range, unmoved | **in the middle of a forest** |

So on Syria a clean `clear-ground-check` — "0 vehicles in the scenery" — proves nothing where the
probe is blind. Two forests are measured; which others of the map it misses is not.

**What to do:** Run `veaf-tools dcs forest-check <mission.miz>` as well: it reads the forests from the map files
installed with DCS (the `Trees` meshes of `surface/<map>.surface5`, the data the F10 "Map" view
draws), without launching the game. Measured on 2026-11-16 against six places known in game on
Syria: the old Ceyhan range (219000, 11000), a wood at (212316, 2506) and the Akamas T-72
(13404, -326775) come out in a forest; open hills at (212916, 9506), the Ceyhan FARP (221016, 2506)
and the current Akamas range (14640, -314461) do not. It sees forests only: for buildings and lone
trees, look at the placed vehicles in game before trusting a range or a defence. One capture of the
F10 map in its "Map" mode around the placed units settles it, and its cursor readout gives the
mission coordinates to place by.

*What it cost:* The Akamas firing range of the Syria Open Training stood in the trees, reported by a player on the
VEAF Discord (thread 1570181686451507230); it was moved to the Polis plain and checked by smoke in
game (VEAF-Open-Training-Mission-Syria-v6 `bee652e`, 2026-11-12). The Ceyhan helicopter range of the
same mission stood in a forest too, reported by David after flying it (2026-11-15).

### An air start with a single waypoint flies north, whatever its unit's `heading` {#air-start-flies-toward-its-second-point}

Measured **2026-10-12**.

A player slot, A-10C II, air start, one `Turning Point`, unit `heading` π (south). Taken in single
player on MarianaIslands, it flew **north**. The Mission Editor never writes that case: in the
Marianas v5 it saved, every air start with two points or more has its unit `heading` equal to the
bearing of its second point (13 groups), and every air start with one point has heading 0 (10
groups). The same slot with a second point 10 km due south appeared with its nose at **180.3°**,
tracking 180.5° (Caucasus, read through the bridge 10 s after spawning).

**What to do:** Give an air start a second waypoint on the wanted heading; `add_player_slot` does it.

*What it cost:* The A-10 of the FIX-FARP-PLACEMENT test mission started heading away from the FARP it was meant to
look at, and had to turn back over 40 km.

### `math.randomseed` does not exist in a mission script, and `math.random` differs at every launch anyway {#math-randomseed-is-not-in-the-mission-environment}

Measured **2026-11-03**.

A mission cannot seed its random draws: `math.randomseed` is nil in the mission scripting
environment, even with `os` left reachable by `MissionScripting.lua`. Deduced, not read directly:
a seeding function whose only `nil` return before testing `os` was its `math.randomseed` guard
returned `nil` three times, with `os` reachable. The guard `veaf.lua` has carried since 2021
(`if l_os and l_os.time and math.randomseed`) has therefore never seeded anything.

It does not matter for drawing: measured on DAVID-BUREAU with *Marteau du Golan*'s training version,
three launches in one DCS session, the first `math.random(1000000)` after `veaf.lua` loaded gave
256387, 586566 and 119054, and the combat zones drew different groups (FEAT-ROLE-TRAINING-VARIANTS 05).

**What to do:** Nothing to do: rely on `math.random`. Do not write code that seeds it, or that needs the same
sequence twice — a replay cannot be forced.

### DCS removes an AI aircraft about 3 minutes after its `ai abort mission`, with no death event {#aborted-ai-aircraft-removed-after-three-minutes}

Measured **2026-11-17**.

On the persistent campaign's second server evening (Syria), red aircraft spawned at Taftanaz never moved and
aborted on the ground. In the server's Tacview recording the MiG-29 #2 of three CAPs aborted at 21:05:41 and
were removed at 21:08:41; the Tu-22M3 aborted at 21:29:53 and was removed at 21:32:53. `dcs.log` holds no
`crash`, `dead` or `kill` for them: the group simply stops existing.

**What to do:** Do not read "the group no longer exists" as "shot down": tell it from a death event seen on one of its units.
The campaign's raid and helicopter followers say "destroyed" or "gone" since FIX-CAMPAIGN-SECOND-SERVER-FLIGHT
ticket 09.

*What it cost:* A raid that never took off was logged "destroyed", and the evening's debrief counted it as shot down.

### A static building has a fixed life, `trigger.action.explosion` removes 2.5 x `power` of it, and the blast only counts on the model {#static-building-life-and-local-blast}

Measured **2026-12-04**.

Measured on David's DCS through the bridge (test mission `VEAF-Test-Usines`), `getLife()` of a fresh static:

| Type | Life | Explosion `power` that kills it, centred |
|---|---|---|
| Workshop A | 1600 | 700 (600 leaves 100) |
| Tech combine | 1000 | 400 |
| Tech hangar A | 500 | 200 |
| Warehouse | 400 | 200 (100 leaves 150) |
| Fuel tank | 5 | 100 or less |
| Tank | 5 | 100 or less |

`trigger.action.explosion` removes **2.5 x `power`** of life, the same factor for every type (8 steps, 100 to 800,
one fresh building and one fresh position per step; a destroyed building left in place spoils the next shot at
the same spot).

**The damage is local to the model.** An explosion 10, 20 or 80 m from the origin of a Workshop A did nothing, one
at 40 m did as much as one at the centre: the origin of a shape is not its middle, and the blast must land on the
model.

A real weapon, four AI F-16C with four `{GBU-31V3B}` each, task `Bombing` pushed through the controller: Workshop A,
Tech combine, Tech hangar A and Warehouse were all destroyed, confirmed in the game. No type of the campaign's
factories and depots resists a 2000 lb bomb.

**What to do:** Before blaming a type, read the impact lines of the debug log (`[CAMPAIGN FLIGHT]`, `ends N m from <target>`): a bomb
that ends beyond a few tens of metres from the model did nothing to it. Not measured: the other `Fortification`
statics, and the number of bombs a building takes.

*What it cost:* A report of 2026-12-03, a building at Al-Safira that "4 x 2000 lb did not destroy", was taken for a type too tough
for the campaign. It was most likely a miss. The campaign debug log now says where each bomb and missile ends and
how far from the nearest target (lot FEAT-CAMPAIGN-IMPACT-LOG).

### Groups spawned on the same runway wait their turn: the gap between their spawns does not space their take-offs {#runway-starts-wait-their-turn}

Measured **2026-12-08**.

Four flights spawned `From Runway` at Akrotiri, 30 s apart (a B-1B, then two F-15C, two F/A-18C,
two F-15C), all on the same runway threshold. None spawned into another: DCS held each on the
ground until the runway was clear.

| flight | spawned | took off |
|---|---|---|
| B-1B | 0 s | 106 s |
| escort | 30 s | 169 s |
| SEAD | 60 s | 235 s |
| BARCAP | 90 s | 299 s |

Each flight lifted off some 65 s after the one before, whatever the spawn gap.

**What to do:** Spawn a package's flights on the runway one after the other and let DCS queue them; do not expect
the spawn gap to set the take-off gap. A flight started from a parking stand taxis for minutes
instead.

*What it cost:* The campaign raids started from the parking and their flights reached the hold minutes apart
(FIX-CAMPAIGN-RAID-EFFECTIVENESS 02).

### A B-1B spawned `From Runway` at Hatay never moves: DCS finds no taxi path as wide as its wingspan {#b-1b-finds-no-taxi-path-at-hatay}

Measured **2026-12-10**.

Two B-1B added by script `From Runway` at Hatay, on the Campagne server (`Campagne_Oronte`). The same
second, `dcs.log` says twice:

`WARNING FLIGHT (Main): Hatay: No path found for 'B-1B' … from parking 'None' (for airplane) 0.000 X 0.000 m (index:0) to runway '04' (index:1) with width=41.670 m`

41.67 m is the B-1B's wingspan. The aircraft never moved, and no scripting event says so: the group
exists, on the ground, for good. A runway start still taxis to the threshold DCS picks (a B-1B taxied
5 min 30 at a local field on 2026-12-08), so it needs a path as wide as the aircraft too.
The same B-1B took off from Akrotiri and from Gaziantep (2026-12-08). The other Syria fields are not
measured for it.

**What to do:** Start a wide aircraft only from a field it is measured to taxi on, else in the air over its field.
The persistent campaign does it for its bombers (`veafCampaignOps.BOMBER_RUNWAY_FIELDS`), and takes
away any flight still on the ground `takeoff_timeout` after its spawn.

*What it cost:* A `bomber_alone` bought for 600 credits sat on Hatay's ground; the credits were lost
(FIX-CAMPAIGN-BOUGHT-FLIGHT-STUCK).

## Air defence {#air-defence}

### A SAM site with no early-warning radar is not dark — it is permanently lit {#sam-without-ewr-is-lit}

Measured **2026-09-21**.

A Skynet SAM site is autonomous exactly when no valid parent radar covers it, and autonomous
means `AUTONOMOUS_STATE_DCS_AI`: removing every EWR hands **all** sites to the DCS AI, which
lights everything up, all the time.

**What to do:** Give a network that must stay dark an EWR covering its sites.

*What it cost:* A test rig built around "no EWR, so only the relay wakes them" delivered every battery lit.

### Only two unit types carry the `EWR` attribute {#only-two-ewr-types}

Measured **2026-09-21**.

`55G6 EWR` and `1L13 EWR`, nothing else. There is no short-range early-warning radar, so an EWR
parenting a battery also sees everything the battery would.

**What to do:** Plan the network around those two types.

### An AWACS can hold a contact for minutes flagged `DLINK` only, which Skynet does not read {#awacs-contact-radar-flag-comes-and-goes}

Measured **2026-10-05**.

`Controller:getDetectedTargets(Controller.Detection.RADAR)` on an AI A-50 leaves out contacts the
same call without a filter returns. A blue KC-135 82 km from the A-50, at 24 000 ft, was in its
list from t = 6 s but flagged `DLINK` only in every reading up to t = 239 s, and `RADAR` at
t = 269 s — while a C-130 and a second KC-135 spawned next to it, and an E-3A spawned 60 km from
the A-50, were flagged `RADAR` within a minute. Skynet asks for `RADAR` only, so for those minutes the AWACS fed the IADS
nothing about that aircraft. The A-50's radar range, as `getSensors` declares it, is 204 462 m
(55G6: 267 496 m), and Skynet reads it correctly.

**What to do:** Do not read one sample of a contact's detection flag as a property of the radar: read it over
several minutes. Do not count on an AWACS to report a given aircraft to Skynet the moment it
holds it: the same contact can stay invisible to the IADS for minutes.

*What it cost:* Read at t = 6 and t = 78 alone, it looked like "an AWACS only reports datalink contacts", and
was announced as the cause of three blind A-50s (INVESTIGATE-SKYNET-AWACS-BLIND) before a later
reading refuted it.

### A battery lights up only when the contact is in *its own* envelope {#battery-wakes-in-its-own-envelope}

Measured **2026-09-21**.

Three Kub sites 15 km apart woke in the *same second*: a Kub engages out to ~24 km and the
intruder entered all three envelopes at once.

**What to do:** To stagger wake-ups along a line, space batteries further apart than they can shoot. With the
spotter radio range at 20 km, that only fits a short-range SAM — Osas (~10 km) 15 km apart wake
one at a time.

### Half the obvious "forward observers" are blind {#air-defence-spotters-are-blind}

Measured **2026-09-21**.

`veafSkynet.SpotterUnitTable` is walked in order and the first matching row wins; `SAM elements`
(range 0) comes before `MANPADS` (10 km):

| Unit | First row it matches | Sight |
|---|---|---|
| `SA-18 Igla-S manpad` | `MANPADS` | 10 000 m |
| `ZSU-23-4 Shilka`, `Roland ADS` | `SAM elements` | **0 — blind** |
| `Kub 1S91 str`, `Osa 9A33 ln` | `SAM elements` | **0 — blind** |
| `Ural-375` | `Unarmed vehicles` | 3 000 m |

The zero is VEAF's, and deliberate: DCS does give the Shilka and the Osa optics, but `SAM elements`
are covered by Skynet's last line of defence, and a second competing radius would make one of the
two settings dead weight (`veafSkynetIadsHelper.lua`, above `SpotterUnitTable`).

**What to do:** Use manpads or ordinary vehicles as spotters, not air-defence vehicles.

### A CAP flight engages nothing without an `EngageTargets` task, and a task numbered after its endless orbit is never read {#cap-engages-only-through-an-engage-task-before-its-orbit}

Measured **2026-10-03**.

The group's main task `CAP` does not make it fight. Three MiG-29S pairs on GermanyCW, identical
but for the task list of their first waypoint, each with an immortal C-130 orbiting 12 km away
and detected by its lead (`getDetectedTargets`): with `EngageTargets` (`key = "CAP"`, `Air`)
numbered **before** the race-track `Orbit`, the pair fired its first R-77 74 s after it was
activated and four missiles within 3.5 minutes; with no `EngageTargets`, and with the same task numbered **after** the
`Orbit`, both pairs held fire for four minutes at 8.5 km from a target they had detected.

**What to do:** Give every CAP an `EngageTargets` (or `EngageTargetsInZone`) task numbered before its `Orbit`, as
the Mission Editor does when the CAP task is chosen. `create_cap_mission` writes it that way, and
`edit_route add_task` takes `task_position` to insert a task before an orbit instead of appending.

Not for the CAPs VEAF spawns (`-cap`, a QRA or air wave given `zone_defense`): their watchdog pushes an
`EngageUnit` per target and owns the engagement, so their template's `EngageTargets` is left out
(FIX-DCS-CHECKS-2026-12-07 ticket 02: unbounded, it chased a leaving target 79 km from the zone's
centre). That `EngageUnit` alone makes them fire is not measured yet: R42 item 2 checks it.

*What it cost:* The on-demand CAPs `create_cap_mission` built before FIX-SCRATCH-MISSION-FINDINGS ticket 17 carried
an `Orbit` alone: they patrolled and never fought.

### An SA-5 reaches 240 km in DCS: one long-range battery covers a whole front {#sa5-reach-is-240-km}

Measured **2026-11-16**.

The `rangeMaxAltMax` DCS gives the SA-5's 5V28 missile, read by the persistent campaign on the batteries of
Aleppo and Kuweires (Syria), is 240 km: from Aleppo it reaches Incirlik. On the campaign's first evening two
of them 17 nm apart fired four missiles at an A-10C working near Menagh and shot it down; the players had
been told "long-range air defence likely, type unconfirmed". A long-range battery drawn in every airfield
zone put the whole front under that umbrella.

**What to do:** Give long-range SAMs to a few key zones only (`long_range_sam: true`, two a side at most, 120 km apart:
`long_range_sams`), keep them out of reach of the players' bases and tanker tracks, and say in the briefing
where they are.

### A Patriot search radar, emitting and in line of sight, reported no fighter at 100 km in 5 minutes {#patriot-search-radar-reports-no-fighter}

Measured **2026-12-12**.

Measured on Caucasus, through the in-game check of FEAT-CAMPAIGN-SITAC-ENEMY-AIRCRAFT: a blue
`Patriot str` alone, then the same with a `Patriot ECS`, both in alarm state RED with ROE
WEAPON_HOLD, `getRadar` true, `land.isVisible` true to a red MiG-29A orbiting 97 to 104 km away
at 7000 m. For 5 minutes each, the group controller's `getDetectedTargets()` returned 0 targets,
unfiltered and radar only. In the same place, a lone `55G6 EWR` reported the same MiG-29A.
Not established: whether it is the range against a fighter or WEAPON_HOLD that keeps the report
empty; no closer or weapons-free pass was run.

**What to do:** Count on an EWR or an AWACS, not on a SAM search radar, for what the players' side detects. The
campaign map still asks SAM radars (`veafCampaign.radarDetectedNames`), so a SAM that does report
a target counts.

*What it cost:* In a campaign, a blue SAM may add nothing to the advanced pilot's picture. With no blue EWR (Northern
Syria), the map shows no enemy aircraft once the AWACS is down.

## Players, roles and the map {#players}

### An `arrowToAll` slides away from its points as the F10 map is panned, and its tip is the first point {#arrow-to-all-slides-on-the-f10-map}

Measured **2026-10-08**.

Observed by David on *Kolkhida* mission 1 (Caucasus, Colchis plain): each assault-convoy arrow,
drawn with `arrowToAll(-1, id, source, target, …)`, was right only fully zoomed in; panned, even
zoomed, it slid away "as if on another plane", about 25 % longer than its axis. Points at `y = 0`
and points at the terrain height (`land.getHeight`) gave the same picture. `circleToAll`,
`lineToAll` and their labels, at `y = 0`, held still.

**The tip is the first point**, not the second: the arrows pointed at their source. MOOSE
(`COORDINATE:ArrowToAll`, `Core/Point.lua`) passes the tip first, and so do `veaf.lua` and the
Skynet spotter tests; the DCS schema shipped in `veaf_libs/data/dcs-schema/dcs-world-api.lua`
says the opposite and is wrong. MOOSE has nothing against the sliding: a plain call, "no control
over other dimensions of the arrow".

**What to do:** Draw a direction with `lineToAll` in the side's colour rather than an arrow — the campaign's axes
since FIX-CAMPAIGN-ARROW-ALTITUDE; the Skynet spotter view had already dropped arrows for their
8 km heads. An arrow that must stay: tip first.

### A game master **is** coalition-scoped for map marks {#game-master-marks-are-coalition-scoped}

Measured **2026-09-21**.

With one `markToAll` and one `markToCoalition(RED)` marker side by side, a **blue** game master
sees the `markToAll` marker only, a **red** one sees both. A game master has no group (so no
`USAGE_ForGroup` radio command reaches him) but he does have a coalition.

**What to do:** Watch a red network from a red game-master slot.

*What it cost:* A false bug report against working code, and very nearly a "fix" to a correct drawing path.

### A player whose side the briefing does not know sees the red pictures, then the blue ones {#briefing-pictures-red-then-blue}

Measured **2026-09-29**.

The mission's briefing pictures are three lists, `pictureFileNameR`, `pictureFileNameB` and
`pictureFileNameN`. DCS's briefing (`MissionEditor/modules/me_autobriefing.lua`) picks the list of
the player's side, and it knows that side only from a unit whose skill is `Player`. With none —
a `Client` slot (a test mission flown from one included), a dynamic slot, a spectator — it shows
**the red list followed by the blue one**. A picture put in both lists, the natural way to "show
it to everyone", is shown twice: seen on GermanyCW-v6, in a case not written down.

Read in DCS's Lua on 2026-09-29, not observed slot by slot. The in-flight and multiplayer
briefing takes its pictures from the engine (`DCS.getPlayerBriefing()`,
`Scripts/UI/BriefingDialog.lua`), whose rule cannot be read: whether a multiplayer pilot in a
red slot gets the red list is **to be confirmed**.

The panel also fits each picture to its own size: a theatre map 1600 px wide is shrunk until its
labels cannot be read. The mouse wheel zooms, which few players know.

**What to do:** Put every picture in `pictureFileNameB` and `pictureFileNameN`, and leave `pictureFileNameR`
empty: whoever DCS cannot place sees each picture once. The cost falls on a red player DCS does
identify: they may get no picture. Keep that for missions whose red classic slots do not need the map
(an arena), and say so in the briefing text.

Against the fitted panel, add zoomed maps after the theatre map, one per area, each with a title.

*What it cost:* Found on GermanyCW-v6, whose briefing showed its map twice, too small to read.

### A departing player's last slot change arrives after DCS has forgotten the player {#player-leaves-slot-after-dcs-forgot-the-player}

Measured **2026-09-30**.

When a player disconnects, DCS fires the hook callback `onGameEvent("disconnect", id)` and then
`onPlayerChangeSlot(id)`, and by that second call `net.get_player_info(id)` returns nil. Measured
on the six VEAF servers' `dcs.log`, 2026-09-29 18:04 → 2026-09-30 17:45: 21 disconnects, 21 slot
changes with no player info, each right after the disconnect of the same id, none anywhere else.

**What to do:** A hook reading the player in `onPlayerChangeSlot` must accept nil, and can tell this ordinary case
from an unexplained one by remembering the ids `onGameEvent` reported disconnecting — which is what
`VEAF-Server-hook.lua` does.

*What it cost:* The VEAF hook logged it at ERROR, once per departure: on private1 it was the first suspect for an
unrelated security defect until its context was measured.

### `Group.getByID` does not exist: a group id leads back to no group {#group-getbyid-does-not-exist}

Measured **2026-10-10**.

The scripting API resolves a group by name only (`Group.getByName`). `Group.getByID` reads `nil` in
a running mission (`private1`, read through the hook's `/code`), so code written as
`Group.getByID and Group.getByID(id)` raises nothing and always gets `nil`.

**What to do:** From a group id — the only identity an F10 `ForGroup` command carries — scan the players:
`coalition.getPlayers(side)` for each coalition, keeping the units whose `getGroup():getID()` is
that id (`veafSecurity.getGroupOccupantUnitNames`). For any group, keep its name or the object.

*What it cost:* Every secured `+` radio command refused to every pilot from 6.14.0 on
(`secured-radio-commands-refused-to-everybody`).

### A kneeboard image is stretched to fill the kneeboard window, whatever its proportions {#kneeboard-image-stretched-to-the-window}

Measured **2026-10-18**.

DCS maps a mission's kneeboard image onto the whole kneeboard window with texture coordinates
0..1 (`Scripts/Aircrafts/_Common/Cockpit/KNEEBOARD/indicator/init.lua`, `image_page_template`):
it never keeps the image's proportions, and nothing in the log says so. The cockpit kneeboard is
0.142 × 0.214 (`declare_kneeboard_device.lua`), a 2:3 portrait, and the default 2D window measured
2:3 too on David's screenshot. The presets page used to be 1200 px wide and 665 to 1085 px high:
in game it read squashed to about 60 % of its width. The 2D window can be resized, and a resized
window distorts any page again, ED's own 768 × 1024 ones included.

The window also draws its own controls over the page. On a 2:3 page 1536 px wide (A-10C II,
2026-10-18), the chapter tabs and their close cross cover the top-left corner up to x = 111 and
y = 129..177 page pixels, and the UP/DN buttons the bottom-right from x = 1463 and y = 2174: a
subtitle and a page number drawn there were cut.

**What to do:** Draw kneeboard pages at 2:3 (veaf-tools draws 1536 × 2304). A pilot who resized the window puts it
back with the calibration page veaf-tools adds, `KNEEBOARD/IMAGES/00-veaf-calibration.png`: its
circles are round only at 2:3. Keep text out of the top-left and bottom-right corners.

### A slot for a module the player lacks or disabled shows but cannot be taken {#slot-of-a-disabled-module-cannot-be-taken}

Measured **2026-08-18**.

DCS lists the slot in the role selection whatever the player owns. Choosing it leaves the player
on the map view, with no message. Free does not mean available: a player can disable any module
in the module manager, the free Su-25T and TF-51D included, and `dcs.log` then says
`plugin: SKIPPED 'Su-25T by Eagle Dynamics': disabled by user`. The list of loaded plugins does not
prove ownership either: `C-101 Aviojet by AvioDev` is loaded for the AI variant on a PC without
the module.

**What to do:** Ask the player which aircraft they fly before placing a slot for them, or reuse one they already
flew in a previous mission. On their PC, `plugin: SKIPPED … disabled by user` in
`Saved Games\DCS\Logs\dcs.log` lists what is disabled. The A-10C II is a safe default on both
sides; a red slot goes under the generic country CJTF Red, which accepts any aircraft.

*What it cost:* A test mission on 2026-08-18 put the player in a Su-25T slot they had disabled: "I can pick it but I
do not slot, I stay on the map view."

### The CSAR survivor of a shot-down aircraft is an immortal ground unit of its side, which every enemy search finds {#csar-survivor-is-an-immortal-ground-unit}

Measured **2026-11-16**.

With the CSAR module's defaults (`csar.immortalcrew`, `csar.invisiblecrew`, `enableForAI`, `enableForRED`, all
true), every pilot shot down, AI included, leaves a "Wounded Pilot #<id>" soldier of his side on the ground:
immortal, unseen by the AI, and rescuable only by his own side. `world.searchObjects` and `coalition.getGroups`
return him like any ground unit. On the persistent campaign's first evening (Syria, Menagh) a red survivor
kept a neutral zone contested and a blue convoy halted for more than ten minutes; only an admin's `_destroy`
removed him, after which CSAR raised `CSAR.lua:1150: attempt to index local '_woundedLeader' (a nil value)`.

**What to do:** Ask `veaf.isCombatant(unit)` before counting a unit as an enemy: it is false for a group of
`csar.woundedGroups`, or a "Downed Pilot #" / "Wounded Pilot #" name. The campaign's capture and wake-up and
the convoy watch do since FEAT-DYNAMIC-CAMPAIGN ticket 20, and CSAR forgets a survivor destroyed without a pickup.

### DCS hands an airfield to the side whose ground units come near it, whatever the scripts decide {#airbase-captured-by-nearby-ground-units}

Measured **2026-11-16**.

Minakh's airfield (Syria), neutral, went blue as a blue convoy drove to the campaign zone of Menagh 2.3 km
away, while the zone itself stayed neutral under its own capture rule: two capture systems on two neighbouring
objects. The airfield's automatic capture is on unless a script turns it off.

**What to do:** `Airbase.autoCapture(airbase, false)` on every airfield a script owns; a persistent campaign does it on every
airfield of the map since FEAT-DYNAMIC-CAMPAIGN ticket 20. Whether a capture by `Airbase.setCoalition` moves
the dynamic slots and the warehouse is still to be measured.

### A ground unit destroyed is no longer found by `Unit.getByName` when its `S_EVENT_KILL` arrives {#kill-target-gone-by-name}

Measured **2026-11-21**.

On the Campagne server, from 20:17 to 22:20 UTC, `dcs.log` held 86 kills by five players attacking ground
targets (griffin 31 in an AH-64D, Zip 24, Mitch 13, Paluche 10, Angrydad54 8) and not one `CREDITS` line for
them; the 8 kills of aircraft and helicopters by a sixth player were all paid. A handler that reads the kill's target by name, as `veafEventHandler` did, finds
nothing for a vehicle destroyed: its side reads neutral and its category nil. An aircraft shot down is still
found while it falls. Whether the raw `event.target` object still answers `getCoalition` at that moment is
to measure.

**What to do:** Keep the raw object (`veafEventHandler` hands it as `dcsTarget` since FIX-CAMPAIGN-GROUND-KILLS-UNPAID) and ask
it under `pcall`; when it no longer answers, take the side from the mission's own records of the unit (the
persistent campaign looks up its garrisons, assault convoys and aircraft by name).

*What it cost:* From 2026-11-15 to 2026-11-21 the persistent campaign paid no player's ground kill and counted none on its
ranking: the pilots who only attacked ground targets were missing from it.

### One unit from a mod — a static object included — kills the join button for every client without that mod {#one-mod-unit-closes-the-server-to-every-client}

Measured **2026-12-03**.

Placing a **single** unit that comes from a mod makes that mod mandatory for everyone who wants to join.
Nothing in the Mission Editor says so, and the build says nothing either. Read in the game's own Lua, DCS
2.9.32.30490:

`MissionEditor/modules/me_mission.lua:3953` — on save, `setRequiredModules(um, a_type)` reads
`me_db.unit_by_type[a_type]._origin`, returns early when that plugin is `is_core` or has a core alternative
(`_replace_origin_`), and otherwise writes `um.requiredModules[origin] = origin`. Three call sites: `:4134`
aircraft, `:4315` vehicles and ships (and their `wagons`), `:4486` **static objects**. A mod's static object
therefore counts exactly like a mod aircraft.

`MissionEditor/modules/mul_server_list.lua:1474` — the client runs `getRequiredModules(a_server)` over the
list the server announces and keeps every id missing from its own `base.enableModules`; `:1604-1609` then
sets `v.enableStart = false`. The server shows up in the list and cannot be joined. This is not the "pure
client" integrity check and there is no server setting to relax: it is the ordinary module requirement, the
same one that covers a terrain.

Worked example, 2026-12-03: the `ModernF15E-SDB` package (GBU-39 for the Modern F-15E) declares
`declare_plugin("ModernF15E SDB", …)` and registers a static object `ModernF15E_SDB` through
`add_surface_unit`. Its own documentation states that its SDBs work in multiplayer **only** in a mission
carrying that object. So the weapon cannot be given to one pilot without closing the server to every pilot
who lacks the package.

**What to do:** For a mod **aircraft** the build already handles it: `mission_builder/third_party_mods.py` strips listed mod
ids from `requiredModules` (lot FEAT-THIRD-PARTY-MODS), which is why a pilot without the Hercules still loads
a mission that has one — the slot is merely unavailable. Add an id to
`mission_builder/data/third_party_mods.json`, or per mission to `mission.third_party_mods`.

**Whether the same strip is safe for a static object is not measured.** An aircraft that cannot be built
costs a slot; an object stays planted on the map in front of a client that does not know its type. Settling
it needs two DCS clients, one with the mod and one without. Until then, treat a mod's static object as a hard
requirement on every client, and weigh a weapon mod by the pilots it locks out, not by the one it arms.

*What it cost:* Turned down the GBU-39 mod a campaign pilot asked for on 2026-11-22 and again on 2026-12-02 (lot
CHORE-SDB-MOD-REQUEST): arming one F-15E would have shut the campaign server to every other pilot —
A-10, Viggen and helicopters included — and tied them all to the server's exact mod version.

### One enemy soldier within 1.5 km of a FARP makes it contested, and its ground crew stops answering {#enemy-ground-unit-near-a-farp-stops-its-service}

Measured **2026-12-07**.

A FARP added at runtime (`Invisible_FARP`, the Fat Cow's) turns from its side (2) to **contested (3)**
within 15 s of one enemy ground unit coming near, and a player on it gets **no answer at all** from
the ground crew, not even "no can do". Measured on Syria with the campaign mission, a Ka-50 III on the
FARP, enemy units being CSAR ejected pilots (`Infantry AK`, immortal, invisible, weapons hold):

| enemy soldier at | FARP coalition | ground crew |
|---|---|---|
| none | 2 (blue) | "copy", fuel taken from the FARP's warehouse (4800 → 4388 kg) |
| 158 m and 326 m | 3 (contested) | no answer |
| 600 m | 3 | (not asked) |
| 1500 m | 3 | (not asked) |
| 3000 m | 2 | (not asked) |
| removed | 2 again (`BASE_CAPTURED` by the fuel depot) | "copy", fuel taken again |
| 600 m, after `Airbase:autoCapture(false)` | stays 2 | "copy" |

Invisibility and immortality do not matter: the soldier still counts for the capture. The F10 map of
a mission that hides the enemy does not show him either, so the player sees nothing near the FARP.

**What to do:** Call `Airbase.getByName(name):autoCapture(false)` on a FARP added at runtime: it then keeps its side
whatever stands near it, and its crew keeps serving. Do not rely on keeping enemies away: CSAR drops
ejected pilots anywhere.

*What it cost:* The Fat Cow FARP refused service on the campaign server on 2026-12-06 (FIX-FATCOW-FARP-NO-SERVICE);
the lot was first closed on a wrong cause, the Ka-50 radio selector.

### An AWACS whose first waypoint has no « EPLRS » action sends no track to the F-16C and F/A-18C datalinks {#awacs-without-eplrs-sends-no-datalink-track}

Measured **2026-12-15**.

Measured by David on DCS 2.9.33.31054 (FEAT-AWACS-EPLRS-IN-EDITOR): two E-3A placed in the Mission Editor on the
same race-track, activated one after the other, a red An-26B behind the players and out of their radar.

| AWACS active | F-16C, HSD (`A SURV` on) | F/A-18C, SA page (`SURV` boxed) |
|---|---|---|
| without « EPLRS » | no contact, about 2 min | no contact, about 40 s |
| with « EPLRS » on | contacts | contacts within 3 s |

Nothing says it: the AWACS flies, talks on the radio and answers « Picture »; only its datalink stays silent.
The Mission Editor adds the action by itself to every new plane group (`me_action_db.lua`,
`autoActions.plane.Default`), so a group lacks it when the mission maker deleted it or a tool wrote the
group without it. Up to 6.43, the MCP action `add_air_group` wrote an AWACS without it (the Syria
dynamic campaign's « AWACS Magic »); it now adds it for `task: "AWACS"`, and so do the composites that
place one. A group written by hand, by another tool, or edited with `edit_route` can still lack it.
An AWACS spawned by VEAF (`-awacs`, the campaign's `awacs` air command) gets it from `veafAircraftSpawn.lua`.

**What to do:** Put an « EPLRS » action set on at the AWACS's first waypoint: in the Mission Editor, advanced actions, « Perform
Command » > « EPLRS » (French editor: « Effectuer la commande » > « EPLRS activé/désactivé »); through the MCP, an `eplrs` action at the first point with `edit_route`.
`veaf-tools mission build` and `mission validate` warn on any AWACS group without it.

## Radio and frequencies {#radio}

### The text of `Radio.lua` is not the airfield frequencies DCS uses — DCS completes the missing bands {#radio-lua-is-not-what-the-f10-view-shows}

Measured **2026-10-01**.

`Mods/terrains/<T>/Radio.lua` looks like the airfields' ATC frequencies, and holds fewer than DCS
uses. The Mission Editor (`MissionEditor/modules/Mission/AirdromeData.lua`) asks DCS for them with
`DCS.getATCradiosData(radioId)`, which returns bands the file does not hold. Measured on Persian
Gulf: `radio.lua` gives Al Dhafra **one** frequency, 126.5 VHF, and DCS returns **four** — 39.5,
126.5, 251.1 and 4.3, what the editor's airport panel shows; Bandar-e-Jask has `frequency = {}` in
the file and four bands in DCS. Every Persian Gulf entry of `radio.lua` carries VHF only. Where
DCS completes them is not visible in the install.

**What to do:** Take an airfield's frequencies from the reference shipped with the tools
(`veaf_libs/data/airfield-frequencies.yaml`, captured from a running DCS with the editor's own
logic) — through `describe_airfield_channels` / `set_airfield_channels`, or
`veaf-tools content airfield-channels` — never from `Radio.lua`, and never typed by hand.

*What it cost:* The tools' reference was parsed from the text of `Radio.lua`: on Persian Gulf it held no UHF channel
for any airfield, and made the hand-written channel collection — which was right — look wrong.

### A DCS update can change an airframe's radio, and the Mission Editor then refuses to save a group tuned for the old one {#dcs-update-moves-an-airframe-radio}

Measured **2026-10-29**.

DCS 2.9.31.29434 replaced the La-7's 100–156 MHz SCR-522 with a 3.7–6.06 MHz HF set (its
`HumanRadio` in `CoreMods/aircraft/La-7/entry.lua`; no `panelRadio` any more). A group saved
before at 121.5 MHz still loads and flies, but the Mission Editor refuses to save the mission:
« Invalid frequency 121.5 MHz ». Nothing says so before the editor is opened.

**What to do:** Set the group's frequency inside the airframe's new range (the La-7: 3.7 MHz, its default).
`validate_mission` warns about a group whose frequency its airframe cannot tune, against the radio
specs shipped with the tools — which follow DCS only once the datamine pin is bumped.

*What it cost:* The two La-7 dynamic-slot templates shipped at 121.5 MHz, so every mission built with them after
the update could not be saved in the editor ("Marteau du Golan", 2026-10-29).

### A removed F10 menu entry's id goes to the next entry created, so a menu left open fires the wrong command {#f10-menu-entry-id-is-recycled}

Measured **2026-10-09**.

DCS tracks each `missionCommands` entry by an internal id, not by its position nor its label, and
hands the id of a removed entry to the next entry created. The player's F10 screen is not updated
while it stays open, so a click on what it shows reaches whichever entry now holds the id.
Measured in single player on raw `missionCommands`, mission restarted before each test, clicks
with the mouse, while the player held `TEST MENU > Liste` (A, B, C, D) open:

| Change applied while the list is on screen | Clicked | Fired |
|---|---|---|
| remove A, B, C, D, then add them again, identical | B | **C** |
| remove A, then add E | A | **E** |
| remove A, then add E | B | B |
| remove A, then add X and Y elsewhere; menu reopened fresh | X, Y | X, Y |
| group menu: remove A, then add E | A | **E** |
| remove A, add a command for a group that does not exist, then add E | A | that command |

The ids are one pool for the whole server: a global entry's id went to a command added for another
group. So a stale click can fire **another group's** command, a secured one included, which then
runs with that group's identity.

A freshly opened menu is always right. Reported by players on CTLD and on VEAF menus: both wipe
and rebuild a whole tree on every refresh, which reassigns every id at once. Delaying the rebuild
(CTLD ADR 0015) changes nothing, the stale screen outlives the delay.

**What to do:** Never recreate an entry that did not change: remove only what disappeared and add only what
appeared. Right after each removal, add an inert command for a group id no player can hold: it
takes the freed id, nobody sees it, and a stale click on the removed entry lands on it.

*What it cost:* Wrong F10 commands fired in multiplayer, among them a CTLD smoke instead of a troop embark
(VEAF/CTLD#257).

### An OH-58D whose FM radios carry 32 presets crashes the DCS client at spawn {#oh58d-crashes-with-too-many-fm-presets}

Measured **2026-11-10**.

The Kiowa's two FM sets (radios 3 and 4) hold 21 presets: `C`, `M`, then 1 to 19, the channel count of
their `panelRadio` table in `CoreMods/aircraft/OH-58D/OH58D.lua`. A mission that writes more still loads in
the Mission Editor, and the client crashes at spawn, in multiplayer, during the cockpit initialisation: the
log stops after the LMFD Lua state, with no crash report.

Measured on the Open Trainings, 2026-11-10: Caucasus, Syria, GermanyCW and Marianas wrote 32 FM presets
(a 30-entry `fm_supplement`) and crashed; Sinai and PersianGulf wrote 21 and worked. Where between 21 and
32 the crash starts is not measured.

**What to do:** Keep the FM lists at 20 entries or fewer. From 6.37.0 the build stops at the radio's capacity by itself and
says so (see `radio-presets-beyond-capacity`).

*What it cost:* Four Open Trainings unflyable in the Kiowa, 2026-11-10.

### An aircraft spawned without a callsign is created without error, then never answers on the radio {#aircraft-spawned-without-callsign-is-mute}

Measured **2026-11-22**.

`coalition.addGroup` accepts an aircraft unit with no `callsign` field. Nothing goes wrong at the spawn; every
radio call to it fails later in DCS's speech, one `dcs.log` line per call:
`Error in wMessage::buildSpeech(), event = wMsgLeaderPicture … Callname -1 not found for AWACS Magic-1 !`
(also `wMsgLeaderVectorToNearestBandit`, `wMsgAWACSClean`). Read on the Campagne server from 2026-11-21 22:00
UTC and all of 2026-11-22, after the campaign's AWACS was bought back from the shop: VEAF's mission records
carried no callsign, so `veafAssets.respawn` submitted none.

**What to do:** Submit the editor's callsign with each aircraft unit: a table for a western aircraft
(`{ [1] = 1, [2] = 1, [3] = 1, name = "Magic11" }`), a number for an eastern one. VEAF's mission records carry it
since FIX-CAMPAIGN-SIXTH-SERVER-FLIGHT, so a respawn or a teleport of a Mission Editor group keeps it; an AWACS
spawned by `-awacs` gets the first free AWACS callsign since FIX-DCS-CHECKS-2026-12-04.

*What it cost:* The campaign's AWACS answered no picture, bogey dope or "clean" for two evenings.

## Ground AI {#ground-ai}

### A convoy under fire drives on, and its `getDetectedTargets` can stay empty {#a-convoy-drives-through-an-ambush}

Measured **2026-10-08**.

Measured on Caucasus east of Kutaisi, a blue convoy (armed HMMWV, Stryker, two M818) driven along a
road into two BMP-2 and a BTR-80 placed 400 m off it: the ambush opened fire at ~1.3 km and the
convoy **drove on at 10 m/s without firing a round** until its four vehicles were dead. Its group
`getDetectedTargets()` stayed **empty for 45 s under fire**, until one vehicle was left. The same
road with a Bradley in the convoy: an enemy detected at 1 227 m, 10 s before the first shot.
`S_EVENT_SHOOTING_START` carries its target (a convoy unit) and its shooter; some `S_EVENT_HIT` by
shells carry a nameless initiator; a truck's explosion raises `S_EVENT_HIT` on its neighbours with
the truck as the initiator.

**What to do:** Do not wait for DCS to notice: watch for the enemy yourself (`world.searchObjects`, then
`land.isVisible`) and react to `S_EVENT_SHOOTING_START` / `S_EVENT_HIT`, ignoring a same-coalition
initiator. `veafGroundAI`'s convoy watch does it (FEAT-CONVOY-UNDER-FIRE).

*What it cost:* Every convoy of every mission was a sitting duck: the reason for FEAT-CONVOY-UNDER-FIRE.

### A ground group given a new route under fire: only its lead obeys {#a-new-route-under-fire-moves-only-the-lead}

Measured **2026-10-08**.

Alarm state red, ROE open fire and a new `Mission` task set at the first shot on a five-vehicle
convoy: the **lead** turned and drove back within 3 s, and the convoy returned fire, but the rest
of the column stayed where it was — a truck still on the road, destroyed, another damaged. Off
road, the lead itself bogged down at 0.6 m/s on a 9 km straight line across country.

**What to do:** A group moves as one: to make some vehicles leave while others stay, respawn them as their own
group (`coalition.addGroup` where they stand) and route that one. Keep off-road legs short.

### Smoke does not blind DCS's AI {#smoke-does-not-blind-the-ai}

Measured **2026-10-08**.

Three `trigger.action.effectSmokeBig` (preset 7) set between two BMP-2 and their target 350 m away:
the BMPs **kept detecting all three targets and firing** — about 300 hits in the next 60 s, the
rate falling only because their 30 mm HE ran out.

**What to do:** A smoke screen is for the players' eyes, never cover. Use smoke to mark (`trigger.action.smoke`),
as the convoy's call for help does.

### `world.searchObjects` finds no tree {#searchobjects-finds-no-trees}

Measured **2026-10-08**.

A `SCENERY` search of 3 km radius east of Kutaisi returned 117 objects — houses, garages, bridges,
39 light poles — and **no tree**. `land.isVisible` does not account for them either.

**What to do:** Forest cannot be found by script as cover; only terrain (`land.isVisible`) and the towns
(`veafCities`) can. `Disposition.getSimpleZones` knows where forests are, with the caveats of
`disposition-getsimplezones-is-a-lottery`.

### Ground AI does not see an enemy `land.isVisible` says is in sight, and `knowTarget` does not make it {#ground-ai-does-not-see-what-isvisible-sees}

Measured **2026-10-08**.

Two Bradleys halted 1.9 km from a BMP-2 and a BTR-80 on flat ground, in sight by `land.isVisible`:
in two minutes **neither side fired a round**; the Bradleys' unit-level `getDetectedTargets` stayed
at 0, and neither `Controller.knowTarget(enemy, true, true)` on each unit nor a `FireAtPoint` task
on the group made them fire (seven TOW still aboard). Sent forward, they opened fire at ~1.3 km and
destroyed both in 16 s. Earlier the same day, stationary trucks 1 km from BMPs, in sight by
`isVisible`, were never engaged in five minutes; at 350 m at once. Vegetation is the likeliest mask.
900 m is no guarantee either: on 2026-10-10 (Kolkhida mission 1 test copy), a red assault convoy
given a `Hold` 673-853 m from two Bradleys, its leading BMPT with a line of sight to one of them,
stood 40 game minutes in place, and no ammunition was spent by either side between two readings
about 3 game minutes apart.

**What to do:** To make ground units fight an enemy you can see by script, send them closer, and keep them moving
while nobody fires — `veafGroundAI`'s convoy closes in to 900 m, then drives onto the nearest enemy
when no shot has been fired or taken for 2 minutes (FIX-CONVOY-FROZEN-STANDOFF).

*What it cost:* Before that push, the Kolkhida assault convoy stayed frozen at its standoff for good: the enemy in
sight kept the contact alive, so the quiet minute that relaunches a convoy never came.

### `world.searchObjects` on a `SPHERE` returns units beyond its radius {#searchobjects-sphere-overshoots-its-radius}

Measured **2026-10-08**.

Caucasus, *Kolkhida* mission 1: a `SPHERE` search of radius 2000 m centred on Poti (`y = 0`) returned
the blue convoy's nine units at **2036 to 2077 m** from its centre, 2D and 3D alike (units at
`y = 5 m`); 40 s earlier, the same search had found the convoy while its nearest unit stood **2117 m**
away — up to about 6 % beyond the radius, by a margin nobody has explained.

**What to do:** Never mix the two answers to one question. Either filter what the search returns by the exact
distance, or take the search's result as the definition everywhere it is asked — the campaign does
the latter (`VeafCampaignZone:groundHolders`). Expect a few percent of slack beyond a sphere's radius.

*What it cost:* The campaign's capture trusted the search and its absorption of the assault convoy measured the exact
distance: the convoy took Poti, was not found in it, and a 24-unit garrison was drawn from blue's
reserve under it (`a-captured-zone-may-draw-a-garrison-under-its-convoy`).

### A ground group sent off road to a point in the water, or across it, drives in and drowns {#ground-vehicles-drive-into-water-off-road}

Measured **2026-11-16**.

A blue assault convoy met a red one by Poti, on the dynamic test campaign. The ground AI split its
unarmed vehicles off and sent them, `Off Road`, to a rally point chosen away from the enemy and out
of its sight. The point lay in the lagoon north of the town: the trucks drove straight in and drowned
(David's F10 capture). DCS neither refuses the waypoint nor routes around the water, and logs
nothing.

**What to do:** Before giving a ground group an off-road waypoint, check the straight line to it with
`land.getSurfaceType`, every 50 m, end included: `WATER` or `SHALLOW_WATER` anywhere, pick another
point. The convoy ground AI does so since then (`veafGroundAI.isDryDrive`).

*What it cost:* A whole column of trucks lost without a shot, in front of the players.

### A ground group ordered "On Road" where no road leads stands still, with no message {#on-road-route-with-no-path-stands-still}

Measured **2026-10-28**.

DCS looks for a road path between two points of an "On Road" leg. When there is none — the road
network does not cross that line — the group does not drive off-road instead: it stays where it
is, its route accepted, and nothing in `dcs.log` says why.

Measured on Syria for "Marteau du Golan": an allied column spawned in front of Quneitra and
ordered On Road towards Khan Arnabah, across the Purple Line, stood still for 80 s. The same route
with its first two points Off Road (to the town, then onto the road) left at once and took the
road from there.

**What to do:** Make the legs that leave from open ground, or cross a border, a ceasefire line or a river,
"Off Road", and switch to "On Road" from a point already on the road beyond. Watch a column's first
minute in game on the F10 map: a column that has a route and does not move is this, not a script
error.

*What it cost:* The allied push of "Marteau du Golan" (2026-10-28) did not move during its first test.

### A `trigger.action.smoke` lasts about 5 minutes, then goes out with no event {#a-smoke-lasts-five-minutes}

Measured **2026-12-04**.

A green smoke from `trigger.action.smoke`, set by a VEAF convoy calling for help on the demo mission
(Caucasus, DCS 2.9.32), was seen by eye from 09:03:54 to 09:09:07 mission time: **313 s**. Nothing
tells a script that it went out, and `trigger.action.smoke` takes no duration.

**What to do:** Renew a smoke that must stay up a little under 313 s; the convoy watch does it every 300 s
(`ConvoyUnitHandler.SMOKE_RENEW_PERIOD`).

*What it cost:* Nothing broke; measured so the convoy's renewal period rests on a value rather than a guess
(FEAT-CONVOY-UNDER-FIRE ticket 07, R45 item 4).

## Mission scripting {#scripting}

### A Lua file with more than 200 top-level locals is refused whole {#lua-chunk-over-200-locals-is-refused}

Measured **2026-10-08**.

DCS runs Lua 5.1, which accepts at most 200 active `local` variables in one function — and a
script file's top level is one function. Past that, the file does not load at all:
`Mission script error: [string "l10n/DEFAULT/veaf-scripts.lua"]:81100: main function has more
than 200 local variables`. Nothing in the file runs, and every later script that uses it fails
in turn (`attempt to index global 'veaf' (a nil value)`).

Measured on the VEAF bundle, which concatenates every module into one file: 190 top-level
`local` lines loaded on 2026-10-07, 198 lines (202 names) failed on 2026-10-08, after the
campaign, opposition and convoy modules were added. Every module loaded alone was fine.

**What to do:** Wrap each part of a long script in its own `do ... end` block: its locals die at its `end`, and
the limit applies per block. The VEAF build does it for every module since
FIX-BUNDLE-LOCAL-LIMIT. In a hand-written `mission-script.lua`, keep state in a table
(`myMission = {}`) rather than in hundreds of top-level locals.

*What it cost:* *Kolkhida* mission 1, rebuilt from `develop` the afternoon it was to be flown, loaded no VEAF
module; no test had ever run the concatenated bundle.

### Inside DCS, a file write or close that worked can return nothing {#io-write-that-worked-can-answer-nothing}

Measured **2026-11-16**.

Standard Lua 5.1 answers `file:write` with the file and `file:close` with `true`, and `nil` plus a
message on failure. Inside a DCS mission, on 2026-11-16, a persistent campaign's save checked both
answers for truth and logged every save as failed — `cannot write the campaign state … : nil`, no
error message at all — while the file it wrote was there, whole (32 kB). Which of the two calls
answered nothing was not isolated.

**What to do:** Treat as a failure only an error message or an explicit `false`, never a missing answer.

*What it cost:* The campaign's state file itself was never written, only its temporary: every reload fell back on
the temporary, and the self-check's save line read KO. Fixed in FEAT-DYNAMIC-CAMPAIGN's V1.5.

### An `Invisible FARP` static does not die from explosions {#invisible-farp-does-not-die-from-explosions}

Measured **2026-12-07**.

`trigger.action.explosion` on the `Invisible FARP` static of a `-farp`, power **1 000, 5 000 and
20 000**: after each one, `isExist()` is true and `getLife()` **3600**.

**What to do:** Tell a FARP destroyed in a fight by its visible statics (tents, fuel, ammo), or remove it by script
(`StaticObject:destroy()`), which `veafGrass.watchFarpCtldZones` sees within 15 s.

*What it cost:* The CTLD zones of a `-farp` go only when its static disappears (#1320), so a FARP blown up in a
fight would keep serving crates and troops (FIX-DCS-CHECKS-2026-12-07 ticket 05).

### `getRunways()` mixes up names and lengths at multi-runway fields {#getrunways-mixup}

Measured **2026-12-14**.

At a field with several runways, each element of `getRunways()` has its own `course`, but its `Name`,
`length` and `width` are those of runway ceil(k / 2), listed end by end: element 2k - 1 carries runway
k's name. Its `position` is usually its runway's centre, and sometimes a point on the runway's axis
far from it. No error: every value is plausible. Measured on the runway captures of ten theatres
(2026-12-14):

| field | element | course | `Name` | `length` | the runway, from its spawn points |
|---|---|---|---|---|---|
| Ramat David (Syria) | 2 | 110° | 15 | 2 320 m | 11/29, 2 296 m |
| Ramat David (Syria) | 3 | 89° | 11 | 2 296 m | 09/27, 2 269 m |
| Ben Gurion (Syria) | 3 | 262° | 21 | 2 696 m | 08/26, 2 973 m |
| Cologne (GermanyCW) | 3 | 148° | 7 | 2 318 m | 14/32, the short parallel, 1 668 m |
| Abu Dhabi Intl (Persian Gulf) | 2, 3 | 309°, 129° | 31, 31 | 3 907 m, 3 032 m | the second runway, 368 m and 1 515 m from its centre |

The runway spawn points (parking `Term_Type` 16) stand at both ends of every runway: at the 308 fields
with one runway of nine theatres, they are the captured `length` apart, to the metre.

**What to do:** Trust the first element and every element's `course`. Name runway k from element 2k - 1, else from its
course; measure it, and place it when its position is off, between the two runway spawn points on its
axis (`veaf_build/dcs_data/airfield_diagrams.py` does both for the website's airfield diagrams; in the
mission, `veafAirbases.ownRunwayNames` names the runways the ATIS announces, and
`veafCampaignOps.runwayLength` measures them between their spawn points).

*What it cost:* Before the fix, the website's diagrams named Ramat David's 09/27 « 11/29 » and drew Ben Gurion's 08/26
with 03/21's length. Until CHORE-CAMPAIGN-FOLLOWUPS-2026-12-14, `veafAirbases` corrected the names of
14 fields by hand, keyed on courses DCS no longer gives, and numbered a runway wrong at 66 fields of
the ten captured theatres; `veafCampaignOps.runwayLength` read the longest `length`, short at 45
fields (Ben Gurion 2 696 m for 2 973 m), 9 of them in Normandy under the 1 500 m below which no
campaign aeroplane takes off.

### `weapon:getTarget()` can return an object with no `isExist` method {#weapon-gettarget-object-with-no-isexist}

Measured **2026-10-12**.

On the Sinai Open Training of 2026-10-12 (dcs.veaf.org, Privé 1, VEAF 6.29.0), twelve player shots
in 18 minutes made `target:isExist()` raise `attempt to call method 'isExist' (a nil value)` on
the object `weapon:getTarget()` returned — although the scripting API documents `isExist` on every
`Object`. What the object is was not measured: a scenery object is the hypothesis. A guard written
`if not target or not target:isExist()` handles a weapon with no target and a target destroyed
since, and still raises on this one.

Measured on 2026-10-14 (Caucasus, single player, through the fiddle hook): an AI A-10C's four
AGM-65D on a BTR-80 each got a complete `Unit` (`isExist` a function, `Object.getCategory` 1), at
the shot and 2 s later. So the defect is not on a guided shot at a unit. The scenery and static
cases could not be measured by AI: tasked with `AttackMapObject` on a house or `AttackUnit` on a
static `Hangar A`, AI A-10Cs flew over, fired nothing and dropped their stores.

**What to do:** Ask the object whether it has the method before calling it (`type(target.isExist) == "function"`),
or call through the class (`Object.getCategory(target)`) inside `pcall`. Never assume
`getTarget()` returns a unit.

*What it cost:* The sanctuary's missile protection raised in the scheduler on each of those shots, and recorded
none of them (FIX-SANCTUARY-WEAPON-TARGET-NO-ISEXIST).

### `LoSetCameraPosition` moves the F11 camera only from the export state {#camera-moves-only-from-the-export-state}

Measured **2026-10-28**.

Sent from the GUI state (the dcs-fiddle hook's own environment, port 12081 `env=default`),
`LoSetCameraPosition` returns without an error and the camera does not move; in the F10 view it pans
the map instead. Sent through `net.dostring_in("export", …)` (`env=export`) with the free camera
(F11) on, it puts the camera exactly where asked. The basis it takes is x forward, y up, z right and
p the position, in world axes: x north, y altitude, z east.

**What to do:** Send the camera order to the `export` state, in F11, and send it twice with a pause of a few seconds:
the first frames after a jump can be black while the scenery loads. `veaf-tools dcs recon-shoot` does
both.

*What it cost:* The first reconnaissance shots of "Marteau du Golan" (Syria, 2026-10-28) left the camera where it was,
then moved the F10 map, before the export route was found.

### After a long F11 camera jump, the terrain stays blurred for several seconds {#terrain-blurred-after-a-long-camera-jump}

Measured **2026-11-17**.

Moved tens of kilometres by `LoSetCameraPosition`, the free camera shows the new place at once, but
the terrain textures load over several seconds: a picture taken 2.5 s after the jump is blurred. On
the Falklands Open Training, 4 photos out of 26 were blurred at 2.5 s, none at 10 s.

**What to do:** Leave the camera on the place about ten seconds before taking the picture. `veaf-tools dcs
recon-shoot` does it (`--warmup`, 10 s by default), then reads the units' positions again, so that
the wait does not leave moving vehicles out of their rings.

*What it cost:* Four Falklands recon photos taken again (2026-11-17).

### DCS's screenshot command writes the picture even with its window in the background {#screenshot-command-works-in-the-background}

Measured **2026-11-17**.

`LoSetCommand(257)` (`iCommandScreenShot`) sent to the `export` state writes the rendered frame to
`Saved Games\DCS\Screenshots`, whatever window is in front; a grab of the Windows screen needs the
DCS window in front and uncovered, and returns it black on a capture of all screens.

**What to do:** Ask DCS for its own screenshot and pick the file up. `veaf-tools dcs recon-shoot` does it by default
(`--capture dcs`); the file is read, then deleted.

*What it cost:* Before it, a recon run took the computer for its whole length: 203 Open Training photos were taken
with the window in the background (2026-11-17).

### A route pushed with `setTask` runs a waypoint's tasks only once the group reaches that waypoint, the first one included {#route-tasks-wait-for-their-waypoint}

Measured **2026-12-04**.

A tanker moved by `veafMove` (Arco 1, Persian Gulf Open Training, DCS 2.9.32) left DCS's native Tanker menu and came
back, with its « on station » call, right after it flew past the first waypoint of its new route, about three
minutes away: the Tanker task, the beacon and the unlimited fuel sat on that waypoint, as the Mission Editor puts
them on the point the tanker starts from. Nothing fails; the tasks simply wait.

**What to do:** Put the tasks that must run at once on a waypoint the group reaches at once: `veafMove.moveTanker` opens the moved
route a minute of flight ahead of the tanker. Not on the aircraft itself: a waypoint inside its turn radius makes the
AI circle to reach it.

*What it cost:* Issue #1378: a player who called the tanker to him could not find it in the Tanker menu.

### A bomber left weapons free bombs whatever it flies past, `AttackUnit` tasks or not {#weapons-free-bomber-attacks-what-it-flies-past}

Measured **2026-12-08**.

Two B-1B, ROE weapons free (0), each given a list of `AttackUnit` tasks on other targets, dropped
GBU-38 on a Kub battery 23 km off their axis, one before and one after their own targets. A third
B-1B, ROE open fire (2) with the same kind of task list, bombed its eight vehicles and left alone a
pair of enemy vehicles 3 km off its axis.

**What to do:** Give an attack aircraft ROE open fire (2) with its `AttackUnit` tasks: it attacks the targets it is
given and nothing else.

*What it cost:* Seven GBU-38 on the wrong target in the FIX-CAMPAIGN-RAID-EFFECTIVENESS measurements; the SEAD
measurement of the same session was spoilt, its Kub destroyed by the bombers before the HARMs came.

### An `AttackUnit` task given at a waypoint under ROE weapons hold is dropped, not kept for later {#attack-unit-under-weapons-hold-is-dropped}

Measured **2026-12-08**.

A raid's SEAD pair was given, at its first waypoint, ROE weapons hold (4) then one `AttackUnit`
(weapon ARM) per radar of Taftanaz, the ROE to go open fire (2) at its push waypoint. It flew its
hold, pushed, and passed 16 km from the six radars with its four HARMs. Set open fire by hand at
that point, it still fired nothing and flew on in a straight line: the attacks were gone. Given at
the push waypoint, after the open-fire option, the same attacks fired two HARMs 65 km out and
destroyed the Dog Ear radar.

**What to do:** `AttackUnit` is a main task, not an en-route one: give it at the waypoint where the weapons are
free, after the ROE option. An en-route task (`EngageTargetsInZone`) given under weapons hold is
kept and fires once the ROE allows it.

*What it cost:* The first bought raid of the FIX-CAMPAIGN-RAID-EFFECTIVENESS measurements: its SEAD never fired.

### A group spawned again gets new unit ids, and an `AttackUnit` on an old id is dropped without a word {#attack-unit-on-a-respawned-unit-is-dropped}

Measured **2026-12-08**.

A B-1B was given seven `AttackUnit` tasks (GBU-38) on Idlib's garrison at 10:46:46. At 10:49:36 a
supply helicopter reinforced the garrison, which spawns its group again whole: same unit names,
new ids. The bomber flew its route to the egress point 15 km out and turned home with its 84 bombs,
no release, no error in `dcs.log`.

**What to do:** Keep each target's name with its id, and before the release compare them: a unit found under its
name with another id was spawned again; give the attacker its targets anew.

*What it cost:* The unescorted raid of the FIX-CAMPAIGN-RAID-EFFECTIVENESS measurements: 600 credits, nothing hit.

### A scripted AI UH-1H aborted 5 s after its take-off, no hit seen, then crashed {#ai-helicopter-lost-at-take-off-no-hit}

Measured **2026-12-12**.

Measured in the Campagne server's `dcs.log` (Syria, persistent campaign « Bouclier de l'Oronte »).
A capture UH-1H bought by the players was spawned on the ground near the centre of Jisr al-Shughur (`veaf.findSpawnPoint`, 600 m, 30 m clearance).
These events, and nothing else, name its unit:

| Time | Event |
|---|---|
| 20:42:16 | spawn, `engine startup` |
| 20:42:52 | `takeoff` |
| 20:42:57 | `ai abort mission` |
| 20:43:01 | the campaign's follower no longer finds a live unit (`isExist()` and `getLife() >= 1`) |
| 20:43:07 | `eject` |
| 20:43:47 | `engine shutdown` |
| 20:45:10 | `crash` |

No `shot`, `hit` or `kill` names it.
Not established: what damaged it (a building, a tree, a power line, a vehicle at its take-off point), nor whether it repeats.

**What to do:** None known yet.
The campaign refunds a bought helicopter that never got farther than `HELICOPTER_REFUND_RADIUS` (5 km) from its start.
It logs what DCS still answers of a lost helicopter (life, in the air, distance from its start), to tell the cause next time.
An in-game check through the bridge, at the same take-off point, is the measure still to take.

*What it cost:* 250 credits lost by the players, and a capture they could not explain (FEAT-CAMPAIGN-REX-FEEDBACK-2026-12-12 ticket 01).

### An AI B-1B was hit by one of its own GBU-38 seconds after releasing it {#bomber-hit-by-its-own-guided-bomb}

Measured **2026-12-08**.

Raid 5 of FIX-CAMPAIGN-RAID-EFFECTIVENESS, on a local server: a lone B-1B with 84 GBU-38, ROE open
fire, one `AttackUnit` per garrison vehicle, at 8 147 m and about 220 m/s straight at Idlib. It
released one GBU-38 at t = 834 s and one at t = 835 s, 28.4 and 28.2 km from its aim. At t = 841 s
DCS sent a `hit` event with the B-1B as both initiator and target, weapon GBU-38; then the AI
aborted, the engines stopped and the crew ejected. One bomb ended 26 km from the aim, some 2 km
on from where both were released. No bomber was hit in the two other raids of that day that
released GBU-38 (26 to 33 km out), nor in the B-1B attack tests of the same lot at 7 000 m
(releases from about 25 km).
Not established: why. The bomber's track and the bombs' positions between the release and the hit
were not recorded.

**What to do:** None known. With the campaign's debug mode on, a campaign bomber and its nearest bomb are now logged
every second after each release (`RELEASE_TRACK_SECONDS`), to measure it on the next raid.

*What it cost:* The bomber and its 82 remaining bombs lost; nothing of the garrison hit (17 → 17).

### The VEAF servers sanitize `os` but leave `io` and `lfs` open: `os.time()` is nil in production {#veaf-servers-sanitize-os}

Measured **2026-10-03**.

The `MissionScripting.lua` of the VEAF production servers (`C:\DCS World OpenBeta Server\Scripts\MissionScripting.lua`,
measured 2026-10-03, read again 2026-12-14) runs `sanitizeModule('os')` and `sanitizeModule('loadlib')`, and leaves
`io` and `lfs` open. A mission script sees no `os` at
all: `os.time()`, `os.date()`, `os.getenv()` raise or, guarded, return nothing. No error otherwise: a script
that tests for `os` and falls back to nil goes silently without. On a mission maker's PC `os` is usually open,
so every test passes there.

**What to do:** Never rely on `os` in a mission script. For the real time, write a small file under `lfs.writedir()` and read
`lfs.attributes(path, "modification")` (`veafCampaign.wallClock`, FIX-CAMPAIGN-WALLCLOCK-NO-OS); throttle it,
since a burst of events would write one file each.

*What it cost:* `veafCampaign.wallClock()` returned nil in production: the SITAC block had no `started`, so the website showed
no controller contact card on a campaign (callsign renaming did not work), and the losses on the map's
timeline had no time.

### A weapon of a mod the server lacks raises no shot, and its hits carry no weapon; some hits of stock weapons carry none either {#hits-without-a-weapon}

Measured **2026-12-16**.

On a dedicated server, some `S_EVENT_HIT` give no weapon and no weapon name. No error: a script that reads
the weapon of a hit sees nothing. Read in the logs of the VEAF servers, 2026-12-08 to 2026-12-16:

| What was fired, by a player | Its `shot` | Its `hit` |
|---|---|---|
| AGM-88F of a mod the server does not have | none | no weapon, some 14 hits on 4 units in 0.8 s (t=6122.2 to 6123.0) |
| AGM-65F, AGM-65D, AIM-120C (stock) | named | named for some shots, no weapon for others, 18 to 31 s after the shot |
| CBU-97 (stock) | named, the dispenser's | the submunitions': no weapon, 12 to 41 s after the release, over 3 to 6 s |
| CBU Mk-20 Rockeye (stock) | named | named, `Mk 118` |
| M-61 gun | none; `start shooting` and `end shooting` name it | no weapon, up to 1.5 s after `end shooting` |

An AI's gun hits name their shell (« 35mm HE »). A secondary explosion gives a hit with neither weapon nor
shooter (a ZIL-131 beside the radar, t=6122.238), or with one of the map's own vehicles as the shooter, of no
side (`KAMAZ-TENT-P_1`, combat log of 2026-11-16, t=1118.827). An AI unit that rams another, or blows up beside
it, is itself the weapon of the hit: `getTypeName` gives the unit's type, with no weapon name (a Leopard-2 into a
T-80UD). A hit may also carry a weapon object that gives no type (a Marder, 2026-11-16, t=2641.41): test what the
object answers, not only whether there is one. Not measured: a player's own collision.

**What to do:** Do not take a hit without a weapon for a mod's weapon. First look for what explains it: a followed weapon of
the same shooter near the target, a bomb of theirs that opened in the last 30 s, their gun since its last
`S_EVENT_SHOOTING_END`, no shooter at all or one of no side (`onUnnamedHit` in `veafCampaign.lua`).
For a mod's weapon to be seen in flight, the server needs the mod.

*What it cost:* AGM-88F fired on an SA-5 site of the campaign showed nowhere on the game master's map, neither in flight nor
as an impact; and the impacts of stock missiles lost what they had hit.

## Weather and wind {#weather}

### The Mission Editor's ground wind is the 10 m wind only at the sea shore: inland, DCS flies up to 2.1 times it {#editor-ground-wind-is-not-the-surface-wind}

Measured **2026-10-31**.

DCS 2.9.31.29434, static weather. The ground setting (`weather.wind.atGround`) is a level at 0 m above
**sea level**, multiplied by `45^0.2` = 2.141; near the ground the wind is reduced by `(h / 500)^p`,
less the higher the terrain (`p` 0.195 at sea level, 0.024 above 1,500 m). So the 10 m wind is 1.34
times the setting on an airfield at 250 m, 1.87 times at 1,000 m, and about 2.1 times the setting
blows between 300 and 600 m above the ground. With `at2000` under 2.14 times `atGround`, the wind
peaks in that low layer, then drops: a jet.

Measured on *Marteau du Golan* (Syria): 9 m/s set at the ground (17 kt, the figure the briefing
announced) gave **24 kt at 10 m above Rosh Pina and 36 kt at 1,000 ft above it**; the helicopter
pilots took 35 kt on the nose with no warning. The model was decoded from `Weather.dll` and checked on
five runs of 5,392 points each, every one within 0.0003 m/s: whitepaper `dcs-wind-model`.

**What to do:** Never type a DCS setting as the wind. `set_weather` and the weather variants take the wind wanted
10 m above a reference airfield and write the setting that gives it (`at2000` 2.2 times the ground,
veered 20°); brief the wind their answer gives by layer (`simulated_wind`, `inspect_built_mission`),
and run `veaf-tools dcs mission-check` on the built mission: it compares the briefing with the model,
without DCS.

*What it cost:* *Marteau du Golan*, 2026-10-31: helicopters met 36 kt at 1,000 ft under a briefing of 17 kt.

### A surface wind and a 2,000 m wind in opposite directions make a layer with no wind between them {#opposed-wind-layers-make-a-layer-without-wind}

Measured **2026-10-31**.

DCS blends the levels' wind **vectors**, not their speeds: between a surface wind from the north and a
2,000 m wind from the south of the same strength, the wind falls to nothing in the layer where the two
weigh the same, then turns round. Measured over the sea with 10 m/s from 0 at the ground and 10 m/s
from 180 at 2,000 m (whitepaper `dcs-wind-model`, section 3.3). Two layers at an angle dip too, less:
computed with 5 and 11 m/s, 0.4 kt at 30°, 1.3 kt at 45°, 6 kt at 90°.

**What to do:** Turn the wind with height by 30° at most (`wind_veer`, 20° by default); never set an upper wind opposed
to the surface one.

### A cloud preset has a base range the Mission Editor enforces, but a mission file may hold any base {#cloud-preset-base-outside-its-range}

Measured **2026-12-12**.

Each DCS cloud preset has a base range, `presetAltMin` / `presetAltMax` in metres above the sea in
`Config/Effects/clouds.lua` (Preset1: 840 to 4200 m; Preset17 to Preset20 start at 0). The Mission
Editor keeps the base inside it, a tool writing the mission file does not have to: the VEAF blank
mission held `Preset1` at base 0, and the Campagne mission inherited it. DCS loads it without a
word; the VEAF ATIS read the base as it was and announced the clouds 1000 ft under Taftanaz, the
campaign map "FEW 0 ft". Not measured: that DCS itself draws such a sky at the range's bottom.

**What to do:** Write a preset's base inside its range (`veaf_libs.cloud_presets.cloud_base_in_range`, the same
table as `_dcsPresetBaseRange` in `veafWeather.lua`): `set_weather` and the weather variants pick
a base in range, `campaign next` moves one that is outside, and the VEAF ATIS reads the base inside
the range.

*What it cost:* The cloud line of `/atis` and of the campaign map was wrong on the Campagne server
(FEAT-CAMPAIGN-SITAC-WEATHER ticket 05).

<!-- END GENERATED -->

## For script developers {#script-developers}

Written by hand: these concern code running in DCS, not a mission someone is building.

### Activating a Skynet IADS undoes anything you forced beforehand

Measured **2026-09-21**. `veafSkynet.delayedActivate` → `SkynetIADS:activate()` **rebuilds the radar
coverage**, and building coverage calls `setToCorrectAutonomousState()` on every site. So any state
forced before the activation is silently overwritten.

Concretely: a `resetAutonomousState()` scheduled at t = 10 s left every battery `LIVE/autonomous`
again by t = 64 s. The same call at t = 40 s held for the whole mission.

**Schedule anything that fixes IADS state after the activation, not after the enrolment.** The two
are not the same moment.

### `net.load_mission` is a no-op in single player

Present, `isServer()` is true, and calling it from the menu returns nil and loads nothing (ED: server
only). So an unattended harness cannot load a mission in SP — a human loads it, or you drive a server.

### Scenery deaths do not look like unit deaths {#events}

`event.pos` is nil, `isExist()` is false while `getPosition()` still answers, and `getName()` returns
the numeric `id_`. Anything walking death events has to special-case scenery or it drops the
destruction silently.

### `Group:destroy()` is deferred

The destroyed groups still appear in `coalition.getGroups` within the **same** call and are gone a few
seconds later. A verification that reads back immediately will disagree with itself — the quirk
behind #946/#947.
