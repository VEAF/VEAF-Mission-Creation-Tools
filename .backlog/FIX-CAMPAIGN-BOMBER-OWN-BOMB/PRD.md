# FIX-CAMPAIGN-BOMBER-OWN-BOMB — a campaign B-1B shot down by its own GBU-38

Status: 🚫 wontfix — David, 2026-12-30: seen once, cause unknown, not fixed. The leads and the log lines stay in [untested-in-production](../../docs/agents/untested-in-production.md)

Split from FIX-CAMPAIGN-RAID-EFFECTIVENESS (David, 2026-12-08: merge that lot, this one apart).

## Read (raid 5 of FIX-CAMPAIGN-RAID-EFFECTIVENESS, 2026-12-08, local server, `DCS.raidcheck` profile)

An unescorted blue B-1B with 84 GBU-38, armed guided at its altitude (`armGuidedBomber`), flying at 8 147 m straight at Idlib:

- t = 834 s and 835 s: released a GBU-38 on a Strela-1 9P31, then one on a ZSU-23-4, 28.4 and 28.2 km from its aim.
- t = 841 s: `hit` event, initiator the B-1B, target the B-1B, weapon GBU-38 (`weapon_type=5645557`); then `ai abort mission`, engine shutdown, eject. The campaign logged a bomb ending 26 km from the aim, "no target within 300 m".
- Nothing of the garrison hit (17 → 17).

The four raids of the morning (escorted and unescorted, same role, released 26–33 km out) never hit themselves.

## Not known

Why. Leads, none checked: the route `armGuidedBomber` gives (from where it is, then back toward the egress point `EGRESS_DISTANCE` out of the target, then home) may turn the bomber hard into its falling bombs right after the release; the altitude (8 147 m here, below in the morning); `groupAttack = false` with one `AttackUnit` per unit making it manoeuvre between releases.

## Tickets

1. [01 — find the cause](tickets/01-find-the-cause.md)

## State (2026-12-13)

The code shows no cause (ticket 01): the route does not turn the bomber into its bombs, it flies on along their track, and the bomber group has one aircraft. In debug mode, a campaign bomber and its nearest bomb are now logged every second after each release (`RELEASE_TRACK_SECONDS`), and the case is in `known-limitations.yaml`. Waiting for a raid in David's DCS to measure which lead holds; ticket 01 gives the deadlines and how to read the lines.
