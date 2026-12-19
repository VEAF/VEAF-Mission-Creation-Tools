# 03 — Documentation

Status: 🔄 in-progress — the players' page and the gateway's README are written; the SITAC page comes with FEAT-SITAC-FLIGHT-RECORDING ticket 06
Type: doc

A page for the players, in French and English: what is recorded, for how long, who can hear it, how to have a recording of one's voice removed (D2, D3).
The SITAC page gains the replay; the gateway's README its recording.

Done when: `docs-check` passes and the support bot's page index is refreshed.

## Done (2026-12-18)

- `doc/pilot/radio-recording.md` and `.en.md`, « L'enregistrement des radios » / « Radio recording », in the pilot guide's menu: what is recorded, on which servers, 30 days, who can listen (D4), how to have one's voice removed, and for the administrators the MOTD line to add before `record = true`. The website radio page points to it.
- The gateway's README, `docs/API.md` and `config.example.toml` (VEAF/VEAF-SRS-Gateway#11).
- **D2, « on SRS connection »**: SRS 2.4.1.0 has no setting for a message on connection (checked in `Common/Settings/Setting/ServerSettingsKeys.cs`). The notice is the MOTD's `on_join` line in DCS and the doc page; a player who only uses SRS is told only by the page.
- Left: the SITAC page gains the replay, with ticket 02.
