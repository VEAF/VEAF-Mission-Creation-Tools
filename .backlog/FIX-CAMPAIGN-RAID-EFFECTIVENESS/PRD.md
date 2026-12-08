# FIX-CAMPAIGN-RAID-EFFECTIVENESS — a bomber raid the players buy actually hits something

Status: ✅ done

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

2026-12-08, David's DCS, `Campagne_Oronte_R60.miz` with the bridge, everything spawned on Cyprus (probes in `D:\dev\_VEAF\tmp\raid-checks-2026-12-08\`).

### Runway (ticket 02)

A B-1B, two F-15C (escort), two F/A-18C (SEAD), two F-15C (BARCAP) spawned `From Runway` at Akrotiri, 30 s apart, on the same threshold.
No collision: DCS held each flight on the ground until the runway was clear.
Take-off 106 s after the B-1B's spawn, then 169 s, 235 s, 299 s: one flight every ~65 s, whatever the spawn gap (`known-limitations.yaml`: `runway-starts-wait-their-turn`).
`RAID_STAGGER` stays 30 s: it only orders the spawns.

### SEAD (ticket 03)

Two F/A-18C carrying 4 AGM-88 each (the probe's loadout; the campaign's default SEAD loadout carries 2), one `AttackUnit` on the Kub's search radar, weapon ARM, `expend = "All"`, `groupAttack = true`, RTB on out of ARM.

- Run 1: the eight HARMs left in 12 s (3 s apart, both aircraft together), 63–66 km from the Kub, at 2,500 m; the pair turned home at once. The Kub was destroyed meanwhile by two B-1B left weapons free (see below), and the HARMs, ~180 s in flight, fell on its wreck.
- Run 2, alone: the same salvo (eight HARMs in 12 s, ~66 km); impacts 16 to 60 m from the radar ~185 s after launch; the radar destroyed, the pair on its way home.

### Guided bombs (ticket 04)

A B-1B with `GBU-38*84` (pylons 1–3 `GBU-38*16`; DCS counts 84 rounds), at 7,000 m, against eight vehicles in a 150 m ring.

