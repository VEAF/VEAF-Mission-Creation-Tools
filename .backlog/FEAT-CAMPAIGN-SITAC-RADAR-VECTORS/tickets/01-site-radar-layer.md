# 01 — The « Radar » switch: heading, speed vector, trail, data block

Status: ⬜ ready

In `VEAF/website-2026`, on the campaign map, while real time is on:
1. A « Radar » switch in the toolbar, off by default, hidden when real time is off; its state and the vector length (30 s, 1 min, 2 min) kept in the browser.
2. On, each aircraft of the live table: icon rotated by `heading`; a speed vector from its position to the point `speed × length` ahead along `heading`; a trail of its positions over the last 60 s, kept per unit name and dropped when the unit leaves the feed; a data block (callsign or type, altitude in hundreds of feet, ground speed in knots).
3. Off, nothing changes from today's drawing.

Done when: on a live mission, the game master switches Radar on and sees each aircraft's vector and trail follow it; switching real time off removes the switch and the drawing; the site's tests cover the vector end point and the trail pruning.
