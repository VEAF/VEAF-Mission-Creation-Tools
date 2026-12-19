# 02 — A live-feed module every VMCT mission loads

Status: ✅ done (2026-12-15)

Repository: VMCT.

Today the feed lives in `veafCampaign.lua`: `livePlayers` (~6672), `liveAircraft` (~6703), `realtimeLease` (~6792) and `realtimeTick` (~6757), sending `campaignLivePlayers` and the ground batches through `veafCampaign.sendToBot`.
The ground pass reads `veafCampaign.sitacUnitRefs(true)`, the campaign's own registry of units.

1. Move the feed into its own module (e.g. `veafLive.lua`), loaded by every VMCT mission, campaign or not, with no dependency on `veafCampaign`.
2. Outside a campaign, the ground units come from DCS itself (`coalition.getGroups` for both sides, ground and ships), in batches, with the sizes ticket 01 measured.
3. The campaign keeps working exactly as today: it calls the module and adds what is its own. Existing tests keep passing; new tests cover a mission with no campaign.
4. The lease stays the only switch: no lease, no work, no message.
5. The contact card's fields (callsign, `spawnedAt`, `objectId`, transponder) and the mission run's start (`started`, `veafCampaign.wallClock`, now working without `os`, VMCT #1504) come along: the website keys the cards on them.

Done when: an Open Training mission built with VMCT answers a lease and sends its players and ground units, and the campaign's tests and its in-game behaviour are unchanged.
