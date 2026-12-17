# 01 — The mission

Status: 🧑 waiting-human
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
- **What it does not cover:** the mocks are not DCS. It counts our Lua, not the time DCS takes to answer the 700 calls. `DCS-SESSION-TODO.md` R65 measures that.
