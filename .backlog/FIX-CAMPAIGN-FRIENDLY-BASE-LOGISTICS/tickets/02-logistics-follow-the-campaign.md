# 02 — The logistics of a campaign base follow the campaign

Status: ✅ done — shipped, not checked in game; closed 2026-12-30 (David: production is the test), what to look for is in [untested-in-production](../../../docs/agents/untested-in-production.md)
Type: fix (Lua, `veafTransportMission` airbase logistics, `veafCampaign.setAirbaseCoalition`)

`initializeAllLogisticInCTLD` (order 50) snapshots each airfield's class from the `.miz`; the campaign (order 240) sets the owner afterwards, and the tick reads that as a capture, A→B. A class-B field then needs two minutes of its side's ground units within 2 km of its logistic stand. A sleeping rear zone has none; an awake one may have none either (Abu al-Duhur: its garrison is 2 to 3 km away, see the PRD).

## What

- `veafTransportMission.followCampaignOwner(airbaseName, side, announce)`: the campaign tells the logistics module who owns a base. The field becomes class A with `side` as its home side, and the module stops reading `getCoalition()` for it: the campaign alone decides from then on.
  - Blue or red: its zone is registered (or moved) under that side and active, its troop zone and circle with it. No troops required.
  - Neutral: its zone goes dark.
  - A maker's own logistic zone already covering the stand is left in charge, as at initialisation.
  - Announced to both sides on a capture (lost / gained), silent at load.
- `veafCampaign.setAirbaseCoalition` calls it after `Airbase.setCoalition`, at load (silent), at a capture and when a zone turns neutral (announced).
- A field the module has no state for (logistics off, CTLD not ready) is left alone; the initialiser, if it runs later, reads the owner the campaign already set.
- Missions without `veafCampaign` do not change: nothing calls it.

## Done when

- luaunit, the evening of 2026-12-07: a base red in the `.miz`, blue in the campaign, no ground unit anywhere → its zone is open for blue at once, and the next tick keeps it open.
- Abu al-Duhur: a campaign base with its garrison out of the probe's reach stays open; a capture moves the zone to the captor, a neutral zone closes it.
- `veafCampaign.setAirbaseCoalition` calls it (the wiring, not the handler).
