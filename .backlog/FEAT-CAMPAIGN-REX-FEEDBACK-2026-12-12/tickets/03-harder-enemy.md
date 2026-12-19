# 03 — A harder enemy: Tor M2, Pantsir, fighters that bother

Status: ✅ done (in-game check below)

Rex, 2026-12-12: « encore un poil trop simple comparé à Foothold, Tor M2 et Pantsir manquants surtout, les avions ennemis ne sont pas trop embêtants quand ils sont là, comparé à Foothold ».

1. **Air defence**: list the red air defence groups the Oronte campaign places (FEAT-CAMPAIGN-AIR-DEFENCE-VARIETY decides them) and whether a Tor M2 or a Pantsir (`Tor 9A331`, `2S6 Tunguska`, Pantsir if DCS has it without a mod) can appear. Propose where they would go (key zones, airfields) and their cost in the economy.
2. **Enemy aircraft**: compare with Foothold what makes its fighters a threat (count, weapons, reaction time, tactics: `.backlog/FEAT-DYNAMIC-CAMPAIGN/foothold-analysis/`), and propose the settings to change.

Done when: a short comparison table and the proposed settings are in the PRD for David to choose; the chosen ones are done with their tests.

## Findings (2026-12-13)

### Air defence

The Tor M2 and the Pantsir S1 already exist (FEAT-CAMPAIGN-AIR-DEFENCE-VARIETY 01, Currenthill Assets Pack, shipped with DCS), but only at **defence level 5**: the generated red level 5 holds a `Tor 9A331` and a `2S6 Tunguska`, each drawn as itself or its newer version.
Oronte's outposts are size class `outpost`, defence 3 (2 to 4 after the dice): Strela-1, Strela-10, Shilka, HQ-7, never a Tor.

The `[CAMPAIGN AIRDEF]` lines of the Campagne server, 2026-12-13 15:12 UTC:

| Zone | Class | Missile air defence |
|---|---|---|
| Hama | airfield, long range | **Tor M2**, Osa, Tunguska, Strela-10, HQ-7, SA-5 |
| Abu al-Duhur | airfield | **Pantsir ×3**, Tor, Osa, Tunguska, Strela-10 ×4 |
| Kuweires | airfield | **Pantsir**, Tor, Osa, Strela-10 ×2, HQ-7 |
| Aleppo | airfield, medium range | Tor ×2, Tunguska, Osa, Strela-10 ×3, SA-6 |
| Al-Safira, Jisr al-Shughur, Saraqib | outpost | HQ-7, Strela-10, Strela-1 |
| Taftanaz, Idlib | outpost | Strela-10, Strela-1 |

The zones a player attacks first, on the front, are the outposts: Rex never met a Tor M2 nor a Pantsir there.

### Enemy aircraft

The `dcs.log` of 2026-12-12 (19:00-22:00 UTC) shows **one** red CAP all evening: two MiG-29A from Hama at 21:11.
One of them shot down an F-15E at 3 km with an R-60; the other fired an R-73; Rex's other F-15E shot both down at 21:28-21:29, from 30 km.
Neither fired its R-27R, a semi-active missile the AI must guide with its radar to the hit.
The rest of the evening red could not pay a CAP: its stock stayed between 99 and 161 points, at `+60/h`, against a reserve of 100 and a CAP at 60. That evening was the end of mission 1 (red held 2 zones, then 1): a side near defeat has no stock, which is expected, and is not changed here.

| | Foothold (medium) | VMCT before | VMCT now |
|---|---|---|---|
| Red CAP for 1 / 2 / 3 enemy players | 2 / 3 / 4 groups (`CapDifficulty`) | 1 / 1 / 2 flights (`cap_per_players` 2) | 1 / 2 / 3 flights (`cap_per_players` 1) |
| Red CAP aircraft (modern) | MiG-29S, R-77 (`RED_MIG29S_CAP_R77`) | MiG-29A, R-27R ×2, R-73 ×2, R-60M ×2 | MiG-29S, R-77 ×4, R-73 ×2 |
| AI skill | red `AiPlaneSkill` (config), blue `Excellent` | `High` | `Excellent` (`air.skill`) |
| CAP engagement | `EngageTargets` 30-45 NM around its orbit | 40 km circle plus 30 km commit (`CAP_COMMIT_MARGIN`) | unchanged |
| Takes off under a player | no (`BluePlaneIsNear`) | no since ticket 02 (10 km) | unchanged |

