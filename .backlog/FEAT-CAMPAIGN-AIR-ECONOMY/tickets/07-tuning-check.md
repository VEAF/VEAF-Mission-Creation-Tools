# 07 — Tuning and the in-game check

Status: 🔄 in-progress

Repository: VMCT; the Campagne server (Oronte).

## What

1. Before the deploy: a simulation of an evening from the current Oronte save (zones and airbases each side holds), with the defaults, written in this ticket: air made per hour per side, CAP affordable, when red would concentrate. Tune `air.per_base_per_hour`, `air.start`, `air.stock_max` from it.
2. After the deploy, the in-game check, each step with its game-time deadline:
   1. `CAMPAIGN STATUS` in `dcs.log` shows both stocks for both sides within 5 min of the mission start.
   2. Two players' fighters up near the front: red puts up as many CAP as its air stock pays within 10 min.
   3. Destroy or take a red airbase: red's air production in the next `CAMPAIGN STATUS` drops by its share.
   4. With red's air stock low (lower it through the game master if need be): the `[CAMPAIGN DECISION]` concentration line within 5 min, its CAP over the priority base, the base marked on the game master's SITAC.
3. Write the measurements here, value and date, and any DCS surprise in `known-limitations.yaml`.
