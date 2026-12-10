# 03 — The bot views let the aircraft through

Status: ⬜ ready

Repository: `VEAF/DCSServerBot`, campaign plugin (FEAT-CAMPAIGN-SITAC-UNITS ticket 02).

## What

1. The `advanced` view is a whitelist of keys per unit: add `altitude`, `heading` and `speed`, so a detected aircraft leaves with them. It still drops every `detected = false` unit.
2. The `full` view passes the aircraft as they are.
3. The `public` view still carries no `units`.

## Done when

- Plugin tests: a detected aircraft in `advanced` with its three new keys, an undetected one absent from `advanced` and present in `full`, nothing in `public`.
