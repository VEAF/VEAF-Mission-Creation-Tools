# 03 — The site and the documentation

Status: ⬜ ready
Type: feature

`VEAF/website-2026`:

- the backend lets `weather` and `airfields_weather` through in the live answer;
- `mergeLive` (`campaignLive.ts`) puts them in the block, on a server's live map only;
- `weather` joins `LIVE_ONLY_PANELS`, and `WeatherPanel.vue` shows it as it is;
- an airfield's popup on a server's live map shows its weather with `airfieldWeatherLines`, the lines of a campaign's map.

VMCT: the pilot and controller pages of the map, in French and in English, say that the weather is there on any server, with a mission built from this version on.

Done when: tests cover the panel and the popup with weather, without it (PRD, D5), and a campaign's map unchanged; `docs-check` passes.

To check in game: on a rebuilt Open Training, the panel and one airfield's popup give the figures of `/atis` for that airfield.
