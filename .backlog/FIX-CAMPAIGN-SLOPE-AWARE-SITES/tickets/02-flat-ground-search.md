# 02 — Measure the slope at the candidate point and move the site to flat ground

Status: 🚫 won't fix (the slope is not shown to block a site; reopen with a real case)

Wherever ticket 01 found a placement point for a SAM or artillery site, measure the slope before placing: `land.getHeight` at the centre and at four points around it, at a radius that covers the site. If the slope is above the tolerance of the type (ticket 01), search the neighbourhood, within a limited radius, for the nearest flat point and place the site there. If none exists, keep the original point and write a warning in the log, so a mission is never blocked by this.

Read `docs/agents/dcs-coordinates.md` first: in the runtime API `y` is the altitude and `z` the north axis.

Test: Lua tests with a faked `land.getHeight` — a slope (the site moves), a plateau (the site stays), a hill with no flat ground in range (the site stays and the warning is logged). One test per placement point from ticket 01.

Done when: the IRIS-T SLM bought or garrisoned on the waypoint 9 slope is placed on flat ground and deploys, checked in game; `CHANGELOG.md` and the campaign page in `doc/` (FR and EN) say that sites avoid slopes.
