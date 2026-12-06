# FIX-CAMPAIGN-MANPAD-KILL-REWARD — a destroyed MANPAD pays as infantry

Status: ✅ done — fix on the pull request of this lot

Flight check: destroy an Igla or Stinger team as a player: the sitac ranking counts one `SAM` and the kill pays `economy.kill_sam` (30 by default), not `kill_ground`.

## Problem

David, 2026-12-06: he destroyed an Igla SA-18S and saw "+5 credits". `veafCampaignEconomy.killStat` tests the `Infantry` attribute before `SAM related` / `Air Defence`, and a MANPAD shooter is both. It was ranked `Infantry`, paid `kill_ground` (10), half of it held until landing (`landing_share`): +5 on the spot.

The purchase price of a MANPAD was ruled out: a previous session measured 25 for the shooters.

## Measured, 2026-12-06 (`src/scripts/veaf/dcsUnits.lua`)

23 unit types carry `Infantry`. Of them, 8 also carry `SAM related` and `Air Defence`: the 4 shooters (`Igla manpad INS`, `SA-18 Igla manpad`, `SA-18 Igla-S manpad`, `Soldier stinger`, attribute `MANPADS`, also `IR Guided SAM`) and the 4 C2 posts (`SA-18 Igla comm`, `SA-18 Igla-S comm`, `Stinger comm`, `Stinger comm dsr`, attribute `MANPADS AUX`). The other 15 are riflemen and the like.

## What the lot does

- `killStat` ranks a unit carrying `MANPADS` or `MANPADS AUX` as `SAM`, before the `Infantry` test. The narrowest rule that covers the 8 types and spares the 15 others; no list of types to keep up.
- Both paths are covered: the unit still found by name, and the unit gone, read from the dead object or from its type's attributes.
- Pricing (`veafCampaign.lua`, `TYPE_PRICES`) is untouched. No second path ranks a kill: `veafCampaignOps.onKill` counts ground kills for the hunter without looking at attributes.

## Tickets

| # | Ticket | Status |
|---|---|---|
| [01](tickets/01-manpad-pays-as-a-sam.md) | A MANPAD kill ranks and pays as a `SAM` | ✅ |
