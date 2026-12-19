# 08 — The in-game check

Status: ⏸ paused

On an instance of dcs.veaf.org nobody is flying, chosen with David, each step with its game-time deadline:

1. t+1 min: `live_situation` lists the player in the game master slot and the mission's groups.
2. t+3 min: `live_command` `_spawn convoy` from one town to another: the convoy appears and drives.
3. t+5 min: `live_command` `_destroy` on a garrison unit of a campaign mission: the state file written next shows the loss (ticket 05).
4. t+6 min: `live_message` to the blue coalition: the text shows for a blue slot, not for a red one.
5. t+7 min: `live_message` with a voice on 251 AM: heard in SRS on a blue slot (ticket 06).
6. t+8 min: the admin journal menu lists the five actions, and `dcs.log` has five `VEAF-LIVE` lines.

The demo mission gets its step (`tour/steps.yaml`) once this passes.
