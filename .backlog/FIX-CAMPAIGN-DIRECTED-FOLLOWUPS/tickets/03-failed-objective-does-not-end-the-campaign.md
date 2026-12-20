# 03 — A failed objective is counted as failed, it does not end the persistent campaign

Status: ⬜ ready

Today `veafCampaignObjectives.evaluate` turns any failed objective into a defeat of the whole campaign. With no defenders, the Quneitra buffer zone falls after 2 h 30 of play: one quiet evening would end a campaign meant to last weeks.
David's choice (b), 2026-12-20: a failed objective is recorded as failed (kept in the save, shown in F10 and on the SITAC as failed) and the campaign goes on. Decide with the code how victory reads then (all objectives settled with at least the required ones met, or all met-or-failed): propose in the PR, simplest first. Keep a way for a mission maker to make one objective decisive if the code makes it cheap (e.g. `decisive: true`), otherwise leave it out.
Update the campaign doc (FR + EN) where it says a failed objective loses the mission. Tests: a failed objective no longer ends the campaign; the save keeps it failed across a restart.
