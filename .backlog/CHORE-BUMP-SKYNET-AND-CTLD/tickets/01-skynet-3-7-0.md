# 01 — Bring the vendored Skynet to v3.7.0

Status: ⬜ ready
Type: chore (vendored artifact)
Files: `src/scripts/community/skynet-iads-compiled.lua`, `CHANGELOG.md`, and whatever pins the version alongside it

Take the `skynet-iads-compiled.lua` asset from the [VEAF/Skynet-IADS v3.7.0 release](https://github.com/VEAF/Skynet-IADS/releases/tag/v3.7.0). **Do not rebuild it from sources**: the release asset is what the upstream CI built and verified from the tagged sources, and issue #1256 says so explicitly. Then run `stylua` on it with the repo config.

Read the 3.6.0 and 3.7.0 release notes before claiming the bump is done. 3.6.0 changes behaviour on purpose — the network wakes only for threats it can engage, and HARM defence is harder to fool — so a mission that worked before can behave differently. Say in the changelog entry what a mission maker should expect, not just the version number.

Two things to check while in there, both of them questions this ticket should answer rather than assume:

- Does 3.7.0 change anything for open issue [#1273](https://github.com/VEAF/VEAF-Mission-Creation-Tools/issues/1273) (enabling `SKYNET_MONITOR` emits a second `veafSkynet.initialize()` that ignores the module configuration)? If it fixes it, close it with the measurement; if not, say so in the issue.
- 3.7.0 ships a Map View tool. It is upstream documentation, not a VMCT feature — decide whether our own Skynet page should link it, and do not grow the lot beyond a link.

Verify: the vendored file announces `SKYNET VERSION: 3.7.0`, the Lua gate passes (`poetry run test-lua`, `stylua --check`, `luacheck`), and a mission with a red IADS is built and flown once — the lot is about runtime behaviour, which no test here reaches. Record the in-game reading in `DCS-SESSION-TODO.md` if it cannot be done on the spot.
