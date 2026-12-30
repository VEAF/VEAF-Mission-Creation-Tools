# 02 — Documentation, rebuild of the campaign, check in game

Status: ✅ done — shipped, not checked in game; closed 2026-12-30 (David: production is the test), what to look for is in [untested-in-production](../../../docs/agents/untested-in-production.md)
Type: docs, deploy

Step 1 (documentation) is done; steps 2 and 3 remain.

1. `PERSISTENT_CAMPAIGN` (`#intel`, the settings table, the « detected » level), `persistent-campaign/pilot-guide`, `how-it-works` and `site-map`, in French and in English: a low pass detects a convoy for ten minutes.
   The pages that describe the « Tâches » menu say it lists the enemy convoys (ticket 03).
2. Rebuild and publish the campaign mission, then restart it **only when its server is empty**.
3. In game, deadline 15 minutes of mission time: fly within 3 km of an enemy convoy under 1,500 m; its vehicles appear in the Pilot view in less than a minute, move, and disappear ten minutes after the last pass.
   The « Tâches » menu shows the login line before the pass, and the vehicles and position after it.
