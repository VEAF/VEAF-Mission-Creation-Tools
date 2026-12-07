# 01 — The in-game test: which cause stops the Fat Cow FARP from serving

Status: ✅ done (2026-12-07, measured on the campaign mission through the bridge: red ejected pilots near the FARP make it contested and the crew stops answering; see the PRD)
Type: check (David's DCS, a flight)

Two tests, one thing each, in this order.

1. **Far from the enemy.** Land a Fat Cow more than 10 km from any red unit, away from Al-Safira, then set a helicopter on it, rotors off. It refuels: red units near the FARP are the cause. It does not: they are not.
2. **The base's colour.** On the F10 map, the icon of the Fat Cow's FARP. Red: captured by red soldiers. Grey: no coalition set. Blue: neither, look at the service zone and the missing trucks.

Done when: the cause is named, and a fix ticket is written in the CTLD repository (`CTLDFatCowManager`, `Invisible_FARP` in `src/core/CTLD_objectRegistry.lua`), or the limit is written in `known-limitations.yaml`.
