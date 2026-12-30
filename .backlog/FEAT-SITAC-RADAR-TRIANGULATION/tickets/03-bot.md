# 03 — The bot

Status: ⏸ paused — with the lot (David, 2026-12-30)
Type: feature
Needs: 02

Plugin `campaign` of `VEAF/DCSServerBot`: the live feed takes the fixes and gives each reader his side's, the game master both, with the same rule as the weapons in flight.
The fields go through a list: one added later by the mission stays home.
The plugin's `README.md` describes them. No new route, so nothing to add to Caddy.

The answer always carries all the current fixes, never only what changed: a reloaded page has them at its first read (PRD, D13). A bot that restarted asks the mission for them, as it does for the airfields.

Done when: tests cover a first read that gets everything, each view and each side, an unknown field dropped, and a mission that sends no fix.
