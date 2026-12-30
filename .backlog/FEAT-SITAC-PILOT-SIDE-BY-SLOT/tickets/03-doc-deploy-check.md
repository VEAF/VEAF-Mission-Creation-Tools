# 03 — Documentation, deployment and the in-game check

Status: ✅ done — shipped, not checked in game; closed 2026-12-30 (David: production is the test), what to look for is in [untested-in-production](../../../docs/agents/untested-in-production.md)

1. Documentation: `doc/mission-maker/persistent-campaign/site-map.md`, `doc/pilot/map-controller.md` and the live map section of `doc/mission-maker/GUIDE.md`, in both languages.
2. Deploy the bot, then the website; the other order works too, every pilot staying on blue until both are there. The Lua hook did not change: the bot restarts, DCS does not.
3. In game, on an Open Training server, with a linked pilot account: red slot, the red map; blue slot, the blue map within a few seconds; spectator, the blue map. If possible, the second seat of a red multicrew aircraft too: the red map.
