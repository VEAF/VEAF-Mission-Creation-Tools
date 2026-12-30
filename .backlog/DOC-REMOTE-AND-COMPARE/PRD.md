# DOC-REMOTE-AND-COMPARE — the last two subjects the 2023 documentation issues asked for

Status: ✅ done

Origin: the documentation issues of 2023 (VEAF/documentation #4 to #7), read again on 2026-12-30 against v6. Everything they list has a page, except two subjects.

- **Remote access**: `veafRemote` was named in several pages and described in none. No page said which chat commands exist, nor how to add one.
- **Lua normalizer**: the v5 tool is gone. `mission extract` does its job for a mission, and no page said so.

Hound Elint, also in the list, is no longer shipped: nothing to document.

## Measured on 2026-12-30

One mission (Falklands Open Training) and a copy of it with every table's keys shuffled: a direct comparison of the two `mission` files gives 64,801 lines, and the two folders `mission extract` writes are identical.

## Tickets

| # | Ticket | Status |
|---|---|---|
| 01 | [The `veafRemote` page and the comparison section](tickets/01-pages.md) | ✅ |

The defect found on the way is [FIX-DOC-REVIEW-CODE-DEFECTS ticket 13](../FIX-DOC-REVIEW-CODE-DEFECTS/tickets/13-carrier-remote-name-pattern.md).
