# 02 — QRA without `enemy_coalitions` never takes off

Status: ⬜ ready

`enemy_coalitions` has no default: a QRA configured without it never triggers. The old doc promised the opposite coalition. `VeafQRACore:addRandomGroup` is broken too (its triplet is nested one level too deep).

Done when a QRA without `enemy_coalitions` reacts to the coalition opposite its own, and `addRandomGroup` works; both with tests.
