# FIX-CAMPAIGN-POSITIONS-AND-SPARE — live positions, one network search, a `spare` that never wins

Status: ✅ done

Origin: three defects found by an automatic code review, [#1568](https://github.com/VEAF/veaf-mission-creation-tools/issues/1568), [#1569](https://github.com/VEAF/veaf-mission-creation-tools/issues/1569) and [#1570](https://github.com/VEAF/veaf-mission-creation-tools/issues/1570). The lot was approved on 2026-12-30.

## Tickets

| # | Ticket | Status |
|---|---|---|
| 01 | [A garrison vehicle is read where it is](tickets/01-live-positions.md) | ✅ |
| 02 | [The supply network is searched once per change](tickets/02-one-network-search.md) | ✅ |
| 03 | [A zone to spare is a constraint](tickets/03-spare-is-a-constraint.md) | ✅ |

One branch, one PR. Tested on the Lua mocks, not in DCS: see [untested-in-production](../../docs/agents/untested-in-production.md).

A running campaign's save does not change and loads as it is.
