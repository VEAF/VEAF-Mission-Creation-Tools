# 07 — Tuning and the in-game check

Status: ✅ done — shipped, not checked in game; closed 2026-12-30 (David: production is the test), what to look for is in [untested-in-production](../../../docs/agents/untested-in-production.md)

Repository: VMCT; the Campagne server (Oronte).

## What

1. Before the deploy: a simulation of an evening from the current Oronte save (zones and airbases each side holds), with the defaults, written in this ticket: air made per hour per side, CAP affordable, when red would concentrate. Tune `air.per_base_per_hour`, `air.start`, `air.stock_max` from it.
2. After the deploy, the in-game check, each step with its game-time deadline:
   1. `CAMPAIGN STATUS` in `dcs.log` shows both stocks for both sides within 5 min of the mission start.
   2. Two players' fighters up near the front: red puts up as many CAP as its air stock pays within 10 min.
   3. Destroy or take a red airbase: red's air production in the next `CAMPAIGN STATUS` drops by its share.
   4. With red's air stock low (lower it through the game master if need be): the `[CAMPAIGN DECISION]` concentration line within 5 min, its CAP over the priority base, the base marked on the game master's SITAC.
3. Write the measurements here, value and date, and any DCS surprise in `known-limitations.yaml`.

## Step 1 — the simulation (2026-12-14)

**Source**: the Campagne server's `dcs.log` of 2026-12-13, 15:27–15:31 UTC: red holds 10 zones, 6 of them airbases (Taftanaz, Aleppo, Kuweires, Abu al-Duhur, Bassel Al-Assad, Hama); blue holds 8, 4 airbases; ground stocks 1 064 (blue) and 861 (red), +240/h each; red spent 6 flights (500) and a convoy (34) in 45 min.
**Command**: `poetry run campaign-sim air 3 3` (3 h of play, 3 seeds, the median run; a flight lives 20 min; the players' fighters stand for the opposition level, one red CAP per fighter).

Red's air economy with the shipped defaults (`per_base_per_hour` 120, `concentrate_horizon_minutes` 15, start and ceiling computed):

| Red holds | Fighters | Makes /h | Spends /h | Short of CAP | Concentrated | On |
|---|---|---|---|---|---|---|
| 6 bases (the save) | 1 | 720 | 653 | 0% | 0% | — |
| 6 bases | 3 | 720 | 680 | 0% | 0% | — |
| 6 bases | 6 | 720 | 670 | 99% | 97% from 0 h 00 | Taftanaz |
| 3 bases (Taftanaz, Aleppo, Kuweires taken) | 1 | 360 | 366 | 0% | 0% | — |
| 3 bases | 3 | 360 | 380 | 99% | 97% from 0 h 01 | Abu al-Duhur |
| 3 bases | 6 | 360 | 320 | 100% | 98% from 0 h 00 | Abu al-Duhur |
| 1 base (Hama left) | 1 | 120 | 160 | 34% | 73% from 0 h 40 | Hama |
| 1 base | 3 | 120 | 160 | 89% | 99% from 0 h 00 | Hama |
| 1 base | 6 | 120 | 160 | 100% | 100% from 0 h 00 | Hama |

Read: the intact red of the save keeps one CAP per fighter up to three fighters and concentrates only against six; with half its bases it holds one fighter and concentrates against three; reduced to Hama it concentrates against a single fighter after 40 minutes. That is the gradient the PRD asks for: the more bases the players take, the weaker the answer.

**Values chosen, and where they leave the PRD:**

- `air.per_base_per_hour` **120**, as recommended: 6 bases make 720/h, about what red spent in the air on the server (500 in 45 min, 667/h).
- `air.concentrate_horizon_minutes` **15**, not 30. At 30, red with half its bases against three fighters was short of CAP 95% of the time and never concentrated: the horizon promised production it could not turn into CAP in time. At 0, the intact red concentrated 54% of the time against three fighters.
- **The reserve counts in the entry test.** The PRD compared the CAP price with the air stock; but no sortie may take the stock below the reserve, so the stock never went under it and the test never fired. The test is now *price > stock − reserve + horizon production*, and the exit *stock ≥ price + reserve*.
- `air.start` left out = **the reserve plus the dearest of two CAP and the SEAD**, not "2 CAP": two CAP alone (120) sat under the reserve plus a CAP and paid nothing, and on Oronte a SEAD costs 200: red could not answer the players' first SAM (the economy simulator's SEAD test failed). Red starts at 300.
- `air.stock_max` left out = **the reserve plus the dearest of three CAP and a whole raid**, not "3 CAP": a raid package (bomber, BARCAP, SEAD: 360 on Oronte) costs more than three CAP (180), and no raid would ever have flown. Red's ceiling is 460.
- **The friendly CAP's hourly budget** (`resources.auto_share`, 25%) is taken on the air stock **plus an hour of air production**: 25% of a 220 start was 55, under the price of one CAP (60), and the friendly CAP never went up.
- **The stocks stay `veafCampaignLogistics.stocks` (ground) beside a new `airStocks`**, not one `{ air, ground }` table per side: every reader of `stocks` (status, sitac, save, network, tests) keeps working, and the pool is a last, optional argument (`"air"`, nil for ground) of `stock`, `canPay`, `pay` and `credit`.
- An airbase with no building of its own cannot be "destroyed", only taken; one with buildings makes by the share standing, as a factory.

Step 2, the in-game check, waits for the deploy.
