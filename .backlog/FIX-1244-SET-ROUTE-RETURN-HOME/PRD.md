# FIX-1244-SET-ROUTE-RETURN-HOME — `set_route` tells an assistant that HOME, IP, TGT, HOME is allowed

Status: ✅ done

Issue #1244 (automated review of `develop` at `4ed7b93`): the MCP action `set_route` refused a plan that returns to its departure point (`HOME, IP, TGT, HOME`), which the build has accepted since `e2ea2f09`.

## Read (2026-12-03)

- The refusal itself was already lifted by `1983edb0` (lot FIX-AUDIT-FINDINGS-2026-11, ticket 04, security-audits#137, PR #1236): one name at one place lists its key twice, one name at two places is still refused. `test_a_return_to_the_departure_point_lists_its_key_twice` pins it, and the action's description says so.
- What #1244 still describes is left in two places: the schema of a point's `name` (`actions.py`) said "unique", and the action list of `doc/developer/mission-editing-mcp.md` / `.en.md` said "a repeated name refused". An assistant reading either renames the second HOME, the case #1244 warns against (two keys, a second entry in `waypoints:`).
- The build does not warn on a return to the departure point: `duplicate_cockpit_names` skips the same key listed twice, and `mission validate` with it. So `set_route` accepts it without a warning, aligned with the build; it keeps refusing one name at two places, since both would get the same key and the second would overwrite the first in `waypoints:`.

## Decided

David, 2026-12-03: option 1, `set_route` accepts the return to the departure point as the build does. One lot, one ticket, branch `fix/1244-set-route-return-to-departure`.

| # | Ticket |
|---|---|
| 01 | [The schema and the doc stop asking for unique names](tickets/01-schema-and-doc.md) |
