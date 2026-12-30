# 03 — A zone to spare is a constraint

Status: ✅ done
Type: fix

A `spare` was announced as met at the first beat and ticked all along; a mission with nothing else was won at once.

- It is no longer announced; the situation report shows `[-]` until the mission is over, then `[x]` or `[!]`.
- `evaluate` never gives a victory without another objective met.
- `campaign validate` refuses a list of `spare` only (`objectives_only_spare`).

Unchanged: the state keeps `met` for an untouched zone, so the result file and the saves stay the same.
