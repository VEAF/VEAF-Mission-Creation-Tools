# 04 — The mission's clouds in the weather panel, and a popup that does not blink

Status: ✅ done — VMCT#1473, bot#12, website#279 merged and deployed 2026-12-12; the panel's single source and the cloud base move to ticket 05
Type: feature + fix
Repositories: VMCT (this one), `VEAF/DCSServerBot` (campaign plugin), `VEAF/website-2026`

Origin: David, 2026-12-12, testing ticket 03 on the Campagne server: « y'a pas les nuages dans la fenêtre principale, juste sur la bulle d'aéroport ; de plus cette bulle clignote légèrement à chaque refresh ». He chose option a on the same day.

## 1. The mission's clouds in the « Météo » panel

The panel reads the clouds from the bot's server weather (`clouds_base`, `clouds_density`) and hides them when the density is 0.
With a DCS cloud preset, which the Campagne mission uses, the density is 0: the panel shows no clouds while the sky has some.
The airfield popup has them because it reads the mission's ATIS, which knows the preset (ticket 03).

1. **VMCT**: the `sitac` block gains a mission-level `weather.clouds` (`coverage`, `base_ft` above **sea level**), computed by the same ATIS code as ticket 03 (the preset table `_dcsPresetDensity` and the base rounding), never a second computation; `{coverage = 'CAVOK'}` when the ATIS would say CAVOK; absent with no clouds. Lua tests against the ATIS functions, preset and non-preset.
2. **Bot**: let the new key through in every view (the `PUBLIC_*` whitelists of `plugins/campaign/reader.py`), with a test. PR against `veaf-3.0.5`.
3. **Website**: the panel shows « Nuages : BKN 7500 ft (niveau de la mer) » from the sitac when it has it, and falls back to the bot's `clouds_base` / `clouds_density` otherwise. Frontend tests.

## 2. The zone popup blinks at every refresh

Since VEAF/website-2026#277 the open popup survives a redraw by being closed on the old marker and a new one opened on the new marker: Leaflet replays its opening animation every refresh (every 1 to 3 s in game-master real time).
Fix: keep the same popup across redraws, rebind it to the new marker of the same zone and only update its content; never close and reopen it. A frontend test proves no `popupclose` / `popupopen` fires on a redraw where the zone stays.

## Done when

Three PRs, linked; checked in game: the panel's clouds equal what `/atis` says of the coverage, and the open popup no longer blinks.
