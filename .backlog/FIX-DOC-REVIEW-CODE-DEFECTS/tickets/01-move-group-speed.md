# 01 — `_move group`: speed in knots, altitude for aircraft

Status: ✅ done

The help of `_move group` says the speed is in knots, but `veaf.moveGroupTo` passes it raw to DCS, which reads m/s (`speed 20` = 39 kt). An aircraft moved without `alt` is sent to -1 m BARO.

Done when the speed is converted from knots and an aircraft with no `alt` keeps its altitude, or the help says m/s and `alt` is required for aircraft (David decides which).

## Done

Chosen on 2026-12-30, the option existing missions already live with: the speed stays in m/s and the help says so; an aircraft with no `alt` keeps its altitude, and any other group gets 0.
