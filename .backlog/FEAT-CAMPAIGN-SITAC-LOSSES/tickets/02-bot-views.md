# 02 — The bot views filter the losses

Status: ⬜ ready

Repository: `VEAF/DCSServerBot`, campaign plugin.

## What

1. `public`: no `losses`.
2. `advanced`: `losses` as a whitelist of keys per entry, without the `detected = false` ones, and without the `detected` key itself.
3. `full`: `losses` as they are.

## Done when

- Plugin tests for the three views, as for `units`.
