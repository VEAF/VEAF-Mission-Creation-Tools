# Resupply and rebuilding

> In a [persistent campaign](../PERSISTENT_CAMPAIGN.en.md), a damaged zone is not repaired in one go.
> What comes back to the battlefield arrives in view of the players, at a pace they can read, and they can stop it.
> This page explains what happens, in order, and the settings that drive it.
> The detail of each key is in [The supply network](../PERSISTENT_CAMPAIGN.en.md#network) and [Factories and depots](../PERSISTENT_CAMPAIGN.en.md#zone-kinds).

## Three ways to bring a zone back {#three-ways}

| Who resupplies | What happens | Players can |
|---|---|---|
| **A factory or a depot** that feeds the zone | A convoy leaves the factory or depot, drives to the zone, and gives the units back only if it arrives. | Destroy the convoy on the road: it gives nothing back, its points are lost. |
| **The zone itself** (a factory or depot that supplies itself on the spot) | A static convoy of trucks appears next to the buildings. After 2 minutes it disappears, and the zone gets units back in proportion to the trucks that remain. | Destroy the trucks during those 2 minutes: all destroyed, the delivery is lost. |
| **The players** | A supply helicopter, CTLD crates or troops, or the "Resupply helicopter" purchase in the shop. | Deliver by themselves, without waiting for the network. |

The first two are the AI's, for both sides.
The third follows the same rule, described below.

The side that resupplies pays for the returned units from its ground [resources](../PERSISTENT_CAMPAIGN.en.md#resources) stock, at their spawn price.
What the stock cannot pay for stays dead.

## One rule: "can this zone be supplied?" {#can-be-supplied}

The network, the supply helicopter, the crates and the troops all go through the same test, `canBeSupplied`.
A zone **receives nothing** in three cases:

1. It lost a unit **or a building** less than `network.under_fire_seconds` ago (5 minutes).
2. An enemy assault convoy is within `network.threat_radius` (5 km) of its centre.
3. An enemy vehicle or troops stand on the ground in the zone.

An aircraft above the zone never counts.
Neither does a landed helicopter, nor a crate left there.
An enemy supply convoy does not count: it is unarmed.

```mermaid
flowchart TD
    A["A delivery is ready\n(convoy, helicopter, crate, troops)"] --> B{"Friendly zone?"}
    B -- no --> X["Nothing comes back\n(convoy: turns around)"]
    B -- yes --> C{"A loss less than\n5 min ago?"}
    C -- yes --> W["The delivery waits"]
    C -- no --> D{"Enemy assault convoy\nwithin 5 km?"}
    D -- yes --> W
    D -- no --> E{"Enemy vehicle or troops\nin the zone?"}
    E -- yes --> W
    E -- no --> F["The zone is reinforced"]
    W -->|"the zone calms down"| C
```

What "waits" means depends on who delivers:

- **A road convoy** waits at the zone's gate, and turns around if the zone is lost in the meantime.
- **A static convoy** stays in place, still a target, and its units come back only at the next calm.
- **A helicopter** lands, waits on the ground and retries on every beat until its delay runs out.
- **Crates or troops** stay in place, not consumed.

The AI's capture helicopter no longer aims at a neutral zone where an enemy stands.

## The delays {#delays}

A delivery's delay **starts when the zone is calm**.
It adds to the 5 minutes of calm: the two no longer overlap.

Two things lengthen the delay:

- **A damaged factory starts late.** Each destroyed building adds `network.damaged_factory_seconds` (5 minutes) to the departure of **all** that factory's deliveries, for itself and for neighbouring zones.
- **A zone that supplies itself** adds `network.staging_seconds` (2 minutes), the time for the static convoy to be in view.

For a factory that supplies itself, the delivery arrives, after its **last loss**:

| Factory buildings standing | Calm | Damaged factory | Convoy in view | Total |
|---|---|---|---|---|
| 3 of 3 | 5 min | 0 | 2 min | **7 min** |
| 2 of 3 | 5 min | + 5 min | 2 min | **12 min** |
| 1 of 3 | 5 min | + 10 min | 2 min | **17 min** |

The 5-minute slope per building is a first value, to be tuned on the server.

![Three timelines: 7, 12 or 17 minutes depending on how many factory buildings stand](../../assets/img/mission-maker/campaign-supply-delays.en.svg)

For a zone fed by another one, the delay is the sum of the hops along the links: `network.hop_seconds` (10 minutes) per hop, half of it for a hop that touches a depot.
The convoy's departure follows the damaged-factory rule above.

## A destroyed factory building stays destroyed for 30 minutes {#factory-buildings}

Each building of a [factory](../PERSISTENT_CAMPAIGN.en.md#zone-kinds) has its own countdown.
It runs on the campaign's clock and is saved with the zone.

- **Before `factory.rebuild_seconds` (30 minutes)**, nothing brings it back: no helicopter, no crates, no troops.
  A helicopter that lands before the delay is over resupplies the garrison, nothing else.
  No helicopter is sent for a building still inside its delay.
- **Once the delay is over**, the factory becomes a target of the supply helicopter, **even if its garrison is intact**.
  The AI sends one, the player can buy one, and the "resupply" [task](pilot-guide.en.md#tasks) is offered: all three use the same test.
- **One building per delivery.**
  If more remain, each waits for its own countdown, and asks for another flight.
- **A capture resets all the countdowns.**

```mermaid
flowchart LR
    A["Building\ndestroyed"] --> B["30 minutes\n(the building's own countdown)"]
    B --> C["Helicopter sent,\neven if the garrison is intact"]
    C --> D["One building\nrebuilt"]
    D -->|"other buildings destroyed"| B
```

For players: destroying a factory building deprives the enemy of that production for at least half an hour, whatever it does.
Intercepting the helicopter that comes to rebuild it delays it further.

**The other side is told of the rebuilding.**
When the helicopter arrives, it reads an "Intelligence" announcement: "Al-Safira: a factory building has been rebuilt (2 of 3 standing)."
It had already read the helicopter's departure.
A garrison mended on its own does not trigger this announcement.

A **depot** follows another rule: its buildings come back all together, after `network.depot_rebuild_seconds` (45 minutes), for the side that holds the zone.
No delivery rebuilds a depot building.

## Units come back where they died {#where-units-return}

A unit put back appears at the place where it **really died**, taken from the death event.
A vehicle that had moved comes back where it fell, not at the spot the save gave it.

The wreck is cleared first, with `world.removeJunk`, in a 15 m sphere around that point.
The destroyed buildings of a factory and the players' wrecks stay.
The log (`dcs.log`) says how many wrecks were cleared.
If nothing was cleared, the unit appears next to its wreck, at least 12 m from the original point.
A living unit does not move.

## Convoys in waves {#convoy-waves}

- **A convoy carries 6 vehicles at most** (`network.convoy_units`), the cheapest of the dead of the first group hit.
- **A convoy drives at 70 km/h** (`supply_speed`), faster than an assault convoy (55 km/h).
- **An air defence group leaves whole**, in a single convoy: a launcher is never separated from its radar.
- **Infantry travels by truck**, one truck for four.
- **A bigger need makes several convoys, one after the other.**
  A garrison therefore comes back in waves, not all at once.
- **A convoy hit on the road** gives back the share of its vehicles that remain.
  A destroyed convoy gives back nothing.
- **The red convoy is announced to the blue side** as an enemy column, with its line on the map: it is a target.
- **A zone that no factory or depot reaches** is no longer repaired by the network: no convoy leaves for it.
  The AI's supply helicopter can still mend it.
  Its flight is paid from the side's [air stock](../PERSISTENT_CAMPAIGN.en.md#air-stock), which its airbases fill, as long as that stock covers its price and the reserve.
  The units it brings back are paid from the ground stock, which, with no factory, only grows by the background production (60 points an hour by default).
  Destroying the factory is therefore not enough to leave the zone damaged: the helicopter must also be shot down, the bases that pay for it taken, or the ground stock emptied.

Setting `network.convoy_units` to `0` keeps the old delivery, for the zones served by road: a timer, then the units come back on the spot.

## Settings {#settings}

They go in the `dynamic:` block of `campaign.yaml`, all optional:

```yaml
dynamic:
  factory:
    rebuild_seconds: 1800     # a destroyed factory building stays destroyed at least this long
  network:
    under_fire_seconds: 300   # calm required after the last loss
    damaged_factory_seconds: 300  # delay per destroyed factory building
    staging_seconds: 120      # the static convoy stays in view this long
    threat_radius: 5000       # metres: an enemy assault convoy closer than this blocks resupply
    convoy_units: 6           # vehicles per convoy; 0 = timer delivery
    hop_seconds: 600          # one hop of the network
    max_deliveries: 3         # deliveries of one side on the way at once
    depot_rebuild_seconds: 2700
```

| Key | Default | What it sets |
|---|---|---|
| `factory.rebuild_seconds` | 1800 | minimum time a factory building stays destroyed |
| `network.under_fire_seconds` | 300 | calm required after the last loss, of a unit or a building |
| `network.damaged_factory_seconds` | 300 | delay added, per destroyed building, to the departure of a factory's deliveries |
| `network.staging_seconds` | 120 | duration of the static convoy of a zone that supplies itself |
| `network.threat_radius` | 5000 | metres: distance of an enemy assault convoy that blocks resupply |
| `network.convoy_units` | 6 | vehicles per convoy; `0` keeps the timer delivery |
| `network.hop_seconds` | 600 | duration of one network hop; half if the hop touches a depot |
| `network.depot_rebuild_seconds` | 2700 | delay before a depot's buildings all come back together |

The full list is in [All the settings](../PERSISTENT_CAMPAIGN.en.md#settings).

## An example {#example}

1. The players destroy two buildings out of three of a red factory.
   The zone is "under fire" for 5 minutes.
2. The damaged factory delays by 10 minutes the departure of every convoy it sends to other zones.
   The zones it feeds are repaired later.
3. The factory supplies itself.
   With a single building standing, trucks appear next to its buildings 15 minutes after the last loss, announced to the blue side.
   The players have two minutes to destroy them; otherwise the zone is resupplied at minute 17.
4. The destroyed buildings do not come back before 30 minutes.
   After that, a supply helicopter is sent, even if the garrison is intact.
   It rebuilds **one** building per flight.

## Measured, and to check in game {#to-verify}

The values above are read from the code and covered by the tests outside DCS.
Two points are not yet measured in game:

- **The static convoy's trucks**: do they show up hot, like a real target, in a targeting pod?
  This is a known limit, not measured.
- **Clearing wrecks on the ground** with `world.removeJunk`: the call is made and logged, but nobody has checked that it clears a ground wreck on the server.

The general list is in [Still to check in game](../PERSISTENT_CAMPAIGN.en.md#to-verify).
