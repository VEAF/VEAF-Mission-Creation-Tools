# 04 — Deployment and the in-game check

Status: ✅ done — shipped, not checked in game; closed 2026-12-30 (David: production is the test), what to look for is in [untested-in-production](../../../docs/agents/untested-in-production.md)

In this order:

1. Deploy the bot.
2. Restart DCS on every server: the hook's Lua is read at DCS's start only. A restart made before step 1 loads the old hook again.
3. Build and publish the missions with the new VMCT scripts.
4. Deploy the website and run its migration (`scripts/upgrade.sh`). No new route in the Caddy allowlist.

Then, on an Open Training server, as a controller:

1. Pick red: the map shows the red picture.
2. Run a smoke at a point: the menu says it is done, and the smoke is there.
3. Add a note: it shows on the F10 map of that side at once, and not on the other's.
4. Restart the mission: at t+1 min of game time the note is back on the F10 map.
