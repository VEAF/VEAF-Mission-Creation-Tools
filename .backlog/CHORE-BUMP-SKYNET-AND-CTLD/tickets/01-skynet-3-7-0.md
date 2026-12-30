# 01 — Bring the vendored Skynet to v3.7.0

Status: ✅ done — shipped, not checked in game; closed 2026-12-30 (David: production is the test), what to look for is in [untested-in-production](../../../docs/agents/untested-in-production.md)
Type: chore (vendored artifact)
Files: `src/scripts/community/skynet-iads-compiled.lua`, `CHANGELOG.md`, and whatever pins the version alongside it

Take the `skynet-iads-compiled.lua` asset from the [VEAF/Skynet-IADS v3.7.0 release](https://github.com/VEAF/Skynet-IADS/releases/tag/v3.7.0). **Do not rebuild it from sources**: the release asset is what the upstream CI built and verified from the tagged sources, and issue #1256 says so explicitly. Then run `stylua` on it with the repo config.

Read the 3.6.0 and 3.7.0 release notes before claiming the bump is done. 3.6.0 changes behaviour on purpose — the network wakes only for threats it can engage, and HARM defence is harder to fool — so a mission that worked before can behave differently. Say in the changelog entry what a mission maker should expect, not just the version number.

Two things to check while in there, both of them questions this ticket should answer rather than assume:

- Does 3.7.0 change anything for open issue [#1273](https://github.com/VEAF/VEAF-Mission-Creation-Tools/issues/1273) (enabling `SKYNET_MONITOR` emits a second `veafSkynet.initialize()` that ignores the module configuration)? If it fixes it, close it with the measurement; if not, say so in the issue.
- 3.7.0 ships a Map View tool. It is upstream documentation, not a VMCT feature — decide whether our own Skynet page should link it, and do not grow the lot beyond a link.

Verify: the vendored file announces `SKYNET VERSION: 3.7.0`, the Lua gate passes (`poetry run test-lua`, `stylua --check`, `luacheck`), and a mission with a red IADS is built and flown once — the lot is about runtime behaviour, which no test here reaches. Record the in-game reading in `DCS-SESSION-TODO.md` if it cannot be done on the spot.

## Done 2026-12-03

- `skynet-iads-compiled.lua` is the v3.7.0 release asset run through stylua: 1 464 added / 398 removed lines across both artefacts, the file announces `--- SKYNET VERSION: 3.7.0 ---`. From 3.6.0 the banner carries no build time, so `test_vendored_pins_match_the_files.py` reads the version either way.
- Our calls checked against the new file: every method `veafSkynet` and `veafSkynetMonitor` call still exists, no field we read disappeared, the four `AUTONOMOUS_STATE_*` / `GO_LIVE_*` constants are unchanged.
- One behaviour change reached our code: since 3.7.0 `iads:deactivate()` removes the network's radio menu and `activate()` does not restore it, so a network switched off by `veafSkynet.deactivateNetwork` and back on by `activateNetwork` lost its SKYNET IADS menu. `activateNetwork` now calls `addRadioMenu()` again when the network was built with its menu (two Lua tests).
- The menu only exists with `include_red_in_radio` / `include_blue_in_radio`, `false` by default and in every Open Training; the demo mission sets it for red. It is created by `missionCommands.addSubMenu`, so both sides see it, and 3.7.0's `Map - Show/hide` draws the network for every coalition. Our Skynet page now says so and links the upstream map view page — the link the ticket allowed, nothing more.
- `fast-level-aircraft-is-a-harm` in `known-limitations.yaml` described Skynet's 800 kt rule, which 3.6.0 replaced by the seeker: it becomes a `tool` entry fixed in 6.42.0.
- #1273: 3.7.0 changes nothing. The double `veafSkynet.initialize()` comes from `_resolve_deps` in `lua_config_generator.py`, which adds a default SKYNET module beside the declared one; it is a VMCT build bug, not a Skynet one.
- In-game check: R56 in `DCS-SESSION-TODO.md`, doable without a pilot except its CTLD item.
