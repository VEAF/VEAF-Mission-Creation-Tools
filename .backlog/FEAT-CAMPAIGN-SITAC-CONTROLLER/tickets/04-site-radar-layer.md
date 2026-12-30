# 01 — The « Radar » switch: heading, speed vector, trail

Status: ✅ done — shipped, not checked in game; closed 2026-12-30 (David: production is the test), what to look for is in [untested-in-production](../../../docs/agents/untested-in-production.md)

In `VEAF/website-2026`, on the campaign map, while real time is on:
1. A « Radar » switch in the toolbar, off by default, hidden when real time is off; its state, the vector length (30 s, 1 min, 2 min), the vector's minute marks (on or off) and the trail's length (up to 5 min) and interval kept in the browser.
2. On, each aircraft of the live table: icon rotated by `heading`; a speed vector from its position to the point `speed × length` ahead along `heading`; a trail of its positions over the set length (60 s by default), kept per unit name and dropped when the unit leaves the feed; its data block (ticket 05).
3. Off, nothing changes from today's drawing.

Done when: on a live mission, the game master switches Radar on and sees each aircraft's vector and trail follow it; switching real time off removes the switch and the drawing; the site's tests cover the vector end point and the trail pruning.
