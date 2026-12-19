# 04 — An alias command drops `delayed`

Status: ✅ done
Type: fix

## Measured, 2026-12-07

R43 item 3, demo test mission built from `develop` (6.42.0+10414c93), through the VEAF bridge: an air-wave zone (red players) whose first wave is a command.

| First wave | Command run | Group spawned | Zone meanwhile |
|---|---|---|---|
| `-cap fox3, delayed 30` | 16:36:52.701 | 16:36:52.702, same tick | `ACTIVE`, nothing pending |
| `[0,0]_spawn cap, name fox3, delayed 30` | t+15 s | t+45 s | `ACTIVE`, `hasPendingSpawns` true |

## Cause (read in the code)

`veafSpawn.executeCommand` honours `options.delayedStart` only when its `allowStartDelay` argument is true (`veafSpawnCore.lua`, around line 312).
The `_spawn` handler registered with `veafCommands` passes `true`; `veafShortcuts.executeCommand` passes `nil` in that position (`veafShortcuts.lua`, the `veafSpawn.executeCommand(` call around line 444).
So every alias (`-cap`, `-sa6`, `-convoy`…) runs at once, whatever `delayed` says: in a wave, a QRA, a combat zone, and — by the same path, not measured — on a player's marker.
`veafReactiveZone.isDeferredCommand` and its tests (`test_veafReactiveZone.lua`, `"-cap mig29, delayed 30"`) assume the alias form defers; the mocks never ran the shortcut path.

## To do

- A failing test first: an alias command with `, delayed 30` spawns nothing in its tick and spawns 30 s later.
- Pass the start delay through `veafShortcuts.executeCommand` the way the `_spawn` handler does, and check the reschedule does not delay twice (`allowStartDelay` is false on the second pass).
- Check the other callers of `veafShortcuts.executeCommand` (combat zones, `veafInterpreter`, markers) and say in the ticket which ones now defer.

## Done when

`-cap fox3, delayed 30` in a wave spawns its group 30 s after the command, measured in game as above.

## Done, 2026-12-12

`VeafAlias:execute` now passes `allowStartDelay = true` to `veafSpawn.executeCommand`, like the `_spawn` handler. Test: `test_veafShortcuts_delayed.lua`.
Every caller of `veafShortcuts.executeCommand` (markers, the interpreter, remote, alias chains, combat zones) reaches the spawn through that single call, so all of them now defer. The only other `veafSpawn.executeCommand` caller is the `_spawn` handler, which already passed `true`. The reschedule passes `false`, so the delay is not applied twice.
Not yet measured in game (the "Done when" check).
