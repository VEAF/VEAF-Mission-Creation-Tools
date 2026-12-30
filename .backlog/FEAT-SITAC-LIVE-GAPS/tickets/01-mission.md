# 01 — The mission

Status: ✅ done — shipped, not checked in game; closed 2026-12-30 (David: production is the test), what to look for is in [untested-in-production](../../../docs/agents/untested-in-production.md)
Type: feature

1. `veafCampaign.recordMissionLoss` keeps, for a convoy vehicle, whether it was detected at its death; `sitacLosses` uses it.
2. The following of the weapons in flight leaves `veafCampaign.lua` for a module every mission loads, as `veafLive` did; the campaign keeps its impacts, its unnamed hits and its salvos with no change. `veafLive` sends those weapons when no campaign runs.
3. `veafLive` sends each side's bullseye when the live map opens, with the airfields. A campaign's map does not change.

Done when: Lua tests cover the three, with and without a campaign, the cap and the closed lease.

## Done on 2026-12-17

- A convoy vehicle's loss keeps `detected`, written at its death: the convoy detected by a low pass, or the vehicle in the last radar pass, no older than a save's interval.
- `veafLive` holds the following of the weapons (`followWeapon`, `weaponEntries`); `veafCampaign` uses it and keeps its impacts, its unnamed hits and its own poll. The campaign's weapon tests pass unchanged.
- Outside a campaign, a shot is followed only while a lease runs, 100 at a time at most (`veafLive.SHOTS`). Nothing polls the weapons: they are read when the players' message is built, once a second. A weapon fired before the lease opens is not followed.
- The bullseye goes with the airfields' sides (`campaignLiveAirfields`), outside a campaign only.

## Cost of a tick with many weapons

Script: [measure/weapons-measure.lua](../measure/weapons-measure.lua), run on 2026-12-17 with DCS's own `luae.exe` (Lua 5.1.5), **outside DCS, on the test mocks**.

| Weapons in flight | `liveWeapons` | DCS calls a tick | JSON |
|---|---|---|---|
| 10 | 0.034 ms | 70 | |
| 50 | 0.18 ms | 350 | |
| 100 (the cap), 500 or 1,000 fired | 0.29 to 0.45 ms, worst batch of 10 runs 0.5 ms each | 700 | about 25.6 KB |

- The tick runs once a second. A shot beyond the cap costs 0.0015 ms, a shot while nobody watches 0.00005 ms.
- The message also carries the players (about 21 KB for 60) and the AI aircraft in flight. Up to 65,000 bytes it is one datagram; beyond, which a busy evening can reach, `sendBotTable` splits it, and the bot puts it back together.
- **What it does not cover:** the mocks are not DCS. It counts our Lua, not the time DCS takes to answer the 700 calls. « Checked in DCS » below measures that.

## Checked in DCS (R65, 2026-12-17)

Copies of the Caucasus Open Training (items 1 to 3) and of the Campagne (item 5), built from `develop` at `46798230d`, on a local headless server with nobody on it.
Item 4, what each reader sees, needs the website: it stays in `DCS-SESSION-TODO.md`.

| Item | Result | Evidence |
|---|---|---|
| 1. The weapons are followed | passed | an SA-11 and an F-15C: 0, then 1 at t=129 s, 2 from t=134 s (`9M38M1`, its point moving), 1 at t=155 s, 0 at t=159 s |
| 2. Nothing runs with nobody watching | passed | 1 weapon in flight at t=328 s, lease over at t=330.9 s, `nil 0` at t=331 s; the SA-11 fired 4 more missiles up to t=347 s, still `nil 0` at each reading to t=373 s |
| 3. The cost | passed | see the table below: under 2 ms a call, at the cap too |
| 5. A detected convoy's wreck stays | passed | see below |

### The cost of `liveWeapons` in DCS

100 calls in a row, `os.clock`, no player, 28 to 33 AI aircraft in flight, 16 Smerch and 16 MLRS firing.

| Weapons in flight | One call |
|---|---|
| 10 missiles | 0.11 ms |
| 25 rockets | 0.28 ms |
| 62 rockets | 0.73 ms |
| 100 rockets (the cap), 7 readings | 0.80 to 1.97 ms |

It is called once a second, so 2 ms a second at most.
That is 3 to 4 times the mocks' figure, and close to the limit of 2 ms: do not raise `veafLive.SHOTS.max_in_flight`.

### The convoy's wrecks

Two red convoys, `Taftanaz - Afrin` and `Aleppo - Minakh`.
A blue AI aircraft passed 700 m above the first one only; three blue AI Abrams then fired at each.

| Convoy | Detected | Losses | `detected` in `missionLosses` and `sitacLosses` |
|---|---|---|---|
| flown over | t=220 s to 840 s (`convoy [Taftanaz - Afrin assault] detected by overflight`) | 5, t=270 to 356 s | `true` for all |
| not flown over | never | 3, t=255 to 376 s | `false` for all |

The last reading was at t=963 s, 12 min 23 s after the pass and 2 min after the detection had ended.
The flown-over convoy was no longer detected, and its five wrecks still said `detected=true`; the other's three still said `false`.

Only a player's pass detects a convoy, and nobody was on the server: `coalition.getPlayers` was replaced during the pass, to return that AI aircraft, and put back before the first shot.
The rest of the code ran unchanged.

**Found on the way, older than this lot:** the flown-over convoy lost a sixth vehicle, a KrAZ truck, and it left no wreck.
In contact, `veafGroundAI` splits the trucks into a new group, under new names; the campaign learns a vehicle's name when it next reads the convoy.
The truck died within a second of the split, before that reading, and DCS no longer says a dead vehicle's group.
It is in the known limitations (`convoy-truck-killed-as-it-splits-leaves-no-wreck`).
