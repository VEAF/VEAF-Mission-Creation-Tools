# 09 — welcome message: carrier heading and once per slot

Status: ✅ done

The welcome message says the carrier's heading is true, but `veaf.getHeading(unit, true)` skips the true-north correction: it is a grid heading. The code comment (~l.2152) says the message comes once per slot; the code keeps the unit name for the whole mission.

Done when the heading is true (or labelled grid), and the once-per-slot rule is what the code does or what the comment says (David decides).

## Done

Chosen on 2026-12-30: the heading is the true one, in the welcome message and in the carrier report (its BRC too), and the message still comes once per slot and per mission.
