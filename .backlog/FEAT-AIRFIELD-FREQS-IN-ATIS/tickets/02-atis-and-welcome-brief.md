# 02 — the ATIS and the welcome brief say the airfield's frequencies

Status: ✅ done — seen in game 2026-12-07 (R40)

Where a pilot meets an airfield in VEAF, nothing tells them how to call its tower: the welcome brief
(`veafWeather.buildWelcomeBrief`, on taking a slot) gives the runway and the weather, the ATIS
(`veafWeatherAtis.getAtisString`, from the F10 menu) the same.

## Done when

- Both add one line with the airfield's tower frequencies and TACAN from ticket 01, e.g.
  `Tower 260.000 UHF / 131.000 VHF / 40.400 FM — TACAN 16X`, translated (`veafI18n`), and nothing at all
  when the accessor returns `nil` (ship, FARP, unknown field) — never an empty or invented line.
- The band order and the formatting follow what a pilot dials; the number of decimals is checked against
  a frequency like 250.55 or 126.525, not only round ones.
- Lua tests on the mocks cover an airfield with all bands, one with VHF only, a ship and a helipad.
- Checked in DCS once: the welcome brief on a Caucasus slot and the ATIS from the menu show what the F10
  view shows for that field.
- The line is built so ticket 03 can add the mission's own channel beside it without rewriting it.

## Seen in game, 2026-12-07 (R40)

Demo test mission built from `develop` (6.42.0+10414c93), David in a Kutaisi A-10C II slot, everything read through the VEAF bridge. The demo silences every airbase (`silence_atc_on_all_airbases: true`), and its mission channels match DCS's towers.

| Case | What the pilot reads | Result |
|---|---|---|
| Batumi ATIS, from the F10 menu | `Tour 260.000 UHF / 131.000 VHF / 40.400 FM — TACAN 16X` | ✅ |
| Kutaisi and Senaki ATIS | `263.000 / 134.000 / 41.000 — TACAN 44X`, `261.000 / 132.000 / 40.600 — TACAN 31X` | ✅ |
| Carrier CVN-74 Stennis ATIS | no Tour line | ✅ |
| Welcome brief (`buildWelcomeBrief`, Kutaisi) | « Bienvenue à Kutaisi — piste en service 25 … Tour 263.000 UHF / 134.000 VHF / 41.000 FM — TACAN 44X » | ✅ |
| Mission channel different, airbase silenced (Batumi, `MissionChannels[22] = {uhf = 270.3}` set through the bridge) | only `Canal de la mission Batumi / 16X : 270.300 UHF` | ✅ |
| Same, airbase not silenced | `Tour 260.000 …` then `Canal de la mission Batumi / 16X : 270.300 UHF` | ✅ |
| No mission channel (Kutaisi, entry removed) | the Tour line | ✅ |
| Mission channel equal to the tower (Kobuleti) | one Tour line, no second one | ✅ |

The mismatch was set in the live mission through the bridge, not on an Open Training Caucasus copy: the code reads the same `veafAirbases.MissionChannels` table either way.
