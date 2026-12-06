# 03 — `campaign next` for persistent missions

Status: ⬜ ready

Second half of the chaining: build mission N+1 from the registry.

- Read first: `next_mission.py` and `campaign_worker.py` — what `campaign next` does in persistent mode today (the persistent default folder invokes it in its header), and what it assumes of the state.
- For mission N+1 declare: the **reduced bridgehead** (recommended: the 2 to 4 last zones taken, chosen by the designer in `campaign.yaml`, not computed), the zones of the new sector, and reset the persistent state (the campaign restarts from its declared state at every reload, which is wanted).
- Check how the zones of mission N+1 take over blue zones: declared owner, garrison drawn new or kept.
- Check save weight and zone wake-up on the Syria map for 12 to 13 zones.
- Open point with David: who stops mission N and starts N+1 on the server (recommended: David, `campaign next` then publication, as for Oronte); the `mission_file` name and the briefing of each mission.

Done when: two persistent missions chain through `campaign next` with a bridgehead of a few blue zones, the second starts from the declared state with the registry applied, and a checkpoint flight of the two missions in game is booked.
