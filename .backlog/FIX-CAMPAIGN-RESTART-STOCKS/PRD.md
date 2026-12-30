# FIX-CAMPAIGN-RESTART-STOCKS — a restart keeps a campaign's stocks right

Status: ✅ done

Origin: two defects found by an automatic code review, [#1566](https://github.com/VEAF/veaf-mission-creation-tools/issues/1566) and [#1567](https://github.com/VEAF/veaf-mission-creation-tools/issues/1567). The lot was approved on 2026-12-30.

## Tickets

| # | Ticket | Status |
|---|---|---|
| 01 | [A supply convoy is paid back once](tickets/01-supply-convoy-paid-once.md) | ✅ |
| 02 | [The weapons aboard go back to their warehouse](tickets/02-weapons-aboard.md) | ✅ |

One branch, one PR. Tested on the Lua mocks, not in DCS: see [untested-in-production](../../docs/agents/untested-in-production.md).

## Saves written by an earlier version

They load without a loss and without a reset; the format does not change.
Their supply convoys have no `kind`, and are recognised by the name `sendSupplyConvoy` gives.
What an earlier restart already lost or gave twice is not in the save, and is not corrected.
