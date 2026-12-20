# 02 — Escort a humanitarian convoy

Status: ⬜ ready

- A blue convoy leaves a place for another on a schedule, outside the supply network (reuse the campaign convoys: route, speed, announce, axis on the map).
- Country « United Nations Peacekeepers » (id 82): check that DCS accepts it for a campaign convoy, in DCS; if not, a blue country with white vehicles.
- `convoy_timeout` must not withdraw it while it is on its way.
- Red attacks it through ticket 01.
- Objective `escort_convoy`: success on arrival with at least N vehicles out of M; failure if destroyed or late.

Done when: the convoy runs, is attacked, and the objective reports success or failure; tests cover both outcomes.
