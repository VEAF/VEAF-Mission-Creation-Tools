# 02 — Quiet period first, then the delay; under-fire hold 300 s; a damaged factory's slope

Status: ⬜ ready
Type: feature

## Read

The PRD of the lot, decisions 1 to 3.
Code: `veafCampaignLogistics.supplyDelays`, `shortestDelays` (sources start at delay 0), `workingFactories`, `dispatchDeliveries` (`delivery.at = now + delay`), `mustWait` (`zone.lastLossAt`), `arriveDeliveries`; defaults `network.under_fire_seconds = 600` in `veafCampaign.lua`.

## To do (tests first)

- `network.under_fire_seconds`: 600 → **300**, in every place the default lives (`veafCampaign.lua`, `dynamic_settings.py`, shipped `campaign.yaml` and its comments, docs FR + EN).
- **Model B**: the delay of a delivery starts when the zone has been quiet for `under_fire_seconds`, not at the order. Today the two overlap (the later wins), so a delay below 10 min never shows on a zone just attacked. After the change they add up.
- **Slope**: a factory's start delay grows by a slope per destroyed building, `slope × (total − standing)`, new setting (suggested name `network.damaged_factory_seconds`, default **300**). It is added to the start of every route from that factory (itself and its neighbours) in `shortestDelays`. A road convoy leaves its factory after that delay.
- **Floor**: for a zone that supplies itself the floor is the staging time of ticket 01 (`network.staging_seconds`, 120): do not add a second constant.
- A factory with 0 buildings is not a source (unchanged).
- Expected, after the last loss, for a factory that supplies itself: 7 min (3 of 3), 12 min (2 of 3), 17 min (1 of 3). Write a test with these three numbers.
- The network text of the F10 menu (`networkText`) shows the new delays.
- Defaults lockstep as in ticket 01; docs FR + EN; CHANGELOG.

## Done when

The three numbers above come out of a test; the hold is 300 s everywhere it is written; the docs say model B.

## Flight check (with players, does not block)

Bomb a factory zone's garrison; the units come back no sooner than 7 minutes after the last loss with the factory whole, later with a building destroyed.
