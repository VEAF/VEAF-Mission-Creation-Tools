# 04 — One rule decides whether a zone can be supplied

Status: ⬜ ready
Type: feature

## Read

The PRD of the lot, decision 7.
Code: `veafCampaignLogistics.mustWait` and `enemyAtTheGates` (the network only), `veafCampaign.deliver` (helicopter, crate, troops: no check), `veafCampaignOps` helicopter landing and the capture kind, `zone.lastLossAt` (set in `onUnitLost` only).

## To do (tests first)

- One function, say `canBeSupplied(zone, side)`, that returns false and a reason when:
  1. the zone lost a unit **or a building** less than `network.under_fire_seconds` ago (a building loss must set `lastLossAt` too);
  2. an enemy convoy is within `network.threat_radius` of the zone's centre;
  3. an enemy **ground** unit is inside the zone's radius (troops or vehicles put there by players, convoy vehicles).
  Aircraft overhead never count.
- The four circuits use it: the network (`mustWait`), the helicopter's landing, crates, troops (`veafCampaign.deliver`). One log line per refusal reason, said once, as `mustWait` does.
- A helicopter refused at arrival waits and retries each beat; at its timeout it fails by the existing path.
- Read whether the AI's neutral-zone **capture** helicopter refuses a zone where an enemy stands. Fix it if it is a few lines; otherwise record it in `src/python/veaf-tools/veaf_libs/data/known-limitations.yaml` (`kind: tool`) and regenerate `docs/agents/dcs-runtime-traps.md`.
- Docs FR + EN, CHANGELOG.

## Done when

A helicopter, a crate or troops cannot reinforce a zone under fire or with an enemy on the ground, as the network cannot; with tests that call each of the four circuits.

## Flight check (with players, does not block)

Land a supply helicopter, or drop a crate, in a zone you are strafing: nothing returns until it is calm.
