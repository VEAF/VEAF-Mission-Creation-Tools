# 01 — Objectives in a persistent mission

Status: ✅ done — shipped, not checked in game; closed 2026-12-30 (David: production is the test), what to look for is in [untested-in-production](../../../docs/agents/untested-in-production.md)

Give a persistent mission objectives, evaluated in Lua at runtime (there is no `apply` in persistent mode). Today they are parsed and ignored.

- `campaign.yaml` schema: a persistent campaign declares objectives; `campaign validate` stops refusing "no objective" for what the mission now uses, and refuses an objective that cannot be measured.
- First types (measurable with what exists): **destroy a factory or a depot** (count of its buildings, `kind: factory|depot`), **capture a zone**, **intercept N convoys**, **intercept the bomber raid**, **destroy a zone's long-range battery**, **spare a zone** (failure if touched).
- To look into before committing: a precise bridge or building (DCS id only in game, `offer_scenery_lookup`), a ship in port, aircraft destroyed on the ground, a command post, a high-value target in a convoy, hold for N minutes, escort a friendly convoy, CSAR, sappers as an objective. Anything not measurable is left to a later lot and written in `known-limitations.yaml`.
- An objective met is announced (radio, map, task), written into the save, and **the mission is won when all its objectives are** (not when every zone is held).
- Briefing and documentation: the list of objectives with zooms (the mechanism already exists for the multi-mission mode).

Done when: a persistent mission with two objectives (one destruction, one capture) is won when both are met and not before, the state survives a reload, and the objectives appear in the briefing; tests cover each type, success and failure.

Implemented 2026-12-06: `veafCampaignObjectives.lua` (six kinds: `destroy` of a factory or depot, `capture`, `intercept_convoys`, `intercept_raids`, `destroy_battery`, `spare`), parser and validation in `campaign_manager.py`, briefing, radio situation report, save part, docs (`PERSISTENT_CAMPAIGN#objectives`). Left to a later lot, as the ticket allowed: a precise bridge or building, a ship in port, aircraft destroyed on the ground, command post, high-value target, hold for N minutes, escort, CSAR, sappers; the objective is not drawn on the F10 map.

Flight check: a mission of two objectives (a destroyed factory and a captured zone) flown on an Oronte-like sector: both announced, mission won only when both are met, a server restart in between keeps them. David's checkpoint "after 01".
