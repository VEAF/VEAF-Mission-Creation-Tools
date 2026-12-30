# 02 — The supply network is searched once per change

Status: ✅ done
Type: fix

A factory's map label names the zones it feeds, which ran the whole shortest-path search twice per factory at every beat.

- `supplyDelays` keeps its answer per side, and computes it again only when an owner, the buildings standing or an empty store changed.
- Filling the depots a factory reaches is a side effect of that function: it still happens at every call.
- `draw` computes the label's suffix once for both sides.
