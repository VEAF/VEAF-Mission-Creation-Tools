# 05 — Discord and DCS chat commands

Status: 🧑 waiting-human — website-2026#338, VEAF/DCSServerBot#39 and VEAF-Servers#72 deployed 2026-12-19; the in-game test on Privé 1 waits for David
Type: feature
Repository: VEAF/DCSServerBot (branch veaf-3.0.5)
Blocked by: 02

One plugin of the bot, calling the site's API with its own key (never shown):

- a Discord command: save the last N minutes, start, stop, state;
- the same as a DCS chat command, for the player who types it; the bot knows the player and the site checks the role (D8) of the linked account. A player without a linked account is told how to link it.

The prefix must not clash with the VEAF scripts' `/` nor with the other commands of the bot.

Done when: tests cover each command, a player without the role, a player without a linked account; tried in game on Privé 1.
