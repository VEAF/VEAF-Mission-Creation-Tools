# 02 — CTLD: explicit coalition on the Fat Cow FARP, capture off, log what DCS says

Status: ⬜ ready (reopened 2026-12-07; do not start before ticket 01 names the cause)
Type: fix, in the CTLD repository (`D:\dev\_VEAF\CTLD_Next`)
Files: `src/CTLD_fatCow.lua`, `src/core/CTLD_objectRegistry.lua` (`Invisible_FARP`), `CTLDSceneManager`

- Give the `Invisible_FARP` of the Fat Cow an explicit `coalition`, as the shop FARP has (`veafSpawnGround.lua`).
- Turn the automatic capture off (`autoCapture(false)`), so red soldiers near the FARP, ejected pilots included, cannot flip it.
- At deployment, log the base's coalition (`Airbase.getByName(...):getCoalition()`) and its `getDesc().box`, so the next test reads them in the log instead of on the map.
- If ticket 01 shows that red units within a few kilometres stop the service whatever the coalition, write it in `known-limitations.yaml` (`kind: dcs`, measured, dated) instead of coding around it.
- Test: the scene spawns the FARP with the side of the cow and capture off; the deployment logs the coalition.

Done when: a Fat Cow FARP set down away from the enemy serves a helicopter, checked in game.
