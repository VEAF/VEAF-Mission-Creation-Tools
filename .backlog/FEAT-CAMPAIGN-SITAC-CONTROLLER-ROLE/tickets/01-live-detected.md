# 01 — The live table says which enemy aircraft are detected

Status: ⬜ ready

Each enemy aircraft of the live table carries the `detected` flag that FEAT-CAMPAIGN-SITAC-ENEMY-AIRCRAFT computes for the `units` list (radar detection by an AWACS or EWR of the players' side), refreshed at the live rate or at the last detection pass, whichever the cost allows.
Each entry carries its side, so the bot can filter without guessing.

Done when: unit tests cover `detected` true and false in the live table, and the side on every entry; the SITAC doc lists the field.
