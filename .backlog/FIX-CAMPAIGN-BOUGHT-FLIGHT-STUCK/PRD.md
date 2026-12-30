# FIX-CAMPAIGN-BOUGHT-FLIGHT-STUCK — a bought flight stuck on the ground is taken away and refunded, and the bomber leaves from a field it can taxi on

Status: ✅ done — shipped, not checked in game; closed 2026-12-30 (David: production is the test), what to look for is in [untested-in-production](../../docs/agents/untested-in-production.md)

Origin: David, 2026-12-10, on the Campagne server (`Campagne_Oronte`, VMCT 6.43.0): « on a acheté un raid de bombardier et il ne bouge pas depuis plusieurs minutes ».

## What the log shows

- 21:47:52 UTC: `bomber_alone` bought on [Bassel Al-Assad], 600 credits. The two B-1B of `blue bomber Hatay` are spawned `From Runway` at Hatay.
- The same second, DCS writes twice: `WARNING FLIGHT (Main): Hatay: No path found for 'B-1B' … from parking 'None' (for airplane) 0.000 X 0.000 m (index:0) to runway '04' (index:1) with width=41.670 m`.
- The aircraft never move. It is the only `No path found` of that day's log.
- 41.67 m is the B-1B's wingspan. Likely cause, not verified: Hatay's taxi network is too narrow for it. The raids measured for [FIX-CAMPAIGN-RAID-EFFECTIVENESS](../FIX-CAMPAIGN-RAID-EFFECTIVENESS/PRD.md) left from Akrotiri and Gaziantep, never from Hatay.

## Why nothing takes it away

- `veafCampaignOps.followFlights` destroys and refunds a flight still on the ground `takeoff_timeout` (600 s) after its spawn, but skips the players' flights on purpose (« a flight the players bought is theirs to wait for, paid in credits »). The 600 credits are lost, and the raid stays shown as « raid on Bassel Al-Assad ».
- While its aircraft live, `spawnFlight` refuses every other runway start of the blue side from Hatay (« still stands on its runway »). Parking starts still work.

## Decisions (David, 2026-12-10: a + b)

- **a.** The `takeoff_timeout` applies to the flights the players bought too: taken away, their credits given back to the side's players, and a message in game says why. The generic net, for any future DCS block.
- **b.** The bomber leaves from a field where it can taxi: measure which fields accept a B-1B on a runway start, choose the raid's origin among them, and when none is in reach, start it in the air over its field.

## Measure (ticket 02)

Not done yet: no DCS session was available on 2026-12-13. What is measured so far: the B-1B finds no taxi path at Hatay (2026-12-10, `dcs.log`), and took off from Akrotiri and Gaziantep (2026-12-08). The code leaves from those two, else starts the bomber in the air; ticket 02 lists what is left to measure.

## Scope

| # | Ticket |
|---|---|
| 01 | [A bought flight stuck on the ground is taken away and refunded](tickets/01-refund-stuck-bought-flight.md) |
| 02 | [The bomber leaves from a field it can taxi on](tickets/02-bomber-field-fits.md) |

## Out of scope

- Reading DCS's `No path found` warning from the scripts: it is a log line, not a scripting event.
- The bomber's own bomb ([FIX-CAMPAIGN-BOMBER-OWN-BOMB](../FIX-CAMPAIGN-BOMBER-OWN-BOMB/PRD.md)).
