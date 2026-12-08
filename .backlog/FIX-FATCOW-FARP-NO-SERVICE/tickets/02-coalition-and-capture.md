# 02 — CTLD: explicit coalition on the Fat Cow FARP, capture off, log what DCS says

Status: 🧑 waiting-human — merged in VEAF/CTLD#361 (2026-12-08); not in a CTLD release yet (v2.2.0 is older), so not vendored; the in-game check follows the vendoring
Type: fix, in the CTLD repository (`D:\dev\_VEAF\CTLD_Next`)
Files: `src/CTLD_fatCow.lua`, `src/core/CTLD_objectRegistry.lua` (`Invisible_FARP`), `CTLDSceneManager`

- Give the `Invisible_FARP` of the Fat Cow an explicit `coalition`, as the shop FARP has (`veafSpawnGround.lua`).
- Turn the automatic capture off (`autoCapture(false)`), so red soldiers near the FARP, ejected pilots included, cannot flip it.
- At deployment, log the base's coalition (`Airbase.getByName(...):getCoalition()`) and its `getDesc().box`, so the next test reads them in the log instead of on the map.
- Measured by ticket 01: with `autoCapture(false)` on the FARP, a red pilot at 600 m leaves it blue and the crew answers "copy"; without it, the FARP is contested and the crew is silent. The DCS behaviour is already in `known-limitations.yaml`.
- Test: the scene spawns the FARP with the side of the cow and capture off; the deployment logs the coalition.

Done when: a Fat Cow FARP with a red CSAR pilot 500 m away stays blue and serves a helicopter, checked in game.
