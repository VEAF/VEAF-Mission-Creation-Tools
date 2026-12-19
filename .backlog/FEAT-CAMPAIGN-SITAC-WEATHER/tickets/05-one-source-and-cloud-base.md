# 05 — One weather source, and a cloud base inside the preset's range

Status: ✅ done — VMCT #1474, VEAF/DCSServerBot#13, VEAF/website-2026#280, deployed and checked by David 2026-12-12
Type: fix + design
Repositories: VMCT (this one), `VEAF/DCSServerBot` (campaign plugin), `VEAF/website-2026`

Origin: David, 2026-12-12, after ticket 04 went live: the panel said « FEW 0 ft (niveau de la mer) » and Taftanaz's popup « Nuages : FEW -1000 ft ».
He then asked why the panel had two sources (« si c'est pas le cas c'est pas un bon design ») and decided: one source, the mission's ATIS; the panel keeps a mission-wide line with the cloud base written in MSL.

## The cloud base bug, measured

- The Campagne mission has `clouds = { preset = "Preset1", base = 0 }` (read in `Campagne_Oronte.miz` on 2026-12-12).
- DCS's `Config\Effects\clouds.lua` on the server (DCS World OpenBeta Server, read 2026-12-12) gives each preset a base range, `presetAltMin` / `presetAltMax` in metres; the Mission Editor keeps the base inside it. `Preset1`: 840 to 4200.
- The VMCT ATIS takes `env.mission.weather.clouds.base` as it is (`veafWeather.lua`, the preset branch of the weather data), so 0 m above the sea, minus the airfield's elevation: about -1000 ft above Taftanaz.

The ranges, metres, as read on 2026-12-12:

| Preset | Min | Max | | Preset | Min | Max |
|---|---|---|---|---|---|---|
| Preset1 | 840 | 4200 | | Preset18 | 0 | 3780 |
| Preset2 | 1260 | 2520 | | Preset19 | 0 | 2940 |
| Preset3 | 840 | 2520 | | Preset20 | 0 | 3780 |
| Preset4 | 1260 | 2520 | | Preset21 | 1260 | 4200 |
| Preset5 | 1260 | 4620 | | Preset22 | 420 | 4200 |
| Preset6 | 1260 | 4200 | | Preset23 | 840 | 3360 |
| Preset7 | 1680 | 5040 | | Preset24 | 420 | 2520 |
| Preset8 | 3780 | 5460 | | Preset25 | 420 | 3360 |
| Preset9 | 1680 | 3780 | | Preset26 | 420 | 2940 |
| Preset10 | 1260 | 4200 | | Preset27 | 420 | 2520 |
| Preset11 | 2520 | 5460 | | RainyPreset1 | 420 | 2940 |
| Preset12 | 1680 | 3360 | | RainyPreset2 | 840 | 2520 |
| Preset13 | 1680 | 3360 | | RainyPreset3 | 840 | 2520 |
| Preset14 | 1680 | 3360 | | RainyPreset4 | 1260 | 4200 |
| Preset15 | 840 | 5040 | | RainyPreset5 | 1260 | 2520 |
| Preset16 | 1260 | 4200 | | RainyPreset6 | 1260 | 2940 |
| Preset17 | 0 | 2520 | | | | |

Not verified: that DCS itself clamps an out-of-range base to the range at runtime. It is the likeliest behaviour (the Mission Editor never saves one); the in-game check below settles it.

## What

1. **VMCT, the ATIS**: with a preset, the base is clamped to the preset's range (the table above, next to `_dcsPresetDensity`, with its source and date in a comment). Without a preset, unchanged. This changes the ATIS text, on purpose: say so in the CHANGELOG. Lua tests: Preset1 with base 0 gives 840 m; a base inside the range is kept; above the max gives the max; an unknown preset keeps the base.
2. **VMCT, the campaign tool**: find where the campaign's mission gets `base = 0` with a preset, and never write a base outside the preset's range. Python tests. Also add a `known-limitations.yaml` entry (`kind: dcs`, dated) for the base range, and regenerate `docs/agents/dcs-runtime-traps.md`.
3. **VMCT, one source**: the `sitac` block's mission-level `weather` carries what the panel shows, computed by the ATIS code at a sea-level point like the ticket 04 clouds: wind (true and magnetic direction, knots, m/s, calm), QNH (hPa and inHg), temperature at sea level, visibility, clouds (`coverage`, `base_ft` above sea level). Same rounding as the ATIS.
4. **Bot**: let the new mission-level keys through in every view, with a test.
5. **Website**: the « Météo » panel reads only the `sitac` mission weather; the fallback on the bot's server weather goes (the panel shows nothing without it). Clouds written « FEW 3000 ft MSL »; in the airfield popup, « Nuages : FEW 1500 ft AGL », so both say their reference. Frontend tests.

## Done when

Three PRs, linked, merged, the bot restarted, the site deployed and the Campagne mission rebuilt (from `veaf-tools` built on `develop`, `mission build`, then `Publish-Foothold.ps1 -Only Campagne -Restart`).
Checked in game by David: `/atis` at Taftanaz gives the same clouds as its popup; flying near Taftanaz at about 840 m (2750 ft) MSL, the cloud bottoms are there, not on the ground.
