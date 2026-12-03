# CHORE-SDB-MOD-REQUEST — Rex asks for the GBU-39 mod on the campaign server

Status: ⬜ ready

Rex asked on 2026-11-22 in `#🪲retours-et-suggestions-outils-veaf`, and pushed again on 2026-12-02, for the **Modern F-15E Mod** to be installed on the dynamic campaign server so the F-15E can carry **GBU-39 SDB**. His own reading was: *"Je crois que ça peut ne pas être obligatoire et normalement c'est pas aussi relou à gérer qu'un avion si les warehouse sont infinies."*

The feasibility study was run on 2026-12-03. **Both halves of that sentence were measured, and they do not land the same way.**

## What was measured

**The mod is mandatory on every client, and there is no way around it.** Measured in the installed DCS 2.9.32.30490:

- `MissionEditor/modules/me_mission.lua:3953` `setRequiredModules()` adds a unit's declaring plugin to `mission.requiredModules` on save, unless that plugin `is_core`. It is called for aircraft (`:4134`), vehicles and ships (`:4315`) and **static objects** (`:4486`).
- `MissionEditor/modules/mul_server_list.lua:1474` `getRequiredModules()` compares the server's announced list against the client's `enableModules`; any missing one sets `enableStart = false` at `:1605` — the join button is dead.
- The mod's own v2.8.0 package (`ModernF15E-SDB.txt`, read from the release asset) states that SDBs work in multiplayer **only** in a mission carrying the static object `ModernF15E_SDB`, and that the mission then requires the mod of server and players alike. Without the object, the multiplayer integration is off.

So the three facts agree: to give Rex SDBs we have to plant a static object that locks every pilot out of the server until they install the mod.

**The warehouse half of his sentence is right, and it is the small half.** `mission_builder/warehouses_bootstrap.py:44` writes `unlimitedMunitions: True` on every airfield, and `src/defaults/mission-folder/src/warehouses.yaml` sets `weapons: unlimited` for both coalitions. The mod's warning about stocking `ModernF15E_GBU_39` per airfield does not bite us.

**VMCT's existing escape hatch does not cover this case.** `mission_builder/third_party_mods.py` (lot FEAT-THIRD-PARTY-MODS, #571) strips third-party mod ids from `requiredModules` at build so a pilot without the mod still loads the mission. That works because the seven ids on the list are **aircraft**: the slot simply cannot be taken. A static object is a different animal — it stays planted on the map in front of a client that does not know its type. **Not measured**: we cannot say what such a client does without two DCS instances in a live test.

**The mod's author says multiplayer is unverified.** Its README (v2.8.0, 2026-12-03) reads *"Multiplayer Integrity Check behavior and external-aircraft interoperability remain acceptance tests, not established claims"* and lists multiplayer viewer parity among what remains to be verified.

## Decision

**David decided on 2026-12-03: we do not install it.** Rex gets a plain answer saying why, and what would change our mind — release assets we can pin to a version, and the author reporting multiplayer parity as verified.

The operating cost that carried the decision is not the server side, which is small: it is that **every** campaign pilot would have to install the mod and hold the same version as the server, on a mod that shipped v2.6.0 and v2.8.0 eleven days apart and keeps a single release at a time.

Two tickets, and they hold whatever David decides:

1. The DCS behaviour measured here belongs in the traps page — it is exactly the kind of silent rule that bites a mission maker later.
2. Rex is owed an answer; he asked twice.

## Out of Scope

If David decides the other way, this lot does **not** cover the work: installing the package on the instances (`Saved Games\<instance>\Mods\tech\`), turning on DCSServerBot's `modmanager` service (absent from `opt_plugins` in `VEAF-Servers`' `config/main.yaml`, and the release asset `ModernF15E-SDB.zip` matches neither its `<package>_v<version>.zip` naming nor the OvGME root layout), adding the plugin id to `third_party_mods.json`, teaching `veaf_build/dcs_data/payloads.py` to read `Mods/tech`, and the `sync-rules.yaml` entry. That is a lot of its own, written once the decision is taken.
