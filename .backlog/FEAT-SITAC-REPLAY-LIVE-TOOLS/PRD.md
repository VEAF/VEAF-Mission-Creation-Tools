# FEAT-SITAC-REPLAY-LIVE-TOOLS — the replay gets the live map's tools: radar, contact sheet, follow a pilot

Status: ⬜ ready

David, 2026-12-20: « mettre les fonctions dispo dans la map en direct qui peuvent faire du sens dans un replay (suivi d'un pilote, fiche d'un pilote par exemple) », then « la marque sur les avions qui indique leur cap et vitesse », then « tous » for the whole list below.

The replay player of a SITAC recording (`SitacReplayPlayer.vue`) and the live map share `CampaignWorkspace.vue` and `CampaignMap.vue`.
The replay builds its data in `composables/useReplayPlayback.ts` with `realtime: false`, `action_role: null`, `radio: false`: so it has no radar, and the radar carries most of what a debrief needs.
In replay an aircraft is only drawn turned on its heading, with a tooltip.

## What is known, read on 2026-12-20

- Inventory read in the code of `website-2026` `origin/main`, nothing run in a browser.
- A recorded frame already carries what the radar needs, read in a chunk of Privé 2's buffer on 2026-12-20: players have `heading`, `speed`, `altitude`, `pressure_altitude`, `fuel`, `weapons` (`count`, `kind`, `name`), `spawnedAt`; AI aircraft and units have `heading`, `speed`, `altitude` (units: `elevation`), `detected`, `mgrs`. Nothing to add in the bot or the mission.
- The live map's timeshift (différé) keeps the radar toggle; whether its contacts follow the shifted data is not verified.

## Decisions

- Every live function that makes sense on a past frame goes into the replay, read-only: nothing in the replay sends anything to DCS (David, 2026-12-20, « tous »).
- The radar is fed from the recorded frame at the replay clock, not from the live feed.
- One lot, one PR on `VEAF/website-2026`.

## Tickets

| # | Ticket | Status |
|---|---|---|
| 01 | [The radar in the replay: speed vector, minute marks, trail, label, leader line, its settings](tickets/01-radar-in-replay.md) | ⬜ ready |
| 02 | [Contact sheet, pin, range rings, follow a pilot](tickets/02-sheet-and-follow.md) | ⬜ ready |
| 03 | [BRAA lines and the bullseye under the cursor](tickets/03-braa-bullseye.md) | ⬜ ready |
| 04 | [The Radar panel: contacts list, search, sort, filters, sheet fields](tickets/04-radar-panel.md) | ⬜ ready |
| 05 | [Low fuel and Winchester alerts](tickets/05-fuel-winchester.md) | ⬜ ready |
| 06 | [Tactical notes and control zones, read-only](tickets/06-notes-zones-read-only.md) | ⬜ ready |
| 07 | [Click on an empty point: its coordinates](tickets/07-point-coordinates.md) | ⬜ ready |
| 08 | [The profile menu and its customisation in the replay](tickets/08-profile-menu.md) | ⬜ ready |
| 09 | [Weather and Pilots panels show the recorded data](tickets/09-weather-pilots-panels.md) | ⬜ ready |
| 10 | [The same tools in the live map's timeshift, verified](tickets/10-timeshift.md) | ⬜ ready |
| 11 | [Documentation](tickets/11-doc.md) | ⬜ ready |
