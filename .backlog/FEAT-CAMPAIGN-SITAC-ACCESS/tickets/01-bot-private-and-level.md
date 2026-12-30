# 01 — The bot says whether a campaign is private, and computes a Discord id's level

Status: ✅ done — shipped, not checked in game; closed 2026-12-30 (David: production is the test), what to look for is in [untested-in-production](../../../docs/agents/untested-in-production.md)

Repository: `VEAF/DCSServerBot` (base `veaf-3.0.5`), plugins `campaign` and `veafpilots`.

## What

1. Each campaign the plugin lists carries `private: true` when its DCS server has a password, `false` otherwise (decision 1). The password itself never leaves the bot.
2. The level of a Discord id, by the table the `veafpilots` plugin uses to write `veaf-pilots.txt`: `DEFAULT.roles` (highest role wins) and its exceptions. One function, shared with `veafpilots`, so the two never diverge.
   No verified UCID link is needed here: the website user is identified by his Discord login.
3. The action route takes the user's Discord id and his website roles, and hands the mission the level it computes:
   - game master role: 90;
   - otherwise the Discord level of (2), when the user has the base level (ticket 03 decides that and sends it);
   - a base pilot with no Discord level acts at level 0: open commands only (ticket 02).
   `ROLE_LEVELS` (advanced 1, controller 1) goes.

## Done when

- Tests cover a private and a public server, a member, a cadet, a DCS Admin, an exception, an unknown Discord id, and the game master.
- A test proves `veafpilots` and the action route give the same level for the same roles.