## Decisions

Taken as recommendations (David asked to go through the lot without confirming again); each is a setting a campaign can set back.

1. **A point defence in every red garrison**: `dynamic.garrison.point_defense`, `{ red: 1, blue: 0 }` by default, adds that many launchers that track and fire alone to every drawn garrison: Tor M2 or Pantsir S1 in the modern era (one chance in two each), Osa in the cold war, nothing in WW2; Roland for blue. Not added to a declared garrison (`garrison_list`) nor to the token garrison of a side whose reserve is empty. Cost: the launcher is a garrison unit like the others, taken from the side's air defence reserve and paid when the zone is rebuilt. A level change of the size classes was weighed and not taken: `veafCasMission`'s levels serve the Open Trainings' CAS missions too, and level 4 holds no Tor either.
2. **Red's default CAP is Foothold's**: MiG-29S, `R-77*4,R-73*2,Fuel-1500` (`DEFAULT_AIR`); a `COLD_WAR` campaign keeps the MiG-29A with R-27R (`ERA_AIR`), the R-77 being of the 1990s. Oronte declares no `air` block and takes it at its next build.
3. **One CAP per enemy fighter**: `air.cap_per_players` 2 → 1, still at most `max_flights` (6). Ticket 02's 10 km rule makes the campaign a bit easier; this makes up for it and more.
4. **AI pilots at `Excellent`**: new `air.skill`, used by every aeroplane `veafCampaignOps.spawnFlight` spawns (the AI's CAP, strikes, raids, sweeps and Hunter, and the flights the players buy in the shop); was `High`, written in the code. The supply helicopters stay `High`.

Also fixed: the French *Situation* line said « colonne d'assaut rouge » with « rouge » read as the side's masculine name; it now says « colonne d'assaut du camp rouge », as the website.

Not done, for David if he wants it: red's economy near the end of a mission (the CAP it could not pay on 2026-12-12) is untouched; the *budget per hour* constraint of the PRD applies to the new automatic sorties of tickets 04, 05 and 07, not to the existing CAP.

Tests: `TestVeafCampaignPointDefense`, `TestVeafCampaignDraw` (point defence per side, token garrison, size class untouched), `TestVeafCampaignCompose` (`test_veafCampaign.lua`); `TestCampaignAir` (one CAP per player, `Excellent`, `air.skill`, `test_veafCampaignLive.lua`); the French line (`test_veafCampaignV15.lua`); `TestTheAircraft` and `TestTheDynamicBlock` (`test_campaign_persistent.py`).

## In-game check

On the Campagne server after the next release and an Oronte rebuild (or locally through the bridge), deadline **20 min of game time** after a fighter player takes off:

1. Within 10 min of the mission start, the `[CAMPAIGN AIRDEF]` lines show a `CHAP_TorM2` or a `CHAP_PantsirS1` in every red zone that was drawn again (a zone retaken, or a new campaign). A zone kept from the save keeps its old garrison until it is redrawn: that is expected.
2. One player in an F-15C or F-15E takes off: within 20 min, `dcs.log` shows `red sends a CAP` and `red cap flight ... leaves` with a `MiG-29S`, and the flight's units in Tacview carry R-77.
3. With two fighter players up, two red CAP flights are up at once (unless `red cannot pay a CAP` is logged: then read the stock in the `[CAMPAIGN STATUS]` line).

Past 20 min with no CAP up, stop, and read the `[CAMPAIGN DECISION]` lines about the CAP: a refusal (stock, air defence, no airfield) names its cause.
