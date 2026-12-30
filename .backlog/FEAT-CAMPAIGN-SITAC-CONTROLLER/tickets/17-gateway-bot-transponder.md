# 03 — The gateway and the bot serve the transponder and the IDENT

Status: ✅ done — shipped, not checked in game; closed 2026-12-30 (David: production is the test), what to look for is in [untested-in-production](../../../docs/agents/untested-in-production.md)
Type: feature
Repositories: `VEAF/VEAF-SRS-Gateway`, `VEAF/DCSServerBot` (campaign plugin)

Replaces ticket 14.
Stops if ticket 15 found that SRS does not publish the IFF.

## What

1. The gateway keeps each SRS client's transponder from the sync messages: modes 1 to 4, the IDENT state, and the DCS unit if ticket 15 found it.
2. The bot joins them to the matching player of the live table: by DCS unit when known, else by player name (exact, then case and edge spaces ignored).
3. The live table entry gains `iff: {mode1, mode2, mode3, mode4, ident}`, for the views the controller and the game master get; the `public` view never carries it.

## Done when

A pilot who sets mode 3 to 4201 in SRS shows `mode3: 4201` in the live table within a few seconds, and `ident: true` while he presses IDENT; tests of the gateway and the plugin cover both, and an SRS client with no DCS unit.
