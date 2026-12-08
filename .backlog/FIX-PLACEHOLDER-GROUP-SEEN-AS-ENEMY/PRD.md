# FIX-PLACEHOLDER-GROUP-SEEN-AS-ENEMY — the build's hidden placeholder group is an enemy for the scripts

Status: 🔄 in-progress

## Read (2026-12-07)

On the Campagne server, mission `Campagne_Oronte`, a lone Russian LUV Tigr — group `VEAF-placeholder-red`, unit `VEAF-placeholder-red-1`, near the bullseye — stopped a blue supply convoy: the convoy's enemy lookout saw it.

It is the build's placeholder: `mission_builder/coalition_placeholder.py` injects a real, hidden ground group on the bullseye of a side that has no unit in the `.miz`, so DCS keeps the country when the mission is saved. Hidden on the map, it is alive for the scripts: the convoy lookout (`veafGroundAI`), the zone wakers (`veafCampaign.wakerPoints` counts enemy ground combatants), and anything else that searches for enemies.

## Decision (David, 2026-12-07)

Option (a): the runtime destroys the placeholders when the mission starts, provided a country whose only group is gone still accepts `coalition.addGroup` — the persistent campaign creates every red unit that way.
Option (b), if that fails: exclude `VEAF-placeholder-*` from every enemy search.

## Measure

`coalition.addGroup` for a country whose only group was destroyed: **not measured yet** — DCS was not running on the workstation on 2026-12-08. The procedure is item R60 of `DCS-SESSION-TODO.md`. The lot does not close before it is run; a negative result switches it to option (b).

## Scope

One ticket: [01 — destroy the placeholders when veaf.lua loads](tickets/01-destroy-placeholders-at-load.md).
