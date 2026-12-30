# 10 — YAML shortcuts: nothing adds or checks the leading dash

Status: ✅ done

A shortcut's `name` must start with `-` (it is what the player types in a marker); the generator neither adds it nor warns. Six test `mission.yaml` (`test/veaf-tools/{demo-spotter-network,smoke-test-mission,spotter-network-dense,spotter-network-walkthrough,verify-mission-a,verify-mission-c}`) still carry the old invalid example `name: smoke` / `command: /_smoke` in a comment.

Done when `mission validate` warns on a shortcut name without its dash (or the generator adds it), and the six comments carry the working example of the shipped `mission.yaml`.

## Done

`mission validate` warns.
