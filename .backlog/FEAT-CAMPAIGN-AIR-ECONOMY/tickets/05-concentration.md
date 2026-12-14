# 05 — A side short of air concentrates on a priority base

Status: ✅ done (merged and deployed; in-game check in the PRD)

Repository: VMCT, `veafCampaignOps.lua`, `veafCampaignLogistics.lua`, `veafCampaign.lua`.

## What

1. A side **concentrates** when the price of its `wantedCaps` CAP is more than its air stock plus `air.concentrate_horizon_minutes` (30) of its air production; it stops when the stock covers them again. The state is re-examined at each beat, with a hysteresis so it does not flicker.
2. **The priority base**: the side's airfield zone with the most air production left, ties broken by the one nearest the front; it stays the same while the side concentrates, unless the zone is lost.
3. While concentrating:
   - `capZones` returns the priority base only, and the side flies no more CAP than it can pay;
   - its strikes, SEAD and sweeps are not sent (the air stock goes to defence);
   - its supply runs and reinforcements serve the priority base first;
   - its point defence (`garrison.point_defense`, REX 03) is drawn there first when a garrison is drawn.
4. One `[CAMPAIGN DECISION]` line when a side starts or stops concentrating, with the base and the numbers; the `sitac` block carries `sides[side].priority_base` (zone name) while it lasts.
5. Both sides follow it.

## Done when

- Lua tests: start and stop with the hysteresis; the choice of the base and its change when lost; the CAP zone; no strike while concentrating; supply order; the `sitac` key.
