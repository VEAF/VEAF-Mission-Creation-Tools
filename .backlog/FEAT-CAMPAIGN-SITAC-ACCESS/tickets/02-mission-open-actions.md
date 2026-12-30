# 02 — The mission takes an open website action at the base level

Status: ✅ done — shipped, not checked in game; closed 2026-12-30 (David: production is the test), what to look for is in [untested-in-production](../../../docs/agents/untested-in-production.md)

Repository: VMCT, `veafCampaignEconomy.websiteAction`.

## What

Today `websiteAction` refuses any request below `LEVEL_KNOWN_PILOT` (1), even a shop purchase that is open to every player in game.

- Accept a request at level 0: it runs what a player with no level runs in game, that is the open commands (the shop's purchases, open marker commands), and nothing secured.
- A secured command keeps its level check, through the same `veafCommands.executeAs` path as today.
- A request with no level, or a negative one, stays refused.

## Done when

- Tests (written first): level 0 buys a shop item; level 0 is refused a secured marker command; level 10 runs a `SENIOR_PILOT` command; level 90 runs everything; a missing level is refused.
- The website action's log line still names the user, his role and his level.
