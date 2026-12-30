# 01 — Find why the B-1B flies into its own GBU-38

Status: 🚫 wontfix — David, 2026-12-30: seen once; reopen if it happens again ([untested-in-production](../../../docs/agents/untested-in-production.md))
Type: measurement (David's DCS, through the bridge) then code

Read the bomber's track around its releases (position, heading, vertical speed every second from the first release), and the weapon's, to see which of the PRD's leads holds. Set the deadline in game time before launching the raid (personal workflow rule), and compare each reading with the one before.

Done when: the cause is measured and written in the PRD, the role changed with its Lua test if the cause is ours, or a `known-limitations.yaml` entry if it is DCS's.

## What the code says (2026-12-13, no DCS running)

Read in `veafCampaignOps.armGuidedBomber` and the role's settings; nothing measured.

- **Lead 1 as worded is excluded.** The route does not turn the bomber back at its first release: the egress point is `EGRESS_DISTANCE` (20 km) from the aim on the axis of approach, and the releases come 25 to 33 km out. At its first release that point is still 5 to 13 km ahead, so the bomber flies on straight along its bombs' track. The measured closest approaches (10.5 to 16 km) agree. If the route plays a part, it is the opposite one: the bomber stays over the track of bombs released near their longest reach.
- **`groupAttack = false` plays no part.** The blue bomber group has one aircraft (`dynamic_settings.DEFAULT_AIR`, `count: 1`). Whether the AI manoeuvres between two `AttackUnit` runs is still open.
- **The altitude.** The commanded altitude is the origin field's ground plus `BOMBER_ALTITUDE` (7 000 m), the same for every raid from the same field. Whether the morning raids flew lower is not recorded.
- **Nothing else differs in the code.** After `armGuidedBomber`, every raid flies the same route at `BOMBER_SPEED`, packaged or alone.

So no cause can be fixed from the code. The lot adds the measurement instead: in debug mode, from each release by a campaign bomber until `RELEASE_TRACK_SECONDS` (15 s) after its last one, one `[CAMPAIGN FLIGHT]` line a second gives the bomber's altitude, heading, vertical speed and speed, and where its nearest bomb lies against its track. The case went into `known-limitations.yaml` (`bomber-hit-by-its-own-guided-bomb`).

## What remains to check in game

A `bomber_alone` bought on a target at least 90 km away, the campaign in debug mode, in David's DCS through the bridge.

Deadlines in game time, set before the launch:

1. First release within 20 min of the take-off. Past that, stop: the raid did not reach its attack.
2. Read the `after its release` lines up to 15 s after the last release. Stop at 25 min whatever happens.

Read each line against the one before:

| What the lines show | What it means |
|---|---|
| the heading turns by more than 10° between two releases | the AI manoeuvres between its `AttackUnit` runs: lead 3 |
| a negative vertical speed of more than 5 m/s | the bomber dives toward its bombs |
| a bomb's `below` falls toward 0 m while it stays `ahead` | the bomb climbs or glides at the bomber's height on its track: the release near its longest reach |
| none of these, and no hit | no self-hit this time: run it again, at the same altitude |

One self-hit in three raids that released GBU-38 that day: one raid with no hit does not clear it.
