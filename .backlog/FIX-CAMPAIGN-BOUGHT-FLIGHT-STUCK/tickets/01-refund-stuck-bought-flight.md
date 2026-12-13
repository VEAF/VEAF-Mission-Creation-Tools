# 01 — A bought flight stuck on the ground is taken away and refunded

Status: ✅ done (unit-tested; not yet seen in game)

`veafCampaignOps.followFlights` stops skipping the players' side: a flight the players bought, still on the ground `takeoff_timeout` after its spawn, is destroyed like the AI's.
Its price goes back in credits to the players' side (the shop's price, not the AI points), the raid it belonged to ends, and a message to the side says the flight could not take off and the credits are back.
The field is grounded for `grounded_seconds` as for the AI, so the next purchase does not spawn on the same block.

Done when: unit tests cover a bought flight taken away at the timeout with its credits refunded and the raid ended, a bought flight that took off left alone, and the AI case unchanged; the campaign doc's shop page says what happens to a flight that cannot take off.

## Done (2026-12-13)

- `veafCampaignEconomy.buy` tags the flights its item put in the world with one shared `purchase` (`item`, `price`); `veafCampaignOps.followFlights` no longer skips the players' side.
- A tagged flight taken away calls `veafCampaignEconomy.refund`: the shop's price back in credits, once per purchase (`refunded`), booked as `refund <item>`, and `campaign.shop.refund_grounded` told to the side. Its raid ends with outcome `grounded`, its escort, SEAD and BARCAP destroyed with it.
- A players' flight the shop did not tag (the escort, SEAD and BARCAP a bought escorted raid sends `RAID_STAGGER` apart, after `buy` returned) is taken away with nothing given back: its bomber has left. The players' side never gets resource points back.
- Review of #1481: the raid's other flights are destroyed one by one, so that a SEAD still waiting (nil) no longer spares the BARCAP (`test_a_grounded_bought_raid_takes_its_package_away_before_its_sead_leaves`).
- Tests: `test_a_bought_raid_stuck_on_the_ground_is_taken_away_refunded_and_ended`, `test_a_bought_flight_that_took_off_is_never_taken_away`, `test_a_raid_s_flights_leave_together_and_a_players_flight_stuck_is_taken_away` (AI case: `test_a_flight_that_never_takes_off_is_taken_away_refunded_and_its_field_grounded`, unchanged).
- Doc: `PERSISTENT_CAMPAIGN` (shop, `takeoff_timeout`) and the pilot guide, FR and EN.
