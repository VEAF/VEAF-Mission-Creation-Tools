# FIX-PLACEHOLDER-GROUP-SEEN-AS-ENEMY — the build's hidden placeholder group is an enemy for the scripts

Status: ✅ done

## Read (2026-12-07)

On the Campagne server, mission `Campagne_Oronte`, a lone Russian LUV Tigr — group `VEAF-placeholder-red`, unit `VEAF-placeholder-red-1`, near the bullseye — stopped a blue supply convoy: the convoy's enemy lookout saw it.

It is the build's placeholder: `mission_builder/coalition_placeholder.py` injects a real, hidden ground group on the bullseye of a side that has no unit in the `.miz`, so DCS keeps the country when the mission is saved. Hidden on the map, it is alive for the scripts: the convoy lookout (`veafGroundAI`), the zone wakers (`veafCampaign.wakerPoints` counts enemy ground combatants), and anything else that searches for enemies.

## Decision (David, 2026-12-07)

Option (a): the runtime destroys the placeholders when the mission starts, provided a country whose only group is gone still accepts `coalition.addGroup` — the persistent campaign creates every red unit that way.
Option (b), if that fails: exclude `VEAF-placeholder-*` from every enemy search.

## Measure (2026-12-08, DCS 2.9.32, single player on DAVID-BUREAU)

Mission: a copy of the Oronte campaign mission (`Campagne_Oronte_fatcowtest2.miz`, bridge included) with the branch's `veaf.destroyBuildPlaceholders()` grafted into `veaf-scripts.lua` at the same place as in `veaf.lua`, stamped `r60-20261208`. Read through the bridge (`POST /api/exec`).

- In the `.miz`, Russia (country 0) holds exactly one group: `VEAF-placeholder-red`. CJTF Red (81) holds 97.
- `dcs.log`, 08:03:39.634: `Destroyed the build placeholder group [VEAF-placeholder-red]`, when the scripts load.
- t = 15 s: `Group.getByName("VEAF-placeholder-red")` is nil; 48 red groups alive, **12 of them Russian** — all created by the campaign with `coalition.addGroup` after the placeholder was gone.
- `coalition.addGroup(country.id.RUSSIA, GROUND, one LUV Tigr)` through the bridge: `ok=true exists=true`; 3 s later the group has 1 unit, country 0.
- No `ERROR` line from the scripts in `dcs.log`.

A country whose only group is destroyed at runtime still accepts new groups: option (a) holds. DCS behaved as expected, so nothing goes to `known-limitations.yaml`.

## Scope

One ticket: [01 — destroy the placeholders when veaf.lua loads](tickets/01-destroy-placeholders-at-load.md).