| Task | Releases | Result |
|---|---|---|
| one `AttackUnit` per vehicle (GuidedBomb, `expend = "One"`) at the first waypoint, route over the target | 8 in two salvos 18 s apart, from ~25 km | 7 of 8 killed, impacts 8–37 m |
| one `Bombing` per vehicle's position | 14 for 8 points (a string of 9) | 8 of 8 killed: rejected, not one bomb per target |
| `CarpetBombing`, as before | the whole load | (the server's raid 2: nothing destroyed) |
| `AttackUnit` list pushed in flight (`pushTask`), route turning back before the target | 4 at 26 km, a 4-min loop, then 4 more | 8 of 8 killed, closest approach 7 km; ROE weapons free: it went on to bomb a Kub 23 km away |
| **`setTask`: a new mission from where it is, ROE open fire, one `AttackUnit` per vehicle, back 20 km the way it came, home** | 2 then 6, 19 s apart, from ~25 km | 6 of 8 killed, impacts 6–19 m, closest approach 10.5 km, a decoy pair 3 km off its axis left alone |

The lot uses the last row.
The zone's unit ids are only known once it is in the world, so the bomber is given its targets in flight (`armGuidedBomber`), not at its spawn.
A GBU-38 is guided (`desc.guidance = 1`, INS), a Mk-84 is not: that is how the runtime tells a guided bomber from a carpet bomber.

Factory buildings (statics, `AttackUnit` on their id): each GBU-38 hit takes ~294 points of life (Workshop A 1600 → 1306 → 424).

| Task per building (3 buildings: Workshop A 1600, Tech combine 1000, Tech hangar A 500) | Releases | Result |
|---|---|---|
| `expend = "One"`, ROE weapons free (`pushTask`) | 2 per building, 6 in one pass | 1 of 3 destroyed |
| **`expend = "Four"`, `setTask`, ROE open fire (the lot's form)** | 12 in one pass (twice: E3f, E3i) | 2 of 3 destroyed, the Workshop A left at 424 |
| `expend = "Four"`, `attackQty = 2` | 4 per pass, the bomber came within 2 km of the target | 1 hit after one pass: rejected |
| two `expend = "Four"` tasks per building | 4 per pass, within 4.5 km of the target | rejected |
| `expend = "Quarter"` | 63 (21 per building) in one pass | 3 of 3 destroyed, 21 bombs left for the vehicles |

The lot keeps `"Four"` (`STRUCTURE_BOMBS`): one pass, 12 bombs. `"Quarter"` levels a factory but leaves a quarter of the load for its garrison: David's call.

### The bought raids, end to end (ticket 05 step 4)

The lot's code loaded in the running campaign (`Campagne_Oronte_R60.miz`), raids bought in the shop on Idlib from Gaziantep, the SEAD on Taftanaz (14.6 km from Idlib, its Dog Ear, three Shilka, a Strela-10 and an HQ-7 launcher listed as radars).

| Raid | What happened | Result |
|---|---|---|
| 1, escorted | B-1B armed after its push, 9 GBU-38 released 26–28 km out, closest approach 16 km. The SEAD lead ejected just after take-off, no enemy fire (cause unknown). The SEAD never fired: its `AttackUnit` tasks, at its first waypoint under weapons hold, were dropped (`known-limitations.yaml`: `attack-unit-under-weapons-hold-is-dropped`). | 9 killed (garrison 33 → 24); SEAD: nothing |
| 2, escorted, the attacks moved to the push point | SEAD: 2 HARMs 65 km from Taftanaz (one per aircraft: six radars listed, so `expend = "One"`), then home with 6 HARMs left; the five other radars, short range, were not emitting. B-1B: 5 GBU-38 30–33 km out, closest approach 16 km. | Dog Ear destroyed 218 s after launch; 4 killed (24 → 20) |
| 3, unescorted, armed at 873 m just after take-off | Spiralled 2 min 20 over its field to climb, then flew straight. The garrison was reinforced 3 min after its arming: the group spawned again, new unit ids, and its 7 `AttackUnit` were dropped (`attack-unit-on-a-respawned-unit-is-dropped`). Turned home at its egress with its 84 bombs. | nothing |
| 4, unescorted, armed only at its altitude | Its own route (all tasks on the take-off point) held it at ~930 m all the way; never at its altitude, never armed guided; released its 84 GBU-38 as a carpet 25 km out, at 930 m. | nothing (33 → 33) |
| 5, unescorted, with the climb point (afternoon, a fresh campaign on a local server) | Spawned on the runway, taxied 5 min 30 to the far threshold (no wind). Climbed straight to its climb point: 771 m just after take-off (t = 400 s), 6 756 m at t = 613 s, armed guided there 13 km short of the climb point, then 8 147 m. Released 2 GBU-38 (a Strela-1 and a Shilka) 28 km out; 6 s later one of its own GBU-38 hit it, and the crew ejected. | nothing (17 → 17); bomber lost to its own bomb |

Fixed in the branch after these runs: the SEAD's attacks at its push point (measured in raid 2), the SEAD waiting for its zone to be in the world, the guided bomber armed at its altitude, and armed again when its targets spawned again (unit-tested; not yet seen in game).

David chose (a), 2026-12-08: a bomber with no hold now flies a climb point, `CLIMB_DISTANCE` (50 km) toward its target, half the way at most; its take-off point carries only its no-reaction and no-jettison options, and its bombing tasks come at the climb point, as at the push for a package. The AI raids with no SEAD fly the same route. Measured in raid 5: the climb works, the bomber is armed at its altitude before its climb point.

Two findings of raid 5, open for David:

- **The bomber hit by its own GBU-38**, 6 s after its first releases, at 8 147 m. Never seen in the four raids of the morning (released at 26–33 km too). Cause unknown.
- **`attack-unit-on-a-respawned-unit-is-dropped` is not confirmed.** Its "new ids" were inferred from raid 3, not read. Measured in raid 5: the garrison group spawned again whole (`spawnGroup(1)`, 17 units) and a dead unit brought back by `reinforce` both kept their ids (`Idlib garrison #9` = 200069 before and after). `targetsReplaced` does not fire in those cases, and why raid 3 released nothing stays unexplained.

Closed 2026-12-08, David: merged with the climb point measured; the bomber hit by its own bomb goes to [FIX-CAMPAIGN-BOMBER-OWN-BOMB](../FIX-CAMPAIGN-BOMBER-OWN-BOMB/PRD.md).
