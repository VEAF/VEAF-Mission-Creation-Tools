# 01 — Warn on a stale DCS briefing and add `--refresh-briefing`

Status: ⬜ ready

- In `prepare_next_mission`, on a refresh (`created` false), read the mission's current `sortie`, `situation` and `blue_task`, and compare them with `dcs_briefing(campaign, state, page, prose)`.
  When one differs, add a warning to the report (FR + EN locale keys) that names `--refresh-briefing`.
- Add `--refresh-briefing` to the `campaign next` CLI command, passed down to `prepare_next_mission`; with it, `set_briefing` runs on an existing folder too. The MCP action that wraps `campaign next`, if any, gets the same parameter (adapter only, the logic stays in the manager).
- Tests: a refresh after a change to `briefing.yaml` warns and keeps the old briefing; the same refresh with the option writes the new one; a refresh with nothing changed raises no warning.
- Doc FR + EN: the `campaign next` reference and the persistent campaign page (`doc/mission-maker/PERSISTENT_CAMPAIGN.md` and its `.en.md`) say how to bring a changed `briefing.yaml` into the mission.
- `CHANGELOG.md` entry under `[Unreleased]`.
