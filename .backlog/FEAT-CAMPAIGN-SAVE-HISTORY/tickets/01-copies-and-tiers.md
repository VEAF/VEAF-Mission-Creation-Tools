# 01 — Copies after each complete save, tiers, dedupe, summary, written to the Storage Box

Status: ✅ done (merged and deployed; in-game check in the PRD)

## What

1. In the bot's `campaign` plugin: when a new **complete** save is read (newest slot with its keyword), take a compressed copy of the state (and of the scenery file once FEAT-CAMPAIGN-SCENERY-SAVE exists).
2. Skip it when identical to the previous copy (hash).
3. Write it with a JSON summary (real date and time, mission time, mission name, zones per side, resources and stock per side, losses since the previous copy if cheap) under `<share>/cdn/campaign-saves/<campaign>/`, never under `cdn/public`.
4. Thin out by tiers after each copy: current hour 10 (one per 6 min), last 12 hours 11 (one per hour), last 30 days 30 (one per day); keep the newest copy of each slot. « Before restore » copies are outside the tiers (ticket 02).
5. The share path and its credentials come from the bot's configuration, never from the repository. A share that cannot be reached logs one warning and retries at the next save; the campaign is never slowed down.

## Done when

- Tests: tiers over a simulated week of saves (counts and spacing exact), dedupe, summary content, share unreachable.
- On the Campagne server: copies appear on the share while the mission runs, none while it is paused.
