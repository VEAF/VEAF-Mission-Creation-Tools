# 01 — The level outlives the marker

Status: ✅ done

Type: fix

`veafSecurity.scheduleForAuthor` schedules a marker's later command at the level its author had when he dropped it.
The three places that put a marker's command off use it: the alias delay (`!600`), `delayed`, and each step of `repeat`.

## Done when

- A VEAF pilot's `-armor!600`, `-armor, delayed 600` and `-armor, repeat 3, delay 300` run at each date.
- An unknown player's are still refused.
- The level is taken back after each call, even when the command raises.

Tests: `TestDelayedMarkerLevel` in `test/lua/test_veafShortcuts_delayed.lua`.
