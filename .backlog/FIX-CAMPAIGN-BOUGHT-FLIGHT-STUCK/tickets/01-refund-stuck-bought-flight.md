# 01 — A bought flight stuck on the ground is taken away and refunded

Status: ⬜ ready

`veafCampaignOps.followFlights` stops skipping the players' side: a flight the players bought, still on the ground `takeoff_timeout` after its spawn, is destroyed like the AI's.
Its price goes back in credits to the players' side (the shop's price, not the AI points), the raid it belonged to ends, and a message to the side says the flight could not take off and the credits are back.
The field is grounded for `grounded_seconds` as for the AI, so the next purchase does not spawn on the same block.

Done when: unit tests cover a bought flight taken away at the timeout with its credits refunded and the raid ended, a bought flight that took off left alone, and the AI case unchanged; the campaign doc's shop page says what happens to a flight that cannot take off.
