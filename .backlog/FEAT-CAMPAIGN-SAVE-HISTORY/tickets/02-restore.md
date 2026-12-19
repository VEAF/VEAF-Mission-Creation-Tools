# 02 — Restore

Status: ✅ done (merged and deployed; in-game check in the PRD)

## What

1. A bot route the website calls: restore copy X of campaign C, with the caller's role (game master or admin) and, for an admin, whether to warn the players first.
2. Rule: a game master's restore is refused while a player is connected; an admin's goes ahead.
3. Warning (admin option): a DCS text message to all, a Discord message on the campaign channel, and the same message repeated on the guard frequencies through the SRS gateway; then the restore after a delay (2 minutes by default, configurable).
4. Restore: copy the current state as « before restore » (keep the last 5), stop the mission, write the chosen copy into **both** slots (and the scenery file when it exists), drop the cached copy, start the mission.
5. Log each restore (who, when, which copy, warned or not) where the admin page can read it.

## Done when

- Tests: role rule, before-restore rotation (5), both slots written, failure at each step leaves the before-restore copy and a readable state.
- On the Campagne server: a restore of a copy one hour old puts the zones back as they were (checked on the website map), and the before-restore copy restores the present.
