# FIX-CAMPAIGN-SLOPE-AWARE-SITES — a SAM or artillery site is not placed on a slope that stops it deploying

Status: ⬜ ready

Rex, 2026-12-07, in the Oronte campaign: the IRIS-T SLM site on waypoint 9 sits on a slope and does not deploy. David's request: take the slope into account whenever a SAM site or an artillery site is placed.

## Read (2026-12-07)

- No code in `src/scripts/veaf/veafCampaign*.lua` looks at the slope when it places a site. The only hit for `slope` is the convoy departure (`veafCampaignLogistics.lua:464`), which is about time, not terrain.
- `docs/agents/` says nothing about slopes.
- The IRIS-T SLM group (`iristslm`, `veafCampaignEconomy.lua:59`) is a radar, a command post, four launchers and lorries.
- Not measured: where the code picks the position of a site, how steep a slope each type tolerates in DCS, and whether the slope is the only cause for the IRIS-T on waypoint 9 (an obstacle or uneven ground under a launcher could do the same).

## Scope

Two tickets: [01 — find the placement code and measure the slope in game](tickets/01-placement-code-and-measure.md), then [02 — measure the slope and move the site to flat ground](tickets/02-flat-ground-search.md).
