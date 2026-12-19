# 02 — The bot serves a filtered live table to the controller role

Status: ✅ done — [VEAF/DCSServerBot#20](https://github.com/VEAF/DCSServerBot/pull/20), deployed 2026-12-14; it also lets `detected` leave the `advanced` view (state and live): the website's profiles hide an enemy entry without it, so an advanced pilot never saw a detected enemy

The live route and the lease route accept the `advanced` view as well as `full`. For `advanced`, the live table keeps the players' side entries and the enemy aircraft with `detected = true`, with the same key whitelist as the `advanced` view of the state file; the rest is dropped before it leaves the bot.

Done when: the plugin's tests cover an undetected enemy aircraft absent from the `advanced` live table, a detected one present, the players' side entries present, and `public` still refused.
