# 02 — QRA without `enemy_coalitions` never takes off

Status: ✅ done

`enemy_coalitions` has no default: a QRA configured without it never triggers. The old doc promised the opposite coalition. `VeafQRACore:addRandomGroup` is broken too (its triplet is nested one level too deep).

Done when a QRA without `enemy_coalitions` reacts to the coalition opposite its own, and `addRandomGroup` works; both with tests.

## Done

A QRA with no enemy takes the other side at `start()`. `:addRandomGroup`, which spawned nothing either, draws its groups.
