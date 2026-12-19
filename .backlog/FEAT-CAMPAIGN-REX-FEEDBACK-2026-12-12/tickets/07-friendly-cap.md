# 07 — A friendly CAP that goes up on its own

Status: ✅ done (merged and deployed; in-game check in the PRD)

Rex, 2026-12-13: « pareil pour de la CAP, ou une BARCAP, je ne sais pas, mais déployer ça automatiquement plutôt que de passer par le menu pour rendre ça plus dynamique, pourquoi pas ».

What exists: the enemy side keeps its CAP up on its own (`veafCampaignOps.lua`, `wantedCaps()` against `flightsUp(side, "cap")`, paid from its stock by `paidSortie`). The players' side gets a CAP only when a player buys it in the shop. Automatic assaults and supply already have a per-side list in the campaign settings (`attacks: [red]`, `supply: [red]` in Oronte's `campaign.yaml`); the CAP has none.

Proposal:
- a `cap: [red]` list, like `attacks` and `supply`, so a campaign can add `blue`; the default keeps today's behaviour (red only);
- a friendly CAP paid from the side's stock, not from the players' credits, placed as a BARCAP between the front and the friendly airfields;
- the players told when it goes up and where it orbits (message + SITAC), and how to call it (the same as a bought one).

Done when: with `cap: [red, blue]` a friendly CAP goes up on its own and is replaced when lost, with the stock paying for it; tests cover the setting and the payment; the campaign doc lists the setting.

Bound by the « Constraint on every automatic sortie » of the [PRD](../PRD.md): back-off on failures, a budget per hour, a reserve, one at a time.

## Decisions (2026-12-13)

Taken as the ticket's recommendations; each is a setting a campaign can set back.

1. **`dynamic.cap`, `[red]` by default**, like `attacks` and `supply`. Unlike them, it does not stop the players' enemy: its CAP is sized on the players (`wantedCaps`), and a campaign whose players fly red would have lost it with the default list. The list only adds the players' side's CAP.
2. **The side's resource stock pays**, never the players' credits (David, 2026-12-13: both sides follow the same economy). The blue AI CAP is paid from blue's AI stock (`veafCampaignLogistics`) through `paidSortie`, the very path red's CAP uses, so that FEAT-CAMPAIGN-AIR-ECONOMY, which will split each side's stock into air and ground, moves both sides at once; that lot is not done here. The shop's CAP stays the players' purchase. It keeps `resources.reserve`, as every AI sortie, and a flight stuck on the ground gives its price back to the stock (`followFlights`, `fromStock`).
3. **One CAP while an enemy fighter flies**, none otherwise: an enemy CAP or sweep in the air, or an enemy player armed for air combat (`enemyFighters`). A CAP kept up for nothing would spend the stock for nothing. One at a time, the PRD's constraint.
4. **Where**: the same path as red's CAP (`maintainCaps` → `spawnFlight` → `spawnAirplaneGroup`, `canTakeOffFrom`): its front zone nearest the enemy fighters, its circle cut short of the enemy air defence (`capRadius`), from its nearest airfield. It goes for an enemy AI fighter within `CAP_COMMIT_MARGIN` of its circle (`commitCaps`), as red's goes for a player.
5. **A budget per hour**: the new `resources.auto_share` (25 %): the automatic sorties of a side spend at most that share of its stock, as it stood before the past hour's sorties, over a sliding hour (`autoBudgetLeft`). With 1,000 points, four CAP of two F-15C (60 points) an hour at most. Red's existing CAP is left out, as ticket 03 decided.
6. **Back-off**: a CAP destroyed or stuck on the ground with no kill is a failure (`recordFailure("cap", side, origin, zone)`); two in a row give that zone up for `route_failure_seconds`, and the next front zone is tried. A kill clears the count; a CAP back home with no loss counts for nothing. Kills are now counted per flight whatever `debug` says.
7. **Players told**: one message to the side when it leaves (« CAP amie en l'air : 2 F-15C décollent de Kobuleti pour couvrir Poti dans un rayon de 30 km. »). **Not on the SITAC**: the web map draws only the enemy's AI aircraft (`sitacAircraftRefs`); showing friendly ones is a change for the bot's views and the website too, left for David to order. Nothing to call either: a bought CAP has no call either, it fights on its own.

Logged: the sortie (`blue cap flight [...] leaves [Kobuleti]`, and `[CAMPAIGN DECISION] blue sends a CAP` in debug), a refusal for the reserve (`blue cannot pay a CAP`), for the budget (`blue sends no CAP: its automatic sorties spent their 25% of the stock this hour`), for the back-off (`blue cap from [...] to [Poti] failed`, then `blue sends no cap to [Poti] for 3600 s`), each once.

Oronte's `campaign.yaml` is not changed: David turns the friendly CAP on with `cap: [red, blue]`.

Tests: `TestCampaignFriendlyCap` (`test_veafCampaignV15.lua`): the setting, one at a time, an enemy player calls for it too, paid from the stock not the credits, the reserve, the players told, replaced when lost and given up after two losses, a kill clears the failures, a CAP gone home is no failure, the budget per hour and its log line, a grounded one refunded, it goes for an enemy AI fighter, red's CAP unchanged, and the PRD's worst case (six hours of CAP all lost at once, with the default share and with 100 %: the stock never under its reserve, at most two an hour). `TestTheDynamicBlock` (`test_campaign_persistent.py`): `cap` and `resources.auto_share` validated.

## In-game check

On the Campagne server after the next release and an Oronte rebuild with `cap: [red, blue]` in its `dynamic` block (or locally through the bridge). Deadline **15 min of game time** after a red CAP or sweep is airborne:

1. A player in a fighter takes off: red sends its CAP (ticket 03). Within 2 min of a red fighter airborne, `dcs.log` shows `blue cap flight [...] leaves`, and blue's players read « CAP amie en l'air » with the zone and the field.
2. The two F-15C reach their circle over blue's front zone: in Tacview, they orbit there, not over red's SAMs; a red MiG within 30 km of the circle is engaged.
3. One CAP at a time: with two red CAP up, still one blue CAP.
4. Shot down with no kill, it is sent again; after two such losses, `blue sends no cap to [<zone>] for 3600 s`.

Past 15 min with no blue CAP while a red fighter flies, stop and read the lines about the blue CAP: `blue cannot pay a CAP` (the stock: read the `[CAMPAIGN STATUS]` line), `blue sends no CAP: its automatic sorties spent` (the budget), `blue sends no CAP: even ...` (no zone out of the SAMs, or no airfield), or nothing (then the `cap` list did not reach the mission: read the `dynamic` block of the built mission).
