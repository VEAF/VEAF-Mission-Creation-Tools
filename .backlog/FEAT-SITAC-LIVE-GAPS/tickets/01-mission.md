# 01 — The mission

Status: ⬜ ready
Type: feature

1. `veafCampaign.recordMissionLoss` keeps, for a convoy vehicle, whether it was detected at its death; `sitacLosses` uses it.
2. The following of the weapons in flight leaves `veafCampaign.lua` for a module every mission loads, as `veafLive` did; the campaign keeps its impacts, its unnamed hits and its salvos with no change. `veafLive` sends those weapons when no campaign runs.
3. `veafLive` sends each side's bullseye when the live map opens, with the airfields. A campaign's map does not change.

Done when: Lua tests cover the three, with and without a campaign, the cap and the closed lease.
