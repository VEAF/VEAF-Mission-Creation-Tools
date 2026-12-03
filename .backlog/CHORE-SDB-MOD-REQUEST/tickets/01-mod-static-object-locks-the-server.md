# 01 — Record the measured DCS rule: one mod unit locks every client out

Status: ✅ done
Type: docs
Files: `src/python/veaf-tools/veaf_libs/data/known-limitations.yaml`, `docs/agents/dcs-runtime-traps.md`

A mission maker who places **one** unit, vehicle, ship or static object coming from a mod makes that mod mandatory for every player who wants to join — silently, at save time, with nothing in the editor saying so. That is CLAUDE.md §9 item 8 material: a DCS behaviour that raises no error and is wrong anyway.

**Done 2026-12-03**: entry `one-mod-unit-closes-the-server-to-every-client` (`kind: dcs`, `area: players`), page regenerated with `poetry run python -m veaf_libs.known_limitations`, `docs-check` clean. The pilot is named nowhere — the page is public on GitHub and the entry ships in the executable.

What the entry must carry — the measurement, not the conclusion. Read in the installed DCS **2.9.32.30490**:

- `MissionEditor/modules/me_mission.lua:3953` — `setRequiredModules(um, a_type)` looks up `me_db.unit_by_type[a_type]._origin`, returns early when that plugin `is_core` (or when a core alternative exists via `_replace_origin_`), and otherwise writes `um.requiredModules[origin] = origin`.
- The three call sites: `:4134` aircraft, `:4315` vehicles and ships (plus their `wagons`), `:4486` static objects. So a static object counts exactly like an aircraft.
- `MissionEditor/modules/mul_server_list.lua:1474` — `getRequiredModules(a_server)` keeps every announced id missing from the client's `base.enableModules`; `:1604-1609` sets `v.enableStart = false` as soon as that list is non-empty. The server is listed and cannot be joined.

Say in the entry what the workaround is and what it does **not** cover: `mission_builder/third_party_mods.py` strips listed mod ids from `requiredModules` at build (lot FEAT-THIRD-PARTY-MODS, #571), which is why a pilot without the Hercules still loads a mission that has one — the slot is merely unavailable. Whether the same trick is safe for a **static object**, which stays planted on the map rather than offered as a slot, is **not measured**: it needs two DCS clients, one with the mod and one without. Write that as an open question, not as a caveat-shaped guess.

Worked example worth keeping, because it is what raised the question: the `ModernF15E-SDB` package declares its weapon through `declare_plugin("ModernF15E SDB", …)` and registers a static object `ModernF15E_SDB` with `add_surface_unit`. Its own documentation says SDBs work in multiplayer only in a mission that carries that object, and that the mission then requires the mod of server and players alike — which is the rule above, seen from the mod's side.
