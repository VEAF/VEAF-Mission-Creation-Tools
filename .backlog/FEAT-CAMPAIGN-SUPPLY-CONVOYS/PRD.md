# FEAT-CAMPAIGN-SUPPLY-CONVOYS — a repair is a convoy that drives, not a timer that spawns

Status: ⬜ ready

Flight check: on the Campagne server, a damaged red zone is repaired by a convoy that leaves its source zone and that players can stop; the units come back in several waves, never on a wreck; a cluster with no factory stays damaged.

Origin: Rex's remarks of 2026-11-28/29 on the Campagne server (items 1, 2, 3, 4, 6 and 8 of his list), read against the code of `develop` and the server's `dcs.log` (2026-11-26 to 2026-11-29).

## Read (2026-11-30)

A supply is a delivery: `veafCampaignLogistics.dispatchDeliveries` pays the whole missing garrison, waits the route's delay (`network.hop_seconds` 600 s, half with a depot), then `VeafCampaignZone:reinforce` revives the dead units in place.
Nothing drives, nothing can be stopped, and the whole group comes back at once.

What the log of 2026-11-29 shows:

- Aleppo `medium-range SAM`: `4 of 4 dead unit(s) back, 128 point(s)` (27/11, 21:56): a SAM group is respawned whole, as designed (a launcher in another DCS group than its radar never fires).
- Aleppo garrison on 29/11: `7 of 17 dead unit(s) back, 24 point(s)` at 17:27, then `10 of 10 dead unit(s) back, 182 point(s)` at 17:37: 17 units in 10 minutes. This is Rex's "5 infantry to 5 armour and 4 SAM in 5 minutes".
- The cluster Aleppo, Kuweires, Al-Safira is not cut off: its deliveries come `from [Al-Safira]`, the red factory inside it (`Al-Safira from Al-Safira … there in 0 s`). Rex's item 6 is the network doing what it was built for; what is missing is a visible lever (the factory) and a reason to attack it.
- `reinforce` puts units back "in their places": a wreck stays there (item 8).
- Red's stock cannot pay a full Aleppo (`282 points, 150 in stock`), logged every 10 s for an hour.

## Decided (reco, David's go 2026-11-30)

| Ticket | What |
|---|---|
| [01](tickets/01-no-respawn-on-wrecks.md) | A unit brought back does not appear on its wreck |
| [02](tickets/02-factory-is-the-lever.md) | The factory that feeds a cluster is shown, and says what it feeds |
| [03](tickets/03-supply-convoys.md) | A delivery is a convoy that drives from its source zone, in waves |

Order: 01 (independent, quick), 02, then 03 (the large one).
One branch and one pull request into `develop`.
