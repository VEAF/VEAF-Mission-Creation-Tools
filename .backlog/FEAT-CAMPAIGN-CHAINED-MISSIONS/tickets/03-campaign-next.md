# 03 — `campaign next` for persistent missions

Status: ✅ done — shipped, not checked in game; closed 2026-12-30 (David: production is the test), what to look for is in [untested-in-production](../../../docs/agents/untested-in-production.md)

Second half of the chaining: build mission N+1 from the registry.

- Read first: `next_mission.py` and `campaign_worker.py` — what `campaign next` does in persistent mode today (the persistent default folder invokes it in its header), and what it assumes of the state.
- For mission N+1 declare: the **reduced bridgehead** (recommended: the 2 to 4 last zones taken, chosen by the designer in `campaign.yaml`, not computed), the zones of the new sector, and reset the persistent state (the campaign restarts from its declared state at every reload, which is wanted).
- Check how the zones of mission N+1 take over blue zones: declared owner, garrison drawn new or kept.
- Check save weight and zone wake-up on the Syria map for 12 to 13 zones.
- Open point with David: who stops mission N and starts N+1 on the server (recommended: David, `campaign next` then publication, as for Oronte); the `mission_file` name and the briefing of each mission.

Done when: two persistent missions chain through `campaign next` with a bridgehead of a few blue zones, the second starts from the declared state with the registry applied, and a checkpoint flight of the two missions in game is booked.

Implemented 2026-12-06. Decisions: `campaign.yaml` declares `sectors` (name, zones, `bridgehead` of 2 to 4 zones of earlier sectors, own objectives); `campaign_manager/sectors.py` cuts the campaign into a *view* per mission, so everything that builds a mission works unchanged; `campaign next --result persistent.result` (CLI and MCP `result`) records the finished mission in the registry and builds the next sector from the declared state, the bridgehead blue with a fresh garrison of the players' side. A **defeat is not recorded** (the sector is played again): not decided by David, to confirm. Garrison and SAM tables per campaign are ticket 05; the registry's factories and depots destroyed are only read by ticket 04.

Flight check: chain two persistent missions on the server (`campaign next`, publish, win mission 1, fetch `persistent.result`, `campaign next --result`, publish, check the bridgehead zones start blue and the new sector red); on the Syria map with 12 to 13 zones, check the save weight and the zone wake-up.
