# 02 — Light sweeps: Su-25 / L-39 with R-60M

Status: ⬜ ready
Type: feature

## Read

Rex's idea: when no dedicated fighter is up, now and then a Su-25 or an L-39 with R-60M takes off and tries to fight the A-10s or the helicopters.
The campaign's air flights are built from templates (`veafAircraftSpawn.roles`, `veafCampaignOps.lua`).

## To do

- A light-sweep flight: a chance, a cooldown and a price from the red stock; types and loadout (R-60M) in the shipped settings; it targets ground attackers and helicopters near a red zone.
- Settings in `dynamic_settings.py` and the shipped `campaign.yaml` with their comments.
- Tests first for the pure parts (when a sweep is due, what it costs); the fight itself is a flight check.
- Docs (FR and EN): the campaign page. CHANGELOG entry.

## Done when

A red light sweep takes off by chance when no fighter is up; with tests.

## Flight check

On the Campagne server: a Su-25 or L-39 comes at the A-10s now and then.
