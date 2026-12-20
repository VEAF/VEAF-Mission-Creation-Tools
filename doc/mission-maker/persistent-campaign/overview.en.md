# Persistent campaign: overview

> One mission that runs for weeks on a server.
> Zones change hands, the front moves on its own, the AI attacks and resupplies, and the save picks up where the server stopped.
> It is all built on the VEAF tools and scripts, without Moose.

This page says what it is and what it is for.
For the rest, pick by your role:

| You want to… | Go to |
|---|---|
| build a campaign | [Set up](setup.en.md) |
| understand what the campaign does while you fly | [How it works](how-it-works.en.md) |
| understand resupply | [Resupply and rebuilding](supply.en.md) |
| fly in a campaign | [Pilot guide](pilot-guide.en.md) |
| run a campaign server | [Administer](admin.en.md) |
| look up a setting or a detail | [Reference](../PERSISTENT_CAMPAIGN.en.md) |

## What it is for {#purpose}

A classic mission lasts an evening, then everything starts over.
A persistent campaign keeps everything from one evening to the next: who holds which zone, what is destroyed, the pilots' credits, each side's resources.

Pilots therefore have a goal beyond today's flight: take zones, destroy the factories that keep the enemy alive, hold what they took.
The mission maker describes the theatre once (zones, links, factories) and lets the campaign play.

## What the campaign does by itself {#what-it-does}

- **It keeps the front alive.** The enemy counter-attacks by convoy, takes neutral zones by helicopter, flies a CAP, strikes with CAS and SEAD, and launches bomber raids.
- **It makes the AI pay.** What the enemy commits on the ground is paid from a stock its factories fill, what it flies from a stock its airbases fill. Destroying a factory or cutting a road weakens its troops; taking its bases empties its sky.
- **It restores zones at a readable pace.** Convoys, delays and rebuilding are described in [Resupply and rebuilding](supply.en.md).
- **It keeps the server light.** A zone far from the players and the front sleeps: its garrison is only a line in the save.
- **It saves itself.** A restart picks up exactly where things were.
- **It shows itself.** The [website map](admin.en.md#site-map) displays the situation live.

## The loop {#loop}

```mermaid
flowchart LR
    P["The pilots\nattack, destroy, capture"] --> C["Credits\nand tasks"]
    P --> E["The enemy loses\nzones, factories, bases, roads"]
    E --> R["Its resources\ndrop"]
    R --> A["Less CAP, fewer strikes\nand reinforcements"]
    A --> P
    C --> S["Shop:\nintel, drone, CAP,\nzone upgrades, resupply"]
    S --> P
    E -.->|"it counter-attacks\nand resupplies"| Z["Zones\nchange hands"]
    Z --> P
```

Every pilot victory earns credits, which they spend in the shop.
Every factory destroyed lowers what the enemy can commit on the ground, every airbase lost what it can fly.
A weaker enemy leaves more room for the pilots.
The enemy does not stay passive: it counter-attacks and resupplies its zones.

## A zone never changes hands in one step {#zone-cycle}

When a zone's garrison is destroyed, the zone becomes **neutral**.
You take it by holding the ground with no enemy in the zone: 2 minutes with CTLD troops or a convoy, 10 minutes with landed helicopters alone (which then leave only a small garrison).
All helicopters count, not only transport ones.
In flight, they do not count.

![A red zone turns neutral when its garrison is destroyed, then blue when blue troops hold the ground for 2 minutes](../../assets/img/mission-maker/campaign-zone-cycle.en.svg)

Slots follow the bases: a captured airfield passes to the captor's side, with its slots.

## How it differs from the other modes {#differences}

| | Persistent campaign | [Multi-mission campaign](../CAMPAIGN.en.md) | [Foothold](../FOOTHOLD.en.md) |
|---|---|---|---|
| Duration | one mission, for weeks | a series of missions, each flown once | one mission, for weeks |
| State moves… | during the flight | between two missions (`campaign apply`) | during the flight |
| Description file | `campaign.yaml` (`mode: persistent`) | `campaign.yaml` | Foothold script |
| Technical base | VEAF scripts | VEAF scripts | Moose |
| Briefing | theatre dossier and kneeboard | campaign and mission briefing | Foothold's own |

The persistent campaign and the multi-mission campaign share the same `campaign.yaml` (same zones, same garrisons): only `mode: persistent` tells them apart.
The persistent campaign takes its gameplay from Foothold (zones, shop, credits) but does not rely on Moose.

## What has been proven, and what remains to check {#status}

The "Bouclier de l'Oronte" campaign (northern Syria) has run permanently since November 2026 on the "VEAF (www.veaf.org) [fr] - Campagne" server.
Several evenings of flying corrected the first draft: the AI's economy, convoys, air defence, resupply.
The list of what is only written and tested outside DCS is in [Still to check in game](../PERSISTENT_CAMPAIGN.en.md#to-verify).
