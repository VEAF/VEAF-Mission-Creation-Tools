# 01 — Measure where the bombs fell and why the carpet is long

Status: ⬜ ready
Type: investigation

## To do

- There is no Tacview of the raid of 2026-11-29 (17:35 to 18:03 UTC): Rex does not have one (2026-12-01), and the server log gives the aircraft's position only.
  So measure otherwise: fly a test raid through the bridge on David's DCS, and add to the bomber a log line per bomb (impact point, distance to the target point, distance to the nearest garrison unit) so that the next raid on the server gives the numbers by itself.
  Where each Mk-84 lands relative to the target point and to the garrison's units.
- Read `veafCampaignOps.lua` (the `campaign_bomber` role, `CARPET_LENGTH`, the task built from it) and write which DCS task the bomber gets, and why 24 bombs left over 4.7 km: AI salvo rhythm, a ripple the task ignores, or a wrong parameter.
- Write the answer in this ticket, with the numbers.

## Done when

The ticket says where the bombs fell and what made the carpet long, with the measurement.
