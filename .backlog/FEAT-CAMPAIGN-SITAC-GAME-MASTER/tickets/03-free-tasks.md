# 03 — Free tasks: a group or point target, a written text

Status: ✅ done — shipped, not checked in game; closed 2026-12-30 (David: production is the test), what to look for is in [untested-in-production](../../../docs/agents/untested-in-production.md)

A `free` task carries the game master's text, and a target: a group (named in the marker, or the nearest group to the marker) or the marker's point.
With a group target, the task is done when the group no longer exists or has no unit left; otherwise it stays open until the game master closes it (ticket 01).
Its F10 mark sits on the group's position (moved with it at each board pass) or on the point.

Done when: unit tests cover a group target closed by its destruction, a point target closed by hand, and the mark following a moving group.
