# 02 — The bot serves a filtered live table to the controller role

Status: ⬜ ready

The live route and the lease route accept the `advanced` view as well as `full`. For `advanced`, the live table keeps the players' side entries and the enemy aircraft with `detected = true`, with the same key whitelist as the `advanced` view of the state file; the rest is dropped before it leaves the bot.

Done when: the plugin's tests cover an undetected enemy aircraft absent from the `advanced` live table, a detected one present, the players' side entries present, and `public` still refused.
