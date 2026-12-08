# 01 — The logistic zone of a held objective without a runway

Status: 🔄 in progress
Type: feature (Lua, `veafTransportMission`, `veafCampaign`)

## What

- `veafTransportMission.followCampaignObjective(name, point, radius, side, atLoad, displayName)`: the campaign tells the logistics module who holds an objective without a runway.
  - Blue or red at load: the zone `OBJ_<name>` opens for that side at once (registered, troop zone, green circle).
  - Blue or red on a capture: the zone waits until that side's ground units hold the objective, unopposed, for two continuous minutes, probed over the objective's radius; then it opens and the side is told.
  - Neutral, or the other side: an open zone closes and its former side is told; the clock starts again for the new owner.
  - The same owner again calls nothing.
- The hold clock is factored out of `updateClassBLogistics`, which keeps its behaviour.
- `probeGroundPresence` takes an optional radius.
- The 30 s tick evaluates the objectives waiting for their hold; `initializeAllLogisticInCTLD` serves the objectives already open (CTLD later than the campaign) and redraws their circles on a re-initialisation.
- `veafCampaign` calls it, next to `setAirbaseCoalition`, at load, at a capture and when a zone turns neutral, for a placed zone whose airbase is not an airdrome.

## Done when

- luaunit: an objective held at load is open at once with no troops; the next ticks keep it open with nobody there.
- luaunit: after a capture, two minutes of the owner's ground units open it; an enemy alongside, or the enemy alone, does not; the garrison at 2.5 km of a 3 km objective counts.
- luaunit: neutral or captured by the other side closes it and tells the former side; the same owner twice calls nothing.
- luaunit: an objective followed before CTLD is ready is served by the initialiser; a maker's zone covering the centre stays in charge; logistics off opens nothing.
- luaunit: the campaign calls it for an objective without a runway and for a FARP, never for an airdrome (the wiring, not the handler).
- Docs FR + EN of the campaign logistics, CHANGELOG.
