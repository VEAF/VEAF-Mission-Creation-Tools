# 04 — Export and import

Status: ✅ done — VEAF/website-2026#339, deployed 2026-12-19
Type: feature
Blocked by: 02, 03

For `ROLE_SITAC_RECORDINGS_ADMIN`: download a recording as one file (a zip of its folder, D13), import such a file (D18), delete a recording, keep one past 30 days.
An imported recording opens in the player of ticket 03 like any other.
For anyone: open an exported file from one's PC in the player, read by the browser, nothing uploaded (D19).

Done when: tests cover an export then an import that gives the same replay, a corrupted file, a too large file, a file of a newer version, the access rule; a file opened from the PC sends no request carrying its content.
