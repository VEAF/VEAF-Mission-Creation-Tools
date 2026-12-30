# FEAT-CAMPAIGN-AIR-ECONOMY — an air stock made by the airbases, and a side that concentrates its defence when it runs short

Status: ✅ done — shipped, not checked in game; closed 2026-12-30 (David: production is the test), what to look for is in [untested-in-production](../../docs/agents/untested-in-production.md)

Status before it closed: shipped 2026-12-14 (VMCT #1492, bot #19, site #289); waiting for David's in-game check, ticket 07 step 2

Origin: David, 2026-12-13, after REX 03 ([FEAT-CAMPAIGN-REX-FEEDBACK-2026-12-12](../FEAT-CAMPAIGN-REX-FEEDBACK-2026-12-12/PRD.md)) found that red could not pay its CAP at the end of mission 1.
He turned down three ways of propping red up (CAP as essential spending, a catch-up production, a higher background production) and set the rule instead:

> « il faut que, à mesure qu'on sape l'économie et la logistique des rouges, leur réaction soit de moins en moins forte. ils peuvent concentrer leur défense si ils n'ont pas assez de ressources pour défendre tout le front (choisir une base importante, concentrer la CAP et les défenses au sol). on peut aussi imaginer qu'une base aérienne, à l'inverse d'un dépot ou d'une usine, produit des ressources dédiées aux aéronefs (CAP, escorte, strike, SEAD) qui ne peut pas être utilisée pour des unités sol. en capturant ou détruisant les bases ennemies, les joueurs diminuent sa capacité à mettre des appareils en l'air. Mais en attendant, ça fait plus de ressources pour les CAP. »

Then « bleu pareil »: both sides follow the same rule.

## What exists

- **One stock per side**, in points (`veafCampaignLogistics.stocks[side]`, `stock`, `canPay`, `pay`, `credit`). Everything the AI does is paid from it: sorties (`veafCampaignOps.paidSortie`, price `flightPrice` = aircraft count × `unitPrice`), supply runs and reinforcements (`"essential"`), a person's spawn (`"debt"`, after the fact). A sortie keeps `resources.reserve` (100) after paying.
- **Production** (`veafCampaignLogistics.productionPerHour`): `resources.background_per_hour` (60, per side possible through `sideSetting`) plus `factory.per_hour` (180) for each factory zone, by the share of its buildings standing. Airbases make nothing.
- **How many CAP**: `veafCampaignOps.wantedCaps` — one per `air.cap_per_players` enemy fighters (1 since REX 03), at least one, at most `air.max_flights`. The stock does not enter it: a CAP the side cannot pay is simply refused, beat after beat (`cannot pay … not sent`).
- **Where the CAP flies**: `veafCampaignOps.capZones` — the front zones, the one nearest the enemy fighters first.
- **Between missions**, the Python tooling carries the economy: `campaign_manager/national_economy.py` (starting stock and background production per side), `next_mission.py`, `dynamic_settings.py`, `models.py`, and the briefing deck shows the stocks.
- **The SITAC** carries each side's `resources` (its stock) in `sides`; the website shows it in the top bar, the enemy's only to the game master with « Ressources ennemies ».
- Measured on 2026-12-12 (REX 03): at the end of mission 1, red held one or two zones and 99 to 161 points against a reserve of 100; it put one CAP up all evening.

## Decisions (David, 2026-12-13, with the recommendations)

1. **Two stocks per side: air and ground.**
   - **Air** pays everything that flies for the AI: CAP, escort, strike, SEAD, bombers, sweeps, hunters, AWACS and tankers, and the AI's helicopters (capture, transport, CAS). *Recommendation: everything that flies, since David's criterion is « sa capacité à mettre des appareils en l'air »; to confirm with him only if a helicopter case turns out odd in play.*
   - **Ground** pays everything else: supply runs, reinforcements, rebuilds, ground assaults, artillery.
   - A point of one stock never pays for the other.
   - A person's spawn (`"debt"`) is charged to the stock of what was spawned.
   - The players' coalition credits (the shop, `veafCampaignEconomy.credits`) are a third thing and do not change.
2. **Air is made by the airbases.**
   - Each airfield zone a side owns makes `air.per_base_per_hour` points (recommendation: 120, tuned in ticket 07), by the share of its structures standing when the zone has any (as a factory does), whole otherwise.
   - A captured airbase makes for its new owner from the capture on.
   - Factories, depots and the background production make ground points only.
   - **A ceiling**, `air.stock_max` (recommendation: 3 CAP of the side's default fighter), so a side does not hoard while nobody plays and loose ten flights when the players arrive.
3. **The same rule for both sides** (« bleu pareil »): the blue AI's flights (ticket 07 of the REX lot, the friendly CAP) are paid from the blue air stock, made by the blue airbases.
4. **Concentration when the air stock runs short.**
   - When a side cannot keep `wantedCaps` up — recommendation: the price of the wanted CAP is more than its air stock plus `air.concentrate_horizon_minutes` (30) of its air production — it **concentrates**: it picks one **priority base** and flies its CAP over it only, instead of chasing the nearest enemy fighters along the whole front.
   - The priority base: the side's airfield zone with the most air production left, ties broken by the one nearest the front. *Recommendation; it is a setting-free rule so the player can read it on the SITAC.*
   - Ground follows: the side's supply runs and reinforcements serve the priority base first, and its point defence (REX 03, `garrison.point_defense`) is drawn there first.
   - The side leaves concentration when its air stock covers `wantedCaps` again.
   - A `[CAMPAIGN DECISION]` line in `dcs.log` says when a side concentrates, on which base, and why; the game master's SITAC marks the priority base.
5. **Existing saves**: a save with one stock is split on load, `resources.air_share` of it to air (recommendation: 0.4), the rest to ground; the line is written in `dcs.log`.
6. **The SITAC** carries both stocks per side (`resources` stays the ground stock for the older readers; `air` is added); the bot and the website show both, under the same rule as today for the enemy's.

## Scope

| # | Ticket | Repository |
|---|---|---|
| 01 | [Two stocks per side: air and ground](tickets/01-two-stocks.md) | VMCT (this one) |
| 02 | [The airbases make the air stock, with a ceiling](tickets/02-airbase-production.md) | VMCT |
| 03 | [Between missions: the Python economy carries both stocks](tickets/03-python-economy.md) | VMCT |
| 04 | [The bot and the website show both stocks](tickets/04-bot-site.md) | `VEAF/DCSServerBot`, `VEAF/website-2026` |
| 05 | [A side short of air concentrates on a priority base](tickets/05-concentration.md) | VMCT |
| 06 | [Documentation](tickets/06-docs.md) | VMCT |
| 07 | [Tuning and the in-game check](tickets/07-tuning-check.md) | VMCT |

Order: 01, 02, 03 and 05 in one VMCT PR (tests first); 04 after 01 is merged; 06 with the VMCT PR; 07 after the deploy.
Ticket 07 of the REX lot (the friendly CAP) may be merged first: this lot then moves its payment to the blue air stock.

## Out of scope

- The players' coalition credits and the shop.
- Ships and carriers as air producers (a carrier zone may follow later, the same way as an airbase).
- A different production per airbase size: one rate for every airfield zone until ticket 07 shows a need.
