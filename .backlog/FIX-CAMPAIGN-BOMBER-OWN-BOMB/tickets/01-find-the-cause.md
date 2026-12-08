# 01 — Find why the B-1B flies into its own GBU-38

Status: ⬜ ready
Type: measurement (David's DCS, through the bridge) then code

Read the bomber's track around its releases (position, heading, vertical speed every second from the first release), and the weapon's, to see which of the PRD's leads holds. Set the deadline in game time before launching the raid (personal workflow rule), and compare each reading with the one before.

Done when: the cause is measured and written in the PRD, the role changed with its Lua test if the cause is ours, or a `known-limitations.yaml` entry if it is DCS's.
