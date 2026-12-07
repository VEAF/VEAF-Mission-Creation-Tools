# 07 — The in-game check

Status: 🧑 waiting-human — R45 in `DCS-SESSION-TODO.md`

A new entry in `DCS-SESSION-TODO.md`: a blue convoy driven into a red ambush on a test mission, watched from the F10 map and a game master slot — contact, defensive measures, the call (text, smokes, and voice on DAVID-BUREAU once Q3 is done), the fall back behind the nearest ridge, the hold.

## Checked in DCS (2026-12-04)

- R45 item 1, the last point: ✅ — an unarmoured convoy fell back, called *TROOPS IN CONTACT*, green smoke on itself, red on the enemy, seen by David.
- R45 item 4: ✅ — a smoke lasts 313 s; the 300 s renewal stays (`known-limitations.yaml`, `a-smoke-lasts-five-minutes`).
- Still open: item 2 (`GROUNDAI.convoys` from `mission.yaml`, the outgunned fall back toward an airbase) and item 3 (the SRS voice).

- 2026-12-07, R45 item 3: not run — no SRS server on DAVID-BUREAU; the mission did load `SRS_for_scripting_config.lua`.
- 2026-12-07, R45 item 2, cut short (David needed DCS): `-convoy, dest EMBUSCADE, side blue, armor 0, defense 0` drove on the road, unseen by the three BMP-2 (`land.isVisible` 0/3), then fell back and called for help; the 5 trucks drove off at 5–7 m/s within 9 m of the road. Where it ends, and whether toward Kutaisi, is not measured; `GROUNDAI.convoys` from `mission.yaml` needs its own mission.
