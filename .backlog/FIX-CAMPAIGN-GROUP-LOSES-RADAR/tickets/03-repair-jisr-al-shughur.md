# 03 — Repair the Jisr al-Shughur IRIS-T site on the server

Status: ⬜ ready (after ticket 02 is released, at the next mission rebuild)

The site of Jisr al-Shughur (waypoint 9, `Jisr al-Shughur upgrade 1 iristslm`) is saved without its radar and command post. Fixing the code does not rebuild a group already saved. David decided (2026-12-07): correct the saved record with the campaign tools — remove the broken group so that the next start places it again, whole, with the fixed code — and do it when the mission is next rebuilt, not before. No shop purchase, no credit spent. Before that rebuild nothing is done on the server.

Done when: the server logs no `Skynet ... can not handle` line for Jisr al-Shughur after a restart, and its launchers engage in game.
