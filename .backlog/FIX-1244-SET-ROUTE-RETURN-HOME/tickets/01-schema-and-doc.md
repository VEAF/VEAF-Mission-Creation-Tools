# 01 — The schema and the doc stop asking for unique names

Status: ✅ done
Type: fix

## To do

- First, a failing test (`test/python/veaf_mission_mcp/test_set_route.py`): the catalogue's description of a point's `name` does not say "unique" and names the return to the departure point.
- `actions.py`: the `name` property describes the repetition at the same place, and its refusal at another place.
- `doc/developer/mission-editing-mcp.md` and `.en.md`: the `set_route` entry says the same.
- CHANGELOG entry.

## Done when

Nothing an assistant reads about `set_route` tells it to rename the second HOME of `HOME, IP, TGT, HOME`; with a test.
