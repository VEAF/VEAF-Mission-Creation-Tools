# 01 — `no_boom_tanker` accounts for the A-10C II probe adapter

Status: ⬜ ready

`campaign_manager/campaign_checks.py` (about l.105) warns `no_boom_tanker` when a campaign offers A-10s and only drogue (basket) tankers, saying an A-10 cannot refuel without a boom tanker. The build now ticks the Probe Refuelling Adapter on every A-10C II, which lets it use the basket. The warning is false for the A-10C II.
- Drop the A-10C II from what triggers the warning, keeping it for aircraft that truly need a boom; reword the message if it still names the A-10.
- Find where the build ticks the adapter and tie the check to the same list, so the two cannot drift apart.
- Test: a campaign with A-10C II and only drogue tankers raises no `no_boom_tanker`; an aircraft that needs a boom still does.
- Update the doc FR + EN where the warning is listed.
