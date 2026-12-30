# FEAT-CAMPAIGN-REX-FEEDBACK-2026-12-12 — Rex's feedback on the Oronte campaign: one defect, a harder enemy, more life on the map

Status: ✅ done — 01, 02, 03, 04, 05, 07 and 08 shipped, not checked in game ([untested-in-production](../../docs/agents/untested-in-production.md)); 06 dropped

Origin: Rex (F-15E pilot) on Discord, evening of 2026-12-12, after flying the persistent campaign « Bouclier de l'Oronte » (mission 1, won that night at 21:45 UTC); passed on by David on 2026-12-13 (« retours de Rex à noter »).
His overall verdict: the campaign is good, but still a bit too easy compared with Foothold.

## Tickets

| # | Ticket | Kind |
|---|---|---|
| 01 | [A bought capture helicopter dies at once, and no other can be bought](tickets/01-capture-helicopter-lost.md) | fix |
| 02 | [Enemy fighters spawn under the players' noses](tickets/02-enemy-fighters-spawn-overhead.md) | fix (low) |
| 03 | [A harder enemy: Tor M2, Pantsir, fighters that bother](tickets/03-harder-enemy.md) | feature: a Tor M2 or a Pantsir in every red garrison, MiG-29S with R-77, one CAP per fighter, `Excellent` pilots; in review, in-game check pending |
| 04 | [Friendly assault convoys that leave on their own and need the players](tickets/04-friendly-assaults.md) | feature: `attacks: [red, blue]` sends them, paid from blue's ground stock within the constraint below, with an escort task |
| 05 | [Events: a JTAC on an objective, a convoy calling for support](tickets/05-events.md) | feature: `dynamic.events`, only while players fly |
| 06 | ~~[Civilian traffic to blur the search for enemy convoys](tickets/06-civilian-traffic.md)~~ 🚫 | feature |
| 07 | [A friendly CAP that goes up on its own](tickets/07-friendly-cap.md) | feature: `cap: [red, blue]` keeps one blue CAP up while an enemy fighter flies, paid from blue's stock within `resources.auto_share` per hour, given up on a zone after two losses; in review, in-game check pending |
| 08 | [Time left on every campaign timer](tickets/08-time-left-counters.md) | feature (David, 2026-12-13): VMCT merged (#1487), bot (VEAF/DCSServerBot#18) and website (VEAF/website-2026#288) in review |

Ticket 01 is a defect and goes first, alone if needed. Tickets 03 to 07 change how the campaign plays: David decides which ones and in what order.
Order chosen by David, 2026-12-13: ticket 03 first, then ticket 07 (more enemy fighters, then a friendly CAP to meet them); 04, 05 and 06 waited for his word: on 2026-12-14 he approved 04 and 05 (« ok ») and dropped 06 (« chuis pas fan »).

## Constraint on every automatic sortie (David, 2026-12-13)

« Faut juste faire gaffe, avec ces CAP / BARCAP / strike / convois d'assaut automatiques, que ça ne vide pas les stocks en boucle, parce que DCS est très très nul en IA. »

Applies to tickets 04, 05 and 07, and to any automatic sortie added later:
- **Failures back off.** A sortie lost without result (shot down before its task, stuck, destroyed on the way) counts as a failure. The campaign already backs off failed convoys and helicopters (`veafCampaign.recordFailure`, `route_failures` in a row ban that sortie for `route_failure_seconds`); the new sorties use the same mechanism, per kind and target.
- **A budget per hour.** Automatic sorties of a side spend at most a share of its stock per hour (a setting), and never below a reserve kept for rebuilding; the players' purchases are not limited by it.
- **One at a time.** At most one automatic sortie of a kind underway per side and target (one friendly CAP up, one friendly assault per target).
- **Logged.** Each automatic sortie and each refusal (budget, back-off, reserve) has one log line, so a stock emptied anyway can be read afterwards.
- **Tested against the worst case.** A test runs a side whose every automatic sortie is lost at once, over several simulated hours, and checks the stock never drops below its reserve.

## Out of scope

- Building mission 2 of Oronte: set aside by David on 2026-12-13.
