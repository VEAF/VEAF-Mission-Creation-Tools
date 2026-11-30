# 02 — The guide's recipe keeps no real value a model could copy

Status: ⬜ ready
Type: fix (guide text and test)
Files: `src/python/veaf-tools/veaf_mission_mcp/data/authoring-guide.md`, `test/python/veaf_mission_mcp/` (the anti-replay test of the guide)

Ticket 01 of FIX-MCP-REPLAY-FINDINGS replaced the folder, map, place, name and date by placeholders. The recipe still carries `country_name: "Israel"`, a unit type `Merkava_Mk4`, a JTAC `1511` and frequency `35.55`, and `"language": "fr"`; a model can copy them into a mission that has nothing to do with Israel.
Measure first: list every concrete value in the recipe's calls (country, unit type, code, frequency, language, coordinates) and which are a real default and which are an example. Replace the examples by placeholders or by values that stay valid anywhere; keep a real default (for instance a language default) where the tool itself defaults to it, and say so.
Extend the anti-replay test beyond folder, map, place, name and date to these keys, so the next example cannot slip in. Keep the compact guide under its cap.

## Measured (2026-11-30, `develop` at df1298e5)

Every concrete value in the calls of sections `recipe` and `more`:

| value | where | example or real default | done |
|---|---|---|---|
| `"template": "minimal"` | recipe 1 | example — and the text says `standard` when the user names none | `"<minimal, standard or full>"` |
| `"era": "MODERN"` | recipe 3 | example (the user's era) | `"<MODERN, COLD_WAR or WW2>"` |
| `"language": "fr"` | recipe 3 | example: `adapt_scaffold` has no default, the text says "the user's" | `"<fr or en>"` |
| `"dynamic_slot_coalitions": ["blue"]`, `"coalition": "blue"/"red"` | recipe 3–7 | the players' and the enemy's sides: valid anywhere | kept |
| `"country_id": 2, "country_name": "USA"` | recipe 5 | the blue side's DCS default; the tool adds the country to the coalition when it is absent: valid anywhere | kept |
| `"country_id": 0, "country_name": "Russia"` | recipe 6, 7 | the red side's DCS default, same | kept |
| `Texaco-1`, `KC135MPRS`, 290.1, 60Y `TX1`, 18 000 ft, 300 kt | recipe 5 | real defaults: the shipped channel plan's tanker (the text lists the plan's channels) | kept |
| `"radius": 6000` / `40000` | recipe 6, 7 | sizes valid anywhere | kept |
| `-armor`, `-sa8` | recipe 6 | VEAF aliases, valid on every map | kept |
| `MiG-29A`, `R-73*2,R-60M*2,R-27R*2` | recipe 7 | a DCS core type and its real loadout, valid on every map; `list_payloads` named for another | kept |
| `"country_id": 15, "country_name": "Israel"` | more | example (the Golan replay) | USA / 2, as in the recipe |
| `"type": "Merkava_Mk4"`, `"name_contains": "merkava"` | more | example | `"<unit type>"`, `"<part of the name>"`; the tank joins the prose list of types by role (`M-1 Abrams`) |
| `"jtac": 1511, "freq": 35.55, "mod": "FM"` | more | a real pair: 35.55 FM is the frequency CTLD derives from code 1511 (known limitation `ctld-jtac-imposed-code-and-radio`, fixed in 6.29.0 and so no longer served), valid anywhere under `jtacLaserCodeMax` | kept, and the text says they go together |
| `.Command Center`, `Hummer`, `JTAC-1`, `"sort": 1` | more | DCS core types and a generic name | kept |
| coordinates | everywhere | already `<x>`, `<y>` | — |

The anti-replay test now also checks `template`, `era`, `language`, `country_name`, `country_id`, `type`, `unit_type`, `jtac` and `freq` in the guide: a placeholder, or a value of the list that stays valid anywhere.
