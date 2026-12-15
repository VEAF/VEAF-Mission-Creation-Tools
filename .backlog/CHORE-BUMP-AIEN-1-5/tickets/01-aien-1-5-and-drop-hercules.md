# 01 — AIEN 1.5, Hercules out of the watch

Status: ⬜ ready

1. Rebase the `VEAF/AIEN` fork onto Chromium18/AIEN `v1.5.0.0201`, re-apply the `-VEAF` build tag, copy `AIEN.lua` into `src/scripts/community/`, and update its `vendored.yaml` pin. Read the upstream changelog between the two versions and list what changes for our missions (settings, menus, behaviour).
2. Remove the `hercules` entry from `vendored.yaml`, after checking with `git log` when and why `Hercules_Cargo.lua` left, and that nothing in the tools or the missions still loads it.
3. Check AIEN 1.5 in game on one Open Training mission (local server): it loads with no Lua error in `dcs.log` and reacts to a shot at an AI ground group. Deadline: 15 min of game time.
4. CHANGELOG entry; close #1442 from the PR.

Done when: the drift watch reports nothing for AIEN and Hercules, and the in-game check is written here.
