# Pilot Guide — VEAF Mission Creation Tools

This guide is for players flying missions that use the VEAF framework. No technical knowledge is required: everything is done in-game, with the mouse and keyboard.

---

## Table of Contents

1. [What is VEAF MCT?](#what-is-veaf-mct)
2. [Recognising a VEAF Mission](#recognising-a-veaf-mission)
3. [Try it in game: the demo mission](#demo-mission)
4. [The F10 Radio Menu](#the-f10-radio-menu)
5. [Marker Commands](#marker-commands)
6. [Assets: Tankers, AWACS, Carriers](#assets)
7. [Combat Zones and Missions](#combat-zones-and-missions)
8. [CAS Training](#cas-training)
9. [Security and Permissions](#security)
10. [Tips for Your Aircraft](#tips-for-your-aircraft)
11. [Frequently Asked Questions (FAQ)](#frequently-asked-questions-faq)
12. [Community and Support](#community-and-support)

---

## What is VEAF MCT?

VEAF Mission Creation Tools (VEAF MCT) brings DCS World missions to life and makes them interactive. In a regular mission, everything is fixed in advance. With VEAF MCT, you can act while flying:

- spawn enemy units on demand;
- request a tanker, an AWACS or a carrier;
- launch a Close Air Support (CAS) training session at the difficulty level of your choice;
- activate combat missions prepared by the mission maker.

These capabilities come from small programs — called **scripts** — that the mission maker has added. **You have nothing to install**: everything is already included in the mission. You give orders in two ways: through the **radio menu** (F10 key) or by **placing a marker** on the map.

---

## Recognising a VEAF Mission

Three signs tell you a mission uses VEAF:

1. **Startup messages** appear in the lower-right corner of the screen at launch, listing the loaded VEAF modules.
2. **A "VEAF" submenu** appears under **F10 → Other**.
3. **Map markers** show tanker tracks, AWACS orbits or combat zone positions.

> 📷 *Screenshot coming soon: VEAF startup messages in the lower-right corner.*

---

## Try it in game: the demo mission {#demo-mission}

The [demo mission](https://github.com/VEAF/VEAF-Demo-Mission-v6/blob/main/README.en.md) (Caucasus) shows **every VEAF feature**, one step at a time.
Take a slot, then open **F10 → Other → Guided tour**: each entry says where to go, what to do and what to look for, and puts a mark on your map.
It comes in a French and an English version.

---

## The F10 Radio Menu

All VEAF MCT features are available from **F10 → Other → VEAF**. (The radio menu is the list that opens with the F10 key; "Other" groups the commands added by the mission.)

```mermaid
graph TD
    F10[F10 Radio Menu] --> Other[Other] --> VEAF[VEAF]
    VEAF --> CZ[COMBAT ZONES]
    VEAF --> Res[ASSETS]
    VEAF --> Miss[MISSIONS]
    VEAF --> Assist[Assistance]
    VEAF --> CAS[CAS MISSION]
    Assist --> AS1["Cold start — F-16C"]
    Res --> A1["Arco 1-1 — tanker"]
    Res --> A2["Overlord — AWACS"]
    VEAF --> Carrier["CARRIER OPS"] --> CarrierSide["CARRIER OPS - BLUE / RED"]
```

> 📷 *Screenshot coming soon: VEAF submenu in the F10 radio menu.*

The exact contents depend on what the mission maker has enabled: some missions will not have every entry.

The menus **always come in the same order**, whatever the language of the mission — the most used first:

1. CAMPAIGN (in a campaign mission)
2. COMBAT ZONES
3. WEATHER AND ATC
4. ASSETS
5. MISSIONS
6. CARRIER OPS
7. TRANSPORT MISSION
8. SPAWN
9. SPOTTER NETWORK
10. MOVE
11. NAMED POINTS
12. GUARDIAN
13. OPPOSITION

Then come the other entries (Assistance, CTLD…), in alphabetical order, and **CAS MISSION always last**. An F10 menu page holds 10 entries: past that, the last one is "Next page", and CAS MISSION then ends up on page 2.

---

## Marker Commands {#marker-commands}

In addition to the radio menu, you can give orders by writing a **command in a marker** on the F10 map.

**How to do it:**

1. Open the map (F10).
2. Right-click → **Add marker**.
3. Type the command in the marker's text field.
4. Confirm.

VEAF detects the marker, runs the command at the marker's location, then removes it automatically.

> 📷 *Screenshot coming soon: typing a command into an F10 map marker.*

> On multiplayer servers, some commands require a password. See [Security and Permissions](#security).

### Aliases: the simplest method

An **alias** is a shortcut prepared by the mission maker. It starts with a hyphen `-` and triggers a full command behind the scenes. It is the easiest way to spawn units: you only need to know the shortcut's name.

**Common air-defence aliases:**

| Alias | What spawns |
|-------|-------------|
| `-sa2` | SA-2 Guideline (S-75) battery |
| `-sa6` | SA-6 Gainful (2K12 Kub) battery |
| `-sa10` | SA-10 Grumble (S-300) battery |
| `-sa11` | SA-11 Gadfly (9K37 Buk) battery |
| `-sa15` | SA-15 Gauntlet (Tor) squad |
| `-sa22` | SA-22 Greyhound (Pantsir-S1) squad |
| `-shilka` | ZSU-23-4 Shilka AAA |
| `-manpads` | MANPADS squad (man-portable surface-to-air missiles) |
| `-samLR` | Random medium-range air defence group (despite its name, no long range) |
| `-samVLR` | Random long-range SAM battery, suited to the mission's era |
| `-samSR` | Random short-range SAM battery |

**Common vehicle and ship aliases:**

| Alias | What spawns |
|-------|-------------|
| `-burke` | USS Arleigh Burke IIa destroyer |
| `-ticonderoga` | Ticonderoga cruiser |
| `-mortar` | Mortar team |
| `-arty` | M-109 artillery battery |
| `-mlrs` | MLRS rocket battery |
| `-attack_convoy_red` | Red attack convoy |

> 📷 *Screenshot coming soon: units spawned by an alias command, shown on the map.*

> **Tip:** every alias that comes with VEAF is in the [alias reference](../ALIASES.en.md). A mission can add its own: ask your server administrator for them.

### Raw Commands (Advanced)

For anything not covered by an alias, you can write a full VEAF command directly. These commands start with an underscore `_`.

**Spawn a unit — `_spawn unit`:**

```
_spawn unit, name shilka
_spawn unit, name T-80UD, multiplier 4, hdg 270
```

Common options:

| Option | Description | Example |
|--------|-------------|---------|
| `name [TYPE]` | DCS unit type (required) | `name T-80UD` |
| `multiplier [N]` | Number of units in the group | `multiplier 4` |
| `hdg [DEG]` | Initial heading in degrees | `hdg 270` |
| `alt [FT]` | Altitude in feet (aircraft) | `alt 15000` |
| `speed [KT]` | Speed in knots | `speed 450` |
| `side [blue/red]` | Force the coalition | `side red` |

**Spawn a predefined group — `_spawn group`:**

```
_spawn group, name sa6
_spawn group, name RED-SAM-SITE, hdg 180
```

The name is that of a group from the VEAF catalogue (for example `sa6`, the SA-6 battery) or of a group the mission maker defined.

**Spawn a helicopter with a task:**

```
_spawn unit, name mi24, task orbit
_spawn unit, name uh1, task transport, dest FOB-NORTH
```

With no `task`, it stays on the ground, engine off. The tasks and the aliases are detailed in
[veafSpawn — helicopters](../mission-maker/scripts/veafSpawn.en.md#helicopters).

**Spawn a combat air patrol (CAP) — `_spawn cap`:**

```
_spawn cap, name Su-27, alt 25000, capradius 20
```

**Spawn an AWACS, or an escort for your airplane — `-awacs`, `-escort`:**

```
-awacs escort f15-fox3
-escort f15-fox3
```

Place the `-escort` marker next to the airplane to escort; for your own airplane, *F10 → VEAF → SPAWN → Escort me (…)* is enough.
Details in [veafSpawn — AWACS](../mission-maker/scripts/veafSpawn.en.md#awacs) and [escort](../mission-maker/scripts/veafSpawn.en.md#escort).

**Smoke, flares, explosions:**

```
_spawn smoke, color red
_spawn flare, shells 5
_spawn bomb, power 500, shells 3
```

### Delaying or repeating a command {#delay-and-repeat}

A command can run later, or several times in a row.
Times are in seconds, counted from the moment you confirm the marker.

| What you want | Write | What happens |
|---|---|---|
| Delay an alias | `-armor!600` | the armor group appears 10 minutes later |
| Delay a raw command | `_spawn group, name sa6, delayed 600` | the battery appears 10 minutes later |
| Repeat | `-armor, repeat 3, delay 300` | one group at once, then three more, one every 5 minutes |

- `!600` is stuck to the alias name, with no space, before the options: `-armor!600, side red`.
- `repeat` counts the repeats **on top of** the first time: `repeat 3` makes four groups.
- `delay` is the time between two repeats, 5 seconds at least. Without `delay`, they follow each other every 5 seconds.
- Do not mix up `delay` and `delayed`: `delayed` puts off the start.
- `repeat`, `delay` and `delayed` work with the `_spawn` commands and the aliases that spawn something. The aliases open to everyone, such as `-smoke` or `-jtac`, only accept `!600`.

A delayed or repeated command cannot be cancelled: the marker is already gone.

### Removing what you spawned {#remove-your-spawns}

The mission remembers what **your** markers spawned: an alias (`-sa6`, `-armor`, `-convoy`, `-farp`…), a raw command (`_spawn`, `_cas`…).
You remove it yourself from **F10 → VEAF → SPAWN → Next page → My spawns → [your name]** (*My spawns* comes after the SPAWN menu's commands, which fill its first page):

- **Remove all** removes everything you spawned;
- each marker has its own entry, named after what you typed and the mission time (for example `-sa6 14:32`): it removes that marker's spawn only, a whole convoy or group included.

The *My spawns* menu only shows up when you have something to remove.
What has already been destroyed leaves the list by itself; a partly destroyed group is removed whole.

A few details:

- **The pilot counts, not the aircraft**: switch aircraft and you find your list again.
- **In a two-seater or a flight**, DCS cannot tell who clicks in the F10 menu: every occupant of the group sees everyone's spawns, each under his own name.
- **Nobody else can remove your spawns** through this menu. `-destroy` stays the trusted members' command.
- **Leaving the server removes nothing**: someone may still be using it. Clean up before you go.
- **Combat zones** are not concerned: they remove their own units when deactivated.

---

## Assets

**Assets** are the mission's shared support aircraft and vessels: tankers, AWACS and ships. You find them under **F10 → VEAF → ASSETS**.

> 📷 *Screenshot coming soon: the ASSETS menu and one asset's submenu.*

### Tankers, AWACS and ships

**F10 → VEAF → ASSETS → [Asset name] → Get info on [Asset name]**

The menu does not group assets by category: every tanker, AWACS or ship has its own submenu directly, named after the asset. There is no *Tankers* or *AWACS* step to go through.

What the info shows depends on the asset: for a tanker, its position, TACAN channel (navigation beacon), radio frequency and refuelling type; for an AWACS, its callsign, frequency and position.

Two more commands may appear in an asset's submenu:

- **Respawn [Name]** — brings it back if it has been destroyed. Available to everyone.
- **Dispose of [Name]** — removes it from the mission. Restricted to authenticated players.

An asset the mission maker did not make consultable has no submenu at all: its **Respawn [Name]** sits directly in the ASSETS menu.

### Carriers

Carrier air operations have their own **CARRIER OPS** menu (not under *ASSETS*), with a submenu per coalition and then per carrier.

| Action | Menu path |
|--------|-----------|
| Turn the carrier into the wind (45 minutes) | CARRIER OPS → [coalition] → [Name] → Start carrier air operations for 45 minutes |
| Turn the carrier into the wind (90 minutes) | CARRIER OPS → [coalition] → [Name] → Start carrier air operations for 90 minutes |
| Stop operations and resume the route | CARRIER OPS → [coalition] → [Name] → End air operations |
| Get info (BRC, TACAN, ICLS, radio) | CARRIER OPS → [coalition] → [Name] → ATC - Request informations |

> 📷 *Screenshot coming soon: carrier recovery submenu.*

**Recovery procedure:**

1. **Request air operations** 10–15 minutes before your approach (*Start carrier air operations for 45 minutes*). The carrier turns into the wind to provide its target relative wind over the deck (about 20–25 knots depending on the carrier).
2. **Check the info** (*ATC - Request informations*):
   - **BRC** (*Base Recovery Course*): the deck heading for recovery;
   - **TACAN channel** (e.g. 73X): for navigation to the carrier;
   - **ICLS channel** (e.g. 13): for glideslope guidance (F/A-18C, F-14);
   - **ATC frequency**.
3. **Approach and land** following TACAN, then ICLS.
4. **After landing**, choose *End air operations* to return the carrier to its route.

> Air operations time out automatically after 45 minutes (90 minutes if you chose the longer option).

---

## Combat Zones and Missions

### Combat Zones

> **The F10 menu follows the mission's language** (`mission.language`). The labels below are the ones
> an English mission shows; a French mission shows their French equivalents.

A **combat zone** is an area prepared by the mission maker that you activate on demand. On activation, enemy units spawn; once all are destroyed, the zone is complete and can be replayed.

| Action | Menu path |
|--------|-----------|
| List available zones | `COMBAT ZONES` |
| Activate a zone | `COMBAT ZONES` → [Zone] → `Activate zone` |
| Check zone status | `COMBAT ZONES` → [Zone] → `Get info` |
| Mark the zone with smoke | `COMBAT ZONES` → [Zone] → `Request RED smoke on target` |
| Deactivate / clean up | `COMBAT ZONES` → [Zone] → `Deactivate zone` |

**You only see your own side's zones.** A combat zone can be played from red as well as from blue,
and its submenu appears only on the side it belongs to: two pilots on opposing sides therefore see
different lists under *COMBAT ZONES*, and a zone missing from yours is not a missing zone. A mission
maker who wants the old behaviour — everybody sees everything — declares
`radio_menu_coalition: ALL` on the zone.

### Missions

**Missions** are more elaborate scenarios, with objectives and progress tracking.

| Action | Menu path |
|--------|-----------|
| List missions | `MISSIONS` → `List available` |
| Activate | `MISSIONS` → [Mission] → `Activate mission` |
| Read status and objectives | `MISSIONS` → [Mission] → `Get info` |
| Abort | `MISSIONS` → [Mission] → `Deactivate mission` |

---

## CAS Training

The **CAS** generator (*Close Air Support*) creates a zone of ground targets with an adjustable threat level. Ideal for practising attacks on enemy positions.

**Workflow:**

1. **Generate** — place a `_cas` marker on the map (with optional parameters, see below). The **CAS MISSION** submenu, last under F10 → VEAF, is always there: with no CAS mission running, its entries answer "No CAS mission: place a -cas marker on the F10 map".
2. **Mark the zone** — *Target markers → Request smoke on target area* or *Request illumination flare over target area* (3-minute cooldown between smokes, 2 minutes between flares).
3. **Get info** — *Target information*: position, unit composition, status.
4. **Engage** — attack the marked targets.
5. **Advance** — the zone moves to the next one automatically when all units are destroyed, or use *Skip current objective*.

> 📷 *Screenshot coming soon: smoke marking a CAS target.*

**Set the difficulty** via marker: `_cas, size 3, defense 2, armor 3`

| Level (`defense` / `armor`) | Typical composition | For whom |
|-------|---------------------|----------|
| 0 | Infantry, jeeps, no AA | Beginners |
| 1 | Light vehicles, MANPADS | Easy |
| 2 | Armoured personnel carriers (APC), light AA | Intermediate |
| 3 | Infantry fighting vehicles (IFV), medium AA + SHORAD | Advanced |
| 4 | Main battle tanks (MBT), ZSU + SA-9 | Difficult |
| 5 | Heavy armour, SAMs | Expert |

Options for the `_cas` command: `size [1-5]` (force size), `defense [0-5]` (AA level), `armor [0-5]` (armour), `side [blue/red]` (coalition).

---

## Security and Permissions {#security}

On multiplayer servers, the mission maker may restrict certain commands according to your permission level.

There are two ways to be allowed to run a command: **being recognised by the server**, or **giving
the password**. VEAF servers keep a list of pilots; if you are on it, your tier applies by itself —
you are never asked for a password for commands at or below your tier.

| Tier | Who passes without a password |
|------|-------------------------------|
| Open | Everyone, listed or not |
| Known pilot | Any pilot on the server's list |
| Trusted member | The pilots the server has singled out as such |
| Administrator | The server's administrators |
| Mission Master | Nobody: the password is required from everyone, whatever their tier |

The open commands: asset info, smoke, signal flares, naming a point. Others — spawning a group,
destroying a unit — need a higher tier.

An alias needs the tier of the command it launches: `-send` needs a trusted member, like `_radio`, with one exception — moving a tanker or an AFAC through an alias (`-tankerlow`, `-tankerhere`, `-afachere`…) is open to VEAF pilots ([an alias's level](../mission-maker/scripts/veafShortcuts.en.md#alias-level)).

If you are not on the list, add the password of the required tier to each protected command
(`password` keyword, e.g. `_spawn group, name ..., password [PASSWORD]`): it is checked command by
command. There is no session and no duration — nothing to open, nothing that expires. The password is
set by the mission maker or server administrator, and there is one per tier — the administrator's
also opens everything below it.

**F10 menu**: DCS cannot tell which occupant of a group clicked a menu entry. Protected F10 menu
commands therefore work at the level of the group's **lowest-graded occupant**. If that holds you
back (shared multi-crew aircraft), place a marker containing `_auth elevate`: the group rises to your
own level for 2 minutes, never higher.

### A worked case: the instructor and the student {#instructor-and-student}

You are a trusted member; your student has just created their account and is on no list at all. You
both climb into the same L-39.

- **Your marker commands keep working normally.** A marker carries its author's name, so the server
  knows you placed it, and your tier applies.
- **Protected F10 menu entries, however, stop responding**: the group acts at the level of its
  lowest-graded occupant, and that is your student.
- **To get your rights back**, place an `_auth elevate` marker. For 2 minutes the whole group — you
  *and* your student — acts at **your** level. After that the group falls back to the student's
  level. Place the marker again if you still need it.

Two things not to confuse: `_auth elevate` raises the group to **your** level and never higher, and a
plain `_auth [PASSWORD]` elevates nothing at all — it only clears the password for the command being
issued.

---

## Tips for Your Aircraft

### Fighters (F-16C, F/A-18C, F-15C, Su-27…)

- Use the AWACS for threat vectors before engaging.
- Spawn an enemy CAP with `_spawn cap, name Su-27` for a realistic intercept scenario.
- Activate a predefined intercept mission from the F10 menu.

### Attack aircraft (A-10C, Su-25, F/A-18C…)

- Start CAS training at difficulty 1 or 2.
- Use **Smoke** to mark the target before attacking.
- Increase difficulty gradually (level 3 and up: SEAD-worthy threats).

### Helicopters (AH-64D, Ka-50, Mi-24…)

- Keep difficulty between 0 and 2 (minimal AA).
- Use `_spawn armorgroup, size 5, spacing 8` for dispersed armour targets — `size` is how many
  vehicles, and `spacing` widens the gap between them as a multiple of each vehicle's own footprint
  (so a bigger number spreads the group out).
- Use terrain masking to approach below AA radar coverage.

### Transports (C-130, Mi-8, UH-1H…)

- Spawn a FARP as a destination: `-farp FARP Alpha`.
- Use CTLD integration (if enabled) for troop and cargo missions.

---

## Frequently Asked Questions (FAQ)

**How do I know if a mission uses VEAF?**
Press F10: if a "VEAF" submenu appears under "Other", it is a VEAF mission.

**My marker commands don't work. Why?**
Check the syntax (raw commands start with `_`, aliases with `-`). In multiplayer, if you are not on the server's pilot list, add `password [PASSWORD]` to the command. For the F10 menu, remember the group acts at the level of its lowest-graded occupant: `_auth elevate` raises it to your own level for 2 minutes. Also check that the server allows marker commands.

**What unit names can I use with `_spawn unit`?**
A vehicle's or a ship's DCS type (`T-80UD`, `M-1 Abrams`, `ZSU-23-4 Shilka`), its name in the mission editor (`MBT M1A2 Abrams`) or a VEAF alias (`sa8`, `shilka`); upper and lower case do not matter.
An aircraft cannot be spawned this way: use a CAP patrol.
An air-defence battery is a group, not a unit: use its shortcut, for example `-sa6`.

**The units I spawned disappeared. Is that normal?**
The VEAF scripts do not remove what you spawned on their own: only you (the *My spawns* menu), a trusted member (`-destroy`) or deactivating a combat zone do.
If units disappear otherwise, they were destroyed, or a script specific to that mission cleans up: ask its maker.

**How do I move to the next CAS target?**
F10 → CAS MISSION → *Skip current objective*. To start over, place a new `_cas` marker.

**Can I spawn friendly units?**
Yes: add `side blue` to your command.

---

## Community and Support

- **[Getting help](../SUPPORT.en.md)** — where to go depending on your situation, and what to provide.
- **VEAF Discord**: [veaf.org/discord](https://www.veaf.org/discord) — `#support` channel for real-time help.
- **Website**: [veaf.org](https://www.veaf.org)
- **GitHub**: [github.com/VEAF/VEAF-Mission-Creation-Tools](https://github.com/VEAF/VEAF-Mission-Creation-Tools)
