# Pilot guide to a persistent campaign

> This page says what you see and what you can do when you fly in a persistent campaign.
> It is for pilots, not mission makers.
> Prices and delays are the defaults: a server may set them differently.

## Join {#join}

- **In DCS**: Multiplayer, search for "VEAF" and take the campaign server. For the "Bouclier de l'Oronte" campaign, it is **VEAF (www.veaf.org) [fr] - Campagne**.
- **Radio**: SRS is mandatory, and it connects by itself when you enter the server.
- **The map**: [veaf.org/campaign](https://www.veaf.org/campaign), always up to date, no account needed.
- **A bug, an idea**: the campaign forum on the VEAF Discord. One thread per subject, with the time and what you were doing.
- **When**: at any hour. The server pauses when nobody is on, and the campaign resumes where it was.

## What you see {#what-you-see}

- **The F10 map** shows each zone as a circle in its side's colour, with its name, its waypoint number and its garrison's state, and the links between zones. Territory is tinted by side, and the front reads between the two colours.
- **An enemy garrison is "unknown"** until it has been reconnoitred: a low overflight, a drone, a spy team, or bought intel.
  Reconnaissance has two levels, each lasting the time of the intel.
  Bought intel and a spy team make the zone **informed**: its garrison and composition are known, not where each unit stands.
  A low overflight, a targeting pod, a drone or a JTAC make the zone **detected**: each unit shows on the website map, at its [last known position](site-map.en.md#ground-contacts).
  An enemy unit (garrison or convoy) a radar of your side sees is **detected** too, whatever its zone's level: AWACS, EWR, SAM, ship or AI-flown aircraft, and what they get by datalink.
  A pilot's eyes and a player's radar do not count.
  A reported enemy convoy is informed: its axis is known, not its vehicles.
  Pass within 3 km of one of its vehicles, under 1,500 m above the ground: the convoy is **detected** for 10 minutes.
  All its vehicles show on the website map and move there.
  A new pass starts the 10 minutes again.
- **Every announcement says who speaks**: "Blue command" or "Red command" for what a side does, "Intelligence" for what is learned about the enemy: a convoy leaving, a raid arriving.
- **An enemy column is announced once, when it leaves.**
  When you take a slot, you get the list of the enemy columns already reported and still on the road: assault or supply, from where, to where, how many kilometres from their target.
  And when an assault column comes within 15 km of its target, your whole side is warned once.
- **The theatre dossier** and the **kneeboard** give the day's situation, the network, the enemy, your assets and the radio.

## The F10 menu {#f10-menu}

F10 → Other → VEAF → **Campaign** gives:

| Entry | What it does |
|---|---|
| Situation | the campaign's state: zones, stock, production |
| Credits | your balance, the coalition's |
| My earnings | your own figures: session, on board, campaign, kill board |
| Tasks | three tasks at a time, marked on the map, then the known enemy convoys |
| Intel | the composition of the enemy zones that are reconnoitred |
| Shop | purchases (see below) |
| Assaults | a paid assault convoy |
| Supply network | your stock, your production, each of your zones' delay |
| Warehouse | load and unload ordnance |

Commands marked "(admin)" come last: they are reserved for administrators.

## Earning credits {#credits}

The coalition has **a single account**, saved with the campaign: 500 credits at the start.
You earn credits by destroying, taking, delivering:

| Gain | Credits |
|---|---|
| a ground unit destroyed | 10 |
| a SAM destroyed | 30 |
| an aircraft or helicopter shot down | 50 |
| a building of an enemy zone destroyed (factory, depot) | 100 |
| an ejected pilot brought to the MASH | 200 |
| a zone taken | 200 |
| a delivery to a friendly zone | 100 |
| a task completed | 200 to 400 |

**Half of a victory is acquired only on landing.** It is kept on board until you land at a friendly airfield, FARP or carrier, and lost if you eject or die first.

**My earnings** (F10 → Other → VEAF → Campaign → My earnings) shows your figures, to you alone:

- **This session**: what you earned, by reason.
- **On board**: the share of your victories your aircraft keeps until landing.
- **Campaign**: your total since the start, and your rank among the pilots.
- **Kill board**: your victories by category, your ordnance deliveries, your deaths.
- **The team**: what captures, tasks and resupplies earned the whole side during the session.

## The shop {#shop}

F10 → Other → VEAF → Campaign → **Shop**. Each item lists the zones it applies to, and a refused purchase costs nothing.

| Item | Effect | Price |
|---|---|---|
| JTAC drone | an MQ-9 over an enemy zone, lasing targets (code 1688); the zone is also reconnoitred | 300 |
| Illumination | flares over a zone | 50 |
| Smoke on targets | red smoke on three units of an enemy zone | 50 |
| Intel | an enemy zone's composition for an hour | 150 |
| Friendly CAP | a CAP of your side over one of your zones | 400 |
| BARCAP | a CAP in front of an enemy zone, out of its defences' range, to cover those who will strike it | 400 |
| Capture helicopter | a helicopter that goes to take a neutral zone | 250 |
| Resupply helicopter | a helicopter that goes to resupply one of your damaged zones | 200 |
| Escorted bomber raid | BARCAP, SEAD and bomber on an enemy zone, its buildings first | 1300 |
| Unescorted bomber raid | the bomber alone on an enemy zone | 600 |
| CAS flight | an attack flight that strikes the ground units of an enemy zone, then returns | 500 |
| SEAD flight | a flight that strikes an enemy zone's air defence, then returns | 600 |
| Escort for my group | two fighters for your group, over the nearest airfield | 300 |
| Tanker | a tanker (boom or basket) put back in the air out of the defences' range | 300 |

Only one CAS flight and one SEAD flight are airborne at a time.
If the bought aircraft (a raid's bomber, the CAP, the strike) has not taken off 10 minutes after its spawn, it is taken away and the side gets its credits back: a message says so.
A bought capture or resupply helicopter lost before it has flown 5 km from its start gives its credits back too; shot down farther, it gives nothing.
A refused purchase always says why, and nothing is charged.
The **assault convoy** (300) is bought elsewhere: F10 → Other → VEAF → Campaign → Assaults, open to every pilot of the players' side.

**Upgrade a zone.** Shop → Zone upgrades → one of your zones: a bought group (Hawk, NASAMS, IRIS-T, Patriot, Avenger, Rapier, Gepard, infantry, armour) joins the zone's garrison.
A zone holds at most 2 bought upgrades.
See [Zone upgrades](../PERSISTENT_CAMPAIGN.en.md#upgrades).

## Tasks {#tasks}

Three tasks at a time, drawn from the situation and renewed every 5 minutes, each marked on the map:

| Task | Done when | Reward |
|---|---|---|
| Attack the weakest enemy zone on the front | it is no longer the enemy's | 300 |
| Take a neutral zone next to you | it is yours | 300 |
| Resupply your most damaged zone | it is at full strength | 200 |
| Air superiority | 2 aircraft shot down | 200 |
| Intercept the enemy bombers en route | the bomber is shot down | 400 |

A task whose target has gone to the enemy is withdrawn, with no reward.

Two more tasks may come on top, each with a mark that follows the convoy:

- **Escort an assault convoy**: in the campaigns that allow it, our convoys leave on their own to attack the enemy; 300 credits when the zone is taken.
- **Support a convoy under attack**: one of our convoys is under fire while you fly; 200 credits if it gets out of it, 150 credits lost if it is destroyed.

When you attack an enemy zone, a JTAC drone may also join you for half an hour: the message gives its laser code.

The game master may post other tasks, on top of these three: defend a zone of yours, or a free task, a written order on a group or at a point.
Their order shows in the F10 menu « Tâches » (Tasks) and on the map.

Under the tasks, the menu lists the reported enemy convoys: departure, destination, distance left.
For a detected convoy, it also gives its vehicles, its position (bullseye and MGRS) and the detection time left after an overflight.

## Taking and holding a zone {#capture}

When a zone's garrison is destroyed, it becomes neutral.
To take it, hold the ground **with no enemy in the zone**:

- **2 minutes** with CTLD troops (a crate or troops dropped in the zone), a convoy, a `_spawn` group, a Combined Arms vehicle, or a landed helicopter together with other ground units;
- **10 minutes** with landed helicopters alone, which leave only a small garrison.

All helicopters count, not only transport ones: a landed Apache, Gazelle or Ka-50 holds the zone like a Huey. In flight, they do not count.
The F10 map shows the time left before the capture.

## Resupplying {#resupply}

You resupply a damaged friendly zone with:

- a **"Zone supplies" crate** placed in the zone;
- **CTLD troops** dropped in the zone (except the spy team and JTAC teams);
- a landed **supply helicopter**;
- or the "Resupply helicopter" purchase in the shop.

These deliveries act at once, without waiting for the network, and earn 100 credits.
They follow the same rule as the AI: a zone under fire, with an enemy assault convoy within 5 km or an enemy vehicle in it, receives nothing.
The details, with the delays, are in [Resupply and rebuilding](supply.en.md).

**For a factory**: a destroyed building is not rebuilt before 30 minutes, whatever the enemy does. After that, a delivery rebuilds one at a time.

## Destroying what keeps the enemy alive {#hit-the-enemy}

- **Factories.** Destroying their buildings, by bomb or with the sappers, deprives the enemy of production. It commits fewer convoys, reinforcements and garrisons.
- **Airbases.** Everything the enemy flies (CAP, strikes, SEAD, raids, helicopters) is paid from what its airbases make. Take them or destroy their buildings: its sky empties. Short of aircraft, it pulls its fighters back over a single base, and leaves the rest of the front uncovered.
- **Sappers.** Drop the CTLD "Sappers" group within 5 km of an enemy factory's buildings: it walks there, places its charges, and they blow 2 minutes later. Each building destroyed earns 100 credits.
- **Convoys.** An enemy convoy is announced when it leaves, with its axis on the map: it is a target. Destroyed on the way, it resupplies nothing.
- **Enemy resupply and capture helicopters** are announced too: intercept them. When one of them rebuilds a factory building, the "Intelligence" announcement tells you when it arrives.
- **Bomber raids** are announced. Everything takes off from the runway. The SEAD leaves first and fires all its anti-radiation missiles in one salvo, the bomber follows, then leaves by the cleared axis: that is your interception window.

## Carrying ordnance {#warehouse}

By helicopter or transport aircraft:

1. Landed on an airfield of your side: F10 → Other → VEAF → Campaign → Warehouse → **Load weapons**.
2. Landed on **another** airfield of your side: **Unload weapons** drops what is on board and earns 50 credits.
3. **Cargo** tells you what you carry.

The load is lost with the aircraft and with the server.

## What is forbidden {#reserved}

Some commands would be cheating in a persistent campaign: `-shell`, `-destroy`, `_teleport`, `-zonestart`, `-send`, `-light` and their like are reserved for administrators, and `-cas` is disabled.
The rest (smoke, signals, named points, beacons) keeps its usual level.
See [Reserved commands](../PERSISTENT_CAMPAIGN.en.md#reserved-commands).

## The website map {#site-map}

[veaf.org/campaign](https://www.veaf.org/campaign) shows the campaign: zones, front, convoys, players in flight, tankers and AWACS, missions, ejected pilots and ranking.
It also gives a ruler (distance, bearing and flight time), markpoints of your own, and the coordinates of the objects you click.
An airfield's bubble gives its weather like the ATIS: wind, QNH and QFE, runway in service, clouds.
The **Weather** panel gives the mission's.
It updates with the campaign's save, about once a minute.

Everything is in [The map on veaf.org](site-map.en.md).
To listen and talk on SRS from the website, see [Radio on the website](../../pilot/web-radio.en.md).
