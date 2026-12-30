# 02 — Escort a humanitarian convoy

Status: ✅ done — shipped, not checked in game; closed 2026-12-30 (David: production is the test), what to look for is in [untested-in-production](../../../docs/agents/untested-in-production.md)

- A blue convoy leaves a place for another on a schedule, outside the supply network (reuse the campaign convoys: route, speed, announce, axis on the map).
- Country « United Nations Peacekeepers » (id 82): check that DCS accepts it for a campaign convoy, in DCS; if not, a blue country with white vehicles.
- `convoy_timeout` must not withdraw it while it is on its way.
- Red attacks it through ticket 01.
- Objective `escort_convoy`: success on arrival with at least N vehicles out of M; failure if destroyed or late.

Done when: the convoy runs, is attacked, and the objective reports success or failure; tests cover both outcomes.

## Delivered

The convoy is tracked by `veafCampaignDirected`, outside `veafCampaign.convoys`: `convoy_timeout`, the fall-back retirement and the refund of a restart never see it.
It spawns through `veafSpawn.spawnConvoy` like a supply convoy (supply speed, axis on the map, departure announced), under the country it names or `UN_PEACEKEEPERS`, when the mission puts that country in the players' coalition; otherwise under the coalition's first country, with a warning in `dcs.log`.
It arrives once one of its vehicles is in its destination zone; a restart puts a convoy on the road back where it stood with what was left of it.

## Local check in DCS (🧑, before the release)

DCS was not running when the lot was written (2026-12-20), so nothing below was measured.
With the dcs-bridge up and a campaign mission declaring a humanitarian convoy:

1. Without `UN Peacekeepers` in the blue coalition of the mission: the convoy leaves under the blue coalition's first country, and `dcs.log` carries `is not in the players' coalition`.
2. With `UN Peacekeepers` added to the blue coalition in the Mission Editor: `coalition.getCountryCoalition(82)` answers 2, and the convoy's group answers `getCoalition() == 2` and its units `getCountry() == 82`.
3. A static of a declared group (`groups:` with `static: true`, for example parked aircraft) destroyed by a game master's explosion: `dcs.log` carries `declared group [<name>]: unit <name> #<n> destroyed`.
