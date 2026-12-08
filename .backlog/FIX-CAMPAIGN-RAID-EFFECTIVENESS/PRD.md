# FIX-CAMPAIGN-RAID-EFFECTIVENESS — a bomber raid the players buy actually hits something

Status: 🔄 in-progress

The players of the Oronte campaign (Syria, 2026-12-07) bought two bomber raids in the shop (`bomber`, 1,300 credits: a BARCAP of two F-15C, a SEAD of two F/A-18C with HARM, a B-1B).
Neither did what it was paid for.

## Read (server dcs.log, 2026-12-07, 22:33–23:20 UTC)

- **Raid 1.** Every flight taxied slowly from its parking (`From Parking Area Hot`). The SEAD fired its HARMs one at a time; the defences shot every one down, then both F/A-18C. The Kub of Bassel Al-Assad killed the B-1B before its release. Only the BARCAP came back.
- **Raid 2** (no SEAD left). The B-1B released its 24 Mk-84 three at a time, every ~2.3 s, from 11.3 km to 6.1 km short of its aim, at 7,000 m. The first three fell 245–300 m from the aim and killed 7 soft units (infantry, MANPADS). The other 21 strung out up to 4.9 km beyond the aim. No vehicle was destroyed: a BMP, a Shilka and a Strela 140–290 m away stayed at 100 %. The `CarpetBombing` task's `carpetLength = 100` is ignored by the B-1B.
- **Why the SEAD trickles.** The strike role gives the SEAD `EngageTargetsInZone` only, with no `expend` and no `groupAttack`; the bomber already has `expend = "All"`, `groupAttack = true`.

## Decisions (David, 2026-12-08)

1. **Raid flights take off from the runway** (`From Runway`), not from the parking, one flight about 30 s after the other so they do not meet at the threshold. The spacing DCS needs is measured (ticket 02).
2. **The SEAD fires a salvo, then leaves.** One attack per emitting radar of the defence it goes for, with all its anti-radiation missiles at once (`expend = "All"`, `groupAttack = true`, weapon ARM), then it goes home: option *RTB on out of ammo* for ARMs, and a route that turns away. The point is saturation: every missile in the air together.
3. **The blue bomber drops guided bombs.** The B-1B carries GBU-38 (JDAM) instead of Mk-84 and attacks the garrison's vehicles one bomb per target, not a carpet. If the AI cannot use JDAMs this way, the lot says so with the measurement and stops on that point: no silent fallback.
4. **Escorted or not, chosen at purchase.** The shop offers the escorted raid (BARCAP + SEAD + bomber, today's price) and the bomber alone, cheaper.

## Price of the bomber alone

The escorted package is 220 resource points on the campaign's own scale (`veafCampaign.UNIT_PRICES`): the B-1B 100 (`bomber`), the two F-15C 60, the two F/A-18C 60 (`plane`, 30 each).
The shop sells it 1,300 credits, the comment in `veafCampaignEconomy.PRICES` says "220 points at 6 credits a point" (`economy.credits_per_point`), rounded down.
The bomber alone is 100 points: **600 credits** at the same rate (100 × 6 = 600), rounded the same way.
It sits at the SEAD flight's price (600) and below the CAS flight's (500 + the risk the bomber runs alone): what a raid without cover costs is the bomber it may lose.

## Tickets

- [01 — Escorted or not, at purchase](tickets/01-escort-choice.md)
- [02 — Runway take-off, flights staggered](tickets/02-runway-staggered.md)
- [03 — SEAD salvo, then home](tickets/03-sead-salvo.md)
- [04 — The B-1B drops GBU-38, one per vehicle](tickets/04-bomber-jdam.md)
- [05 — In-game measurements](tickets/05-in-game.md)

## Measured

(filled in by ticket 05)
