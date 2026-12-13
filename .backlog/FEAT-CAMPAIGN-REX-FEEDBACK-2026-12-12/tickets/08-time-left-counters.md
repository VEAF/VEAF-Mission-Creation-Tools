# 08 — Time left on every campaign timer

Status: 🧑 waiting-human (VMCT merged in #1487; the bot and the website in review: VEAF/DCSServerBot#18, VEAF/website-2026#288; then the merge, the deploy and the in-game check)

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

## The timers (2026-12-13)

| Timer | Where it runs | Sitac field (zone) | Who may see it | In game (*Situation*) |
|---|---|---|---|---|
| capture | `entry.capture`, `captureSeconds` (120 s, 600 s by helicopter) | `capture_ends` (with `capture.side`) | everybody, as the map shows it already | already there (« prise dans 1 min 40 ») |
| depot rebuilt | `entry.depot_down_seconds`, `network.depot_rebuild_seconds` (2 700 s) | `rebuilt_at`, `rebuild_kind = "depot"` | everybody: its loss is told to both sides | « dépôt reconstruit dans 23 min » |
| factory building rebuildable | `structures[i].down_seconds`, `factory.rebuild_seconds` (1 800 s); a delivery then rebuilds it | `rebuilt_at`, `rebuild_kind = "factory"` (the first one) | everybody: its buildings are on the map | « un bâtiment de l'usine reconstructible dans 12 min » |
| assault convoy announced | `veafCampaign.pendingAssaults`, `assaultDelay()` (600 s) | `assaults = [{ side, from, at }]` | its own side only; the other learns of it when the convoy leaves (reported at once in a persistent campaign) | its side only (« colonne d'assaut rouge au départ de Senaki dans 6 min ») |
| sortie given up | `veafCampaign.failures`, `route_failure_seconds` (3 600 s) | `bans = [{ kind, side, ends }]` | the game master: the AI's own book-keeping | never |
| intelligence delay | `record.intelAt`, `INTEL_SECONDS` | none | — | none: 0 s in a persistent campaign, the only one with a sitac |
| intelligence on a zone | `revealedUntil`, `detectedUntil` | already there: `intel.seconds` | the players' side | — |

Every field is the mission time the timer ends at, on the clock of the block's `updated`; one absent means no timer runs.
A list (`assaults`, `bans`) is used where a zone can carry several timers of a kind: two sides may plan an assault on one neutral zone.
Tests: `test_veafCampaignV15.lua`, from `test_a_capture_ends_when_its_delay_is_held` to `test_a_ban_is_carried_for_the_game_master_and_never_told`.

Done on 2026-12-13:
- **the bot** (VEAF/DCSServerBot#18): the public and advanced views keep a zone's `capture_ends`, `rebuilt_at` and `rebuild_kind`, and its `assaults` of the players' side only (whitelisted: `side`, `from`, `at`; no key when none is the players'); the full view keeps the block whole, every assault and the `bans`. The public view carries the players' assaults too: they are what the mission's *Situation* tells that side, the public view already serves that side's stock. Tests in `plugins/campaign/tests/test_views.py`;
- **the website** (VEAF/website-2026#288): the zone popup tells the time left on each timer the view carries, in the words of the *Situation* (FR/EN), counted down every second while it is open, without panning the map. Mission time now = `updated` + the save's age when read + the time since, while the server runs the mission (`server_status` `Running`); stopped or paused, the save's time left is kept. Below the game master, the backend's `restrict_sitac` and the profile selector drop `bans` and the other side's `assaults`, as the bot does. Tests: `campaignTimers.spec.ts`, `CampaignMap.spec.ts`, `campaign.spec.ts`, `test_campaign.py`.

Found on the way: the *Situation* writes « colonne d'assaut bleu » (`campaign.side.blue` is « bleu », the noun is feminine); the website says « colonne d'assaut du camp bleu ».

Left:
- **in game** (local check on David's DCS, through the bridge): destroy every building of a depot, then read *Campagne* → *Situation*, deadline 2 min of game time: its line must read « dépôt reconstruit dans 44 min » and some seconds; the next save's `sitac` must carry its `rebuilt_at`;
- **on the SITAC** (once the bot and the website are deployed): with a capture in progress, open the zone's popup on veaf.org, deadline 1 min: it reads « Prise dans … » and counts down every second, and agrees with *Campagne* → *Situation* in game within a few seconds; as a visitor (Public profile), an announced enemy assault convoy does not show.
