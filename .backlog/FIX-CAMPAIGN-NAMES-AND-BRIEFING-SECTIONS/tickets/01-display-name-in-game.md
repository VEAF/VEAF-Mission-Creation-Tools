# 01 — A zone's `display_name` reaches the scripts and the game

Status: ⬜ ready

- `mission_data` (`campaign_manager/next_mission.py`) writes each zone's label (`CampaignZone.label`, l.174 of `models.py`) into `veafCampaign.data`, next to `name`, only when it differs from `name`.
- `veafCampaign.lua` uses that label wherever a pilot reads a zone: F10 marks and their text, the Campaign menu, messages (capture, attack, situation header). The state, the objectives, the connections and every lookup keep `name` as their key.
- Check what the website's campaign map (`veaf.org/campaign`) reads: the exported state or `campaign-data.yaml`. If the label can reach it without a website change, include it; otherwise say so in the PR and leave a line for the website.
- Tests: Python, a zone with a `display_name` carries its label in the mission data, one without carries none; Lua, a mark and a menu entry show the label, a state saved under the `name` still loads after the label changes.
- Doc FR + EN: `doc/mission-maker/PERSISTENT_CAMPAIGN.md` (and the campaign reference that lists `display_name`) says where the label shows.
- `CHANGELOG.md` entry under `[Unreleased]`.
