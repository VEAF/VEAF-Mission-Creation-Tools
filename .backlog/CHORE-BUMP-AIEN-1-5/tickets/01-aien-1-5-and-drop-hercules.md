# 01 — AIEN 1.5, Hercules out of the watch

Status: ⬜ ready

1. Take upstream `v1.5.0.0201` and re-apply our patches to it, as a patch on upstream (not a fork rebase): the VEAF logger, `AIEN_icl_tag`, `dontInitialize = true`, the `groupSA` guard (drop it if 1.5 fixed the nil `og.sa` itself — say which), then stylua. Get the exact list by diffing, after stylua on both, the vendored copy against upstream `f239b4bb`. Read the upstream changes from 2025-04-13 to 1.5 and list what changes for our missions (settings, menus, behaviour, performance).
   Then fix `vendored.yaml`: `vendoring: patched`, the source being upstream, the real pin, and a `manual_steps` that says how to redo this. Recommend to David whether to keep `VEAF/AIEN` (bring `stable` to 1.5 and carry our patches as commits there, so the next bump is a rebase) or archive it; do what he decides.
2. Remove the `hercules` entry from `vendored.yaml`, after checking with `git log` when and why `Hercules_Cargo.lua` left, and that nothing in the tools or the missions still loads it.
3. Check AIEN 1.5 in game on one Open Training mission (local server): it loads with no Lua error in `dcs.log` and reacts to a shot at an AI ground group. Deadline: 15 min of game time.
4. CHANGELOG entry; close #1442 from the PR.

Done when: the drift watch reports nothing for AIEN and Hercules, and the in-game check is written here.
