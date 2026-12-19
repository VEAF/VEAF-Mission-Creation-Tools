# 02 — The bot views filter the losses

Status: ✅ done (merged and deployed; in-game check in the PRD)

Repository: `VEAF/DCSServerBot`, campaign plugin.

## What

1. `public`: no `losses`.
2. `advanced`: `losses` as a whitelist of keys per entry, without the `detected = false` ones, and without the `detected` key itself. `time` (PRD decision 4) is in the whitelist.
3. `full`: `losses` as they are.

## Done when

- Plugin tests for the three views, as for `units`.
