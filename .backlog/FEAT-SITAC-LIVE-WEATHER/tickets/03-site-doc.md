# 03 — The site and the documentation

Status: ✅ done — shipped, not checked in game; closed 2026-12-30 (David: production is the test), what to look for is in [untested-in-production](../../../docs/agents/untested-in-production.md)
Type: feature

`VEAF/website-2026`:

- the backend lets `weather` and `airfields_weather` through in the live answer;
- `mergeLive` (`campaignLive.ts`) puts them in the block, on a server's live map only;
- `weather` joins `LIVE_ONLY_PANELS`, and `WeatherPanel.vue` shows it as it is;
- an airfield's popup on a server's live map shows its weather with `airfieldWeatherLines`, the lines of a campaign's map.

VMCT: the pilot and controller pages of the map, in French and in English, say that the weather is there on any server, with a mission built from this version on.

Done when: tests cover the panel and the popup with weather, without it (PRD, D5), and a campaign's map unchanged; `docs-check` passes.

To check in game: on a rebuilt Open Training, the panel and one airfield's popup give the figures of `/atis` for that airfield.

## Done (2026-12-18)

Site: VEAF/website-2026#329. The backend already passed the live answer through; two tests pin it. The « Météo » panel of a server's map is not offered to a visitor, who has no real time. On a server's map, its note sends to the airfield's card rather than a zone's popup.
Doc: `site-map` and `map-controller`, FR and EN, in VEAF/VEAF-Mission-Creation-Tools#1532.
