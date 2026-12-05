# 01 — Staged convoy replaces the timer for a zone that supplies itself

Status: ⬜ ready
Type: feature

## Read

The PRD of the lot, decisions 4 and 5.
Code: `veafCampaignLogistics.dispatchDeliveries` (the `drives` test, `delivery.at`), `arriveDeliveries`, `followConvoyDelivery`, `bringBack`, `mustWait`; `veafCampaign.sendSupplyConvoy`, `convoyWorth`, `retireConvoy`; `VeafCampaignZone:structuresCenter`; the `network.isolated_seconds` path (also a timer, off by default). Messages go through `veaf.t` (FR + EN) as `campaign.network.arrived` does.

## To do (tests first, Lua: `poetry run test-lua`)

- When the delivery's source is the zone itself (a working factory or depot), or the `isolated_seconds` path applies, **do not use a timer**. Once the zone is calm and the delay of ticket 02 has elapsed:
  - spawn a **stationary convoy of trucks** next to the zone's buildings (`structuresCenter`), the vehicle types a supply convoy already uses (trucks, not the units carried: a SA-8 parked in the convoy would tell too much);
  - say it to the players' side, for both sides' deliveries: "Supply of [zone] in N minutes, convoy spotted" (FR + EN, no composition of the garrison);
  - **no F10 marker**;
  - after `network.staging_seconds` (new setting, default 120): remove the convoy without it reading as a loss, then reinforce through `bringBack` in proportion to the surviving vehicles (`convoyWorth`).
- All vehicles destroyed: the delivery is lost, `retryAt = now + hop_seconds`, as in `followConvoyDelivery`.
- At the end of the staging, if the zone lost a unit meanwhile (`mustWait`), wait for a new calm; the convoy stays in place, still a target.
- **The convoy must be hot.** A cold parked vehicle is hard to find in a targeting pod. Find how DCS keeps a stationary ground group's engines running (read how other VEAF code spawns ground groups, then DCS controller options/tasks); verify it can be measured on David's DCS if a bridge is available, otherwise state plainly that it is unverified and leave it as the flight check. Do not claim it works without that.
- A restart mid-staging: the delivery is paid back at the next load, like every delivery (the save already does it); no convoy is saved.
- The setting goes through every place the defaults live: `veafCampaign.lua` (`DYNAMIC_DEFAULTS.network`), `dynamic_settings.py`, the shipped `src/defaults/campaign-folder-persistent/campaign.yaml` and its comments, `doc/mission-maker/PERSISTENT_CAMPAIGN.md` and `.en.md`.

## Done when

On a campaign server a factory zone that supplies itself no longer gets units back without a visible convoy: the players read the message, find the convoy, and can destroy it; with tests.

## Flight check (with players, does not block)

Bomb the garrison of a factory zone and wait: the message arrives, the convoy appears next to the factory and shows in a targeting pod (hot), and the garrison returns two minutes later; destroy the convoy during the two minutes and the garrison stays down.
