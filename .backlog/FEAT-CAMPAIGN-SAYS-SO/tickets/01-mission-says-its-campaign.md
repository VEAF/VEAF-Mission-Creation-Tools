# 01 — The mission's message

Status: ✅ done
Type: feature

- `veafLive.announceMission` sends `campaignMissionStarted` with `campaign`; `askNotes` calls it at load, and the bot when it does not know the mission.
- `veafLive.setProvider` takes `campaign()`, which `veafCampaign` gives.
- `veafCampaign.saveFolderName` is taken out of `stateFolder`, so that the name sent is the folder written.

Tests: `test_veafLive.lua`, `test_veafCampaign.lua`.
