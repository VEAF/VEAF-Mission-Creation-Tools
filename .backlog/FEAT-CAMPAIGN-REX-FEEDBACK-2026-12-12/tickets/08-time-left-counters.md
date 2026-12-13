# 08 — Time left on every campaign timer

Status: ⬜ ready

David, 2026-12-13: « ajouter les compteurs de temps restant (ex : captures) ».

The campaign runs on timers the players cannot see today. In `veafCampaign.lua`:
- a capture: `CAPTURE_SECONDS` (120 s) on the ground, `helicopter_capture_seconds` (600 s) for a capture helicopter;
- an assault convoy announced, leaving after `ASSAULT_SECONDS` (600 s, shortened by the opposition level);
- a factory or depot destroyed: `rebuild_seconds` (1 800 s), `depot_rebuild_seconds` (2 700 s);
- a ban after failed sorties (`route_failure_seconds`), the intel delay (`INTEL_SECONDS`).

Show the time left where the player already looks:
1. **In game**: the zone's F10 information (the campaign menu / zone report) says « capture dans 1 min 40 », « usine reconstruite dans 23 min », « colonne ennemie attendue dans 6 min » (for what the side is allowed to know: an enemy convoy only once its intel delay is over).
2. **On the SITAC**: the `sitac` block carries, per zone, the end time of each running timer (`capture_ends`, `rebuilt_at`, `assault_at`…); the website shows a countdown in the zone popup, filtered by view like the rest (the bot's whitelists).

Start by listing every running timer with its field and who may see it (table in this ticket), then do the in-game part (VMCT only), then the bot and the website.

Done when: a capture in progress shows its countdown in game and on the SITAC; tests cover the time computed for each timer and the filter by side.
